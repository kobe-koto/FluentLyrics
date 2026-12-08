import 'dart:async';
import 'dart:convert';

import 'package:fluent_lyrics/models/general_translation_request_data.dart';
import 'package:fluent_lyrics/models/setting.dart';
import 'package:fluent_lyrics/services/lyrics_request_scope.dart';
import 'package:fluent_lyrics/services/providers/llm_translation_service.dart';
import 'package:fluent_lyrics/services/settings_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

class _FakeSettingsService extends SettingsService {
  Setting<T> _s<T>(T value) =>
      Setting<T>(current: value, defaultValue: value, changed: false);

  @override
  Future<Setting<String>> getLlmApiEndpoint() async =>
      _s('https://llm.test/v1');

  @override
  Future<Setting<String>> getLlmApiKey() async => _s('key');

  @override
  Future<Setting<String>> getLlmModel() async => _s('test-model');

  @override
  Future<Setting<String>> getLlmReasoningEffort() async => _s('auto');

  @override
  Future<Setting<int>> getLlmTimeToFirstTokenSeconds() async => _s(0);

  @override
  Future<Setting<double>> getLlmMinTokensPerSecond() async => _s(0.0);
}

class _FakeClient extends http.BaseClient {
  _FakeClient(this.body, {this.contentType = 'text/event-stream'});

  final Stream<List<int>> body;
  final String contentType;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      body,
      200,
      headers: {'content-type': contentType},
    );
  }
}

String frame(String content) {
  return 'data: ${jsonEncode({
    'choices': [
      {
        'delta': {'content': content},
      },
    ],
  })}\n\n';
}

final _request = GeneralTranslationRequestData(
  title: 'Song',
  artist: const ['Artist'],
  album: 'Album',
  durationSeconds: 120,
  content: '[00:01.00]one\n[00:02.00]two\n[00:03.00]three',
);

Future<void> _pump() async {
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  test('streams coalesced lines, then returns the full result', () async {
    final body = StreamController<List<int>>();
    final service = LlmTranslationService(
      _FakeSettingsService(),
      partialInterval: const Duration(milliseconds: 30),
    );
    final batches = <Map<int, String>>[];
    final future = service.fetchTranslation(
      _request,
      'llm:Chinese',
      scope: LyricsRequestScope(client: _FakeClient(body.stream)),
      onLines: batches.add,
    );
    await _pump();

    body.add(utf8.encode(frame('line_1\t一\nline_')));
    await _pump();
    expect(batches, [
      {1: '一'},
    ]);

    // Two lines inside the throttle window arrive as one batch.
    body.add(utf8.encode(frame('2\t二\n')));
    body.add(utf8.encode(frame('line_3\t三\n')));
    await _pump();
    expect(batches, hasLength(1));
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(batches, [
      {1: '一'},
      {2: '二', 3: '三'},
    ]);

    body.add(utf8.encode('data: [DONE]\n\n'));
    final result = await future;
    await body.close();

    expect(result.translation, isTrue);
    expect(result.translationProvider, 'LLM Translation');
    expect(result.rawTranslation, [
      {'original': 'one', 'translated': '一'},
      {'original': 'two', 'translated': '二'},
      {'original': 'three', 'translated': '三'},
    ]);
    expect(batches, hasLength(2));
  });

  test('legacy JSON over SSE emits no partials but still parses', () async {
    final json = jsonEncode({
      'translation': {'line_1': '一', 'line_2': '二', 'line_3': '三'},
    });
    final payload = '${frame('$json\n')}data: [DONE]\n\n';
    final batches = <Map<int, String>>[];
    final result = await LlmTranslationService(_FakeSettingsService())
        .fetchTranslation(
          _request,
          'llm:Chinese',
          scope: LyricsRequestScope(
            client: _FakeClient(Stream.value(utf8.encode(payload))),
          ),
          onLines: batches.add,
        );

    expect(batches, isEmpty);
    expect(result.rawTranslation, hasLength(3));
  });

  test('non-SSE body emits no partials', () async {
    final payload = jsonEncode({
      'choices': [
        {
          'message': {'content': 'line_1\t一\nline_2\t二\nline_3\t三'},
        },
      ],
    });
    final batches = <Map<int, String>>[];
    final result = await LlmTranslationService(_FakeSettingsService())
        .fetchTranslation(
          _request,
          'llm:Chinese',
          scope: LyricsRequestScope(
            client: _FakeClient(
              Stream.value(utf8.encode(payload)),
              contentType: 'application/json',
            ),
          ),
          onLines: batches.add,
        );

    expect(batches, isEmpty);
    expect(result.rawTranslation, hasLength(3));
  });

  test('a section header first line still streams and parses', () async {
    final body = StreamController<List<int>>();
    final service = LlmTranslationService(
      _FakeSettingsService(),
      partialInterval: const Duration(milliseconds: 30),
    );
    final batches = <Map<int, String>>[];
    final future = service.fetchTranslation(
      _request,
      'llm:Chinese',
      scope: LyricsRequestScope(client: _FakeClient(body.stream)),
      onLines: batches.add,
    );
    await _pump();

    body.add(utf8.encode(frame('[Chorus]\nline_1\t一\n')));
    await _pump();
    expect(batches, [
      {1: '一'},
    ]);

    body.add(utf8.encode(frame('line_2\t二\nline_3\t三\n')));
    body.add(utf8.encode('data: [DONE]\n\n'));
    final result = await future;
    await body.close();

    expect(result.isFailure, isFalse);
    expect(result.rawTranslation, [
      {'original': 'one', 'translated': '一'},
      {'original': 'two', 'translated': '二'},
      {'original': 'three', 'translated': '三'},
    ]);
  });

  test('a literal <TAB> reply parses', () async {
    final payload =
        '${frame('line_1<TAB>一\nline_2<TAB>二\nline_3<TAB>三')}'
        'data: [DONE]\n\n';
    final result = await LlmTranslationService(_FakeSettingsService())
        .fetchTranslation(
          _request,
          'llm:Chinese',
          scope: LyricsRequestScope(
            client: _FakeClient(Stream.value(utf8.encode(payload))),
          ),
        );

    expect(result.rawTranslation, [
      {'original': 'one', 'translated': '一'},
      {'original': 'two', 'translated': '二'},
      {'original': 'three', 'translated': '三'},
    ]);
  });

  test('SKIP returns a skipped result', () async {
    final payload = '${frame('SKIP')}data: [DONE]\n\n';
    final result = await LlmTranslationService(_FakeSettingsService())
        .fetchTranslation(
          _request,
          'llm:Chinese',
          scope: LyricsRequestScope(
            client: _FakeClient(Stream.value(utf8.encode(payload))),
          ),
          onLines: (_) {},
        );

    expect(result.source, 'SKIPPED');
  });
}
