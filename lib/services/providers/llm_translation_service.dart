import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

import 'llm_line_protocol.dart';
import 'llm_stream_reader.dart';
import '../../models/lyric_model.dart';
import '../../models/general_translation_request_data.dart';
import '../../utils/lrc_parser.dart';
import '../../utils/app_logger.dart';
import '../lyrics_request_scope.dart';
import '../settings_service.dart';

class LlmTranslationService {
  static const String defaultModel = 'openai/gpt-oss-120b';

  /// Minimum gap between two streamed line batches.
  static const Duration defaultPartialInterval = Duration(milliseconds: 100);

  bool checkTranslationSupport(String language) {
    if (language.startsWith('llm:')) {
      return true;
    }
    return false;
  }

  final SettingsService _settingsService;
  final Duration _partialInterval;

  LlmTranslationService(
    this._settingsService, {
    this._partialInterval = defaultPartialInterval,
  });

  /// Translates [data] into [targetLanguage].
  ///
  /// When [onLines] is set and the endpoint streams, translated lines are
  /// reported as soon as each one is complete, keyed by the request's
  /// `line_<N>` number. Batches are coalesced (at most one per
  /// [defaultPartialInterval]) and stop when the reply finishes, fails, or the
  /// scope is cancelled. The returned result is built the same way whether or
  /// not partials were reported.
  Future<LyricsResult> fetchTranslation(
    GeneralTranslationRequestData data,
    String targetLanguage, {
    LyricsRequestScope? scope,
    void Function(Map<int, String> lines)? onLines,
  }) async {
    try {
      final baseURI = (await _settingsService.getLlmApiEndpoint()).current;
      final baseURIParsed = Uri.parse(baseURI);
      final apiKey = (await _settingsService.getLlmApiKey()).current;
      final model = (await _settingsService.getLlmModel()).current;

      if (baseURI.isEmpty || apiKey.isEmpty) {
        AppLogger.debug('[LLM Translation] Endpoint or API Key is empty.');
        return LyricsResult.empty();
      }
      // check for dummy endpoint
      if (baseURIParsed.host.contains('dummy.endpoint.example')) {
        AppLogger.debug('[LLM Translation] Endpoint is dummy, skipping.');
        return LyricsResult.empty();
      }

      final llmReasoningEffort =
          (await _settingsService.getLlmReasoningEffort()).current;

      // Parse original content to get non-empty lines
      final contentfulOriginalLyrics = LrcParser.parse(data.content).lyrics
          .where((e) => e.text.trim().isNotEmpty)
          .toList();

      if (contentfulOriginalLyrics.isEmpty) {
        return LyricsResult.empty();
      }
      final originals = [for (final l in contentfulOriginalLyrics) l.text];

      // convert to "line_n: <text>"
      final Map<String, String> linesToTranslate = {};
      for (var i = 0; i < contentfulOriginalLyrics.length; i++) {
        final lineKey = 'line_${i + 1}';
        linesToTranslate[lineKey] = contentfulOriginalLyrics[i].text;
      }

      // Call LLM API
      final int start = FlutterTimeline.now;

      final Map<String, dynamic> requestBody = {
        'model': model.isNotEmpty ? model : defaultModel,
        'messages': [
          {'role': 'system', 'content': llmTranslationSystemPrompt},
          {
            'role': 'user',
            'content':
                '''
Song Metadata:
Title: ${data.title}
Artist: ${data.artist}

Target Language: ${targetLanguage.substring(4).trim()}
Original Lyrics:
${linesToTranslate.entries.map((e) => '${e.key}: ${e.value}').join('\n')}
''',
          },
        ],
        'temperature': 0.75,
        'stream': false,
        'max_tokens': 16384,
      };

      if (llmReasoningEffort == 'none') {
        requestBody['thinking'] = {'type': 'disabled'};
      } else if (llmReasoningEffort != 'auto') {
        requestBody['reasoning_effort'] = llmReasoningEffort;
      }

      final requestURL = baseURIParsed.replace(
        pathSegments: [...baseURIParsed.pathSegments, 'chat', 'completions'],
      );

      requestBody['stream'] = true;
      final ttftSeconds =
          (await _settingsService.getLlmTimeToFirstTokenSeconds()).current;
      final minTokensPerSecond =
          (await _settingsService.getLlmMinTokensPerSecond()).current;
      if (scope?.isCancelled == true) return LyricsResult.empty();
      final ownsClient = scope == null;
      final client = scope?.client ?? http.Client();
      late final http.StreamedResponse response;
      try {
        final request = http.Request('POST', requestURL);
        request.headers.addAll({
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $apiKey',
          'Accept': 'text/event-stream',
        });
        request.body = jsonEncode(requestBody);
        response = await client.send(request);
      } catch (e) {
        if (ownsClient) client.close();
        rethrow;
      }

      final contentType = response.headers['content-type'] ?? '';
      final eventStream = contentType.contains('text/event-stream');
      final pace = (
        timeToFirstToken: ttftSeconds <= 0
            ? null
            : Duration(seconds: ttftSeconds),
        minTokensPerSecond: minTokensPerSecond,
      );
      // Partials only for a successful event stream; a non-SSE body is one
      // JSON reply and an error body is not a translation.
      final emitter =
          onLines != null && eventStream && response.statusCode == 200
          ? _PartialLineEmitter(
              onLines: onLines,
              interval: _partialInterval,
              isCancelled: () => scope?.isCancelled == true,
            )
          : null;
      late final String responseText;
      try {
        responseText = await collectLlmOutput(
          response.stream,
          eventStream: eventStream,
          timeToFirstToken: pace.timeToFirstToken,
          minTokensPerSecond: eventStream ? pace.minTokensPerSecond : 0,
          onContent: emitter?.add,
        );
      } finally {
        emitter?.close();
        if (ownsClient) client.close();
      }
      if (scope?.isCancelled == true) return LyricsResult.empty();
      final int end = FlutterTimeline.now;
      final int requestElapsed = (end - start) ~/ 1000;
      AppLogger.debug('[LLM Translation] Request Elapsed: $requestElapsed ms');

      if (response.statusCode != 200) {
        AppLogger.debug(
          '[LLM Translation] Failed: ${response.statusCode} $responseText',
        );
        return LyricsResult.failure(
          source: 'LLM Translation',
          message: 'LLM HTTP ${response.statusCode}',
          translation: true,
          translationProvider: 'LLM Translation',
        );
      }

      String? content;
      if (eventStream) {
        content = responseText.trim();
      } else {
        final jsonResponse = jsonDecode(responseText);
        content = jsonResponse['choices']?[0]?['message']?['content']
            ?.toString()
            .trim();
      }

      // Strip <thought> / <think> blocks that some reasoning models emit
      // inline in delta.content.
      if (content != null) {
        content = stripLlmThoughtBlocks(content);
      }

      content = content?.trim();

      if (content == null || content.isEmpty) {
        return LyricsResult.failure(
          source: 'LLM Translation',
          message: 'LLM returned an empty response',
          translation: true,
          translationProvider: 'LLM Translation',
        );
      }

      // Handle SKIP response (case-insensitive and trimmed)
      if (content.toUpperCase() == 'SKIP') {
        return LyricsResult(
          lyrics: contentfulOriginalLyrics,
          source: 'SKIPPED',
          translation: false,
          translationInvalidatable: true,
        );
      }

      LyricsResult translated(List<Map<String, String>> rawTranslation) {
        return LyricsResult(
          lyrics: [],
          rawTranslation: rawTranslation,
          source: 'LLM Translation',
          language: targetLanguage,
          translation: true,
          translationInvalidatable: true,
          translationProvider: 'LLM Translation',
          translationContributor:
              'Model $model, Request Elapsed ${requestElapsed / 1000}s',
          translationContributors: [LyricsCredit(name: model)],
        );
      }

      dynamic translatedLines;
      dynamic jsonResponse;
      // Legacy JSON protocol: a model that ignores the line format, or an
      // endpoint that answers with one JSON body.
      try {
        jsonResponse = jsonDecode(content);
        translatedLines = jsonResponse['translation'];
      } catch (e) {
        try {
          // check if markdown codeblock present
          final codeblockPattern = RegExp(
            r'\`\`\`(?:.*)\n([\s\S]*?)\n\s*\`\`\`',
          );

          final match = codeblockPattern.allMatches(content);
          if (match.isNotEmpty) {
            // try every group until we found a valid response
            for (var m in match) {
              final codeblockContent = m.group(1);
              if (codeblockContent != null) {
                try {
                  jsonResponse = jsonDecode(codeblockContent);
                  translatedLines = jsonResponse['translation'];
                  if (translatedLines != null) {
                    break;
                  }
                } catch (e) {
                  continue;
                }
              }
            }
          }
        } catch (e) {
          AppLogger.debug(
            '[LLM Translation] Error: Model produced malformed JSON. Expected List or "SKIP", got $translatedLines',
          );
        }
      }

      // Line protocol: `line_<N><TAB><text>` per output line.
      if (translatedLines == null) {
        var lines = LlmLineParser.parseAll(content);
        if (lines.isEmpty) {
          // The JSON detector may have misread a header such as `[Chorus]` or
          // `{note}` as a JSON reply; parse it as line protocol regardless.
          lines = LlmLineParser.parseAll(content, detectJson: false);
        }
        final rawTranslation = llmRawTranslation(originals, lines);
        if (rawTranslation.isNotEmpty) {
          return translated(rawTranslation);
        }
      }

      // Handle SKIP response (case-insensitive and trimmed)
      if ((translatedLines is String &&
              translatedLines.toUpperCase() == 'SKIP') ||
          (translatedLines is Map<String, dynamic> &&
              translatedLines.isNotEmpty &&
              translatedLines.values.first.toString().toUpperCase() ==
                  'SKIP')) {
        return LyricsResult(
          lyrics: contentfulOriginalLyrics,
          source: 'SKIPPED',
          translation: false,
          translationInvalidatable: true,
        );
      }

      if (translatedLines is! Map<String, dynamic>) {
        AppLogger.debug(
          '[LLM Translation] Error: Model produced a malformed reply. Expected line_<N> lines, JSON, or "SKIP", got $translatedLines',
        );
        return LyricsResult.failure(
          source: 'LLM Translation',
          message: 'LLM returned a malformed reply',
          translation: true,
          translationProvider: 'LLM Translation',
        );
      }

      final List<Map<String, String>> rawTranslation = [];
      for (var item in translatedLines.entries) {
        final originalLine = linesToTranslate[item.key];
        if (originalLine == null) {
          continue; // pair fail?
        }
        rawTranslation.add({
          'original': originalLine,
          'translated': item.value,
        });
      }

      return translated(rawTranslation);
    } catch (e) {
      AppLogger.debug('[LLM Translation] Error: $e');
      return failureUnlessCancelled(
        e,
        scope: scope,
        source: 'LLM Translation',
        translation: true,
        translationProvider: 'LLM Translation',
      );
    }
  }
}

/// System prompt for the line protocol. The user message lists the lyrics as
/// `line_<N>: <text>`; the reply is one `line_<N><TAB><translation>` per line.
/// The Format section shows a real tab character, because a `<TAB>`
/// placeholder gets copied literally by some models.
const String llmTranslationSystemPrompt = '''
You are a professional translator specialized in song lyrics.

Requirements:
1. The output MUST follow the format defined below.
2. Preserve the poetic style, emotional tone, and rhythm.
3. If a line is empty or instrumental, output its key, then the TAB separator, then nothing after it.
4. You MUST NOT use Markdown formatting, code blocks, JSON, bullet points, or quotes. Output plain text lines only.
5. You MUST NOT add comments, notes, headings, or any other text.

Instructions:
1. Detect the source language of the lyrics.
2. If translation is not needed (eg. the source language is the same as the target language),
   you MUST ONLY return "SKIP".
3. If the source language is different from the target language,
   translate the lyrics to the target language following the format.

Format:
Input contains one line per lyric, the key and the original text separated by a colon:
  line_<N>: <Original Lyrics Text>
  ...more lines...
Output:
  - Translation: exactly one output line per input line, in the same order as the input.
    The key and the translation are separated by exactly ONE TAB character, not a colon:
    line_1\t<Translated Lyrics Text>
    line_2\t<Translated Lyrics Text>
    ...more lines...
    Replace <N> and <Translated Lyrics Text> with the real key number and the real
    translation. Do not copy the angle brackets, and never write the word "<TAB>";
    the separator is the literal tab character shown above.
  - Skip Translation (MUST ONLY return "SKIP"):
    SKIP
''';

/// Feeds streamed content into a [LlmLineParser] and reports completed lines
/// in coalesced batches: the first batch waits for the end of the current
/// event-loop turn, later ones at least [interval] after the previous batch.
class _PartialLineEmitter {
  _PartialLineEmitter({
    required this.onLines,
    required this.interval,
    required this.isCancelled,
  });

  final void Function(Map<int, String> lines) onLines;
  final Duration interval;
  final bool Function() isCancelled;

  final LlmLineParser _parser = LlmLineParser();
  final Map<int, String> _pending = {};
  final Stopwatch _sinceFlush = Stopwatch();
  Timer? _timer;
  bool _closed = false;

  void add(String content) {
    if (_closed) return;
    if (isCancelled()) {
      close();
      return;
    }
    final lines = _parser.add(content);
    if (lines.isEmpty) return;
    _pending.addAll(lines);
    if (_timer != null) return;
    var wait = Duration.zero;
    if (_sinceFlush.isRunning) {
      final elapsed = _sinceFlush.elapsed;
      if (elapsed < interval) wait = interval - elapsed;
    }
    _timer = Timer(wait, _flush);
  }

  void _flush() {
    _timer = null;
    if (_closed || _pending.isEmpty) return;
    if (isCancelled()) {
      close();
      return;
    }
    final batch = Map<int, String>.unmodifiable(_pending);
    _pending.clear();
    _sinceFlush
      ..reset()
      ..start();
    onLines(batch);
  }

  /// Stops reporting. Lines still pending are dropped: the final result
  /// replaces the partials anyway.
  void close() {
    _closed = true;
    _timer?.cancel();
    _timer = null;
    _pending.clear();
  }
}
