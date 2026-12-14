import 'dart:async';
import 'dart:io';

import 'package:fluent_lyrics/models/lyric_cache.dart';
import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/models/lyric_provider_type.dart';
import 'package:fluent_lyrics/models/setting.dart';
import 'package:fluent_lyrics/providers/lyrics_provider.dart';
import 'package:fluent_lyrics/services/lyrics_request_scope.dart';
import 'package:fluent_lyrics/services/pref_setting.dart';
import 'package:fluent_lyrics/services/lyrics_service.dart';
import 'package:fluent_lyrics/services/lyrics_source_registry.dart';
import 'package:fluent_lyrics/services/media_service.dart';
import 'package:fluent_lyrics/services/providers/lyrics_cache_service.dart';
import 'package:fluent_lyrics/services/secret_store.dart';
import 'package:fluent_lyrics/services/settings_service.dart';
import 'package:fluent_lyrics/services/winner_selector.dart';
import 'package:fluent_lyrics/utils/lyrics_candidate_helper.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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
  _FakeMediaService(this._metadata);

  MediaMetadata? _metadata;
  final _controller = _FakeMediaController();
  Duration position = Duration.zero;
  bool isPlaying = false;

  @override
  MediaMetadata? get metadata => _metadata;

  @override
  MediaPlaybackStatus get status =>
      MediaPlaybackStatus(isPlaying: isPlaying, position: position);

  @override
  MediaControlAbility get controlAbility => MediaControlAbility.none();

  @override
  MediaController get controller => _controller;

  @override
  void startPolling() {}

  void emitChange() {
    notifyListeners();
  }

  @override
  void stopPolling() {}
}

class _FakeSettingsService extends SettingsService {
  _FakeSettingsService({
    this.translationEnabled = true,
    this.cacheEnabled = false,
    this.richSyncEnabled = true,
  });

  List<String>? persistedTranslationTargetLanguages;
  List<String>? persistedTranslationIgnoredLanguages;
  final bool translationEnabled;
  final bool cacheEnabled;
  final bool richSyncEnabled;

  @override
  Future<Setting<T>> readSetting<T>(PrefSetting<T> spec) async {
    final readers = <PrefSetting<dynamic>, Future<Setting<dynamic>> Function()>{
      PrefSettings.cacheEnabled: getCacheEnabled,
      PrefSettings.linesBefore: getLinesBefore,
      PrefSettings.landscapeLeadingSpace: getLandscapeLeadingSpace,
      PrefSettings.richSyncThresholdMs: getRichSyncThresholdMs,
      PrefSettings.annotationEnabled: getAnnotationEnabled,
      PrefSettings.annotationBias: getAnnotationBias,
      PrefSettings.zhConversionTarget: getZhConversionTarget,
      PrefSettings.zhConversionIgnoredLanguages:
          getZhConversionIgnoredLanguages,
      PrefSettings.globalOffsetMs: getGlobalOffset,
      PrefSettings.scrollAutoResumeDelay: getScrollAutoResumeDelay,
      PrefSettings.blurEnabled: getBlurEnabled,
      PrefSettings.richSyncEnabled: getRichSyncEnabled,
      PrefSettings.trimMetadataProviders: getTrimMetadataProviders,
      PrefSettings.fontSize: getFontSize,
      PrefSettings.inactiveScale: getInactiveScale,
      PrefSettings.translationHighlightOnly: getTranslationHighlightOnly,
      PrefSettings.translationEnabled: getTranslationEnabled,
      PrefSettings.translationTargetLanguages: getTranslationTargetLanguages,
      PrefSettings.translationIgnoredLanguages: getTranslationIgnoredLanguages,
      PrefSettings.translationBias: getTranslationBias,
      PrefSettings.translationAlignmentThreshold:
          getTranslationAlignmentThreshold,
      PrefSettings.translationCoverageThreshold:
          getTranslationCoverageThreshold,
      PrefSettings.llmApiEndpoint: getLlmApiEndpoint,
      PrefSettings.llmApiKey: getLlmApiKey,
      PrefSettings.llmModel: getLlmModel,
      PrefSettings.llmReasoningEffort: getLlmReasoningEffort,
      PrefSettings.keepScreenOn: getKeepScreenOn,
      PrefSettings.backgroundMotionEnabled: getBackgroundMotionEnabled,
      PrefSettings.experimentalRichInlineFontSizeGlitching:
          getExperimentalRichInlineFontSizeGlitching,
      PrefSettings.experimentalAnnotationFontSizeGlitching:
          getExperimentalAnnotationFontSizeGlitching,
      PrefSettings.experimentalStripTimestampsBeforeRender:
          getExperimentalStripTimestampsBeforeRender,
      PrefSettings.trayEnabled: getTrayEnabled,
      PrefSettings.hideToTrayOnClose: getHideToTrayOnClose,
      PrefSettings.lyricsStreamPath: getLyricsStreamPath,
      PrefSettings.translationStreamPath: getTranslationStreamPath,
      PrefSettings.artworkMinSize: getArtworkMinSize,
    };
    final reader = readers[spec];
    if (reader == null) return spec.initial;
    return await reader() as Setting<T>;
  }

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
    return Setting(
      current: cacheEnabled,
      defaultValue: cacheEnabled,
      changed: false,
    );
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
    return PrefSettings.richSyncEnabled.settingFromCurrent(richSyncEnabled);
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
    return Setting(
      current: translationEnabled,
      defaultValue: translationEnabled,
      changed: false,
    );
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
  Future<void> setTranslationTargetLanguages(List<String> languages) async {
    persistedTranslationTargetLanguages = languages;
  }

  @override
  Future<void> setTranslationIgnoredLanguages(List<String> languages) async {
    persistedTranslationIgnoredLanguages = languages;
  }

  @override
  Future<Setting<int>> getTranslationBias() async {
    return const Setting(current: 50, defaultValue: 50, changed: false);
  }

  @override
  Future<Setting<int>> getTranslationAlignmentThreshold() async {
    return const Setting(current: 80, defaultValue: 80, changed: false);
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
    return const Setting(current: 'auto', defaultValue: 'auto', changed: false);
  }

  @override
  Future<Setting<bool>> getKeepScreenOn() async {
    return const Setting(current: true, defaultValue: true, changed: false);
  }

  @override
  Future<Setting<bool>> getBackgroundMotionEnabled() async {
    return const Setting(current: true, defaultValue: true, changed: false);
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

  @override
  Future<Setting<int>> getLandscapeLeadingSpace() async {
    return const Setting(current: 30, defaultValue: 30, changed: false);
  }

  @override
  Future<Setting<int>> getRichSyncThresholdMs() async {
    return const Setting(current: 800, defaultValue: 800, changed: false);
  }

  @override
  Future<Setting<bool>> getAnnotationEnabled() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<int>> getAnnotationBias() async {
    return const Setting(current: 500, defaultValue: 500, changed: false);
  }

  @override
  Future<Setting<String>> getZhConversionTarget() async {
    return const Setting(current: 'off', defaultValue: 'off', changed: false);
  }

  @override
  Future<Setting<List<String>>> getZhConversionIgnoredLanguages() async {
    return const Setting(current: ['ja'], defaultValue: ['ja'], changed: false);
  }

  @override
  Future<Setting<int>> getArtworkMinSize() async {
    return const Setting(current: 300, defaultValue: 300, changed: false);
  }

  @override
  Future<String?> getLocale() async => 'en';

  @override
  Future<Setting<String?>> getMusixmatchToken() async {
    return const Setting<String?>(
      current: null,
      defaultValue: null,
      changed: false,
    );
  }
}

class _FakeLyricsService extends LyricsService {
  _FakeLyricsService({this.fetchedLyrics});

  final LyricsResult? fetchedLyrics;

  int translationFetchCount = 0;
  List<String> lastTranslationLyrics = [];
  Map<LyricProviderType, Set<String>>? lastRefetchTargets;

  @override
  Stream<LyricsResult> fetchLyrics({
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    Function(String)? onStatusUpdate,
    Function(bool)? onFetchStatusUpdate,
    bool Function()? isCancelled,
    LyricsRequestScope? scope,
    required List<LyricProviderType> trimMetadataProviders,
    required bool richSyncEnabled,
    Function(LyricsResult)? onTranslation,
    void Function(LyricsResult)? onCandidate,
    Future<bool> Function()? onPauseForCandidates,
    void Function(LyricProviderType, LyricsSkipReason)? onSkipped,
  }) async* {
    final result =
        fetchedLyrics ??
        LyricsResult(lyrics: [lyric('old line', 1)], source: 'Initial');
    onTranslation?.call(
      LyricsResult(
        lyrics: const [],
        source: 'Initial Translation',
        translation: true,
        translationInvalidatable: true,
        language: 'zht',
        translationProvider: 'LLM Translation',
        rawTranslation: const [
          {'original': 'old line', 'translated': '旧'},
        ],
      ),
    );
    yield result;
  }

  @override
  Stream<LyricsResult> fetchTranslation({
    required LyricsResult bestResult,
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    bool Function()? isCancelled,
    LyricsRequestScope? scope,
    Map<LyricProviderType, Set<String>>? refetchTargets,
    bool skipCacheLookup = false,
    void Function(LyricsResult)? onTranslationCandidate,
    void Function(String targetLanguage, Map<int, String> lines)?
    onTranslationLines,
  }) async* {
    translationFetchCount++;
    lastTranslationLyrics = bestResult.lyrics.map((line) => line.text).toList();
    lastRefetchTargets = refetchTargets;
    final result = LyricsResult(
      lyrics: const [],
      source: 'Refetched Translation',
      translation: true,
      language: 'zht',
      translationProvider: 'Refetched Translation',
      translationInvalidatable: true,
      rawTranslation: const [
        {'original': 'new line', 'translated': '新'},
      ],
    );
    onTranslationCandidate?.call(result);
    yield result;
  }
}

class _FakeLyricsCacheService extends LyricsCacheService {
  LyricsResult? cachedLyrics;
  final Map<String, LyricsResult> cachedTranslations = {};
  final List<String> clearedTranslationCacheIds = [];

  @override
  Future<void> cacheLyrics(
    String title,
    List<String> artist,
    String? album,
    int durationSeconds,
    LyricsResult result,
  ) async {
    cachedLyrics = result;
  }

  @override
  String generateTranslationCacheId(
    String title,
    List<String> artist,
    String language,
  ) {
    return language;
  }

  @override
  Future<void> cacheTranslation(String cacheId, LyricsResult result) async {
    cachedTranslations[cacheId] = result;
  }

  @override
  Future<void> clearTranslationCache(String cacheId) async {
    clearedTranslationCacheIds.add(cacheId);
    cachedTranslations.remove(cacheId);
  }
}

class _StaleLyricsService extends LyricsService {
  final Completer<void> firstResultYielded = Completer<void>();
  final Completer<void> releaseStaleResult = Completer<void>();

  @override
  Stream<LyricsResult> fetchLyrics({
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    Function(String)? onStatusUpdate,
    Function(bool)? onFetchStatusUpdate,
    bool Function()? isCancelled,
    LyricsRequestScope? scope,
    required List<LyricProviderType> trimMetadataProviders,
    required bool richSyncEnabled,
    Function(LyricsResult)? onTranslation,
    void Function(LyricsResult)? onCandidate,
    Future<bool> Function()? onPauseForCandidates,
    void Function(LyricProviderType, LyricsSkipReason)? onSkipped,
  }) async* {
    final initial = LyricsResult(
      lyrics: [lyric('initial line', 1)],
      source: 'Initial',
    );
    onCandidate?.call(initial);
    yield initial;
    firstResultYielded.complete();

    await releaseStaleResult.future;
    if (isCancelled?.call() == true) return;

    final stale = LyricsResult(
      lyrics: [lyric('stale line', 2)],
      source: 'Stale',
    );
    onCandidate?.call(stale);
    yield stale;
  }
}

class _StaleTranslationLyricsService extends LyricsService {
  final Completer<void> firstTranslationYielded = Completer<void>();
  final Completer<void> releaseStaleTranslation = Completer<void>();

  @override
  Stream<LyricsResult> fetchLyrics({
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    Function(String)? onStatusUpdate,
    Function(bool)? onFetchStatusUpdate,
    bool Function()? isCancelled,
    LyricsRequestScope? scope,
    required List<LyricProviderType> trimMetadataProviders,
    required bool richSyncEnabled,
    Function(LyricsResult)? onTranslation,
    void Function(LyricsResult)? onCandidate,
    Future<bool> Function()? onPauseForCandidates,
    void Function(LyricProviderType, LyricsSkipReason)? onSkipped,
  }) async* {
    final base = LyricsResult(lyrics: [lyric('base line', 1)], source: 'Base');
    yield base;
  }

  @override
  Stream<LyricsResult> fetchTranslation({
    required LyricsResult bestResult,
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    bool Function()? isCancelled,
    LyricsRequestScope? scope,
    Map<LyricProviderType, Set<String>>? refetchTargets,
    bool skipCacheLookup = false,
    void Function(LyricsResult)? onTranslationCandidate,
    void Function(String targetLanguage, Map<int, String> lines)?
    onTranslationLines,
  }) async* {
    final first = LyricsResult(
      lyrics: const [],
      source: 'Initial Translation',
      translation: true,
      language: 'zht',
      translationProvider: 'Initial Translation',
      rawTranslation: const [
        {'original': 'base line', 'translated': '初始'},
      ],
    );
    yield first;
    firstTranslationYielded.complete();

    await releaseStaleTranslation.future;
    if (isCancelled?.call() == true) return;

    yield LyricsResult(
      lyrics: const [],
      source: 'Stale Translation',
      translation: true,
      language: 'zht',
      translationProvider: 'Stale Translation',
      rawTranslation: const [
        {'original': 'base line', 'translated': '过期'},
      ],
    );
  }
}

class _PausedCandidateLyricsService extends LyricsService {
  final Completer<void> pauseReached = Completer<void>();
  final Completer<void> resumed = Completer<void>();

  @override
  Stream<LyricsResult> fetchLyrics({
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    Function(String)? onStatusUpdate,
    Function(bool)? onFetchStatusUpdate,
    bool Function()? isCancelled,
    LyricsRequestScope? scope,
    required List<LyricProviderType> trimMetadataProviders,
    required bool richSyncEnabled,
    Function(LyricsResult)? onTranslation,
    void Function(LyricsResult)? onCandidate,
    Future<bool> Function()? onPauseForCandidates,
    void Function(LyricProviderType, LyricsSkipReason)? onSkipped,
  }) async* {
    final initial = LyricsResult(
      lyrics: [lyric('first line', 1)],
      source: 'Initial',
    );
    onCandidate?.call(initial);
    yield initial;

    pauseReached.complete();
    final shouldContinue = await onPauseForCandidates!.call();
    if (!shouldContinue) return;

    final resumedResult = LyricsResult(
      lyrics: [lyric('resumed line', 2)],
      source: 'Resumed',
    );
    onCandidate?.call(resumedResult);
    resumed.complete();
    yield resumedResult;
  }
}

class _PartialTranslationLyricsService extends LyricsService {
  _PartialTranslationLyricsService({
    List<Lyric>? lyrics,
    Map<int, String>? partialLines,
    List<Map<String, String>>? finalRawTranslation,
  }) : lyricsToYield = lyrics ?? [lyric('one', 1), lyric('two', 2)],
       partialLines = partialLines ?? const {1: '一'},
       finalRawTranslation =
           finalRawTranslation ??
           const [
             {'original': 'one', 'translated': 'final-1'},
             {'original': 'two', 'translated': 'final-2'},
           ];

  final List<Lyric> lyricsToYield;
  final Map<int, String> partialLines;
  final List<Map<String, String>> finalRawTranslation;

  Completer<void> partialEmitted = Completer<void>();
  Completer<void> releaseFinal = Completer<void>();
  bool finalFails = false;
  void Function(String targetLanguage, Map<int, String> lines)? lastOnLines;

  @override
  Stream<LyricsResult> fetchLyrics({
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    Function(String)? onStatusUpdate,
    Function(bool)? onFetchStatusUpdate,
    bool Function()? isCancelled,
    LyricsRequestScope? scope,
    required List<LyricProviderType> trimMetadataProviders,
    required bool richSyncEnabled,
    Function(LyricsResult)? onTranslation,
    void Function(LyricsResult)? onCandidate,
    Future<bool> Function()? onPauseForCandidates,
    void Function(LyricProviderType, LyricsSkipReason)? onSkipped,
  }) async* {
    yield LyricsResult(
      lyrics: lyricsToYield,
      source: 'Base',
      sourceProvider: LyricProviderType.lrclib,
    );
  }

  @override
  Stream<LyricsResult> fetchTranslation({
    required LyricsResult bestResult,
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    bool Function()? isCancelled,
    LyricsRequestScope? scope,
    Map<LyricProviderType, Set<String>>? refetchTargets,
    bool skipCacheLookup = false,
    void Function(LyricsResult)? onTranslationCandidate,
    void Function(String targetLanguage, Map<int, String> lines)?
    onTranslationLines,
  }) async* {
    lastOnLines = onTranslationLines;
    onTranslationLines?.call('zht', partialLines);
    if (!partialEmitted.isCompleted) partialEmitted.complete();
    await releaseFinal.future;
    if (isCancelled?.call() == true) return;
    if (finalFails) {
      onTranslationCandidate?.call(
        LyricsResult.failure(
          source: 'LLM Translation',
          message: 'boom',
          translation: true,
          translationProvider: 'LLM Translation',
        ),
      );
      return;
    }
    final result = LyricsResult(
      lyrics: const [],
      source: 'LLM Translation',
      translation: true,
      language: 'zht',
      translationProvider: 'LLM Translation',
      translationInvalidatable: true,
      rawTranslation: finalRawTranslation,
    );
    onTranslationCandidate?.call(result);
    yield result;
  }
}

Lyric lyric(String text, int seconds) {
  return Lyric(
    startTime: Duration(seconds: seconds),
    text: text,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  final supportDirectory = Directory.systemTemp.createTempSync(
    'fluent_lyrics_test',
  );
  tearDownAll(() {
    if (supportDirectory.existsSync()) {
      supportDirectory.deleteSync(recursive: true);
    }
  });
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => supportDirectory.path,
      );

  group('streamed LLM partial translation', () {
    Future<void> pump() async {
      for (var i = 0; i < 10; i++) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    MediaMetadata track() => MediaMetadata(
      title: 'Song',
      artist: const ['Artist'],
      album: 'Album',
      duration: const Duration(seconds: 120),
      artUrl: 'fallback',
    );

    String? translatedFirst(LyricsProvider p) =>
        p.translationResult?.rawTranslation?.first['translated'];

    test(
      'partial sets and notifies, is not cached, final replaces it',
      () async {
        final lyricsService = _PartialTranslationLyricsService();
        final cacheService = _FakeLyricsCacheService();
        final mediaService = _FakeMediaService(track());
        final provider = LyricsProvider(
          mediaService: mediaService,
          lyricsService: lyricsService,
          settingsService: _FakeSettingsService(),
          cacheService: cacheService,
        );
        await pump();
        mediaService.emitChange();
        await lyricsService.partialEmitted.future;
        var notified = 0;
        provider.addListener(() => notified++);
        await pump();

        expect(translatedFirst(provider), '一');
        expect(provider.translationResult?.rawTranslation, hasLength(1));
        expect(
          provider.translationResult?.translationProvider,
          'LLM Translation',
        );
        expect(cacheService.cachedTranslations, isEmpty);

        lyricsService.releaseFinal.complete();
        await pump();

        expect(notified, greaterThan(0));
        expect(translatedFirst(provider), 'final-1');
        expect(provider.translationResult?.rawTranslation, hasLength(2));
        provider.dispose();
      },
    );

    test('partial during refetch keeps the refresh state running', () async {
      final lyricsService = _PartialTranslationLyricsService()
        ..releaseFinal.complete();
      final mediaService = _FakeMediaService(track());
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(),
        cacheService: _FakeLyricsCacheService(),
      );
      await pump();
      mediaService.emitChange();
      await pump();
      expect(translatedFirst(provider), 'final-1');

      lyricsService
        ..partialEmitted = Completer<void>()
        ..releaseFinal = Completer<void>();
      final refetch = provider.refetchTranslations();
      await lyricsService.partialEmitted.future;
      await pump();

      expect(translatedFirst(provider), '一');
      expect(provider.isFetching, isTrue);

      lyricsService.releaseFinal.complete();
      await refetch;
      expect(provider.isFetching, isFalse);
      expect(translatedFirst(provider), 'final-1');
      provider.dispose();
    });

    test('a failed refetch restores the previous translation', () async {
      final lyricsService = _PartialTranslationLyricsService()
        ..releaseFinal.complete();
      final mediaService = _FakeMediaService(track());
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(),
        cacheService: _FakeLyricsCacheService(),
      );
      await pump();
      mediaService.emitChange();
      await pump();
      expect(translatedFirst(provider), 'final-1');

      lyricsService
        ..partialEmitted = Completer<void>()
        ..releaseFinal = Completer<void>()
        ..finalFails = true;
      final refetch = provider.refetchTranslations();
      await lyricsService.partialEmitted.future;
      await pump();
      expect(translatedFirst(provider), '一');

      lyricsService.releaseFinal.complete();
      await refetch;
      await pump();
      expect(translatedFirst(provider), 'final-1');
      provider.dispose();
    });

    test('stale partial after a manual selection is ignored', () async {
      final lyricsService = _PartialTranslationLyricsService();
      final mediaService = _FakeMediaService(track());
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(),
        cacheService: _FakeLyricsCacheService(),
      );
      await pump();
      mediaService.emitChange();
      await lyricsService.partialEmitted.future;
      await pump();

      await provider.selectTranslationCandidate(
        LyricsResult(
          lyrics: const [],
          source: 'Manual Translation',
          translation: true,
          language: 'zht',
          translationProvider: 'Manual Translation',
          rawTranslation: const [
            {'original': 'one', 'translated': 'manual'},
          ],
        ),
      );
      lyricsService.lastOnLines!('zht', {2: '二'});
      lyricsService.releaseFinal.complete();
      await pump();

      expect(
        provider.translationResult?.translationProvider,
        'Manual Translation',
      );
      expect(translatedFirst(provider), 'manual');
      provider.dispose();
    });

    test('preview lands on the lyric rows while streaming', () async {
      final lyricsService = _PartialTranslationLyricsService(
        lyrics: [lyric('one', 1), lyric('two', 2)],
        partialLines: const {1: '一'},
      );
      final mediaService = _FakeMediaService(track());
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(),
        cacheService: _FakeLyricsCacheService(),
      );
      await pump();
      mediaService.emitChange();
      await lyricsService.partialEmitted.future;
      await pump();

      // The row the model has finished carries its line; the rest stay empty.
      expect(provider.lyrics.map((l) => l.translation), ['一', null]);
      provider.dispose();
    });

    test('a partial that skips earlier lines keeps row alignment', () async {
      final lyricsService = _PartialTranslationLyricsService(
        lyrics: [
          lyric('hold me now', 1),
          lyric('let it go', 2),
          lyric('hold me now', 3),
        ],
        partialLines: const {2: 'T2', 3: 'T3'},
        finalRawTranslation: const [
          {'original': 'hold me now', 'translated': ''},
          {'original': 'let it go', 'translated': 'T2'},
          {'original': 'hold me now', 'translated': 'T3'},
        ],
      );
      final mediaService = _FakeMediaService(track());
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(),
        cacheService: _FakeLyricsCacheService(),
      );
      await pump();
      mediaService.emitChange();
      await lyricsService.partialEmitted.future;
      await pump();

      // The repeated first line must not take line 3's translation.
      expect(provider.lyrics.map((l) => l.translation), ['', 'T2', 'T3']);

      lyricsService.releaseFinal.complete();
      await pump();
      expect(provider.lyrics.map((l) => l.translation), ['', 'T2', 'T3']);
      provider.dispose();
    });

    test('selectCandidate mid-stream drops the partial', () async {
      final lyricsService = _PartialTranslationLyricsService();
      final mediaService = _FakeMediaService(track());
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(),
        cacheService: _FakeLyricsCacheService(),
      );
      await pump();
      mediaService.emitChange();
      await lyricsService.partialEmitted.future;
      await pump();
      expect(provider.translationResult?.rawTranslation, hasLength(1));

      // Same source provider: nothing invalidates the in-flight preview, so
      // it must not survive as the new candidate's translation.
      await provider.selectCandidate(
        LyricsResult(
          lyrics: [lyric('one', 1), lyric('two', 2)],
          source: 'Other',
          sourceProvider: LyricProviderType.lrclib,
        ),
      );
      expect(provider.translationResult, isNull);

      lyricsService.releaseFinal.complete();
      await pump();

      expect(provider.translationResult, isNull);
      expect(provider.lyrics.map((l) => l.translation), [null, null]);
      expect(provider.isFetching, isFalse);
      provider.dispose();
    });

    test('failed final clears the partial', () async {
      final lyricsService = _PartialTranslationLyricsService()
        ..finalFails = true;
      final mediaService = _FakeMediaService(track());
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(),
        cacheService: _FakeLyricsCacheService(),
      );
      await pump();
      mediaService.emitChange();
      await lyricsService.partialEmitted.future;
      await pump();
      expect(translatedFirst(provider), '一');

      lyricsService.releaseFinal.complete();
      await pump();

      expect(provider.translationResult, isNull);
      provider.dispose();
    });
  });

  test(
    'skipped provider shows as a card and can be fetched manually',
    () async {
      final lyricsService = _SkippingLyricsService();
      final mediaService = _FakeMediaService(
        MediaMetadata(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          duration: const Duration(seconds: 120),
          artUrl: 'fallback',
        ),
      );
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(translationEnabled: false),
        cacheService: _FakeLyricsCacheService(),
      );

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      mediaService.emitChange();
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }

      expect(provider.candidates.map((c) => c.source), ['Rich']);
      expect(provider.skippedSources.single.provider, LyricProviderType.lrclib);
      expect(
        provider.skippedSources.single.state,
        SkippedLyricsSourceState.skipped,
      );

      final fetch = provider.fetchSkippedSource(LyricProviderType.lrclib);
      expect(
        provider.skippedSources.single.state,
        SkippedLyricsSourceState.fetching,
      );
      await fetch;

      expect(lyricsService.manualFetches, [LyricProviderType.lrclib]);
      expect(provider.skippedSources, isEmpty);
      expect(provider.candidates.map((c) => c.source), ['Rich', 'lrclib']);
      expect(provider.lyricsResult.source, 'Rich');

      provider.dispose();
    },
  );

  test(
    'selectCandidate prevents stale lyrics fetch from overwriting it',
    () async {
      final lyricsService = _StaleLyricsService();
      final mediaService = _FakeMediaService(
        MediaMetadata(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          duration: const Duration(seconds: 120),
          artUrl: 'fallback',
        ),
      );
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(translationEnabled: false),
        cacheService: _FakeLyricsCacheService(),
      );

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      mediaService.emitChange();
      await lyricsService.firstResultYielded.future;

      await provider.selectCandidate(
        LyricsResult(lyrics: [lyric('manual line', 3)], source: 'Manual'),
      );

      lyricsService.releaseStaleResult.complete();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(provider.lyricsResult.source, 'Manual');
      expect(provider.lyricsResult.lyrics.last.text, 'manual line');

      provider.dispose();
    },
  );

  test('open candidate sheet early keeps fetch flowing when pause point is reached later', () async {
    final lyricsService = _PausedCandidateLyricsService();
    final mediaService = _FakeMediaService(
      MediaMetadata(
        title: 'Song',
        artist: const ['Artist'],
        album: 'Album',
        duration: const Duration(seconds: 120),
        artUrl: 'fallback',
      ),
    );
    final provider = LyricsProvider(
      mediaService: mediaService,
      lyricsService: lyricsService,
      settingsService: _FakeSettingsService(translationEnabled: false),
      cacheService: _FakeLyricsCacheService(),
    );

    provider.setCandidateSheetOpen(true);

    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    mediaService.emitChange();

    await lyricsService.pauseReached.future;
    await lyricsService.resumed.future;
    await Future<void>.delayed(Duration.zero);

    expect(provider.candidates.map((item) => item.source), [
      'Initial',
      'Resumed',
    ]);
    expect(provider.lyricsResult.source, 'Resumed');

    provider.setCandidateSheetOpen(false);
    provider.dispose();
  });

  test('selectTranslationCandidate prevents stale translation fetch from overwriting it', () async {
    final lyricsService = _StaleTranslationLyricsService();
    final mediaService = _FakeMediaService(
      MediaMetadata(
        title: 'Song',
        artist: const ['Artist'],
        album: 'Album',
        duration: const Duration(seconds: 120),
        artUrl: 'fallback',
      ),
    );
    final provider = LyricsProvider(
      mediaService: mediaService,
      lyricsService: lyricsService,
      settingsService: _FakeSettingsService(),
      cacheService: _FakeLyricsCacheService(),
    );

    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    mediaService.emitChange();
    await lyricsService.firstTranslationYielded.future;

    await provider.selectTranslationCandidate(
      LyricsResult(
        lyrics: const [],
        source: 'Manual Translation',
        translation: true,
        language: 'zht',
        translationProvider: 'Manual Translation',
        rawTranslation: const [
          {'original': 'base line', 'translated': '手动'},
        ],
      ),
    );

    lyricsService.releaseStaleTranslation.complete();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(
      provider.translationResult?.translationProvider,
      'Manual Translation',
    );
    expect(
      provider.translationResult?.rawTranslation?.first['translated'],
      '手动',
    );

    provider.dispose();
  });

  test(
    'selectCandidate keeps invalidated translation and refetches its provider',
    () async {
      final lyricsService = _FakeLyricsService();
      final mediaService = _FakeMediaService(
        MediaMetadata(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          duration: const Duration(seconds: 120),
          artUrl: 'fallback',
        ),
      );
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(),
        cacheService: _FakeLyricsCacheService(),
      );

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      mediaService.emitChange();
      await Future<void>.delayed(Duration.zero);

      expect(
        provider.translationResult?.translationProvider,
        'LLM Translation',
      );

      final translationUpdated = Completer<void>();
      provider.addListener(() {
        if (!translationUpdated.isCompleted &&
            provider.translationResult?.translationProvider ==
                'Refetched Translation') {
          translationUpdated.complete();
        }
      });
      await provider.selectCandidate(
        LyricsResult(lyrics: [lyric('new line', 2)], source: 'Candidate'),
      );
      await translationUpdated.future;

      expect(lyricsService.translationFetchCount, 1);
      expect(lyricsService.lastTranslationLyrics, ['new line']);
      expect(lyricsService.lastRefetchTargets, isNotNull);
      expect(lyricsService.lastRefetchTargets!.keys, [LyricProviderType.llm]);
      expect(lyricsService.lastRefetchTargets![LyricProviderType.llm], {'zht'});
      expect(
        provider.translationCandidates
            .map((item) => item.rawTranslation)
            .length,
        2,
      );
      expect(
        provider.translationResult?.translationProvider,
        'Refetched Translation',
      );

      provider.dispose();
    },
  );

  test(
    'changing translation target languages refreshes current translation',
    () async {
      final lyricsService = _FakeLyricsService();
      final mediaService = _FakeMediaService(
        MediaMetadata(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          duration: const Duration(seconds: 120),
          artUrl: 'fallback',
        ),
      );
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: lyricsService,
        settingsService: _FakeSettingsService(),
        cacheService: _FakeLyricsCacheService(),
      );

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      mediaService.emitChange();
      await Future<void>.delayed(Duration.zero);

      expect(
        provider.translationResult?.translationProvider,
        'LLM Translation',
      );

      provider.setTranslationTargetLanguages(['ja']);
      await Future<void>.delayed(Duration.zero);

      expect(lyricsService.translationFetchCount, 1);
      expect(
        provider.translationResult?.translationProvider,
        'Refetched Translation',
      );

      provider.dispose();
    },
  );

  test('markCurrentTranslationAsSkipped stores manual skip cache', () async {
    final lyricsService = _FakeLyricsService();
    final cacheService = _FakeLyricsCacheService();
    final mediaService = _FakeMediaService(
      MediaMetadata(
        title: 'Song',
        artist: const ['Artist'],
        album: 'Album',
        duration: const Duration(seconds: 120),
        artUrl: 'fallback',
      ),
    );
    final provider = LyricsProvider(
      mediaService: mediaService,
      lyricsService: lyricsService,
      settingsService: _FakeSettingsService(cacheEnabled: true),
      cacheService: cacheService,
    );

    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    mediaService.emitChange();
    await Future<void>.delayed(Duration.zero);

    await provider.markCurrentTranslationAsSkipped();

    expect(provider.translationResult?.source, 'SKIPPED');
    expect(
      provider.translationResult?.language,
      LyricsCacheService.manualTranslationSkipLanguage,
    );
    expect(
      provider.translationResult?.translationProvider,
      LyricsCacheService.manualTranslationSkipProvider,
    );
    expect(
      cacheService
          .cachedTranslations[LyricsCacheService.manualTranslationSkipLanguage]
          ?.source,
      'SKIPPED',
    );

    provider.dispose();
  });

  test('markCurrentTrackAsPureMusic stores manual pure music cache', () async {
    final lyricsService = _FakeLyricsService();
    final cacheService = _FakeLyricsCacheService();
    final mediaService = _FakeMediaService(
      MediaMetadata(
        title: 'Song',
        artist: const ['Artist'],
        album: 'Album',
        duration: const Duration(seconds: 120),
        artUrl: 'fallback',
      ),
    );
    final provider = LyricsProvider(
      mediaService: mediaService,
      lyricsService: lyricsService,
      settingsService: _FakeSettingsService(cacheEnabled: true),
      cacheService: cacheService,
    );

    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    mediaService.emitChange();
    await Future<void>.delayed(Duration.zero);

    await provider.markCurrentTrackAsPureMusic();

    expect(
      provider.lyricsResult.source,
      LyricsCacheService.manualPureMusicSource,
    );
    expect(provider.lyricsResult.isPureMusic, isTrue);
    expect(provider.lyricsResult.lyrics, isEmpty);
    expect(
      cacheService.cachedLyrics?.source,
      LyricsCacheService.manualPureMusicSource,
    );
    expect(cacheService.cachedLyrics?.isPureMusic, isTrue);

    provider.dispose();
  });

  test(
    'unsynced position ticks do not pin currentIndex on the last line',
    () async {
      final mediaService = _FakeMediaService(
        MediaMetadata(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          duration: const Duration(seconds: 120),
          artUrl: 'fallback',
        ),
      );
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: _FakeLyricsService(),
        settingsService: _FakeSettingsService(translationEnabled: false),
        cacheService: _FakeLyricsCacheService(),
      );

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      mediaService.emitChange();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      await provider.selectCandidate(
        LyricsResult(
          lyrics: [
            Lyric(startTime: Duration.zero, text: 'plain a'),
            Lyric(startTime: Duration.zero, text: 'plain b'),
          ],
          source: 'Manual',
          isSynced: false,
        ),
      );

      expect(provider.lyricsResult.isSynced, isFalse);
      expect(provider.currentIndex, -1);

      mediaService.position = const Duration(seconds: 40);
      mediaService.emitChange();

      expect(provider.currentIndex, -1);
      expect(provider.currentPosition, const Duration(seconds: 40));
      expect(
        provider.currentPositionNotifier.value,
        const Duration(seconds: 40),
      );

      mediaService.position = Duration.zero;
      mediaService.emitChange();
      await provider.selectCandidate(
        LyricsResult(
          lyrics: [
            Lyric(startTime: Duration.zero, text: 'synced a'),
            Lyric(startTime: const Duration(seconds: 10), text: 'synced b'),
          ],
          source: 'Manual synced',
        ),
      );
      expect(provider.lyricsResult.isSynced, isTrue);
      expect(provider.currentIndex, 0);

      mediaService.position = const Duration(seconds: 10);
      mediaService.emitChange();
      expect(provider.currentIndex, 1);

      // Line lead-in (600ms default): the next row comes into focus early,
      // but the switch itself stays on time.
      mediaService.position = Duration.zero;
      mediaService.emitChange();
      expect(provider.approachingIndex, -1);
      mediaService.position = const Duration(milliseconds: 9300);
      mediaService.emitChange();
      expect(provider.currentIndex, 0);
      expect(provider.approachingIndex, -1);
      mediaService.position = const Duration(milliseconds: 9500);
      mediaService.emitChange();
      expect(provider.currentIndex, 0);
      expect(provider.approachingIndex, 1);
      mediaService.position = const Duration(seconds: 10);
      mediaService.emitChange();
      expect(provider.currentIndex, 1);
      expect(provider.approachingIndex, -1);
      provider.setLineLeadInMs(0);
      mediaService.position = const Duration(milliseconds: 9500);
      mediaService.emitChange();
      expect(provider.currentIndex, 0);
      expect(provider.approachingIndex, -1);

      provider.dispose();
    },
  );

  test('switches rows on time between position polls', () async {
    final mediaService = _FakeMediaService(
      MediaMetadata(
        title: 'Song',
        artist: const ['Artist'],
        album: 'Album',
        duration: const Duration(seconds: 120),
        artUrl: 'fallback',
      ),
    );
    final provider = LyricsProvider(
      mediaService: mediaService,
      lyricsService: _FakeLyricsService(),
      settingsService: _FakeSettingsService(translationEnabled: false),
      cacheService: _FakeLyricsCacheService(),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    mediaService.emitChange();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    await provider.selectCandidate(
      LyricsResult(
        lyrics: [
          Lyric(startTime: Duration.zero, text: 'a'),
          Lyric(startTime: const Duration(seconds: 1), text: 'b'),
        ],
        source: 'Manual synced',
      ),
    );
    mediaService
      ..isPlaying = true
      ..position = const Duration(milliseconds: 900);
    mediaService.emitChange();
    expect(provider.currentIndex, 0);
    expect(provider.approachingIndex, 1);

    // No further polls: the boundary timer alone switches the row.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(provider.currentIndex, 1);
    expect(
      provider.currentPosition,
      greaterThanOrEqualTo(const Duration(seconds: 1)),
    );

    // A late event still carrying the old poll does not pull it back.
    final generation = provider.resyncGenerationNotifier.value;
    mediaService.position = const Duration(milliseconds: 900);
    mediaService.emitChange();
    expect(provider.currentIndex, 1);
    expect(provider.resyncGenerationNotifier.value, generation);

    // A real jump back is still followed.
    mediaService.position = Duration.zero;
    mediaService.emitChange();
    expect(provider.currentIndex, 0);

    provider.dispose();
  });

  test(
    'experimental strip timestamps forces the unsynced render path',
    () async {
      final mediaService = _FakeMediaService(
        MediaMetadata(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          duration: const Duration(seconds: 120),
          artUrl: 'fallback',
        ),
      );
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: _FakeLyricsService(),
        settingsService: _FakeSettingsService(translationEnabled: false),
        cacheService: _FakeLyricsCacheService(),
      );
      final storedLine = Lyric(
        startTime: Duration.zero,
        endTime: const Duration(seconds: 4),
        text: 'synced a',
        translation: '甲',
        inlineParts: [
          LyricInlinePart(
            startTime: Duration.zero,
            endTime: const Duration(seconds: 2),
            text: 'synced ',
          ),
        ],
      );
      final stored = LyricsResult(
        lyrics: [
          storedLine,
          Lyric(startTime: const Duration(seconds: 10), text: 'synced b'),
        ],
        source: 'Manual synced',
      );

      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      mediaService.emitChange();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      await provider.selectCandidate(stored);
      expect(provider.lyricsResult.isSynced, isTrue);
      expect(provider.currentIndex, 0);

      provider.setExperimentalStripTimestampsBeforeRender(true);

      expect(provider.experimentalStripTimestampsBeforeRender.current, isTrue);
      expect(provider.lyricsResult.isSynced, isFalse);
      expect(provider.currentIndex, -1);
      expect(provider.lyrics.first.text, 'synced a');
      expect(provider.lyrics.first.translation, '甲');
      expect(provider.lyrics.first.startTime, Duration.zero);
      expect(provider.lyrics.first.endTime, isNull);
      expect(provider.lyrics.first.inlineParts!.single.text, 'synced ');
      expect(
        provider.lyrics.first.inlineParts!.single.startTime,
        Duration.zero,
      );
      expect(provider.lyrics.first.inlineParts!.single.endTime, Duration.zero);
      expect(provider.lyricsResult.lyrics, provider.lyrics);
      expect(stored.isSynced, isTrue);
      expect(storedLine.startTime, Duration.zero);
      expect(storedLine.endTime, const Duration(seconds: 4));
      expect(
        storedLine.inlineParts!.single.endTime,
        const Duration(seconds: 2),
      );

      final rendered = provider.lyrics;
      mediaService.position = const Duration(seconds: 10);
      mediaService.emitChange();
      expect(provider.currentIndex, -1);
      expect(provider.currentPosition, const Duration(seconds: 10));
      expect(identical(provider.lyrics, rendered), isTrue);
      expect(identical(provider.lyricsResult.lyrics, rendered), isTrue);

      provider.setExperimentalStripTimestampsBeforeRender(false);
      expect(provider.lyricsResult.isSynced, isTrue);
      expect(provider.lyrics[1].startTime, const Duration(seconds: 10));
      expect(provider.currentIndex, 1);

      provider.dispose();
    },
  );

  test('seek bumps the resync generation even to the same position', () async {
    final mediaService = _FakeMediaService(
      MediaMetadata(
        title: 'Song',
        artist: const ['Artist'],
        album: 'Album',
        duration: const Duration(seconds: 120),
        artUrl: 'fallback',
      ),
    );
    mediaService.position = const Duration(seconds: 5);
    final provider = LyricsProvider(
      mediaService: mediaService,
      lyricsService: _FakeLyricsService(),
      settingsService: _FakeSettingsService(translationEnabled: false),
      cacheService: _FakeLyricsCacheService(),
    );

    await Future<void>.delayed(Duration.zero);
    mediaService.emitChange();
    await Future<void>.delayed(Duration.zero);

    // The poll has adopted 5s; seeking to the same spot (double-tap replay)
    // leaves currentPosition unchanged but must still signal a resync so the
    // rich-sync animation restarts.
    expect(provider.currentPosition, const Duration(seconds: 5));
    final before = provider.resyncGenerationNotifier.value;

    await provider.seek(const Duration(seconds: 5));

    expect(provider.resyncGenerationNotifier.value, greaterThan(before));
    expect(provider.positionResyncNotifier.value, const Duration(seconds: 5));

    provider.dispose();
  });

  test('track offsets persist by song and lyrics across cache loads', () async {
    SharedPreferences.setMockInitialValues({
      PrefSettings.cacheEnabled.key: false,
    });
    addTearDown(() => SharedPreferences.setMockInitialValues({}));
    final prefs = await SharedPreferences.getInstance();
    final track = MediaMetadata(
      title: 'Song',
      artist: const ['Artist'],
      album: 'Album',
      duration: const Duration(seconds: 120),
      artUrl: 'fallback',
    );
    final original = LyricsResult(
      source: 'Unison',
      sourceProvider: LyricProviderType.unison,
      lyrics: [
        lyric('first', 1).copyWith(translation: '第一句'),
        lyric('second', 2),
      ],
    );
    final alternate = original.copyWith(
      lyrics: [lyric('first', 2), lyric('second', 3)],
    );
    const step = Duration(milliseconds: 250);
    final offset = step * 2;

    Future<(LyricsProvider, _FakeMediaService)> start(
      LyricsResult lyrics,
    ) async {
      final media = _FakeMediaService(track)
        ..position = const Duration(milliseconds: 750);
      final provider = LyricsProvider(
        mediaService: media,
        lyricsService: _FakeLyricsService(fetchedLyrics: lyrics),
        settingsService: SettingsService(secretStore: MemorySecretStore()),
        cacheService: _FakeLyricsCacheService(),
      );
      await Future<void>.delayed(Duration.zero);
      media.emitChange();
      await Future<void>.delayed(Duration.zero);
      return (provider, media);
    }

    final (provider, media) = await start(original);
    expect(provider.canAdjustTrackOffset, isTrue);
    expect(provider.trackOffset, Duration.zero);
    expect(provider.currentIndex, -1);
    provider.adjustTrackOffset(step);
    provider.adjustTrackOffset(step);
    expect(provider.activeLines.value, {0});

    await provider.selectCandidate(alternate);
    expect(provider.trackOffset, Duration.zero);
    provider.adjustTrackOffset(-step);
    await provider.selectCandidate(original);
    expect(provider.trackOffset, offset);
    await provider.selectCandidate(alternate);
    expect(provider.trackOffset, -step);
    await provider.selectCandidate(
      original.copyWith(
        source: 'LRCLIB',
        sourceProvider: LyricProviderType.lrclib,
      ),
    );
    expect(provider.trackOffset, Duration.zero);

    media._metadata = track.copyWith(title: 'Another song');
    media.emitChange();
    expect(provider.canAdjustTrackOffset, isFalse);
    expect(provider.trackOffset, Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(provider.canAdjustTrackOffset, isTrue);
    expect(provider.trackOffset, Duration.zero);
    media._metadata = track;
    media.emitChange();
    await Future<void>.delayed(Duration.zero);
    expect(provider.trackOffset, offset);
    provider.dispose();

    // Cache reconstructs the lines and adds a suffix to their attribution.
    final cached = LyricCache.fromLyricsResult(
      'test',
      original,
    ).toLyricsResult().copyWith(source: '${original.source} (cached)');
    await prefs.reload();
    final (reopened, _) = await start(cached);
    expect(reopened.trackOffset, offset);
    expect(reopened.currentIndex, 0);
    reopened.setTrackOffset(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    await prefs.reload();
    await reopened.selectCandidate(alternate);
    expect(reopened.trackOffset, -step);
    await reopened.selectCandidate(original);
    expect(reopened.trackOffset, Duration.zero);
    expect(reopened.currentIndex, -1);
    reopened.dispose();
  });

  group('active line windows', () {
    MediaMetadata track() => MediaMetadata(
      title: 'Song',
      artist: const ['Artist'],
      album: 'Album',
      duration: const Duration(seconds: 120),
      artUrl: 'fallback',
    );

    Future<(LyricsProvider, _FakeMediaService)> startWith(
      List<Lyric> lines, {
      bool richSyncEnabled = true,
    }) async {
      final mediaService = _FakeMediaService(track());
      final provider = LyricsProvider(
        mediaService: mediaService,
        lyricsService: _FakeLyricsService(),
        settingsService: _FakeSettingsService(
          translationEnabled: false,
          richSyncEnabled: richSyncEnabled,
        ),
        cacheService: _FakeLyricsCacheService(),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      mediaService.emitChange();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      await provider.selectCandidate(
        LyricsResult(lyrics: lines, source: 'Manual synced'),
      );
      return (provider, mediaService);
    }

    void position(_FakeMediaService media, int ms) {
      media.position = Duration(milliseconds: ms);
      media.emitChange();
    }

    test('line changes reuse the result with word timing stripped', () async {
      final lines = [
        Lyric(
          startTime: Duration.zero,
          text: 'first',
          inlineParts: [
            LyricInlinePart(
              startTime: Duration.zero,
              endTime: const Duration(seconds: 1),
              text: 'first',
            ),
          ],
        ),
        lyric('second', 2),
      ];
      final (provider, media) = await startWith(lines, richSyncEnabled: false);
      addTearDown(provider.dispose);
      final result = provider.lyricsResult;
      expect(result.isSynced, isTrue);
      expect(result.isRichSync, isFalse);
      expect(result.lyrics.first.inlineParts, isNull);
      position(media, 2000);
      expect(provider.currentIndex, 1);
      expect(provider.lyricsResult, same(result));

      await provider.selectCandidate(
        LyricsResult(lyrics: lines, source: 'New'),
      );
      expect(provider.lyricsResult.source, 'New');
      expect(provider.lyricsResult, isNot(same(result)));
    });

    /// `first` holds 0-10s while `second` answers 5-12s over its end, and
    /// `third`/`fourth` share a start of 12s with no usable end (`third` is
    /// zero length).
    List<Lyric> overlappingLines() => [
      Lyric(
        startTime: Duration.zero,
        endTime: const Duration(seconds: 10),
        text: 'first',
      ),
      Lyric(
        startTime: const Duration(seconds: 5),
        endTime: const Duration(seconds: 12),
        text: 'second',
      ),
      Lyric(
        startTime: const Duration(seconds: 12),
        endTime: const Duration(seconds: 12),
        text: 'third',
      ),
      Lyric(startTime: const Duration(seconds: 12), text: 'fourth'),
    ];

    test(
      'overlapping lines are active together, each for its own window',
      () async {
        final (provider, media) = await startWith(overlappingLines());
        expect(provider.activeLines.value, {0});

        position(media, 4999);
        expect(provider.activeLines.value, {0});
        expect(provider.currentIndex, 0);

        position(media, 5000);
        expect(provider.activeLines.value, {0, 1});
        expect(
          provider.currentIndex,
          1,
          reason: 'focus follows the newest line',
        );
        expect(provider.approachingIndex, -1);

        position(media, 9999);
        expect(provider.activeLines.value, {0, 1});

        // The first line's own end: it drops out, while the line that started
        // inside it keeps its highlight for its remaining three seconds.
        position(media, 10000);
        expect(provider.activeLines.value, {1});
        expect(provider.currentIndex, 1);

        position(media, 11999);
        expect(provider.activeLines.value, {1});

        // Equal starts with no usable end are all active.
        position(media, 12000);
        expect(provider.activeLines.value, {2, 3});
        expect(provider.currentIndex, 3);

        position(media, 60000);
        expect(provider.activeLines.value, {2, 3});

        provider.dispose();
      },
    );

    test(
      'overlapping lines close on their own end while the focus stays put',
      () async {
        final (provider, media) = await startWith([
          Lyric(
            startTime: Duration.zero,
            endTime: const Duration(seconds: 8),
            text: 'lead',
          ),
          Lyric(
            startTime: const Duration(seconds: 3),
            endTime: const Duration(seconds: 10),
            text: 'answer',
          ),
          Lyric(
            startTime: const Duration(seconds: 5),
            endTime: const Duration(seconds: 6),
            text: 'whisper',
          ),
          // Starts inside `whisper`, so `whisper` closes on its own end
          // rather than on a hand-over.
          Lyric(
            startTime: const Duration(milliseconds: 5500),
            endTime: const Duration(seconds: 12),
            text: 'coda',
          ),
        ]);
        var providerNotifications = 0;
        provider.addListener(() => providerNotifications++);

        position(media, 5500);
        expect(provider.activeLines.value, {0, 1, 2, 3});
        expect(provider.currentIndex, 3);
        providerNotifications = 0;

        // The innermost line ends while the focus sits on a later row: the
        // row drops alone, without a provider notification.
        position(media, 6000);
        expect(provider.activeLines.value, {0, 1, 3});
        expect(provider.currentIndex, 3);
        expect(providerNotifications, 0);

        position(media, 8000);
        expect(provider.activeLines.value, {1, 3});
        position(media, 10000);
        expect(provider.activeLines.value, {3});

        // The last row has no next start to hand over to: it stays lit past
        // its own end until the track or the lyrics change.
        position(media, 20000);
        expect(provider.activeLines.value, {3});
        expect(provider.currentIndex, 3);

        provider.dispose();
      },
    );

    test(
      'nothing is active before the first line and offsets shift windows',
      () async {
        final (provider, media) = await startWith([
          Lyric(
            startTime: const Duration(seconds: 2),
            endTime: const Duration(seconds: 4),
            text: 'only',
          ),
        ]);
        position(media, 1000);
        expect(provider.activeLines.value, isEmpty);
        expect(provider.currentIndex, -1);

        provider.setGlobalOffset(const Duration(seconds: 1));
        expect(provider.activeLines.value, {0});
        expect(provider.currentIndex, 0);

        provider.setGlobalOffset(Duration.zero);
        expect(provider.activeLines.value, isEmpty);

        provider.setTrackOffset(const Duration(seconds: 1));
        expect(provider.activeLines.value, {0});

        provider.setTrackOffset(const Duration(seconds: -6));
        expect(provider.activeLines.value, isEmpty);

        provider.setTrackOffset(Duration.zero);
        position(media, 4000);
        expect(
          provider.activeLines.value,
          {0},
          reason:
              'the last row has no next start, so its own end does not '
              'close it',
        );
        expect(
          provider.currentIndex,
          0,
          reason: 'the focus index does not move',
        );

        provider.dispose();
      },
    );

    test(
      'a background part extends the active window past the line end',
      () async {
        final (provider, media) = await startWith([
          Lyric(
            startTime: Duration.zero,
            endTime: const Duration(seconds: 2),
            text: 'lead',
            backgroundParts: [
              LyricInlinePart(
                startTime: Duration.zero,
                endTime: const Duration(seconds: 5),
                text: 'ooh',
              ),
            ],
          ),
          Lyric(
            startTime: const Duration(seconds: 3),
            endTime: const Duration(seconds: 4),
            text: 'next',
          ),
        ]);

        position(media, 3200);
        expect(provider.activeLines.value, {0, 1});
        // The sub line outlasts the main line's own end, and the next line's
        // start: the row is still lit after both.
        position(media, 4200);
        expect(provider.activeLines.value, {0, 1});
        // The sub line is over, so the row closes. The last row has no next
        // start and stays lit.
        position(media, 5000);
        expect(provider.activeLines.value, {1});

        provider.dispose();
      },
    );

    test('active notifications fire only when the set changes', () async {
      final (provider, media) = await startWith([
        Lyric(
          startTime: Duration.zero,
          endTime: const Duration(seconds: 10),
          text: 'a',
        ),
        // Overlaps `a` and closes before the next start, so the row drops on
        // its own end rather than on a hand-over.
        Lyric(
          startTime: const Duration(seconds: 5),
          endTime: const Duration(seconds: 8),
          text: 'b',
        ),
        Lyric(
          startTime: const Duration(milliseconds: 6000),
          endTime: const Duration(seconds: 20),
          text: 'c',
        ),
      ]);
      var notifications = 0;
      provider.activeLines.addListener(() => notifications++);

      for (final ms in [1000, 2000, 3000]) {
        position(media, ms);
      }
      expect(notifications, 0);

      position(media, 5000);
      expect(notifications, 1);
      expect(provider.activeLines.value, {0, 1});

      position(media, 6000);
      expect(notifications, 2);
      expect(provider.activeLines.value, {0, 1, 2});

      for (final ms in [6500, 7000]) {
        position(media, ms);
      }
      expect(notifications, 2);

      position(media, 8000);
      expect(notifications, 3);
      expect(provider.activeLines.value, {0, 2});

      position(media, 10000);
      expect(notifications, 4);
      expect(provider.activeLines.value, {2});

      provider.dispose();
    });

    test('a seek backwards recomputes the active set', () async {
      final (provider, media) = await startWith(overlappingLines());
      position(media, 6000);
      expect(provider.activeLines.value, {0, 1});

      await provider.seek(const Duration(milliseconds: 1000));
      expect(provider.currentPosition, const Duration(milliseconds: 1000));
      expect(provider.activeLines.value, {0});
      expect(provider.currentIndex, 0);

      provider.dispose();
    });

    test(
      'a long overlap survives intervening rows and reverse seeks',
      () async {
        final lines = List.generate(
          100,
          (i) => Lyric(
            startTime: Duration(seconds: i),
            endTime: i == 4
                ? const Duration(milliseconds: 80500)
                : Duration(seconds: i, milliseconds: 200),
            text: 'row $i',
          ),
        );
        final (provider, media) = await startWith(lines);
        addTearDown(provider.dispose);

        position(media, 80499);
        expect(provider.activeLines.value, {4, 80});
        position(media, 80500);
        expect(provider.activeLines.value, {80});
        position(media, 99500);
        expect(provider.activeLines.value, {99});

        await provider.seek(const Duration(milliseconds: 40750));
        expect(provider.activeLines.value, {4, 40});
        final replacement = List.of(lines)..[4] = lyric('short', 4);
        await provider.selectCandidate(
          LyricsResult(lyrics: replacement, source: 'Replacement'),
        );
        expect(provider.activeLines.value, {40});
      },
    );

    test('a degenerate window never crashes nor sticks', () async {
      final (provider, media) = await startWith([
        Lyric(
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 1),
          text: 'zero',
        ),
        Lyric(
          startTime: const Duration(seconds: 3),
          endTime: const Duration(seconds: 2),
          text: 'inverted',
        ),
        Lyric(
          startTime: const Duration(seconds: 5),
          endTime: const Duration(seconds: 6),
          text: 'plain',
        ),
      ]);

      // An unusable end falls back to the next line start, like a missing one.
      position(media, 1500);
      expect(provider.activeLines.value, {0});
      position(media, 3000);
      expect(provider.activeLines.value, {1});
      position(media, 5000);
      expect(provider.activeLines.value, {2});
      // The last row is lit past its own end, whatever the parser reported.
      position(media, 6000);
      expect(provider.activeLines.value, {2});

      provider.dispose();
    });

    test('non-overlapping lyrics keep one active line at a time', () async {
      final (provider, media) = await startWith([
        Lyric(
          startTime: Duration.zero,
          endTime: const Duration(seconds: 10),
          text: 'a',
        ),
        Lyric(
          startTime: const Duration(seconds: 10),
          endTime: const Duration(seconds: 20),
          text: 'b',
        ),
        Lyric(startTime: const Duration(seconds: 20), text: 'c'),
      ]);

      for (final ms in [0, 5000, 9999]) {
        position(media, ms);
        expect(provider.activeLines.value, {0});
        expect(provider.currentIndex, 0);
      }
      for (final ms in [10000, 15000, 19999]) {
        position(media, ms);
        expect(provider.activeLines.value, {1});
        expect(provider.currentIndex, 1);
      }
      position(media, 20000);
      expect(provider.activeLines.value, {2});
      expect(provider.currentIndex, 2);

      provider.dispose();
    });

    test('a gap keeps the previous line lit, as it does today', () async {
      // A YRC line ends before the next one begins. The row stays lit through
      // the gap instead of going dark, which is how it rendered before the
      // active set existed.
      final (provider, media) = await startWith([
        Lyric(
          startTime: Duration.zero,
          endTime: const Duration(seconds: 3),
          text: 'a',
        ),
        Lyric(
          startTime: const Duration(seconds: 5),
          endTime: const Duration(seconds: 8),
          text: 'b',
        ),
      ]);

      position(media, 3500);
      expect(provider.activeLines.value, {0});
      position(media, 4999);
      expect(provider.activeLines.value, {0});
      position(media, 5000);
      expect(provider.activeLines.value, {1});

      provider.dispose();
    });

    test('the last row stays lit past its own end', () async {
      // A TTML/KRC last line carries a real end. It has no next start to hand
      // over to, so closing it there would dim the row the list still scrolls
      // to during the outro. It stays lit until the lyrics change.
      final (provider, media) = await startWith([
        Lyric(
          startTime: Duration.zero,
          endTime: const Duration(seconds: 3),
          text: 'a',
        ),
        Lyric(
          startTime: const Duration(seconds: 5),
          endTime: const Duration(seconds: 8),
          text: 'b',
        ),
      ]);

      position(media, 7999);
      expect(provider.activeLines.value, {1});
      position(media, 8000);
      expect(provider.activeLines.value, {1});
      position(media, 60000);
      expect(provider.activeLines.value, {1});
      expect(provider.currentIndex, 1);

      // New lyrics recompute the set from scratch.
      await provider.selectCandidate(
        LyricsResult(
          lyrics: [
            Lyric(
              startTime: Duration.zero,
              endTime: const Duration(seconds: 3),
              text: 'a',
            ),
          ],
          source: 'Manual synced',
        ),
      );
      position(media, 4000);
      expect(provider.activeLines.value, {0});

      provider.dispose();
    });
  });
}

class _SkippingLyricsService extends LyricsService {
  _SkippingLyricsService();

  final List<LyricProviderType> manualFetches = [];

  @override
  Stream<LyricsResult> fetchLyrics({
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    Function(String)? onStatusUpdate,
    Function(bool)? onFetchStatusUpdate,
    bool Function()? isCancelled,
    LyricsRequestScope? scope,
    required List<LyricProviderType> trimMetadataProviders,
    required bool richSyncEnabled,
    Function(LyricsResult)? onTranslation,
    void Function(LyricsResult)? onCandidate,
    Future<bool> Function()? onPauseForCandidates,
    void Function(LyricProviderType, LyricsSkipReason)? onSkipped,
  }) async* {
    final result = LyricsResult(
      lyrics: [lyric('rich line', 1)],
      source: 'Rich',
      isSynced: true,
      isRichSync: true,
    );
    onCandidate?.call(result);
    yield result;
    onSkipped?.call(
      LyricProviderType.lrclib,
      const LyricsSkipReason(
        offered: LyricsSyncLevel.line,
        current: LyricsSyncLevel.inline,
        translationMissing: false,
      ),
    );
  }

  @override
  Future<LyricsResult> fetchLyricsFromProvider({
    required LyricProviderType provider,
    required String title,
    required List<String> artist,
    required String album,
    required int durationSeconds,
    required List<LyricProviderType> trimMetadataProviders,
    Function(String)? onStatusUpdate,
    Function(LyricsResult)? onTranslation,
    LyricsRequestScope? scope,
  }) async {
    manualFetches.add(provider);
    return LyricsResult(
      lyrics: [lyric('line', 1)],
      source: provider.name,
      isSynced: true,
      sourceProvider: provider,
    );
  }
}
