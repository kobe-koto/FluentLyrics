import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_defaults.dart';
import '../models/lyric_model.dart';
import '../models/setting.dart';
import '../models/lyric_provider_type.dart';
import 'active_line_set.dart';
import 'lyrics_provider_settings.dart';
import '../services/media_service.dart';
import '../services/lyrics_request_scope.dart';
import '../services/lyrics_service.dart';
import '../services/settings_service.dart';
import '../services/pref_setting.dart';
import '../services/secret_store.dart';
import '../services/providers/llm_line_protocol.dart';
import '../services/providers/lyrics_cache_service.dart';
import '../services/kanji_reading_dictionary.dart';
import '../utils/app_logger.dart';
import '../utils/kanji_reading_splitter.dart';
import '../utils/lyrics_candidate_helper.dart';
import '../utils/lyrics_reading_candidate_helper.dart';
import '../utils/lyrics_display_helper.dart';
import 'lyrics_display_pipeline.dart';

import '../services/opencc/zh_conversion_service.dart';
import '../utils/richify_helper.dart';
import '../utils/translation_helper.dart';

part 'lyrics_provider_fetch.dart';

typedef _ActiveWindows = ({
  List<Lyric> source,
  List<Duration?> ends,
  List<int> firstAtStart,
});

class LyricsProvider with ChangeNotifier {
  final MediaService mediaService;
  final LyricsService _lyricsService;
  final SettingsService _settingsService;
  final LyricsCacheService _cacheService;

  MediaMetadata? _currentMetadata;
  Timer? _permissionTimer;
  LyricsResult _lyricsResult = LyricsResult.empty();
  LyricsResult? _translationResult;
  LyricsReading? _readingResult;
  List<LyricsReading> _readingCandidates = [];
  Duration _currentPosition = Duration.zero;
  final ValueNotifier<Duration> currentPositionNotifier = ValueNotifier(
    Duration.zero,
  );
  final ValueNotifier<Duration> positionResyncNotifier = ValueNotifier(
    Duration.zero,
  );
  // Monotonic resync event id. positionResyncNotifier carries WHERE to resync,
  // but a Duration ValueNotifier silently swallows a repeat value, so a second
  // seek to the same spot (double-tapping the current line) would not fire.
  // This counter changes on every resync, so listeners always see the event.
  final ValueNotifier<int> resyncGenerationNotifier = ValueNotifier(0);
  int _resyncGeneration = 0;
  static const Duration _positionResyncThreshold = Duration(milliseconds: 400);

  /// Records a resync target and bumps the generation so every resync is a
  /// distinct event, even when [position] equals the last one.
  void _fireResync(Duration position) {
    positionResyncNotifier.value = position;
    _resyncGeneration++;
    resyncGenerationNotifier.value = _resyncGeneration;
  }

  LyricsProviderSettings _settings = LyricsProviderSettings.defaults();

  Duration _trackOffset = const Duration(
    milliseconds: AppDefaults.trackOffsetMs,
  );
  PrefSetting<int>? _trackOffsetSetting;
  Future<void> _trackOffsetWrite = Future.value();
  int _focusIndex = -1;
  int _approachingIndex = -1;
  final ActiveLineSet _activeLines = ActiveLineSet();

  _ActiveWindows? _activeWindowsCache;
  Timer? _lineBoundaryTimer;
  final Stopwatch _positionClock = Stopwatch()..start();

  /// Set when the boundary timer moved the position past the last poll.
  Duration? _extrapolatedTo;
  static const Duration _extrapolationSlack = Duration(milliseconds: 300);
  bool _isPlaying = false;
  bool _isLoading = false;
  bool _isFetching = false;
  bool _androidPermissionGranted = !Platform.isAndroid;
  String _loadingStatus = '';

  // Candidates
  List<LyricsResult> _candidates = [];
  bool _isPausedForCandidates = false;
  Completer<bool>? _candidatePauseCompleter;
  int _lyricsRequestVersion = 0;
  LyricsRequestScope? _lyricsScope;

  /// Set to true when the sheet is opened before the stream reaches the pause
  /// point, so the pause skips waiting and continues immediately.
  bool _candidateSheetOpenedEarly = false;
  bool _isCandidateSheetOpen = false;

  // Providers skipped by capability, and their manual fetch scopes.
  List<SkippedLyricsSource> _skippedSources = const [];
  final Map<LyricProviderType, LyricsRequestScope> _manualFetchScopes = {};

  // Translation candidates
  List<LyricsResult> _translationCandidates = [];
  int _translationRequestVersion = 0;
  LyricsRequestScope? _translationScope;

  /// Streamed LLM preview currently shown as [_translationResult], if any,
  /// and the request version that produced it. Never cached, never a
  /// candidate, and always dropped once its request ends or is invalidated.
  LyricsResult? _partialTranslation;
  int _partialTranslationVersion = 0;

  MediaControlAbility _controlAbility = MediaControlAbility.none();
  DateTime? _playbackToggleLockedUntil;

  LyricsProvider({
    MediaService? mediaService,
    LyricsService? lyricsService,
    SettingsService? settingsService,
    LyricsCacheService? cacheService,
  }) : mediaService = mediaService ?? MediaService.create(),
       _lyricsService = lyricsService ?? LyricsService(),
       _settingsService = settingsService ?? SettingsService(),
       _cacheService = cacheService ?? LyricsCacheService() {
    LyricsCacheService.addListener(_onCacheDatabaseChanged);
    _loadSettings();
    this.mediaService.addListener(_onMediaChanged);
    this.mediaService.startPolling();
    if (Platform.isAndroid) {
      _startPermissionPolling();
    }
  }

  void _startPermissionPolling() {
    _permissionTimer?.cancel();
    _permissionTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      checkAndroidPermission();
    });
    checkAndroidPermission();
  }

  MediaMetadata? get currentMetadata => _currentMetadata;

  final LyricsDisplayPipeline _display = LyricsDisplayPipeline();

  /// Loaded lazily when kanji-reading splitting is first enabled; null until
  /// then, which makes the pipeline fall back to whole-run readings.
  KanjiReadingSplitter? _kanjiReadingSplitter;

  /// The lyrics as rendered: rich-sync stripping, translation alignment,
  /// Simplified/Traditional conversion, kanji annotation, and the experimental
  /// timestamp strip.
  List<Lyric> get lyrics => _display.build(
    lyricsResult: _lyricsResult,
    translationResult: _translationResult,
    reading: _readingResult,
    richSyncEnabled: _settings.richSyncEnabled.current,
    translationEnabled: _settings.translationEnabled.current,
    annotationEnabled: _settings.annotationEnabled.current,
    annotationBias: _settings.annotationBias.current,
    kanjiReadingSplitEnabled: _settings.kanjiReadingSplitEnabled.current,
    kanjiReadingSplitter: _kanjiReadingSplitter,
    zhConversionTarget: _settings.zhConversionTarget.current,
    zhConversionIgnoredLanguages:
        _settings.zhConversionIgnoredLanguages.current,
    translationAlignmentThreshold:
        _settings.translationAlignmentThreshold.current,
    stripTimestamps: _settings.experimentalStripTimestampsBeforeRender.current,
  );

  LyricsResult? _displayResult;
  LyricsResult? _displayResultSource;

  /// Keep a stable identity for list and credit widgets when rendering a
  /// stripped view of the same result. Stored lyrics keep their timings.
  LyricsResult get lyricsResult {
    final strip = _settings.experimentalStripTimestampsBeforeRender.current;
    final rich = _settings.richSyncEnabled.current && _lyricsResult.isRichSync;
    if (!strip && rich == _lyricsResult.isRichSync) {
      return _lyricsResult;
    }

    final synced = !strip && _lyricsResult.isSynced;
    final displayed = lyrics;
    final cached = _displayResult;
    if (cached != null &&
        identical(_displayResultSource, _lyricsResult) &&
        identical(cached.lyrics, displayed) &&
        cached.isSynced == synced &&
        cached.isRichSync == rich) {
      return cached;
    }
    _displayResultSource = _lyricsResult;
    return _displayResult = _lyricsResult.copyWith(
      isSynced: synced,
      isRichSync: rich,
      lyrics: displayed,
    );
  }

  LyricsResult? get translationResult =>
      _settings.translationEnabled.current ? _translationResult : null;

  Duration get currentPosition => _currentPosition;
  Duration get globalOffset =>
      Duration(milliseconds: _settings.globalOffsetMs.current);
  Duration get trackOffset => _trackOffset;
  bool get canAdjustTrackOffset => _trackOffsetSetting != null;

  /// The focus row: the last line that has started, clamped, or -1. Scroll
  /// targeting ([LyricsScreen]) and the lyrics stream writer follow this one
  /// row, as do the interlude helpers below.
  ///
  /// It is not the highlight. Lyrics may overlap, so [activeLines] can hold
  /// several rows. The focus row is always among them: no later line has
  /// started, so its window reaches at least the next line's start, and the
  /// last row has no end at all.
  int get currentIndex => _focusIndex;

  /// Rows whose own time window covers the current position. Highlight source
  /// for the list; notifies only when the membership changes.
  ActiveLineSet get activeLines => _activeLines;

  /// The row after the current one while it is within the line lead-in of
  /// starting, else -1. It comes into focus early so it is clear on time.
  int get approachingIndex => _approachingIndex;

  // Setting getters
  Setting<bool> get cacheEnabled => _settings.cacheEnabled;
  Setting<int> get linesBefore => _settings.linesBefore;
  Setting<int> get landscapeLeadingSpace => _settings.landscapeLeadingSpace;
  Setting<int> get richSyncThresholdMs => _settings.richSyncThresholdMs;
  Setting<int> get lineLeadInMs => _settings.lineLeadInMs;
  Setting<bool> get annotationEnabled => _settings.annotationEnabled;
  Setting<int> get annotationBias => _settings.annotationBias;
  Setting<bool> get kanjiReadingSplitEnabled =>
      _settings.kanjiReadingSplitEnabled;
  Setting<String> get zhConversionTarget => _settings.zhConversionTarget;
  Setting<List<String>> get zhConversionIgnoredLanguages =>
      _settings.zhConversionIgnoredLanguages;
  Setting<int> get scrollAutoResumeDelay => _settings.scrollAutoResumeDelay;
  Setting<bool> get blurEnabled => _settings.blurEnabled;
  Setting<bool> get richSyncEnabled => _settings.richSyncEnabled;
  Setting<List<LyricProviderType>> get trimMetadataProviders =>
      _settings.trimMetadataProviders;
  Setting<double> get fontSize => _settings.fontSize;
  Setting<double> get inactiveScale => _settings.inactiveScale;
  Setting<int> get globalOffsetSetting => _settings.globalOffsetMs;

  Setting<bool> get translationEnabled => _settings.translationEnabled;
  Setting<bool> get translationHighlightOnly =>
      _settings.translationHighlightOnly;
  Setting<List<String>> get translationTargetLanguages =>
      _settings.translationTargetLanguages;
  Setting<List<String>> get translationIgnoredLanguages =>
      _settings.translationIgnoredLanguages;
  Setting<int> get translationBias => _settings.translationBias;
  Setting<int> get translationAlignmentThreshold =>
      _settings.translationAlignmentThreshold;
  Setting<int> get translationCoverageThreshold =>
      _settings.translationCoverageThreshold;
  Setting<String> get llmApiEndpoint => _settings.llmApiEndpoint;
  Setting<String> get llmApiKey => _settings.llmApiKey;
  SecretStoreFailure? _secretStoreFailure;
  SecretStoreFailure? get secretStoreFailure => _secretStoreFailure;
  Setting<String> get llmModel => _settings.llmModel;
  Setting<String> get llmReasoningEffort => _settings.llmReasoningEffort;
  Setting<int> get llmTimeToFirstTokenSeconds =>
      _settings.llmTimeToFirstTokenSeconds;
  Setting<double> get llmMinTokensPerSecond => _settings.llmMinTokensPerSecond;
  Setting<bool> get keepScreenOn => _settings.keepScreenOn;
  Setting<bool> get backgroundMotionEnabled =>
      _settings.backgroundMotionEnabled;
  Setting<bool> get experimentalRichInlineFontSizeGlitching =>
      _settings.experimentalRichInlineFontSizeGlitching;
  Setting<bool> get experimentalAnnotationFontSizeGlitching =>
      _settings.experimentalAnnotationFontSizeGlitching;
  Setting<bool> get reduceMotion => _settings.reduceMotion;
  Setting<bool> get experimentalStripTimestampsBeforeRender =>
      _settings.experimentalStripTimestampsBeforeRender;
  Setting<bool> get trayEnabled => _settings.trayEnabled;
  Setting<bool> get hideToTrayOnClose => _settings.hideToTrayOnClose;
  Setting<String> get lyricsStreamPath => _settings.lyricsStreamPath;
  Setting<String> get translationStreamPath => _settings.translationStreamPath;
  Setting<int> get artworkMinSize => _settings.artworkMinSize;

  bool get isPlaying => _isPlaying;
  bool get isLoading => _isLoading;
  bool get isFetching => _isFetching;
  bool get androidPermissionGranted => _androidPermissionGranted;
  String get loadingStatus => _loadingStatus;
  MediaControlAbility get controlAbility => _controlAbility;
  final ValueNotifier<List<String>> artworkUrlsNotifier = ValueNotifier([]);

  // Candidates getters
  List<LyricsResult> get candidates => _candidates;
  List<SkippedLyricsSource> get skippedSources => _skippedSources;
  bool get isPausedForCandidates => _isPausedForCandidates;
  List<LyricsResult> get translationCandidates => _translationCandidates;

  /// Reading track (kana/romaji) of the current lyrics, when the provider
  /// shipped one. Used to annotate kanji.
  LyricsReading? get readingResult => _readingResult;
  String? get fetchFailureMessage {
    if (_lyricsResult.isPureMusic || _lyricsResult.lyrics.isNotEmpty) {
      return null;
    }
    if (_lyricsResult.isFailure) return _lyricsResult.failureMessage;
    for (final candidate in _candidates.reversed) {
      if (candidate.isFailure) return candidate.failureMessage;
    }
    return null;
  }

  List<LyricsReading> get readingCandidates => _readingCandidates;

  // Trimmed off the end of an interlude. The next line's scroll and highlight
  // only start at its own timestamp, so ending the dots any earlier leaves an
  // empty row on screen for that long.
  final Duration _interludeOffset = Duration.zero;

  String? get currentCacheId {
    if (_currentMetadata == null) return null;
    return _cacheService.generateCacheId(
      _currentMetadata!.title,
      _currentMetadata!.artist,
      _currentMetadata!.album,
      _currentMetadata!.duration.inSeconds,
      isRichSync: _lyricsResult.isRichSync,
    );
  }

  bool get isInterlude {
    return LyricsDisplayHelper.isInterlude(lyrics, _focusIndex);
  }

  double get interludeProgress {
    if (!isInterlude || lyrics.isEmpty) return 0.0;
    return interludeProgressForPosition(_currentPosition);
  }

  void _clearReadingState() {
    _readingResult = null;
    _readingCandidates = [];
  }

  void _clearTranslationState({bool clearCandidates = true}) {
    _translationResult = null;
    _partialTranslation = null;
    _partialTranslationVersion = 0;
    _display.invalidateAlignment();
    if (clearCandidates) {
      _translationCandidates = [];
    }
  }

  /// Drops a streamed preview while it is still the displayed translation.
  /// [requestVersion] limits the drop to the request that produced it, so a
  /// superseded request cannot clear a preview that replaced its own. Pass no
  /// version to drop whatever is displayed (a version bump). [restore] is
  /// shown again when it still matches the current lyrics; otherwise the
  /// translation is cleared.
  void _dropPartialTranslation({int? requestVersion, LyricsResult? restore}) {
    final partial = _partialTranslation;
    if (partial == null) return;
    if (requestVersion != null &&
        requestVersion != _partialTranslationVersion) {
      return;
    }
    _partialTranslation = null;
    _partialTranslationVersion = 0;
    if (!identical(_translationResult, partial)) return;
    _translationResult =
        restore != null && _translationMatchesCurrentLyricsProvider(restore)
        ? restore
        : null;
    _display.invalidateAlignment();
    _updateCurrentIndex();
    _notify();
  }

  void _invalidateTranslationRequests({bool clearCandidates = true}) {
    _translationRequestVersion++;
    _translationScope?.cancel();
    _translationScope = null;
    _clearTranslationState(clearCandidates: clearCandidates);
  }

  int _beginTranslationRequest() {
    _translationRequestVersion++;
    _translationScope?.cancel();
    _translationScope = LyricsRequestScope();
    return _translationRequestVersion;
  }

  int _beginLyricsRequest() {
    _lyricsRequestVersion++;
    _lyricsScope?.cancel();
    _lyricsScope = LyricsRequestScope();
    return _lyricsRequestVersion;
  }

  void _invalidateLyricsRequests() {
    _lyricsRequestVersion++;
    _lyricsScope?.cancel();
    _lyricsScope = null;
  }

  bool _canAcceptLyricsResult(MediaMetadata metadata, int requestVersion) {
    return !_disposed &&
        requestVersion == _lyricsRequestVersion &&
        metadata.isSameTrack(_currentMetadata);
  }

  bool _canAcceptTranslationResult(MediaMetadata metadata, int requestVersion) {
    return _settings.translationEnabled.current &&
        requestVersion == _translationRequestVersion &&
        metadata.isSameTrack(_currentMetadata);
  }

  double interludeProgressForPosition(Duration position) {
    return LyricsDisplayHelper.interludeProgressForPosition(
      lyrics: lyrics,
      currentIndex: _focusIndex,
      position: position,
      globalOffset: globalOffset,
      trackOffset: _trackOffset,
      interludeOffset: _interludeOffset,
    );
  }

  Duration get interludeDuration {
    return LyricsDisplayHelper.interludeDuration(
      lyrics: lyrics,
      currentIndex: _focusIndex,
      interludeOffset: _interludeOffset,
    );
  }

  bool _setLoadingStatus(String status) {
    if (_loadingStatus == status) return false;
    _loadingStatus = status;
    return true;
  }

  bool _setFetchingState(bool isFetching) {
    if (_isFetching == isFetching) return false;
    _isFetching = isFetching;
    return true;
  }

  bool _setLoadingState(bool isLoading) {
    if (_isLoading == isLoading) return false;
    _isLoading = isLoading;
    return true;
  }

  bool _matchesTranslationTargetLanguage(String language) {
    return matchesTranslationTargetLanguage(
      _settings.translationTargetLanguages.current,
      language,
    );
  }

  bool _appendTranslationCandidateIfNeeded(LyricsResult candidate) {
    final nextCandidates = appendTranslationCandidateIfNeeded(
      _translationCandidates,
      candidate,
    );
    if (identical(nextCandidates, _translationCandidates)) return false;
    _translationCandidates = nextCandidates;
    return true;
  }

  bool _translationMatchesCurrentLyricsProvider(LyricsResult? translation) {
    if (translation == null) return false;
    if (!translation.translationInvalidatable) return true;

    final currentSourceProvider = _lyricsResult.sourceProvider;
    final translationSourceProvider = translation.sourceProvider;
    if (currentSourceProvider != null &&
        translationSourceProvider != null &&
        translationSourceProvider == currentSourceProvider) {
      return true;
    }
    // Fallback: even if the source providers differ (or are missing), the
    // translation may still be aligned with the current lyrics. Treat it as
    // valid when its original lines cover enough of the current lyrics.
    return TranslationHelper.hasSufficientCoverage(
      currentLyrics: _lyricsResult.lyrics,
      rawTranslation: translation.rawTranslation,
      coverageThreshold: _settings.translationCoverageThreshold.current,
      perLineSimilarityThreshold:
          _settings.translationAlignmentThreshold.current,
    );
  }

  bool _translationInvalidatedByLyrics(
    LyricsResult translation,
    LyricsResult lyricsResult,
  ) {
    if (!translation.translationInvalidatable) return false;

    final currentSourceProvider = lyricsResult.sourceProvider;
    final translationSourceProvider = translation.sourceProvider;
    if (currentSourceProvider != null &&
        translationSourceProvider != null &&
        translationSourceProvider == currentSourceProvider) {
      return false;
    }

    return !TranslationHelper.hasSufficientCoverage(
      currentLyrics: lyricsResult.lyrics,
      rawTranslation: translation.rawTranslation,
      coverageThreshold: _settings.translationCoverageThreshold.current,
      perLineSimilarityThreshold:
          _settings.translationAlignmentThreshold.current,
    );
  }

  LyricProviderType? _translationProviderTypeFor(LyricsResult translation) {
    final provider = translation.translationProvider
        ?.replaceAll(' (cached)', '')
        .toLowerCase();
    if (provider == null) return null;
    if (provider.contains('musixmatch')) return LyricProviderType.musixmatch;
    if (provider.contains('netease')) return LyricProviderType.netease;
    if (provider.contains('qqmusic') || provider.contains('qq music')) {
      return LyricProviderType.qqmusic;
    }
    if (provider.contains('llm')) return LyricProviderType.llm;
    return null;
  }

  Map<LyricProviderType, Set<String>> _invalidatedTranslationTargetsFor(
    LyricsResult lyricsResult,
  ) {
    final targets = <LyricProviderType, Set<String>>{};
    final seen = <LyricsResult>{};
    final translations = <LyricsResult>[
      ..._translationCandidates,
      ?_translationResult,
    ];

    for (final translation in translations) {
      if (!seen.add(translation)) continue;
      final language = translation.language;
      if (language == null) continue;
      if (!_translationInvalidatedByLyrics(translation, lyricsResult)) continue;

      final provider = _translationProviderTypeFor(translation);
      if (provider == null) continue;
      targets.putIfAbsent(provider, () => <String>{}).add(language);
    }
    return targets;
  }

  void _resetSkippedSources() {
    for (final scope in _manualFetchScopes.values) {
      scope.cancel();
    }
    _manualFetchScopes.clear();
    _skippedSources = const [];
  }

  /// Queries a provider that the fetch skipped. The result joins the
  /// candidate list; the user still picks it explicitly.
  Future<void> fetchSkippedSource(LyricProviderType provider) =>
      _fetchSkippedSource(provider);

  bool _appendCandidateIfNeeded(LyricsResult candidate) {
    final nextCandidates = appendCandidateIfNeeded(_candidates, candidate);
    if (identical(nextCandidates, _candidates)) return false;
    _candidates = nextCandidates;
    return true;
  }

  LyricsResult _prepareLyricsResultForDisplay(LyricsResult result) {
    return prepareLyricsResultForDisplay(result);
  }

  Future<({PrefSetting<int> setting, int milliseconds})?> _loadTrackOffset(
    MediaMetadata metadata,
    LyricsResult result,
  ) async {
    if (!result.isSynced || result.lyrics.isEmpty) return null;

    final source = result.source.replaceAll(' (cached)', '');
    final provider =
        result.sourceProvider ?? lyricProviderTypeFromSource(source);
    final identity = jsonEncode([
      metadata.title,
      metadata.artist,
      metadata.album,
      metadata.duration.inSeconds,
      provider?.name ?? source,
      result.isRichSync,
      // Isar stores the original text and timings without inline translations.
      for (final line in result.lyrics) line.toJson()..remove('translation'),
    ]);
    final setting = PrefSettings.trackOffsetMs(
      sha256.convert(utf8.encode(identity)).toString(),
    );

    try {
      await _trackOffsetWrite;
      final saved = await _settingsService.readSetting(setting);
      return (setting: setting, milliseconds: saved.current);
    } catch (error) {
      AppLogger.debug('[LyricsProvider] Could not load track offset: $error');
      return (setting: setting, milliseconds: setting.defaultValue);
    }
  }

  bool _setLyricsResult(
    LyricsResult result, {
    ({PrefSetting<int> setting, int milliseconds})? savedOffset,
  }) {
    _lyricsResult = result;
    // A nudge made while reloading the same lyrics is already current.
    if (savedOffset != null &&
        _trackOffsetSetting?.key == savedOffset.setting.key) {
      return false;
    }
    _trackOffsetSetting = savedOffset?.setting;
    final offset = Duration(
      milliseconds: savedOffset?.milliseconds ?? AppDefaults.trackOffsetMs,
    );
    final changed = offset != _trackOffset;
    _trackOffset = offset;
    return changed;
  }

  void _beginLyricsFetchState() {
    _isFetching = true;
    _isLoading = true;
    _loadingStatus = 'Starting search...';
    _setLyricsResult(LyricsResult.empty());
    _invalidateTranslationRequests();
    _candidates = [];
    _resetSkippedSources();
    _isPausedForCandidates = false;
    _candidateSheetOpenedEarly = false;
    _candidatePauseCompleter?.complete(false);
    _candidatePauseCompleter = null;
    artworkUrlsNotifier.value = [];
    notifyListeners();
  }

  void _finishLyricsFetchState(MediaMetadata metadata, int requestVersion) {
    if (!_canAcceptLyricsResult(metadata, requestVersion)) return;
    _isPausedForCandidates = false;
    _candidatePauseCompleter?.complete(false);
    _candidatePauseCompleter = null;
    _setLoadingState(false);
    notifyListeners();
  }

  void _beginTranslationRefreshState() {
    if (_setFetchingState(true) |
        _setLoadingStatus('Refreshing translations...')) {
      notifyListeners();
    }
  }

  void _finishTranslationRefreshState(
    MediaMetadata metadata,
    int requestVersion,
  ) {
    if (!metadata.isSameTrack(_currentMetadata)) return;
    if (requestVersion != _translationRequestVersion &&
        _settings.translationEnabled.current) {
      return;
    }
    if (_setFetchingState(false)) {
      notifyListeners();
    }
  }

  Future<void> _loadSettings() async {
    _settings = await LyricsProviderSettings.load(_settingsService);
    _secretStoreFailure = _settingsService.secretStoreFailure;
    if (_settings.experimentalStripTimestampsBeforeRender.current) {
      _updateCurrentIndex();
    }
    if (_settings.kanjiReadingSplitEnabled.current) {
      _loadKanjiReadingSplitter();
    }

    notifyListeners();

    // Extracting the bundled OpenCC data is not instant; notify again so the
    // lyrics are converted as soon as converters become available.
    unawaited(
      ZhConversionService.instance.ensureInitialized().then((_) {
        if (_disposed) return;
        notifyListeners();
      }),
    );
  }

  bool _setSettingValue<T>({
    required Setting<T> currentSetting,
    required T value,
    required void Function(Setting<T>) assign,
    required Future<void> Function(T) persist,
    bool Function(T current, T next)? equals,
  }) {
    final isEqual = equals ?? (T current, T next) => current == next;
    if (isEqual(currentSetting.current, value)) return false;

    assign(
      Setting(
        current: value,
        defaultValue: currentSetting.defaultValue,
        changed: !isEqual(value, currentSetting.defaultValue),
      ),
    );
    unawaited(persist(value));
    notifyListeners();
    return true;
  }

  void setCacheEnabled(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.cacheEnabled,
      value: enabled,
      assign: (value) => _settings.cacheEnabled = value,
      persist: _settingsService.setCacheEnabled,
    );
  }

  void setLinesBefore(int lines) {
    _setSettingValue(
      currentSetting: _settings.linesBefore,
      value: lines,
      assign: (value) => _settings.linesBefore = value,
      persist: _settingsService.setLinesBefore,
    );
  }

  void setLandscapeLeadingSpace(int percent) {
    _setSettingValue(
      currentSetting: _settings.landscapeLeadingSpace,
      value: percent,
      assign: (value) => _settings.landscapeLeadingSpace = value,
      persist: _settingsService.setLandscapeLeadingSpace,
    );
  }

  void setRichSyncThresholdMs(int ms) {
    _setSettingValue(
      currentSetting: _settings.richSyncThresholdMs,
      value: ms,
      assign: (value) => _settings.richSyncThresholdMs = value,
      persist: _settingsService.setRichSyncThresholdMs,
    );
  }

  void setLineLeadInMs(int ms) {
    _setSettingValue(
      currentSetting: _settings.lineLeadInMs,
      value: ms,
      assign: (value) => _settings.lineLeadInMs = value,
      persist: (value) =>
          _settingsService.writeSetting(PrefSettings.lineLeadInMs, value),
    );
  }

  void setAnnotationEnabled(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.annotationEnabled,
      value: enabled,
      assign: (value) => _settings.annotationEnabled = value,
      persist: _settingsService.setAnnotationEnabled,
    );
  }

  void setAnnotationBias(int ms) {
    _setSettingValue(
      currentSetting: _settings.annotationBias,
      value: ms,
      assign: (value) => _settings.annotationBias = value,
      persist: _settingsService.setAnnotationBias,
    );
  }

  void setKanjiReadingSplitEnabled(bool enabled) {
    final changed = _setSettingValue(
      currentSetting: _settings.kanjiReadingSplitEnabled,
      value: enabled,
      assign: (value) => _settings.kanjiReadingSplitEnabled = value,
      persist: _settingsService.setKanjiReadingSplitEnabled,
    );
    if (changed && enabled) _loadKanjiReadingSplitter();
  }

  /// Loads the kanji reading dictionary once and re-renders when it arrives.
  /// A missing or malformed asset leaves the splitter null, so splitting stays
  /// off and whole-run readings are shown.
  void _loadKanjiReadingSplitter() {
    if (_kanjiReadingSplitter != null) return;
    unawaited(
      KanjiReadingDictionary.instance.splitter().then((splitter) {
        if (_disposed || splitter == null) return;
        _kanjiReadingSplitter = splitter;
        notifyListeners();
      }),
    );
  }

  /// Extracted-dictionary stats for the cache screen: the installed version and
  /// on-disk size, loading the dictionary first so the numbers are populated.
  Future<Map<String, dynamic>> getKanjiReadingStats() async {
    await KanjiReadingDictionary.instance.splitter();
    return {
      'version': KanjiReadingDictionary.instance.installedVersion,
      'size': KanjiReadingDictionary.instance.installedSizeBytes ?? 0,
    };
  }

  /// Re-extracts the bundled dictionary from the cache screen, replacing the
  /// extracted copy, and re-renders with the reloaded splitter.
  Future<void> reloadKanjiReadingDictionary() async {
    await KanjiReadingDictionary.instance.reloadFromBundle();
    _kanjiReadingSplitter = null;
    if (_settings.kanjiReadingSplitEnabled.current) {
      _loadKanjiReadingSplitter();
    }
    if (!_disposed) notifyListeners();
  }

  /// Downloads the latest KANJIDIC2 from EDRDG, converts it on-device, and
  /// installs it from the cache screen. Returns the installed version, or null
  /// on failure (the previous copy is kept). Re-renders on success.
  Future<String?> downloadKanjiReadingDictionary() async {
    final version = await KanjiReadingDictionary.instance.downloadFromEdrdg();
    if (version == null) return null;
    _kanjiReadingSplitter = null;
    if (_settings.kanjiReadingSplitEnabled.current) {
      _loadKanjiReadingSplitter();
    }
    if (!_disposed) notifyListeners();
    return version;
  }

  /// Deletes the extracted dictionary from the cache screen. It is re-extracted
  /// from the bundle on next use, so splitting keeps working.
  Future<void> clearKanjiReadingDictionary() async {
    await KanjiReadingDictionary.instance.deleteExtracted();
    _kanjiReadingSplitter = null;
    if (!_disposed) notifyListeners();
  }

  void setZhConversionTarget(String target) {
    _setSettingValue(
      currentSetting: _settings.zhConversionTarget,
      value: target,
      assign: (value) => _settings.zhConversionTarget = value,
      persist: _settingsService.setZhConversionTarget,
    );
  }

  void setZhConversionIgnoredLanguages(List<String> languages) {
    _setSettingValue(
      currentSetting: _settings.zhConversionIgnoredLanguages,
      value: languages,
      assign: (value) => _settings.zhConversionIgnoredLanguages = value,
      persist: _settingsService.setZhConversionIgnoredLanguages,
      equals: listEquals,
    );
  }

  void setScrollAutoResumeDelay(int seconds) {
    _setSettingValue(
      currentSetting: _settings.scrollAutoResumeDelay,
      value: seconds,
      assign: (value) => _settings.scrollAutoResumeDelay = value,
      persist: _settingsService.setScrollAutoResumeDelay,
    );
  }

  void setBlurEnabled(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.blurEnabled,
      value: enabled,
      assign: (value) => _settings.blurEnabled = value,
      persist: _settingsService.setBlurEnabled,
    );
  }

  void setRichSyncEnabled(bool enabled) {
    final changed = _setSettingValue(
      currentSetting: _settings.richSyncEnabled,
      value: enabled,
      assign: (value) => _settings.richSyncEnabled = value,
      persist: _settingsService.setRichSyncEnabled,
    );
    if (!changed) return;

    if (_currentMetadata != null) {
      _fetchLyrics(_currentMetadata!);
    }
  }

  void setTrimMetadataProviders(List<LyricProviderType> providers) {
    _setSettingValue(
      currentSetting: _settings.trimMetadataProviders,
      value: providers,
      assign: (value) => _settings.trimMetadataProviders = value,
      persist: _settingsService.setTrimMetadataProviders,
      equals: listEquals,
    );
  }

  bool shouldTrimMetadata(LyricProviderType provider) {
    return _settings.trimMetadataProviders.current.contains(provider);
  }

  void setFontSize(double size) {
    _setSettingValue(
      currentSetting: _settings.fontSize,
      value: size,
      assign: (value) => _settings.fontSize = value,
      persist: _settingsService.setFontSize,
    );
  }

  void setInactiveScale(double scale) {
    _setSettingValue(
      currentSetting: _settings.inactiveScale,
      value: scale,
      assign: (value) => _settings.inactiveScale = value,
      persist: _settingsService.setInactiveScale,
    );
  }

  void setTranslationTargetLanguages(List<String> languages) {
    final changed = _setSettingValue(
      currentSetting: _settings.translationTargetLanguages,
      value: languages,
      assign: (value) => _settings.translationTargetLanguages = value,
      persist: _settingsService.setTranslationTargetLanguages,
      equals: listEquals,
    );
    if (!changed) return;

    _invalidateTranslationRequests();
    if (_currentMetadata != null && _lyricsResult.lyrics.isNotEmpty) {
      unawaited(_fetchTranslationsForCurrentTrack(_currentMetadata!));
    }
  }

  void setTranslationIgnoredLanguages(List<String> languages) {
    final changed = _setSettingValue(
      currentSetting: _settings.translationIgnoredLanguages,
      value: languages,
      assign: (value) => _settings.translationIgnoredLanguages = value,
      persist: _settingsService.setTranslationIgnoredLanguages,
      equals: listEquals,
    );
    if (!changed) return;

    _invalidateTranslationRequests();
    if (_currentMetadata != null && _lyricsResult.lyrics.isNotEmpty) {
      unawaited(_fetchTranslationsForCurrentTrack(_currentMetadata!));
    }
  }

  void setTranslationBias(int bias) {
    _setSettingValue(
      currentSetting: _settings.translationBias,
      value: bias,
      assign: (value) => _settings.translationBias = value,
      persist: _settingsService.setTranslationBias,
    );
  }

  void setTranslationAlignmentThreshold(int threshold) {
    final changed = _setSettingValue(
      currentSetting: _settings.translationAlignmentThreshold,
      value: threshold,
      assign: (value) => _settings.translationAlignmentThreshold = value,
      persist: _settingsService.setTranslationAlignmentThreshold,
    );
    if (!changed) return;

    // Changing the threshold requires realigning lyrics
    _display.invalidateAlignment();
    notifyListeners();
  }

  void setTranslationCoverageThreshold(int threshold) {
    _setSettingValue(
      currentSetting: _settings.translationCoverageThreshold,
      value: threshold,
      assign: (value) => _settings.translationCoverageThreshold = value,
      persist: _settingsService.setTranslationCoverageThreshold,
    );
  }

  void setTranslationEnabled(bool enabled) {
    if (_settings.translationEnabled.current == enabled) return;
    final wasEnabled = _settings.translationEnabled.current;
    _settings.translationEnabled = Setting(
      current: enabled,
      defaultValue: _settings.translationEnabled.defaultValue,
      changed: enabled != _settings.translationEnabled.defaultValue,
    );
    _settingsService.setTranslationEnabled(enabled);
    if (!enabled) {
      _invalidateTranslationRequests();
      notifyListeners();
      return;
    }
    notifyListeners();

    if (!wasEnabled &&
        _currentMetadata != null &&
        _lyricsResult.lyrics.isNotEmpty &&
        !_translationMatchesCurrentLyricsProvider(_translationResult)) {
      unawaited(_fetchTranslationsForCurrentTrack(_currentMetadata!));
    }
  }

  void setTranslationHighlightOnly(bool highlightOnly) {
    _setSettingValue(
      currentSetting: _settings.translationHighlightOnly,
      value: highlightOnly,
      assign: (value) => _settings.translationHighlightOnly = value,
      persist: _settingsService.setTranslationHighlightOnly,
    );
  }

  void setLlmApiEndpoint(String endpoint) {
    _setSettingValue(
      currentSetting: _settings.llmApiEndpoint,
      value: endpoint,
      assign: (value) => _settings.llmApiEndpoint = value,
      persist: _settingsService.setLlmApiEndpoint,
    );
  }

  Future<void> setLlmApiKey(String apiKey) async {
    final previous = _settings.llmApiKey;
    if (previous.current == apiKey && _secretStoreFailure == null) return;
    _settings.llmApiKey = Setting(
      current: apiKey,
      defaultValue: previous.defaultValue,
      changed: apiKey != previous.defaultValue,
    );
    notifyListeners();
    try {
      await _settingsService.setLlmApiKey(apiKey);
      if (_secretStoreFailure != null) {
        _secretStoreFailure = null;
        notifyListeners();
      }
    } on SecretStoreException catch (error) {
      _settings.llmApiKey = previous;
      _secretStoreFailure = error.failure;
      notifyListeners();
    }
  }

  void setLlmModel(String model) {
    _setSettingValue(
      currentSetting: _settings.llmModel,
      value: model,
      assign: (value) => _settings.llmModel = value,
      persist: _settingsService.setLlmModel,
    );
  }

  void setLlmReasoningEffort(String effort) {
    _setSettingValue(
      currentSetting: _settings.llmReasoningEffort,
      value: effort,
      assign: (value) => _settings.llmReasoningEffort = value,
      persist: _settingsService.setLlmReasoningEffort,
    );
  }

  void setLlmTimeToFirstTokenSeconds(int seconds) {
    _setSettingValue(
      currentSetting: _settings.llmTimeToFirstTokenSeconds,
      value: seconds,
      assign: (value) => _settings.llmTimeToFirstTokenSeconds = value,
      persist: _settingsService.setLlmTimeToFirstTokenSeconds,
    );
  }

  void setLlmMinTokensPerSecond(double tokensPerSecond) {
    _setSettingValue(
      currentSetting: _settings.llmMinTokensPerSecond,
      value: tokensPerSecond,
      assign: (value) => _settings.llmMinTokensPerSecond = value,
      persist: _settingsService.setLlmMinTokensPerSecond,
    );
  }

  void setKeepScreenOn(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.keepScreenOn,
      value: enabled,
      assign: (value) => _settings.keepScreenOn = value,
      persist: _settingsService.setKeepScreenOn,
    );
  }

  void setBackgroundMotionEnabled(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.backgroundMotionEnabled,
      value: enabled,
      assign: (value) => _settings.backgroundMotionEnabled = value,
      persist: _settingsService.setBackgroundMotionEnabled,
    );
  }

  void setExperimentalRichInlineFontSizeGlitching(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.experimentalRichInlineFontSizeGlitching,
      value: enabled,
      assign: (value) =>
          _settings.experimentalRichInlineFontSizeGlitching = value,
      persist: _settingsService.setExperimentalRichInlineFontSizeGlitching,
    );
  }

  void setExperimentalAnnotationFontSizeGlitching(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.experimentalAnnotationFontSizeGlitching,
      value: enabled,
      assign: (value) =>
          _settings.experimentalAnnotationFontSizeGlitching = value,
      persist: _settingsService.setExperimentalAnnotationFontSizeGlitching,
    );
  }

  void setReduceMotion(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.reduceMotion,
      value: enabled,
      assign: (value) => _settings.reduceMotion = value,
      persist: _settingsService.setReduceMotion,
    );
  }

  void setExperimentalStripTimestampsBeforeRender(bool enabled) {
    final currentSetting = _settings.experimentalStripTimestampsBeforeRender;
    if (currentSetting.current == enabled) return;
    _settings.experimentalStripTimestampsBeforeRender = Setting(
      current: enabled,
      defaultValue: currentSetting.defaultValue,
      changed: enabled != currentSetting.defaultValue,
    );
    // Freeze or restore the line index before listeners rebuild, so the
    // unsynced path does not see a stale highlighted row.
    _updateCurrentIndex();
    unawaited(
      _settingsService.setExperimentalStripTimestampsBeforeRender(enabled),
    );
    notifyListeners();
  }

  void setTrayEnabled(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.trayEnabled,
      value: enabled,
      assign: (value) => _settings.trayEnabled = value,
      persist: _settingsService.setTrayEnabled,
    );
  }

  void setHideToTrayOnClose(bool enabled) {
    _setSettingValue(
      currentSetting: _settings.hideToTrayOnClose,
      value: enabled,
      assign: (value) => _settings.hideToTrayOnClose = value,
      persist: _settingsService.setHideToTrayOnClose,
    );
  }

  void setLyricsStreamPath(String value) {
    _setSettingValue(
      currentSetting: _settings.lyricsStreamPath,
      value: value,
      assign: (v) => _settings.lyricsStreamPath = v,
      persist: _settingsService.setLyricsStreamPath,
    );
  }

  void setTranslationStreamPath(String value) {
    _setSettingValue(
      currentSetting: _settings.translationStreamPath,
      value: value,
      assign: (v) => _settings.translationStreamPath = v,
      persist: _settingsService.setTranslationStreamPath,
    );
  }

  void setArtworkMinSize(int size) {
    _setSettingValue(
      currentSetting: _settings.artworkMinSize,
      value: size,
      assign: (v) => _settings.artworkMinSize = v,
      persist: _settingsService.setArtworkMinSize,
    );
  }

  void setGlobalOffset(Duration offset) {
    final ms = offset.inMilliseconds;
    final changed = _setSettingValue(
      currentSetting: _settings.globalOffsetMs,
      value: ms,
      assign: (value) => _settings.globalOffsetMs = value,
      persist: _settingsService.setGlobalOffset,
    );
    if (!changed) return;

    _updateCurrentIndex();
    notifyListeners();
  }

  void setTrackOffset(Duration offset) {
    final setting = _trackOffsetSetting;
    final offsetMs = offset.inMilliseconds;
    if (setting == null || offsetMs == _trackOffset.inMilliseconds) return;

    _trackOffset = Duration(milliseconds: offsetMs);
    // Serialize rapid nudges and resets so storage sees them in order.
    _trackOffsetWrite = _trackOffsetWrite.then((_) async {
      try {
        await _settingsService.writeSetting(setting, offsetMs);
      } catch (error) {
        AppLogger.debug('[LyricsProvider] Could not save track offset: $error');
      }
    });
    _updateCurrentIndex(resync: true);
    notifyListeners();
  }

  void adjustTrackOffset(Duration delta) {
    setTrackOffset(_trackOffset + delta);
  }

  Future<void> playPause() async {
    // Optimistic toggle
    _isPlaying = !_isPlaying;
    _playbackToggleLockedUntil = DateTime.now().add(const Duration(seconds: 1));
    notifyListeners();

    try {
      await mediaService.controller.playPause();
    } catch (e) {
      // Revert on error
      _isPlaying = !_isPlaying;
      _playbackToggleLockedUntil = null;
      notifyListeners();
    }
  }

  Future<void> nextTrack() async {
    await mediaService.controller.nextTrack();
  }

  Future<void> previousTrack() async {
    await mediaService.controller.previousTrack();
  }

  Future<void> seek(Duration position) async {
    // Optimistic update. Fire the resync explicitly rather than relying on
    // _setCurrentPosition, which bails out when the position is unchanged: a
    // double-tap to replay the current line seeks to a spot that may equal the
    // current position, and the animation must still restart.
    _setCurrentPosition(position, forceResync: true);
    _fireResync(position);
    _updateCurrentIndex();
    notifyListeners();

    await mediaService.controller.seek(position);
  }

  void _onMediaChanged() {
    if (Platform.isAndroid) {
      checkAndroidPermission();
    }
    _syncWithMediaService();
  }

  Future<void> checkAndroidPermission() async {
    final service = mediaService;
    if (service is AndroidMediaService) {
      final granted = await service.checkPermission();
      if (_androidPermissionGranted != granted) {
        _androidPermissionGranted = granted;
        notifyListeners();
      }
    }
  }

  Future<void> clearCurrentTrackCache() async {
    if (_currentMetadata != null) {
      await _cacheService.clearTrackCache(
        _currentMetadata!.title,
        _currentMetadata!.artist,
        _currentMetadata!.album,
        _currentMetadata!.duration.inSeconds,
      );
      await _clearTranslationCacheForCurrentTrack(_currentMetadata!);
      if (_currentMetadata != null) {
        // Force the fetching logic to re-search for artwork by resetting to 'fallback'.
        final systemMetadata = mediaService.metadata;
        if (systemMetadata?.artUrl == '' ||
            systemMetadata?.artUrl == 'fallback') {
          _currentMetadata = _currentMetadata!.copyWith(artUrl: 'fallback');
        }
        await _fetchLyrics(_currentMetadata!);
      }
    }
  }

  Future<void> clearAllCache() async {
    await _cacheService.clearAllCache();
    if (_currentMetadata != null) {
      await _fetchLyrics(_currentMetadata!);
    }
  }

  Future<Map<String, dynamic>> getCacheStats() async {
    return await _cacheService.getCacheStats();
  }

  void _syncWithMediaService() {
    final metadata = mediaService.metadata;
    final isPlaying = mediaService.status.isPlaying;
    final position = mediaService.status.position;
    final controlAbility = mediaService.controlAbility;

    bool metadataChanged = false;

    MediaMetadata? processedMetadata = metadata;
    if (metadata != null &&
        metadata.artUrl == 'fallback' &&
        _currentMetadata != null &&
        _currentMetadata!.artUrl != 'fallback' &&
        _currentMetadata!.isSameTrack(metadata)) {
      processedMetadata = metadata.copyWith(artUrl: _currentMetadata!.artUrl);
    }

    final trackChanged = processedMetadata == null
        ? _currentMetadata != null
        : !processedMetadata.isSameTrack(_currentMetadata);
    final durationBecameValid =
        processedMetadata != null &&
        _currentMetadata != null &&
        _currentMetadata!.duration.inSeconds == 0 &&
        processedMetadata.duration.inSeconds > 0;

    if (trackChanged || durationBecameValid) {
      _currentMetadata = processedMetadata;
      metadataChanged = true;

      // Cancel any pending candidate pause for the old track.
      _candidatePauseCompleter?.complete(false);
      _candidatePauseCompleter = null;
      _isPausedForCandidates = false;
      _candidateSheetOpenedEarly = false;
      _candidates = [];
      _resetSkippedSources();
      _clearReadingState();
      _invalidateLyricsRequests();
      _invalidateTranslationRequests();

      if (_currentMetadata != null) {
        if (_currentMetadata!.duration.inSeconds > 0) {
          _fetchLyrics(_currentMetadata!);
        } else {
          _isLoading = false;
          _setLyricsResult(LyricsResult.empty());
          notifyListeners();
        }
      } else {
        _isLoading = false;
        _setLyricsResult(LyricsResult.empty());
        notifyListeners();
      }
    } else if (processedMetadata != _currentMetadata) {
      _currentMetadata = processedMetadata;
      metadataChanged = true;
    }

    final playbackChanged = _isPlaying != isPlaying;
    final capabilitiesChanged = _controlAbility != controlAbility;

    final now = DateTime.now();
    if (_playbackToggleLockedUntil == null ||
        now.isAfter(_playbackToggleLockedUntil!)) {
      _isPlaying = isPlaying;
      _playbackToggleLockedUntil = null;
    } else if (_isPlaying == isPlaying) {
      _playbackToggleLockedUntil = null;
    }

    _setCurrentPosition(position);
    _controlAbility = controlAbility;
    final indexChanged = _updateCurrentIndex();

    if (metadataChanged ||
        playbackChanged ||
        capabilitiesChanged ||
        indexChanged) {
      notifyListeners();
    }
  }

  void requestAndroidPermission() {
    final service = mediaService;
    if (service is AndroidMediaService) {
      service.openSettings();
    }
  }

  Future<void> _clearTranslationCacheForCurrentTrack(
    MediaMetadata metadata,
  ) async {
    await Future.wait(
      [
        ..._settings.translationTargetLanguages.current,
        LyricsCacheService.manualTranslationSkipLanguage,
      ].map(
        (lang) => _cacheService.clearTranslationCache(
          _cacheService.generateTranslationCacheId(
            metadata.title,
            metadata.artist,
            lang,
          ),
        ),
      ),
    );
  }

  void _applyReadingFromResult(LyricsResult result) {
    final reading = result.reading;
    if (reading == null || reading.isEmpty) return;

    _readingResult = reading;
    _readingCandidates = appendReadingCandidateIfNeeded(
      _readingCandidates,
      reading,
    );

    if (!_settings.cacheEnabled.current) return;
    final metadata = _currentMetadata;
    if (metadata == null) return;
    final cacheId = _cacheService.generateCacheId(
      metadata.title,
      metadata.artist,
      metadata.album,
      metadata.duration.inSeconds,
      isRichSync: result.isRichSync,
    );
    unawaited(
      _cacheService.cacheReading(
        cacheId,
        reading,
        source: result.source,
        sourceProvider: result.sourceProvider?.name,
      ),
    );
    for (final candidate in _readingCandidates) {
      unawaited(
        _cacheService.cacheReadingCandidate(
          cacheId,
          candidate,
          source: result.source,
          sourceProvider: result.sourceProvider?.name,
        ),
      );
    }
  }

  /// Switches the reading track used for kanji annotation and persists the
  /// choice, mirroring [selectTranslationCandidate].
  Future<void> selectReadingCandidate(LyricsReading reading) async {
    final metadata = _currentMetadata;
    if (metadata == null) return;
    if (identical(_readingResult, reading)) return;

    _readingResult = reading;
    notifyListeners();

    if (!_settings.cacheEnabled.current) return;
    final cacheId = _cacheService.generateCacheId(
      metadata.title,
      metadata.artist,
      metadata.album,
      metadata.duration.inSeconds,
      isRichSync: _lyricsResult.isRichSync,
    );
    await _cacheService.cacheReading(
      cacheId,
      reading,
      source: _lyricsResult.source,
      sourceProvider: _lyricsResult.sourceProvider?.name,
    );
  }

  Future<void> markCurrentTranslationAsSkipped() async {
    final metadata = _currentMetadata;
    if (metadata == null) return;
    if (!_settings.translationEnabled.current) return;

    _invalidateTranslationRequests();
    final skipped = LyricsResult(
      lyrics: const [],
      source: 'SKIPPED',
      translation: false,
      language: LyricsCacheService.manualTranslationSkipLanguage,
      translationProvider: LyricsCacheService.manualTranslationSkipProvider,
      sourceProvider: _lyricsResult.sourceProvider,
    );
    _translationResult = skipped;
    _display.invalidateAlignment();
    notifyListeners();

    if (_settings.cacheEnabled.current) {
      final cacheId = _cacheService.generateTranslationCacheId(
        metadata.title,
        metadata.artist,
        LyricsCacheService.manualTranslationSkipLanguage,
      );
      await _cacheService.cacheTranslation(cacheId, skipped);
    }
  }

  Future<void> markCurrentTrackAsPureMusic() async {
    final metadata = _currentMetadata;
    if (metadata == null) return;

    _candidatePauseCompleter?.complete(false);
    _candidatePauseCompleter = null;
    _isPausedForCandidates = false;
    _invalidateLyricsRequests();
    _invalidateTranslationRequests();
    _isFetching = false;
    _isLoading = false;

    final result = LyricsResult(
      lyrics: const [],
      source: LyricsCacheService.manualPureMusicSource,
      isSynced: false,
      isPureMusic: true,
    );
    _setLyricsResult(result);
    _appendCandidateIfNeeded(result);
    _updateCurrentIndex();
    notifyListeners();

    if (_settings.cacheEnabled.current) {
      await _cacheService.cacheLyrics(
        metadata.title,
        metadata.artist,
        metadata.album,
        metadata.duration.inSeconds,
        result,
      );
    }
  }

  /// Called when the user opens the candidates sheet.
  /// If the stream is already paused, completes the Completer to resume.
  /// If the stream hasn't reached the pause point yet, sets a flag so it
  /// skips the wait when it eventually does.
  void setCandidateSheetOpen(bool isOpen) {
    _isCandidateSheetOpen = isOpen;
    if (isOpen) {
      _resumePausedCandidateFetch();
    }
  }

  void resumeCandidateFetch() {
    if (_resumePausedCandidateFetch()) {
      return;
    }

    if (!_isPausedForCandidates && _candidatePauseCompleter == null) {
      // Sheet opened before the stream reached the pause point.
      _candidateSheetOpenedEarly = true;
    }
  }

  bool _resumePausedCandidateFetch() {
    if (_isPausedForCandidates && _candidatePauseCompleter != null) {
      // Already paused — wake it up.
      _isPausedForCandidates = false;
      _candidatePauseCompleter!.complete(true);
      _candidatePauseCompleter = null;
      notifyListeners();
      return true;
    }

    return false;
  }

  /// Replaces the current lyrics display with [candidate] and persists it to
  /// the Isar cache so subsequent loads use this selection.
  Future<void> selectCandidate(LyricsResult candidate) async {
    final metadata = _currentMetadata;
    if (metadata == null || candidate.isFailure) return;

    // Cancel any ongoing candidate fetch for this track.
    _candidatePauseCompleter?.complete(false);
    _candidatePauseCompleter = null;
    _isPausedForCandidates = false;
    _invalidateLyricsRequests();
    final requestVersion = _lyricsRequestVersion;

    final result = _prepareLyricsResultForDisplay(candidate);
    final savedOffset = await _loadTrackOffset(metadata, result);
    if (!_canAcceptLyricsResult(metadata, requestVersion)) return;

    _isFetching = false;
    _isLoading = false;
    final invalidatedTranslationTargets = _invalidatedTranslationTargetsFor(
      result,
    );

    final offsetChanged = _setLyricsResult(result, savedOffset: savedOffset);
    _translationRequestVersion++;
    // A streamed preview belongs to the previous lyrics; it must not stay on
    // screen as this candidate's translation.
    _dropPartialTranslation();
    _display.invalidateAlignment();
    _updateCurrentIndex(resync: offsetChanged);
    notifyListeners();

    if (_settings.cacheEnabled.current) {
      await _cacheService.cacheLyrics(
        metadata.title,
        metadata.artist,
        metadata.album,
        metadata.duration.inSeconds,
        candidate, // store the raw (un-trimmed) result so re-loads are consistent
      );
      AppLogger.debug(
        '[LyricsProvider] Candidate from ${candidate.source} saved to cache.',
      );
    }

    if (_canAcceptLyricsResult(metadata, requestVersion) &&
        _settings.translationEnabled.current &&
        result.lyrics.isNotEmpty &&
        invalidatedTranslationTargets.isNotEmpty) {
      unawaited(
        _fetchTranslationsForCurrentTrack(
          metadata,
          clearTranslationState: false,
          skipCacheLookup: true,
          refetchTargets: invalidatedTranslationTargets,
        ),
      );
    }
  }

  /// Merges word-level timing from [richSource] into [syncedTarget], producing
  /// a new rich-synced result that is applied and cached immediately.
  Future<void> richifyCandidate({
    required LyricsResult syncedTarget,
    required LyricsResult richSource,
  }) async {
    if (_currentMetadata == null) return;

    final richified = RichifyHelper.apply(
      syncedTarget: syncedTarget,
      richSource: richSource,
    );

    // Add to the candidate list so it shows up (and is marked active) in the
    // sheet after the user returns to it.
    _appendCandidateIfNeeded(richified);

    // Reuse selectCandidate so trimming + silence prepending is consistent.
    await selectCandidate(richified);
  }

  /// Replaces the current translation with [candidate] and persists it to the
  /// Isar cache so subsequent loads use this selection.
  Future<void> selectTranslationCandidate(LyricsResult candidate) async {
    if (_currentMetadata == null || candidate.isFailure) return;
    final taggedCandidate = candidate.copyWith(
      sourceProvider: _lyricsResult.sourceProvider,
    );
    _translationRequestVersion++;
    _dropPartialTranslation();
    _translationResult = taggedCandidate;
    _display.invalidateAlignment(); // Invalidate alignment cache.
    _updateCurrentIndex();
    notifyListeners();

    if (_settings.cacheEnabled.current && taggedCandidate.language != null) {
      final targetLanguage = taggedCandidate.language!;
      final cacheId = _cacheService.generateTranslationCacheId(
        _currentMetadata!.title,
        _currentMetadata!.artist,
        targetLanguage,
      );
      await _cacheService.cacheTranslation(cacheId, taggedCandidate);
      AppLogger.debug(
        '[LyricsProvider] Translation candidate from ${candidate.translationProvider} saved to cache.',
      );
    }
  }

  /// Manually re-fires the lyrics fetch logic without resetting the album art.
  Future<void> refetchLyrics() async {
    final metadata = _currentMetadata;
    if (metadata != null) {
      await _cacheService.clearTrackCache(
        metadata.title,
        metadata.artist,
        metadata.album,
        metadata.duration.inSeconds,
      );
      await _fetchLyrics(metadata);
    }
  }

  /// Manually re-fires the translation fetch logic to refresh translations.
  Future<void> refetchTranslations() async {
    final metadata = _currentMetadata;
    if (metadata == null) return;
    if (!_settings.translationEnabled.current) return;
    if (_lyricsResult.lyrics.isEmpty) return;
    await _fetchTranslationsForCurrentTrack(
      metadata,
      showLoadingState: true,
      clearCachedTranslations: true,
    );
  }

  /// Re-evaluates the current and approaching rows, then arms a timer for the
  /// next boundary so a row switches on time instead of at the next ~250ms
  /// position poll.
  bool _updateCurrentIndex({bool resync = false}) {
    final changed = _updateIndices(resync: resync);
    _armLineBoundaryTimer();
    return changed;
  }

  bool _updateIndices({bool resync = false}) {
    final previousIndex = _focusIndex;
    final previousApproaching = _approachingIndex;
    // Unsynced lines share one timestamp, so a search would pin the index on
    // the last row and notify on the first position tick. Progressive scroll
    // follows currentPositionNotifier and must not rebuild the list. The
    // experimental strip flag uses that path without mutating stored lyrics.
    if (!_hasTimedLines) {
      _focusIndex = -1;
      _approachingIndex = -1;
      _updateActiveLines(null);
      return previousIndex != _focusIndex ||
          previousApproaching != _approachingIndex;
    }

    final adjustedPosition = _adjustedPosition;
    var matchedIndex = -1;
    if (adjustedPosition >= _lyricsResult.lyrics[0].startTime) {
      int low = 0;
      int high = _lyricsResult.lyrics.length - 1;
      while (low <= high) {
        final mid = low + ((high - low) >> 1);
        if (_lyricsResult.lyrics[mid].startTime <= adjustedPosition) {
          matchedIndex = mid;
          low = mid + 1;
        } else {
          high = mid - 1;
        }
      }
    }

    _focusIndex = matchedIndex;
    _updateActiveLines(adjustedPosition);
    final until = _untilNextLine(adjustedPosition);
    _approachingIndex = until != null && until <= _lineLeadIn
        ? _focusIndex + 1
        : -1;
    final indexChanged = previousIndex != _focusIndex;
    if (indexChanged || resync) {
      _fireResync(_currentPosition);
    }
    return indexChanged || previousApproaching != _approachingIndex;
  }

  /// Recomputes [activeLines] for [adjustedPosition], or clears it when there
  /// is no timed line to show.
  ///
  /// The focus search already found the last row that has started. Only rows
  /// still sounding at that row's start can possibly be active now.
  void _updateActiveLines(Duration? adjustedPosition) {
    if (adjustedPosition == null || _focusIndex < 0) {
      _activeLines.update(const <int>{});
      return;
    }
    final windows = _activeWindows();
    final first = windows.firstAtStart[_focusIndex];
    if (first == _focusIndex &&
        _activeLines.value.length == 1 &&
        _activeLines.contains(_focusIndex)) {
      return;
    }
    final active = <int>{};
    for (var i = first; i <= _focusIndex; i++) {
      final end = windows.ends[i];
      if (end == null || adjustedPosition < end) active.add(i);
    }
    _activeLines.update(active);
  }

  /// When each line stops being lit, indexed like [_lyricsResult.lyrics].
  ///
  /// A row is lit from its start until the later of its own end and the next
  /// line's start, so both halves of the model hold:
  ///
  /// - Overlapping lines (`end > next start`) each stay lit for their own
  ///   duration, so a duet answer and the line it answers are lit together.
  /// - Non-overlapping lines (`end <= next start`) behave as before: the row
  ///   stays lit through the gap until the next line starts, so a line never
  ///   goes dark mid-track.
  ///
  /// [Lyric.effectiveEndTime] is used, so a background vocal that outlasts its
  /// main line keeps the row lit. A missing or unusable end (zero length, end
  /// before start) falls back to the next start. Lines sharing a start are lit
  /// together, so an equal start is skipped rather than closing the window at
  /// once.
  ///
  /// The last row has no next start to hand over to, so it is lit from its
  /// start until the track or the lyrics change, whatever its own end says.
  /// That is how it rendered before the active set existed; closing it at its
  /// own end would dim the row the list is still scrolled to during the outro.
  ///
  /// The result is memoized on the lyrics list identity: this runs on every
  /// position tick and on every boundary-timer arm, and the times only change
  /// with the lyrics result.
  _ActiveWindows _activeWindows() {
    final lines = _lyricsResult.lyrics;
    final cached = _activeWindowsCache;
    if (cached != null && identical(cached.source, lines)) {
      return cached;
    }
    final ends = List<Duration?>.filled(lines.length, null);
    final lastIndex = lines.length - 1;
    Duration? nextStart;
    for (var i = lastIndex; i >= 0; i--) {
      final line = lines[i];
      // No next start for the last row, and nothing after it to close it: its
      // own end is deliberately not used, so `end` stays null and the row is
      // lit until the lyrics change.
      var end = nextStart;
      final ownEnd = line.effectiveEndTime;
      if (i != lastIndex && ownEnd != null && ownEnd > line.startTime) {
        if (end == null || ownEnd > end) end = ownEnd;
      }
      ends[i] = end;
      if (i > 0 && line.startTime > lines[i - 1].startTime) {
        nextStart = line.startTime;
      }
    }

    // Starts are sorted, so once a whole prefix has ended it can be skipped
    // for every later focus. A long duet part can outlive many shorter rows.
    // Store the bound per focus so backwards seeks use the same lookup.
    final firstAtStart = List<int>.filled(lines.length, 0);
    var first = 0;
    for (var i = 1; i < lines.length; i++) {
      final start = lines[i].startTime;
      while (first < i) {
        final end = ends[first];
        if (end == null || end > start) break;
        first++;
      }
      firstAtStart[i] = first;
    }
    return _activeWindowsCache = (
      source: lines,
      ends: ends,
      firstAtStart: firstAtStart,
    );
  }

  bool get _hasTimedLines =>
      _lyricsResult.lyrics.isNotEmpty &&
      _lyricsResult.isSynced &&
      !_settings.experimentalStripTimestampsBeforeRender.current;

  Duration get _adjustedPosition =>
      _currentPosition + globalOffset + _trackOffset;

  Duration get _lineLeadIn =>
      Duration(milliseconds: _settings.lineLeadInMs.current);

  /// Time until the row after the current one starts, or null when there is
  /// none.
  Duration? _untilNextLine(Duration adjustedPosition) {
    final next = _focusIndex + 1;
    if (next >= _lyricsResult.lyrics.length) return null;
    final until = _lyricsResult.lyrics[next].startTime - adjustedPosition;
    return until > Duration.zero ? until : null;
  }

  void _armLineBoundaryTimer() {
    _lineBoundaryTimer?.cancel();
    _lineBoundaryTimer = null;
    if (_disposed || !_isPlaying || !_hasTimedLines) return;
    final adjustedPosition = _adjustedPosition;
    Duration? wait;

    void consider(Duration candidate) {
      if (candidate <= Duration.zero) return;
      final current = wait;
      if (current == null || candidate < current) wait = candidate;
    }

    // The earlier of: the next row starting to approach, or it starting.
    final until = _untilNextLine(adjustedPosition);
    if (until != null) {
      final approachIn = until - _lineLeadIn;
      consider(approachIn > Duration.zero ? approachIn : until);
    }
    // An active row's own end, so a row that overlaps the next one drops its
    // highlight on time instead of at the following position poll.
    final ends = _activeWindows().ends;
    for (final index in _activeLines.value) {
      if (index < 0 || index >= ends.length) continue;
      final end = ends[index];
      if (end == null) continue;
      consider(end - adjustedPosition);
    }

    final next = wait;
    if (next == null) return;
    _lineBoundaryTimer = Timer(next, () {
      _lineBoundaryTimer = null;
      if (_disposed || !_isPlaying) return;
      // Extrapolate like the platform tickers do: last position plus the wall
      // time since it arrived. This never runs ahead of the next real poll.
      _setCurrentPosition(_currentPosition + _positionClock.elapsed);
      _extrapolatedTo = _currentPosition;
      if (_updateCurrentIndex()) notifyListeners();
    });
  }

  void _setCurrentPosition(Duration position, {bool forceResync = false}) {
    if (_currentPosition == position) return;
    final ahead = _extrapolatedTo;
    _extrapolatedTo = null;
    if (ahead != null && !forceResync) {
      // An event carrying the last polled position, sent before the poll has
      // caught up with the extrapolated one, is stale rather than a seek
      // back: keep the position instead of jumping back and resyncing.
      final behind = ahead - position;
      if (behind > Duration.zero && behind <= _extrapolationSlack) {
        _extrapolatedTo = ahead;
        return;
      }
    }
    _positionClock.reset();
    final previousPosition = _currentPosition;
    _currentPosition = position;
    currentPositionNotifier.value = position;

    final delta = position - previousPosition;
    if (forceResync ||
        delta < Duration.zero ||
        delta > _positionResyncThreshold) {
      _fireResync(position);
    }
  }

  bool _disposed = false;

  void _notify() => notifyListeners();

  bool get cacheDatabasePromptPending =>
      LyricsCacheService.promptPending && !LyricsCacheService.rebuildDeclined;

  String? get cacheDatabaseError => LyricsCacheService.openError?.toString();

  Future<void> rebuildCacheDatabase() => LyricsCacheService.rebuild();

  void dismissCacheDatabasePrompt() {
    LyricsCacheService.declineRebuild();
  }

  void _onCacheDatabaseChanged() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _lineBoundaryTimer?.cancel();
    _lyricsScope?.cancel();
    _translationScope?.cancel();
    for (final scope in _manualFetchScopes.values) {
      scope.cancel();
    }
    LyricsCacheService.removeListener(_onCacheDatabaseChanged);
    _permissionTimer?.cancel();
    mediaService.removeListener(_onMediaChanged);
    mediaService.stopPolling();
    mediaService.dispose();
    currentPositionNotifier.dispose();
    positionResyncNotifier.dispose();
    resyncGenerationNotifier.dispose();
    artworkUrlsNotifier.dispose();
    _activeLines.dispose();
    super.dispose();
  }
}
