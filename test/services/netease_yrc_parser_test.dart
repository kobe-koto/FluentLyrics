import 'package:fluent_lyrics/models/lyric_model.dart';
import 'package:fluent_lyrics/services/providers/netease_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('song page and user credit helpers', () {
    expect(
      NeteaseService.songPageUrl('536622304'),
      'https://music.163.com/#/song?id=536622304',
    );
    expect(
      NeteaseService.userCredits({
        'nickname': 'Vanilla_haruka',
        'userid': 93746501,
      }),
      const [
        LyricsCredit(
          name: 'Vanilla_haruka',
          url: 'https://music.163.com/#/user/home?id=93746501',
        ),
      ],
    );
    expect(NeteaseService.userCredits({'nickname': 'anon'}), const [
      LyricsCredit(name: 'anon'),
    ]);
    expect(NeteaseService.userCredits(null), isNull);
    expect(NeteaseService.userCredits({'userid': 1}), isNull);
  });

  test('parses word timings and a line without word tags', () {
    final lyrics = NeteaseYrcParser.parse('''
[1000,1800](1000,400,0)hel(1400,500,0)lo
[3000,500]just text
''');

    expect(lyrics, hasLength(2));
    expect(lyrics[0].text, 'hello');
    expect(lyrics[0].startTime, const Duration(milliseconds: 1000));
    expect(lyrics[0].endTime, const Duration(milliseconds: 2800));
    expect(lyrics[0].inlineParts!.map((part) => part.text), ['hel', 'lo']);
    expect(
      lyrics[0].inlineParts![0].endTime,
      const Duration(milliseconds: 1400),
    );
    expect(lyrics[1].text, 'just text');
    expect(lyrics[1].inlineParts, isNull);
  });
}
