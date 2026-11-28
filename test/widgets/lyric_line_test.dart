import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/utils/furigana_helper.dart';
import 'package:fluent_lyrics/utils/line_wide_sweep.dart';
import 'package:fluent_lyrics/widgets/line_wide_lyric.dart';
import 'package:fluent_lyrics/widgets/lyric_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _buildHarness({
  required bool isHighlighted,
  bool translationHighlightOnly = true,
}) {
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: Lyric(
          startTime: Duration.zero,
          text: 'Hello',
          translation: '你好',
        ),
        isHighlighted: isHighlighted,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: translationHighlightOnly,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        experimentalLineWideRichWipe: false,
        adjustedPosition: Duration.zero,
        isPlaying: false,
      ),
    ),
  );
}

Widget _buildRichHarness({
  required Duration richSyncThreshold,
  required Duration partDuration,
}) {
  final parts = [
    LyricInlinePart(
      startTime: Duration.zero,
      endTime: partDuration,
      text: 'Hello ',
    ),
    LyricInlinePart(
      startTime: partDuration,
      endTime: partDuration * 2,
      text: 'world',
    ),
  ];
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: Lyric(
          startTime: Duration.zero,
          text: 'Hello world',
          inlineParts: parts,
        ),
        isHighlighted: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        experimentalLineWideRichWipe: false,
        adjustedPosition: partDuration,
        isPlaying: false,
        richSyncThreshold: richSyncThreshold,
      ),
    ),
  );
}

Widget _buildLineWideHarness({
  required Duration adjustedPosition,
  bool isPlaying = false,
}) {
  final parts = [
    LyricInlinePart(
      startTime: Duration.zero,
      endTime: const Duration(milliseconds: 300),
      text: 'Hello ',
    ),
    LyricInlinePart(
      startTime: const Duration(milliseconds: 300),
      endTime: const Duration(milliseconds: 600),
      text: 'world',
    ),
  ];
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: Lyric(
          startTime: Duration.zero,
          text: 'Hello world',
          inlineParts: parts,
        ),
        isHighlighted: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        experimentalLineWideRichWipe: true,
        adjustedPosition: adjustedPosition,
        isPlaying: isPlaying,
      ),
    ),
  );
}

Widget _buildGappedLineWideHarness({required Duration adjustedPosition}) {
  // Long silent gap between the two words: word 1 ends at 300ms, word 2 does
  // not start until 2000ms.
  final parts = [
    LyricInlinePart(
      startTime: Duration.zero,
      endTime: const Duration(milliseconds: 300),
      text: 'Hello ',
    ),
    LyricInlinePart(
      startTime: const Duration(milliseconds: 2000),
      endTime: const Duration(milliseconds: 2300),
      text: 'world',
    ),
  ];
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: Lyric(
          startTime: Duration.zero,
          text: 'Hello world',
          inlineParts: parts,
        ),
        isHighlighted: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        experimentalLineWideRichWipe: true,
        adjustedPosition: adjustedPosition,
        isPlaying: false,
      ),
    ),
  );
}

Widget _buildAnnotatedHarness({required List<FuriganaAnnotation> annotations}) {
  return _buildAnnotatedHarnessWith(
    annotations: annotations,
    experimentalAnnotationFontSizeGlitching: false,
  );
}

Widget _buildAnnotatedHarnessWith({
  required List<FuriganaAnnotation> annotations,
  required bool experimentalAnnotationFontSizeGlitching,
}) {
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: Lyric(
          startTime: Duration.zero,
          text: '星のように光って',
          annotations: annotations,
        ),
        isHighlighted: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching:
            experimentalAnnotationFontSizeGlitching,
        experimentalLineWideRichWipe: false,
        adjustedPosition: Duration.zero,
        isPlaying: false,
      ),
    ),
  );
}

Widget _buildRichAnnotatedHarness() {
  // Two word level parts; the first one is long enough to show the progress
  // wipe that marks a rich sync line.
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: Lyric(
          startTime: Duration.zero,
          text: '青空に月光',
          inlineParts: [
            LyricInlinePart(
              startTime: Duration.zero,
              endTime: const Duration(seconds: 3),
              text: '青空に',
            ),
            LyricInlinePart(
              startTime: const Duration(seconds: 3),
              endTime: const Duration(seconds: 6),
              text: '月光',
            ),
          ],
          annotations: const [
            FuriganaAnnotation(start: 0, end: 2, reading: 'あおぞら'),
          ],
        ),
        isHighlighted: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        experimentalLineWideRichWipe: false,
        adjustedPosition: const Duration(seconds: 1),
        isPlaying: false,
      ),
    ),
  );
}

Widget _buildMultiPartAnnotatedHarness() {
  // 青空 / 月光 are separate rich parts but one kanji run (あおぞらげっこう).
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        // Position past every part's start so all of them are in the same
        // (lifted) state and their glyph positions are comparable.
        adjustedPosition: const Duration(seconds: 5),
        lyric: Lyric(
          startTime: Duration.zero,
          text: '青空月光です',
          inlineParts: [
            LyricInlinePart(
              startTime: Duration.zero,
              endTime: const Duration(seconds: 2),
              text: '青空',
            ),
            LyricInlinePart(
              startTime: const Duration(seconds: 2),
              endTime: const Duration(seconds: 4),
              text: '月光',
            ),
            LyricInlinePart(
              startTime: const Duration(seconds: 4),
              endTime: const Duration(seconds: 6),
              text: 'です',
            ),
          ],
          annotations: const [
            FuriganaAnnotation(start: 0, end: 4, reading: 'あおぞらげっこう'),
          ],
        ),
        isHighlighted: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        experimentalLineWideRichWipe: false,
        isPlaying: false,
      ),
    ),
  );
}

void main() {
  testWidgets('translation animates out instead of being removed immediately', (
    tester,
  ) async {
    await tester.pumpWidget(_buildHarness(isHighlighted: true));

    expect(find.text('你好'), findsOneWidget);

    await tester.pumpWidget(_buildHarness(isHighlighted: false));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('你好'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('你好'), findsNothing);
  });

  testWidgets('rich sync threshold gates the per-word progress wipe', (
    tester,
  ) async {
    // Segment longer than the threshold: the progress wipe (ShaderMask) runs.
    await tester.pumpWidget(
      _buildRichHarness(
        richSyncThreshold: const Duration(milliseconds: 100),
        partDuration: const Duration(milliseconds: 300),
      ),
    );
    await tester.pump();
    expect(find.byType(ShaderMask), findsWidgets);

    // Same segment, threshold above it: rendered as a whole, no wipe.
    await tester.pumpWidget(
      _buildRichHarness(
        richSyncThreshold: const Duration(milliseconds: 800),
        partDuration: const Duration(milliseconds: 300),
      ),
    );
    await tester.pump();
    expect(find.byType(ShaderMask), findsNothing);
  });

  testWidgets('renders kanji readings as ruby text', (tester) async {
    await tester.pumpWidget(
      _buildAnnotatedHarness(
        annotations: const [
          FuriganaAnnotation(start: 0, end: 1, reading: 'ほし'),
          FuriganaAnnotation(start: 5, end: 6, reading: 'ひか'),
        ],
      ),
    );
    await tester.pump();

    // The reading sits above the annotated run, the run itself stays in place.
    expect(find.text('ほし'), findsOneWidget);
    expect(find.text('ひか'), findsOneWidget);
    expect(find.text('星'), findsOneWidget);
    expect(find.text('光'), findsOneWidget);

    final readingRect = tester.getRect(find.text('ほし'));
    final kanjiRect = tester.getRect(find.text('星'));
    expect(readingRect.bottom, lessThanOrEqualTo(kanjiRect.top));
  });

  testWidgets('annotation font fix scales only the ruby base', (tester) async {
    const annotations = [FuriganaAnnotation(start: 0, end: 1, reading: 'ほし')];

    await tester.pumpWidget(_buildAnnotatedHarness(annotations: annotations));
    await tester.pump();
    expect(tester.widget<Text>(find.text('星')).style?.fontSize, isNull);

    await tester.pumpWidget(
      _buildAnnotatedHarnessWith(
        annotations: annotations,
        experimentalAnnotationFontSizeGlitching: true,
      ),
    );
    await tester.pump();

    // The kanji is grown by 1/0.9 to match the surrounding kana after the
    // platform shrinks it, while the reading above keeps its own size.
    expect(
      tester.widget<Text>(find.text('星')).style?.fontSize,
      closeTo(36 / 0.9, 0.001),
    );
    expect(
      tester.widget<Text>(find.text('ほし')).style?.fontSize,
      closeTo(36 * 0.42, 0.001),
    );
  });

  testWidgets('keeps the annotated kanji on the text baseline', (tester) async {
    await tester.pumpWidget(
      _buildAnnotatedHarness(
        annotations: const [
          FuriganaAnnotation(start: 0, end: 1, reading: 'ほし'),
        ],
      ),
    );
    await tester.pump();

    // The ruby placeholder must not push the base below the line: its bottom
    // has to match the kana that follows, with the reading stacked above.
    final paragraph = tester.renderObject<RenderParagraph>(
      find.byType(RichText).first,
    );
    final rubyBox = paragraph
        .getBoxesForSelection(
          const TextSelection(baseOffset: 0, extentOffset: 1),
        )
        .first;
    final kanaBox = paragraph
        .getBoxesForSelection(
          const TextSelection(baseOffset: 1, extentOffset: 2),
        )
        .first;
    expect((rubyBox.bottom - kanaBox.bottom).abs(), lessThan(2.0));

    final reading = tester.getRect(find.text('ほし'));
    expect(
      reading.bottom,
      lessThanOrEqualTo(tester.getRect(find.text('星')).top),
    );
  });

  testWidgets('renders plain text when there are no annotations', (
    tester,
  ) async {
    await tester.pumpWidget(_buildAnnotatedHarness(annotations: const []));
    await tester.pump();

    expect(find.text('星のように光って'), findsOneWidget);
  });

  testWidgets('keeps rich sync while annotating a word', (tester) async {
    await tester.pumpWidget(_buildRichAnnotatedHarness());
    await tester.pump(const Duration(milliseconds: 600));

    // The reading is stacked above its word...
    expect(find.text('あおぞら'), findsOneWidget);
    // ...and the word keeps its rich sync progress wipe.
    expect(find.byType(ShaderMask), findsWidgets);
  });

  testWidgets('does not repeat a reading across the parts it spans', (
    tester,
  ) async {
    await tester.pumpWidget(_buildMultiPartAnnotatedHarness());
    // Let the lift/padding animations settle before measuring positions.
    await tester.pump(const Duration(milliseconds: 600));

    // The run spans 青空 and 月光: the parts are merged into one rich part, so
    // the reading shows once and the merged word keeps its progress wipe.
    expect(find.text('あおぞらげっこう'), findsOneWidget);
    // `_RichPart` paints the text twice (base + progress wipe), so the merged
    // word shows up as more than one Text.
    expect(find.text('青空月光'), findsWidgets);
    expect(find.byType(ShaderMask), findsWidgets);
  });

  testWidgets('aligns annotated and plain rich parts on one baseline', (
    tester,
  ) async {
    await tester.pumpWidget(_buildMultiPartAnnotatedHarness());
    await tester.pump(const Duration(milliseconds: 600));

    // 青空月光 carries the reading, です does not: their glyph tops must line
    // up, or annotated words look sunk into the line.
    final annotated = tester.getRect(find.text('青空月光').first);
    final plain = tester.getRect(find.text('です').first);
    expect((annotated.top - plain.top).abs(), lessThan(2.5));
  });

  testWidgets('line-wide wipe sweeps one word at a time', (tester) async {
    // Mid-way through the first word: it is under the band, the next waits.
    await tester.pumpWidget(
      _buildLineWideHarness(
        adjustedPosition: const Duration(milliseconds: 150),
      ),
    );
    await tester.pump();
    expect(_lineWidePhases(tester), {
      'Hello ': SweepPhase.band,
      'world': SweepPhase.waiting,
    });

    // Past both words: the whole line is lit.
    await tester.pumpWidget(
      _buildLineWideHarness(
        adjustedPosition: const Duration(milliseconds: 700),
      ),
    );
    await tester.pump();
    expect(_lineWidePhases(tester), {
      'Hello ': SweepPhase.lit,
      'world': SweepPhase.lit,
    });
  });

  testWidgets('line-wide wipe does not light words before their start', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildLineWideHarness(
        adjustedPosition: const Duration(milliseconds: -50),
      ),
    );
    await tester.pump();
    expect(_lineWidePhases(tester), {
      'Hello ': SweepPhase.waiting,
      'world': SweepPhase.waiting,
    });
  });

  testWidgets('line-wide wipe keeps a finished word lit across a long gap', (
    tester,
  ) async {
    // Inside the gap: word 1 (ends 300ms) is done, word 2 (starts 2000ms) has
    // not begun.
    await tester.pumpWidget(
      _buildGappedLineWideHarness(
        adjustedPosition: const Duration(milliseconds: 1000),
      ),
    );
    await tester.pump();
    expect(_lineWidePhases(tester), {
      'Hello ': SweepPhase.lit,
      'world': SweepPhase.waiting,
    });
  });

  testWidgets('line-wide wipe uses no shader masks', (tester) async {
    await tester.pumpWidget(
      _buildLineWideHarness(
        adjustedPosition: const Duration(milliseconds: 150),
      ),
    );
    await tester.pump();
    expect(find.byType(ShaderMask), findsNothing);
    // The row's own fade sits above the line; nothing inside it fades.
    expect(
      find.descendant(
        of: find.byType(LineWideLyric),
        matching: find.byType(AnimatedOpacity),
      ),
      findsNothing,
    );
  });
}

Map<String, SweepPhase> _lineWidePhases(WidgetTester tester) => {
  for (final word in tester.allRenderObjects.whereType<RenderLineWideWord>())
    word.debugText: word.debugPhase,
};
