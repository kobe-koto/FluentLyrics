import 'dart:ui' show ImageFilter;

import 'package:fluent_lyrics/constants/app_defaults.dart';
import 'package:fluent_lyrics/i18n/strings.g.dart';
import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/models/lyric_provider_type.dart';
import 'package:fluent_lyrics/models/setting.dart';
import 'package:fluent_lyrics/providers/active_line_set.dart';
import 'package:fluent_lyrics/providers/lyrics_provider.dart';
import 'package:fluent_lyrics/screens/lyrics_screen.dart';
import 'package:fluent_lyrics/services/lyrics_service.dart';
import 'package:fluent_lyrics/services/media_service.dart';
import 'package:fluent_lyrics/services/providers/lyrics_cache_service.dart';
import 'package:fluent_lyrics/services/settings_service.dart';
import 'package:fluent_lyrics/widgets/line_wide_lyric.dart';
import 'package:fluent_lyrics/widgets/lyric_line.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    return const Setting(current: 2, defaultValue: 2, changed: false);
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
    return const Setting(current: false, defaultValue: false, changed: false);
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
    return const Setting(current: 42.0, defaultValue: 42.0, changed: false);
  }

  @override
  Future<Setting<double>> getInactiveScale() async {
    return const Setting(current: 1.0, defaultValue: 1.0, changed: false);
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

class _ScreenTestLyricsProvider extends LyricsProvider {
  _ScreenTestLyricsProvider()
    : super(
        mediaService: _FakeMediaService(),
        lyricsService: LyricsService(),
        settingsService: _FakeSettingsService(),
        cacheService: LyricsCacheService(),
      );

  /// Rows highlighted by their own window. The fakes here have no position
  /// feed, so each mirrors its single focus row into the set by hand, which is
  /// what the provider computes from the position for non-overlapping lines.
  final ActiveLineSet activeLineSet = ActiveLineSet({10});

  @override
  ActiveLineSet get activeLines => activeLineSet;

  void showOnly(int index) =>
      activeLineSet.update(index < 0 ? const <int>{} : {index});

  static final List<Lyric> _testLyrics = List.generate(
    20,
    (index) => Lyric(
      startTime: Duration(seconds: index),
      text: 'Line $index',
    ),
  );

  static final LyricsResult _testResult = LyricsResult(
    lyrics: _testLyrics,
    source: '',
    isSynced: true,
  );

  static const Setting<int> _linesBeforeSetting = Setting(
    current: 2,
    defaultValue: 2,
    changed: false,
  );

  static const Setting<double> _fontSizeSetting = Setting(
    current: 42.0,
    defaultValue: 42.0,
    changed: false,
  );

  static const Setting<double> _inactiveScaleSetting = Setting(
    current: 1.0,
    defaultValue: 1.0,
    changed: false,
  );

  static final MediaMetadata _metadata = MediaMetadata(
    title: 'Test Song',
    artist: const ['Test Artist'],
    album: 'Test Album',
    duration: const Duration(minutes: 3),
    artUrl: 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAusB9p2Xc6sAAAAASUVORK5CYII=',
  );

  @override
  List<Lyric> get lyrics => _testLyrics;

  @override
  LyricsResult get lyricsResult => _testResult;

  @override
  LyricsResult? get translationResult => null;

  @override
  MediaMetadata? get currentMetadata => _metadata;

  @override
  int get currentIndex => 10;

  @override
  Setting<int> get linesBefore => _linesBeforeSetting;

  @override
  Setting<double> get fontSize => _fontSizeSetting;

  @override
  Setting<double> get inactiveScale => _inactiveScaleSetting;

  @override
  bool get isInterlude => false;

  @override
  bool get isLoading => false;

  @override
  bool get isPlaying => false;

  @override
  Duration get currentPosition => const Duration(seconds: 10);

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

class _UnsyncedScreenProvider extends _ScreenTestLyricsProvider {
  _UnsyncedScreenProvider(this._lyrics);

  final List<Lyric> _lyrics;
  late final LyricsResult _result = LyricsResult(
    lyrics: _lyrics,
    source: 'Plain',
    isSynced: false,
  );

  @override
  List<Lyric> get lyrics => _lyrics;

  @override
  LyricsResult get lyricsResult => _result;

  @override
  int get currentIndex => _lyrics.length - 1;
}

/// Mutable provider that drives the lyrics through a track switch
/// (loading state -> new lyrics), mirroring how [LyricsProvider] notifies
/// its listeners when the media service reports a new track.
class _MutableTrackLyricsProvider extends _ScreenTestLyricsProvider {
  List<Lyric> _lyrics = const [];
  LyricsResult _result = LyricsResult(
    lyrics: const [],
    source: '',
    isSynced: false,
  );
  int _index = -1;
  int _approaching = -1;
  bool _loading = true;
  Setting<double>? _fontSize;

  @override
  Setting<double> get fontSize => _fontSize ?? super.fontSize;

  @override
  void setFontSize(double size) {
    _fontSize = Setting(
      current: size,
      defaultValue: super.fontSize.defaultValue,
      changed: size != super.fontSize.defaultValue,
    );
    notifyListeners();
  }

  void setSource(String source) {
    _result = _result.copyWith(source: source);
    notifyListeners();
  }

  @override
  List<Lyric> get lyrics => _lyrics;

  @override
  LyricsResult get lyricsResult => _result;

  @override
  int get currentIndex => _index;

  @override
  int get approachingIndex => _approaching;

  void approach(int index) {
    _approaching = index;
    notifyListeners();
  }

  @override
  bool get isLoading => _loading;

  @override
  MediaControlAbility get controlAbility => MediaControlAbility(
    canPlayPause: false,
    canGoNext: false,
    canGoPrevious: false,
    canSeek: true,
  );

  @override
  Future<void> seek(Duration position) async {
    _index = _lyrics.lastIndexWhere((lyric) => lyric.startTime <= position);
    _approaching = -1;
    showOnly(_index);
    notifyListeners();
  }

  void setTrack(List<Lyric> lyrics, {int index = 0}) {
    _lyrics = lyrics;
    _result = LyricsResult(lyrics: lyrics, source: '', isSynced: true);
    _index = index;
    _loading = false;
    showOnly(index);
    notifyListeners();
  }

  void beginLoading() {
    _lyrics = const [];
    _result = LyricsResult(lyrics: const [], source: '', isSynced: false);
    _index = -1;
    _loading = true;
    showOnly(-1);
    notifyListeners();
  }
}

/// Provider whose landscape leading space can be changed at runtime, so a test
/// can observe how the highlighted row is anchored in landscape.
class _LandscapeSpaceLyricsProvider extends _ScreenTestLyricsProvider {
  _LandscapeSpaceLyricsProvider(this._space);

  int _space;
  List<Lyric> _lyrics = const [];
  int _index = 0;

  @override
  Setting<int> get landscapeLeadingSpace => Setting(
    current: _space,
    defaultValue: AppDefaults.landscapeLeadingSpace,
    changed: _space != AppDefaults.landscapeLeadingSpace,
  );

  @override
  List<Lyric> get lyrics => _lyrics;

  @override
  int get currentIndex => _index;

  void setLandscapeSpace(int percent) => _space = percent;

  void setTrack(List<Lyric> lyrics, {int index = 0}) {
    // A fresh list instance makes the lyrics-reference change detection in
    // LyricsScreen fire, which is what re-anchors the list.
    _lyrics = List<Lyric>.of(lyrics);
    _index = index;
    showOnly(index);
    notifyListeners();
  }
}

Widget _buildHarness(LyricsProvider provider) {
  return TranslationProvider(
    child: ChangeNotifierProvider<LyricsProvider>.value(
      value: provider,
      child: const MaterialApp(home: LyricsScreen()),
    ),
  );
}

bool _isTextVisible(WidgetTester tester, String text, Size surfaceSize) {
  final finder = find.text(text);
  if (finder.evaluate().isEmpty) return false;
  final rect = tester.getRect(finder.first);
  return rect.bottom > 0 &&
      rect.right > 0 &&
      rect.top < surfaceSize.height &&
      rect.left < surfaceSize.width;
}

/// Product of every fade between [text] and the root. Geometry alone cannot
/// tell a painted row from one inside a list that ScrollablePositionedList
/// has faded out.
double _effectiveOpacity(WidgetTester tester, String text) {
  var opacity = 1.0;
  final fades = find.ancestor(
    of: find.text(text).first,
    matching: find.byType(FadeTransition),
  );
  for (final element in fades.evaluate()) {
    opacity *= (element.widget as FadeTransition).opacity.value;
  }
  return opacity;
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  Duration timeout = const Duration(seconds: 2),
  Duration step = const Duration(milliseconds: 50),
}) async {
  var elapsed = Duration.zero;
  while (elapsed < timeout) {
    if (condition()) return;
    await tester.pump(step);
    elapsed += step;
  }
}

/// Includes rows in the list's off-screen cache. Start recording once the
/// initial scroll has settled.
List<String> _recordLineBuilds() {
  final lines = <String>[];
  final previous = debugOnRebuildDirtyWidget;
  debugOnRebuildDirtyWidget = (element, builtOnce) {
    previous?.call(element, builtOnce);
    final widget = element.widget;
    if (widget is LyricLine) lines.add(widget.lyric.text);
  };
  addTearDown(() => debugOnRebuildDirtyWidget = previous);
  return lines;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final size in const [Size(390, 844), Size(1440, 900)]) {
    testWidgets('line transitions keep the positioned list at $size', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      LocaleSettings.setLocaleSync(AppLocale.en);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final provider = _MutableTrackLyricsProvider();
      addTearDown(provider.dispose);
      provider.setTrack(
        List.generate(
          120,
          (index) => Lyric(
            startTime: Duration(seconds: index),
            text: 'Line $index',
          ),
        ),
        index: 60,
      );
      provider.activeLines.update({59, 60});
      await tester.pumpWidget(_buildHarness(provider));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      final list = find.byType(ScrollablePositionedList);
      final initialList = tester.widget<ScrollablePositionedList>(list);
      final rows = find.byType(LyricLine, skipOffstage: false);
      LyricLine row(int index) => tester
          .widgetList<LyricLine>(rows)
          .singleWhere((line) => line.lyric.text == 'Line $index');
      void checkViewportBuffer() {
        final visible =
            initialList.itemPositionsNotifier!.itemPositions.value
                .map((position) => position.index)
                .toList()
              ..sort();
        final buffered = tester
            .widgetList<LyricLine>(rows)
            .where((line) => line.inViewport);
        expect(
          buffered.map((line) => line.lyric.text),
          unorderedEquals([
            for (var i = visible.first - 2; i <= visible.last + 2; i++)
              'Line $i',
          ]),
        );
        expect(buffered.length, lessThan(rows.evaluate().length));
      }

      checkViewportBuffer();
      expect(row(59).isHighlighted, isTrue);
      final builds = _recordLineBuilds();
      provider.showOnly(60);
      await tester.pump();
      expect(builds, ['Line 59']);
      expect(row(59).isHighlighted, isFalse);

      builds.clear();
      provider.setTrayEnabled(true);
      await tester.pump();
      expect(builds, isEmpty);

      provider.approach(61);
      await tester.pump();
      expect(builds, ['Line 61']);
      expect(row(61).isApproaching, isTrue);
      expect(tester.widget(list), same(initialList));

      final distantRow = row(63);
      T insideRow<T extends Widget>() => tester.widget<T>(
        find.descendant(
          of: find.byWidget(distantRow),
          matching: find.byType(T),
        ),
      );
      double opacity() => insideRow<LyricRowOpacity>().opacity.value;
      expect(opacity(), closeTo(0.16, 0.001));
      expect(
        insideRow<ImageFiltered>().imageFilter,
        ImageFilter.blur(sigmaX: 4, sigmaY: 4),
      );

      builds.clear();
      await provider.seek(const Duration(seconds: 61));
      await tester.pump();
      expect(tester.widget(list), same(initialList));
      expect(
        builds,
        unorderedEquals(['Line 59', 'Line 60', 'Line 61', 'Line 62']),
      );
      expect(row(60).isFocus, isFalse);
      expect(row(61).isFocus, isTrue);
      expect(row(61).isApproaching, isFalse);
      expect(row(62).isPrerendered, isTrue);
      expect(row(59).isPrerendered, isFalse);
      expect(row(63), same(distantRow));
      await tester.pump(const Duration(milliseconds: 250));
      expect(opacity(), inExclusiveRange(0.16, 0.2));
      await tester.pump(const Duration(milliseconds: 600));
      expect(opacity(), closeTo(0.2, 0.001));
      expect(
        insideRow<ImageFiltered>().imageFilter,
        ImageFilter.blur(sigmaX: 3, sigmaY: 3),
      );
      await tester.pump();
      checkViewportBuffer();
    });
  }

  testWidgets('releasing a scrolled-off rich row keeps visible rows still', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    LocaleSettings.setLocaleSync(AppLocale.en);
    await tester.runAsync(() async {
      final loader = FontLoader('Outfit')
        ..addFont(rootBundle.load('assets/fonts/Outfit/VariableFont_wght.ttf'));
      await loader.load();
    });
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    final provider = _MutableTrackLyricsProvider();
    addTearDown(provider.dispose);
    provider.setFontSize(36);
    // With Outfit the word placeholders add height on each wrapped line.
    List<LyricInlinePart> parts(List<String> words) => [
      for (final (j, word) in words.indexed)
        LyricInlinePart(
          text: word,
          startTime: Duration(seconds: 10, milliseconds: j * 150),
          endTime: Duration(seconds: 10, milliseconds: (j + 1) * 150),
        ),
    ];
    final lyrics = List.generate(
      40,
      (i) => Lyric(
        startTime: Duration(seconds: i),
        text: 'Line $i',
      ),
    );
    const words = ['Singing ', 'the ', 'same ', 'song ', 'on ', 'repeat'];
    lyrics[10] = lyrics[10].copyWith(
      text: words.join(),
      inlineParts: parts(words),
      backgroundParts: parts(['oh ', 'yeah']),
    );
    provider.setTrack(lyrics, index: 10);
    await tester.pumpWidget(_buildHarness(provider));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final oldRow = find.byWidgetPredicate(
      (w) => w is LyricLine && w.lyric == lyrics[10],
      skipOffstage: false,
    );
    final richLines = find.byType(LineWideLyric, skipOffstage: false);
    expect(richLines, findsNWidgets(2));
    final paragraphs = find.descendant(
      of: oldRow,
      matching: find.byType(AnimatedSize, skipOffstage: false),
      skipOffstage: false,
    );
    List<double> heights() => [
      for (final element in paragraphs.evaluate())
        (element.renderObject! as RenderBox).size.height,
    ];
    final richHeights = heights();
    expect(richHeights, hasLength(2));
    // Scroll through the two preceding lines and the two-row blur buffer.
    for (var index = 11; index <= 15; index++) {
      await provider.seek(lyrics[index].startTime);
      await tester.pump();
      for (var frame = 0; frame < 14; frame++) {
        await tester.pump(const Duration(milliseconds: 40));
      }
    }
    expect(tester.widget<LyricLine>(oldRow).inViewport, isFalse);
    final visible = [for (var i = 14; i <= 16; i++) find.text('Line $i')];
    final tops = visible.map(tester.getTopLeft).toList();
    for (var frame = 0; frame < 15; frame++) {
      await tester.pump(const Duration(milliseconds: 40));
      for (final (i, row) in visible.indexed) {
        expect(tester.getTopLeft(row).dy, closeTo(tops[i].dy, 0.01));
      }
    }
    expect(richLines, findsNothing);
    expect(heights(), richHeights);

    // Scroll the same cached row back into the buffer, still inactive.
    final cached = tester.element(oldRow);
    final scroll = Scrollable.of(cached).position;
    final offset = scroll.pixels;
    scroll.jumpTo(offset - tester.getSize(visible.first).height * 2);
    await tester.pump();
    await tester.pump();
    expect(tester.element(oldRow), same(cached));
    expect(tester.widget<LyricLine>(oldRow).inViewport, isTrue);
    expect(richLines, findsNWidgets(2));
    expect(heights(), richHeights);

    scroll.jumpTo(offset);
    await tester.pump();
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(richLines, findsNothing);
    provider.setFontSize(24);
    await tester.pump();
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 80));
    }
    expect(heights().first, lessThan(richHeights.first));
    expect(heights().last, lessThan(richHeights.last));
  });

  testWidgets('font and credit updates reach an unchanged lyrics list', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _MutableTrackLyricsProvider();
    addTearDown(provider.dispose);
    final lyrics = [Lyric(startTime: Duration.zero, text: 'Line')];
    provider.setTrack(lyrics);
    await tester.pumpWidget(_buildHarness(provider));
    await tester.pump();
    LyricLine row() => tester.widget<LyricLine>(find.byType(LyricLine));
    expect(row().fontSize, 42);

    provider.setFontSize(32);
    await tester.pump();
    expect(row().fontSize, 32);
    provider.setSource('Updated source');
    await tester.pump();
    expect(find.text('Updated source'), findsOneWidget);
    expect(provider.lyrics, same(lyrics));
  });

  testWidgets('scrubbing previews the position without rebuilding lyrics', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _MutableTrackLyricsProvider();
    addTearDown(provider.dispose);
    provider.setTrack(
      List.generate(
        6,
        (index) => Lyric(
          startTime: Duration(seconds: index * 30),
          text: 'Line $index',
        ),
      ),
    );
    await tester.pumpWidget(_buildHarness(provider));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LyricLine), findsWidgets);

    Slider slider() => tester.widget<Slider>(find.byType(Slider));
    final builds = _recordLineBuilds();
    slider().onChanged!(0.25);
    await tester.pump();
    expect(find.text('00:45'), findsOneWidget);
    slider().onChanged!(0.5);
    provider.currentPositionNotifier.value = const Duration(seconds: 1);
    await tester.pump();
    expect(slider().value, 0.5);
    expect(find.text('01:30'), findsOneWidget);
    expect(provider.currentIndex, 0);
    expect(builds, isEmpty);

    slider().onChangeEnd!(0.5);
    await tester.pump();
    expect(provider.currentIndex, 3);
    provider.currentPositionNotifier.value = const Duration(seconds: 91);
    await tester.pump();
    expect(find.text('01:31'), findsOneWidget);
  });

  for (final targetIndex in [8, 11]) {
    testWidgets('double-tapping line $targetIndex animates the scroll', (
      tester,
    ) async {
      LocaleSettings.setLocaleSync(AppLocale.en);
      const size = Size(360, 640);
      final provider = _MutableTrackLyricsProvider();
      provider.setTrack(
        List.generate(
          30,
          (index) => Lyric(
            startTime: Duration(seconds: index),
            text: 'Line $index',
          ),
        ),
        index: 10,
      );

      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
        provider.dispose();
      });

      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_buildHarness(provider));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      final list = tester.widget<ScrollablePositionedList>(
        find.byType(ScrollablePositionedList),
      );
      final positions = list.itemPositionsNotifier!.itemPositions.value;
      expect(
        positions.any((position) => position.index == targetIndex),
        isTrue,
      );
      if (targetIndex < 10) {
        expect(
          positions.any((position) => position.index == targetIndex - 2),
          isFalse,
          reason: 'the portrait anchor is above the visible rows',
        );
      }

      final line = find.ancestor(
        of: find.text('Line $targetIndex'),
        matching: find.byType(GestureDetector),
      );
      expect(line, findsOneWidget);
      final onDoubleTap = tester.widget<GestureDetector>(line).onDoubleTap!;
      final positionsNotifier = list.itemPositionsNotifier!.itemPositions;
      double leadingEdgeFor(int index) => positionsNotifier.value
          .firstWhere((position) => position.index == index)
          .itemLeadingEdge;
      final leadingBefore = leadingEdgeFor(targetIndex);
      onDoubleTap();
      await tester.pump();

      expect(provider.currentIndex, targetIndex);
      final leadingImmediately = leadingEdgeFor(targetIndex);
      expect(leadingImmediately, closeTo(leadingBefore, 0.01));
      var moved = false;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if ((leadingEdgeFor(targetIndex) - leadingImmediately).abs() > 0.01) {
          moved = true;
          break;
        }
      }
      expect(moved, isTrue);
      expect(_isTextVisible(tester, 'Line $targetIndex', size), isTrue);
      expect(_effectiveOpacity(tester, 'Line $targetIndex'), greaterThan(0.5));
    });
  }

  testWidgets(
    'resnaps to the current lyric after portrait/landscape branch switches',
    (tester) async {
      LocaleSettings.setLocaleSync(AppLocale.en);
      const portraitSize = Size(360, 640);
      const landscapeSize = Size(800, 450);
      final provider = _ScreenTestLyricsProvider();

      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
        provider.dispose();
      });

      await tester.binding.setSurfaceSize(portraitSize);
      await tester.pumpWidget(_buildHarness(provider));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(_isTextVisible(tester, 'Line 8', portraitSize), isTrue);
      expect(_isTextVisible(tester, 'Line 10', portraitSize), isTrue);

      await tester.binding.setSurfaceSize(landscapeSize);
      await tester.pump();
      await tester.pump();
      await _pumpUntil(
        tester,
        () => _isTextVisible(tester, 'Line 10', landscapeSize),
      );

      expect(_isTextVisible(tester, 'Line 7', landscapeSize), isFalse);
      expect(_isTextVisible(tester, 'Line 10', landscapeSize), isTrue);
    },
  );

  testWidgets('replaces the lyrics list when switching to a shorter track', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    const size = Size(360, 640);
    final provider = _MutableTrackLyricsProvider();

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      provider.dispose();
    });

    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_buildHarness(provider));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    provider.setTrack(
      List.generate(
        60,
        (index) => Lyric(
          startTime: Duration(seconds: index),
          text: 'Old $index',
        ),
      ),
      index: 40,
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_isTextVisible(tester, 'Old 40', size), isTrue);

    // A real track switch passes through the loading state, which disposes
    // the ScrollablePositionedList and remounts it for the new track.
    provider.beginLoading();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    provider.setTrack(
      List.generate(
        12,
        (index) => Lyric(
          startTime: Duration(seconds: index),
          text: 'New $index',
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    // The visible rows must form a contiguous window anchored on the current
    // line. A non-contiguous set means ScrollablePositionedList is stuck
    // mid fade-transition, still rendering rows from the previous scroll
    // offset — the "no lyrics after a track switch" failure.
    final rendered = <int>[];
    for (final element in find.byType(Text).evaluate()) {
      final data = (element.widget as Text).data;
      if (data != null && data.startsWith('New ')) {
        rendered.add(int.parse(data.substring(4)));
      }
    }
    rendered.sort();
    expect(rendered, isNotEmpty);
    expect(
      rendered,
      List.generate(rendered.length, (index) => rendered.first + index),
      reason: 'rendered lyric rows should be contiguous',
    );
    expect(_isTextVisible(tester, 'New 0', size), isTrue);
  });

  testWidgets(
    'lyrics stay painted when a remounted list is re-anchored twice',
    (tester) async {
      LocaleSettings.setLocaleSync(AppLocale.en);
      const size = Size(360, 640);
      final provider = _MutableTrackLyricsProvider();

      addTearDown(() async {
        await tester.binding.setSurfaceSize(null);
        provider.dispose();
      });

      List<Lyric> track(String prefix) => List.generate(
        60,
        (index) => Lyric(
          startTime: Duration(seconds: index),
          text: '$prefix $index',
        ),
      );

      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_buildHarness(provider));
      await tester.pump();

      provider.setTrack(track('Old'), index: 40);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(_isTextVisible(tester, 'Old 40', size), isTrue);

      // Track switch: loading disposes the positioned list, so the shared
      // ItemPositionsListener still holds the old list's rows around 40.
      provider.beginLoading();
      await tester.pump();
      final next = track('New');
      provider.setTrack(next, index: 40);
      await tester.pump();
      // A second content change in the very next frame, as when a translation
      // or reading lands right after the lyrics. Its re-anchor runs before the
      // remounted list has reported any positions of its own.
      provider.setTrack(List.of(next), index: 40);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(_isTextVisible(tester, 'New 40', size), isTrue);
      expect(_effectiveOpacity(tester, 'New 40'), greaterThan(0.5));
    },
  );

  testWidgets('landscape leading space follows the user setting', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    final provider = _LandscapeSpaceLyricsProvider(
      AppDefaults.landscapeLeadingSpace,
    );

    addTearDown(() {
      tester.view.reset();
      provider.dispose();
    });

    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(800, 450);
    await tester.pumpWidget(_buildHarness(provider));
    await tester.pump();

    final lyrics = List.generate(
      30,
      (index) => Lyric(
        startTime: Duration(seconds: index),
        text: 'Line $index',
      ),
    );

    Future<double> measureActiveRow(int spacePercent) async {
      provider.setLandscapeSpace(spacePercent);
      // A new lyrics instance re-anchors the list, applying the new spacing.
      provider.setTrack(lyrics, index: 10);
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final viewport = tester.getRect(
        find.byType(ScrollablePositionedList).first,
      );
      final row = tester.getRect(find.text('Line 10'));
      return (row.top - viewport.top) / viewport.height;
    }

    final at30 = await measureActiveRow(30);
    final at0 = await measureActiveRow(0);
    final at50 = await measureActiveRow(50);

    // The active row sits `spacePercent` of the viewport height below the top,
    // so the deltas between settings are the deltas of the setting itself.
    expect(at30 - at0, closeTo(0.30, 0.05));
    expect(at50 - at0, closeTo(0.50, 0.05));
  });

  testWidgets('unsynced lyrics follow track progress instead of currentIndex', (
    tester,
  ) async {
    LocaleSettings.setLocaleSync(AppLocale.en);
    const size = Size(360, 640);
    final lyrics = List<Lyric>.generate(
      40,
      (index) => Lyric(startTime: Duration.zero, text: 'Plain $index'),
    );
    final provider = _UnsyncedScreenProvider(lyrics);

    addTearDown(() async {
      await tester.binding.setSurfaceSize(null);
      provider.dispose();
    });

    await tester.binding.setSurfaceSize(size);
    await tester.pumpWidget(_buildHarness(provider));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.byType(ScrollablePositionedList), findsNothing);
    expect(find.byType(LyricLine), findsNothing);
    expect(_isTextVisible(tester, 'Plain 0', size), isTrue);
    expect(_isTextVisible(tester, 'Plain 39', size), isFalse);

    provider.currentPositionNotifier.value = provider.currentMetadata!.duration;
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(_isTextVisible(tester, 'Plain 0', size), isFalse);
    expect(_isTextVisible(tester, 'Plain 39', size), isTrue);
    expect(find.byType(LyricLine), findsNothing);
  });
}
