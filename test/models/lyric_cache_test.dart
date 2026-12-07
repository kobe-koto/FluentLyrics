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
      [LyricCacheSchema],
      directory: dir.path,
      name: 'lyric_cache_test',
    );
    try {
      await isar.writeTxn(() async {
        await isar.lyricCaches.put(
          LyricCache.fromLyricsResult('unison-id', _unisonResult()),
        );
      });
      final stored = await isar.lyricCaches
          .filter()
          .cacheIdEqualTo('unison-id')
          .findFirst();
      expect(stored, isNotNull);
      _expectAttribution(stored!.toLyricsResult());
    } finally {
      await isar.close(deleteFromDisk: true);
      await dir.delete(recursive: true);
    }
  });
}
