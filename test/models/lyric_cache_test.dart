import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:fluent_lyrics/models/lyric_cache.dart';
import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/models/lyric_provider_type.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';

LyricsResult _unisonResult() => LyricsResult(
  lyrics: [
    Lyric(
      startTime: const Duration(seconds: 1),
      endTime: const Duration(seconds: 2),
      text: 'Hello world',
      inlineParts: [
        LyricInlinePart(
          startTime: const Duration(seconds: 1),
          endTime: const Duration(milliseconds: 1500),
          text: 'Hello ',
        ),
        LyricInlinePart(
          startTime: const Duration(milliseconds: 1500),
          endTime: const Duration(seconds: 2),
          text: 'world',
        ),
      ],
      backgroundParts: [
        LyricInlinePart(
          startTime: const Duration(milliseconds: 1800),
          endTime: const Duration(milliseconds: 2100),
          text: '(oh ',
        ),
        LyricInlinePart(
          startTime: const Duration(milliseconds: 2100),
          endTime: const Duration(milliseconds: 2600),
          text: 'yeah)',
        ),
      ],
    ),
    Lyric(
      startTime: const Duration(seconds: 3),
      endTime: const Duration(seconds: 4),
      text: 'No background',
    ),
  ],
  source: 'Unison',
  sourceProvider: LyricProviderType.unison,
  contributor: 'boidu',
  sourceUrl: 'https://unison.betterlyrics.org/song/Ugr4KKK_SqY',
  contributorUrl: 'https://unison.betterlyrics.org/curator/abc123',
);

void _expectAttribution(LyricsResult result) {
  expect(result.source, 'Unison');
  expect(result.sourceProvider, LyricProviderType.unison);
  expect(result.contributor, 'boidu');
  expect(result.sourceUrl, 'https://unison.betterlyrics.org/song/Ugr4KKK_SqY');
  expect(
    result.contributorUrl,
    'https://unison.betterlyrics.org/curator/abc123',
  );
  expect(result.isRichSync, isTrue);
  final first = result.lyrics.first;
  expect(first.text, 'Hello world');
  expect(first.inlineParts!.map((p) => p.text), ['Hello ', 'world']);
  expect(first.backgroundParts!.map((p) => p.text), ['(oh ', 'yeah)']);
  expect(first.backgroundText, '(oh yeah)');
  expect(first.backgroundParts!.first.startTime.inMilliseconds, 1800);
  expect(first.backgroundParts!.last.endTime.inMilliseconds, 2600);
  expect(first.effectiveEndTime!.inMilliseconds, 2600);
  expect(result.lyrics.last.backgroundParts, isNull);
}

const _curator = 'https://unison.betterlyrics.org/curator/abc123';

const _credits = [
  LyricsCredit(name: 'boidu', url: _curator),
  LyricsCredit(name: 'second'),
];

LyricsResult _neteaseTranslation() => LyricsResult(
  lyrics: const [],
  source: 'Netease Music',
  translation: true,
  language: 'zh_CN',
  translationProvider: 'Netease Music',
  translationContributor: 'Vanilla_haruka',
  translationSourceUrl: 'https://music.163.com/#/song?id=536622304',
  translationContributors: const [
    LyricsCredit(
      name: 'Vanilla_haruka',
      url: 'https://music.163.com/#/user/home?id=93746501',
    ),
  ],
  rawTranslation: const [
    {'original': 'a', 'translated': 'b'},
  ],
);

void _expectTranslationCredit(LyricsResult result) {
  expect(
    result.translationSourceUrl,
    'https://music.163.com/#/song?id=536622304',
  );
  expect(result.effectiveTranslationContributors, const [
    LyricsCredit(
      name: 'Vanilla_haruka',
      url: 'https://music.163.com/#/user/home?id=93746501',
    ),
  ]);
}

/// Host libisar shipped by isar_community_flutter_libs, when this platform
/// has one there.
Future<String?> _hostIsarLibrary() async {
  if (Abi.current() != Abi.linuxX64) return null;
  final config = File('.dart_tool/package_config.json');
  if (!config.existsSync()) return null;
  final packages = (jsonDecode(config.readAsStringSync()) as Map)['packages'];
  for (final package in packages as List) {
    if (package['name'] != 'isar_community_flutter_libs') continue;
    final root = config.absolute.uri.resolve(
      (package['rootUri'] as String).replaceFirst(RegExp(r'/?$'), '/'),
    );
    final file = File.fromUri(root.resolve('linux/libisar.so'));
    return file.existsSync() ? file.path : null;
  }
  return null;
}

void main() {
  test('Lyric JSON omits backgroundParts when null', () {
    final plain = Lyric(startTime: Duration.zero, text: 'a');
    expect(plain.toJson().containsKey('backgroundParts'), isFalse);
    final back = Lyric.fromJson(plain.toJson());
    expect(back.backgroundParts, isNull);
    expect(back.backgroundText, '');
  });

  test('Lyric.copyWith keeps and clears fields', () {
    final line = _unisonResult().lyrics.first.copyWith(translation: 'x');
    expect(line.backgroundParts, hasLength(2));
    expect(line.translation, 'x');
    final cleared = line.copyWith(inlineParts: null, endTime: null);
    expect(cleared.inlineParts, isNull);
    expect(cleared.endTime, isNull);
    expect(cleared.backgroundParts, hasLength(2));
    expect(cleared.text, 'Hello world');
  });

  test('attribution links survive copyWith and JSON', () {
    final result = _unisonResult();
    _expectAttribution(result.copyWith(source: 'Unison'));
    _expectAttribution(LyricsResult.fromJson(result.toJson()));
  });

  test('contributor lists survive JSON, copyWith and LyricCache', () {
    final result = _unisonResult().copyWith(contributors: _credits);
    expect(result.copyWith(source: 'x').contributors, _credits);
    expect(LyricsResult.fromJson(result.toJson()).contributors, _credits);
    expect(
      LyricCache.fromLyricsResult('id', result).toLyricsResult().contributors,
      _credits,
    );
    expect(result.effectiveContributors, _credits);
  });

  test('legacy contributor fields fall back to a single credit', () {
    final legacy = LyricsResult.fromJson({
      'lyrics': [],
      'source': 'Unison',
      'contributor': 'boidu',
      'contributorUrl': _curator,
    });
    expect(legacy.contributors, isNull);
    expect(legacy.effectiveContributors, const [
      LyricsCredit(name: 'boidu', url: _curator),
    ]);
    final llm = LyricsResult.fromJson({
      'lyrics': [],
      'source': 'LLM Translation',
      'translation': true,
      'translationProvider': 'LLM Translation',
      'translationContributor': 'gpt-x',
    });
    expect(llm.effectiveTranslationContributors, const [
      LyricsCredit(name: 'gpt-x'),
    ]);
    expect(
      LyricsResult(lyrics: const [], source: 'LRCLIB').effectiveContributors,
      isEmpty,
    );
    final blanks = LyricsResult(
      lyrics: const [],
      source: 'x',
      contributor: 'legacy',
      contributors: const [LyricsCredit(name: '  ')],
    );
    expect(blanks.effectiveContributors, const [LyricsCredit(name: 'legacy')]);
  });

  test('translation credit survives JSON and TranslationCache', () {
    final result = _neteaseTranslation();
    _expectTranslationCredit(LyricsResult.fromJson(result.toJson()));
    _expectTranslationCredit(
      TranslationCache.fromLyricsResult('t', result).toLyricsResult(),
    );
    _expectTranslationCredit(
      result.copyWith(translationProvider: 'Netease Music (cached)'),
    );
  });

  test('a contributor-less translation stays uncredited after caching', () {
    final bundled = LyricsResult(
      lyrics: const [],
      source: 'QQ Music',
      translation: true,
      translationProvider: 'QQ Music',
      translationSourceUrl: 'https://y.qq.com/n/ryqq/songDetail/x',
    );
    final emptyList = LyricsResult(
      lyrics: const [],
      source: 'Musixmatch',
      translation: true,
      translationProvider: 'Musixmatch',
      translationContributors: const [],
    );
    for (final result in [bundled, emptyList]) {
      expect(result.effectiveTranslationContributors, isEmpty);
      final cached = TranslationCache.fromLyricsResult('t', result);
      expect(cached.translationContributor, isNull);
      expect(cached.toLyricsResult().effectiveTranslationContributors, isEmpty);
    }
    // Rows written before the fix carry the 'unknown' sentinel.
    final legacy = TranslationCache.fromLyricsResult('t', bundled)
      ..translationContributor = 'unknown';
    expect(legacy.toLyricsResult().effectiveTranslationContributors, isEmpty);
  });

  test('a legacy LLM contributor note credits only the model', () {
    final legacy = LyricsResult.fromJson({
      'lyrics': [],
      'source': 'LLM Translation',
      'translation': true,
      'translationProvider': 'LLM Translation',
      'translationContributor': 'Model gpt-4o, Request Elapsed 3.2s',
    });
    expect(legacy.effectiveTranslationContributors, const [
      LyricsCredit(name: 'gpt-4o'),
    ]);
    final blankModel = LyricsResult(
      lyrics: const [],
      source: 'LLM Translation',
      translation: true,
      translationProvider: 'LLM Translation',
      translationContributor: 'Model , Request Elapsed 1.0s',
      translationContributors: const [LyricsCredit(name: '')],
    );
    expect(blankModel.effectiveTranslationContributors, isEmpty);
  });

  test('attribution links survive the LyricCache conversion', () {
    final cache = LyricCache.fromLyricsResult('id', _unisonResult());
    expect(cache.sourceUrl, isNotNull);
    expect(cache.contributorUrl, isNotNull);
    _expectAttribution(cache.toLyricsResult());
  });

  test('attribution links round-trip through the Isar schema', () async {
    final library = await _hostIsarLibrary();
    if (library == null) {
      markTestSkipped('No host libisar for this platform');
      return;
    }
    await Isar.initializeIsarCore(libraries: {Abi.current(): library});
    final dir = await Directory.systemTemp.createTemp('lyric_cache_test');
    final isar = await Isar.open(
      [LyricCacheSchema, TranslationCacheSchema],
      directory: dir.path,
      name: 'lyric_cache_test',
    );
    try {
      await isar.writeTxn(() async {
        await isar.lyricCaches.put(
          LyricCache.fromLyricsResult('unison-id', _unisonResult()),
        );
        await isar.lyricCaches.put(
          LyricCache.fromLyricsResult(
            'list-id',
            _unisonResult().copyWith(contributors: _credits),
          ),
        );
        await isar.translationCaches.put(
          TranslationCache.fromLyricsResult('trans-id', _neteaseTranslation()),
        );
      });
      final stored = await isar.lyricCaches
          .filter()
          .cacheIdEqualTo('unison-id')
          .findFirst();
      expect(stored, isNotNull);
      _expectAttribution(stored!.toLyricsResult());
      // A row written without the list still loads via the legacy pair.
      expect(stored.contributors, isNull);
      expect(stored.toLyricsResult().effectiveContributors, const [
        LyricsCredit(name: 'boidu', url: _curator),
      ]);
      final listed = await isar.lyricCaches
          .filter()
          .cacheIdEqualTo('list-id')
          .findFirst();
      expect(listed!.toLyricsResult().contributors, _credits);
      final trans = await isar.translationCaches
          .filter()
          .cacheIdEqualTo('trans-id')
          .findFirst();
      _expectTranslationCredit(trans!.toLyricsResult());
    } finally {
      await isar.close(deleteFromDisk: true);
      await dir.delete(recursive: true);
    }
  });
}
