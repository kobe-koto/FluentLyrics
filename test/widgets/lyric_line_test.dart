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
  bool? isFocus,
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
        isFocus: isFocus ?? isHighlighted,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: translationHighlightOnly,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: true,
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
        isFocus: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: true,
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
        isFocus: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: false,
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
        isFocus: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: false,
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
        isFocus: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching:
            experimentalAnnotationFontSizeGlitching,
        reduceMotion: true,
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
        isFocus: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: true,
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
        isFocus: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: true,
        isPlaying: false,
      ),
    ),
  );
}

Lyric _motionLyric({
  Duration partDuration = const Duration(milliseconds: 300),
  List<FuriganaAnnotation>? annotations,
}) {
  return Lyric(
    startTime: Duration.zero,
    text: annotations == null ? 'Hello world' : '青空に月光',
    translation: '你好',
    inlineParts: annotations == null
        ? [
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
          ]
        : [
            LyricInlinePart(
              startTime: Duration.zero,
              endTime: partDuration,
              text: '青空に',
            ),
            LyricInlinePart(
              startTime: partDuration,
              endTime: partDuration * 2,
              text: '月光',
            ),
          ],
    annotations: annotations,
  );
}

Widget _buildMotionHarness({
  required bool reduceMotion,
  Lyric? lyric,
  Duration adjustedPosition = const Duration(milliseconds: 150),
  Duration partDuration = const Duration(milliseconds: 300),
  Duration richSyncThreshold = const Duration(milliseconds: 800),
  List<FuriganaAnnotation>? annotations,
}) {
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric:
            lyric ??
            _motionLyric(partDuration: partDuration, annotations: annotations),
        isHighlighted: true,
        isFocus: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: reduceMotion,
        richSyncThreshold: richSyncThreshold,
        adjustedPosition: adjustedPosition,
        isPlaying: false,
      ),
    ),
  );
}

/// Same line, but without passing [LyricLine.reduceMotion]: the class default
/// must be the line-wide band.
Widget _buildDefaultMotionHarness({
  Duration adjustedPosition = const Duration(milliseconds: 150),
}) {
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: _motionLyric(),
        isHighlighted: true,
        isFocus: true,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        adjustedPosition: adjustedPosition,
        isPlaying: false,
      ),
    ),
  );
}

/// Vertical offset of every lifted part: [_RichPart] moves a reached word up
/// by 2px in the reduced animation.
List<double> _liftedPartOffsets(WidgetTester tester) => [
  for (final container in tester.widgetList<AnimatedContainer>(
    find.byType(AnimatedContainer),
  ))
    if (container.transform != null) container.transform!.entry(1, 3),
];

void main() {
  _focusTests();
  _leavingTests();
  _approachingTests();
  _motionModeTests();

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

  testWidgets('a lit row that is not the focus keeps the compact height', (
    tester,
  ) async {
    // An overlapping line stays lit after the focus moved on. Its translation
    // and its padding must not follow the highlight: the row sits above the
    // focus row, and the list only re-anchors on a focus change, so a height
    // change here would slide the whole column.
    await tester.pumpWidget(_buildHarness(isHighlighted: true));
    await tester.pumpAndSettle();
    final focused = tester.getSize(find.byType(LyricLine)).height;
    expect(find.text('你好'), findsOneWidget);

    // Still lit, no longer the focus: the translation hides and the row
    // shrinks exactly once, to the compact height.
    await tester.pumpWidget(_buildHarness(isHighlighted: true, isFocus: false));
    await tester.pumpAndSettle();
    final litButNotFocus = tester.getSize(find.byType(LyricLine)).height;
    expect(find.text('你好'), findsNothing);
    expect(litButNotFocus, lessThan(focused));

    // Losing the highlight changes no layout at all.
    await tester.pumpWidget(
      _buildHarness(isHighlighted: false, isFocus: false),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(LyricLine)).height, litButNotFocus);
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

Widget _buildFocusHarness({
  bool isHighlighted = false,
  bool isApproaching = false,
  double distance = 1,
  bool inViewport = true,
  bool isManualScrolling = false,
}) {
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: Lyric(startTime: Duration.zero, text: 'Hello'),
        isHighlighted: isHighlighted,
        isFocus: distance == 0,
        isPrerendered: false,
        isApproaching: isApproaching,
        distance: distance,
        inViewport: inViewport,
        isManualScrolling: isManualScrolling,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: true,
        adjustedPosition: Duration.zero,
        isPlaying: false,
      ),
    ),
  );
}

bool _blurred(WidgetTester tester) =>
    tester.widget<ImageFiltered>(find.byType(ImageFiltered)).enabled;

double _rowOpacity(WidgetTester tester) =>
    tester.widget<LyricRowOpacity>(find.byType(LyricRowOpacity)).opacity.value;

void _focusTests() {
  testWidgets('the approaching row comes into focus before it starts', (
    tester,
  ) async {
    await tester.pumpWidget(_buildFocusHarness());
    await tester.pump(const Duration(seconds: 1));
    expect(_blurred(tester), isTrue);
    expect(_rowOpacity(tester), lessThan(0.3));

    await tester.pumpWidget(_buildFocusHarness(isApproaching: true));
    await tester.pump(const Duration(milliseconds: 600));
    expect(_rowOpacity(tester), 0.7);
    expect(_blurred(tester), isFalse);
  });

  testWidgets('a row entering the viewport is blurred at once', (tester) async {
    // A seek or double-tap jump mounts rows before they know they are in
    // view; the blur they gain then must not animate in from sharp.
    await tester.pumpWidget(_buildFocusHarness(inViewport: false));
    expect(_blurred(tester), isFalse);
    await tester.pumpWidget(_buildFocusHarness());
    expect(_blurred(tester), isTrue);
    await tester.pump(const Duration(milliseconds: 16));
    expect(_blurred(tester), isTrue);
  });

  testWidgets('starting and ending a manual scroll is quick', (tester) async {
    await tester.pumpWidget(_buildFocusHarness(distance: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(_blurred(tester), isTrue);

    await tester.pumpWidget(
      _buildFocusHarness(distance: 2, isManualScrolling: true),
    );
    await tester.pump(lyricRowFocusInDuration);
    expect(_rowOpacity(tester), 0.55);
    await tester.pump(const Duration(milliseconds: 600));
    expect(_blurred(tester), isFalse);

    // Back to auto-scroll: the blur returns at once, without the hold a row
    // losing focus during playback gets.
    await tester.pumpWidget(_buildFocusHarness(distance: 2));
    await tester.pump(const Duration(milliseconds: 150));
    expect(_blurred(tester), isTrue);
    await tester.pump(const Duration(milliseconds: 350));
    expect(_rowOpacity(tester), 0.2);
  });

  testWidgets('a row losing focus during playback fades slowly', (
    tester,
  ) async {
    await tester.pumpWidget(_buildFocusHarness(isHighlighted: true));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(_buildFocusHarness(distance: -1));
    await tester.pump(lyricRowFocusOutDuration ~/ 2);
    expect(
      _rowOpacity(tester),
      closeTo(1 + (0.4 / 1.5 - 1) * lyricRowFocusOutCurve.transform(0.5), 1e-9),
    );
  });

  testWidgets('the outgoing row stays sharp briefly, then blurs', (
    tester,
  ) async {
    await tester.pumpWidget(_buildFocusHarness(isHighlighted: true));
    await tester.pump(const Duration(seconds: 1));
    expect(_blurred(tester), isFalse);

    await tester.pumpWidget(_buildFocusHarness(distance: -1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(_blurred(tester), isFalse);
    await tester.pump(const Duration(milliseconds: 700));
    expect(_blurred(tester), isTrue);
  });

  for (final dpr in [1.0, 2.0]) {
    testWidgets('focus transitions skip zero-radius blur at DPR $dpr', (
      tester,
    ) async {
      tester.view.devicePixelRatio = dpr;
      addTearDown(tester.view.resetDevicePixelRatio);
      Widget row(bool highlighted) => _buildApproachingHarness(
        position: const Duration(seconds: 3),
        isHighlighted: highlighted,
        isApproaching: false,
        isPlaying: false,
      );

      await tester.pumpWidget(row(true));
      await tester.pumpWidget(row(false));
      // At 336ms Impeller could drop the first glyph's upper-left triangle.
      await tester.pump(const Duration(milliseconds: 336));
      expect(_blurred(tester), isFalse);
      // At 456ms sigma is about 0.27 logical pixels.
      await tester.pump(const Duration(milliseconds: 120));
      expect(_blurred(tester), dpr == 2);
      await tester.pumpAndSettle();
      expect(_blurred(tester), isTrue);

      await tester.pumpWidget(row(true));
      await tester.pump(lyricRowFocusInDuration ~/ 2);
      expect(_blurred(tester), isFalse);
    });
  }
}

Widget _buildLeavingHarness({
  required bool isHighlighted,
  bool inViewport = true,
}) {
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: Lyric(
          startTime: Duration.zero,
          text: 'Hello world',
          inlineParts: [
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
          ],
        ),
        isHighlighted: isHighlighted,
        isFocus: isHighlighted,
        inViewport: inViewport,
        // A jump to a line further away: neither current nor adjacent.
        isPrerendered: false,
        distance: isHighlighted ? 0 : 4,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: false,
        adjustedPosition: const Duration(milliseconds: 150),
        isPlaying: false,
      ),
    ),
  );
}

void _leavingTests() {
  for (final reduceMotion in [false, true]) {
    testWidgets(
      'leaving the adjacent row mid-fade keeps its brightness, reduceMotion=$reduceMotion',
      (tester) async {
        Widget build(int distance) => _buildApproachingHarness(
          position: const Duration(milliseconds: 400),
          isApproaching: false,
          isHighlighted: distance == 0,
          inactiveDistance: distance.toDouble(),
          reduceMotion: reduceMotion,
          isPlaying: false,
          blurEnabled: false,
          withBackground: true,
        );

        await tester.pumpWidget(build(0));
        await tester.pumpWidget(build(1));
        await tester.pump(const Duration(milliseconds: 160));
        final before = await _paintedWordAlpha(
          tester,
          reduceMotion: reduceMotion,
        );
        await tester.pumpWidget(build(2));
        final after = await _paintedWordAlpha(
          tester,
          reduceMotion: reduceMotion,
        );
        expect(after, closeTo(before, 1));
        expect(
          tester
              .widget<LyricBackgroundLine>(find.byType(LyricBackgroundLine))
              .rich,
          isTrue,
        );
        await tester.pumpAndSettle();
        expect(
          await _paintedWordAlpha(tester, reduceMotion: reduceMotion),
          closeTo(255 * 0.2, 1),
        );
      },
    );
  }

  testWidgets('a row jumped away from stays rich until out of view', (
    tester,
  ) async {
    await tester.pumpWidget(_buildLeavingHarness(isHighlighted: true));
    expect(find.byType(LineWideLyric), findsOneWidget);

    // Dropping straight to plain text would draw its dimmed, unsung words
    // fully white; doing it later, once the scroll has settled, shifts the
    // rows around it. So it stays rich for as long as it can be seen.
    await tester.pumpWidget(_buildLeavingHarness(isHighlighted: false));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(LineWideLyric), findsOneWidget);

    await tester.pumpWidget(
      _buildLeavingHarness(isHighlighted: false, inViewport: false),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LineWideLyric), findsNothing);
    expect(find.text('Hello world'), findsOneWidget);
  });
}

Widget _buildApproachingHarness({
  required Duration position,
  bool isApproaching = true,
  bool isHighlighted = false,
  double inactiveDistance = 1,
  bool reduceMotion = false,
  bool blurEnabled = true,
  bool isPlaying = true,
  bool withBackground = false,
  bool withReading = false,
}) {
  return MaterialApp(
    home: Scaffold(
      body: RepaintBoundary(
        key: const ValueKey('approaching-row'),
        child: LyricLine(
          lyric: Lyric(
            startTime: const Duration(seconds: 1),
            text: 'Hello world',
            annotations: withReading
                ? const [FuriganaAnnotation(start: 6, end: 11, reading: 'ワールド')]
                : null,
            inlineParts: [
              LyricInlinePart(
                startTime: const Duration(seconds: 1),
                endTime: const Duration(milliseconds: 1300),
                text: 'Hello ',
              ),
              LyricInlinePart(
                startTime: const Duration(milliseconds: 1300),
                endTime: const Duration(milliseconds: 1600),
                text: 'world',
              ),
            ],
            backgroundParts: withBackground
                ? [
                    LyricInlinePart(
                      startTime: const Duration(seconds: 2),
                      endTime: const Duration(milliseconds: 2300),
                      text: '(oh ',
                    ),
                    LyricInlinePart(
                      startTime: const Duration(milliseconds: 2300),
                      endTime: const Duration(milliseconds: 2600),
                      text: 'yeah)',
                    ),
                  ]
                : null,
          ),
          isHighlighted: isHighlighted,
          isFocus: isHighlighted,
          isPrerendered: inactiveDistance == 1,
          isApproaching: isApproaching,
          distance: isHighlighted ? 0 : inactiveDistance,
          blurEnabled: blurEnabled,
          fontSize: 36,
          inactiveScale: 0.85,
          translationHighlightOnly: true,
          experimentalRichInlineFontSizeGlitching: false,
          experimentalAnnotationFontSizeGlitching: false,
          reduceMotion: reduceMotion,
          adjustedPosition: position,
          isPlaying: isPlaying,
        ),
      ),
    ),
  );
}

double _waitingWordOpacity(
  WidgetTester tester, {
  required bool reduceMotion,
  String text = 'Hello ',
}) {
  final RenderObject word;
  double opacity;
  if (reduceMotion) {
    word = tester.renderObject(find.text(text).first);
    opacity = 1;
  } else {
    final lineWideWord = tester.allRenderObjects
        .whereType<RenderLineWideWord>()
        .singleWhere((word) => word.debugText == text);
    word = lineWideWord;
    opacity = lineWideWord.debugDimAlpha;
  }
  for (
    RenderObject? ancestor = word.parent;
    ancestor != null;
    ancestor = ancestor.parent
  ) {
    if (ancestor is RenderAnimatedOpacity) {
      opacity *= ancestor.opacity.value;
    } else if (ancestor is RenderOpacity) {
      opacity *= ancestor.opacity;
    }
  }
  return opacity;
}

Future<int> _paintedWordAlpha(
  WidgetTester tester, {
  required bool reduceMotion,
}) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const ValueKey('approaching-row')),
  );
  final RenderBox word = find.text('Hello world').evaluate().isNotEmpty
      ? tester.renderObject(find.text('Hello world'))
      : reduceMotion
      ? tester.renderObject(find.text('Hello ').first)
      : tester.allRenderObjects.whereType<RenderLineWideWord>().first;
  // Sample inside the first 36px Ahem glyph, clear of antialiased edges.
  final point = boundary.globalToLocal(
    word.localToGlobal(Offset(18, word.size.height / 2)),
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final pixels = (await image.toByteData())!;
    final alpha = pixels.getUint8(
      (point.dy.floor() * image.width + point.dx.floor()) * 4 + 3,
    );
    image.dispose();
    return alpha;
  }))!;
}

void _approachingTests() {
  for (final reduceMotion in [false, true]) {
    testWidgets(
      'painted approaching words keep their brightness, reduceMotion=$reduceMotion',
      (tester) async {
        Widget build(bool approaching) => _buildApproachingHarness(
          position: const Duration(milliseconds: 400),
          isApproaching: approaching,
          reduceMotion: reduceMotion,
          blurEnabled: false,
          isPlaying: false,
        );

        await tester.pumpWidget(build(false));
        await tester.pumpAndSettle();
        var previous = await _paintedWordAlpha(
          tester,
          reduceMotion: reduceMotion,
        );
        expect(previous, closeTo(255 * 0.4 / 1.5, 1));

        await tester.pumpWidget(build(true));
        for (var frame = 0; frame <= 32; frame++) {
          final alpha = await _paintedWordAlpha(
            tester,
            reduceMotion: reduceMotion,
          );
          expect(
            alpha,
            closeTo(
              255 * _waitingWordOpacity(tester, reduceMotion: reduceMotion),
              2,
            ),
            reason: 'frame=$frame, reduceMotion=$reduceMotion',
          );
          // Allow one alpha level for rounding at the two compositing layers.
          expect(alpha, greaterThanOrEqualTo(previous - 1));
          previous = alpha;
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(previous, closeTo(255 * 0.7 * 0.4, 1));
      },
    );

    testWidgets(
      'waiting words brighten monotonically without blur, reduceMotion=$reduceMotion',
      (tester) async {
        Widget build({bool approaching = false, bool highlighted = false}) =>
            _buildApproachingHarness(
              position: const Duration(milliseconds: 400),
              isApproaching: approaching,
              isHighlighted: highlighted,
              reduceMotion: reduceMotion,
              blurEnabled: false,
              isPlaying: false,
              withBackground: true,
            );

        await tester.pumpWidget(build());
        await tester.pumpAndSettle();
        final texts = ['Hello ', '(oh '];
        final previous = [
          for (final text in texts)
            _waitingWordOpacity(tester, reduceMotion: reduceMotion, text: text),
        ];

        for (final highlighted in [false, true]) {
          await tester.pumpWidget(
            build(approaching: !highlighted, highlighted: highlighted),
          );
          for (var frame = 0; frame <= 35; frame++) {
            for (var i = 0; i < texts.length; i++) {
              final opacity = _waitingWordOpacity(
                tester,
                reduceMotion: reduceMotion,
                text: texts[i],
              );
              expect(
                opacity,
                greaterThanOrEqualTo(previous[i] - 1e-9),
                reason: '${texts[i]}, highlighted=$highlighted, frame=$frame',
              );
              expect(opacity - previous[i], lessThan(0.02));
              previous[i] = opacity;
            }
            await tester.pump(const Duration(milliseconds: 16));
          }
        }
        expect(previous[0], closeTo(0.4, 1e-9));
        expect(previous[1], closeTo(0.4 * LyricBackgroundLine.opacity, 1e-9));
      },
    );

    testWidgets(
      'interrupted focus fades keep word brightness continuous, reduceMotion=$reduceMotion',
      (tester) async {
        Widget build({bool approaching = false, bool highlighted = false}) =>
            _buildApproachingHarness(
              position: const Duration(milliseconds: 400),
              isApproaching: approaching,
              isHighlighted: highlighted,
              reduceMotion: reduceMotion,
              blurEnabled: false,
              isPlaying: false,
              withBackground: true,
              withReading: true,
            );

        const texts = ['Hello ', 'world', '(oh '];
        List<double> opacities() => [
          for (final text in texts)
            _waitingWordOpacity(tester, reduceMotion: reduceMotion, text: text),
        ];
        await tester.pumpWidget(build());
        await tester.pumpAndSettle();

        for (final (approaching, highlighted, frames) in [
          (true, false, 6),
          (false, true, 6),
          (false, false, 6),
          (true, false, 35),
          (false, true, 35),
          (false, false, 55),
        ]) {
          var previous = opacities();
          final target = highlighted ? 0.4 : (approaching ? 0.28 : 0.4 / 1.5);
          final increasing = [
            previous[0] <= target,
            previous[1] <= target,
            previous[2] <= target * LyricBackgroundLine.opacity,
          ];
          await tester.pumpWidget(
            build(approaching: approaching, highlighted: highlighted),
          );
          expect(opacities(), orderedEquals(previous));
          for (var frame = 0; frame < frames; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
            final current = opacities();
            for (var i = 0; i < texts.length; i++) {
              final change = current[i] - previous[i];
              expect(
                increasing[i] ? change : -change,
                greaterThanOrEqualTo(-1e-9),
              );
              expect(change.abs(), lessThan(0.02));
            }
            previous = current;
          }
        }
        expect(opacities()[0], closeTo(0.4 / 1.5, 1e-9));
      },
    );
  }

  testWidgets('the approaching row waits dimmed and starts on time', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildApproachingHarness(position: const Duration(milliseconds: 500)),
    );
    await tester.pump(const Duration(milliseconds: 400)); // 900ms
    final words = tester.allRenderObjects
        .whereType<RenderLineWideWord>()
        .toList();
    final hello = words.singleWhere((w) => w.debugText == 'Hello ');
    // Dimmed like the current row's unsung words, not drawn plain white.
    expect(hello.debugDimAlpha, closeTo(0.4, 0.02));
    expect(hello.debugPhase, SweepPhase.waiting);
    await tester.pump(const Duration(milliseconds: 200)); // 1100ms
    expect(hello.debugPhase, SweepPhase.band);
  });

  testWidgets(
    'reduce motion keeps the short sung-word fade after the row fade',
    (tester) async {
      await tester.pumpWidget(
        _buildApproachingHarness(
          position: const Duration(milliseconds: 500),
          isApproaching: false,
          reduceMotion: true,
          isPlaying: false,
        ),
      );
      await tester.pump();

      await tester.pumpWidget(
        _buildApproachingHarness(
          position: const Duration(milliseconds: 500),
          reduceMotion: true,
          isPlaying: false,
        ),
      );
      await tester.pump(lyricRowFocusInDuration);

      final dimmed = tester
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .toList();
      expect(
        dimmed.map((opacity) => opacity.opacity),
        everyElement(closeTo(0.4, 1e-9)),
      );
      expect(
        dimmed.every((opacity) => opacity.duration == Duration.zero),
        isTrue,
      );

      await tester.pumpWidget(
        _buildApproachingHarness(
          position: const Duration(milliseconds: 1100),
          reduceMotion: true,
        ),
      );
      final lit = tester
          .widgetList<AnimatedOpacity>(find.byType(AnimatedOpacity))
          .where((opacity) => opacity.opacity == 1.0)
          .toList();
      expect(lit, isNotEmpty);
      expect(
        lit.any(
          (opacity) => opacity.duration == const Duration(milliseconds: 75),
        ),
        isTrue,
      );
    },
  );
}

void _motionModeTests() {
  for (final annotated in [false, true]) {
    testWidgets(
      'a single timed part lifts and wipes only with reduce motion off, annotated=$annotated',
      (tester) async {
        final lyric = Lyric(
          startTime: Duration.zero,
          text: '青空',
          inlineParts: [
            LyricInlinePart(
              startTime: Duration.zero,
              endTime: const Duration(seconds: 2),
              text: '青空',
            ),
          ],
          annotations: annotated
              ? const [FuriganaAnnotation(start: 0, end: 2, reading: 'あおぞら')]
              : null,
        );

        await tester.pumpWidget(
          _buildMotionHarness(reduceMotion: false, lyric: lyric),
        );
        expect(find.byType(LineWideLyric), findsNothing);
        expect(_liftedPartOffsets(tester), [-2.0]);
        expect(find.byType(ShaderMask), findsOneWidget);
        if (annotated) expect(find.text('あおぞら'), findsOneWidget);

        await tester.pumpWidget(
          _buildMotionHarness(reduceMotion: true, lyric: lyric),
        );
        expect(find.text('青空'), findsOneWidget);
        expect(find.byType(LineWideLyric), findsNothing);
        expect(find.byType(ShaderMask), findsNothing);
        expect(_liftedPartOffsets(tester), isEmpty);
        if (annotated) expect(find.text('あおぞら'), findsOneWidget);
      },
    );
  }

  testWidgets('rich sync defaults to the line-wide band', (tester) async {
    await tester.pumpWidget(_buildDefaultMotionHarness());
    await tester.pump();

    expect(find.byType(LineWideLyric), findsOneWidget);
    // The band sweeps: the first word is under it, the second waits.
    expect(_lineWidePhases(tester), {
      'Hello ': SweepPhase.band,
      'world': SweepPhase.waiting,
    });
    // Nothing of the per-part animation is left behind.
    expect(find.byType(ShaderMask), findsNothing);
    expect(_liftedPartOffsets(tester), isEmpty);
    expect(find.text('你好'), findsOneWidget);
  });

  testWidgets('reduce motion restores the per-part lift-off', (tester) async {
    await tester.pumpWidget(
      _buildMotionHarness(
        reduceMotion: true,
        richSyncThreshold: const Duration(milliseconds: 100),
      ),
    );
    await tester.pump();

    expect(find.byType(LineWideLyric), findsNothing);
    // Every part lifts on its own: the first is reached at 150ms, the second
    // is not, so only one carries the -2px lift.
    expect(_liftedPartOffsets(tester), [-2.0, 0.0]);
    expect(find.text('你好'), findsOneWidget);
  });

  testWidgets('reduce motion swipes only long parts', (tester) async {
    // Parts below the threshold lift without a progress wipe.
    await tester.pumpWidget(
      _buildMotionHarness(
        reduceMotion: true,
        richSyncThreshold: const Duration(milliseconds: 800),
      ),
    );
    await tester.pump();
    expect(find.byType(ShaderMask), findsNothing);

    // The same parts above the threshold run the wipe.
    await tester.pumpWidget(
      _buildMotionHarness(
        reduceMotion: true,
        richSyncThreshold: const Duration(milliseconds: 100),
      ),
    );
    await tester.pump();
    expect(find.byType(ShaderMask), findsWidgets);
    expect(find.byType(LineWideLyric), findsNothing);
  });

  testWidgets('annotated rich lines use the line-wide band by default', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildMotionHarness(
        reduceMotion: false,
        partDuration: const Duration(seconds: 3),
        annotations: const [
          FuriganaAnnotation(start: 0, end: 2, reading: 'あおぞら'),
        ],
      ),
    );
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.byType(LineWideLyric), findsOneWidget);
    expect(find.text('あおぞら'), findsOneWidget);
  });

  testWidgets('toggling the mode does not shift the row height', (
    tester,
  ) async {
    await tester.pumpWidget(_buildDefaultMotionHarness());
    await tester.pump(const Duration(milliseconds: 600));
    final wide = tester.getSize(find.byType(LyricLine)).height;

    await tester.pumpWidget(_buildMotionHarness(reduceMotion: true));
    await tester.pump(const Duration(milliseconds: 600));
    final reduced = tester.getSize(find.byType(LyricLine)).height;

    expect((wide - reduced).abs(), lessThan(1));
  });
}
