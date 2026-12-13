// ignore_for_file: library_private_types_in_public_api

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../models/lyric_model.dart';
import '../utils/furigana_helper.dart';
import '../utils/line_wide_sweep.dart';
import 'ruby_text.dart';

/// Row focus transitions, shared by row opacity and word emphasis.
const Duration lyricRowFocusInDuration = Duration(milliseconds: 500);
const Curve lyricRowFocusInCurve = Curves.easeOutQuart;

/// Losing focus is slower and eased at both ends, so the outgoing row reads
/// as fading away rather than being switched off.
const Duration lyricRowFocusOutDuration = Duration(milliseconds: 800);
const Curve lyricRowFocusOutCurve = Curves.easeInOutCubic;

/// The row and its unsung words tween their final opacity together. Dividing
/// out the row fade gives both rich renderers a word alpha whose composite
/// brightness follows that tween, including interrupted focus changes.
class LyricRowOpacity extends InheritedWidget {
  const LyricRowOpacity({
    super.key,
    required this.opacity,
    required this.unsungOpacity,
    required super.child,
  });

  final Animation<double> opacity;
  final Animation<double> unsungOpacity;

  double get dimAlpha => opacity.value <= 0
      ? 1
      : (unsungOpacity.value / opacity.value).clamp(0.0, 1.0);

  static LyricRowOpacity? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LyricRowOpacity>();

  @override
  bool updateShouldNotify(LyricRowOpacity oldWidget) =>
      opacity != oldWidget.opacity || unsungOpacity != oldWidget.unsungOpacity;
}

/// State every word of one line reads at paint time. Owned by the line, so a
/// frame updates it once and then pings only the words that changed.
class _LineWideFrame {
  Duration position = Duration.zero;

  /// Highlight amount in `[0, 1]`, tweened over a highlight flip.
  double highlight = 0;
  bool reducedMotion = false;
  LyricRowOpacity? rowOpacity;
}

class _WordSignal extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// Shared by the words of one chain (see [buildLineWideChains]). Each member
/// reports its measured ink width and knots at layout, and the chain stitches
/// them end to end into one sweep, so a single band runs across the whole
/// chain instead of restarting at every word. The paragraph lays out every
/// member before any of them paints.
class _SweepChain {
  _SweepChain(int length)
    : _widths = List.filled(length, null),
      _points = List.filled(length, null);

  final List<double?> _widths;
  final List<List<SweepPoint>?> _points;
  double _band = 0;
  LineWideSweepConfig _config = LineWideSweepConfig.standard;
  WordSweep? _sweep;

  void report(
    int index, {
    required double width,
    required List<SweepPoint> points,
    required double band,
    required LineWideSweepConfig config,
  }) {
    _widths[index] = width;
    _points[index] = points;
    _band = band;
    _config = config;
    _sweep = null;
  }

  /// Ink offset of member [index] from the start of the chain.
  double offsetOf(int index) {
    var offset = 0.0;
    for (var i = 0; i < index; i++) {
      offset += _widths[i] ?? 0;
    }
    return offset;
  }

  /// The chain's sweep, or null until every member has laid out.
  WordSweep? get sweep {
    final cached = _sweep;
    if (cached != null) return cached;
    final points = <SweepPoint>[];
    var offset = 0.0;
    for (var i = 0; i < _widths.length; i++) {
      final width = _widths[i];
      final local = _points[i];
      if (width == null || local == null) return null;
      for (final p in local) {
        points.add((u: p.u + offset, time: p.time));
      }
      offset += width;
    }
    return _sweep = WordSweep(
      points: points,
      width: offset,
      band: _band,
      config: _config,
    );
  }
}

/// Rich-sync line rendered as one soft highlight band sweeping across the
/// whole line (the experimental line-wide wipe).
///
/// Each word follows its own timing, and each word is a leaf render object
/// that repaints alone: the line's paragraph never rebuilds or relays out
/// while it plays. The line only ticks while a word is actually moving, and
/// sleeps through gaps and after it has settled.
class LineWideLyric extends StatefulWidget {
  const LineWideLyric({
    super.key,
    required this.text,
    required this.parts,
    this.annotations,
    required this.style,
    this.annotationStyle,
    required this.adjustedPosition,
    required this.isPlaying,
    required this.resyncGeneration,
    required this.isHighlighted,
    this.config = LineWideSweepConfig.standard,
  });

  final String text;
  final List<LyricInlinePart> parts;
  final List<FuriganaAnnotation>? annotations;
  final TextStyle style;
  final TextStyle? annotationStyle;
  final Duration adjustedPosition;
  final bool isPlaying;
  final int resyncGeneration;
  final bool isHighlighted;
  final LineWideSweepConfig config;

  @override
  State<LineWideLyric> createState() => _LineWideLyricState();
}

class _LineWideLyricState extends State<LineWideLyric>
    with TickerProviderStateMixin {
  final _clock = LineWideClock();
  final _frame = _LineWideFrame();
  late final Ticker _ticker;
  late final AnimationController _flip;
  Timer? _wake;
  double _flipFrom = 0;
  double _flipTo = 0;
  Curve _flipCurve = lyricRowFocusInCurve;
  bool _pingAll = false;

  Object? _wordsKey;
  List<LineWideWord> _words = const [];
  LineWideTimeline _timeline = LineWideTimeline(const []);
  List<_WordSignal?> _signals = const [];
  List<WordActivity> _activity = const [];
  InlineSpan _span = const TextSpan();

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _flip = AnimationController(vsync: this, duration: lyricRowFocusInDuration)
      ..addListener(_onFlipTick);
    _frame.highlight = widget.isHighlighted ? 1 : 0;
    _clock.anchor(
      widget.adjustedPosition,
      frameTs: _frameNow(),
      running: widget.isHighlighted && widget.isPlaying,
    );
    _frame.position = widget.adjustedPosition;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final rowOpacity = LyricRowOpacity.maybeOf(context);
    if (rowOpacity != _frame.rowOpacity) {
      _frame.rowOpacity?.opacity.removeListener(_onRowOpacityTick);
      _frame.rowOpacity = rowOpacity;
      rowOpacity?.opacity.addListener(_onRowOpacityTick);
      _onRowOpacityTick();
    }
    final reduced =
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        SemanticsBinding.instance.disableAnimations;
    if (reduced != _frame.reducedMotion) {
      _frame.reducedMotion = reduced;
      _wordsKey = null;
    }
  }

  @override
  void didUpdateWidget(LineWideLyric oldWidget) {
    super.didUpdateWidget(oldWidget);
    final now = _frameNow();
    final gained = widget.isHighlighted && !oldWidget.isHighlighted;
    final lost = !widget.isHighlighted && oldWidget.isHighlighted;
    if (lost) {
      // Keep the clock running: with a line lead-in the row hands off before
      // its last word ends, and that word should finish while the row fades.
    } else if (gained ||
        (widget.isHighlighted &&
            widget.resyncGeneration != oldWidget.resyncGeneration)) {
      // The only re-anchor: becoming current, or a resync (seek, double-tap
      // replay of the current line, which may not move the position).
      _clock.anchor(
        widget.adjustedPosition,
        frameTs: now,
        running: widget.isPlaying,
      );
      _pingAll = true;
    } else if (widget.isHighlighted) {
      // Same generation: the bridge holds the position still, so a change is
      // an offset nudge. Shift instead of snapping back to the line start.
      final delta = widget.adjustedPosition - oldWidget.adjustedPosition;
      if (delta != Duration.zero) {
        _clock.shift(delta);
        _pingAll = true;
      }
      if (widget.isPlaying != oldWidget.isPlaying) {
        widget.isPlaying ? _clock.resume(now) : _clock.pause(now);
      }
    }
    if (gained || lost) _startFlip();
    _sync(now);
  }

  @override
  void dispose() {
    _wake?.cancel();
    _frame.rowOpacity?.opacity.removeListener(_onRowOpacityTick);
    _ticker.dispose();
    _flip.dispose();
    for (final signal in _signals) {
      signal?.dispose();
    }
    super.dispose();
  }

  Duration? _frameNow() {
    final binding = SchedulerBinding.instance;
    if (binding.schedulerPhase == SchedulerPhase.idle) return null;
    return binding.currentFrameTimeStamp;
  }

  void _onTick(Duration _) {
    _publish(
      _clock.positionAt(SchedulerBinding.instance.currentFrameTimeStamp),
    );
    _schedule();
  }

  void _sync(Duration? now) {
    _publish(_clock.positionAt(now));
    _schedule();
  }

  /// Hands [pos] to the words and pings only those whose picture changes:
  /// active words, and words whose activity just flipped.
  void _publish(Duration pos) {
    final all = _pingAll;
    _pingAll = false;
    _frame.position = pos;
    for (var i = 0; i < _signals.length; i++) {
      final signal = _signals[i];
      if (signal == null) continue;
      final activity = _timeline.activityAt(i, pos);
      if (all || activity == WordActivity.active || activity != _activity[i]) {
        signal.ping();
      }
      _activity[i] = activity;
    }
  }

  /// Ticks only while something moves; otherwise sleeps until the next word
  /// starts, or for good once the line has settled.
  void _schedule() {
    _wake?.cancel();
    _wake = null;
    // A row that just lost the highlight keeps ticking until its words settle.
    final running =
        (widget.isHighlighted || _frame.highlight > 0) &&
        widget.isPlaying &&
        _clock.isRunning;
    final next = running ? _timeline.nextChangeAt(_frame.position) : null;
    if (next != null && next <= _frame.position) {
      if (!_ticker.isActive) _ticker.start();
      return;
    }
    if (_ticker.isActive) _ticker.stop();
    if (next != null) {
      _wake = Timer(next - _frame.position, () {
        _wake = null;
        if (mounted && !_ticker.isActive) _ticker.start();
      });
    }
  }

  void _startFlip() {
    _flipFrom = _frame.highlight;
    _flipTo = widget.isHighlighted ? 1 : 0;
    if (_frame.reducedMotion) {
      _flip.stop();
      _frame.highlight = _flipTo;
      _pingAll = true;
      return;
    }
    final focusing = _flipTo > _flipFrom;
    _flipCurve = focusing ? lyricRowFocusInCurve : lyricRowFocusOutCurve;
    _flip.duration = focusing
        ? lyricRowFocusInDuration
        : lyricRowFocusOutDuration;
    _flip.forward(from: 0);
  }

  void _onFlipTick() {
    final t = _flipCurve.transform(_flip.value);
    _frame.highlight = ui.lerpDouble(_flipFrom, _flipTo, t)!;
    for (final signal in _signals) {
      signal?.ping();
    }
    if (_flip.isCompleted) _schedule();
  }

  void _onRowOpacityTick() {
    for (final signal in _signals) {
      signal?.ping();
    }
  }

  /// Rebuilds the words, timeline and span when the line, its style or its
  /// text environment changes. Otherwise the span keeps its identity across
  /// builds, so the paragraph neither relays out nor rebuilds its words.
  void _ensureWords(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(widget.style);
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final key = _WordsKey(
      text: widget.text,
      parts: widget.parts,
      annotations: widget.annotations,
      style: style,
      annotationStyle: widget.annotationStyle,
      scaler: scaler,
      direction: direction,
      reducedMotion: _frame.reducedMotion,
    );
    if (key == _wordsKey) return;
    _wordsKey = key;

    final wordStyle = _frame.reducedMotion
        ? style
        : style.copyWith(
            fontFeatures: [
              ...?style.fontFeatures,
              const ui.FontFeature.disable('liga'),
            ],
          );
    final painter = TextPainter(textDirection: direction, textScaler: scaler);
    double measure(String s) {
      painter
        ..text = TextSpan(text: s, style: wordStyle)
        ..layout();
      return painter.width;
    }

    _words = buildLineWideWords(
      text: widget.text,
      parts: widget.parts,
      annotations: widget.annotations,
      measureWidth: measure,
    );
    painter.dispose();
    _timeline = LineWideTimeline(
      _words,
      config: widget.config,
      reducedMotion: _frame.reducedMotion,
    );

    // Old words detach at the end of this frame; dispose their signals after.
    final stale = _signals;
    if (stale.isNotEmpty) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        for (final signal in stale) {
          signal?.dispose();
        }
      });
    }

    final chainOf = List<({_SweepChain chain, int index})?>.filled(
      _words.length,
      null,
    );
    for (final members in buildLineWideChains(_words, widget.config)) {
      if (members.length < 2) continue;
      final chain = _SweepChain(members.length);
      for (var k = 0; k < members.length; k++) {
        chainOf[members[k]] = (chain: chain, index: k);
      }
    }

    final signals = <_WordSignal?>[];
    final children = <InlineSpan>[];
    for (var i = 0; i < _words.length; i++) {
      final word = _words[i];
      if (word.isGap) {
        signals.add(null);
        children.add(TextSpan(text: word.text, style: widget.style));
        continue;
      }
      final signal = _WordSignal();
      signals.add(signal);
      Widget child = _LineWideWordWidget(
        word: word,
        style: wordStyle,
        frame: _frame,
        signal: signal,
        config: widget.config,
        chain: chainOf[i]?.chain,
        chainIndex: chainOf[i]?.index ?? 0,
      );
      final reading = word.reading;
      final annotationStyle = widget.annotationStyle;
      if (reading != null && annotationStyle != null) {
        child = RubyText(
          reading: Text(
            reading,
            style: annotationStyle,
            maxLines: 1,
            overflow: TextOverflow.clip,
          ),
          base: child,
        );
      }
      children.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: child,
        ),
      );
    }
    _signals = signals;
    _activity = List.filled(signals.length, WordActivity.waiting);
    _span = TextSpan(children: children);
    _pingAll = true;
    _publish(_frame.position);
    _schedule();
  }

  @override
  Widget build(BuildContext context) {
    _ensureWords(context);
    return RepaintBoundary(child: Text.rich(_span, textAlign: TextAlign.left));
  }
}

class _WordsKey {
  const _WordsKey({
    required this.text,
    required this.parts,
    required this.annotations,
    required this.style,
    required this.annotationStyle,
    required this.scaler,
    required this.direction,
    required this.reducedMotion,
  });

  final String text;
  final List<LyricInlinePart> parts;
  final List<FuriganaAnnotation>? annotations;
  final TextStyle style;
  final TextStyle? annotationStyle;
  final TextScaler scaler;
  final TextDirection direction;
  final bool reducedMotion;

  static bool _sameParts(List<LyricInlinePart> a, List<LyricInlinePart> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].text != b[i].text ||
          a[i].startTime != b[i].startTime ||
          a[i].endTime != b[i].endTime) {
        return false;
      }
    }
    return true;
  }

  @override
  bool operator ==(Object other) =>
      other is _WordsKey &&
      other.text == text &&
      _sameParts(other.parts, parts) &&
      listEquals(other.annotations, annotations) &&
      other.style == style &&
      other.annotationStyle == annotationStyle &&
      other.scaler == scaler &&
      other.direction == direction &&
      other.reducedMotion == reducedMotion;

  @override
  int get hashCode => Object.hash(text, parts.length, style, scaler, direction);
}

/// One timed word. Resolves its text the way [Text] does, so it lays out and
/// reads exactly like the plain text it replaces.
class _LineWideWordWidget extends LeafRenderObjectWidget {
  const _LineWideWordWidget({
    required this.word,
    required this.style,
    required this.frame,
    required this.signal,
    required this.config,
    this.chain,
    this.chainIndex = 0,
  });

  final LineWideWord word;
  final TextStyle style;
  final _LineWideFrame frame;
  final Listenable signal;
  final LineWideSweepConfig config;
  final _SweepChain? chain;
  final int chainIndex;

  TextStyle _effectiveStyle(BuildContext context) {
    var effective = style.inherit
        ? DefaultTextStyle.of(context).style.merge(style)
        : style;
    if (MediaQuery.boldTextOf(context)) {
      effective = effective.merge(const TextStyle(fontWeight: FontWeight.bold));
    }
    final height = MediaQuery.maybeLineHeightScaleFactorOverrideOf(context);
    final letterSpacing = MediaQuery.maybeLetterSpacingOverrideOf(context);
    final wordSpacing = MediaQuery.maybeWordSpacingOverrideOf(context);
    if (height != null || letterSpacing != null || wordSpacing != null) {
      effective = effective.merge(
        TextStyle(
          height: height,
          letterSpacing: letterSpacing,
          wordSpacing: wordSpacing,
        ),
      );
    }
    return effective;
  }

  @override
  RenderLineWideWord createRenderObject(BuildContext context) {
    final defaultTextStyle = DefaultTextStyle.of(context);
    return RenderLineWideWord(
      word: word,
      style: _effectiveStyle(context),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      locale: Localizations.maybeLocaleOf(context),
      textHeightBehavior:
          defaultTextStyle.textHeightBehavior ??
          DefaultTextHeightBehavior.maybeOf(context),
      textWidthBasis: defaultTextStyle.textWidthBasis,
      devicePixelRatio: MediaQuery.maybeDevicePixelRatioOf(context) ?? 1,
      frame: frame,
      signal: signal,
      config: config,
      chain: chain,
      chainIndex: chainIndex,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderLineWideWord renderObject,
  ) {
    final defaultTextStyle = DefaultTextStyle.of(context);
    renderObject
      ..word = word
      ..style = _effectiveStyle(context)
      ..textScaler = MediaQuery.textScalerOf(context)
      ..textDirection = Directionality.of(context)
      ..locale = Localizations.maybeLocaleOf(context)
      ..textHeightBehavior =
          defaultTextStyle.textHeightBehavior ??
          DefaultTextHeightBehavior.maybeOf(context)
      ..textWidthBasis = defaultTextStyle.textWidthBasis
      ..devicePixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1
      ..frame = frame
      ..signal = signal
      ..config = config
      ..chain = chain
      ..chainIndex = chainIndex;
  }
}

/// Where Impeller's snapping path draws a glyph whose origin is at device x
/// [x]: the origin floored, plus the quarter pixel baked into its bitmap.
@visibleForTesting
double lineWideSnappedX(double x) {
  final shifted = x + 0.125;
  final whole = shifted.floorToDouble();
  return whole + ((shifted - whole) * 4).floorToDouble() / 4;
}

/// The device x to place a glyph origin at, off Impeller's snapping path, so
/// that the glyph lands on [x].
///
/// Impeller rasterizes a glyph with the quarter pixel of its origin's x baked
/// into the bitmap (`floor(4 * frac(x + 1/8)) / 4`). Under a translate and
/// scale it floors the origin, so that quarter is the only fraction. Under
/// any other transform it places the bitmap at the exact origin, so the
/// quarter is counted twice and the glyph sits up to 3/4 px right of [x]. This
/// picks an origin whose own quarter makes up the difference: exact within
/// 1/8 px of a half-pixel step, otherwise within 1/8 px.
@visibleForTesting
double lineWideUnbakedX(double x) {
  // Keep clear of bucket edges; the engine computes them in single precision.
  const half = 0.125 - 1e-3;
  var best = x;
  var bestErr = double.infinity;
  for (var q = 0; q < 4; q++) {
    final c = q / 4;
    // Origins in bucket c are within 1/8 px of n + c, and draw at origin + c.
    final want = x - c;
    final centre = (want - c).roundToDouble() + c;
    final origin = want.clamp(centre - half, centre + half);
    final err = (origin - want).abs();
    if (err < bestErr) {
      bestErr = err;
      best = origin;
    }
  }
  return best;
}

/// Layout of one grapheme inside a word, in the word's own coordinates.
class _Glyph {
  _Glyph({
    required this.x0,
    required this.x1,
    required this.top,
    required this.bottom,
    required this.ink,
    required this.rtl,
    required this.start,
    required this.end,
  });

  final double x0;
  final double x1;
  final double top;
  final double bottom;
  final bool ink;
  final bool rtl;
  final int start;
  final int end;

  /// Ink coordinates; whitespace takes no width.
  double u0 = 0;
  double u1 = 0;

  /// When the timed front reaches this grapheme's centre.
  Duration reach = Duration.zero;

  /// How long the timed front takes to cross this grapheme.
  Duration slot = Duration.zero;
}

/// Graphemes drawn with one transform. A swelling grapheme is always a run of
/// its own, scaled about its centre on the baseline.
class _Run {
  _Run(this.dy, this.scale, this.cx, this.uMin, this.uMax);

  /// The run's ink graphemes, each drawn whole by its own painter.
  final List<_Glyph> glyphs = [];
  final double dy;
  final double scale;
  final double cx;
  double uMin;
  double uMax;
}

/// Paints one word of a line-wide line: a dim base, the lit text behind the
/// band, and the band itself as the only offscreen layer, bounded to the band.
/// Each grapheme lifts as the front passes it, and a long held word swells
/// and glows. Waiting and settled words paint one paragraph with no layer.
///
/// It is its own repaint boundary and repaints only when its [signal] pings.
class RenderLineWideWord extends RenderBox {
  RenderLineWideWord({
    required this._word,
    required this._style,
    required this._textScaler,
    required this._textDirection,
    this._locale,
    this._textHeightBehavior,
    this._textWidthBasis = TextWidthBasis.parent,
    this._devicePixelRatio = 1,
    required this._frame,
    required this._signal,
    this._config = LineWideSweepConfig.standard,
    this._chain,
    this._chainIndex = 0,
  });

  static const double _far = 1e5;

  LineWideWord _word;
  set word(LineWideWord value) {
    if (value == _word) return;
    _word = value;
    _textChanged();
  }

  TextStyle _style;
  set style(TextStyle value) {
    if (value == _style) return;
    _style = value;
    _textChanged();
  }

  TextScaler _textScaler;
  set textScaler(TextScaler value) {
    if (value == _textScaler) return;
    _textScaler = value;
    _textChanged();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    _textChanged();
  }

  Locale? _locale;
  set locale(Locale? value) {
    if (value == _locale) return;
    _locale = value;
    _textChanged();
  }

  TextHeightBehavior? _textHeightBehavior;
  set textHeightBehavior(TextHeightBehavior? value) {
    if (value == _textHeightBehavior) return;
    _textHeightBehavior = value;
    _textChanged();
  }

  TextWidthBasis _textWidthBasis;
  set textWidthBasis(TextWidthBasis value) {
    if (value == _textWidthBasis) return;
    _textWidthBasis = value;
    _textChanged();
  }

  /// Physical pixels per logical pixel. A settled lift is rounded to whole
  /// physical pixels, and only a lift off that grid is drawn unsnapped.
  double _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    markNeedsPaint();
  }

  double get _dpr => _devicePixelRatio > 0 ? _devicePixelRatio : 1;

  _LineWideFrame _frame;
  set frame(_LineWideFrame value) {
    if (identical(value, _frame)) return;
    _frame = value;
    markNeedsPaint();
  }

  Listenable _signal;
  set signal(Listenable value) {
    if (identical(value, _signal)) return;
    if (attached) _signal.removeListener(markNeedsPaint);
    _signal = value;
    if (attached) _signal.addListener(markNeedsPaint);
    markNeedsPaint();
  }

  LineWideSweepConfig _config;
  set config(LineWideSweepConfig value) {
    if (identical(value, _config)) return;
    _config = value;
    _textChanged();
  }

  /// The chain this word shares its band with, if any. The word reports its
  /// ink to the chain at layout, so a new chain relays it out.
  _SweepChain? _chain;
  set chain(_SweepChain? value) {
    if (identical(value, _chain)) return;
    _chain = value;
    markNeedsLayout();
  }

  int _chainIndex;
  set chainIndex(int value) {
    if (value == _chainIndex) return;
    _chainIndex = value;
    markNeedsLayout();
  }

  TextPainter? _litPainter;
  TextPainter? _scratchPainter;
  TextPainter? _dimPainter;
  double _dimPainterAlpha = -1;

  /// Per-grapheme painters, lit and dimmed, indexed like [_glyphs]. Built only
  /// while the word draws in more than one run, and released once it is drawn
  /// in one piece again. See [_glyphPainter].
  List<TextPainter?> _litGlyphs = const [];
  List<TextPainter?> _dimGlyphs = const [];
  double _dimGlyphsAlpha = -1;

  List<_Glyph> _glyphs = const [];

  /// [_glyphs] in left-to-right order.
  List<_Glyph> _visual = const [];
  WordSweep? _sweep;
  double _fontPx = 14;
  double _longAmount = 0;

  /// Vertical swell pivot: the alphabetic baseline, so a swelling grapheme
  /// grows upward instead of sinking.
  double _baselineY = 0;

  double _maxWidth = double.infinity;

  @visibleForTesting
  int debugPaintCount = 0;
  @visibleForTesting
  int debugLayoutCount = 0;
  @visibleForTesting
  int debugRunCount = 0;

  void _textChanged() {
    _disposePainters();
    markNeedsLayout();
    markNeedsSemanticsUpdate();
  }

  void _disposePainters() {
    _litPainter?.dispose();
    _litPainter = null;
    _scratchPainter?.dispose();
    _scratchPainter = null;
    _disposeDerivedPainters();
  }

  void _disposeDerivedPainters() {
    _dimPainter?.dispose();
    _dimPainter = null;
    _dimPainterAlpha = -1;
    _disposeGlyphPainters();
  }

  void _disposeGlyphPainters() {
    if (_litGlyphs.isEmpty && _dimGlyphs.isEmpty) return;
    for (final painter in [..._litGlyphs, ..._dimGlyphs]) {
      painter?.dispose();
    }
    _litGlyphs = const [];
    _dimGlyphs = const [];
    _dimGlyphsAlpha = -1;
  }

  TextPainter _makePainter(TextStyle style) => TextPainter(
    text: TextSpan(text: _word.text, style: style, locale: _locale),
    textAlign: TextAlign.left,
    textDirection: _textDirection,
    textScaler: _textScaler,
    locale: _locale,
    textHeightBehavior: _textHeightBehavior,
    textWidthBasis: _textWidthBasis,
  );

  TextPainter get _lit => _litPainter ??= _makePainter(_style);
  TextPainter get _scratch => _scratchPainter ??= _makePainter(_style);

  Color get _baseColor => _style.color ?? const Color(0xFFFFFFFF);

  TextPainter _dim(double alpha) {
    if (_dimPainter == null || _dimPainterAlpha != alpha) {
      final color = _baseColor;
      _dimPainter?.dispose();
      _dimPainter = _makePainter(
        _style.copyWith(color: color.withValues(alpha: color.a * alpha)),
      );
      _dimPainterAlpha = alpha;
    }
    return _dimPainter!..layout(maxWidth: _maxWidth);
  }

  /// Grapheme [g] alone, lit or dimmed to [dim]: the whole word in one
  /// paragraph with every other grapheme transparent. Only colour changes
  /// across the spans, so the word shapes, kerns and wraps exactly as in
  /// [_lit], and the transparent glyphs are dropped when the picture is
  /// recorded.
  TextPainter _glyphPainter(_Glyph g, double? dim) {
    final i = _glyphs.indexOf(g);
    if (dim != null && dim != _dimGlyphsAlpha) {
      for (final painter in _dimGlyphs) {
        painter?.dispose();
      }
      _dimGlyphs = const [];
      _dimGlyphsAlpha = dim;
    }
    var cache = dim == null ? _litGlyphs : _dimGlyphs;
    if (cache.length != _glyphs.length) {
      cache = List.filled(_glyphs.length, null);
      dim == null ? _litGlyphs = cache : _dimGlyphs = cache;
    }
    final cached = cache[i];
    if (cached != null) return cached;
    final color = _baseColor;
    final style = dim == null
        ? _style
        : _style.copyWith(color: color.withValues(alpha: color.a * dim));
    const clear = TextStyle(color: Color(0x00000000));
    final text = _word.text;
    return cache[i] = TextPainter(
      text: TextSpan(
        style: style,
        locale: _locale,
        children: [
          if (g.start > 0)
            TextSpan(text: text.substring(0, g.start), style: clear),
          TextSpan(text: text.substring(g.start, g.end)),
          if (g.end < text.length)
            TextSpan(text: text.substring(g.end), style: clear),
        ],
      ),
      textAlign: TextAlign.left,
      textDirection: _textDirection,
      textScaler: _textScaler,
      locale: _locale,
      textHeightBehavior: _textHeightBehavior,
      textWidthBasis: _textWidthBasis,
    )..layout(maxWidth: _maxWidth);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _signal.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _signal.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _disposePainters();
    super.dispose();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  bool get sizedByParent => false;

  @override
  bool hitTestSelf(Offset position) => true;

  // SECTION: layout

  @override
  double computeMinIntrinsicWidth(double height) =>
      (_scratch..layout()).minIntrinsicWidth;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      (_scratch..layout()).maxIntrinsicWidth;

  @override
  double computeMinIntrinsicHeight(double width) =>
      (_scratch..layout(maxWidth: width)).height;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final painter = _scratch..layout(maxWidth: constraints.maxWidth);
    return constraints.constrain(painter.size);
  }

  @override
  double? computeDryBaseline(
    covariant BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final painter = _scratch..layout(maxWidth: constraints.maxWidth);
    return painter.computeDistanceToActualBaseline(baseline);
  }

  @override
  double computeDistanceToActualBaseline(TextBaseline baseline) =>
      _lit.computeDistanceToActualBaseline(baseline);

  @override
  void performLayout() {
    debugLayoutCount++;
    if (_maxWidth != constraints.maxWidth) {
      _maxWidth = constraints.maxWidth;
      _disposeDerivedPainters();
    }
    final painter = _lit..layout(maxWidth: _maxWidth);
    size = constraints.constrain(painter.size);
    _computeGeometry(painter);
  }

  void _computeGeometry(TextPainter painter) {
    _fontPx = _textScaler.scale(_style.fontSize ?? kDefaultFontSize);
    _longAmount = _word.longNoteAmount(_config);
    _baselineY = painter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final wrapped = painter.computeLineMetrics().length > 1;

    final glyphs = <_Glyph>[];
    var offset = 0;
    for (final grapheme in _word.text.characters) {
      final end = offset + grapheme.length;
      final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: offset, extentOffset: end),
      );
      double x0, x1, top, bottom;
      var rtl = _textDirection == TextDirection.rtl;
      if (boxes.isNotEmpty) {
        x0 = boxes.map((b) => b.left).reduce(math.min);
        x1 = boxes.map((b) => b.right).reduce(math.max);
        top = boxes.map((b) => b.top).reduce(math.min);
        bottom = boxes.map((b) => b.bottom).reduce(math.max);
        rtl = boxes.first.direction == TextDirection.rtl;
      } else {
        // Inside a ligature: fall back to caret positions.
        final a = painter.getOffsetForCaret(
          TextPosition(offset: offset),
          Rect.zero,
        );
        final b = painter.getOffsetForCaret(
          TextPosition(offset: end),
          Rect.zero,
        );
        x0 = math.min(a.dx, b.dx);
        x1 = math.max(a.dx, b.dx);
        top = 0;
        bottom = painter.height;
      }
      glyphs.add(
        _Glyph(
          x0: x0,
          x1: x1,
          top: top,
          bottom: bottom,
          ink: grapheme.trim().isNotEmpty,
          rtl: rtl,
          start: offset,
          end: end,
        ),
      );
      offset = end;
    }

    var u = 0.0;
    for (final g in glyphs) {
      g.u0 = u;
      if (g.ink) u += math.max(0, g.x1 - g.x0);
      g.u1 = u;
    }
    final width = u;

    final visual = [...glyphs]
      ..sort((a, b) => (a.x0 + a.x1).compareTo(b.x0 + b.x1));

    double uAt(int at) {
      for (final g in glyphs) {
        if (at <= g.start) return g.u0;
        if (at < g.end) {
          return g.u0 + (g.u1 - g.u0) * (at - g.start) / (g.end - g.start);
        }
      }
      return width;
    }

    final points = <SweepPoint>[
      for (final k in _word.knots) (u: uAt(k.offset), time: k.time),
    ];
    final band = _config.bandWidthEm * _fontPx;
    final sweep = WordSweep(
      points: points,
      width: width,
      band: band,
      whole: wrapped,
      config: _config,
    );
    _chain?.report(
      _chainIndex,
      width: width,
      points: points,
      band: band,
      config: _config,
    );
    for (final g in glyphs) {
      g.reach = sweep.reachTime((g.u0 + g.u1) / 2);
      g.slot = sweep.reachTime(g.u1) - sweep.reachTime(g.u0);
    }
    _glyphs = glyphs;
    _visual = visual;
    _sweep = sweep;
  }

  /// Maps an ink coordinate to x, extending past either end of the ink.
  double _xAt(double u) {
    _Glyph? first, last;
    for (final g in _glyphs) {
      if (!g.ink) continue;
      first ??= g;
      last = g;
      if (u <= g.u1 && u >= g.u0) {
        final t = u - g.u0;
        return g.rtl ? g.x1 - t : g.x0 + t;
      }
    }
    if (first == null || last == null) return 0;
    if (u < 0) return first.rtl ? first.x1 - u : first.x0 + u;
    final extra = u - last.u1;
    return last.rtl ? last.x0 - extra : last.x1 + extra;
  }

  // SECTION: paint

  SweepPhase _phaseAt(Duration pos) {
    final sweep = _sweep;
    if (sweep == null) return SweepPhase.lit;
    if (_frame.reducedMotion) {
      return pos < sweep.start ? SweepPhase.waiting : SweepPhase.lit;
    }
    return _bandAt(sweep, pos).phase;
  }

  /// The band on this word at [pos], in its own ink coordinates: the front
  /// and the band's trailing and leading edges. A chained word reads them
  /// from the chain's sweep, so the band runs on across word boundaries: its
  /// lead reaches into the next word and its tail stays on the previous one.
  /// A wrapped word, or one whose chain has not laid out yet, sweeps alone.
  ({SweepPhase phase, double front, double behind, double ahead}) _bandAt(
    WordSweep local,
    Duration pos,
  ) {
    final chain = _chain;
    final shared = local.whole ? null : chain?.sweep;
    if (chain == null || shared == null) {
      final front = local.frontAt(pos);
      return (
        phase: local.phaseAt(pos),
        front: front,
        behind: front - local.halfBand,
        ahead: front + local.leadFor(front),
      );
    }
    final at = shared.frontAt(pos);
    final front = at - chain.offsetOf(_chainIndex);
    final behind = front - shared.halfBand;
    final ahead = front + shared.leadFor(at);
    final SweepPhase phase;
    if (pos < shared.start || ahead <= 0) {
      phase = SweepPhase.waiting;
    } else if (behind >= local.width) {
      phase = SweepPhase.lit;
    } else {
      phase = SweepPhase.band;
    }
    return (phase: phase, front: front, behind: behind, ahead: ahead);
  }

  double _dimAlpha(double h) {
    final rowOpacity = _frame.rowOpacity;
    // Quantizing a compensated alpha would add steps that reverse the
    // otherwise continuous composite fade.
    if (rowOpacity != null) return rowOpacity.dimAlpha;
    final steps = _config.dimAlphaSteps;
    return (lineWideDimAlpha(h, _config) * steps).round() / steps;
  }

  /// One grapheme's lift, swell and glow. A long note also swells, rises a
  /// little further and glows grapheme by grapheme as the front passes, so the
  /// emphasis travels across the word as a wave.
  ({double dy, double scale, double glow}) _glyphState(
    _Glyph g,
    Duration pos,
    double h,
  ) {
    final sweep = _sweep;
    if (sweep == null || _frame.reducedMotion || !g.ink || h <= 0) {
      return (dy: 0, scale: 1, glow: 0);
    }
    final lift = sweep.liftAt(pos, g.reach);
    final e = _longAmount > 0
        ? _longAmount * sweep.emphasisAt(pos, g.reach, g.slot) * h
        : 0.0;
    final dpr = _dpr;
    // The full lift is whole physical pixels, so a settled grapheme is drawn
    // snapped and as sharp as unlifted text. See [_unsnapSkew].
    final full = (_config.liftEm * _fontPx * dpr).round() / dpr;
    final rise = full * lift * h + _config.emphasisLiftEm * e * _fontPx;
    final dy = -(rise * dpr * 16).round() / (16 * dpr);
    final scale = 1 + (_config.emphasisScale * e * 400).round() / 400;
    // The spring overshoots a little on the way up; the glow does not.
    return (dy: dy, scale: scale, glow: e.clamp(0.0, 1.0));
  }

  /// Groups ink graphemes, in visual order, into runs that share one
  /// transform. A swelling grapheme is always a run of its own. Whitespace
  /// has no ink and belongs to no run.
  List<_Run> _runs(Duration pos, double h) {
    final runs = <_Run>[];
    for (final g in _visual) {
      if (!g.ink) continue;
      final s = _glyphState(g, pos, h);
      final last = runs.isEmpty ? null : runs.last;
      if (last != null && last.scale == 1 && s.scale == 1 && last.dy == s.dy) {
        last
          ..glyphs.add(g)
          ..uMin = math.min(last.uMin, g.u0)
          ..uMax = math.max(last.uMax, g.u1);
        continue;
      }
      runs.add(
        _Run(s.dy, s.scale, (g.x0 + g.x1) / 2, g.u0, g.u1)..glyphs.add(g),
      );
    }
    if (runs.isEmpty) runs.add(_Run(0, 1, 0, 0, 0));
    return runs;
  }

  /// Impeller draws text under a translate-and-scale transform on whole
  /// physical pixels with nearest sampling, so a lift would climb a pixel at a
  /// time. Any skew takes the glyphs off that path: they are placed exactly
  /// and sampled bilinearly. This one moves ink by under 0.001px. Only a run
  /// in motion uses it; a settled one is back on the pixel grid and is drawn
  /// snapped like plain text.
  static const double _unsnapSkew = 1e-5;

  /// Whether [run] sits off the physical pixel grid or is swelling.
  bool _inMotion(_Run run) {
    if (run.scale != 1) return true;
    final px = run.dy * _dpr;
    return (px - px.roundToDouble()).abs() > 1e-6;
  }

  /// [_snapOffset] for this paint, or 0 when no run is in motion.
  double _snap = 0;

  /// Maps the word's own x to device pixels for this paint. Set only while a
  /// run is in motion; see [_unbakeDx].
  double _deviceSx = 1;
  double _deviceTx = 0;

  /// How far the engine moves this word's glyphs when it snaps them to the
  /// physical pixel grid, in the word's own units. The paragraph draws its
  /// glyphs on the baseline rounded to a whole logical pixel, and Impeller
  /// rounds that to a whole physical pixel (`floor(y + 0.5)` both times). A
  /// run in motion is drawn exactly, so shifted by this its path starts and
  /// ends on the snapped text instead of jumping up to half a pixel as it
  /// leaves or rejoins the grid.
  double _snapOffset() {
    final m = getTransformTo(null);
    final sy = m.entry(1, 1);
    // Anything but a translate and scale is drawn unsnapped anyway.
    if (sy == 0 || m.entry(0, 1) != 0 || m.entry(1, 0) != 0) return 0;
    final baseline = (_baselineY + 0.5).floorToDouble();
    final y = (sy * baseline + m.entry(1, 3)) * _dpr;
    return ((y + 0.5).floorToDouble() - y) / (sy * _dpr);
  }

  /// Where [run] is drawn, down from its place in the word.
  double _drawnDy(_Run run) => _inMotion(run) ? run.dy + _snap : run.dy;

  /// Horizontal shift, in the moving [run]'s own units, that puts grapheme
  /// [g] where it belongs. A swelling grapheme goes to its true x. One that
  /// only lifts goes to the x it is snapped to once settled, so it does not
  /// step sideways as it lands. See [lineWideUnbakedX].
  double _unbakeDx(_Glyph g, _Run run) {
    final sx = _deviceSx * run.scale;
    if (sx <= 0) return 0;
    final x = _deviceSx * (run.cx + (g.x0 - run.cx) * run.scale) + _deviceTx;
    final target = run.scale == 1 ? lineWideSnappedX(x) : x;
    return (lineWideUnbakedX(target) - x) / sx;
  }

  /// Paints [runs] lit, or dimmed to [dim]. A settled word in one piece is
  /// one paragraph draw. Otherwise each run draws its graphemes whole, so ink that
  /// reaches past a grapheme's advance (the arm of a kerned 'Y' over its 'o')
  /// moves with its own grapheme instead of being cut at a column edge.
  void _paintRuns(
    Canvas canvas,
    Offset offset,
    double? dim,
    List<_Run> runs,
    bool Function(_Run run) include,
  ) {
    if (runs.length == 1 && !_inMotion(runs.first)) {
      final run = runs.first;
      if (include(run)) {
        (dim == null ? _lit : _dim(dim)).paint(
          canvas,
          offset.translate(0, run.dy),
        );
      }
      return;
    }
    for (final run in runs) {
      if (!include(run)) continue;
      canvas
        ..save()
        ..translate(offset.dx, offset.dy + _drawnDy(run));
      if (run.scale != 1) {
        canvas
          ..translate(run.cx, _baselineY)
          ..scale(run.scale)
          ..translate(-run.cx, -_baselineY);
      }
      final moving = _inMotion(run);
      if (moving) canvas.skew(_unsnapSkew, 0);
      for (final g in run.glyphs) {
        final dx = moving ? _unbakeDx(g, run) : 0.0;
        _glyphPainter(g, dim).paint(canvas, Offset(dx, 0));
      }
      canvas.restore();
    }
  }

  /// The long-note glow. The glyphs are drawn solid into one layer, faded
  /// grapheme by grapheme with a single smooth gradient, then dilated and
  /// blurred together. Blurring after the clip and the fade keeps the halo
  /// continuous across graphemes, and the layer is padded past the blur so
  /// nothing cuts it off.
  void _paintGlow(
    Canvas canvas,
    Offset offset,
    List<_Run> runs,
    Duration pos,
    double h,
  ) {
    final sigma = _config.glowSigmaEm * _fontPx;
    final spread = _config.glowSpreadEm * _fontPx;
    final pad = 3 * sigma + spread + _fontPx * 0.25;
    final rect = (Offset.zero & size).inflate(pad).shift(offset);
    final stops = <double>[];
    final colors = <Color>[];
    var any = false;
    for (final g in _visual) {
      if (!g.ink) continue;
      final glow = _glyphState(g, pos, h).glow.clamp(0.0, 1.0);
      if (glow > 0.004) any = true;
      final x = offset.dx + (g.x0 + g.x1) / 2;
      stops.add(((x - rect.left) / rect.width).clamp(0.0, 1.0));
      colors.add(Color.fromRGBO(255, 255, 255, glow));
    }
    if (!any) return;
    if (stops.length == 1) {
      stops
        ..insert(0, 0)
        ..add(1);
      colors
        ..insert(0, colors.first)
        ..add(colors.last);
    }
    canvas.saveLayer(
      rect,
      Paint()
        ..color = Color.fromRGBO(255, 255, 255, _config.glowPeakAlpha)
        ..imageFilter = ui.ImageFilter.compose(
          outer: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          inner: ui.ImageFilter.dilate(radiusX: spread, radiusY: spread),
        ),
    );
    _paintRuns(canvas, offset, null, runs, (_) => true);
    canvas
      ..drawPaint(
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            rect.centerLeft,
            rect.centerRight,
            colors,
            stops,
          ),
      )
      ..restore();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    debugPaintCount++;
    final canvas = context.canvas;
    final h = _frame.highlight.clamp(0.0, 1.0);
    final sweep = _sweep;
    final dimAlpha = _dimAlpha(h);
    debugRunCount = 1;
    if ((h <= 0 && dimAlpha == 1) || sweep == null) {
      _disposeGlyphPainters();
      _lit.paint(canvas, offset);
      return;
    }
    final pos = _frame.position;
    if (_frame.reducedMotion) {
      _disposeGlyphPainters();
      (_phaseAt(pos) == SweepPhase.lit ? _lit : _dim(dimAlpha)).paint(
        canvas,
        offset,
      );
      return;
    }
    final band = _bandAt(sweep, pos);
    final phase = band.phase;
    if (phase == SweepPhase.waiting) {
      _disposeGlyphPainters();
      _dim(dimAlpha).paint(canvas, offset);
      return;
    }

    final runs = _runs(pos, h);
    debugRunCount = runs.length;
    if (runs.length == 1 && !_inMotion(runs.first)) _disposeGlyphPainters();
    if (runs.any(_inMotion)) {
      _snap = _snapOffset();
      final m = getTransformTo(null);
      _deviceSx = m.entry(0, 0) * _dpr;
      _deviceTx = m.entry(0, 3) * _dpr;
    } else {
      _snap = 0;
    }

    // 1. Glow under everything.
    if (_longAmount > 0) _paintGlow(canvas, offset, runs, pos, h);

    if (phase == SweepPhase.lit) {
      _paintRuns(canvas, offset, null, runs, (_) => true);
      return;
    }

    final front = band.front;
    final behind = band.behind;
    final ahead = band.ahead;

    // 2. Dim wherever the band has not fully lit yet.
    _paintRuns(canvas, offset, dimAlpha, runs, (r) => r.uMax > behind);

    final xs = _xAt(behind);
    final xm = _xAt(front);
    final xe = _xAt(ahead);
    final ltr = xe >= xs;

    // 3. Solid lit text behind the band, overlapping it by 2px.
    if (runs.any((r) => r.uMin < behind)) {
      canvas
        ..save()
        ..clipRect(
          ltr
              ? Rect.fromLTRB(-_far, -_far, offset.dx + xs + 2, _far)
              : Rect.fromLTRB(offset.dx + xs - 2, -_far, _far, _far),
        );
      _paintRuns(canvas, offset, null, runs, (r) => r.uMin < behind);
      canvas.restore();
    }

    // 4. The band: the only offscreen layer, bounded to the band itself.
    final left = math.min(xs, xe);
    final right = math.max(xs, xe);
    if (right - left < 0.5) return;
    final pad = _fontPx * 0.5;
    final bounds = Rect.fromLTRB(
      left,
      -pad,
      right,
      size.height + pad,
    ).shift(offset);
    canvas.saveLayer(bounds, Paint());
    _paintRuns(
      canvas,
      offset,
      null,
      runs,
      (r) => r.uMax > behind && r.uMin < ahead,
    );
    final mid = ((xm - xs) / (xe - xs)).clamp(0.0, 1.0);
    // Mask the whole layer, not just [bounds]: the layer is rounded out to
    // whole pixels, and a rect over only its fractional bounds leaves the edge
    // column unmasked, a thin full-white line where the band should fade out.
    // The gradient clamps, so past the band the text stays clear.
    canvas
      ..drawPaint(
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            Offset(offset.dx + xs, 0),
            Offset(offset.dx + xe, 0),
            const [Color(0xFFFFFFFF), Color(0x80FFFFFF), Color(0x00FFFFFF)],
            [0, mid, 1],
          ),
      )
      ..restore();
  }

  // SECTION: semantics

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..label = _word.text
      ..textDirection = _textDirection;
  }

  // SECTION: test hooks

  @visibleForTesting
  String get debugText => _word.text;

  @visibleForTesting
  List<SweepKnot> get debugKnots => _word.knots;

  @visibleForTesting
  SweepPhase get debugPhase => _phaseAt(_frame.position);

  @visibleForTesting
  double get debugFront {
    final sweep = _sweep;
    return sweep == null ? 0 : _bandAt(sweep, _frame.position).front;
  }

  @visibleForTesting
  double get debugDimAlpha => _dimAlpha(_frame.highlight.clamp(0.0, 1.0));

  @visibleForTesting
  bool get debugIsLongNote => _longAmount > 0;

  /// Pivot of the long-note swell; equals the alphabetic baseline.
  @visibleForTesting
  double get debugScalePivotY => _baselineY;

  /// Shift that puts a moving run's baseline on the engine's snapped one.
  @visibleForTesting
  double get debugSnapOffset => _snapOffset();

  ({double dy, double scale, double glow}) _debugState(int grapheme) =>
      _glyphState(
        _glyphs[grapheme],
        _frame.position,
        _frame.highlight.clamp(0.0, 1.0),
      );

  /// Vertical offset of grapheme [grapheme], negative when lifted. Includes
  /// the extra rise of a swelling long note.
  @visibleForTesting
  double debugLiftOf(int grapheme) => _debugState(grapheme).dy;

  @visibleForTesting
  double debugScaleOf(int grapheme) => _debugState(grapheme).scale;

  /// Glow strength of grapheme [grapheme] in `[0, 1]`.
  @visibleForTesting
  double debugGlowOf(int grapheme) => _debugState(grapheme).glow;
}
