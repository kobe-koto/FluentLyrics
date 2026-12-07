import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/utils/richify_helper.dart';
import 'package:flutter_test/flutter_test.dart';

const _unisonUrl = 'https://unison.betterlyrics.org/song/abc';
const _curatorUrl = 'https://unison.betterlyrics.org/curator/k1';

LyricsResult _synced({String source = 'LRCLIB', String? sourceUrl}) =>
    LyricsResult(
      source: source,
      isSynced: true,
      sourceUrl: sourceUrl,
      contributor: sourceUrl == null ? null : 'boidu',
      contributorUrl: sourceUrl == null ? null : _curatorUrl,
      lyrics: [
        Lyric(
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 2),
          text: 'hello world',
        ),
      ],
    );

LyricsResult _rich({String source = 'Musixmatch', String? sourceUrl}) =>
    LyricsResult(
      source: source,
      isSynced: true,
      sourceUrl: sourceUrl,
      lyrics: [
        Lyric(
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 2),
          text: 'hello world',
          inlineParts: [
            LyricInlinePart(
              startTime: Duration(milliseconds: 1000),
              endTime: Duration(milliseconds: 1500),
              text: 'hello ',
            ),
            LyricInlinePart(
              startTime: Duration(milliseconds: 1500),
              endTime: Duration(milliseconds: 2000),
              text: 'world',
            ),
          ],
        ),
      ],
    );

void main() {
  test('Unison results are not eligible; other linked sources are', () {
    expect(RichifyHelper.isEligible(_synced()), isTrue);
    expect(
      RichifyHelper.isEligible(
        _synced(source: 'Unison', sourceUrl: _unisonUrl),
      ),
      isFalse,
    );
    // A song page link alone (Netease, QQ, ...) does not block Richify.
    expect(
      RichifyHelper.isEligible(
        _synced(
          source: 'Netease Music',
          sourceUrl: 'https://music.163.com/#/song?id=1',
        ),
      ),
      isTrue,
    );
  });

  test('a Unison source does not lend its timing without its credit', () {
    final target = _synced();
    final out = RichifyHelper.apply(
      syncedTarget: target,
      richSource: _rich(source: 'Unison', sourceUrl: _unisonUrl),
    );

    expect(identical(out, target), isTrue);
    expect(out.lyrics.single.inlineParts, isNull);
  });

  test('a Unison target is not relabelled as richified', () {
    final target = _synced(source: 'Unison', sourceUrl: _unisonUrl);
    final out = RichifyHelper.apply(syncedTarget: target, richSource: _rich());

    expect(out.source, 'Unison');
    expect(out.sourceUrl, _unisonUrl);
    expect(out.contributorUrl, _curatorUrl);
    expect(out.lyrics.single.inlineParts, isNull);
  });

  test('other providers still richify', () {
    final out = RichifyHelper.apply(
      syncedTarget: _synced(),
      richSource: _rich(),
    );

    expect(out.source, contains('Richified'));
    expect(out.lyrics.single.inlineParts, isNotEmpty);
  });
}
