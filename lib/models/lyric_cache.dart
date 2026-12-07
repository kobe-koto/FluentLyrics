import 'package:isar_community/isar.dart';

import 'lyric_model.dart';
import 'lyric_provider_type.dart';

part 'lyric_cache.g.dart';

@Collection()
class LyricCache {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String cacheId;

  late String source;
  String? sourceProvider;
  late bool isSynced;
  late bool isRichSync;
  String? writtenBy;
  String? composer;
  String? contributor;
  String? copyright;
  String? sourceUrl;
  String? contributorUrl;

  /// Lyrics contributors. Null on rows written before this field existed.
  List<CreditItem>? contributors;
  List<String>? artworkUrls;
  late bool isPureMusic;
  late List<LyricItem> lyrics;

  LyricsResult toLyricsResult() {
    return LyricsResult(
      lyrics: lyrics
          .map(
            (l) => Lyric(
              startTime: Duration(milliseconds: l.startTimeMs),
              endTime: l.endTimeMs != null
                  ? Duration(milliseconds: l.endTimeMs!)
                  : null,
              text: l.text,
              inlineParts: _partsFromItems(l.inlineParts),
              backgroundParts: _partsFromItems(l.backgroundParts),
            ),
          )
          .toList(),
      source: source,
      sourceProvider:
          lyricProviderTypeFromName(sourceProvider) ??
          lyricProviderTypeFromSource(source),
      isSynced: isSynced,
      isRichSync: isRichSync,
      writtenBy: writtenBy,
      composer: composer,
      contributor: contributor,
      copyright: copyright,
      sourceUrl: sourceUrl,
      contributorUrl: contributorUrl,
      contributors: _creditsFromItems(contributors),
      isPureMusic: isPureMusic,
      artworkUrls: artworkUrls,
    );
  }

  static LyricCache fromLyricsResult(String cacheId, LyricsResult result) {
    final cache = LyricCache();
    cache.cacheId = cacheId;
    cache.source = result.source;
    cache.sourceProvider = result.sourceProvider?.name;
    cache.isSynced = result.isSynced;
    cache.isRichSync = result.isRichSync;
    cache.writtenBy = result.writtenBy;
    cache.composer = result.composer;
    cache.contributor = result.contributor;
    cache.copyright = result.copyright;
    cache.sourceUrl = result.sourceUrl;
    cache.contributorUrl = result.contributorUrl;
    cache.contributors = _itemsFromCredits(result.contributors);
    cache.isPureMusic = result.isPureMusic;
    cache.artworkUrls = result.artworkUrls;
    cache.lyrics = result.lyrics
        .map(
          (l) => LyricItem()
            ..startTimeMs = l.startTime.inMilliseconds
            ..endTimeMs = l.endTime?.inMilliseconds
            ..text = l.text
            ..inlineParts = _itemsFromParts(l.inlineParts)
            ..backgroundParts = _itemsFromParts(l.backgroundParts),
        )
        .toList();
    return cache;
  }
}

List<LyricInlinePart>? _partsFromItems(List<LyricItemInlinePart>? items) =>
    items
        ?.map(
          (p) => LyricInlinePart(
            startTime: Duration(milliseconds: p.startTimeMs),
            endTime: Duration(milliseconds: p.endTimeMs),
            text: p.text,
          ),
        )
        .toList();

List<LyricsCredit>? _creditsFromItems(List<CreditItem>? items) =>
    items?.map((c) => LyricsCredit(name: c.name, url: c.url)).toList();

List<CreditItem>? _itemsFromCredits(List<LyricsCredit>? credits) => credits
    ?.map(
      (c) => CreditItem()
        ..name = c.name
        ..url = c.url,
    )
    .toList();

List<LyricItemInlinePart>? _itemsFromParts(List<LyricInlinePart>? parts) =>
    parts
        ?.map(
          (p) => LyricItemInlinePart()
            ..startTimeMs = p.startTime.inMilliseconds
            ..endTimeMs = p.endTime.inMilliseconds
            ..text = p.text,
        )
        .toList();

@Collection()
class TranslationCache {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String cacheId;

  late String source;
  String? sourceProvider;
  late String translationProvider;
  late String? translationContributor;

  /// Song page of the translation. Null on older rows.
  String? translationSourceUrl;

  /// Translation contributors. Null on older rows.
  List<CreditItem>? translationContributors;
  late String language;
  late bool translationInvalidatable;
  late List<TranslationItem> lyrics;
  late List<RawTranslationPair>? rawTranslation;

  LyricsResult toLyricsResult() {
    return LyricsResult(
      lyrics: lyrics
          .map(
            (l) => Lyric(
              startTime: Duration(milliseconds: l.startTimeMs),
              endTime: l.endTimeMs != null
                  ? Duration(milliseconds: l.endTimeMs!)
                  : null,
              text: l.text,
            ),
          )
          .toList(),
      rawTranslation: rawTranslation
          ?.map(
            (e) => {
              'original': e.original ?? '',
              'translated': e.translated ?? '',
            },
          )
          .toList(),
      source: source,
      sourceProvider: lyricProviderTypeFromName(sourceProvider),
      language: language,
      translation: true,
      translationProvider: translationProvider,
      translationContributor: translationContributor,
      translationSourceUrl: translationSourceUrl,
      translationContributors: _creditsFromItems(translationContributors),
      translationInvalidatable: translationInvalidatable,
    );
  }

  static TranslationCache fromLyricsResult(
    String cacheId,
    LyricsResult result,
  ) {
    return TranslationCache()
      ..cacheId = cacheId
      ..source = result.source
      ..sourceProvider = result.sourceProvider?.name
      ..translationProvider = result.translationProvider ?? 'unknown'
      ..translationContributor = result.translationContributor
      ..translationSourceUrl = result.translationSourceUrl
      ..translationContributors = _itemsFromCredits(
        result.translationContributors,
      )
      ..language = result.language ?? 'en'
      ..translationInvalidatable = result.translationInvalidatable
      ..lyrics = result.lyrics
          .map(
            (l) => TranslationItem()
              ..startTimeMs = l.startTime.inMilliseconds
              ..endTimeMs = l.endTime?.inMilliseconds
              ..text = l.text,
          )
          .toList()
      ..rawTranslation = result.rawTranslation
          ?.map(
            (e) => RawTranslationPair()
              ..original = e['original']
              ..translated = e['translated'],
          )
          .toList();
  }
}

/// Persisted [LyricsCredit].
@embedded
class CreditItem {
  late String name;
  String? url;
}

@embedded
class RawTranslationPair {
  String? original;
  String? translated;
}

@embedded
class LyricItem {
  late int startTimeMs;
  int? endTimeMs;
  late String text;
  List<LyricItemInlinePart>? inlineParts;

  /// Background-vocal parts (sub line), see [Lyric.backgroundParts].
  List<LyricItemInlinePart>? backgroundParts;
}

@embedded
class LyricItemInlinePart {
  late int startTimeMs;
  late int endTimeMs;
  late String text;
}

@embedded
class TranslationItem {
  late int startTimeMs;
  int? endTimeMs;
  late String text;
}

/// Persisted kanji/kana reading track (furigana source) for a track.
@Collection()
class ReadingCache {
  Id id = Isar.autoIncrement;

  @Index(unique: true, replace: true)
  late String cacheId;

  String? source;
  String? sourceProvider;
  String? lineType;
  String? kanaRaw;
  late List<ReadingItem> lines;

  LyricsReading toReading() =>
      _readingFrom(lineType: lineType, kanaRaw: kanaRaw, lines: lines);

  static ReadingCache fromReading(
    String cacheId,
    LyricsReading reading, {
    String? source,
    String? sourceProvider,
  }) {
    return ReadingCache()
      ..cacheId = cacheId
      ..source = source
      ..sourceProvider = sourceProvider
      ..lineType = reading.lineType?.name
      ..kanaRaw = reading.kanaRaw
      ..lines = reading.lines
          .map(
            (l) => ReadingItem()
              ..startTimeMs = l.startTime.inMilliseconds
              ..endTimeMs = l.endTime?.inMilliseconds
              ..text = l.text,
          )
          .toList();
  }
}

/// Candidate reading tracks (e.g. the romanized track of another provider)
/// for the same track, kept apart from the selected one.
@Collection()
class ReadingCandidateCache {
  Id id = Isar.autoIncrement;

  @Index()
  late String cacheId;

  String? source;
  String? sourceProvider;
  String? lineType;
  String? kanaRaw;
  late List<ReadingItem> lines;

  LyricsReading toReading() =>
      _readingFrom(lineType: lineType, kanaRaw: kanaRaw, lines: lines);

  static ReadingCandidateCache fromReading(
    String cacheId,
    LyricsReading reading, {
    String? source,
    String? sourceProvider,
  }) {
    final base = ReadingCache.fromReading(
      cacheId,
      reading,
      source: source,
      sourceProvider: sourceProvider,
    );
    return ReadingCandidateCache()
      ..cacheId = base.cacheId
      ..source = base.source
      ..sourceProvider = base.sourceProvider
      ..lineType = base.lineType
      ..kanaRaw = base.kanaRaw
      ..lines = base.lines;
  }
}

@embedded
class ReadingItem {
  late int startTimeMs;
  int? endTimeMs;
  late String text;
}

LyricsReading _readingFrom({
  String? lineType,
  String? kanaRaw,
  required List<ReadingItem> lines,
}) => LyricsReading(
  lineType: switch (lineType) {
    'kana' => LyricsReadingType.kana,
    'romaji' => LyricsReadingType.romaji,
    _ => null,
  },
  lines: lines
      .map(
        (l) => Lyric(
          startTime: Duration(milliseconds: l.startTimeMs),
          endTime: l.endTimeMs != null
              ? Duration(milliseconds: l.endTimeMs!)
              : null,
          text: l.text,
        ),
      )
      .toList(),
  kanaRaw: kanaRaw,
);
