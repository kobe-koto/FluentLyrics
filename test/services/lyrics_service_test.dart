import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/models/lyric_provider_type.dart';
import 'package:fluent_lyrics/models/setting.dart';
import 'package:fluent_lyrics/services/lyrics_request_scope.dart';
import 'package:fluent_lyrics/services/lyrics_service.dart';
import 'package:fluent_lyrics/services/lyrics_source_registry.dart';
import 'package:fluent_lyrics/services/providers/lyrics_cache_service.dart';
import 'package:fluent_lyrics/services/settings_service.dart';
import 'package:fluent_lyrics/services/winner_selector.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSettingsService extends SettingsService {
  _FakeSettingsService({
    this.cacheEnabled = false,
    this.targetLanguages = const ['zht'],
    this.priority = const [
      LyricProviderType.musixmatch,
      LyricProviderType.netease,
    ],
    this.translationAlignmentThreshold = 80,
    this.translationCoverageThreshold = 80,
  });

  final bool cacheEnabled;
  final List<String> targetLanguages;
  final List<LyricProviderType> priority;
  final int translationAlignmentThreshold;
  final int translationCoverageThreshold;

  @override
  Future<Setting<bool>> getCacheEnabled() async {
    return Setting(
      current: cacheEnabled,
      defaultValue: cacheEnabled,
      changed: false,
    );
  }

  @override
  Future<Setting<bool>> getTranslationEnabled() async {
    return const Setting(current: false, defaultValue: false, changed: false);
  }

  @override
  Future<Setting<List<String>>> getTranslationTargetLanguages() async {
    return Setting(
      current: targetLanguages,
      defaultValue: targetLanguages,
      changed: false,
    );
  }

  @override
  Future<Setting<List<String>>> getTranslationIgnoredLanguages() async {
    return const Setting(current: [], defaultValue: [], changed: false);
  }

  @override
  Future<Setting<int>> getTranslationBias() async {
    return const Setting(current: 50, defaultValue: 50, changed: false);
  }

  @override
  Future<Setting<int>> getTranslationAlignmentThreshold() async {
    return Setting(
      current: translationAlignmentThreshold,
      defaultValue: translationAlignmentThreshold,
      changed: false,
    );
  }

  @override
  Future<Setting<int>> getTranslationCoverageThreshold() async {
    return Setting(
      current: translationCoverageThreshold,
      defaultValue: translationCoverageThreshold,
      changed: false,
    );
  }

  @override
  Future<List<LyricProviderType>> getPriority() async {
    if (cacheEnabled && !priority.contains(LyricProviderType.cache)) {
      return [LyricProviderType.cache, ...priority];
    }
    return priority;
  }
}

class _FakeLyricsCacheService extends LyricsCacheService {
  _FakeLyricsCacheService(this.cachedTranslations);

  final Map<String, LyricsResult> cachedTranslations;
  final List<String> requestedCacheIds = [];

  @override
  String generateTranslationCacheId(
    String title,
    List<String> artist,
    String language,
  ) {
    return language;
  }

  @override
  Future<LyricsResult?> getCachedTranslation(String cacheId) async {
    requestedCacheIds.add(cacheId);
    return cachedTranslations[cacheId];
  }

  @override
  Future<void> cacheTranslation(String cacheId, LyricsResult result) async {
    cachedTranslations[cacheId] = result;
  }
}

class _FakeTranslationSource extends LyricsSource {
  _FakeTranslationSource(
    this.type,
    this.providerName, {
    List<String>? requestedLanguages,
  }) : requestedLanguages = requestedLanguages ?? [];

  @override
  final LyricProviderType type;
  final String providerName;
  final List<String> requestedLanguages;

  @override
  Future<LyricsResult> fetchLyrics(LyricsFetchRequest request) async {
    return LyricsResult.empty();
  }

  @override
  bool checkTranslationSupport(String language) => true;

  @override
  Future<LyricsResult> fetchTranslation(
    LyricsTranslationRequest request,
  ) async {
    requestedLanguages.add(request.targetLanguage);
    return LyricsResult(
      lyrics: const [],
      source: providerName,
      translation: true,
      language: request.targetLanguage,
      translationProvider: providerName,
      rawTranslation: [
        {'original': 'hello', 'translated': providerName},
      ],
    );
  }
}

class _StreamingTranslationSource extends LyricsSource {
  @override
  LyricProviderType get type => LyricProviderType.llm;

  @override
  Future<LyricsResult> fetchLyrics(LyricsFetchRequest request) async {
    return LyricsResult.empty();
  }

  @override
  bool checkTranslationSupport(String language) => true;

  @override
  Future<LyricsResult> fetchTranslation(
    LyricsTranslationRequest request,
  ) async {
    request.onLines?.call({1: 'partial'});
    return LyricsResult(
      lyrics: const [],
      source: 'LLM Translation',
      translation: true,
      language: request.targetLanguage,
      translationProvider: 'LLM Translation',
      rawTranslation: const [
        {'original': 'hello', 'translated': 'final'},
      ],
    );
  }
}

void main() {
  Lyric lyric(String text, int seconds) {
    return Lyric(
      startTime: Duration(seconds: seconds),
      text: text,
    );
  }

  test(
    'fetchTranslation forwards streamed lines without caching them',
    () async {
      final cache = _FakeLyricsCacheService({});
      final service = LyricsService(
        settingsService: _FakeSettingsService(
          cacheEnabled: true,
          priority: const [LyricProviderType.llm],
        ),
        cacheService: cache,
        sourceRegistry: LyricsSourceRegistry(
          sources: [_StreamingTranslationSource()],
        ),
      );
      final partials = <String>[];
      final candidates = <String>[];

      final results = await service
          .fetchTranslation(
            bestResult: LyricsResult(
              lyrics: [lyric('hello', 1)],
              source: 'lyrics',
            ),
            title: 'Song',
            artist: const ['Artist'],
            album: 'Album',
            durationSeconds: 120,
            skipCacheLookup: true,
            onTranslationCandidate: (c) =>
                candidates.add(c.rawTranslation!.first['translated']!),
            onTranslationLines: (language, lines) =>
                partials.add('$language:${lines[1]}'),
          )
          .toList();

      expect(partials, ['zht:partial']);
      expect(candidates, ['final']);
      expect(results.single.rawTranslation!.first['translated'], 'final');
      expect(
        cache
            .cachedTranslations
            .values
            .single
            .rawTranslation!
            .first['translated'],
        'final',
      );
    },
  );

  test('fetchTranslation uses provider priority for online results', () async {
    final service = LyricsService(
      settingsService: _FakeSettingsService(
        targetLanguages: const ['zht', 'zh_CN'],
      ),
      sourceRegistry: LyricsSourceRegistry(
        sources: [
          _FakeTranslationSource(LyricProviderType.musixmatch, 'Musixmatch'),
          _FakeTranslationSource(LyricProviderType.netease, 'Netease Music'),
        ],
      ),
    );
    final candidates = <String>[];

    final results = await service
        .fetchTranslation(
          bestResult: LyricsResult(
            lyrics: [lyric('hello', 1)],
            source: 'lyrics',
          ),
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          durationSeconds: 120,
          onTranslationCandidate: (candidate) {
            candidates.add(candidate.translationProvider!);
          },
        )
        .toList();

    expect(results, hasLength(1));
    expect(results.single.translationProvider, 'Musixmatch');
    expect(candidates, [
      'Musixmatch',
      'Musixmatch',
      'Netease Music',
      'Netease Music',
    ]);
  });

  test('fetchTranslation stops on the first valid cache hit', () async {
    final cacheService = _FakeLyricsCacheService({
      'zh_CN': LyricsResult(
        lyrics: const [],
        source: 'Cache',
        translation: true,
        language: 'zh_CN',
        translationProvider: 'Cache',
        rawTranslation: const [
          {'original': 'hello', 'translated': '你好'},
        ],
      ),
    });
    final onlineRequestedLanguages = <String>[];
    final candidates = <String>[];
    final service = LyricsService(
      settingsService: _FakeSettingsService(
        cacheEnabled: true,
        targetLanguages: const ['zht', 'zh_CN'],
        priority: const [LyricProviderType.musixmatch],
      ),
      cacheService: cacheService,
      sourceRegistry: LyricsSourceRegistry(
        sources: [
          _FakeTranslationSource(
            LyricProviderType.musixmatch,
            'Musixmatch',
            requestedLanguages: onlineRequestedLanguages,
          ),
        ],
      ),
    );

    final results = await service
        .fetchTranslation(
          bestResult: LyricsResult(
            lyrics: [lyric('hello', 1)],
            source: 'lyrics',
          ),
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          durationSeconds: 120,
          onTranslationCandidate: (candidate) {
            candidates.add(candidate.translationProvider!);
          },
        )
        .toList();

    expect(cacheService.requestedCacheIds, [
      LyricsCacheService.manualTranslationSkipLanguage,
      'zht',
      'zh_CN',
    ]);
    expect(onlineRequestedLanguages, isEmpty);
    expect(candidates, ['Cache (cached)']);
    expect(results, hasLength(1));
    expect(results.single.translationProvider, 'Cache (cached)');
  });

  test(
    'fetchTranslation skips only the matching source language target',
    () async {
      final onlineRequestedLanguages = <String>[];
      final service = LyricsService(
        settingsService: _FakeSettingsService(
          targetLanguages: const ['zht', 'zh_CN'],
          priority: const [LyricProviderType.musixmatch],
        ),
        sourceRegistry: LyricsSourceRegistry(
          sources: [
            _FakeTranslationSource(
              LyricProviderType.musixmatch,
              'Musixmatch',
              requestedLanguages: onlineRequestedLanguages,
            ),
          ],
        ),
      );

      final results = await service
          .fetchTranslation(
            bestResult: LyricsResult(
              lyrics: [lyric('hello', 1)],
              source: 'lyrics',
              language: 'zh_CN',
            ),
            title: 'Song',
            artist: const ['Artist'],
            album: 'Album',
            durationSeconds: 120,
          )
          .toList();

      expect(onlineRequestedLanguages, ['zht']);
      expect(results, hasLength(1));
      expect(results.single.language, 'zht');
    },
  );

  test(
    'fetchTranslation refetches cached translation below coverage threshold',
    () async {
      final cacheService = _FakeLyricsCacheService({
        'zht': LyricsResult(
          lyrics: const [],
          source: 'Cache',
          translation: true,
          translationInvalidatable: true,
          language: 'zht',
          translationProvider: 'Cache',
          rawTranslation: const [
            {'original': 'hello', 'translated': '你好'},
          ],
        ),
      });
      final onlineRequestedLanguages = <String>[];
      final service = LyricsService(
        settingsService: _FakeSettingsService(
          cacheEnabled: true,
          translationAlignmentThreshold: 80,
          translationCoverageThreshold: 100,
          priority: const [LyricProviderType.musixmatch],
        ),
        cacheService: cacheService,
        sourceRegistry: LyricsSourceRegistry(
          sources: [
            _FakeTranslationSource(
              LyricProviderType.musixmatch,
              'Musixmatch',
              requestedLanguages: onlineRequestedLanguages,
            ),
          ],
        ),
      );

      final results = await service
          .fetchTranslation(
            bestResult: LyricsResult(
              lyrics: [lyric('hello', 1), lyric('world', 2)],
              source: 'lyrics',
            ),
            title: 'Song',
            artist: const ['Artist'],
            album: 'Album',
            durationSeconds: 120,
          )
          .toList();

      expect(cacheService.requestedCacheIds, [
        LyricsCacheService.manualTranslationSkipLanguage,
        'zht',
      ]);
      expect(onlineRequestedLanguages, ['zht']);
      expect(results, hasLength(1));
      expect(results.single.translationProvider, 'Musixmatch');
    },
  );

  test('fetchTranslation reuses non-invalidatable cached translation without coverage check', () async {
    final cacheService = _FakeLyricsCacheService({
      'zht': LyricsResult(
        lyrics: const [],
        source: 'Cache',
        translation: true,
        language: 'zht',
        translationProvider: 'Cache',
        rawTranslation: const [
          {'original': 'different lyrics', 'translated': '你好'},
        ],
      ),
    });
    final onlineRequestedLanguages = <String>[];
    final service = LyricsService(
      settingsService: _FakeSettingsService(
        cacheEnabled: true,
        translationCoverageThreshold: 100,
        priority: const [LyricProviderType.musixmatch],
      ),
      cacheService: cacheService,
      sourceRegistry: LyricsSourceRegistry(
        sources: [
          _FakeTranslationSource(
            LyricProviderType.musixmatch,
            'Musixmatch',
            requestedLanguages: onlineRequestedLanguages,
          ),
        ],
      ),
    );

    final results = await service
        .fetchTranslation(
          bestResult: LyricsResult(
            lyrics: [lyric('hello', 1), lyric('world', 2)],
            source: 'lyrics',
          ),
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          durationSeconds: 120,
        )
        .toList();

    expect(cacheService.requestedCacheIds, [
      LyricsCacheService.manualTranslationSkipLanguage,
      'zht',
    ]);
    expect(onlineRequestedLanguages, isEmpty);
    expect(results, hasLength(1));
    expect(results.single.translationProvider, 'Cache (cached)');
  });

  test('fetchTranslation uses manual skip cache before providers', () async {
    final cacheService = _FakeLyricsCacheService({
      LyricsCacheService.manualTranslationSkipLanguage: LyricsResult(
        lyrics: const [],
        source: 'SKIPPED',
        translation: false,
        language: LyricsCacheService.manualTranslationSkipLanguage,
        translationProvider: LyricsCacheService.manualTranslationSkipProvider,
      ),
    });
    final onlineRequestedLanguages = <String>[];
    final service = LyricsService(
      settingsService: _FakeSettingsService(
        cacheEnabled: true,
        priority: const [LyricProviderType.musixmatch],
      ),
      cacheService: cacheService,
      sourceRegistry: LyricsSourceRegistry(
        sources: [
          _FakeTranslationSource(
            LyricProviderType.musixmatch,
            'Musixmatch',
            requestedLanguages: onlineRequestedLanguages,
          ),
        ],
      ),
    );

    final results = await service
        .fetchTranslation(
          bestResult: LyricsResult(
            lyrics: [lyric('hello', 1)],
            source: 'lyrics',
          ),
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          durationSeconds: 120,
        )
        .toList();

    expect(cacheService.requestedCacheIds, [
      LyricsCacheService.manualTranslationSkipLanguage,
    ]);
    expect(onlineRequestedLanguages, isEmpty);
    expect(results, hasLength(1));
    expect(results.single.source, 'SKIPPED');
    expect(
      results.single.translationProvider,
      LyricsCacheService.manualTranslationSkipProvider,
    );
  });

  test('fetchTranslation reuses provider skipped cache', () async {
    final cacheService = _FakeLyricsCacheService({
      'zht': LyricsResult(
        lyrics: [lyric('hello', 1)],
        source: 'SKIPPED',
        translation: false,
        translationInvalidatable: true,
        language: 'zht',
        translationProvider: 'LLM Translation',
      ),
    });
    final onlineRequestedLanguages = <String>[];
    final service = LyricsService(
      settingsService: _FakeSettingsService(
        cacheEnabled: true,
        priority: const [LyricProviderType.musixmatch],
      ),
      cacheService: cacheService,
      sourceRegistry: LyricsSourceRegistry(
        sources: [
          _FakeTranslationSource(
            LyricProviderType.musixmatch,
            'Musixmatch',
            requestedLanguages: onlineRequestedLanguages,
          ),
        ],
      ),
    );

    final results = await service
        .fetchTranslation(
          bestResult: LyricsResult(
            lyrics: [lyric('hello', 1)],
            source: 'lyrics',
          ),
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          durationSeconds: 120,
        )
        .toList();

    expect(cacheService.requestedCacheIds, [
      LyricsCacheService.manualTranslationSkipLanguage,
      'zht',
    ]);
    expect(onlineRequestedLanguages, isEmpty);
    expect(results, hasLength(1));
    expect(results.single.source, 'SKIPPED');
    expect(results.single.translationProvider, 'LLM Translation (cached)');
  });

  test(
    'fetchTranslation can refetch a specific provider and language',
    () async {
      final cacheService = _FakeLyricsCacheService({});
      final musixmatchRequestedLanguages = <String>[];
      final neteaseRequestedLanguages = <String>[];
      final service = LyricsService(
        settingsService: _FakeSettingsService(
          cacheEnabled: true,
          priority: const [
            LyricProviderType.musixmatch,
            LyricProviderType.netease,
          ],
        ),
        cacheService: cacheService,
        sourceRegistry: LyricsSourceRegistry(
          sources: [
            _FakeTranslationSource(
              LyricProviderType.musixmatch,
              'Musixmatch',
              requestedLanguages: musixmatchRequestedLanguages,
            ),
            _FakeTranslationSource(
              LyricProviderType.netease,
              'Netease Music',
              requestedLanguages: neteaseRequestedLanguages,
            ),
          ],
        ),
      );

      final results = await service
          .fetchTranslation(
            bestResult: LyricsResult(
              lyrics: [lyric('hello', 1)],
              source: 'lyrics',
            ),
            title: 'Song',
            artist: const ['Artist'],
            album: 'Album',
            durationSeconds: 120,
            refetchTargets: const {
              LyricProviderType.netease: {'zht'},
            },
            skipCacheLookup: true,
          )
          .toList();

      expect(cacheService.requestedCacheIds, isEmpty);
      expect(musixmatchRequestedLanguages, isEmpty);
      expect(neteaseRequestedLanguages, ['zht']);
      expect(results, hasLength(1));
      expect(results.single.translationProvider, 'Netease Music');
    },
  );

  test('fetchLyrics drops a failure from a cancelled request', () async {
    final scope = LyricsRequestScope();
    final candidates = <LyricsResult>[];
    final service = LyricsService(
      settingsService: _FakeSettingsService(
        priority: const [LyricProviderType.qqmusic],
      ),
      cacheService: _RecordingCache(),
      sourceRegistry: LyricsSourceRegistry(
        sources: [_CancellingFailureSource(LyricProviderType.qqmusic, scope)],
      ),
    );

    final results = await service
        .fetchLyrics(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          durationSeconds: 120,
          trimMetadataProviders: const [],
          richSyncEnabled: true,
          scope: scope,
          onCandidate: candidates.add,
        )
        .toList();

    expect(results, isEmpty);
    expect(candidates, isEmpty);
  });

  test(
    'fetchLyrics reports a failure without yielding or caching it',
    () async {
      final cache = _RecordingCache();
      final candidates = <LyricsResult>[];
      final service = LyricsService(
        settingsService: _FakeSettingsService(
          cacheEnabled: true,
          priority: const [LyricProviderType.qqmusic, LyricProviderType.lrclib],
        ),
        cacheService: cache,
        sourceRegistry: LyricsSourceRegistry(
          sources: [
            _FailingSource(LyricProviderType.qqmusic),
            _SyncedSource(LyricProviderType.lrclib),
          ],
        ),
      );

      final results = await service
          .fetchLyrics(
            title: 'Song',
            artist: const ['Artist'],
            album: 'Album',
            durationSeconds: 120,
            trimMetadataProviders: const [],
            richSyncEnabled: true,
            onCandidate: candidates.add,
          )
          .toList();

      expect(results, hasLength(1));
      expect(results.single.source, 'lrclib');
      expect(candidates.where((c) => c.isFailure), hasLength(1));
      expect(candidates.first.failureMessage, 'HTTP 500');
      expect(cache.writes, 1);
    },
  );

  test(
    'fetchLyrics skips sources that cannot beat the current result',
    () async {
      final lineOnly = _CapabilitySource(
        LyricProviderType.lrclib,
        const LyricsSourceCapabilities(
          syncLevels: {LyricsSyncLevel.plain, LyricsSyncLevel.line},
        ),
      );
      final llm = _CapabilitySource(
        LyricProviderType.llm,
        const LyricsSourceCapabilities(onDemandTranslation: true),
      );
      final skipped = <LyricProviderType, LyricsSkipReason>{};
      final service = LyricsService(
        settingsService: _FakeSettingsService(
          priority: const [
            LyricProviderType.kugou,
            LyricProviderType.llm,
            LyricProviderType.lrclib,
          ],
        ),
        cacheService: _RecordingCache(),
        sourceRegistry: LyricsSourceRegistry(
          sources: [_RichSource(LyricProviderType.kugou), llm, lineOnly],
        ),
      );

      final results = await service
          .fetchLyrics(
            title: 'Song',
            artist: const ['Artist'],
            album: 'Album',
            durationSeconds: 120,
            trimMetadataProviders: const [],
            richSyncEnabled: true,
            onPauseForCandidates: () async => true,
            onSkipped: (provider, reason) => skipped[provider] = reason,
          )
          .toList();

      expect(results.single.isRichSync, isTrue);
      expect(llm.calls, 0);
      expect(lineOnly.calls, 0);
      expect(skipped.keys, [LyricProviderType.lrclib]);
      expect(skipped[LyricProviderType.lrclib]!.offered, LyricsSyncLevel.line);
      expect(
        skipped[LyricProviderType.lrclib]!.current,
        LyricsSyncLevel.inline,
      );
    },
  );

  test('fetchLyrics still queries sources that can upgrade sync', () async {
    final rich = _CapabilitySource(
      LyricProviderType.kugou,
      const LyricsSourceCapabilities(
        syncLevels: {LyricsSyncLevel.line, LyricsSyncLevel.inline},
      ),
      rich: true,
    );
    final skipped = <LyricProviderType>[];
    final service = LyricsService(
      settingsService: _FakeSettingsService(
        priority: const [LyricProviderType.lrclib, LyricProviderType.kugou],
      ),
      cacheService: _RecordingCache(),
      sourceRegistry: LyricsSourceRegistry(
        sources: [_SyncedSource(LyricProviderType.lrclib), rich],
      ),
    );

    final results = await service
        .fetchLyrics(
          title: 'Song',
          artist: const ['Artist'],
          album: 'Album',
          durationSeconds: 120,
          trimMetadataProviders: const [],
          richSyncEnabled: true,
          onSkipped: (provider, _) => skipped.add(provider),
        )
        .toList();

    expect(rich.calls, 1);
    expect(skipped, isEmpty);
    expect(results.last.isRichSync, isTrue);
  });

  test('fetchLyricsFromProvider queries one provider and tags it', () async {
    final lineOnly = _CapabilitySource(
      LyricProviderType.lrclib,
      const LyricsSourceCapabilities(syncLevels: {LyricsSyncLevel.line}),
    );
    final service = LyricsService(
      settingsService: _FakeSettingsService(),
      cacheService: _RecordingCache(),
      sourceRegistry: LyricsSourceRegistry(
        sources: [
          lineOnly,
          _CapabilitySource(
            LyricProviderType.llm,
            const LyricsSourceCapabilities(onDemandTranslation: true),
          ),
        ],
      ),
    );

    final result = await service.fetchLyricsFromProvider(
      provider: LyricProviderType.lrclib,
      title: 'Song',
      artist: const ['Artist'],
      album: 'Album',
      durationSeconds: 120,
      trimMetadataProviders: const [],
    );
    final llmResult = await service.fetchLyricsFromProvider(
      provider: LyricProviderType.llm,
      title: 'Song',
      artist: const ['Artist'],
      album: 'Album',
      durationSeconds: 120,
      trimMetadataProviders: const [],
    );

    expect(lineOnly.calls, 1);
    expect(result.lyrics, isNotEmpty);
    expect(result.sourceProvider, LyricProviderType.lrclib);
    expect(llmResult.lyrics, isEmpty);
  });
}

class _FailingSource extends LyricsSource {
  _FailingSource(this.type);

  @override
  final LyricProviderType type;

  @override
  Future<LyricsResult> fetchLyrics(LyricsFetchRequest request) async {
    return LyricsResult.failure(source: type.name, message: 'HTTP 500');
  }
}

class _SyncedSource extends LyricsSource {
  _SyncedSource(this.type);

  @override
  final LyricProviderType type;

  @override
  Future<LyricsResult> fetchLyrics(LyricsFetchRequest request) async {
    return LyricsResult(
      lyrics: [
        Lyric(startTime: const Duration(seconds: 1), text: 'hello'),
        Lyric(startTime: const Duration(seconds: 2), text: 'world'),
      ],
      source: type.name,
      isSynced: true,
    );
  }
}

class _RecordingCache extends LyricsCacheService {
  int writes = 0;

  @override
  Future<void> cacheLyrics(
    String title,
    List<String> artist,
    String? album,
    int durationSeconds,
    LyricsResult result,
  ) async {
    writes += 1;
    expect(result.isFailure, isFalse);
  }
}

class _CancellingFailureSource extends LyricsSource {
  _CancellingFailureSource(this.type, this.scope);

  @override
  final LyricProviderType type;
  final LyricsRequestScope scope;

  @override
  Future<LyricsResult> fetchLyrics(LyricsFetchRequest request) async {
    scope.cancel();
    return LyricsResult.failure(source: type.name, message: 'HTTP 500');
  }
}

class _RichSource extends LyricsSource {
  _RichSource(this.type);

  @override
  final LyricProviderType type;

  @override
  Future<LyricsResult> fetchLyrics(LyricsFetchRequest request) async {
    return _richResult(type.name);
  }
}

LyricsResult _richResult(String source) {
  return LyricsResult(
    lyrics: [
      Lyric(
        startTime: const Duration(seconds: 1),
        text: 'hello',
        inlineParts: [
          LyricInlinePart(
            startTime: const Duration(seconds: 1),
            endTime: const Duration(milliseconds: 1500),
            text: 'hello',
          ),
        ],
      ),
    ],
    source: source,
    isSynced: true,
  );
}

class _CapabilitySource extends LyricsSource {
  _CapabilitySource(this.type, this.capabilities, {this.rich = false});

  @override
  final LyricProviderType type;

  @override
  final LyricsSourceCapabilities capabilities;

  final bool rich;
  int calls = 0;

  @override
  Future<LyricsResult> fetchLyrics(LyricsFetchRequest request) async {
    calls += 1;
    if (rich) return _richResult(type.name);
    return LyricsResult(
      lyrics: [Lyric(startTime: const Duration(seconds: 1), text: 'line')],
      source: type.name,
      isSynced: true,
    );
  }
}
