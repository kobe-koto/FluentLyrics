import 'dart:convert';

import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/services/lyrics_request_scope.dart';
import 'package:fluent_lyrics/services/providers/unison_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

const _ttml =
    '<tt xmlns="http://www.w3.org/ns/ttml" '
    'xmlns:ttm="http://www.w3.org/ns/ttml#metadata"><body><div>'
    '<p begin="2:33.757" end="2:37.159">'
    '<span begin="2:33.757" end="2:33.963">No</span>'
    '<span begin="2:33.963" end="2:34.254">thing</span> '
    '<span begin="2:34.254" end="2:34.529">but</span></p>'
    '<p begin="2:39.451" end="2:43.413">'
    '<span begin="2:39.451" end="2:40.080">Flat,</span> '
    '<span begin="2:42.424" end="2:43.413">nasty</span></p>'
    '</div></body></tt>';

Map<String, dynamic> _data({
  String song = 'Explorer',
  String format = 'ttml',
  String syncType = 'richsync',
  String lyrics = _ttml,
  bool withSubmitter = true,
}) => {
  'id': 13529,
  'videoId': 'Ugr4KKK_SqY',
  'song': song,
  'artist': 'Justice, Connan Mockasin',
  'album': 'Hyperdrama',
  'lyrics': lyrics,
  'format': format,
  'syncType': syncType,
  'language': 'en',
  'confidence': 'low',
  'matchedBy': 'song_artist',
  if (withSubmitter)
    'submitter': {'keyId': 'abc123', 'displayName': 'boidu', 'avatarUrl': null},
};

class _UnisonClient extends http.BaseClient {
  _UnisonClient(this.status, this.body);

  final int status;
  final Object body;
  final requests = <Uri>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request.url);
    return http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(body))),
      status,
      request: request,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

Future<({_UnisonClient client, dynamic result})> _fetch(
  int status,
  Object body, {
  String title = 'Explorer',
  List<String> artist = const ['Justice', 'Connan Mockasin'],
  String album = 'Hyperdrama',
  int durationSeconds = 249,
}) async {
  final client = _UnisonClient(status, body);
  final result = await UnisonService().fetchLyrics(
    title: title,
    artist: artist,
    album: album,
    durationSeconds: durationSeconds,
    scope: LyricsRequestScope(client: client),
  );
  return (client: client, result: result);
}

void main() {
  test('sends song, main artist, album and duration', () async {
    final run = await _fetch(200, {'success': true, 'data': _data()});

    final uri = run.client.requests.single;
    expect(uri.host, 'unison.betterlyrics.org');
    expect(uri.path, '/lyrics');
    expect(uri.queryParameters, {
      'song': 'Explorer',
      'artist': 'Justice',
      'album': 'Hyperdrama',
      'duration': '249',
    });
  });

  test('omits empty album and unknown duration', () async {
    final run = await _fetch(
      200,
      {'success': true, 'data': _data()},
      album: '',
      durationSeconds: 0,
    );

    expect(run.client.requests.single.queryParameters.keys, ['song', 'artist']);
  });

  test('parses TTML rich sync and fills attribution', () async {
    final result = (await _fetch(200, {
      'success': true,
      'data': _data(),
    })).result;

    expect(result.isFailure, isFalse);
    expect(result.source, 'Unison');
    expect(result.isSynced, isTrue);
    expect(result.isRichSync, isTrue);
    expect(result.lyrics.map((l) => l.text), ['Nothing but', 'Flat, nasty']);
    expect(result.language, 'en');
    expect(result.contributor, 'boidu');
    expect(
      result.sourceUrl,
      'https://unison.betterlyrics.org/song/Ugr4KKK_SqY',
    );
    expect(
      result.contributorUrl,
      'https://unison.betterlyrics.org/curator/abc123',
    );
    expect(result.effectiveContributors, const [
      LyricsCredit(
        name: 'boidu',
        url: 'https://unison.betterlyrics.org/curator/abc123',
      ),
    ]);
  });

  test('keeps the song link when there is no submitter', () async {
    final result = (await _fetch(200, {
      'success': true,
      'data': _data(withSubmitter: false),
    })).result;

    expect(result.contributor, isNull);
    expect(result.contributorUrl, isNull);
    expect(result.contributors, isNull);
    expect(result.effectiveContributors, isEmpty);
    expect(result.sourceUrl, isNotNull);
  });

  test('parses enhanced LRC as rich sync', () async {
    final result = (await _fetch(200, {
      'success': true,
      'data': _data(
        format: 'lrc',
        lyrics:
            '[00:13.77]<00:13.77>Is <00:13.95>this <00:14.36>it\n'
            '[00:20.24]<00:20.24>Is <00:20.46>that',
      ),
    })).result;

    expect(result.isRichSync, isTrue);
    expect(result.lyrics.map((l) => l.text), ['Is this it', 'Is that']);
  });

  test('adjacent end/start word tags do not leak into text', () async {
    // From Unison videoId mJdHnpFf5BY.
    final result = (await _fetch(200, {
      'success': true,
      'data': _data(
        format: 'lrc',
        lyrics:
            '[00:34.416]<00:34.416>走<00:34.750>る<00:35.750><00:36.416>光'
            '<00:37.416>の<00:38.000>\n'
            '[00:40.000]<00:40.000>次',
      ),
    })).result;

    final line = result.lyrics.first;
    expect(line.text, '走る光の');
    final parts = line.inlineParts!;
    expect(parts.map((p) => p.text), ['走', 'る', '光', 'の']);
    expect(parts[1].endTime.inMilliseconds, 35750);
    expect(parts[2].startTime.inMilliseconds, 36416);
    expect(parts[3].endTime.inMilliseconds, 38000);
    expect(result.lyrics.map((l) => l.text).join(), isNot(contains('<')));
  });

  test('accepts [start~end] line headers', () async {
    // From Unison videoId px3vUAo0rOM.
    final result = (await _fetch(200, {
      'success': true,
      'data': _data(
        format: 'lrc',
        lyrics:
            '[00:01.027~00:03.172]<00:01.027>Party <00:01.414>'
            '<00:01.414>girls, <00:02.182><00:02.182>don\'t <00:03.172>',
      ),
    })).result;

    expect(result.isFailure, isFalse);
    expect(result.isRichSync, isTrue);
    final line = result.lyrics.single;
    expect(line.text.trim(), 'Party girls, don\'t');
    expect(line.startTime.inMilliseconds, 1027);
    expect(line.endTime!.inMilliseconds, 3172);
    expect(line.inlineParts!.map((p) => p.startTime.inMilliseconds), [
      1027,
      1414,
      2182,
    ]);
    expect(line.inlineParts!.last.endTime.inMilliseconds, 3172);
  });

  test('parses line-synced LRC', () async {
    final result = (await _fetch(200, {
      'success': true,
      'data': _data(
        format: 'lrc',
        syncType: 'linesync',
        lyrics: '[00:15.186]At the midnight skyline\n[00:18.821]Where it began',
      ),
    })).result;

    expect(result.isSynced, isTrue);
    expect(result.isRichSync, isFalse);
    expect(result.lyrics, hasLength(2));
    expect(result.lyrics.first.startTime.inMilliseconds, 15186);
  });

  test('plain lyrics are unsynced', () async {
    final result = (await _fetch(200, {
      'success': true,
      'data': _data(
        format: 'plain',
        syncType: 'plain',
        lyrics: 'first line\nsecond line',
      ),
    })).result;

    expect(result.isSynced, isFalse);
    expect(result.lyrics.map((l) => l.text), ['first line', 'second line']);
  });

  test('404 NOT_FOUND is empty, not a failure', () async {
    final result = (await _fetch(404, {
      'success': false,
      'error': 'Lyrics not found',
      'code': 'NOT_FOUND',
    })).result;

    expect(result.isFailure, isFalse);
    expect(result.lyrics, isEmpty);
  });

  test('rate limit and pending lookups are failures', () async {
    for (final (status, code) in [
      (429, 'RATE_LIMITED'),
      (503, 'LOOKUP_PENDING'),
    ]) {
      final result = (await _fetch(status, {
        'success': false,
        'error': 'nope',
        'code': code,
      })).result;

      expect(result.isFailure, isTrue, reason: '$status');
      expect(result.source, 'Unison');
      expect(result.failureMessage, contains('$status'));
    }
  });

  test('rejects a returned title that does not match', () async {
    final result = (await _fetch(200, {
      'success': true,
      'data': _data(song: 'Completely Different Track'),
    }, title: 'Explorer')).result;

    expect(result.isFailure, isFalse);
    expect(result.lyrics, isEmpty);
  });

  test('a cancelled request is empty and sends nothing', () async {
    final client = _UnisonClient(200, {'success': true, 'data': _data()});
    final scope = LyricsRequestScope(client: client)..cancel();
    final result = await UnisonService().fetchLyrics(
      title: 'Explorer',
      artist: const ['Justice'],
      album: '',
      durationSeconds: 0,
      scope: scope,
    );

    expect(result.isFailure, isFalse);
    expect(result.lyrics, isEmpty);
    expect(client.requests, isEmpty);
  });
}
