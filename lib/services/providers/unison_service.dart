import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/lyric_model.dart';
import '../../utils/app_logger.dart';
import '../../utils/lrc_parser.dart';
import '../../utils/string_similarity.dart';
import '../../utils/ttml_parser.dart';
import '../lyrics_request_scope.dart';

/// Unison (https://unison.betterlyrics.org), a community lyrics database.
///
/// One `GET /lyrics` per track; no key. The server matches song and artist
/// case-insensitively and uses album and duration (with its own tolerance)
/// to disambiguate, so this client does not re-check duration. It does check
/// the returned title with Jaro-Winkler, like LRCLIB.
///
/// Unison's terms require a linked credit next to the lyrics: "Lyrics from
/// Unison" to the song page and the submitter to their curator page. Both
/// links are returned in [LyricsResult.sourceUrl] and
/// [LyricsResult.contributorUrl].
class UnisonService {
  static const String source = 'Unison';
  static const String _host = 'unison.betterlyrics.org';
  static const String siteUrl = 'https://$_host/';

  UnisonService({Future<http.Response> Function(Uri uri)? httpGet})
    : _httpGet = httpGet ?? http.get;

  final Future<http.Response> Function(Uri uri) _httpGet;

  static final _wordTimestamp = RegExp(r'<\d+:\d+(?:\.\d+)?>');
  static final _rangeHeader = RegExp(
    r'^\s*\[\d+:\d+(?:\.\d+)?~',
    multiLine: true,
  );
  static final _lineHeader = RegExp(
    r'^\[(\d+):(\d+(?:\.\d+)?)(?:~(\d+):(\d+(?:\.\d+)?))?\](.*)$',
  );
  static final _wordTag = RegExp(r'<(\d+):(\d+(?:\.\d+)?)>');

  Future<LyricsResult> fetchLyrics({
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    Function(String)? onStatusUpdate,
    bool trimMetadata = false,
    LyricsRequestScope? scope,
  }) async {
    try {
      if (scope?.isCancelled == true) return LyricsResult.empty();
      final mainArtist = artist
          .map((name) => name.trim())
          .firstWhere((name) => name.isNotEmpty, orElse: () => '');
      if (title.trim().isEmpty || mainArtist.isEmpty) {
        return LyricsResult.empty();
      }

      // The server only needs one credited artist to match, so send the main
      // one rather than a joined list.
      final uri = Uri.https(_host, '/lyrics', {
        'song': title,
        'artist': mainArtist,
        if (album.trim().isNotEmpty) 'album': album,
        if (durationSeconds > 0) 'duration': durationSeconds.toString(),
      });

      onStatusUpdate?.call('[Unison] Searching lyrics...');
      final response = await _get(
        uri,
        scope,
      ).timeout(const Duration(seconds: 10));

      final body = _decode(response.body);
      final code = body?['code']?.toString();
      if (response.statusCode == 404 || code == 'NOT_FOUND') {
        return LyricsResult.empty();
      }
      final data = body?['data'];
      if (response.statusCode != 200 ||
          body?['success'] != true ||
          data is! Map) {
        final detail = code ?? body?['error']?.toString();
        return LyricsResult.failure(
          source: source,
          message: detail == null
              ? 'Unison HTTP ${response.statusCode}'
              : 'Unison HTTP ${response.statusCode} ($detail)',
        );
      }

      final song = data['song']?.toString() ?? '';
      final similarity = JaroWinklerSimilarity.getJaroWinklerScore(
        title.toLowerCase(),
        song.toLowerCase(),
      );
      if (similarity < 0.7) {
        AppLogger.debug(
          '[Unison] Returned title did not match the title similarity threshold.',
        );
        return LyricsResult.empty();
      }

      final rawLyrics = data['lyrics']?.toString() ?? '';
      if (rawLyrics.trim().isEmpty) return LyricsResult.empty();

      onStatusUpdate?.call('[Unison] Processing lyrics...');
      final format = data['format']?.toString().toLowerCase();
      var lyrics = _parse(rawLyrics, format);
      if (lyrics.isEmpty) return LyricsResult.empty();
      if (trimMetadata) {
        lyrics = LrcParser.stripNonLyricLines(lyrics);
      }

      final submitter = data['submitter'];
      final contributor = submitter is Map
          ? submitter['displayName']?.toString().trim()
          : null;
      final keyId = submitter is Map
          ? submitter['keyId']?.toString().trim()
          : null;
      final videoId = data['videoId']?.toString().trim();
      final hasContributor = contributor != null && contributor.isNotEmpty;
      final curatorUrl = !hasContributor || keyId == null || keyId.isEmpty
          ? null
          : 'https://$_host/curator/${Uri.encodeComponent(keyId)}';
      final language = data['language']?.toString().trim();

      return LyricsResult(
        lyrics: lyrics,
        source: source,
        isSynced: format == 'plain'
            ? false
            : lyrics.any((line) => line.startTime != Duration.zero),
        language: language == null || language.isEmpty ? null : language,
        contributor: contributor == null || contributor.isEmpty
            ? null
            : contributor,
        sourceUrl: videoId == null || videoId.isEmpty
            ? siteUrl
            : 'https://$_host/song/${Uri.encodeComponent(videoId)}',
        contributorUrl: curatorUrl,
        contributors: hasContributor
            ? [LyricsCredit(name: contributor, url: curatorUrl)]
            : null,
      );
    } catch (e) {
      AppLogger.debug('[Unison] Error fetching lyrics: $e');
      return failureUnlessCancelled(e, scope: scope, source: source);
    }
  }

  List<Lyric> _parse(String raw, String? format) {
    switch (format) {
      case 'ttml':
        return TtmlParser.parse(raw);
      case 'lrc':
        if (_wordTimestamp.hasMatch(raw) || _rangeHeader.hasMatch(raw)) {
          final rich = _parseRichLrc(raw);
          if (rich.isNotEmpty) return rich;
        }
        return LrcParser.parse(raw).lyrics;
      default:
        // 'plain' and anything unknown: unsynced lines.
        return raw
            .split('\n')
            .map((line) => Lyric(startTime: Duration.zero, text: line.trim()))
            .toList();
    }
  }

  static Duration _time(String minutes, String seconds) => Duration(
    milliseconds: ((int.parse(minutes) * 60 + double.parse(seconds)) * 1000)
        .round(),
  );

  /// Parses Unison's LRC dialect. A line header may carry its end as
  /// `[start~end]`, and a word may be closed by its own end tag right before
  /// the next word's start tag (`<end><start>word`). A tag followed directly
  /// by another tag, or by the end of the line, ends the previous word
  /// instead of starting a new one, so no raw tag reaches the text.
  static List<Lyric> _parseRichLrc(String raw) {
    final lines = <_LrcLine>[];
    for (final rawLine in raw.split('\n')) {
      final header = _lineHeader.firstMatch(rawLine.trim());
      if (header == null) continue;
      final start = _time(header.group(1)!, header.group(2)!);
      final end = header.group(3) == null
          ? null
          : _time(header.group(3)!, header.group(4)!);
      final content = header.group(5)!;
      final tags = _wordTag.allMatches(content).toList();
      final parts = <_LrcPart>[];
      final lead = tags.isEmpty ? '' : content.substring(0, tags.first.start);
      for (var i = 0; i < tags.length; i++) {
        final tag = tags[i];
        final time = _time(tag.group(1)!, tag.group(2)!);
        if (parts.isNotEmpty && parts.last.end == null) parts.last.end = time;
        final textEnd = i + 1 < tags.length
            ? tags[i + 1].start
            : content.length;
        var text = content.substring(tag.end, textEnd);
        if (text.isEmpty) continue;
        if (parts.isEmpty) text = lead + text;
        parts.add(_LrcPart(time, text));
      }
      final text = parts.isEmpty
          ? content.replaceAll(_wordTag, '').trim()
          : parts.map((part) => part.text).join();
      lines.add(_LrcLine(start, end, text, parts));
    }

    lines.sort((a, b) => a.start.compareTo(b.start));
    final lyrics = <Lyric>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final lineEnd =
          line.end ??
          (i + 1 < lines.length ? lines[i + 1].start : null) ??
          (line.parts.isEmpty ? null : line.parts.last.end);
      final parts = [
        for (final part in line.parts)
          LyricInlinePart(
            startTime: part.start,
            endTime:
                part.end ??
                lineEnd ??
                part.start + const Duration(milliseconds: 500),
            text: part.text,
          ),
      ];
      lyrics.add(
        Lyric(
          startTime: line.start,
          endTime: lineEnd,
          text: line.text,
          inlineParts: parts.isEmpty ? null : parts,
        ),
      );
    }
    return lyrics;
  }

  Map<String, dynamic>? _decode(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  Future<http.Response> _get(Uri uri, LyricsRequestScope? scope) {
    if (scope?.isCancelled == true) throw const LyricsRequestCancelled();
    if (scope != null) return scope.client.get(uri);
    return _httpGet(uri);
  }
}

class _LrcLine {
  _LrcLine(this.start, this.end, this.text, this.parts);

  final Duration start;
  final Duration? end;
  final String text;
  final List<_LrcPart> parts;
}

class _LrcPart {
  _LrcPart(this.start, this.text);

  final Duration start;
  final String text;
  Duration? end;
}
