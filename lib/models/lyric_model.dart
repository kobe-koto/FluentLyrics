import 'package:fluent_lyrics/models/lyric_provider_type.dart';
import 'package:fluent_lyrics/utils/furigana_helper.dart';

class Lyric {
  final Duration startTime;
  final Duration? endTime;
  final String text;
  final List<LyricInlinePart>? inlineParts;
  final String? translation;

  /// Background vocals (TTML `ttm:role="x-bg"`), shown as a smaller sub line
  /// under [text] with their own timing. Never part of [text] or
  /// [inlineParts]. Joining the part texts gives [backgroundText].
  final List<LyricInlinePart>? backgroundParts;

  /// Kanji readings for this line (furigana). Display only: never persisted.
  /// Main line only; [backgroundParts] are not annotated.
  final List<FuriganaAnnotation>? annotations;

  Lyric({
    required this.startTime,
    required this.text,
    this.endTime,
    this.inlineParts,
    this.translation,
    this.backgroundParts,
    this.annotations,
  });

  /// Background vocal text, or an empty string when there is none.
  String get backgroundText =>
      backgroundParts?.map((p) => p.text).join().trim() ?? '';

  bool get hasBackground => backgroundText.isNotEmpty;

  /// The later of [endTime] and the last background part end. Null only
  /// when the line has no end and no background parts.
  Duration? get effectiveEndTime {
    final parts = backgroundParts;
    if (parts == null || parts.isEmpty) return endTime;
    var latest = parts.first.endTime;
    for (final part in parts) {
      if (part.endTime > latest) latest = part.endTime;
    }
    final end = endTime;
    if (end == null) return latest;
    return latest > end ? latest : end;
  }

  static const Object _unset = Object();

  /// Copies this line. Nullable fields take [_unset] by default, so passing
  /// `null` explicitly clears them (e.g. `copyWith(inlineParts: null)`).
  Lyric copyWith({
    Duration? startTime,
    Object? endTime = _unset,
    String? text,
    Object? inlineParts = _unset,
    Object? translation = _unset,
    Object? backgroundParts = _unset,
    Object? annotations = _unset,
  }) {
    return Lyric(
      startTime: startTime ?? this.startTime,
      endTime: identical(endTime, _unset) ? this.endTime : endTime as Duration?,
      text: text ?? this.text,
      inlineParts: identical(inlineParts, _unset)
          ? this.inlineParts
          : inlineParts as List<LyricInlinePart>?,
      translation: identical(translation, _unset)
          ? this.translation
          : translation as String?,
      backgroundParts: identical(backgroundParts, _unset)
          ? this.backgroundParts
          : backgroundParts as List<LyricInlinePart>?,
      annotations: identical(annotations, _unset)
          ? this.annotations
          : annotations as List<FuriganaAnnotation>?,
    );
  }

  Map<String, dynamic> toJson() => {
    'startTime': startTime.inMilliseconds,
    if (endTime != null) 'endTime': endTime!.inMilliseconds,
    'text': text,
    if (inlineParts != null)
      'inlineParts': inlineParts!.map((p) => p.toJson()).toList(),
    if (translation != null) 'translation': translation,
    if (backgroundParts != null)
      'backgroundParts': backgroundParts!.map((p) => p.toJson()).toList(),
  };

  factory Lyric.fromJson(Map<String, dynamic> json) => Lyric(
    startTime: Duration(milliseconds: json['startTime'] as int),
    endTime: json['endTime'] != null
        ? Duration(milliseconds: json['endTime'] as int)
        : null,
    text: json['text'] as String,
    inlineParts: _partsFromJson(json['inlineParts']),
    translation: json['translation'] as String?,
    backgroundParts: _partsFromJson(json['backgroundParts']),
  );

  static List<LyricInlinePart>? _partsFromJson(Object? raw) {
    if (raw == null) return null;
    return (raw as List)
        .map((p) => LyricInlinePart.fromJson(p as Map<String, dynamic>))
        .toList();
  }
}

class LyricInlinePart {
  final Duration startTime;
  final Duration endTime;
  final String text;

  LyricInlinePart({
    required this.startTime,
    required this.endTime,
    required this.text,
  });

  Map<String, dynamic> toJson() => {
    'startTime': startTime.inMilliseconds,
    'endTime': endTime.inMilliseconds,
    'text': text,
  };

  factory LyricInlinePart.fromJson(Map<String, dynamic> json) =>
      LyricInlinePart(
        startTime: Duration(milliseconds: json['startTime'] as int),
        endTime: Duration(milliseconds: json['endTime'] as int),
        text: json['text'] as String,
      );
}

/// How a provider wrote its reading track.
enum LyricsReadingType { kana, romaji }

/// A reading track returned by a provider next to the lyrics, used to annotate
/// kanji with furigana/ruby (`君` -> `きみ`).
///
/// [lines] holds the line level reading with the provider's timestamps, so it
/// can be paired with [LyricsResult.lyrics] by time. [kanaRaw] carries a
/// word level kana payload that needs its own parser (QQ returns one in a
/// `[kana:...]` metadata line).
class LyricsReading {
  final LyricsReadingType? lineType;
  final List<Lyric> lines;
  final String? kanaRaw;

  const LyricsReading({this.lineType, this.lines = const [], this.kanaRaw});

  bool get isEmpty => lines.isEmpty && (kanaRaw?.trim().isEmpty ?? true);

  Map<String, dynamic> toJson() => {
    if (lineType != null) 'lineType': lineType!.name,
    if (lines.isNotEmpty) 'lines': lines.map((l) => l.toJson()).toList(),
    if (kanaRaw != null) 'kanaRaw': kanaRaw,
  };

  factory LyricsReading.fromJson(Map<String, dynamic> json) => LyricsReading(
    lineType: switch (json['lineType']) {
      'kana' => LyricsReadingType.kana,
      'romaji' => LyricsReadingType.romaji,
      _ => null,
    },
    lines: (json['lines'] as List? ?? [])
        .map((l) => Lyric.fromJson(l as Map<String, dynamic>))
        .toList(),
    kanaRaw: json['kanaRaw'] as String?,
  );
}

/// A named credit (lyrics or translation contributor) with an optional link
/// to the person's page on the provider.
class LyricsCredit {
  final String name;
  final String? url;

  const LyricsCredit({required this.name, this.url});

  Map<String, dynamic> toJson() => {'name': name, if (url != null) 'url': url};

  factory LyricsCredit.fromJson(Map<String, dynamic> json) =>
      LyricsCredit(name: json['name'] as String, url: json['url'] as String?);

  static List<LyricsCredit>? listFromJson(Object? raw) {
    if (raw is! List) return null;
    return raw
        .whereType<Map>()
        .map((e) => LyricsCredit.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  @override
  bool operator ==(Object other) =>
      other is LyricsCredit && other.name == name && other.url == url;

  @override
  int get hashCode => Object.hash(name, url);

  @override
  String toString() => 'LyricsCredit($name, $url)';
}

class LyricsResult {
  final List<Lyric> lyrics;
  final String source;
  final bool isSynced;
  final bool isRichSync;
  final String? writtenBy;
  final String? composer;
  final String? contributor;
  final String? copyright;

  /// Link for the source credit: the provider's public song page, when it
  /// has one (Netease, QQ Music, Kugou, YouTube Music, Musixmatch, Unison).
  /// The info line renders it as the `[Source]` link.
  final String? sourceUrl;

  /// Link for [contributor], e.g. the Unison curator page. Legacy single
  /// credit; prefer [contributors] and read [effectiveContributors].
  final String? contributorUrl;

  /// Lyrics contributors in credit order. Null on results written before
  /// the list existed; [effectiveContributors] falls back to [contributor].
  final List<LyricsCredit>? contributors;
  final bool isPureMusic;
  final Map<String, String>? metadata;
  final List<Map<String, String>>? rawTranslation;
  final List<String>? artworkUrls;

  /// Kanji/kana reading track (furigana source), when the provider has one.
  final LyricsReading? reading;

  // Translation fields
  final String? language;
  final bool translation;
  final String? translationProvider;
  final String? translationContributor;

  /// Song page the translation came from, when the provider has one.
  final String? translationSourceUrl;

  /// Translation contributors. Null on older results;
  /// [effectiveTranslationContributors] falls back to
  /// [translationContributor].
  final List<LyricsCredit>? translationContributors;
  final LyricProviderType? sourceProvider;
  final bool translationInvalidatable;

  /// Set when a provider failed outright. Not lyrics, not selectable, not cached.
  final String? failureMessage;

  bool get isFailure =>
      failureMessage != null && failureMessage!.trim().isNotEmpty;

  static String? _clean(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static List<LyricsCredit> _credits(
    List<LyricsCredit>? list,
    String? legacyName,
    String? legacyUrl,
  ) {
    if (list != null) {
      final cleaned = [
        for (final credit in list)
          if (_clean(credit.name) != null)
            LyricsCredit(name: credit.name.trim(), url: _clean(credit.url)),
      ];
      if (cleaned.isNotEmpty) return cleaned;
    }
    final name = _clean(legacyName);
    if (name == null) return const [];
    return [LyricsCredit(name: name, url: _clean(legacyUrl))];
  }

  /// [contributors], or a single credit built from the legacy
  /// [contributor] / [contributorUrl] pair. Blank names are dropped.
  List<LyricsCredit> get effectiveContributors =>
      _credits(contributors, contributor, contributorUrl);

  static final _llmLegacyContributor = RegExp(
    r'^Model\s+(.*?),\s*Request Elapsed\b.*$',
  );

  /// Legacy [translationContributor] as a credit name. Drops the `unknown`
  /// sentinel older caches wrote and reduces the LLM
  /// `Model X, Request Elapsed Ns` note to the model name.
  static String? _legacyTranslationName(String? value) {
    final cleaned = _clean(value);
    if (cleaned == null || cleaned == 'unknown') return null;
    final llm = _llmLegacyContributor.firstMatch(cleaned);
    if (llm != null) return _clean(llm.group(1));
    return cleaned;
  }

  /// [translationContributors], or a single credit from the legacy
  /// [translationContributor]. Blank names are dropped.
  List<LyricsCredit> get effectiveTranslationContributors => _credits(
    translationContributors,
    _legacyTranslationName(translationContributor),
    null,
  );

  LyricsResult({
    required this.lyrics,
    required this.source,
    bool? isSynced,
    bool? isRichSync,
    this.writtenBy,
    this.composer,
    this.contributor,
    this.copyright,
    this.sourceUrl,
    this.contributorUrl,
    this.contributors,
    this.isPureMusic = false,
    this.metadata,
    this.language,
    this.translation = false,
    this.translationProvider,
    this.translationContributor,
    this.translationSourceUrl,
    this.translationContributors,
    this.rawTranslation,
    this.artworkUrls,
    this.reading,
    this.sourceProvider,
    this.translationInvalidatable = false,
    this.failureMessage,
  }) : isSynced = isSynced ?? _checkIfSynced(lyrics),
       isRichSync = isRichSync ?? _checkIfRichSynced(lyrics);

  LyricsResult trim() {
    if (lyrics.isEmpty) return this;

    List<Lyric> newLyrics = List<Lyric>.from(lyrics);
    bool changed = false;

    // Trim head
    while (newLyrics.isNotEmpty && newLyrics.first.text.trim().isEmpty) {
      newLyrics.removeAt(0);
      changed = true;
    }

    // Trim tail
    while (newLyrics.isNotEmpty && newLyrics.last.text.trim().isEmpty) {
      newLyrics.removeLast();
      changed = true;
    }

    // Merge continuous empty lines
    if (newLyrics.isNotEmpty) {
      final List<Lyric> compacted = [];
      bool lastWasEmpty = false;

      for (final lyric in newLyrics) {
        final isEmpty = lyric.text.trim().isEmpty;
        if (isEmpty) {
          if (!lastWasEmpty) {
            compacted.add(lyric);
            lastWasEmpty = true;
          } else {
            changed = true;
          }
        } else {
          compacted.add(lyric);
          lastWasEmpty = false;
        }
      }
      newLyrics = compacted;
    }

    if (changed) {
      return copyWith(lyrics: newLyrics);
    }
    return this;
  }

  LyricsResult copyWith({
    List<Lyric>? lyrics,
    String? source,
    bool? isSynced,
    bool? isRichSync,
    String? writtenBy,
    String? composer,
    String? contributor,
    String? copyright,
    String? sourceUrl,
    String? contributorUrl,
    List<LyricsCredit>? contributors,
    bool? isPureMusic,
    Map<String, String>? metadata,
    String? language,
    bool? translation,
    String? translationProvider,
    String? translationContributor,
    String? translationSourceUrl,
    List<LyricsCredit>? translationContributors,
    List<Map<String, String>>? rawTranslation,
    List<String>? artworkUrls,
    LyricsReading? reading,
    LyricProviderType? sourceProvider,
    bool? translationInvalidatable,
    String? failureMessage,
  }) {
    return LyricsResult(
      lyrics: lyrics ?? this.lyrics,
      source: source ?? this.source,
      isSynced: isSynced ?? this.isSynced,
      isRichSync: isRichSync ?? this.isRichSync,
      writtenBy: writtenBy ?? this.writtenBy,
      composer: composer ?? this.composer,
      contributor: contributor ?? this.contributor,
      copyright: copyright ?? this.copyright,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      contributorUrl: contributorUrl ?? this.contributorUrl,
      contributors: contributors ?? this.contributors,
      isPureMusic: isPureMusic ?? this.isPureMusic,
      metadata: metadata ?? this.metadata,
      language: language ?? this.language,
      translation: translation ?? this.translation,
      translationProvider: translationProvider ?? this.translationProvider,
      translationContributor:
          translationContributor ?? this.translationContributor,
      translationSourceUrl: translationSourceUrl ?? this.translationSourceUrl,
      translationContributors:
          translationContributors ?? this.translationContributors,
      rawTranslation: rawTranslation ?? this.rawTranslation,
      artworkUrls: artworkUrls ?? this.artworkUrls,
      reading: reading ?? this.reading,
      sourceProvider: sourceProvider ?? this.sourceProvider,
      translationInvalidatable:
          translationInvalidatable ?? this.translationInvalidatable,
      failureMessage: failureMessage ?? this.failureMessage,
    );
  }

  factory LyricsResult.failure({
    required String source,
    required String message,
    LyricProviderType? sourceProvider,
    bool translation = false,
    String? translationProvider,
  }) {
    return LyricsResult(
      lyrics: const [],
      source: source,
      isSynced: false,
      failureMessage: message,
      sourceProvider: sourceProvider,
      translation: translation,
      translationProvider: translationProvider,
    );
  }

  static bool _checkIfSynced(List<Lyric> lyrics) {
    if (lyrics.isEmpty) return false;
    if (lyrics.length == 1) return true;
    for (int i = 1; i < lyrics.length; i++) {
      if (lyrics[i].startTime != lyrics[i - 1].startTime) return true;
    }
    return false;
  }

  static bool _checkIfRichSynced(List<Lyric> lyrics) {
    if (lyrics.isEmpty) return false;
    for (final lyric in lyrics) {
      if (lyric.inlineParts != null && lyric.inlineParts!.isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  static LyricsResult empty() =>
      LyricsResult(lyrics: [], source: '', isSynced: false);

  Map<String, dynamic> toJson() => {
    'lyrics': lyrics.map((l) => l.toJson()).toList(),
    'source': source,
    'isSynced': isSynced,
    'isRichSync': isRichSync,
    'writtenBy': writtenBy,
    'composer': composer,
    'contributor': contributor,
    'copyright': copyright,
    if (sourceUrl != null) 'sourceUrl': sourceUrl,
    if (contributorUrl != null) 'contributorUrl': contributorUrl,
    if (contributors != null)
      'contributors': contributors!.map((c) => c.toJson()).toList(),
    'isPureMusic': isPureMusic,
    if (metadata != null) 'metadata': metadata,
    if (language != null) 'language': language,
    'translation': translation,
    if (translationProvider != null) 'translationProvider': translationProvider,
    if (translationContributor != null)
      'translationContributor': translationContributor,
    if (translationSourceUrl != null)
      'translationSourceUrl': translationSourceUrl,
    if (translationContributors != null)
      'translationContributors': translationContributors!
          .map((c) => c.toJson())
          .toList(),
    if (rawTranslation != null) 'rawTranslation': rawTranslation,
    if (artworkUrls != null) 'artworkUrls': artworkUrls,
    if (reading != null) 'reading': reading!.toJson(),
    if (sourceProvider != null) 'sourceProvider': sourceProvider!.name,
    'translationInvalidatable': translationInvalidatable,
  };

  factory LyricsResult.fromJson(Map<String, dynamic> json) => LyricsResult(
    lyrics: (json['lyrics'] as List)
        .map((l) => Lyric.fromJson(l as Map<String, dynamic>))
        .toList(),
    source: json['source'] as String,
    isSynced: json['isSynced'] as bool? ?? true,
    isRichSync: json['isRichSync'] as bool? ?? false,
    writtenBy: json['writtenBy'] as String?,
    composer: json['composer'] as String?,
    contributor: json['contributor'] as String?,
    copyright: json['copyright'] as String?,
    sourceUrl: json['sourceUrl'] as String?,
    contributorUrl: json['contributorUrl'] as String?,
    contributors: LyricsCredit.listFromJson(json['contributors']),
    isPureMusic: json['isPureMusic'] as bool? ?? false,
    metadata: json['metadata'] != null
        ? Map<String, String>.from(json['metadata'])
        : null,
    language: json['language'] as String?,
    translation: json['translation'] as bool? ?? false,
    translationProvider: json['translationProvider'] as String?,
    translationContributor: json['translationContributor'] as String?,
    translationSourceUrl: json['translationSourceUrl'] as String?,
    translationContributors: LyricsCredit.listFromJson(
      json['translationContributors'],
    ),
    rawTranslation: json['rawTranslation'] != null
        ? (json['rawTranslation'] as List)
              .map((e) => Map<String, String>.from(e as Map))
              .toList()
        : null,
    artworkUrls: json['artworkUrls'] != null
        ? List<String>.from(json['artworkUrls'])
        : null,
    reading: json['reading'] != null
        ? LyricsReading.fromJson(
            Map<String, dynamic>.from(json['reading'] as Map),
          )
        : null,
    sourceProvider: lyricProviderTypeFromName(
      json['sourceProvider'] as String?,
    ),
    translationInvalidatable:
        json['translationInvalidatable'] as bool? ?? false,
  );
}
