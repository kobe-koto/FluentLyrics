part of 'lyrics_provider.dart';

extension LyricsProviderFetch on LyricsProvider {
  Future<void> _fetchTranslationsForCurrentTrack(
    MediaMetadata metadata, {
    bool showLoadingState = false,
    bool clearCachedTranslations = false,
    bool clearTranslationState = true,
    bool skipCacheLookup = false,
    Map<LyricProviderType, Set<String>>? refetchTargets,
  }) async {
    if (!_settings.translationEnabled.current || _lyricsResult.lyrics.isEmpty) {
      return;
    }

    if (clearCachedTranslations) {
      await _clearTranslationCacheForCurrentTrack(_currentMetadata!);
    }

    final requestVersion = _beginTranslationRequest();
    // Captured before the state is cleared so a failed, empty, or cancelled
    // reply restores what was shown before the request, as long as it still
    // matches the current lyrics. A streamed preview is never worth restoring.
    final shown = _translationResult;
    final previousTranslation = identical(shown, _partialTranslation)
        ? null
        : shown;
    if (clearTranslationState) {
      _clearTranslationState();
    }

    if (showLoadingState) {
      _beginTranslationRefreshState();
    }

    // Streamed LLM lines are shown as a preview translation until a final
    // result arrives. The preview is never cached, never a candidate, and
    // does not finish the refresh state.
    final requestLyrics = _lyricsResult;
    var finalReceived = false;
    List<String>? partialOriginals;
    String? partialLanguage;
    final partialLines = <int, String>{};

    /// Rolls the preview back even when this request already lost its version
    /// (a candidate selection, a track change, a settings change), because
    /// [_dropPartialTranslation] only drops the preview this request displayed.
    void dropPartial() {
      partialLines.clear();
      _dropPartialTranslation(
        requestVersion: requestVersion,
        restore: previousTranslation,
      );
    }

    void applyPartial(String language, Map<int, String> lines) {
      if (finalReceived || lines.isEmpty) return;
      if (!_canAcceptTranslationResult(metadata, requestVersion)) return;
      final current = _translationResult;
      if (current != null &&
          !identical(current, _partialTranslation) &&
          _translationMatchesCurrentLyricsProvider(current)) {
        return;
      }
      if (partialLanguage != language) {
        partialLanguage = language;
        partialLines.clear();
      }
      partialLines.addAll(lines);
      partialOriginals ??= llmOriginalLines(
        LyricsService.translationRequestContent(requestLyrics.lyrics),
      );
      final rawTranslation = llmRawTranslation(partialOriginals!, partialLines);
      if (rawTranslation.isEmpty) return;
      final partial = LyricsResult(
        lyrics: const [],
        rawTranslation: rawTranslation,
        source: 'LLM Translation',
        language: language,
        translation: true,
        translationInvalidatable: true,
        translationProvider: 'LLM Translation',
        translationContributors: [
          LyricsCredit(name: _settings.llmModel.current),
        ],
        sourceProvider: requestLyrics.sourceProvider,
      );
      _partialTranslation = partial;
      _partialTranslationVersion = requestVersion;
      _translationResult = partial;
      _display.invalidateAlignment();
      _updateCurrentIndex();
      _notify();
    }

    try {
      final transStream = _lyricsService.fetchTranslation(
        bestResult: _lyricsResult,
        title: metadata.title,
        artist: metadata.artist,
        album: metadata.album,
        durationSeconds: metadata.duration.inSeconds,
        refetchTargets: refetchTargets,
        skipCacheLookup: skipCacheLookup,
        scope: _translationScope,
        isCancelled: () =>
            !_canAcceptTranslationResult(metadata, requestVersion),
        onTranslationCandidate: (trans) {
          if (!_canAcceptTranslationResult(metadata, requestVersion)) return;
          if (trans.isFailure &&
              _translationProviderTypeFor(trans) == LyricProviderType.llm) {
            dropPartial();
          }
          if (_appendTranslationCandidateIfNeeded(trans)) {
            _notify();
          }
        },
        onTranslationLines: applyPartial,
      );

      await for (var transResult in transStream) {
        if (!_canAcceptTranslationResult(metadata, requestVersion)) {
          // Superseded mid-stream: drop the preview without restoring, since
          // whatever superseded this request already set the translation.
          partialLines.clear();
          _dropPartialTranslation(requestVersion: requestVersion);
          return;
        }
        finalReceived = true;
        _partialTranslation = null;
        _partialTranslationVersion = 0;
        partialLines.clear();
        _translationResult = transResult;
        _display.invalidateAlignment();
        _updateCurrentIndex();
        _notify();
      }
      dropPartial();
    } catch (e) {
      dropPartial();
      if (!_canAcceptTranslationResult(metadata, requestVersion)) return;
      if (_setLoadingStatus('Error: $e')) {
        _notify();
      }
    } finally {
      if (showLoadingState) {
        _finishTranslationRefreshState(metadata, requestVersion);
      }
    }
  }

  Future<void> _fetchLyrics(
    MediaMetadata metadata, {
    bool skipFetchTranslations = false,
  }) async {
    if (_disposed || !metadata.isSameTrack(_currentMetadata)) return;
    final requestVersion = _beginLyricsRequest();
    _beginLyricsFetchState();

    try {
      final stream = _lyricsService.fetchLyrics(
        title: metadata.title,
        artist: metadata.artist,
        album: metadata.album,
        durationSeconds: metadata.duration.inSeconds,
        onStatusUpdate: (status) {
          if (!_canAcceptLyricsResult(metadata, requestVersion)) return;
          if (_setLoadingStatus(status)) {
            _notify();
          }
        },
        onFetchStatusUpdate: (status) {
          if (!_canAcceptLyricsResult(metadata, requestVersion)) return;
          if (_setFetchingState(status)) {
            _notify();
          }
        },
        scope: _lyricsScope,
        isCancelled: () => !_canAcceptLyricsResult(metadata, requestVersion),
        trimMetadataProviders: _settings.trimMetadataProviders.current,
        richSyncEnabled: _settings.richSyncEnabled.current,
        onTranslation: (trans) {
          if (!_canAcceptLyricsResult(metadata, requestVersion) ||
              !_settings.translationEnabled.current ||
              trans.rawTranslation!.isEmpty ||
              trans.language == null) {
            return;
          }

          if (!_matchesTranslationTargetLanguage(trans.language!)) return;
          _appendTranslationCandidateIfNeeded(trans);

          if (!_translationMatchesCurrentLyricsProvider(_translationResult)) {
            _translationResult = trans;
            _notify();
            if (_settings.cacheEnabled.current &&
                (trans.translation || trans.source == 'SKIPPED')) {
              final cacheId = _cacheService.generateTranslationCacheId(
                metadata.title,
                metadata.artist,
                trans.language!,
              );
              _cacheService.cacheTranslation(cacheId, trans).then((_) {
                AppLogger.debug(
                  'Cached translation from ${trans.source} for ${metadata.title} - ${metadata.artist.join(', ')}',
                );
              });
            }
          }
        },
        onCandidate: (candidate) {
          if (!_canAcceptLyricsResult(metadata, requestVersion)) return;
          if (_appendCandidateIfNeeded(candidate)) {
            _notify();
          }
        },
        onSkipped: (provider, reason) {
          if (!_canAcceptLyricsResult(metadata, requestVersion)) return;
          _skippedSources = upsertSkippedSource(
            _skippedSources,
            SkippedLyricsSource(provider: provider, reason: reason),
          );
          _notify();
        },
        onPauseForCandidates: () async {
          if (!_canAcceptLyricsResult(metadata, requestVersion)) return false;
          if (_isCandidateSheetOpen) {
            return true;
          }
          // If the sheet was opened before we reached this point, skip waiting.
          if (_candidateSheetOpenedEarly) {
            _candidateSheetOpenedEarly = false;
            return true;
          }
          _candidatePauseCompleter = Completer<bool>();
          _isPausedForCandidates = true;
          _notify();
          return _candidatePauseCompleter!.future;
        },
      );

      await for (final fetched in stream) {
        if (!_canAcceptLyricsResult(metadata, requestVersion)) return;

        final result = _prepareLyricsResultForDisplay(fetched);
        final savedOffset = await _loadTrackOffset(metadata, result);
        if (!_canAcceptLyricsResult(metadata, requestVersion)) return;

        final offsetChanged = _setLyricsResult(
          result,
          savedOffset: savedOffset,
        );
        _applyReadingFromResult(result);
        if (!_translationMatchesCurrentLyricsProvider(_translationResult)) {
          _clearTranslationState();
        }
        if (result.artworkUrls != null && result.artworkUrls!.isNotEmpty) {
          final newUrls = result.artworkUrls!
              .where((url) => !artworkUrlsNotifier.value.contains(url))
              .toList();
          if (newUrls.isNotEmpty) {
            artworkUrlsNotifier.value = List.from(artworkUrlsNotifier.value)
              ..addAll(newUrls);
          }
        }

        if (result.lyrics.isNotEmpty || result.isPureMusic) {
          _setLoadingState(false);
        }

        _updateCurrentIndex(resync: offsetChanged);
        _notify();
      }

      if (!_canAcceptLyricsResult(metadata, requestVersion)) return;

      if (_settings.translationEnabled.current &&
          !skipFetchTranslations &&
          _lyricsResult.lyrics.isNotEmpty &&
          !_translationMatchesCurrentLyricsProvider(_translationResult)) {
        await _fetchTranslationsForCurrentTrack(metadata);
      }
    } catch (e) {
      if (!_canAcceptLyricsResult(metadata, requestVersion)) return;
      _setLoadingStatus('Error: $e');
    } finally {
      _finishLyricsFetchState(metadata, requestVersion);
    }
  }

  Future<void> _fetchSkippedSource(LyricProviderType provider) async {
    final metadata = _currentMetadata;
    if (metadata == null) return;
    final index = _skippedSources.indexWhere((e) => e.provider == provider);
    if (index < 0 ||
        _skippedSources[index].state == SkippedLyricsSourceState.fetching) {
      return;
    }

    _manualFetchScopes.remove(provider)?.cancel();
    final scope = LyricsRequestScope();
    _manualFetchScopes[provider] = scope;
    _skippedSources = upsertSkippedSource(
      _skippedSources,
      _skippedSources[index].withState(SkippedLyricsSourceState.fetching),
    );
    _notify();

    // Accept only while this exact fetch is still the live one for the track.
    bool canAccept() =>
        !scope.isCancelled &&
        identical(_manualFetchScopes[provider], scope) &&
        metadata.isSameTrack(_currentMetadata);

    LyricsResult result;
    try {
      result = await _lyricsService.fetchLyricsFromProvider(
        provider: provider,
        title: metadata.title,
        artist: metadata.artist,
        album: metadata.album,
        durationSeconds: metadata.duration.inSeconds,
        trimMetadataProviders: _settings.trimMetadataProviders.current,
        scope: scope,
        onTranslation: (trans) {
          if (!canAccept() ||
              trans.language == null ||
              !_matchesTranslationTargetLanguage(trans.language!)) {
            return;
          }
          if (_appendTranslationCandidateIfNeeded(trans)) _notify();
        },
      );
    } catch (e) {
      result = failureUnlessCancelled(
        e,
        scope: scope,
        source: provider.metadata['name'] as String,
      );
    }
    if (!canAccept()) return;
    _manualFetchScopes.remove(provider);

    final hasContent = result.lyrics.isNotEmpty || result.isPureMusic;
    if (hasContent || result.isFailure) {
      _skippedSources = List.unmodifiable(
        _skippedSources.where((e) => e.provider != provider),
      );
      _appendCandidateIfNeeded(result);
    } else {
      final current = _skippedSources.indexWhere((e) => e.provider == provider);
      if (current >= 0) {
        _skippedSources = upsertSkippedSource(
          _skippedSources,
          _skippedSources[current].withState(SkippedLyricsSourceState.empty),
        );
      }
    }
    _notify();
  }
}
