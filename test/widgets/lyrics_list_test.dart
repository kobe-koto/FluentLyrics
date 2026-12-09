import 'package:fluent_lyrics/i18n/strings.g.dart';
import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/models/lyric_provider_type.dart';
import 'package:fluent_lyrics/models/setting.dart';
import 'package:fluent_lyrics/providers/active_line_set.dart';
import 'package:fluent_lyrics/providers/lyrics_provider.dart';
import 'package:fluent_lyrics/services/lyrics_service.dart';
import 'package:fluent_lyrics/services/media_service.dart';
import 'package:fluent_lyrics/services/providers/lyrics_cache_service.dart';
import 'package:fluent_lyrics/services/settings_service.dart';
import 'package:fluent_lyrics/widgets/interlude_indicator.dart';
import 'package:fluent_lyrics/widgets/lyric_line.dart';
import 'package:fluent_lyrics/widgets/screen/lyrics/lyrics_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

class _FakeMediaController implements MediaController {
  @override
  Future<void> nextTrack() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> play() async {}

  @override
  Future<void> playPause() async {}

  @override
  Future<void> previousTrack() async {}

  @override
  Future<void> seek(Duration position) async {}
}

class _FakeMediaService extends MediaService {
  final _controller = _FakeMediaController();

  @override
  MediaMetadata? get metadata => null;

  @override
  MediaPlaybackStatus get status => MediaPlaybackStatus.empty();

  @override
  MediaControlAbility get controlAbility => MediaControlAbility.none();

  @override
  MediaController get controller => _controller;

  @override
  void startPolling() {}

  @override
  void stopPolling() {}
}

class _FakeSettingsService extends SettingsService {
  @override
  Future<Setting<List<LyricProviderType>>> getAllProvidersOrdered() async {
    return const Setting(
      current: [LyricProviderType.lrclib],
      defaultValue: [LyricProviderType.lrclib],
      changed: false,
    );
  }

  @override
  Future<Setting<int>> getEnabledCount() async {
    return const Setting(current: 1, defaultValue: 1, changed: false);
  }

  @override
  Future<Setting<bool>> getCacheEnabled() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<List<LyricProviderType>> getPriority() async {
    return const [LyricProviderType.lrclib];
  }

  @override
  Future<Setting<int>> getLinesBefore() async {
    return const Setting(current: 1, defaultValue: 1, changed: false);
  }

  @override
  Future<Setting<int>> getGlobalOffset() async {
    return const Setting(current: 0, defaultValue: 0, changed: false);
  }

  @override
  Future<Setting<int>> getScrollAutoResumeDelay() async {
    return const Setting(current: 5, defaultValue: 5, changed: false);
  }

  @override
  Future<Setting<bool>> getBlurEnabled() async {
    return const Setting(current: true, defaultValue: true, changed: false);
  }

  @override
  Future<Setting<bool>> getRichSyncEnabled() async {
    return const Setting(current: true, defaultValue: true, changed: false);
  }

  @override
  Future<Setting<List<LyricProviderType>>> getTrimMetadataProviders() async {
    return const Setting(current: [], defaultValue: [], changed: false);
  }

  @override
  Future<Setting<double>> getFontSize() async {
    return const Setting(current: 36.0, defaultValue: 36.0, changed: false);
  }

  @override
  Future<Setting<double>> getInactiveScale() async {
    return const Setting(current: 0.85, defaultValue: 0.85, changed: false);
  }

  @override
  Future<Setting<bool>> getTranslationHighlightOnly() async {
    return const Setting(current: true, defaultValue: true, changed: false);
  }

  @override
  Future<Setting<bool>> getTranslationEnabled() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<List<String>>> getTranslationTargetLanguages() async {
    return const Setting(
      current: ['zht'],
      defaultValue: ['zht'],
      changed: false,
    );
  }

  @override
  Future<Setting<List<String>>> getTranslationIgnoredLanguages() async {
    return const Setting(current: [], defaultValue: [], changed: false);
  }

  @override
  Future<Setting<int>> getTranslationBias() async {
    return const Setting(current: 0, defaultValue: 0, changed: false);
  }

  @override
  Future<Setting<int>> getTranslationAlignmentThreshold() async {
    return const Setting(current: 300, defaultValue: 300, changed: false);
  }

  @override
  Future<Setting<int>> getTranslationCoverageThreshold() async {
    return const Setting(current: 80, defaultValue: 80, changed: false);
  }

  @override
  Future<Setting<String>> getLlmApiEndpoint() async {
    return const Setting(current: '', defaultValue: '', changed: false);
  }

  @override
  Future<Setting<String>> getLlmApiKey() async {
    return const Setting(current: '', defaultValue: '', changed: false);
  }

  @override
  Future<Setting<String>> getLlmModel() async {
    return const Setting(current: '', defaultValue: '', changed: false);
  }

  @override
  Future<Setting<String>> getLlmReasoningEffort() async {
    return const Setting(current: '', defaultValue: '', changed: false);
  }

  @override
  Future<Setting<bool>> getKeepScreenOn() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<bool>> getBackgroundMotionEnabled() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<bool>> getExperimentalRichInlineFontSizeGlitching() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<bool>> getExperimentalAnnotationFontSizeGlitching() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<bool>> getExperimentalStripTimestampsBeforeRender() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<bool>> getTrayEnabled() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<bool>> getHideToTrayOnClose() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<String>> getLyricsStreamPath() async {
    return const Setting(current: '', defaultValue: '', changed: false);
  }

  @override
  Future<Setting<String>> getTranslationStreamPath() async {
    return const Setting(current: '', defaultValue: '', changed: false);
  }
}

class _TestLyricsProvider extends LyricsProvider {
  _TestLyricsProvider()
    : super(
        mediaService: _FakeMediaService(),
        lyricsService: LyricsService(),
        settingsService: _FakeSettingsService(),
        cacheService: LyricsCacheService(),
      );

  static final List<Lyric> _testLyrics = [
    Lyric(startTime: Duration.zero, text: 'One line'),
  ];

  static final LyricsResult _testResult = LyricsResult(
    lyrics: _testLyrics,
    source: '',
    isSynced: true,
  );

  /// Rows highlighted by their own time window. The real provider fills this
  /// from the position; the fakes here set it explicitly.
  final ActiveLineSet activeLineSet = ActiveLineSet({0});

  @override
  ActiveLineSet get activeLines => activeLineSet;

  void setActive(Set<int> indexes) => activeLineSet.update(indexes);

  @override
  List<Lyric> get lyrics => _testLyrics;

  @override
  LyricsResult get lyricsResult => _testResult;

  @override
  LyricsResult? get translationResult => null;

  @override
  int get currentIndex => 0;

  @override
  bool get isInterlude => false;

  @override
  bool get isLoading => false;

  @override
  bool get isPlaying => false;

  @override
  Duration get currentPosition => Duration.zero;

  @override
  Duration get globalOffset => Duration.zero;

  @override
  Duration get trackOffset => Duration.zero;

  @override
  double interludeProgressForPosition(Duration position) => 0.0;

  @override
  Duration get interludeDuration => Duration.zero;

  @override
  Future<void> seek(Duration position) async {}
}

Widget _buildHarness({
  required LyricsProvider provider,
  required double width,
  required double height,
  required VoidCallback onViewportResized,
  bool isManualScrolling = false,
}) {
  return TranslationProvider(
    child: MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            height: height,
            child: ListenableBuilder(
              listenable: provider,
              builder: (context, _) => LyricsList(
                provider: provider,
                itemScrollController: ItemScrollController(),
                itemPositionsListener: ItemPositionsListener.create(),
                isManualScrolling: isManualScrolling,
                onUserInteraction: (_) {},
                onViewportResized: onViewportResized,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _UnsyncedListProvider extends _TestLyricsProvider {
  _UnsyncedListProvider(this.lines, {this.metadata, this.playing = false})
    : result = LyricsResult(lyrics: lines, source: 'Plain', isSynced: false);

  List<Lyric> lines;
  MediaMetadata? metadata;
  late LyricsResult result;
  int seekCount = 0;
  bool playing;

  static const Setting<double> fontSizeSetting = Setting(
    current: 36,
    defaultValue: 36,
    changed: false,
  );

  @override
  List<Lyric> get lyrics => lines;

  @override
  LyricsResult get lyricsResult => result;

  @override
  MediaMetadata? get currentMetadata => metadata;

  @override
  int get currentIndex => lines.length - 1;

  @override
  bool get isPlaying => playing;

  @override
  Setting<double> get fontSize => fontSizeSetting;

  @override
  Duration get globalOffset => const Duration(seconds: 30);

  @override
  Duration get trackOffset => const Duration(seconds: 30);

  @override
  MediaControlAbility get controlAbility => MediaControlAbility(
    canPlayPause: true,
    canGoNext: false,
    canGoPrevious: false,
    canSeek: true,
  );

  @override
  Future<void> seek(Duration position) async {
    seekCount++;
  }

  void replaceLines(List<Lyric> next) {
    lines = next;
    result = LyricsResult(lyrics: next, source: 'Plain', isSynced: false);
    notifyListeners();
  }
}

ScrollPosition _scrollOffset(WidgetTester tester) {
  return tester.state<ScrollableState>(find.byType(Scrollable)).position;
}

class _InterludeListProvider extends _TestLyricsProvider {
  _InterludeListProvider({required this.interludeLength});

  final Duration interludeLength;
  int index = 0;

  static final List<Lyric> _lines = [
    Lyric(startTime: Duration.zero, text: 'Before'),
    Lyric(startTime: const Duration(seconds: 5), text: ''),
    Lyric(startTime: const Duration(seconds: 10), text: 'After'),
  ];

  static final LyricsResult _result = LyricsResult(
    lyrics: _lines,
    source: '',
    isSynced: true,
  );

  @override
  List<Lyric> get lyrics => _lines;

  @override
  LyricsResult get lyricsResult => _result;

  @override
  int get currentIndex => index;

  @override
  bool get isInterlude => index == 1;

  @override
  double interludeProgressForPosition(Duration position) => 0.1;

  @override
  Duration get interludeDuration =>
      index == 1 ? interludeLength : Duration.zero;

  void moveTo(int next) {
    index = next;
    setActive({next});
    notifyListeners();
  }
}

class _RichSeedProvider extends _TestLyricsProvider {
  static final List<Lyric> _lines = [
    Lyric(
      startTime: Duration.zero,
      text: 'Hello world',
      inlineParts: [
        LyricInlinePart(
          startTime: Duration.zero,
          endTime: const Duration(seconds: 6),
          text: 'Hello ',
        ),
        LyricInlinePart(
          startTime: const Duration(seconds: 6),
          endTime: const Duration(seconds: 12),
          text: 'world',
        ),
      ],
    ),
  ];

  static final LyricsResult _result = LyricsResult(
    lyrics: _lines,
    source: '',
    isSynced: true,
  );

  @override
  List<Lyric> get lyrics => _lines;

  @override
  LyricsResult get lyricsResult => _result;

  @override
  Duration get currentPosition => const Duration(seconds: 10);
}

class _ApproachProvider extends _TestLyricsProvider {
  static List<LyricInlinePart> _parts(String a, String b, int start) => [
    LyricInlinePart(
      startTime: Duration(milliseconds: start),
      endTime: Duration(milliseconds: start + 400),
      text: a,
    ),
    LyricInlinePart(
      startTime: Duration(milliseconds: start + 400),
      endTime: Duration(milliseconds: start + 800),
      text: b,
    ),
  ];

  static final List<Lyric> _lines = [
    Lyric(
      startTime: Duration.zero,
      text: 'First line',
      inlineParts: _parts('First ', 'line', 0),
    ),
    Lyric(
      startTime: const Duration(milliseconds: 800),
      text: 'Second line',
      inlineParts: _parts('Second ', 'line', 800),
    ),
  ];

  static final LyricsResult _result = LyricsResult(
    lyrics: _lines,
    source: '',
    isSynced: true,
  );

  Duration position = const Duration(milliseconds: 300);

  @override
  List<Lyric> get lyrics => _lines;

  @override
  LyricsResult get lyricsResult => _result;

  @override
  int get approachingIndex => 1;

  @override
  Duration get currentPosition => position;
}

class _RunProvider extends _TestLyricsProvider {
  _RunProvider() {
    setActive({index});
  }

  static Lyric _line(String text, int start) {
    final words = text.split(' ');
    return Lyric(
      startTime: Duration(milliseconds: start),
      text: text,
      inlineParts: [
        for (final (i, w) in words.indexed)
          LyricInlinePart(
            startTime: Duration(milliseconds: start + i * 300),
            endTime: Duration(milliseconds: start + i * 300 + 300),
            text: i == words.length - 1 ? w : '$w ',
          ),
      ],
    );
  }

  static final List<Lyric> _lines = [
    for (var i = 0; i < 10; i++) _line('Calling to me number $i', i * 2000),
  ];
  static final LyricsResult _result = LyricsResult(
    lyrics: _lines,
    source: '',
    isSynced: true,
  );

  int index = 3;

  @override
  List<Lyric> get lyrics => _lines;
  @override
  LyricsResult get lyricsResult => _result;
  @override
  int get currentIndex => index;
  @override
  Duration get currentPosition => _lines[index].startTime;

  void moveTo(int next) {
    index = next;
    setActive({next});
    notifyListeners();
  }
}

/// Rows whose highlight comes from [activeLines] alone: [index] is the focus
/// row the list scrolls to, which is not the same as the highlighted set once
/// lines overlap.
class _WindowListProvider extends _TestLyricsProvider {
  _WindowListProvider(
    this._lines, {
    required this.index,
    required Set<int> active,
    this.position = Duration.zero,
  }) : _result = LyricsResult(lyrics: _lines, source: '', isSynced: true) {
    setActive(active);
  }

  final List<Lyric> _lines;
  final LyricsResult _result;
  final Duration position;
  int index;

  @override
  List<Lyric> get lyrics => _lines;

  @override
  LyricsResult get lyricsResult => _result;

  @override
  int get currentIndex => index;

  @override
  Duration get currentPosition => position;
}

final Finder _blankLine = find.byWidgetPredicate(
  (widget) => widget is LyricLine && widget.lyric.text.isEmpty,
);

/// One piece of an info row: its text, and whether it rendered as a link.
typedef _InfoSegment = ({String text, bool link});

void _collectInfo(Widget widget, List<_InfoSegment> out) {
  switch (widget) {
    case Text(:final data, :final style):
      out.add((
        text: data ?? '',
        link: style?.decoration == TextDecoration.underline,
      ));
    case Wrap(:final children):
      for (final child in children) {
        _collectInfo(child, out);
      }
    case Padding(:final child):
      if (child != null) _collectInfo(child, out);
    case MouseRegion(:final child):
      if (child != null) _collectInfo(child, out);
    case GestureDetector(:final child):
      if (child != null) _collectInfo(child, out);
  }
}

class _InfoLineProvider extends _TestLyricsProvider {
  _InfoLineProvider({required this.result, this.translation});

  final LyricsResult result;
  final LyricsResult? translation;

  static final List<Lyric> _lines = [
    Lyric(startTime: Duration.zero, text: 'One line'),
  ];

  @override
  List<Lyric> get lyrics => result.lyrics.isEmpty ? _lines : result.lyrics;

  @override
  LyricsResult get lyricsResult => result;

  @override
  LyricsResult? get translationResult => translation;

  @override
  int get currentIndex => 0;
}

List<List<_InfoSegment>> _infoRows(WidgetTester tester) {
  final column = tester.widget<Column>(
    find.byKey(const ValueKey('lyricsInfoLine')),
  );
  final rows = <List<_InfoSegment>>[];
  for (final child in column.children) {
    if (child is! Padding || child.child == null) continue;
    final segments = <_InfoSegment>[];
    _collectInfo(child.child!, segments);
    rows.add(segments);
  }
  return rows;
}

String _rowText(List<_InfoSegment> row) =>
    row.map((segment) => segment.text).join();

List<String> _rowLinks(List<_InfoSegment> row) => [
  for (final segment in row)
    if (segment.link) segment.text,
];

LyricsResult _lyrics({
  required String source,
  LyricProviderType? provider,
  String? sourceUrl,
  String? writtenBy,
  String? composer,
  String? copyright,
  List<LyricsCredit>? contributors,
  String? contributor,
  String? contributorUrl,
}) => LyricsResult(
  lyrics: const [],
  source: source,
  sourceProvider: provider,
  sourceUrl: sourceUrl,
  writtenBy: writtenBy,
  composer: composer,
  copyright: copyright,
  contributors: contributors,
  contributor: contributor,
  contributorUrl: contributorUrl,
);

LyricsResult _translation({
  required String provider,
  String? sourceUrl,
  String? legacyContributor,
  List<LyricsCredit>? contributors,
}) => LyricsResult(
  lyrics: const [],
  source: provider,
  translation: true,
  language: 'zh_CN',
  translationProvider: provider,
  translationSourceUrl: sourceUrl,
  translationContributor: legacyContributor,
  translationContributors: contributors,
);

Future<void> _pumpInfoLine(WidgetTester tester, LyricsProvider provider) async {
  await tester.pumpWidget(
    _buildHarness(
      provider: provider,
      width: 600,
      height: 600,
      onViewportResized: () {},
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'debounces viewport resnaps and ignores repeated same-size layouts',
    (tester) async {
      LocaleSettings.setLocaleSync(AppLocale.en);
      final provider = _TestLyricsProvider();
      var resizeCount = 0;

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 240,
          height: 320,
          onViewportResized: () {
            resizeCount++;
          },
        ),
      );
      await tester.pump();

      expect(resizeCount, 0);

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 240,
          height: 320,
          onViewportResized: () {
            resizeCount++;
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));

      expect(resizeCount, 0);

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 260,
          height: 320,
          onViewportResized: () {
            resizeCount++;
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 49));

      expect(resizeCount, 0);

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 300,
          height: 320,
          onViewportResized: () {
            resizeCount++;
          },
        ),
      );
      await tester.pump(const Duration(milliseconds: 49));

      expect(resizeCount, 0);

      await tester.pump(const Duration(milliseconds: 1));

      expect(resizeCount, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      provider.dispose();
    },
  );

  testWidgets(
    'unsynced lyrics scroll with the track and skip highlight effects',
    (tester) async {
      LocaleSettings.setLocaleSync(AppLocale.en);
      const duration = Duration(minutes: 3);
      final lines = List<Lyric>.generate(
        80,
        (index) => Lyric(
          startTime: Duration.zero,
          text: 'Line $index',
          translation: index == 0 ? '译文' : null,
        ),
      );
      final provider = _UnsyncedListProvider(
        lines,
        metadata: MediaMetadata(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          duration: duration,
          artUrl: 'fallback',
        ),
      );

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 240,
          height: 320,
          onViewportResized: () {},
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LyricLine), findsNothing);
      expect(find.byType(ImageFiltered), findsNothing);
      expect(find.byType(ScrollablePositionedList), findsNothing);
      expect(find.text('译文'), findsOneWidget);

      final line = tester.widget<Text>(find.text('Line 0'));
      expect(line.style?.fontFamily, 'Outfit');
      expect(line.style?.fontSize, 36);
      expect(line.style?.color, Colors.white);

      for (final element in find.byType(GestureDetector).evaluate()) {
        expect((element.widget as GestureDetector).onDoubleTap, isNull);
      }

      await tester.tap(find.text('Line 0'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Line 0'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(provider.seekCount, 0);
      expect(_scrollOffset(tester).pixels, 0);

      provider.currentPositionNotifier.value = duration ~/ 2;
      await tester.pumpAndSettle();

      final halfway = _scrollOffset(tester);
      expect(halfway.pixels, closeTo(halfway.maxScrollExtent * 0.5, 1));

      provider.dispose();
    },
  );

  testWidgets('unsynced position ticks do not rebuild the list', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    const duration = Duration(minutes: 3);
    final provider = _UnsyncedListProvider(
      List<Lyric>.generate(
        40,
        (index) => Lyric(startTime: Duration.zero, text: 'Line $index'),
      ),
      metadata: MediaMetadata(
        title: 'Song',
        artist: const ['Artist'],
        album: 'Album',
        duration: duration,
        artUrl: 'fallback',
      ),
    );

    Future<void> pumpList() {
      return tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 240,
          height: 320,
          onViewportResized: () {},
        ),
      );
    }

    await pumpList();
    await tester.pumpAndSettle();

    final lineElement = find.text('Line 0').evaluate().single;
    final lineWidget = lineElement.widget;
    final listElement = find.byType(ListView).evaluate().single;

    provider.currentPositionNotifier.value = const Duration(seconds: 1);
    await tester.pumpAndSettle();

    expect(
      identical(find.text('Line 0').evaluate().single, lineElement),
      isTrue,
    );
    expect(identical(lineElement.widget, lineWidget), isTrue);
    expect(
      identical(find.byType(ListView).evaluate().single, listElement),
      isTrue,
    );
    expect(_scrollOffset(tester).pixels, greaterThan(0));

    await pumpList();
    await tester.pump();

    expect(
      identical(find.text('Line 0').evaluate().single, lineElement),
      isTrue,
    );
    expect(identical(lineElement.widget, lineWidget), isTrue);

    provider.replaceLines(
      List<Lyric>.generate(
        8,
        (index) => Lyric(startTime: Duration.zero, text: 'Next $index'),
      ),
    );
    await tester.pump();

    expect(find.text('Line 0'), findsNothing);
    expect(find.text('Next 0'), findsOneWidget);

    provider.dispose();
  });

  testWidgets('unsynced lyrics do not scroll without a track duration', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final lines = List<Lyric>.generate(
      40,
      (index) => Lyric(startTime: Duration.zero, text: 'Line $index'),
    );
    final provider = _UnsyncedListProvider(
      lines,
      metadata: MediaMetadata(
        title: 'Song',
        artist: const ['Artist'],
        album: 'Album',
        duration: Duration.zero,
        artUrl: 'fallback',
      ),
    );

    await tester.pumpWidget(
      _buildHarness(
        provider: provider,
        width: 240,
        height: 320,
        onViewportResized: () {},
      ),
    );
    await tester.pump();

    provider.currentPositionNotifier.value = const Duration(seconds: 30);
    await tester.pump();
    expect(_scrollOffset(tester).pixels, 0);

    provider.metadata = null;
    provider.notifyListeners();
    provider.currentPositionNotifier.value = const Duration(seconds: 90);
    await tester.pump();
    expect(_scrollOffset(tester).pixels, 0);

    provider.dispose();
  });

  testWidgets('manual scrolling pauses unsynced progress follow', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    const duration = Duration(minutes: 3);
    final provider = _UnsyncedListProvider(
      List<Lyric>.generate(
        40,
        (index) => Lyric(startTime: Duration.zero, text: 'Line $index'),
      ),
      metadata: MediaMetadata(
        title: 'Song',
        artist: const ['Artist'],
        album: 'Album',
        duration: duration,
        artUrl: 'fallback',
      ),
    );

    Future<void> pumpList({required bool manual}) {
      return tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 240,
          height: 320,
          isManualScrolling: manual,
          onViewportResized: () {},
        ),
      );
    }

    await pumpList(manual: true);
    await tester.pumpAndSettle();
    provider.currentPositionNotifier.value = duration ~/ 2;
    await tester.pumpAndSettle();
    expect(_scrollOffset(tester).pixels, 0);

    await pumpList(manual: false);
    await tester.pumpAndSettle();
    final position = _scrollOffset(tester);
    expect(position.pixels, closeTo(position.maxScrollExtent * 0.5, 1));

    provider.dispose();
  });

  testWidgets(
    'playing unsynced lyrics advance at a constant rate and ignore small corrections',
    (tester) async {
      LocaleSettings.setLocaleSync(AppLocale.en);
      const duration = Duration(seconds: 60);
      final provider = _UnsyncedListProvider(
        List<Lyric>.generate(
          40,
          (index) => Lyric(startTime: Duration.zero, text: 'Line $index'),
        ),
        playing: true,
        metadata: MediaMetadata(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          duration: duration,
          artUrl: 'fallback',
        ),
      );

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 240,
          height: 320,
          onViewportResized: () {},
        ),
      );
      await tester.pump();

      final extent = _scrollOffset(tester).maxScrollExtent;
      final perSecond = extent / duration.inSeconds;
      final start = _scrollOffset(tester).pixels;

      await tester.pump(const Duration(seconds: 1));
      final afterOne = _scrollOffset(tester).pixels;
      expect(_scrollOffset(tester).maxScrollExtent, closeTo(extent, 0.5));
      await tester.pump(const Duration(seconds: 1));
      final afterTwo = _scrollOffset(tester).pixels;

      expect(afterOne - start, closeTo(perSecond, 1.5));
      expect(afterTwo - afterOne, closeTo(perSecond, 1.5));
      expect(afterOne, greaterThan(start));
      expect(afterTwo, greaterThan(afterOne));

      // 2s of playback versus a 1s sample is inside the seek snap window.
      // The linear run must keep its speed instead of restarting behind.
      provider.currentPositionNotifier.value = const Duration(seconds: 1);
      expect(_scrollOffset(tester).pixels, closeTo(afterTwo, 1));
      await tester.pump(const Duration(seconds: 1));
      final afterThree = _scrollOffset(tester).pixels;
      expect(afterThree - afterTwo, closeTo(perSecond, 1.5));
      expect(afterThree, greaterThan(afterTwo));

      provider.currentPositionNotifier.value = const Duration(seconds: 30);
      expect(_scrollOffset(tester).pixels, closeTo(extent * 0.5, 1.5));

      provider.currentPositionNotifier.value = const Duration(seconds: 10);
      expect(_scrollOffset(tester).pixels, closeTo(extent * 10 / 60, 1.5));

      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    },
  );

  testWidgets(
    'interlude indicator overlays the blank line without resizing the row',
    (tester) async {
      LocaleSettings.setLocaleSync(AppLocale.en);
      final provider = _InterludeListProvider(
        interludeLength: const Duration(seconds: 5),
      );

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 320,
          height: 480,
          onViewportResized: () {},
        ),
      );
      await tester.pumpAndSettle();

      final lineElement = _blankLine.evaluate().single;
      final restingHeight = tester.getSize(_blankLine).height;
      expect(find.byType(InterludeIndicator), findsNothing);

      provider.moveTo(1);
      await tester.pump();

      expect(find.byType(InterludeIndicator), findsOneWidget);
      expect(identical(_blankLine.evaluate().single, lineElement), isTrue);
      // Entering the interlude does not snap the row to another height. It
      // grows only through the LyricLine's own highlight padding tween.
      expect(tester.getSize(_blankLine).height, closeTo(restingHeight, 0.5));

      await tester.pump(const Duration(milliseconds: 600));
      final highlightedHeight = tester.getSize(_blankLine).height;
      expect(highlightedHeight, closeTo(restingHeight + 16, 0.5));
      expect(
        tester.getSize(find.byType(InterludeIndicator)).height,
        closeTo(highlightedHeight, 0.5),
      );

      provider.moveTo(2);
      await tester.pump();

      expect(find.byType(InterludeIndicator), findsNothing);
      expect(identical(_blankLine.evaluate().single, lineElement), isTrue);
      expect(
        tester.getSize(_blankLine).height,
        closeTo(highlightedHeight, 0.5),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    },
  );

  testWidgets('rich row seeds its resync snapshot from the live position', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _RichSeedProvider();
    // The last resync happened at 1s (line start). The row is mounted at 10s,
    // e.g. after a rotation remounts the list mid-line.
    provider.positionResyncNotifier.value = const Duration(seconds: 1);

    await tester.pumpWidget(
      _buildHarness(
        provider: provider,
        width: 320,
        height: 480,
        onViewportResized: () {},
      ),
    );
    await tester.pump();

    final line = tester.widget<LyricLine>(find.byType(LyricLine));
    expect(line.adjustedPosition, const Duration(seconds: 10));

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('interludes too short to animate stay a blank line', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _InterludeListProvider(
      interludeLength: const Duration(milliseconds: 600),
    );

    await tester.pumpWidget(
      _buildHarness(
        provider: provider,
        width: 320,
        height: 480,
        onViewportResized: () {},
      ),
    );
    await tester.pumpAndSettle();
    final restingHeight = tester.getSize(_blankLine).height;

    provider.moveTo(1);
    await tester.pumpAndSettle();

    expect(find.byType(InterludeIndicator), findsNothing);
    expect(tester.getSize(_blankLine).height, closeTo(restingHeight + 16, 0.5));

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('the approaching row holds a resync snapshot', (tester) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _ApproachProvider();
    await tester.pumpWidget(
      _buildHarness(
        provider: provider,
        width: 320,
        height: 480,
        onViewportResized: () {},
      ),
    );
    await tester.pump();
    LyricLine second() => tester.widget<LyricLine>(
      find.byWidgetPredicate(
        (w) => w is LyricLine && w.lyric.text == 'Second line',
      ),
    );
    expect(second().isApproaching, isTrue);
    final snapshot = second().adjustedPosition;

    // Its words already play on their own clock, which treats a moved
    // position as an offset nudge. A live position on every rebuild would
    // count playback twice.
    provider.position = const Duration(milliseconds: 550);
    provider.notifyListeners();
    await tester.pump();
    expect(second().adjustedPosition, snapshot);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('rows settle with the line change and stay put after it', (
    tester,
  ) async {
    // Outfit lays a line of placeholders (rich text) out about a pixel taller
    // than plain text, which the default test font does not.
    await tester.runAsync(() async {
      final loader = FontLoader('Outfit')
        ..addFont(rootBundle.load('assets/fonts/Outfit/VariableFont_wght.ttf'));
      await loader.load();
    });
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _RunProvider();
    await tester.pumpWidget(
      _buildHarness(
        provider: provider,
        width: 400,
        height: 900,
        onViewportResized: () {},
      ),
    );
    await tester.pumpAndSettle();

    Map<String, double> heights() => {
      for (final e in find.byType(LyricLine).evaluate())
        (e.widget as LyricLine).lyric.text:
            (e.renderObject! as RenderBox).size.height,
    };

    for (final next in [4, 5, 6]) {
      provider.moveTo(next);
      // The line change's own transitions (including a row turning plain,
      // eased) take 500ms.
      for (var f = 0; f < 40; f++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final settled = heights();
      // Nothing may move once they are done: a row turning plain then would
      // shift every row below it after the scroll has stopped.
      for (var f = 0; f < 60; f++) {
        await tester.pump(const Duration(milliseconds: 16));
        final now = heights();
        for (final entry in now.entries) {
          final before = settled[entry.key];
          if (before == null) continue;
          expect(
            entry.value,
            closeTo(before, 0.05),
            reason: '${entry.key} after moving to $next, frame $f',
          );
        }
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('a Unison credit links the provider, the song and the curator', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _InfoLineProvider(
      result: _lyrics(
        source: 'Unison',
        provider: LyricProviderType.unison,
        sourceUrl: 'https://unison.betterlyrics.org/song/Ugr4KKK_SqY',
        contributors: const [
          LyricsCredit(
            name: 'boidu',
            url: 'https://unison.betterlyrics.org/curator/abc123',
          ),
        ],
      ),
    );
    await _pumpInfoLine(tester, provider);

    final rows = _infoRows(tester);
    expect(rows, hasLength(1));
    expect(
      _rowText(rows.single),
      'Lyrics from Unison Source - submitted by boidu',
    );
    expect(_rowLinks(rows.single), ['Unison', 'Source', 'boidu']);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('Netease lyrics and translation each credit their own users', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _InfoLineProvider(
      result: _lyrics(
        source: 'Netease Music (cached)',
        sourceUrl: 'https://music.163.com/#/song?id=536622304',
        contributors: const [
          LyricsCredit(
            name: '意外的雪景',
            url: 'https://music.163.com/#/user/home?id=44813993',
          ),
        ],
      ),
      translation: _translation(
        provider: 'Netease Music (cached)',
        sourceUrl: 'https://music.163.com/#/song?id=536622304',
        contributors: const [
          LyricsCredit(
            name: 'Vanilla_haruka',
            url: 'https://music.163.com/#/user/home?id=93746501',
          ),
        ],
      ),
    );
    await _pumpInfoLine(tester, provider);

    final rows = _infoRows(tester);
    expect(rows, hasLength(2));
    expect(
      _rowText(rows[0]),
      'Lyrics from Netease Music Source - submitted by 意外的雪景',
    );
    expect(_rowLinks(rows[0]), ['Netease Music', 'Source', '意外的雪景']);
    expect(
      _rowText(rows[1]),
      'Translation from Netease Music Source - submitted by Vanilla_haruka',
    );
    expect(_rowLinks(rows[1]), ['Netease Music', 'Source', 'Vanilla_haruka']);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('no source page and no contributors leaves just the provider', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _InfoLineProvider(
      result: _lyrics(source: 'LRCLIB', provider: LyricProviderType.lrclib),
    );
    await _pumpInfoLine(tester, provider);

    final rows = _infoRows(tester);
    expect(rows, hasLength(1));
    expect(_rowText(rows.single), 'Lyrics from LRCLIB');
    expect(_rowLinks(rows.single), ['LRCLIB']);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('metadata rows stay between the lyrics and translation rows', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _InfoLineProvider(
      result: _lyrics(
        source: 'QQ Music',
        provider: LyricProviderType.qqmusic,
        sourceUrl: 'https://y.qq.com/n/ryqq/songDetail/0039MnYb0qxYhV',
        writtenBy: 'Writer',
        composer: 'Composer',
        copyright: 'Label',
      ),
      translation: _translation(provider: 'QQ Music'),
    );
    await _pumpInfoLine(tester, provider);

    final rows = _infoRows(tester);
    expect(rows.map(_rowText), [
      'Lyrics from QQ Music Source',
      'Written by: Writer',
      'Composer: Composer',
      'Copyright: Label',
      'Translation from QQ Music',
    ]);
    expect(_rowLinks(rows.first), ['QQ Music', 'Source']);
    expect(_rowLinks(rows.last), ['QQ Music']);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('an LLM translation credits the model without links', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _InfoLineProvider(
      result: _lyrics(source: 'LRCLIB', provider: LyricProviderType.lrclib),
      translation: _translation(
        provider: 'LLM Translation',
        legacyContributor: 'Model gpt-x, Request Elapsed 3s',
        contributors: const [LyricsCredit(name: 'gpt-x')],
      ),
    );
    await _pumpInfoLine(tester, provider);

    final rows = _infoRows(tester);
    expect(
      _rowText(rows.last),
      'Translation from LLM Translation - submitted by gpt-x',
    );
    expect(_rowLinks(rows.last), isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('the legacy single contributor still renders as a credit', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _InfoLineProvider(
      result: _lyrics(
        source: 'Unison',
        provider: LyricProviderType.unison,
        contributor: 'boidu',
        contributorUrl: 'https://unison.betterlyrics.org/curator/abc123',
      ),
    );
    await _pumpInfoLine(tester, provider);

    final rows = _infoRows(tester);
    expect(_rowText(rows.single), 'Lyrics from Unison - submitted by boidu');
    expect(_rowLinks(rows.single), ['Unison', 'boidu']);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('the Richify marker stays visible after a known provider', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _InfoLineProvider(
      result: _lyrics(
        source: 'Unison ✨ Richified',
        provider: LyricProviderType.unison,
        sourceUrl: 'https://unison.betterlyrics.org/song/Ugr4KKK_SqY',
      ),
    );
    await _pumpInfoLine(tester, provider);

    final rows = _infoRows(tester);
    expect(_rowText(rows.single), 'Lyrics from Unison Source ✨ Richified');
    expect(_rowLinks(rows.single), ['Unison', 'Source']);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  testWidgets('an unknown source label stays as written', (tester) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _InfoLineProvider(
      result: _lyrics(source: 'Some Feed (cached)'),
    );
    await _pumpInfoLine(tester, provider);

    final rows = _infoRows(tester);
    expect(_rowText(rows.single), 'Lyrics from Some Feed');
    expect(_rowLinks(rows.single), isEmpty);

    await tester.pumpWidget(const SizedBox.shrink());
    provider.dispose();
  });

  group('active line windows', () {
    LyricLine row(WidgetTester tester, String text) => tester.widget<LyricLine>(
      find.byWidgetPredicate((w) => w is LyricLine && w.lyric.text == text),
    );

    testWidgets(
      'overlapping rows highlight together, each for its own window',
      (tester) async {
        LocaleSettings.setLocaleSync(AppLocale.en);
        final provider = _WindowListProvider(
          [
            Lyric(
              startTime: Duration.zero,
              endTime: const Duration(seconds: 10),
              text: 'Lead line',
            ),
            Lyric(
              startTime: const Duration(seconds: 5),
              endTime: const Duration(seconds: 12),
              text: 'Echo line',
            ),
            Lyric(
              startTime: const Duration(seconds: 20),
              endTime: const Duration(seconds: 30),
              text: 'After line',
            ),
          ],
          index: 1,
          active: {0, 1},
          position: const Duration(seconds: 6),
        );

        await tester.pumpWidget(
          _buildHarness(
            provider: provider,
            width: 400,
            height: 480,
            onViewportResized: () {},
          ),
        );
        await tester.pump();

        expect(row(tester, 'Lead line').isHighlighted, isTrue);
        expect(row(tester, 'Echo line').isHighlighted, isTrue);
        expect(row(tester, 'After line').isHighlighted, isFalse);
        // Scroll targeting still follows the newest line.
        expect(row(tester, 'Echo line').distance, 0);
        expect(row(tester, 'Lead line').distance, -1);

        // An active-set change does not rebuild the list: rows hear it
        // themselves. A row that did not flip keeps its widget instance, and
        // the untouched row proves the item builder did not rerun.
        final untouched = row(tester, 'After line');
        provider.setActive({1});
        await tester.pump();
        expect(row(tester, 'Lead line').isHighlighted, isFalse);
        expect(row(tester, 'Echo line').isHighlighted, isTrue);
        expect(identical(row(tester, 'After line'), untouched), isTrue);

        provider.setActive({0, 1});
        await tester.pump();
        expect(row(tester, 'Lead line').isHighlighted, isTrue);
        expect(identical(row(tester, 'After line'), untouched), isTrue);

        await tester.pumpWidget(const SizedBox.shrink());
        provider.dispose();
      },
    );

    testWidgets('the last row stays highlighted through the outro', (
      tester,
    ) async {
      LocaleSettings.setLocaleSync(AppLocale.en);
      // The provider keeps the final row lit past its own end (it has no next
      // start to hand over to), so the row the list is still scrolled to does
      // not dim while the track plays out.
      final provider = _WindowListProvider(
        [
          Lyric(
            startTime: Duration.zero,
            endTime: const Duration(seconds: 10),
            text: 'Lead line',
          ),
          Lyric(
            startTime: const Duration(seconds: 5),
            endTime: const Duration(seconds: 20),
            text: 'Echo line',
          ),
        ],
        index: 1,
        active: {1},
        position: const Duration(seconds: 25),
      );

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 400,
          height: 480,
          onViewportResized: () {},
        ),
      );
      await tester.pump();

      expect(row(tester, 'Lead line').isHighlighted, isFalse);
      expect(row(tester, 'Echo line').isHighlighted, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    });

    testWidgets('non-overlapping lyrics keep one highlighted row', (
      tester,
    ) async {
      LocaleSettings.setLocaleSync(AppLocale.en);
      final provider = _WindowListProvider(
        [
          Lyric(
            startTime: Duration.zero,
            endTime: const Duration(seconds: 5),
            text: 'Before',
          ),
          Lyric(
            startTime: const Duration(seconds: 5),
            endTime: const Duration(seconds: 10),
            text: 'Current',
          ),
          Lyric(
            startTime: const Duration(seconds: 10),
            endTime: const Duration(seconds: 15),
            text: 'After',
          ),
        ],
        index: 1,
        active: {1},
        position: const Duration(seconds: 7),
      );

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 400,
          height: 480,
          onViewportResized: () {},
        ),
      );
      await tester.pump();

      expect(row(tester, 'Before').isHighlighted, isFalse);
      expect(row(tester, 'Current').isHighlighted, isTrue);
      expect(row(tester, 'After').isHighlighted, isFalse);
      expect(row(tester, 'Current').distance, 0);
      expect(row(tester, 'Before').distance, -1);
      expect(row(tester, 'After').distance, 1);
      expect(row(tester, 'Before').isPrerendered, isTrue);
      expect(row(tester, 'After').isPrerendered, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    });

    testWidgets('two active rows settle and stop moving', (tester) async {
      // Outfit lays a line of placeholders (rich text) out about a pixel
      // taller than plain text, which the default test font does not.
      await tester.runAsync(() async {
        final loader = FontLoader('Outfit')
          ..addFont(
            rootBundle.load('assets/fonts/Outfit/VariableFont_wght.ttf'),
          );
        await loader.load();
      });
      LocaleSettings.setLocaleSync(AppLocale.en);

      Lyric line(String text, int start, int end) {
        final words = text.split(' ');
        return Lyric(
          startTime: Duration(milliseconds: start),
          endTime: Duration(milliseconds: end),
          text: text,
          inlineParts: [
            for (final (i, w) in words.indexed)
              LyricInlinePart(
                startTime: Duration(milliseconds: start + i * 300),
                endTime: Duration(milliseconds: start + i * 300 + 300),
                text: i == words.length - 1 ? w : '$w ',
              ),
          ],
        );
      }

      // The second line starts while the first is still sung.
      final provider = _WindowListProvider(
        [
          line('Lead line singing on', 0, 6000),
          line('Echo line', 3000, 9000),
          line('After line', 9000, 12000),
        ],
        index: 1,
        active: {0, 1},
        position: const Duration(milliseconds: 4000),
      );

      await tester.pumpWidget(
        _buildHarness(
          provider: provider,
          width: 400,
          height: 900,
          onViewportResized: () {},
        ),
      );
      await tester.pumpAndSettle();

      Map<String, double> heights() => {
        for (final e in find.byType(LyricLine).evaluate())
          (e.widget as LyricLine).lyric.text:
              (e.renderObject! as RenderBox).size.height,
      };

      // Both rows stay highlighted for the whole overlap.
      expect(row(tester, 'Lead line singing on').isHighlighted, isTrue);
      expect(row(tester, 'Echo line').isHighlighted, isTrue);

      for (var f = 0; f < 40; f++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final settled = heights();
      for (var f = 0; f < 60; f++) {
        await tester.pump(const Duration(milliseconds: 16));
        for (final entry in heights().entries) {
          final before = settled[entry.key];
          if (before == null) continue;
          expect(
            entry.value,
            closeTo(before, 0.05),
            reason: '${entry.key} after $f frames',
          );
        }
      }

      // The older row's window ends: it drops out on its own.
      provider.setActive({1});
      await tester.pump();
      expect(row(tester, 'Lead line singing on').isHighlighted, isFalse);
      expect(row(tester, 'Echo line').isHighlighted, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    });
  });
}
