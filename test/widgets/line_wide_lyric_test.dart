import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/utils/furigana_helper.dart';
import 'package:fluent_lyrics/utils/line_wide_sweep.dart';
import 'package:fluent_lyrics/widgets/line_wide_lyric.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Duration ms(int v) => Duration(milliseconds: v);

LyricInlinePart part(String text, int start, int end) =>
    LyricInlinePart(startTime: ms(start), endTime: ms(end), text: text);

// The test font draws every glyph as a 1em square, so at 36px 'one' is 108px
// of ink and its graphemes centre at 18, 54 and 90px.
final _threeWords = [
  part('one ', 0, 300),
  part('two ', 300, 600),
  part('three', 600, 900),
];

final _gapped = [part('Hello ', 0, 300), part('world', 2000, 2300)];

Widget harness({
  required Duration position,
  bool isPlaying = true,
  bool isHighlighted = true,
  int generation = 0,
  List<LyricInlinePart>? parts,
  String? text,
  List<FuriganaAnnotation>? annotations,
  bool disableAnimations = false,
  double devicePixelRatio = 1,
  double top = 0,
  TextStyle? style,
}) {
  final effectiveParts = parts ?? _threeWords;
  return MediaQuery(
    data: MediaQueryData(
      disableAnimations: disableAnimations,
      devicePixelRatio: devicePixelRatio,
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: EdgeInsets.only(top: top),
          child: LineWideLyric(
            text: text ?? effectiveParts.map((p) => p.text).join(),
            parts: effectiveParts,
            annotations: annotations,
            style:
                style ??
                const TextStyle(
                  fontSize: 36,
                  color: Color(0xFFFFFFFF),
                  height: 1.2,
                ),
            annotationStyle: annotations == null
                ? null
                : const TextStyle(fontSize: 15, color: Color(0x99FFFFFF)),
            adjustedPosition: position,
            isPlaying: isPlaying,
            resyncGeneration: generation,
            isHighlighted: isHighlighted,
          ),
        ),
      ),
    ),
  );
}

List<RenderLineWideWord> words(WidgetTester tester) =>
    tester.allRenderObjects.whereType<RenderLineWideWord>().toList();

RenderLineWideWord wordOf(WidgetTester tester, String text) =>
    words(tester).singleWhere((w) => w.debugText == text);

int ticking(WidgetTester tester) => tester.binding.transientCallbackCount;

void main() {
  group('clock and scheduling', () {
    testWidgets('the clock advances with frame time', (tester) async {
      await tester.pumpWidget(harness(position: Duration.zero));
      await tester.pump(ms(150));
      final one = wordOf(tester, 'one ');
      expect(one.debugPhase, SweepPhase.band);
      expect(one.debugFront, closeTo(54, 0.5));
      await tester.pump(ms(100));
      expect(one.debugFront, closeTo(90, 0.5));
    });

    testWidgets('sleeps in gaps and after the line, wakes at the next start', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: Duration.zero, parts: _gapped));
      expect(ticking(tester), greaterThan(0));
      // Word one settles at 300 + 450ms.
      await tester.pump(ms(800));
      expect(ticking(tester), 0);
      final world = wordOf(tester, 'world');
      expect(world.debugPhase, SweepPhase.waiting);
      await tester.pump(ms(1250)); // 2050ms
      expect(world.debugPhase, SweepPhase.band);
      expect(world.debugFront, closeTo(30, 0.5));
      expect(ticking(tester), greaterThan(0));
      await tester.pump(ms(1000));
      await tester.pump(ms(16));
      expect(world.debugPhase, SweepPhase.lit);
      expect(ticking(tester), 0);
    });

    testWidgets('an offset nudge shifts instead of rewinding', (tester) async {
      await tester.pumpWidget(harness(position: Duration.zero));
      await tester.pump(ms(200));
      // Same generation, position +250ms: an offset tap, not a resync.
      await tester.pumpWidget(harness(position: ms(250)));
      expect(wordOf(tester, 'one ').debugPhase, SweepPhase.lit);
      // 450ms: 150ms into 'two ' (108px over 300ms).
      expect(wordOf(tester, 'two ').debugFront, closeTo(54, 0.5));
    });

    testWidgets('a resync re-anchors', (tester) async {
      await tester.pumpWidget(harness(position: Duration.zero));
      await tester.pump(ms(200));
      await tester.pumpWidget(harness(position: ms(100), generation: 1));
      expect(wordOf(tester, 'one ').debugFront, closeTo(36, 0.5));
      // A resync to the same position (double-tap replay) re-anchors too.
      await tester.pump(ms(100));
      await tester.pumpWidget(harness(position: ms(100), generation: 2));
      expect(wordOf(tester, 'one ').debugFront, closeTo(36, 0.5));
    });

    testWidgets('pause freezes and resume continues', (tester) async {
      await tester.pumpWidget(harness(position: Duration.zero));
      await tester.pump(ms(200));
      await tester.pumpWidget(
        harness(position: Duration.zero, isPlaying: false),
      );
      final one = wordOf(tester, 'one ');
      expect(one.debugFront, closeTo(72, 0.5));
      await tester.pump(ms(500));
      expect(one.debugFront, closeTo(72, 0.5));
      expect(ticking(tester), 0);
      await tester.pumpWidget(harness(position: Duration.zero));
      await tester.pump(ms(50));
      expect(one.debugFront, closeTo(90, 0.5));
    });

    testWidgets('rows that are not highlighted never tick', (tester) async {
      await tester.pumpWidget(
        harness(position: Duration.zero, isHighlighted: false),
      );
      final before = [for (final w in words(tester)) w.debugPaintCount];
      expect(ticking(tester), 0);
      await tester.pump(ms(100));
      await tester.pump(ms(100));
      expect(ticking(tester), 0);
      expect([for (final w in words(tester)) w.debugPaintCount], before);
    });

    testWidgets('a same-text lyric swap picks up the new timings', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: Duration.zero));
      final swapped = [
        part('one ', 1000, 1300),
        part('two ', 1300, 1600),
        part('three', 1600, 1900),
      ];
      await tester.pumpWidget(harness(position: Duration.zero, parts: swapped));
      final one = wordOf(tester, 'one ');
      expect(one.debugKnots.first.time, ms(1000));
      expect(one.debugPhase, SweepPhase.waiting);
    });
  });

  group('highlight flip', () {
    testWidgets('a row handed off early still finishes its last word', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: ms(300)));
      await tester.pump(ms(100));
      // Lead-in: the row loses the highlight 500ms before 'three' ends.
      await tester.pumpWidget(harness(position: ms(300), isHighlighted: false));
      final three = wordOf(tester, 'three');
      final before = three.debugFront;
      await tester.pump(ms(250));
      expect(three.debugFront, greaterThan(before));
      await tester.pump(ms(700));
      await tester.pump(ms(16));
      expect(three.debugPhase, SweepPhase.lit);
      expect(ticking(tester), 0);
    });
    testWidgets('flip out raises the dim alpha monotonically', (tester) async {
      await tester.pumpWidget(
        harness(position: Duration.zero, isPlaying: false),
      );
      final three = wordOf(tester, 'three');
      expect(three.debugDimAlpha, closeTo(0.4, 1e-9));
      await tester.pumpWidget(
        harness(
          position: Duration.zero,
          isPlaying: false,
          isHighlighted: false,
        ),
      );
      var last = three.debugDimAlpha;
      for (var i = 0; i < 60; i++) {
        await tester.pump(ms(16));
        final now = three.debugDimAlpha;
        expect(now, greaterThanOrEqualTo(last));
        expect(now - last, lessThanOrEqualTo(0.15));
        last = now;
      }
      expect(last, 1);
      expect(ticking(tester), 0);
    });

    testWidgets('flip in keeps lit words lit and dims the rest smoothly', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(position: ms(450), isPlaying: false, isHighlighted: false),
      );
      await tester.pumpWidget(harness(position: ms(450), isPlaying: false));
      final one = wordOf(tester, 'one ');
      final three = wordOf(tester, 'three');
      var last = three.debugDimAlpha;
      for (var i = 0; i < 40; i++) {
        await tester.pump(ms(16));
        expect(one.debugPhase, SweepPhase.lit);
        final now = three.debugDimAlpha;
        expect(now, lessThanOrEqualTo(last));
        // Steepest on the first frames, where the row is still fading in.
        expect(last - now, lessThanOrEqualTo(0.2));
        last = now;
      }
      expect(last, closeTo(0.4, 1e-9));
    });
  });

  group('reduced motion', () {
    testWidgets('words light whole at their start without ticking', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(position: Duration.zero, disableAnimations: true),
      );
      expect(ticking(tester), 0);
      final two = wordOf(tester, 'two ');
      expect(wordOf(tester, 'one ').debugPhase, SweepPhase.lit);
      expect(wordOf(tester, 'one ').debugLiftOf(0), 0);
      expect(two.debugPhase, SweepPhase.waiting);
      await tester.pump(ms(310));
      expect(two.debugPhase, SweepPhase.lit);
      expect(ticking(tester), 0);
      expect(two.debugRunCount, 1);
    });

    testWidgets('the flip is instant', (tester) async {
      await tester.pumpWidget(
        harness(position: Duration.zero, disableAnimations: true),
      );
      await tester.pumpWidget(
        harness(
          position: Duration.zero,
          isHighlighted: false,
          disableAnimations: true,
        ),
      );
      expect(wordOf(tester, 'three').debugDimAlpha, 1);
    });
  });

  testWidgets('each word is read once', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(harness(position: ms(450), isPlaying: false));
    final labels = <String>[];
    void visit(SemanticsNode node) {
      labels.add(node.label);
      node.visitChildren((child) {
        visit(child);
        return true;
      });
    }

    visit(tester.getSemantics(find.byType(LineWideLyric)));
    final all = labels.join('|');
    expect(RegExp('three').allMatches(all), hasLength(1));
    expect(RegExp('one').allMatches(all), hasLength(1));
    handle.dispose();
  });

  testWidgets('furigana splits a part proportionally and keeps the baseline', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        position: Duration.zero,
        isPlaying: false,
        text: '青空に',
        parts: [part('青空に', 0, 900)],
        annotations: const [
          FuriganaAnnotation(start: 0, end: 2, reading: 'あおぞら'),
        ],
      ),
    );
    final base = wordOf(tester, '青空');
    final ni = wordOf(tester, 'に');
    expect(base.debugKnots.last.time, ms(600));
    expect(ni.debugKnots.first.time, ms(600));
    expect(find.text('あおぞら'), findsOneWidget);
    // Same style and height, so equal bottoms mean a shared baseline.
    double bottom(RenderLineWideWord w) =>
        w.localToGlobal(Offset(0, w.size.height)).dy;
    expect(bottom(base), closeTo(bottom(ni), 0.5));
  });

  testWidgets('dry layout and baselines match the real layout', (tester) async {
    await tester.pumpWidget(harness(position: Duration.zero));
    for (final w in words(tester)) {
      final c = w.constraints;
      expect(w.getDryLayout(c), w.size);
      expect(w.getDryBaseline(c, TextBaseline.alphabetic), _actualBaseline(w));
      expect(w.getMaxIntrinsicWidth(double.infinity), w.size.width);
    }
  });

  testWidgets('only a word under the band opens a layer', (tester) async {
    await tester.pumpWidget(harness(position: ms(150), isPlaying: false));
    expect(wordOf(tester, 'one '), paintsExactlyCountTimes(#saveLayer, 1));
    expect(wordOf(tester, 'two '), paintsExactlyCountTimes(#saveLayer, 0));
    await tester.pumpWidget(harness(position: ms(2000), isPlaying: false));
    expect(wordOf(tester, 'one '), paintsExactlyCountTimes(#saveLayer, 0));
  });

  group('lift', () {
    testWidgets('buffet keeps the tip of the second f throughout the lift', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final loader = FontLoader('Outfit')
          ..addFont(
            rootBundle.load('assets/fonts/Outfit/VariableFont_wght.ttf'),
          );
        await loader.load();
      });
      const style = TextStyle(
        fontFamily: 'Outfit',
        fontSize: 80,
        fontWeight: FontWeight.w800,
        color: Colors.white,
        height: 1.2,
      );
      final parts = [part('buffet', 0, 600)];
      Future<int> tipAt(int time) async {
        await tester.pumpWidget(
          harness(
            position: ms(time),
            isPlaying: false,
            parts: parts,
            style: style,
          ),
        );
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.descendant(
            of: find.byType(LineWideLyric),
            matching: find.byType(RepaintBoundary),
          ),
        );
        return (await tester.runAsync(() async {
          final image = await boundary.toImage();
          final width = image.width;
          final pixels = (await image.toByteData())!;
          image.dispose();
          for (var column = 175; column >= 120; column--) {
            for (var row = 0; row < 28; row++) {
              if (pixels.getUint8((row * width + column) * 4 + 3) > 60) {
                return column;
              }
            }
          }
          fail('No ink at the top of the second f');
        }))!;
      }

      final settled = await tipAt(1200);
      for (final time in [
        -1,
        for (var frame = 0; frame <= 100; frame++) frame * 8,
      ]) {
        expect(await tipAt(time), closeTo(settled, 1), reason: 'at ${time}ms');
      }
    });

    // 'one' graphemes are reached at 50, 150 and 250ms; full lift is 0.05em,
    // 1.8px, which settles on 2 whole physical pixels at the harness's DPR 1.
    testWidgets('each grapheme lifts after the front reaches it', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: ms(40), isPlaying: false));
      final one = wordOf(tester, 'one ');
      expect(one.debugLiftOf(0), 0);
      await tester.pumpWidget(harness(position: ms(200), isPlaying: false));
      final a = one.debugLiftOf(0);
      final b = one.debugLiftOf(1);
      final c = one.debugLiftOf(2);
      expect(a, lessThan(b));
      expect(b, lessThan(c));
      expect(c, 0);
      await tester.pumpWidget(harness(position: ms(500), isPlaying: false));
      expect(one.debugLiftOf(0), -2);
    });

    testWidgets('a settled word is one run with no clip', (tester) async {
      await tester.pumpWidget(harness(position: ms(2000), isPlaying: false));
      final one = wordOf(tester, 'one ');
      expect(one, paintsExactlyCountTimes(#clipRect, 0));
      expect(one.debugRunCount, 1);
      expect(one.debugLiftOf(2), -2);
    });

    testWidgets('lift eases down with the row after the highlight is lost', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: ms(2000), isPlaying: false));
      final one = wordOf(tester, 'one ');
      await tester.pumpWidget(
        harness(position: ms(2000), isPlaying: false, isHighlighted: false),
      );
      var last = one.debugLiftOf(0);
      for (var i = 0; i < 60; i++) {
        await tester.pump(ms(16));
        final now = one.debugLiftOf(0);
        expect(now, greaterThanOrEqualTo(last));
        last = now;
      }
      expect(last, 0);
    });

    testWidgets('gaining the highlight mid-line does not snap the lift', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(position: ms(2000), isPlaying: false, isHighlighted: false),
      );
      final one = wordOf(tester, 'one ');
      expect(one.debugLiftOf(0), 0);
      await tester.pumpWidget(harness(position: ms(2000), isPlaying: false));
      await tester.pump(ms(16));
      expect(one.debugLiftOf(0), greaterThan(-1.0));
      await tester.pump(ms(600));
      expect(one.debugLiftOf(0), -2);
    });

    testWidgets('a settled lift lands on whole physical pixels', (
      tester,
    ) async {
      for (final dpr in [1.0, 1.25, 2.0, 2.75, 3.0]) {
        await tester.pumpWidget(
          harness(position: ms(2000), isPlaying: false, devicePixelRatio: dpr),
        );
        final one = wordOf(tester, 'one ');
        final px = one.debugLiftOf(0) * dpr;
        expect(px, closeTo(px.roundToDouble(), 1e-9), reason: 'dpr $dpr');
        expect(one.debugLiftOf(0), closeTo(-1.8, 0.5 / dpr));
        expect(one, paintsExactlyCountTimes(#skew, 0));
      }
    });

    testWidgets('a lift in motion starts and ends on the snapped baseline', (
      tester,
    ) async {
      for (final (dpr, top) in [
        (1.0, 0.3),
        (1.0, 0.7),
        (1.25, 0.1),
        (3.0, 0.5),
      ]) {
        await tester.pumpWidget(
          harness(
            position: ms(200),
            isPlaying: false,
            devicePixelRatio: dpr,
            top: top,
          ),
        );
        final one = wordOf(tester, 'one ');
        final snap = one.debugSnapOffset;
        // The paragraph draws on its baseline rounded to a logical pixel.
        final baseline = (one.debugScalePivotY + 0.5).floorToDouble();
        final y = (one.localToGlobal(Offset(0, baseline)).dy + snap) * dpr;
        expect(y, closeTo(y.roundToDouble(), 1e-9), reason: 'dpr $dpr');
        expect(snap.abs(), lessThanOrEqualTo(0.5 / dpr + 1e-9));
      }
    });

    testWidgets('only a lift in motion is drawn off the pixel grid', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: ms(40), isPlaying: false));
      final one = wordOf(tester, 'one ');
      expect(one, paintsExactlyCountTimes(#skew, 0));
      await tester.pumpWidget(harness(position: ms(200), isPlaying: false));
      expect(one.debugLiftOf(0), lessThan(0));
      expect(one.debugLiftOf(0), greaterThan(-2));
      expect(one, isNot(paintsExactlyCountTimes(#skew, 0)));
      await tester.pumpWidget(harness(position: ms(2000), isPlaying: false));
      expect(one, paintsExactlyCountTimes(#skew, 0));
    });

    testWidgets('reduced motion does not lift', (tester) async {
      await tester.pumpWidget(
        harness(position: ms(2000), isPlaying: false, disableAnimations: true),
      );
      expect(wordOf(tester, 'one ').debugLiftOf(0), 0);
    });
  });

  group('long-note emphasis', () {
    final longLine = [part('ああ', 0, 2000), part('b', 2000, 2100)];

    testWidgets('only a long held word is a long note', (tester) async {
      await tester.pumpWidget(
        harness(position: Duration.zero, isPlaying: false, parts: longLine),
      );
      expect(wordOf(tester, 'ああ').debugIsLongNote, isTrue);
      expect(wordOf(tester, 'b').debugIsLongNote, isFalse);
    });

    // 'ああ' is 72px of ink over 2000ms: each grapheme's slot is 1000ms and
    // the front reaches their centres at 500ms and 1500ms. Full lift is
    // 0.05em, plus 0.04em at the crest. Timings come from the config, so the
    // test checks the order of the crests rather than exact times.
    testWidgets('a crest swells, raises and lights each grapheme in turn', (
      tester,
    ) async {
      const c = LineWideSweepConfig.standard;
      await tester.pumpWidget(
        harness(position: Duration.zero, parts: longLine),
      );
      final long = wordOf(tester, 'ああ');
      final short = wordOf(tester, 'b');
      final first = <int?>[null, null];
      final last = <int?>[null, null];
      var peak = 1.0;
      var highest = 0.0;
      final crestEnd =
          1500 + ((c.emphasisOnSlots + c.emphasisFallSlots) * 1000).round();
      for (var t = 50; t <= crestEnd + 200; t += 50) {
        await tester.pump(ms(50));
        for (final g in [0, 1]) {
          final scale = long.debugScaleOf(g);
          if (scale > 1) {
            first[g] ??= t;
            last[g] = t;
          }
          peak = peak > scale ? peak : scale;
          final lift = long.debugLiftOf(g);
          highest = highest < lift ? highest : lift;
          expect(long.debugGlowOf(g), inInclusiveRange(0, 1));
        }
        expect(short.debugScaleOf(0), 1);
        expect(short.debugGlowOf(0), 0);
      }
      // A wave: the first grapheme's crest starts and ends before the second.
      expect(first[0], lessThan(first[1]!));
      expect(last[0], lessThan(last[1]!));
      expect(peak, greaterThan(1.03));
      expect(peak, lessThanOrEqualTo(1.045));
      expect(highest, lessThan(-3.0));
      for (final g in [0, 1]) {
        expect(long.debugScaleOf(g), 1);
        expect(long.debugGlowOf(g), 0);
        expect(long.debugLiftOf(g), -2);
      }
      // The ticker stops at the timeline's conservative tail.
      final settle =
          2000 +
          (c.crestSlot(ms(2000)) * (c.emphasisOnSlots + c.emphasisFallSlots))
              .inMilliseconds;
      await tester.pump(ms(settle + 100 - crestEnd - 200));
      expect(ticking(tester), 0);
    });

    testWidgets('swells from the baseline, not the centre', (tester) async {
      await tester.pumpWidget(
        harness(position: ms(1000), isPlaying: false, parts: longLine),
      );
      final long = wordOf(tester, 'ああ');
      expect(long.debugScaleOf(0), greaterThan(1));
      expect(long, isNot(paintsExactlyCountTimes(#skew, 0)));
      expect(long.debugScalePivotY, _actualBaseline(long));
      expect(long.debugScalePivotY, greaterThan(long.size.height / 2));
    });

    testWidgets('a glowing word adds one glow layer to the band', (
      tester,
    ) async {
      await tester.pumpWidget(
        harness(position: ms(800), isPlaying: false, parts: longLine),
      );
      final long = wordOf(tester, 'ああ');
      expect(long.debugGlowOf(0), greaterThan(0));
      expect(long.debugPhase, SweepPhase.band);
      expect(long, paintsExactlyCountTimes(#saveLayer, 2));
      // A word that never glows opens only the band.
      await tester.pumpWidget(
        harness(position: ms(2050), isPlaying: false, parts: longLine),
      );
      final short = wordOf(tester, 'b');
      expect(short.debugPhase, SweepPhase.band);
      expect(short, paintsExactlyCountTimes(#saveLayer, 1));
    });

    testWidgets('the ticker sleeps once the long note has settled', (
      tester,
    ) async {
      const c = LineWideSweepConfig.standard;
      final settle =
          ms(2000) +
          c.crestSlot(ms(2000)) * (c.emphasisOnSlots + c.emphasisFallSlots);
      await tester.pumpWidget(
        harness(position: Duration.zero, parts: [part('ああ', 0, 2000)]),
      );
      await tester.pump(settle - ms(100));
      expect(ticking(tester), greaterThan(0));
      await tester.pump(ms(200));
      expect(ticking(tester), 0);
    });

    testWidgets('reduced motion has no emphasis', (tester) async {
      await tester.pumpWidget(
        harness(
          position: ms(1000),
          isPlaying: false,
          parts: longLine,
          disableAnimations: true,
        ),
      );
      final long = wordOf(tester, 'ああ');
      expect(long.debugScaleOf(0), 1);
      expect(long.debugGlowOf(0), 0);
    });
  });

  group('performance', () {
    final six = [
      for (var i = 0; i < 6; i++) part('w$i ', i * 300, i * 300 + 300),
    ];

    testWidgets('playing repaints only active words, with no rebuilds', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: Duration.zero, parts: six));
      await tester.pump(ms(16));
      final all = words(tester);
      final layouts = [for (final w in all) w.debugLayoutCount];
      final paints = all.fold<int>(0, (sum, w) => sum + w.debugPaintCount);
      var rebuilds = 0;
      debugOnRebuildDirtyWidget = (_, _) => rebuilds++;
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      for (var i = 0; i < 10; i++) {
        await tester.pump(ms(16));
      }
      debugOnRebuildDirtyWidget = null;
      expect(rebuilds, 0);
      expect([for (final w in all) w.debugLayoutCount], layouts);
      final painted =
          all.fold<int>(0, (sum, w) => sum + w.debugPaintCount) - paints;
      expect(painted, greaterThan(0));
      expect(painted, lessThanOrEqualTo(30));
      for (final layer in tester.layers) {
        expect(layer, isNot(isA<ShaderMaskLayer>()));
        expect(layer, isNot(isA<OpacityLayer>()));
      }
    });

    testWidgets('a settled line paints nothing and does not tick', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: Duration.zero, parts: six));
      await tester.pump(ms(1800 + 800));
      expect(ticking(tester), 0);
      final all = words(tester);
      final paints = [for (final w in all) w.debugPaintCount];
      for (var i = 0; i < 5; i++) {
        await tester.pump(ms(16));
      }
      expect([for (final w in all) w.debugPaintCount], paints);
    });
  });

  group('chained band', () {
    // Three CJK graphemes back to back: 36px of ink each, band 0.6em = 21.6px.
    final cjk = [part('青', 0, 300), part('空', 300, 600), part('に', 600, 900)];

    testWidgets('the lead reaches the next grapheme before it starts', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: Duration.zero, parts: cjk));
      await tester.pump(ms(250));
      // Chain front at 30px: 6px short of the boundary, lead 10.8px past it.
      final sora = wordOf(tester, '空');
      expect(sora.debugPhase, SweepPhase.band);
      expect(sora.debugFront, closeTo(-6, 0.5));
      expect(wordOf(tester, 'に').debugPhase, SweepPhase.waiting);
    });

    testWidgets('the tail stays on a grapheme after its part ends', (
      tester,
    ) async {
      await tester.pumpWidget(harness(position: Duration.zero, parts: cjk));
      await tester.pump(ms(300));
      final ao = wordOf(tester, '青');
      expect(ao.debugPhase, SweepPhase.band);
      expect(ao.debugFront, closeTo(36, 0.5));
      expect(wordOf(tester, '空').debugFront, closeTo(0, 0.5));
      // The trailing edge clears 36px once the front passes 46.8px (390ms).
      await tester.pump(ms(100));
      expect(ao.debugPhase, SweepPhase.lit);
    });

    testWidgets('a long pause breaks the band', (tester) async {
      await tester.pumpWidget(
        harness(
          position: Duration.zero,
          parts: [part('青', 0, 300), part('空', 1000, 1300)],
        ),
      );
      await tester.pump(ms(290));
      expect(wordOf(tester, '空').debugPhase, SweepPhase.waiting);
    });
  });

  test('an unsnapped glyph lands on its x despite the baked quarter', () {
    double bucket(double x) {
      final f = x + 0.125 - (x + 0.125).floorToDouble();
      return (f * 4).floorToDouble() / 4;
    }

    for (var i = 0; i <= 200; i++) {
      final x = 10 + i / 100;
      final origin = lineWideUnbakedX(x);
      expect(origin + bucket(origin), closeTo(x, 0.126), reason: 'x $x');
    }
  });

  test('a lifting glyph keeps the x it will settle on', () {
    for (var i = 0; i <= 200; i++) {
      final x = 10 + i / 100;
      final snapped = lineWideSnappedX(x);
      expect(snapped, closeTo(x, 0.126), reason: 'x $x');
      expect(lineWideSnappedX(snapped), snapped, reason: 'x $x');
    }
  });
}

/// Reads a laid-out box's baseline outside its parent's layout.
double? _actualBaseline(RenderBox box) {
  RenderObject.debugCheckingIntrinsics = true;
  try {
    return box.getDistanceToBaseline(TextBaseline.alphabetic);
  } finally {
    RenderObject.debugCheckingIntrinsics = false;
  }
}
