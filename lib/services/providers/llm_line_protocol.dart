import '../../utils/lrc_parser.dart';

/// `line_<N>` key at the start of a line.
final RegExp _keyStart = RegExp(r'^line[\s_\-]*(\d+)', caseSensitive: false);

/// Leading decoration a model may put in front of a key: list markers,
/// blockquote markers, bold markers, quotes, and the spaces between them.
const String _leadingDecoration = '-*>#"\'` \t';

/// Decoration allowed between the key number and the delimiter (`**line_1**`).
const String _keyDecoration = '*"\'`';

final RegExp _thoughtOpen = RegExp(
  r'<(?:thought|think)>',
  caseSensitive: false,
);
final RegExp _thoughtClose = RegExp(
  r'</(?:thought|think)>',
  caseSensitive: false,
);

/// Strips `<thought>...</thought>` and `<think>...</think>` blocks, which some
/// OpenAI-compatible backends put in `delta.content`. Text after an
/// unterminated opening tag is dropped. Blocks are replaced by a newline so two
/// lines around a block stay separate.
String stripLlmThoughtBlocks(String text) {
  var out = text.replaceAll(
    RegExp(
      r'<(?:thought|think)>[\s\S]*?</(?:thought|think)>',
      caseSensitive: false,
    ),
    '\n',
  );
  final open = _thoughtOpen.firstMatch(out);
  if (open != null) out = out.substring(0, open.start);
  return out;
}

/// Parses one output line of the LLM line protocol
/// (`line_<N><TAB><translated text>`). Lenient: accepts `line_N`, `line N`,
/// `line-N`, and a TAB, `:`, `=`, `->`, or whitespace as the delimiter, with
/// optional list markers, quotes, or bold markers around the key. A literal
/// `<TAB>` or `\t` after the key counts as the TAB delimiter. Text after the
/// delimiter is trimmed and unwrapped from matching quotes.
/// Returns null for anything that is not a keyed line.
(int, String)? parseLlmTranslatedLine(String line) {
  var s = line.trim();
  if (s.isEmpty) return null;

  // `**line_1**`, `- line_1`, `"line_1"`, `> line_1`.
  var i = 0;
  while (i < s.length && _leadingDecoration.contains(s[i])) {
    i++;
  }
  if (i > 0 && _keyStart.hasMatch(s.substring(i))) {
    s = s.substring(i);
  }

  final key = _keyStart.firstMatch(s);
  if (key == null) return null;
  final number = int.tryParse(key.group(1)!);
  if (number == null || number < 1) return null;

  var rest = s.substring(key.end);
  var j = 0;
  while (j < rest.length && _keyDecoration.contains(rest[j])) {
    j++;
  }
  if (j > 0) rest = rest.substring(j);

  final text = _textAfterKey(rest);
  if (text == null) return null;
  return (number, text);
}

/// Splits what follows a key into its translation text. Returns null when the
/// remainder is not a delimiter, so `line_1abc` is not a keyed line.
String? _textAfterKey(String rest) {
  final trimmed = rest.trimLeft();
  final separated = trimmed.length != rest.length;
  if (trimmed.isEmpty) return rest.isEmpty || separated ? '' : null;

  final lower = trimmed.toLowerCase();
  if (lower.startsWith('<tab>')) return _cleanText(trimmed.substring(5));
  if (trimmed.startsWith(r'\t')) return _cleanText(trimmed.substring(2));
  if (trimmed.startsWith('->')) return _cleanText(trimmed.substring(2));
  if (trimmed.startsWith('→')) return _cleanText(trimmed.substring(1));
  if (trimmed.startsWith(':') || trimmed.startsWith('=')) {
    return _cleanText(trimmed.substring(1));
  }
  // A TAB, spaces, or nothing: the rest is the translation.
  return separated ? _cleanText(trimmed) : null;
}

String _cleanText(String text) {
  var value = text.trim();
  // `"line_1": "一",` from a model that answered JSON-ish despite the prompt.
  if (value.length >= 2 && (value[0] == '"' || value[0] == "'")) {
    if (value.endsWith(',')) {
      value = value.substring(0, value.length - 1).trim();
    }
    if (value.length >= 2) {
      final first = value[0];
      if (first == value[value.length - 1] && (first == '"' || first == "'")) {
        value = value.substring(1, value.length - 1).trim();
      }
    }
  }
  return value;
}

/// True when [line] plausibly opens a JSON value rather than a lyric header
/// such as `[Chorus]`, `[Verse 1]`, or `{note}`.
bool _opensJsonValue(String line) {
  final String rest;
  if (line.startsWith('{')) {
    rest = line.substring(1).trimLeft();
    return rest.isEmpty ||
        rest.startsWith('"') ||
        rest.startsWith("'") ||
        rest.startsWith('}');
  }
  if (line.startsWith('[')) {
    rest = line.substring(1).trimLeft();
    return rest.isEmpty ||
        rest.startsWith('{') ||
        rest.startsWith('"') ||
        rest.startsWith(']');
  }
  return false;
}

/// Incremental parser for the LLM line protocol.
///
/// Feed each streamed content delta to [add]; it returns the lines completed
/// by that chunk. Partial lines stay buffered until their newline arrives or
/// [close] is called. Code fences, `<thought>` / `<think>` blocks, blank lines,
/// and unknown lines are ignored; for a repeated line number the last one wins.
///
/// If the first meaningful line opens a JSON value, the reply is treated as
/// the legacy JSON protocol: [isJson] becomes true and no lines are emitted.
/// Set [detectJson] to false to parse such a reply as line protocol anyway.
class LlmLineParser {
  LlmLineParser({this.detectJson = true});

  final bool detectJson;

  final Map<int, String> _lines = {};
  String _pending = '';
  bool _inThought = false;
  bool _decided = false;
  bool _isJson = false;

  /// True once the reply was detected as a JSON object or array.
  bool get isJson => _isJson;

  /// Every line parsed so far, last duplicate winning.
  Map<int, String> get lines => Map.unmodifiable(_lines);

  /// Parses a complete reply in one go. Returns an empty map for JSON.
  static Map<int, String> parseAll(String text, {bool detectJson = true}) {
    final parser = LlmLineParser(detectJson: detectJson);
    parser.add(text);
    parser.close();
    return parser.isJson ? const {} : parser.lines;
  }

  Map<int, String> add(String chunk) {
    if (_isJson || chunk.isEmpty) return const {};
    _pending += chunk;
    final out = <int, String>{};
    var start = 0;
    var newline = _pending.indexOf('\n');
    while (newline >= 0) {
      _takeLine(_pending.substring(start, newline), out);
      if (_isJson) {
        _pending = '';
        return const {};
      }
      start = newline + 1;
      newline = _pending.indexOf('\n', start);
    }
    _pending = _pending.substring(start);
    return out;
  }

  /// Flushes a trailing line that has no newline.
  Map<int, String> close() {
    if (_isJson || _pending.isEmpty) {
      _pending = '';
      return const {};
    }
    final out = <int, String>{};
    final line = _pending;
    _pending = '';
    _takeLine(line, out);
    return _isJson ? const {} : out;
  }

  /// Removes thought blocks. Returns null when the line ends inside a block.
  String? _stripThought(String raw) {
    var s = raw;
    while (true) {
      if (_inThought) {
        final close = _thoughtClose.firstMatch(s);
        if (close == null) return null;
        s = s.substring(close.end);
        _inThought = false;
        continue;
      }
      final open = _thoughtOpen.firstMatch(s);
      if (open == null) return s;
      final rest = s.substring(open.end);
      final close = _thoughtClose.firstMatch(rest);
      if (close == null) {
        _inThought = true;
        return s.substring(0, open.start);
      }
      s = s.substring(0, open.start) + rest.substring(close.end);
    }
  }

  void _takeLine(String raw, Map<int, String> out) {
    var s = _stripThought(raw);
    if (s == null) return;
    s = s.trim();
    if (s.startsWith('```')) return;
    if (s.endsWith('```')) s = s.substring(0, s.length - 3).trimRight();
    if (s.isEmpty) return;

    if (detectJson && !_decided && _opensJsonValue(s)) {
      _decided = true;
      _isJson = true;
      return;
    }

    final parsed = parseLlmTranslatedLine(s);
    if (parsed == null) return;
    _decided = true;
    _lines[parsed.$1] = parsed.$2;
    out[parsed.$1] = parsed.$2;
  }
}

/// Contentful original lines of an LRC request body, in the order the LLM
/// sees them as `line_1`, `line_2`, ...
List<String> llmOriginalLines(String lrcContent) {
  return [
    for (final lyric in LrcParser.parse(lrcContent).lyrics)
      if (lyric.text.trim().isNotEmpty) lyric.text,
  ];
}

/// Maps parsed line numbers back to their original text as one entry per
/// original line from 1 to the highest number that arrived, so the list stays
/// positionally aligned with the lyrics even when the model skips a line.
/// Missing lines carry an empty translation, which renders nothing. Numbers
/// above [originals] are dropped. Used by both the streamed partials and the
/// final result so they align identically.
List<Map<String, String>> llmRawTranslation(
  List<String> originals,
  Map<int, String> lines,
) {
  var limit = 0;
  for (final number in lines.keys) {
    if (number >= 1 && number <= originals.length && number > limit) {
      limit = number;
    }
  }
  if (limit == 0) return const [];
  return [
    for (var number = 1; number <= limit; number++)
      {'original': originals[number - 1], 'translated': lines[number] ?? ''},
  ];
}
