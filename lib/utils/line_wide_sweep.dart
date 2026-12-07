// Pure timing math for the line-wide rich wipe. No Flutter imports, so all
// of it is unit-testable on its own. Geometry (pixel widths, grapheme boxes)
// is measured by the render object and passed in as plain numbers.

import 'dart:math' as math;

import 'package:characters/characters.dart';

import '../models/lyric_model.dart';
import 'furigana_helper.dart';

// SECTION: config

class LineWideSweepConfig {
  const LineWideSweepConfig();

  /// Band width in em of the scaled font size.
  final double bandWidthEm = 0.6;
  final Duration minWordDuration = const Duration(milliseconds: 60);
  final Duration finishMax = const Duration(milliseconds: 150);
  final double liftEm = 0.05;
  final Duration liftDuration = const Duration(milliseconds: 450);
  final double liftSpringK = 6.64;
  final Duration longNoteMin = const Duration(milliseconds: 1000);
  final Duration longNoteMinPerGrapheme = const Duration(milliseconds: 150);

  /// A long note's crest on each grapheme is timed in units of that
  /// grapheme's slot: the time the front takes to cross it, i.e. the part's
  /// duration spread over its graphemes. So the crest keeps the same shape
  /// across the word however long the part is.
  ///
  /// It starts rising [emphasisLeadSlots] before the front reaches the
  /// grapheme's centre and is held up for [emphasisOnSlots]. The rise is a
  /// slightly underdamped spring ([emphasisDamping]) with a 10-90% rise time
  /// of [emphasisRiseSlots], so it pops a little past the top; the fall is a
  /// critically damped settle over [emphasisFallSlots] that ends exactly.
  final double emphasisLeadSlots = 1.2;
  final double emphasisOnSlots = 2.4;
  final double emphasisRiseSlots = 1.2;
  final double emphasisFallSlots = 2.0;
  final double emphasisDamping = 0.8;

  /// Slots are clamped so a fast run does not jitter and a very slow one
  /// does not drag.
  final Duration emphasisSlotMin = const Duration(milliseconds: 350);
  final Duration emphasisSlotMax = const Duration(milliseconds: 1200);

  /// [slot] clamped to [emphasisSlotMin], [emphasisSlotMax].
  Duration crestSlot(Duration slot) => slot < emphasisSlotMin
      ? emphasisSlotMin
      : (slot > emphasisSlotMax ? emphasisSlotMax : slot);

  /// Per-grapheme swell of a long note, about the grapheme's baseline.
  final double emphasisScale = 0.04;

  /// Extra rise of a swollen grapheme, in em; it settles back as it shrinks.
  final double emphasisLiftEm = 0.04;
  final double glowPeakAlpha = 0.6;
  final double glowSigmaEm = 0.14;

  /// The glyphs are dilated by this radius (em) before blurring, so the glow
  /// hugs them instead of starting faint at their edge.
  final double glowSpreadEm = 0.04;
  final double dimAlpha = 0.4;
  final int dimAlphaSteps = 50;

  /// Adjacent words share one continuous band when the next starts no later
  /// than this after the previous one ends. See [buildLineWideChains].
  final Duration chainGapMax = const Duration(milliseconds: 150);

  static const standard = LineWideSweepConfig();

  /// How long after its (sanitized) end a word can still change on screen:
  /// the finish ramp, the last grapheme's lift, and a long note's last crest.
  ///
  /// A crest starts no later than the end and lasts `on + fall` slots. No
  /// grapheme's slot is longer than the word's [duration], so that bounds it.
  Duration settleTail({
    required bool isLong,
    Duration duration = Duration.zero,
  }) {
    var tail = finishMax > liftDuration ? finishMax : liftDuration;
    if (isLong) {
      final crest = crestSlot(duration) * (emphasisOnSlots + emphasisFallSlots);
      if (crest > tail) tail = crest;
    }
    return tail;
  }
}

double _clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// Dim alpha of an unlit glyph for highlight amount [h] in `[0, 1]`.
///
/// The row itself fades over the same flip, so the product of the two must
/// stay monotonic in both directions. A quadratic ease from 1 down to
/// [LineWideSweepConfig.dimAlpha] does; a linear tween overshoots by ~13%.
double lineWideDimAlpha(
  double h, [
  LineWideSweepConfig config = LineWideSweepConfig.standard,
]) {
  final inv = 1 - _clamp01(h);
  return config.dimAlpha + (1 - config.dimAlpha) * inv * inv;
}

// SECTION: words

/// A timing knot inside one word: [offset] is a UTF-16 offset into the
/// word's own text, [time] the playback time the sweep reaches it.
typedef SweepKnot = ({int offset, Duration time});

/// One word of a line-wide line. Gap words are whitespace only and are
/// rendered as plain text.
class LineWideWord {
  const LineWideWord({required this.text, required this.knots, this.reading});

  final String text;

  /// Ordered by offset, first at 0 and last at `text.length`.
  final List<SweepKnot> knots;

  /// Furigana reading stacked above [text], when this run was annotated.
  final String? reading;

  bool get isGap => text.trim().isEmpty;
  Duration get start => knots.first.time;
  Duration get end => knots.last.time;

  /// [end] after the same sanitizing [WordSweep] applies: never before
  /// [start] and never shorter than [LineWideSweepConfig.minWordDuration].
  Duration sanitizedEnd(LineWideSweepConfig c) {
    var latest = start;
    for (final k in knots) {
      if (k.time > latest) latest = k.time;
    }
    final min = start + c.minWordDuration;
    return latest < min ? min : latest;
  }

  int get inkGraphemes =>
      text.characters.where((c) => c.trim().isNotEmpty).length;

  bool isLongNote(LineWideSweepConfig c) {
    final g = inkGraphemes;
    if (isGap || g == 0) return false;
    final d = sanitizedEnd(c) - start;
    if (d < c.longNoteMin) return false;
    return d.inMicroseconds / g >= c.longNoteMinPerGrapheme.inMicroseconds;
  }

  /// Emphasis strength for a long note, `0` otherwise.
  double longNoteAmount(LineWideSweepConfig c) {
    if (!isLongNote(c)) return 0;
    final d = (sanitizedEnd(c) - start).inMicroseconds;
    final min = c.longNoteMin.inMicroseconds;
    return _clamp01(0.6 + 0.4 * (d - min) / min);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! LineWideWord ||
        other.text != text ||
        other.reading != reading ||
        other.knots.length != knots.length) {
      return false;
    }
    for (var i = 0; i < knots.length; i++) {
      if (other.knots[i] != knots[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(text, reading, Object.hashAll(knots));

  @override
  String toString() => 'LineWideWord($text, $knots, reading: $reading)';
}

/// Measures the laid-out width of [text] in the line's style.
typedef MeasureWidth = double Function(String text);

typedef _PartRange = ({int start, int end, LyricInlinePart part});

/// Splits a line into [LineWideWord]s in reading order.
///
/// Without [annotations] every part is one word. With them, an annotated run
/// becomes one word carrying its reading, and the text between runs keeps
/// each part's own timing. A piece clipped out of a part gets the share of
/// that part's window its measured width covers, so a part split by an
/// annotation does not replay the whole window on each piece.
List<LineWideWord> buildLineWideWords({
  required String text,
  required List<LyricInlinePart> parts,
  List<FuriganaAnnotation>? annotations,
  required MeasureWidth measureWidth,
}) {
  if (annotations == null || annotations.isEmpty) {
    return [
      for (final part in parts)
        if (part.text.isNotEmpty)
          LineWideWord(
            text: part.text,
            knots: [
              (offset: 0, time: part.startTime),
              (offset: part.text.length, time: part.endTime),
            ],
          ),
    ];
  }

  // Range anchoring: each part continues where the previous one ended, and a
  // part that does not match there is re-anchored at its first occurrence.
  final ranges = <_PartRange>[];
  var offset = 0;
  for (final part in parts) {
    var start = offset;
    var end = start + part.text.length;
    final matches =
        start <= text.length &&
        end <= text.length &&
        text.substring(start, end) == part.text;
    if (!matches && part.text.isNotEmpty) {
      final found = text.indexOf(part.text);
      if (found >= 0) {
        start = found;
        end = found + part.text.length;
      }
    }
    ranges.add((start: start, end: end, part: part));
    offset = end;
  }
  final ordered = [...ranges]..sort((a, b) => a.start.compareTo(b.start));

  final widthCache = <String, double>{};
  double width(String s) => widthCache[s] ??= measureWidth(s);

  // Playback time at absolute text offset [at] inside [range].
  Duration timeAt(_PartRange range, int at) {
    final part = range.part;
    final n = part.text.length;
    final local = at - range.start;
    if (n == 0 || local <= 0) return part.startTime;
    if (local >= n) return part.endTime;
    final total = width(part.text);
    final frac = total > 0
        ? _clamp01(width(part.text.substring(0, local)) / total)
        : local / n;
    return part.startTime + (part.endTime - part.startTime) * frac;
  }

  final words = <LineWideWord>[];

  void addPlain(int from, int to) {
    if (to <= from) return;
    for (final range in ordered) {
      final a = math.max(from, range.start);
      final b = math.min(to, range.end);
      if (b <= a) continue;
      words.add(
        LineWideWord(
          text: text.substring(a, b),
          knots: [
            (offset: 0, time: timeAt(range, a)),
            (offset: b - a, time: timeAt(range, b)),
          ],
        ),
      );
    }
  }

  final sorted = [...annotations]..sort((a, b) => a.start.compareTo(b.start));
  var cursor = 0;
  for (final annotation in sorted) {
    final start = annotation.start.clamp(cursor, text.length);
    final end = annotation.end.clamp(0, text.length);
    if (end <= start) continue;
    addPlain(cursor, start);
    final length = end - start;
    final knots = <SweepKnot>[];
    for (final range in ordered) {
      final a = math.max(start, range.start);
      final b = math.min(end, range.end);
      if (b <= a) continue;
      for (final knot in [
        (offset: a - start, time: timeAt(range, a)),
        (offset: b - start, time: timeAt(range, b)),
      ]) {
        if (knots.isEmpty || knots.last != knot) knots.add(knot);
      }
    }
    if (knots.isEmpty) {
      knots
        ..add((offset: 0, time: Duration.zero))
        ..add((offset: length, time: Duration.zero));
    } else {
      // Partial coverage: hold the nearest timing over the uncovered ends.
      if (knots.first.offset > 0) {
        knots.insert(0, (offset: 0, time: knots.first.time));
      }
      if (knots.last.offset < length) {
        knots.add((offset: length, time: knots.last.time));
      }
    }
    words.add(
      LineWideWord(
        text: text.substring(start, end),
        knots: knots,
        reading: annotation.reading,
      ),
    );
    cursor = end;
  }
  addPlain(cursor, text.length);
  return words;
}

// SECTION: chains

/// Groups the words whose sweeps join into one continuous band, as lists of
/// word indices in reading order.
///
/// Without chains every word starts its band from a hard edge and ends it at
/// its own last pixel, which stutters across CJK lines where every grapheme
/// is its own part. A chain carries on across gap words, which have no ink,
/// and breaks where a word starts before the previous one (out of order) or
/// more than [LineWideSweepConfig.chainGapMax] after it ends. Gap words
/// belong to no chain.
List<List<int>> buildLineWideChains(
  List<LineWideWord> words, [
  LineWideSweepConfig config = LineWideSweepConfig.standard,
]) {
  final chains = <List<int>>[];
  LineWideWord? prev;
  for (var i = 0; i < words.length; i++) {
    final word = words[i];
    if (word.isGap) continue;
    final joins =
        prev != null &&
        word.start >= prev.start &&
        word.start - prev.sanitizedEnd(config) <= config.chainGapMax;
    if (joins) {
      chains.last.add(i);
    } else {
      chains.add([i]);
    }
    prev = word;
  }
  return chains;
}

// SECTION: per-word sweep

/// A knot in ink coordinates: [u] is a distance in logical pixels along the
/// word's ink, with whitespace taking no width.
typedef SweepPoint = ({double u, Duration time});

/// What a word paints at one instant.
enum SweepPhase {
  /// Not reached yet: dim only.
  waiting,

  /// The band is crossing it.
  band,

  /// Fully lit.
  lit,
}

/// The sweep across one word, in that word's ink coordinates `[0, width]`.
///
/// The front `f(pos)` follows the word's own knots, so each word sweeps at its
/// own speed and overlapping or out-of-order words never wait on each other.
/// The band is centred on the front: a pixel is at 50% brightness exactly when
/// the timed front passes it. Its lead half is clipped to `min(band / 2, f)`
/// so nothing lights before the word starts. After the last knot the front
/// runs on for half a band so the trailing half finishes no slower than the
/// word itself, and no later than [LineWideSweepConfig.finishMax].
class WordSweep {
  factory WordSweep({
    required List<SweepPoint> points,
    required double width,
    required double band,
    bool whole = false,
    LineWideSweepConfig config = LineWideSweepConfig.standard,
  }) {
    final w = width < 0 ? 0.0 : width;
    final us = <double>[];
    final ts = <int>[];
    var maxU = 0.0;
    var maxT = points.isEmpty ? 0 : points.first.time.inMicroseconds;
    for (final p in points) {
      final u = p.u.clamp(0.0, w);
      if (u > maxU) maxU = u;
      final t = p.time.inMicroseconds;
      if (t > maxT) maxT = t;
      us.add(maxU);
      ts.add(maxT);
    }
    if (us.isEmpty || us.first > 0) {
      us.insert(0, 0);
      ts.insert(0, ts.isEmpty ? 0 : ts.first);
    }
    if (us.last < w) {
      us.add(w);
      ts.add(ts.last);
    }

    // Stretch a too-short (or zero, or negative) word to the minimum duration.
    final t0 = ts.first;
    final total = ts.last - t0;
    final min = config.minWordDuration.inMicroseconds;
    if (total < min) {
      for (var i = 0; i < ts.length; i++) {
        final frac = total > 0
            ? (ts[i] - t0) / total
            : (w > 0 ? us[i] / w : (i == ts.length - 1 ? 1.0 : 0.0));
        ts[i] = t0 + (min * frac).round();
      }
      ts[ts.length - 1] = t0 + min;
    }

    final isWhole = whole || w < 0.5;
    final half = band / 2;
    var finish = 0;
    if (!isWhole && half > 0) {
      var velocity = 0.0;
      for (var i = ts.length - 1; i > 0; i--) {
        final dt = ts[i] - ts[i - 1];
        if (dt > 0) {
          velocity = (us[i] - us[i - 1]) / dt;
          break;
        }
      }
      final cap = config.finishMax.inMicroseconds;
      finish = velocity > 0 ? math.min(cap, (half / velocity).ceil()) : cap;
    }
    return WordSweep._(us, ts, w, half, isWhole, finish, config);
  }

  WordSweep._(
    this._us,
    this._ts,
    this.width,
    this.halfBand,
    this.whole,
    this._finishUs,
    this.config,
  );

  final List<double> _us;
  final List<int> _ts;

  /// Ink width in logical pixels.
  final double width;

  /// Half the band width.
  final double halfBand;

  /// Lights all at once at [start]: no band, no per-grapheme timing.
  final bool whole;
  final int _finishUs;
  final LineWideSweepConfig config;

  int get _t0 => _ts.first;
  int get _tEnd => _ts.last;

  Duration get start => Duration(microseconds: _t0);

  /// The last knot after sanitizing.
  Duration get end => Duration(microseconds: _tEnd);

  /// When the word becomes fully lit.
  Duration get litAt => Duration(microseconds: whole ? _t0 : _tEnd + _finishUs);

  SweepPhase phaseAt(Duration pos) {
    final p = pos.inMicroseconds;
    if (p < _t0) return SweepPhase.waiting;
    if (whole || p >= _tEnd + _finishUs) return SweepPhase.lit;
    return SweepPhase.band;
  }

  /// The front in ink coordinates. Past [width] during the finish ramp.
  double frontAt(Duration pos) {
    final p = pos.inMicroseconds;
    if (p < _t0) return 0;
    if (whole) return width + halfBand;
    if (p <= _tEnd) {
      for (var i = 0; i < _ts.length - 1; i++) {
        final a = _ts[i];
        final b = _ts[i + 1];
        if (p > b) continue;
        if (b <= a) return _us[i + 1];
        return _lerp(_us[i], _us[i + 1], (p - a) / (b - a));
      }
      return width;
    }
    if (_finishUs <= 0) return width + halfBand;
    return width + halfBand * _clamp01((p - _tEnd) / _finishUs);
  }

  /// The lead of the band ahead of [front]: half a band, ramped in from the
  /// start of the word so nothing ahead of `u = 0` lights early.
  double leadFor(double front) => math.min(halfBand, front);

  /// Brightness in `[0, 1]` at ink coordinate [u] for a given [front].
  double brightness(double u, double front) {
    if (u <= front - halfBand) return 1;
    if (u <= front) {
      return halfBand <= 0 ? 1 : 0.5 + (front - u) / (2 * halfBand);
    }
    final lead = leadFor(front);
    if (lead <= 0 || u >= front + lead) return 0;
    return 0.5 * (1 - (u - front) / lead);
  }

  /// Playback time at which the timed front reaches [u].
  Duration reachTime(double u) {
    if (whole || u <= _us.first) return Duration(microseconds: _t0);
    for (var i = 0; i < _us.length - 1; i++) {
      if (u > _us[i + 1]) continue;
      final du = _us[i + 1] - _us[i];
      if (du <= 0) return Duration(microseconds: _ts[i]);
      final t = _ts[i] + ((u - _us[i]) / du) * (_ts[i + 1] - _ts[i]);
      return Duration(microseconds: t.round());
    }
    return Duration(microseconds: _tEnd);
  }

  /// Lift progress in `[0, 1]` of a grapheme the front reached at [reach].
  double liftAt(Duration pos, Duration reach) {
    final d = config.liftDuration.inMicroseconds;
    if (d <= 0) return pos >= reach ? 1 : 0;
    return lineWideLiftCurve(
      (pos - reach).inMicroseconds / d,
      config.liftSpringK,
    );
  }

  /// Long-note envelope of a grapheme whose centre the front reached at
  /// [reach], and whose own crossing took [slot]. Mostly in `[0, 1]`; the
  /// spring overshoots slightly on the way up. See
  /// [LineWideSweepConfig.emphasisLeadSlots] for the shape. Each grapheme does
  /// the same in turn, so the crest travels across the word with the front.
  double emphasisAt(Duration pos, Duration reach, Duration slot) {
    final c = config;
    final s = c.crestSlot(slot).inMicroseconds / 1e6;
    final lead = (c.emphasisLeadSlots * s * 1e6).round();
    // Never before the word starts.
    final on = math.max(_t0, reach.inMicroseconds - lead);
    final t = (pos.inMicroseconds - on) / 1e6;
    if (t <= 0) return 0;
    final up = lineWideCrestRise(t, c.emphasisRiseSlots * s, c.emphasisDamping);
    final off = t - c.emphasisOnSlots * s;
    if (off <= 0) return up;
    final fall = c.emphasisFallSlots * s;
    if (off >= fall) return 0;
    return up * (1 - lineWideLiftCurve(off / fall, c.liftSpringK));
  }
}

/// Step response of a spring with damping ratio [zeta] (below 1, so it
/// overshoots a little and settles), [t] seconds after the step. Its stiffness
/// is set from the 10-90% rise time [riseTime], in seconds.
double lineWideCrestRise(double t, double riseTime, double zeta) {
  if (t <= 0) return 0;
  if (riseTime <= 0) return 1;
  // Standard second-order approximation of the 10-90% rise time.
  final omega = (1 - 0.4167 * zeta + 2.917 * zeta * zeta) / riseTime;
  final damped = omega * math.sqrt(1 - zeta * zeta);
  final decay = math.exp(-zeta * omega * t);
  final phase = damped * t;
  return 1 -
      decay *
          (math.cos(phase) +
              zeta / math.sqrt(1 - zeta * zeta) * math.sin(phase));
}

/// Critically damped spring normalized to land on exactly 1 at `tau == 1`.
double lineWideLiftCurve(double tau, double k) {
  if (tau <= 0) return 0;
  if (tau >= 1) return 1;
  final norm = 1 - (1 + k) * math.exp(-k);
  return (1 - (1 + k * tau) * math.exp(-k * tau)) / norm;
}

// SECTION: timeline

/// Whether a word can still change on screen.
enum WordActivity {
  /// Before its start: static dim.
  waiting,

  /// Sweeping, lifting or easing a long note: repaint every frame.
  active,

  /// Done moving: static lit.
  settled,
}

/// Timing of a whole line, without geometry. Drives when the line needs to
/// tick at all: never between words, and never after the line has settled.
class LineWideTimeline {
  LineWideTimeline(
    List<LineWideWord> words, {
    this.config = LineWideSweepConfig.standard,
    this.reducedMotion = false,
  }) : _starts = [for (final w in words) w.start],
       _settles = [for (final w in words) _ownSettle(w, config)],
       _gaps = [for (final w in words) w.isGap] {
    if (reducedMotion) return;
    // A chained word shares its band with its neighbours: the lead can reach
    // it once its predecessor starts, and the tail stays on it until the
    // front has crossed the ink after it. Two graphemes of following ink are
    // wider than half a band, so their settle bounds the tail.
    final own = [..._settles];
    for (final chain in buildLineWideChains(words, config)) {
      for (var k = 0; k < chain.length; k++) {
        final i = chain[k];
        if (k > 0) {
          final prev = words[chain[k - 1]].start;
          if (prev < _starts[i]) _starts[i] = prev;
        }
        var ink = 0;
        for (var j = k + 1; j < chain.length && ink < 2; j++) {
          if (own[chain[j]] > _settles[i]) _settles[i] = own[chain[j]];
          ink += words[chain[j]].inkGraphemes;
        }
      }
    }
  }

  static Duration _ownSettle(LineWideWord w, LineWideSweepConfig c) {
    final end = w.sanitizedEnd(c);
    return end + c.settleTail(isLong: w.isLongNote(c), duration: end - w.start);
  }

  final LineWideSweepConfig config;

  /// Words light whole at their start, with no sweep, lift or emphasis.
  final bool reducedMotion;

  final List<Duration> _starts;
  final List<Duration> _settles;
  final List<bool> _gaps;

  int get length => _starts.length;

  WordActivity activityAt(int i, Duration pos) {
    if (_gaps[i]) return WordActivity.settled;
    if (pos < _starts[i]) return WordActivity.waiting;
    if (reducedMotion || pos >= _settles[i]) return WordActivity.settled;
    return WordActivity.active;
  }

  /// The next position at which anything changes: [pos] itself while a word
  /// is active, else the next word start, or null once nothing is left.
  Duration? nextChangeAt(Duration pos) {
    Duration? next;
    for (var i = 0; i < _starts.length; i++) {
      if (_gaps[i]) continue;
      final start = _starts[i];
      if (pos < start) {
        if (next == null || start < next) next = start;
      } else if (!reducedMotion && pos < _settles[i]) {
        return pos;
      }
    }
    return next;
  }
}

// SECTION: clock

/// Playback position between media polls, extrapolated from frame
/// timestamps. Timestamps are injected so tests drive it with the fake clock.
///
/// The frame an anchor is first sampled on binds lazily: an anchor set while
/// no frame is running starts counting from the first tick, not from a stale
/// timestamp.
class LineWideClock {
  Duration _anchorPos = Duration.zero;
  Duration? _anchorFrame;
  bool _running = false;

  bool get isRunning => _running;

  Duration positionAt(Duration? frameTs) {
    if (!_running || frameTs == null) return _anchorPos;
    final bound = _anchorFrame ??= frameTs;
    final elapsed = frameTs - bound;
    return elapsed.isNegative ? _anchorPos : _anchorPos + elapsed;
  }

  /// Snaps to [pos]: a resync, a seek, or the row becoming current.
  void anchor(Duration pos, {Duration? frameTs, required bool running}) {
    _anchorPos = pos;
    _anchorFrame = frameTs;
    _running = running;
  }

  /// Moves the clock by [delta] without restarting it (an offset nudge).
  void shift(Duration delta) {
    _anchorPos += delta;
  }

  void pause(Duration? frameTs) {
    if (!_running) return;
    _anchorPos = positionAt(frameTs);
    _anchorFrame = null;
    _running = false;
  }

  void resume(Duration? frameTs) {
    if (_running) return;
    _running = true;
    _anchorFrame = frameTs;
  }
}
