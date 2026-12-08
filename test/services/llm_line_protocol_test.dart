import 'package:fluent_lyrics/services/providers/llm_line_protocol.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseLlmTranslatedLine', () {
    test('splits on the first TAB and keeps the rest verbatim', () {
      expect(parseLlmTranslatedLine('line_3\tA\tB: c'), (3, 'A\tB: c'));
    });

    test('accepts line N, line-N, colon, equals, and spaces', () {
      expect(parseLlmTranslatedLine('line 2: hello'), (2, 'hello'));
      expect(parseLlmTranslatedLine('line-4 = hi'), (4, 'hi'));
      expect(parseLlmTranslatedLine('LINE_5 你好'), (5, '你好'));
      expect(parseLlmTranslatedLine('line_6: a: b'), (6, 'a: b'));
    });

    test('bare key yields an empty translation', () {
      expect(parseLlmTranslatedLine('line_7\t'), (7, ''));
      expect(parseLlmTranslatedLine('line_7:'), (7, ''));
    });

    test('accepts decorated keys', () {
      expect(parseLlmTranslatedLine('"line_1"\t一'), (1, '一'));
      expect(parseLlmTranslatedLine('- line_2\t二'), (2, '二'));
      expect(parseLlmTranslatedLine('**line_3**\t三'), (3, '三'));
      expect(parseLlmTranslatedLine('> line_4: 四'), (4, '四'));
    });

    test('accepts a literal <TAB> or an escaped \\t as the delimiter', () {
      expect(parseLlmTranslatedLine('line_1<TAB>一'), (1, '一'));
      expect(parseLlmTranslatedLine('line_2 <tab> 二'), (2, '二'));
      expect(parseLlmTranslatedLine('line_3\\t三'), (3, '三'));
    });

    test('ignores unknown lines and line 0', () {
      expect(parseLlmTranslatedLine('Here is the translation:'), isNull);
      expect(parseLlmTranslatedLine('line_1abc'), isNull);
      expect(parseLlmTranslatedLine(''), isNull);
      expect(parseLlmTranslatedLine('line_0\tx'), isNull);
    });

    test('unwraps a JSON-ish quoted value', () {
      expect(parseLlmTranslatedLine('"line_1": "一",'), (1, '一'));
    });
  });

  group('LlmLineParser', () {
    test('buffers a line split across chunks', () {
      final parser = LlmLineParser();
      expect(parser.add('line_1\tHel'), isEmpty);
      expect(parser.add('lo\nline_2\tWor'), {1: 'Hello'});
      expect(parser.add('ld\n'), {2: 'World'});
      expect(parser.close(), isEmpty);
      expect(parser.lines, {1: 'Hello', 2: 'World'});
    });

    test('close flushes a trailing line without newline', () {
      final parser = LlmLineParser();
      parser.add('line_1\ta\nline_2\tb');
      expect(parser.close(), {2: 'b'});
    });

    test('handles CRLF', () {
      expect(LlmLineParser.parseAll('line_1\ta\r\nline_2\tb\r\n'), {
        1: 'a',
        2: 'b',
      });
    });

    test('strips code fences', () {
      expect(LlmLineParser.parseAll('```text\nline_1\ta\nline_2\tb\n```\n'), {
        1: 'a',
        2: 'b',
      });
    });

    test('strips thought blocks spanning lines', () {
      expect(
        LlmLineParser.parseAll(
          '<thought>line_1\tno\nstill</thought>\nline_1\tyes',
        ),
        {1: 'yes'},
      );
    });

    test('strips <think> blocks too', () {
      expect(
        LlmLineParser.parseAll('<think>\nline_1\tdraft\n</think>\nline_1\t一'),
        {1: '一'},
      );
      expect(LlmLineParser.parseAll('<think>line_1\tdraft</think>line_2\t二'), {
        2: '二',
      });
    });

    test('a section header first line is not JSON', () {
      for (final header in [
        '[Chorus]',
        '[Verse 1]',
        '[Translation to Chinese]',
        '{note}',
      ]) {
        expect(LlmLineParser.parseAll('$header\nline_1\t一\nline_2\t二'), {
          1: '一',
          2: '二',
        }, reason: header);
      }
    });

    test('a real JSON reply is still detected', () {
      expect(LlmLineParser.parseAll('{\n"translation": {}\n}'), isEmpty);
      expect(LlmLineParser.parseAll('{\n'), isEmpty);
      expect(LlmLineParser.parseAll('[\n{"line_1": "一"}\n]'), isEmpty);
    });

    test('detectJson: false parses a JSON-looking reply as lines', () {
      expect(
        LlmLineParser.parseAll(
          '{\n"line_1": "一",\n"line_2": "二"\n}',
          detectJson: false,
        ),
        {1: '一', 2: '二'},
      );
    });

    test('last duplicate wins', () {
      expect(LlmLineParser.parseAll('line_1\ta\nline_1\tb\n'), {1: 'b'});
    });

    test('detects JSON and emits nothing', () {
      final parser = LlmLineParser();
      expect(parser.add('{"translation": {\n'), isEmpty);
      expect(parser.add('"line_1": "a"\n}}\n'), isEmpty);
      expect(parser.isJson, isTrue);
      expect(
        LlmLineParser.parseAll('```json\n{"translation":{}}\n```'),
        isEmpty,
      );
    });

    test('SKIP yields no lines', () {
      expect(LlmLineParser.parseAll('SKIP'), isEmpty);
    });
  });

  test('llmRawTranslation orders by line and drops unknown numbers', () {
    expect(llmRawTranslation(['a', 'b'], {2: 'B', 1: 'A', 9: 'X'}), [
      {'original': 'a', 'translated': 'A'},
      {'original': 'b', 'translated': 'B'},
    ]);
  });

  test('a skipped line keeps its position with an empty translation', () {
    expect(llmRawTranslation(['a', 'b', 'c'], {3: 'C'}), [
      {'original': 'a', 'translated': ''},
      {'original': 'b', 'translated': ''},
      {'original': 'c', 'translated': 'C'},
    ]);
    expect(llmRawTranslation(['a', 'b', 'c'], {1: 'A', 3: 'C'}), [
      {'original': 'a', 'translated': 'A'},
      {'original': 'b', 'translated': ''},
      {'original': 'c', 'translated': 'C'},
    ]);
  });

  test('llmRawTranslation is empty without a usable line number', () {
    expect(llmRawTranslation(['a'], {}), isEmpty);
    expect(llmRawTranslation(['a'], {5: 'E'}), isEmpty);
  });

  test('stripLlmThoughtBlocks removes blocks and trailing reasoning', () {
    expect(
      stripLlmThoughtBlocks('<thought>\nline_1\tx\n</thought>\nline_1\ty'),
      '\n\nline_1\ty',
    );
    expect(stripLlmThoughtBlocks('line_1\ty\n<think>still'), 'line_1\ty\n');
  });

  test('llmOriginalLines keeps contentful lines in order', () {
    expect(llmOriginalLines('[00:01.00]one\n[00:02.00]\n[00:03.00]two'), [
      'one',
      'two',
    ]);
  });
}
