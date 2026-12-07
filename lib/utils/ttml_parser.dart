import 'package:xml/xml.dart';

import '../models/lyric_model.dart';
import 'app_logger.dart';

/// Parses TTML lyrics (Apple Music style, as served by Unison) into [Lyric]s.
///
/// - Each `<p>` is one line, timed by its `begin` / `end`.
/// - A `<span>` with `begin` and `end` and no timed span inside it becomes one
///   [LyricInlinePart]. Text between parts (usually one space) is appended to
///   the preceding part, so joining the part texts gives the line text. This
///   matches `EnhancedLrcParser`, where a word keeps its trailing space.
///   Adjacent syllables with no text between them stay unspaced.
/// - Spans whose `ttm:role` is a translation or romanization are dropped from
///   both tracks.
/// - Background vocals (`ttm:role="x-bg"`) are kept out of [Lyric.text] and
///   [Lyric.inlineParts]. Their nested timed spans go to
///   [Lyric.backgroundParts] with the same whitespace convention, so joining
///   them gives [Lyric.backgroundText]. A timed `x-bg` span with no timed
///   children is one part. Untimed background text becomes a single part with
///   zero times, which renderers draw static.
/// - A `<p>` whose only content is background vocals is promoted: the
///   background becomes the main line, so no empty main line is rendered.
/// - Other untimed wrappers are walked in document order.
/// - `<br/>` becomes a space. Runs of whitespace collapse to one space.
/// - Times are absolute media time. `begin` offsets on `body` / `div` are not
///   applied; Unison and Apple payloads use absolute times.
/// - A `<p>` without a usable `begin` falls back to the earliest timed part of
///   either track; a line with no timing at all is skipped. A missing line end
///   is filled from the next line start, else from the latest part end of
///   either track.
/// - Malformed input returns an empty list and never throws.
class TtmlParser {
  static const _excludedRoles = {
    'x-translation',
    'x-roman',
    'x-romanization',
    'x-transliteration',
    'x-pronunciation',
  };

  static const _backgroundRole = 'x-bg';

  static final _whitespace = RegExp(r'\s+');
  static final _offsetTime = RegExp(r'^(\d+(?:\.\d+)?)(h|ms|m|s)$');

  static List<Lyric> parse(String content) {
    try {
      final document = XmlDocument.parse(content);
      final lines = <Lyric>[];
      for (final element in document.descendants.whereType<XmlElement>()) {
        if (element.localName != 'p') continue;
        final line = _parseLine(element);
        if (line != null) lines.add(line);
      }
      lines.sort((a, b) => a.startTime.compareTo(b.startTime));
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.endTime != null) continue;
        final end = i + 1 < lines.length
            ? lines[i + 1].startTime
            : _latestPartEnd(line);
        if (end == null) continue;
        lines[i] = line.copyWith(endTime: end);
      }
      return lines;
    } catch (e) {
      AppLogger.debug('[TtmlParser] Failed to parse TTML: $e');
      return [];
    }
  }

  /// Parses a TTML time expression: clock time (`h:mm:ss.fff`, `m:ss.fff`,
  /// `ss.fff`) or an offset (`12.5s`, `1500ms`, `1.2m`, `0.5h`). Frame and
  /// tick forms are not supported and return null.
  static Duration? parseTime(String? raw) {
    if (raw == null) return null;
    final value = raw.trim();
    if (value.isEmpty) return null;

    final offset = _offsetTime.firstMatch(value);
    if (offset != null) {
      final amount = double.parse(offset.group(1)!);
      final factor = switch (offset.group(2)) {
        'h' => 3600000.0,
        'm' => 60000.0,
        's' => 1000.0,
        _ => 1.0,
      };
      return Duration(milliseconds: (amount * factor).round());
    }

    final fields = value.split(':');
    if (fields.length > 3) return null;
    final seconds = double.tryParse(fields.last);
    if (seconds == null || seconds < 0 || fields.last.startsWith('-')) {
      return null;
    }
    var whole = 0;
    for (final field in fields.take(fields.length - 1)) {
      final number = int.tryParse(field);
      if (number == null || number < 0) return null;
      whole = whole * 60 + number;
    }
    return Duration(milliseconds: ((whole * 60 + seconds) * 1000).round());
  }

  static Lyric? _parseLine(XmlElement paragraph) {
    final main = _LineCollector();
    final background = _LineCollector();
    _walk(paragraph, main, background, inBackground: false);

    var parts = main.finishParts();
    var text = parts != null
        ? parts.map((part) => part.text).join()
        : main.plainText.trim();
    var backgroundParts = background.finishParts();
    if (backgroundParts == null) {
      final plain = background.plainText.trim();
      if (plain.isNotEmpty) {
        backgroundParts = [
          LyricInlinePart(
            startTime: Duration.zero,
            endTime: Duration.zero,
            text: plain,
          ),
        ];
      }
    }

    // Background only: promote it so the line is not rendered empty.
    if (text.isEmpty && backgroundParts != null) {
      final timed = backgroundParts.any(
        (p) => p.startTime != Duration.zero || p.endTime != Duration.zero,
      );
      parts = timed ? backgroundParts : null;
      text = backgroundParts.map((part) => part.text).join().trim();
      backgroundParts = null;
    }

    final start =
        parseTime(paragraph.getAttribute('begin')) ??
        _earliestStart(parts, backgroundParts);
    if (start == null) return null;
    final end = parseTime(paragraph.getAttribute('end'));

    return Lyric(
      startTime: start,
      endTime: end,
      text: text,
      inlineParts: parts,
      backgroundParts: backgroundParts,
    );
  }

  static void _walk(
    XmlElement element,
    _LineCollector main,
    _LineCollector background, {
    required bool inBackground,
  }) {
    final out = inBackground ? background : main;
    for (final node in element.children) {
      final data = _dataValue(node);
      if (data != null) {
        out.addGap(_collapse(data));
        continue;
      }
      if (node is! XmlElement) continue;
      final name = node.localName;
      if (name == 'br') {
        out.addGap(' ');
        continue;
      }
      if (name != 'span') {
        _walk(node, main, background, inBackground: inBackground);
        continue;
      }
      final role = _role(node);
      if (role != null && _excludedRoles.contains(role)) continue;

      final childInBackground = inBackground || role == _backgroundRole;
      final target = childInBackground ? background : main;
      final begin = parseTime(node.getAttribute('begin'));
      final end = parseTime(node.getAttribute('end'));
      if (begin != null && end != null && !_hasTimedSpan(node)) {
        target.addPart(begin, end, _textOf(node));
      } else {
        _walk(node, main, background, inBackground: childInBackground);
      }
    }
  }

  static Duration? _earliestStart(
    List<LyricInlinePart>? main,
    List<LyricInlinePart>? background,
  ) {
    Duration? earliest;
    for (final part in [...?main, ...?background]) {
      if (part.startTime == Duration.zero && part.endTime == Duration.zero) {
        continue;
      }
      if (earliest == null || part.startTime < earliest) {
        earliest = part.startTime;
      }
    }
    return earliest;
  }

  static Duration? _latestPartEnd(Lyric line) {
    Duration? latest;
    for (final part in [...?line.inlineParts, ...?line.backgroundParts]) {
      if (latest == null || part.endTime > latest) latest = part.endTime;
    }
    return latest;
  }

  static String? _role(XmlElement element) {
    for (final attribute in element.attributes) {
      if (attribute.name.local == 'role') return attribute.value.trim();
    }
    return null;
  }

  static bool _hasTimedSpan(XmlElement element) {
    return element.descendants.whereType<XmlElement>().any(
      (child) =>
          child.localName == 'span' &&
          child.getAttribute('begin') != null &&
          !_excludedRoles.contains(_role(child)),
    );
  }

  static String _textOf(XmlElement element) {
    final buffer = StringBuffer();
    for (final node in element.children) {
      final data = _dataValue(node);
      if (data != null) {
        buffer.write(data);
      } else if (node is XmlElement) {
        if (node.localName == 'br') {
          buffer.write(' ');
          continue;
        }
        final role = _role(node);
        if (role != null && _excludedRoles.contains(role)) continue;
        buffer.write(_textOf(node));
      }
    }
    return _collapse(buffer.toString());
  }

  /// Text or CDATA content, or null for any other node.
  static String? _dataValue(XmlNode node) {
    if (node is XmlText) return node.value;
    if (node is XmlCDATA) return node.value;
    return null;
  }

  static String _collapse(String value) => value.replaceAll(_whitespace, ' ');
}

class _MutablePart {
  _MutablePart(this.startTime, this.endTime, this.text);

  final Duration startTime;
  final Duration endTime;
  String text;
}

class _LineCollector {
  final _parts = <_MutablePart>[];
  final _leading = StringBuffer();
  final _plain = StringBuffer();

  String get plainText => _plain.toString().replaceAll(RegExp(r'\s+'), ' ');

  void addGap(String text) {
    if (text.isEmpty) return;
    _plain.write(text);
    if (_parts.isEmpty) {
      _leading.write(text);
    } else {
      _parts.last.text += text;
    }
  }

  void addPart(Duration start, Duration end, String text) {
    _plain.write(text);
    _parts.add(_MutablePart(start, end < start ? start : end, text));
  }

  List<LyricInlinePart>? finishParts() {
    if (_parts.isEmpty) return null;
    final leading = _leading.toString().trimLeft();
    if (leading.isNotEmpty) {
      _parts.first.text = leading + _parts.first.text;
    }
    _parts.first.text = _parts.first.text.trimLeft();
    _parts.last.text = _parts.last.text.trimRight();
    final kept = _parts.where((part) => part.text.isNotEmpty).toList();
    if (kept.isEmpty) return null;
    return [
      for (final part in kept)
        LyricInlinePart(
          startTime: part.startTime,
          endTime: part.endTime,
          text: part.text,
        ),
    ];
  }
}
