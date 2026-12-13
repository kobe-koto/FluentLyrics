import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/widgets/line_wide_lyric.dart';
import 'package:fluent_lyrics/widgets/lyric_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

LyricInlinePart _part(int startMs, int endMs, String text) => LyricInlinePart(
  startTime: Duration(milliseconds: startMs),
  endTime: Duration(milliseconds: endMs),
  text: text,
);

Lyric _lyric({List<LyricInlinePart>? background}) => Lyric(
  startTime: Duration.zero,
  endTime: const Duration(seconds: 2),
  text: 'Hello world',
  inlineParts: [_part(0, 1000, 'Hello '), _part(1000, 2000, 'world')],
  backgroundParts: background,
);

final _timedBackground = [
  _part(1500, 2000, '(oh '),
  _part(2000, 2600, 'yeah)'),
];

Widget _harness(
  Lyric lyric, {
  required bool isHighlighted,
  bool lineWide = false,
}) {
  return MaterialApp(
    home: Scaffold(
      body: LyricLine(
        lyric: lyric,
        isHighlighted: isHighlighted,
        isFocus: isHighlighted,
        isPrerendered: false,
        fontSize: 36,
        inactiveScale: 0.85,
        translationHighlightOnly: true,
        experimentalRichInlineFontSizeGlitching: false,
        experimentalAnnotationFontSizeGlitching: false,
        reduceMotion: !lineWide,
        adjustedPosition: const Duration(milliseconds: 1800),
        isPlaying: false,
      ),
    ),
  );
}

/// A swept rich part draws its text twice (dim base and the sweep mask), so
/// read the first match.
double _fontSizeOf(WidgetTester tester, Finder finder) {
  final text = tester.widget<Text>(finder.first);
  return text.style!.fontSize!;
}

void main() {
  testWidgets('highlighted rich line sweeps background words, smaller', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(_lyric(background: _timedBackground), isHighlighted: true),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LyricBackgroundLine), findsOneWidget);
    expect(find.text('Hello '), findsWidgets);
    expect(find.text('(oh '), findsWidgets);
    expect(find.text('yeah)'), findsWidgets);
    expect(
      _fontSizeOf(tester, find.text('(oh ')),
      lessThan(_fontSizeOf(tester, find.text('Hello '))),
    );
    expect(_fontSizeOf(tester, find.text('(oh ')), 22);
  });

  testWidgets('inactive line renders the background as static dim text', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(_lyric(background: _timedBackground), isHighlighted: false),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Hello world'), findsOneWidget);
    expect(find.text('(oh yeah)'), findsOneWidget);
    expect(_fontSizeOf(tester, find.text('(oh yeah)')), 22);
    final opacity = tester.widget<Opacity>(
      find.ancestor(of: find.text('(oh yeah)'), matching: find.byType(Opacity)),
    );
    expect(opacity.opacity, LyricBackgroundLine.opacity);
  });

  testWidgets('untimed background stays static on the highlighted row', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        _lyric(background: [_part(0, 0, '(echo)')]),
        isHighlighted: true,
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('(echo)'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(LyricBackgroundLine),
        matching: find.byType(RichText),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'a single timed background part wipes only with reduce motion off',
    (tester) async {
      final lyric = _lyric(background: [_part(1000, 3000, '(echo)')]);
      final wipe = find.descendant(
        of: find.byType(LyricBackgroundLine),
        matching: find.byType(ShaderMask),
      );
      await tester.pumpWidget(
        _harness(lyric, isHighlighted: true, lineWide: true),
      );
      expect(wipe, findsOneWidget);

      await tester.pumpWidget(
        _harness(lyric, isHighlighted: true, lineWide: false),
      );
      expect(wipe, findsNothing);
      expect(find.text('(echo)'), findsOneWidget);
    },
  );

  testWidgets('reduce motion keeps the background on per-part wipes', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        _lyric(background: _timedBackground),
        isHighlighted: true,
        lineWide: false,
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    // No line-wide band anywhere, and the sub line lifts part by part.
    expect(find.byType(LineWideLyric), findsNothing);
    final lifted = [
      for (final container in tester.widgetList<AnimatedContainer>(
        find.descendant(
          of: find.byType(LyricBackgroundLine),
          matching: find.byType(AnimatedContainer),
        ),
      ))
        if (container.transform != null) container.transform!.entry(1, 3),
    ];
    expect(lifted, [-2.0, 0.0]);
  });

  testWidgets('line-wide mode sweeps the background with its own band', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(
        _lyric(background: _timedBackground),
        isHighlighted: true,
        lineWide: true,
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LineWideLyric), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(LyricBackgroundLine),
        matching: find.byType(LineWideLyric),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a line without background parts adds no sub line', (
    tester,
  ) async {
    await tester.pumpWidget(_harness(_lyric(), isHighlighted: false));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LyricBackgroundLine), findsNothing);
    expect(find.byType(Text), findsOneWidget);
    expect(find.text('Hello world'), findsOneWidget);
  });
}
