import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/utils/furigana_helper.dart';
import 'package:fluent_lyrics/utils/line_wide_sweep.dart';
import 'package:flutter_test/flutter_test.dart';

Duration ms(num v) => Duration(microseconds: (v * 1000).round());

WordSweep linear({
  double width = 100,
  double band = 20,
  num start = 0,
  num end = 1000,
}) => WordSweep(
  points: [(u: 0, time: ms(start)), (u: width, time: ms(end))],
  width: width,
  band: band,
);

LineWideWord word(String text, num start, num end, {String? reading}) =>
    LineWideWord(
      text: text,
      knots: [
        (offset: 0, time: ms(start)),
        (offset: text.length, time: ms(end)),
      ],
      reading: reading,
    );

LyricInlinePart part(String text, num start, num end) =>
    LyricInlinePart(startTime: ms(start), endTime: ms(end), text: text);

double tenPerUnit(String s) => s.length * 10.0;

void main() {
  group('WordSweep', () {
    test('I1: nothing lights before the start', () {
      final s = linear(start: 500, end: 1500);
      expect(s.phaseAt(ms(499.999)), SweepPhase.waiting);
      expect(s.frontAt(ms(400)), 0);
      // At the start the lead is clipped to zero, so u > 0 is still dark.
      final f = s.frontAt(ms(500));
      expect(f, 0);
      expect(s.brightness(0.001, f), 0);
    });

    test('I2: a pixel is at 50% when the timed front passes it', () {
      final s = linear();
      for (final t in [100, 250, 500, 900]) {
        final u = t / 10.0;
        expect(s.frontAt(ms(t)), closeTo(u, 1e-9));
        expect(s.brightness(u, s.frontAt(ms(t))), closeTo(0.5, 1e-9));
      }
    });

    test('I3: fully lit no later than finishMax after the end', () {
      // Slow last segment: the finish is capped at 150ms.
      final slow = linear(width: 10, end: 5000);
      expect(slow.phaseAt(ms(5149)), SweepPhase.band);
      expect(slow.phaseAt(ms(5150)), SweepPhase.lit);
      expect(slow.litAt, ms(5150));
      // Fast word: the finish runs at the word's own speed.
      final fast = linear(width: 100, end: 100); // 1px/ms, half band 10px
      expect(fast.litAt, ms(110));
    });

    test('I4: the front runs on at the last segment speed', () {
      final s = linear(); // 0.1px/ms, half band 10px -> 100ms finish
      expect(s.litAt, ms(1100));
      expect(s.frontAt(ms(1000)), closeTo(100, 1e-9));
      expect(s.frontAt(ms(1050)), closeTo(105, 1e-9));
      expect(s.frontAt(ms(1100)), closeTo(110, 1e-9));
      expect(s.frontAt(ms(2000)), closeTo(110, 1e-9));
      // Behind the trailing half the word is solid; the lead is gone.
      final f = s.frontAt(ms(1100));
      expect(s.brightness(100, f), 1);
    });

    test('ramp-in clips the lead to the distance travelled', () {
      final s = linear();
      final f = s.frontAt(ms(40)); // 4px in, half band is 10px
      expect(s.leadFor(f), closeTo(4, 1e-9));
      expect(s.brightness(6, f), closeTo(0.25, 1e-9));
      expect(s.brightness(8, f), 0);
      final later = s.frontAt(ms(500));
      expect(s.leadFor(later), 10);
      expect(s.brightness(later - 10, later), closeTo(1, 1e-9));
      expect(s.brightness(later + 5, later), closeTo(0.25, 1e-9));
    });

    test('zero and negative durations stretch to the minimum', () {
      final zero = linear(start: 1000, end: 1000);
      expect(zero.end, ms(1060));
      expect(zero.frontAt(ms(1030)), closeTo(50, 1e-6));
      final negative = linear(start: 1000, end: 800);
      expect(negative.start, ms(1000));
      expect(negative.end, ms(1060));
      final short = linear(start: 0, end: 30);
      expect(short.end, ms(60));
      expect(short.frontAt(ms(30)), closeTo(50, 1e-6));
    });

    test('knots make the front piecewise linear', () {
      final s = WordSweep(
        points: [
          (u: 0, time: ms(0)),
          (u: 50, time: ms(100)),
          (u: 100, time: ms(1100)),
        ],
        width: 100,
        band: 20,
      );
      expect(s.frontAt(ms(50)), closeTo(25, 1e-9));
      expect(s.frontAt(ms(600)), closeTo(75, 1e-9));
      expect(s.reachTime(25), ms(50));
      expect(s.reachTime(75), ms(600));
      // A time step at one offset holds the front still.
      final held = WordSweep(
        points: [
          (u: 0, time: ms(0)),
          (u: 50, time: ms(100)),
          (u: 50, time: ms(500)),
          (u: 100, time: ms(600)),
        ],
        width: 100,
        band: 20,
      );
      expect(held.frontAt(ms(300)), 50);
      expect(held.reachTime(50), ms(100));
    });

    test('out-of-order knot times are made non-decreasing', () {
      final s = WordSweep(
        points: [
          (u: 0, time: ms(500)),
          (u: 50, time: ms(200)),
          (u: 100, time: ms(1000)),
        ],
        width: 100,
        band: 20,
      );
      expect(s.start, ms(500));
      expect(s.frontAt(ms(500)), 50);
      expect(s.frontAt(ms(750)), closeTo(75, 1e-9));
    });

    test('a degenerate word lights whole at its start', () {
      final s = linear(width: 0.2);
      expect(s.whole, isTrue);
      expect(s.phaseAt(ms(-1)), SweepPhase.waiting);
      expect(s.phaseAt(ms(0)), SweepPhase.lit);
      final wrapped = WordSweep(
        points: [(u: 0, time: ms(0)), (u: 100, time: ms(1000))],
        width: 100,
        band: 20,
        whole: true,
      );
      expect(wrapped.phaseAt(ms(1)), SweepPhase.lit);
    });

    test('lift follows a spring that lands on 1', () {
      const k = 6.64;
      expect(lineWideLiftCurve(-0.1, k), 0);
      expect(lineWideLiftCurve(0, k), 0);
      expect(lineWideLiftCurve(1, k), 1);
      var last = 0.0;
      for (var i = 1; i <= 20; i++) {
        final v = lineWideLiftCurve(i / 20, k);
        expect(v, greaterThanOrEqualTo(last));
        last = v;
      }
      final s = linear();
      expect(s.liftAt(ms(100), ms(100)), 0);
      expect(s.liftAt(ms(550), ms(100)), 1);
      expect(s.liftAt(ms(325), ms(100)), inInclusiveRange(0.7, 0.95));
    });

    test('emphasis is a crest timed in slots of the grapheme', () {
      const c = LineWideSweepConfig.standard;
      final s = linear(end: 9000);
      const reach = 3000;
      const slot = 1000;
      final on = reach - (c.emphasisLeadSlots * slot).round();
      final end =
          on + ((c.emphasisOnSlots + c.emphasisFallSlots) * slot).round();
      double e(int t) => s.emphasisAt(ms(t), ms(reach), ms(slot));
      // Starts rising lead slots before the front reaches the centre.
      expect(e(on), 0);
      expect(e(on + 50), greaterThan(0));
      // Rises to about the top while held up, with at most a small pop.
      var peak = 0.0;
      var low = 0.0;
      for (var t = on; t <= end + 100; t += 5) {
        final v = e(t);
        if (v > peak) peak = v;
        if (v < low) low = v;
      }
      expect(peak, inInclusiveRange(0.95, 1.05));
      // Falls without dipping below rest, and ends exactly on time.
      expect(low, 0);
      expect(e(end - 10), greaterThan(0));
      expect(e(end), 0);
    });

    test('a longer slot stretches the crest in proportion', () {
      final s = linear(end: 9000);
      final reach = ms(3000);
      for (var x = -1.5; x <= 5.0; x += 0.05) {
        final short = s.emphasisAt(ms(3000 + x * 400), reach, ms(400));
        final long = s.emphasisAt(ms(3000 + x * 800), reach, ms(800));
        expect(long, closeTo(short, 1e-3), reason: 'at $x slots');
      }
    });

    test('crest slots are clamped and never start before the word', () {
      final s = linear(end: 6000);
      expect(
        s.emphasisAt(ms(2100), ms(2000), ms(50)),
        s.emphasisAt(ms(2100), ms(2000), ms(350)),
      );
      expect(
        s.emphasisAt(ms(2900), ms(2000), ms(5000)),
        s.emphasisAt(ms(2900), ms(2000), ms(1200)),
      );
      expect(s.emphasisAt(ms(-100), ms(50), ms(1000)), 0);
      expect(s.emphasisAt(ms(0), ms(50), ms(1000)), 0);
      expect(s.emphasisAt(ms(10), ms(50), ms(1000)), greaterThan(0));
    });
  });

  group('LineWideWord', () {
    test('long-note rule', () {
      expect(
        word('ああ', 0, 1000).isLongNote(LineWideSweepConfig.standard),
        true,
      );
      expect(
        word('ああ', 0, 999).isLongNote(LineWideSweepConfig.standard),
        false,
      );
      // 1000ms over 10 graphemes is only 100ms each.
      expect(
        word('abcdefghij', 0, 1000).isLongNote(LineWideSweepConfig.standard),
        false,
      );
      expect(
        word('  ', 0, 5000).isLongNote(LineWideSweepConfig.standard),
        false,
      );
      const c = LineWideSweepConfig.standard;
      expect(word('ああ', 0, 1000).longNoteAmount(c), closeTo(0.6, 1e-9));
      expect(word('ああ', 0, 1500).longNoteAmount(c), closeTo(0.8, 1e-9));
      expect(word('ああ', 0, 4000).longNoteAmount(c), 1);
      expect(word('ああ', 0, 500).longNoteAmount(c), 0);
    });

    test('equality is structural', () {
      expect(word('a', 0, 10), word('a', 0, 10));
      expect(word('a', 0, 10).hashCode, word('a', 0, 10).hashCode);
      expect(word('a', 0, 10) == word('a', 0, 11), isFalse);
      expect(word('a', 0, 10, reading: 'x') == word('a', 0, 10), isFalse);
    });
  });

  group('buildLineWideWords', () {
    test('plain parts map one to one', () {
      final words = buildLineWideWords(
        text: 'Hello world',
        parts: [part('Hello ', 0, 300), part('world', 300, 600)],
        measureWidth: tenPerUnit,
      );
      expect(words, [word('Hello ', 0, 300), word('world', 300, 600)]);
    });

    test('a part split by an annotation is timed proportionally', () {
      final words = buildLineWideWords(
        text: '青空に',
        parts: [part('青空に', 0, 900)],
        annotations: const [
          FuriganaAnnotation(start: 0, end: 2, reading: 'あおぞら'),
        ],
        measureWidth: tenPerUnit,
      );
      expect(words, [word('青空', 0, 600, reading: 'あおぞら'), word('に', 600, 900)]);
    });

    test('a block over several parts keeps each part speed', () {
      final words = buildLineWideWords(
        text: '青空月光です',
        parts: [
          part('青空', 0, 200),
          part('月光', 200, 1000),
          part('です', 1000, 1200),
        ],
        annotations: const [
          FuriganaAnnotation(start: 0, end: 4, reading: 'あおぞらげっこう'),
        ],
        measureWidth: tenPerUnit,
      );
      expect(words, hasLength(2));
      expect(words[0].text, '青空月光');
      expect(words[0].reading, 'あおぞらげっこう');
      expect(words[0].knots, [
        (offset: 0, time: ms(0)),
        (offset: 2, time: ms(200)),
        (offset: 4, time: ms(1000)),
      ]);
      expect(words[1], word('です', 1000, 1200));
    });

    test(
      'partial coverage holds the nearest timing, re-anchored by indexOf',
      () {
        // 'bc' does not match at offset 0, so it is re-anchored at 1.
        final words = buildLineWideWords(
          text: 'abc',
          parts: [part('bc', 100, 300)],
          annotations: const [
            FuriganaAnnotation(start: 0, end: 3, reading: 'x'),
          ],
          measureWidth: tenPerUnit,
        );
        expect(words, hasLength(1));
        expect(words.single.knots, [
          (offset: 0, time: ms(100)),
          (offset: 1, time: ms(100)),
          (offset: 3, time: ms(300)),
        ]);
      },
    );

    test('zero measured width falls back to code units', () {
      final words = buildLineWideWords(
        text: 'abcd',
        parts: [part('abcd', 0, 400)],
        annotations: const [FuriganaAnnotation(start: 1, end: 2, reading: 'x')],
        measureWidth: (_) => 0,
      );
      expect(words.map((w) => w.text), ['a', 'b', 'cd']);
      expect(words[0], word('a', 0, 100));
      expect(words[1], word('b', 100, 200, reading: 'x'));
      expect(words[2], word('cd', 200, 400));
    });
  });

  group('LineWideTimeline', () {
    final words = [
      word('one', 1000, 1300),
      word(' ', 1300, 1300),
      word('two', 2000, 2300),
    ];

    test('nextChangeAt sleeps between words and after the line', () {
      final t = LineWideTimeline(words);
      expect(t.nextChangeAt(ms(0)), ms(1000));
      expect(t.nextChangeAt(ms(1100)), ms(1100));
      // Settled at end + 450ms (the last lift).
      expect(t.nextChangeAt(ms(1749)), ms(1749));
      expect(t.nextChangeAt(ms(1750)), ms(2000));
      expect(t.nextChangeAt(ms(2749)), ms(2749));
      expect(t.nextChangeAt(ms(2750)), isNull);
      expect(t.activityAt(1, ms(1300)), WordActivity.settled);
    });

    test('a long note keeps ticking through its last crest', () {
      const c = LineWideSweepConfig.standard;
      final t = LineWideTimeline([word('ああ', 0, 2000)]);
      // The last crest lasts at most on + fall slots, and a slot is at most
      // the word's duration, clamped.
      final settle =
          ms(2000) +
          c.crestSlot(ms(2000)) * (c.emphasisOnSlots + c.emphasisFallSlots);
      final before = settle - ms(1);
      expect(t.nextChangeAt(before), before);
      expect(t.nextChangeAt(settle), isNull);
    });

    test('overlapping and out-of-order words are scheduled independently', () {
      final t = LineWideTimeline([
        word('b', 3000, 3200),
        word('a', 1000, 4000),
      ]);
      expect(t.nextChangeAt(ms(0)), ms(1000));
      expect(t.activityAt(0, ms(1500)), WordActivity.waiting);
      expect(t.activityAt(1, ms(1500)), WordActivity.active);
      expect(t.activityAt(0, ms(3100)), WordActivity.active);
      expect(t.activityAt(0, ms(3700)), WordActivity.settled);
      expect(t.activityAt(1, ms(3700)), WordActivity.active);
    });

    test('reduced motion never asks for a frame', () {
      final t = LineWideTimeline(words, reducedMotion: true);
      expect(t.nextChangeAt(ms(0)), ms(1000));
      expect(t.nextChangeAt(ms(1100)), ms(2000));
      expect(t.activityAt(0, ms(1000)), WordActivity.settled);
      expect(t.nextChangeAt(ms(2000)), isNull);
    });
  });

  group('buildLineWideChains', () {
    test('back-to-back CJK graphemes form one chain', () {
      final words = [
        word('青', 0, 300),
        word('空', 300, 600),
        word('に', 600, 900),
      ];
      expect(buildLineWideChains(words), [
        [0, 1, 2],
      ]);
    });

    test('a chain carries across gap words, which belong to none', () {
      final words = [
        word('one', 0, 300),
        word(' ', 300, 300),
        word('two', 300, 600),
      ];
      expect(buildLineWideChains(words), [
        [0, 2],
      ]);
    });

    test('a pause longer than chainGapMax breaks the chain', () {
      expect(buildLineWideChains([word('a', 0, 300), word('b', 450, 600)]), [
        [0, 1],
      ]);
      expect(buildLineWideChains([word('a', 0, 300), word('b', 451, 600)]), [
        [0],
        [1],
      ]);
    });

    test('an out-of-order word starts a new chain', () {
      expect(
        buildLineWideChains([word('b', 3000, 3200), word('a', 1000, 4000)]),
        [
          [0],
          [1],
        ],
      );
    });
  });

  group('LineWideTimeline chains', () {
    final words = [word('青', 0, 300), word('空', 300, 600), word('に', 600, 900)];

    test('a chained word wakes when the lead can reach it', () {
      final t = LineWideTimeline(words);
      // Its predecessor started, so the band lead may already be on it.
      expect(t.activityAt(1, ms(100)), WordActivity.active);
      expect(t.activityAt(2, ms(299)), WordActivity.waiting);
      expect(t.activityAt(2, ms(300)), WordActivity.active);
    });

    test('a chained word keeps ticking while the tail is still on it', () {
      final t = LineWideTimeline(words);
      // Own settle of the first word is 300 + 450; the next two graphemes
      // settle at 1350, which bounds how long the band tail lingers.
      expect(t.activityAt(0, ms(1000)), WordActivity.active);
      expect(t.activityAt(0, ms(1350)), WordActivity.settled);
      expect(t.nextChangeAt(ms(1349)), ms(1349));
      expect(t.nextChangeAt(ms(1350)), isNull);
    });

    test('reduced motion ignores chains', () {
      final t = LineWideTimeline(words, reducedMotion: true);
      expect(t.activityAt(1, ms(100)), WordActivity.waiting);
      expect(t.nextChangeAt(ms(0)), ms(300));
    });
  });

  group('LineWideClock', () {
    test('binds lazily and advances with frame time', () {
      final c = LineWideClock()..anchor(ms(1000), running: true);
      expect(c.positionAt(null), ms(1000));
      expect(c.positionAt(ms(50000)), ms(1000));
      expect(c.positionAt(ms(50250)), ms(1250));
    });

    test('shift moves without rewinding', () {
      final c = LineWideClock()
        ..anchor(ms(1000), frameTs: ms(0), running: true);
      expect(c.positionAt(ms(500)), ms(1500));
      c.shift(ms(250));
      expect(c.positionAt(ms(500)), ms(1750));
      c.shift(ms(-250));
      expect(c.positionAt(ms(600)), ms(1600));
    });

    test('pause freezes and resume continues from there', () {
      final c = LineWideClock()
        ..anchor(ms(1000), frameTs: ms(0), running: true);
      c.pause(ms(400));
      expect(c.isRunning, isFalse);
      expect(c.positionAt(ms(9000)), ms(1400));
      c.resume(ms(9000));
      expect(c.positionAt(ms(9100)), ms(1500));
    });
  });

  test('dim alpha falls monotonically from 1 to the dim level', () {
    expect(lineWideDimAlpha(0), 1);
    expect(lineWideDimAlpha(1), closeTo(0.4, 1e-9));
    var last = 1.0;
    for (var i = 1; i <= 50; i++) {
      final v = lineWideDimAlpha(i / 50);
      expect(v, lessThanOrEqualTo(last));
      last = v;
    }
  });
}
