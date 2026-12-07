import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Lyric.effectiveEndTime', () {
    LyricInlinePart part(int start, int end) => LyricInlinePart(
      startTime: Duration(milliseconds: start),
      endTime: Duration(milliseconds: end),
      text: 'x',
    );

    test('is endTime when there are no background parts', () {
      final lyric = Lyric(
        startTime: Duration.zero,
        endTime: const Duration(milliseconds: 1000),
        text: 'a',
      );
      expect(lyric.effectiveEndTime, const Duration(milliseconds: 1000));
    });

    test('is null with no endTime and no background parts', () {
      final lyric = Lyric(startTime: Duration.zero, text: 'a');
      expect(lyric.effectiveEndTime, isNull);
    });

    test('is the later of endTime and the last background end', () {
      final lyric = Lyric(
        startTime: Duration.zero,
        endTime: const Duration(milliseconds: 1000),
        text: 'a',
        backgroundParts: [part(200, 1500), part(100, 400)],
      );
      expect(lyric.effectiveEndTime, const Duration(milliseconds: 1500));
    });

    test('falls back to the background end when endTime is null', () {
      final lyric = Lyric(
        startTime: Duration.zero,
        text: 'a',
        backgroundParts: [part(100, 400), part(400, 900)],
      );
      expect(lyric.effectiveEndTime, const Duration(milliseconds: 900));
    });
  });
}
