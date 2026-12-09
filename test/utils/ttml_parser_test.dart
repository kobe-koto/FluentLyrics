import 'package:fluent_lyrics/utils/ttml_parser.dart';
import 'package:flutter_test/flutter_test.dart';

const _head =
    '<tt xmlns="http://www.w3.org/ns/ttml" '
    'xmlns:ttm="http://www.w3.org/ns/ttml#metadata" '
    'xmlns:itunes="http://music.apple.com/lyric-ttml-internal" '
    'itunes:timing="Word"><head><metadata>'
    '<ttm:agent xml:id="v1" type="person"/></metadata></head>'
    '<body dur="4:09.452"><div>';
const _tail = '</div></body></tt>';

String _doc(String paragraphs) => '$_head$paragraphs$_tail';

void main() {
  group('parseTime', () {
    test('clock forms', () {
      expect(TtmlParser.parseTime('1:02:03.250')!.inMilliseconds, 3723250);
      expect(TtmlParser.parseTime('2:30.140')!.inMilliseconds, 150140);
      expect(TtmlParser.parseTime('12.5')!.inMilliseconds, 12500);
      expect(TtmlParser.parseTime('0:10.5')!.inMilliseconds, 10500);
    });

    test('offset forms', () {
      expect(TtmlParser.parseTime('12.5s')!.inMilliseconds, 12500);
      expect(TtmlParser.parseTime('1500ms')!.inMilliseconds, 1500);
      expect(TtmlParser.parseTime('1.2m')!.inMilliseconds, 72000);
      expect(TtmlParser.parseTime('0.5h')!.inMilliseconds, 1800000);
    });

    test('invalid input returns null', () {
      expect(TtmlParser.parseTime(null), isNull);
      expect(TtmlParser.parseTime(''), isNull);
      expect(TtmlParser.parseTime('abc'), isNull);
      expect(TtmlParser.parseTime('1:2:3:4'), isNull);
      expect(TtmlParser.parseTime('10f'), isNull);
    });
  });

  test('word timing keeps spaces on the preceding part', () {
    final lines = TtmlParser.parse(
      _doc(
        '<p begin="2:30.140" end="2:31.738" ttm:agent="v1">'
        '<span begin="2:30.140" end="2:30.424">Step</span> '
        '<span begin="2:30.424" end="2:30.638">out</span> '
        '<span begin="2:31.363" end="2:31.738">door</span></p>',
      ),
    );

    expect(lines, hasLength(1));
    final line = lines.single;
    expect(line.text, 'Step out door');
    expect(line.startTime.inMilliseconds, 150140);
    expect(line.endTime!.inMilliseconds, 151738);
    expect(line.inlineParts!.map((p) => p.text), ['Step ', 'out ', 'door']);
    expect(line.inlineParts!.map((p) => p.text).join(), line.text);
    expect(line.inlineParts![1].startTime.inMilliseconds, 150424);
    expect(line.inlineParts![1].endTime.inMilliseconds, 150638);
  });

  test('adjacent syllables stay joined without a space', () {
    final line = TtmlParser.parse(
      _doc(
        '<p begin="1.0" end="3.0">'
        '<span begin="1.0" end="1.5">No</span>'
        '<span begin="1.5" end="2.0">thing</span> '
        '<span begin="2.0" end="3.0">but</span></p>',
      ),
    ).single;

    expect(line.text, 'Nothing but');
    expect(line.inlineParts!.map((p) => p.text), ['No', 'thing ', 'but']);
  });

  test('line-synced paragraphs have no inline parts and decode entities', () {
    final lines = TtmlParser.parse(
      _doc(
        '<p begin="0:14.325" end="0:18.389">You &amp; me<br/>now</p>'
        '<p begin="0:10.500" end="0:14.086">See,   right\n now</p>',
      ),
    );

    expect(lines.map((l) => l.text), ['See, right now', 'You & me now']);
    expect(lines.first.startTime.inMilliseconds, 10500);
    expect(lines.every((l) => l.inlineParts == null), isTrue);
  });

  test('background vocals go to their own track, translations are dropped', () {
    final line = TtmlParser.parse(
      _doc(
        '<p begin="1.0" end="4.0">'
        '<span begin="1.0" end="2.0">Hello</span>'
        '<span ttm:role="x-bg">'
        '<span begin="2.0" end="2.5">(oh</span> '
        '<span begin="2.5" end="3.0">yeah)</span></span>'
        '<span ttm:role="x-translation" xml:lang="zh">你好</span>'
        '<span ttm:role="x-roman">haro</span></p>',
      ),
    ).single;

    expect(line.text, 'Hello');
    expect(line.inlineParts!.map((p) => p.text), ['Hello']);
    expect(line.backgroundParts!.map((p) => p.text), ['(oh ', 'yeah)']);
    expect(line.backgroundText, '(oh yeah)');
    expect(line.backgroundParts!.first.startTime.inMilliseconds, 2000);
  });

  test('Unison sub line: main words and x-bg words split', () {
    final line = TtmlParser.parse(
      _doc(
        '<p begin="10.0" end="12.0">'
        '<span begin="10.0" end="10.3">I</span> '
        '<span begin="10.3" end="10.6">feel</span> '
        '<span begin="10.6" end="11.0">like</span> '
        '<span begin="11.0" end="12.0">Nicole</span>'
        '<span ttm:role="x-bg">'
        '<span begin="11.5" end="11.8">(I</span> '
        '<span begin="11.8" end="12.2">feel</span> '
        '<span begin="12.2" end="12.9">like)</span></span></p>',
      ),
    ).single;

    expect(line.text, 'I feel like Nicole');
    expect(line.inlineParts!.map((p) => p.text), [
      'I ',
      'feel ',
      'like ',
      'Nicole',
    ]);
    expect(line.inlineParts!.map((p) => p.text).join(), line.text);
    expect(line.backgroundParts!.map((p) => p.text), ['(I ', 'feel ', 'like)']);
    expect(line.backgroundText, '(I feel like)');
    expect(line.startTime.inMilliseconds, 10000);
    expect(line.endTime!.inMilliseconds, 12000);
    expect(line.effectiveEndTime!.inMilliseconds, 12900);
  });

  test('a timed x-bg span without timed children is one part', () {
    final line = TtmlParser.parse(
      _doc(
        '<p begin="1.0" end="3.0">'
        '<span begin="1.0" end="2.0">Go</span>'
        '<span ttm:role="x-bg" begin="2.0" end="3.5">(go go)</span></p>',
      ),
    ).single;

    expect(line.text, 'Go');
    expect(line.backgroundParts, hasLength(1));
    expect(line.backgroundParts!.single.text, '(go go)');
    expect(line.backgroundParts!.single.endTime.inMilliseconds, 3500);
  });

  test('nested x-bg wrappers keep their timed spans', () {
    final line = TtmlParser.parse(
      _doc(
        '<p begin="1.0" end="3.0">'
        '<span begin="1.0" end="2.0">Hi</span>'
        '<span ttm:role="x-bg"><span>'
        '<span begin="2.0" end="2.4">(a</span>'
        '<span begin="2.4" end="2.8">b)</span>'
        '</span></span></p>',
      ),
    ).single;

    expect(line.text, 'Hi');
    expect(line.backgroundParts!.map((p) => p.text), ['(a', 'b)']);
    expect(line.backgroundText, '(ab)');
  });

  test('untimed background text is one zero-timed part', () {
    final line = TtmlParser.parse(
      _doc(
        '<p begin="1.0" end="3.0">Main words'
        '<span ttm:role="x-bg"> (echo) </span></p>',
      ),
    ).single;

    expect(line.text, 'Main words');
    expect(line.inlineParts, isNull);
    expect(line.backgroundText, '(echo)');
    expect(line.backgroundParts!.single.startTime, Duration.zero);
    expect(line.backgroundParts!.single.endTime, Duration.zero);
    expect(line.effectiveEndTime!.inMilliseconds, 3000);
  });

  test('a background-only line is promoted to the main line', () {
    final lines = TtmlParser.parse(
      _doc(
        '<p begin="5.0" end="6.0"><span ttm:role="x-bg">'
        '<span begin="5.0" end="5.5">(ooh</span> '
        '<span begin="5.5" end="6.0">ahh)</span></span></p>'
        '<p><span ttm:role="x-bg">'
        '<span begin="7.0" end="8.0">(la)</span></span></p>',
      ),
    );

    expect(lines, hasLength(2));
    expect(lines[0].text, '(ooh ahh)');
    expect(lines[0].inlineParts!.map((p) => p.text), ['(ooh ', 'ahh)']);
    expect(lines[0].backgroundParts, isNull);
    expect(lines[1].text, '(la)');
    expect(lines[1].startTime.inMilliseconds, 7000);
    expect(lines[1].endTime!.inMilliseconds, 8000);
    expect(lines[1].backgroundParts, isNull);
  });

  test('missing begin and end come from the union of both tracks', () {
    final line = TtmlParser.parse(
      _doc(
        '<p><span begin="2.0" end="3.0">late</span>'
        '<span ttm:role="x-bg">'
        '<span begin="1.5" end="4.0">(early)</span></span></p>',
      ),
    ).single;

    expect(line.startTime.inMilliseconds, 1500);
    expect(line.endTime!.inMilliseconds, 4000);
  });

  test('lines without background parts are unchanged', () {
    final line = TtmlParser.parse(
      _doc(
        '<p begin="1.0" end="2.0">'
        '<span begin="1.0" end="2.0">plain</span></p>',
      ),
    ).single;

    expect(line.backgroundParts, isNull);
    expect(line.backgroundText, '');
    expect(line.effectiveEndTime, line.endTime);
  });

  test('offset times, missing line end and missing begin', () {
    final lines = TtmlParser.parse(
      _doc(
        '<p begin="1500ms"><span begin="1.5s" end="2s">a</span></p>'
        '<p><span begin="3s" end="4s">b</span></p>'
        '<p>untimed</p>',
      ),
    );

    expect(lines.map((l) => l.text), ['a', 'b']);
    expect(lines[0].startTime.inMilliseconds, 1500);
    expect(lines[0].endTime!.inMilliseconds, 3000);
    expect(lines[1].startTime.inMilliseconds, 3000);
    expect(lines[1].endTime!.inMilliseconds, 4000);
  });

  test('malformed input returns an empty list', () {
    expect(TtmlParser.parse('<tt><body><p begin="1.0">oops'), isEmpty);
    expect(TtmlParser.parse('not xml at all'), isEmpty);
    expect(TtmlParser.parse(''), isEmpty);
  });

  // Two lines of "Die With a Smile" (Lady Gaga & Bruno Mars) as Unison serves
  // them: a duet answer starts while the previous line is still sung.
  test('an overlapping line end is kept instead of clipped', () {
    final lines = TtmlParser.parse(
      _doc(
        '<p begin="1:41.419" end="1:46.107" ttm:agent="v1">'
        '<span begin="1:41.419" end="1:41.589">And</span> '
        '<span begin="1:41.589" end="1:41.972">our</span> '
        '<span begin="1:41.972" end="1:42.433">love\'s</span> '
        '<span begin="1:42.526" end="1:42.743">the</span> '
        '<span begin="1:42.743" end="1:43.063">only</span> '
        '<span begin="1:43.063" end="1:43.650">war</span> '
        '<span begin="1:43.860" end="1:44.185">worth</span> '
        '<span begin="1:44.185" end="1:44.628">figh</span>'
        '<span begin="1:44.628" end="1:44.910">ting</span> '
        '<span begin="1:44.910" end="1:46.107">for</span></p>'
        '<p begin="1:43.860" end="1:46.107" ttm:agent="v2">'
        '<span begin="1:43.860" end="1:44.185">Worth</span> '
        '<span begin="1:44.185" end="1:44.629">figh</span>'
        '<span begin="1:44.629" end="1:44.910">ting</span> '
        '<span begin="1:44.910" end="1:46.107">for</span></p>',
      ),
    );

    expect(lines, hasLength(2));
    expect(lines[0].text, "And our love's the only war worth fighting for");
    expect(lines[1].text, 'Worth fighting for');
    expect(lines[0].startTime.inMilliseconds, 101419);
    expect(lines[0].endTime!.inMilliseconds, 106107);
    expect(lines[1].startTime.inMilliseconds, 103860);
    expect(lines[1].endTime!.inMilliseconds, 106107);
    expect(
      lines[0].endTime!,
      greaterThan(lines[1].startTime),
      reason: 'the duet answer starts before the first line ends',
    );
  });
}
