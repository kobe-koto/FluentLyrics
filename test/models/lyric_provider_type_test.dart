import 'package:fluent_lyrics/constants/app_defaults.dart';
import 'package:fluent_lyrics/i18n/strings.g.dart';
import 'package:fluent_lyrics/models/lyric_provider_type.dart';
import 'package:fluent_lyrics/services/lyrics_source_registry.dart';

import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unison maps from its source label, cached or not', () {
    expect(lyricProviderTypeFromSource('Unison'), LyricProviderType.unison);
    expect(
      lyricProviderTypeFromSource('Unison (cached)'),
      LyricProviderType.unison,
    );
    expect(lyricProviderTypeFromName('unison'), LyricProviderType.unison);
  });

  test('unison metadata, website and localized name', () async {
    final unison = LyricProviderType.unison;
    expect(unison.metadata['name'], 'Unison');
    expect(unison.metadata['color'], const Color(0xFFF20C32));
    expect(unison.websiteUrl, 'https://unison.betterlyrics.org/');
    expect(unison.logoAsset, 'assets/provider_logos/unison.svg');
    for (final locale in AppLocale.values) {
      await LocaleSettings.setLocale(locale);
      expect(unison.localizedName(t), 'Unison');
    }
    await LocaleSettings.setLocale(AppLocale.en);
  });

  test('unison declares plain, line and inline sync without extras', () {
    final capabilities = declaredCapabilitiesFor(LyricProviderType.unison);
    expect(capabilities.syncLevels, {
      LyricsSyncLevel.plain,
      LyricsSyncLevel.line,
      LyricsSyncLevel.inline,
    });
    expect(capabilities.bundledTranslation, isFalse);
    expect(capabilities.onDemandTranslation, isFalse);
    expect(capabilities.readings, isEmpty);
  });

  test('unison sits after lrclib and is not enabled by default', () {
    final priority = AppDefaults.providerPriority;
    final index = priority.indexOf(LyricProviderType.unison);
    expect(index, priority.indexOf(LyricProviderType.lrclib) + 1);
    expect(index, greaterThanOrEqualTo(AppDefaults.enabledProviderCount));
  });
}
