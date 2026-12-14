import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../constants/app_defaults.dart';
import '../models/lyric_model.dart';
import '../utils/furigana_helper.dart';
import 'line_wide_lyric.dart';
import 'ruby_text.dart';

part 'lyric_background_line.dart';

class LyricLine extends StatelessWidget {
  static const Duration _translationAnimationDuration = Duration(
    milliseconds: 260,
  );
  static const Duration _translationReverseAnimationDuration = Duration(
    milliseconds: 200,
  );

  static final Expando<List<LyricInlinePart>> _mergedInlinePartsCache = Expando(
    'mergedInlineParts',
  );
  static final RegExp _wordOrNumberPattern = RegExp(
    r'[\p{L}\p{N}]',
    unicode: true,
  );
  static final RegExp _bracketOrQuotePattern = RegExp(
    '[()\\[\\]{}<>（）［］｛｝〈〉《》「」『』【】〔〕“”‘’"\']',
  );
  static final RegExp _punctuationOrSymbolPattern = RegExp(
    r'[\p{P}\p{S}]',
    unicode: true,
  );

  final Lyric lyric;

  /// The row is lit right now: its own time window covers the playback
  /// position, so overlapping lines can be lit together. Paint (opacity,
  /// scale, blur, the rich sweep) follows this alone.
  final bool isHighlighted;

  /// The row is the list's focus (the last line that has started) and the
  /// scroll target. Layout follows this alone, see [isHighlighted].
  final bool isFocus;
  final bool isPrerendered;

  /// The next row, within the line lead-in of starting: it comes into focus
  /// early so it is already clear when its first word plays.
  final bool isApproaching;

  /// In the scrolling list only the fade and blur follow every focus change.
  /// Standalone rows can supply a fixed [distance] instead.
  final ({int row, ValueListenable<int> focus})? listPosition;
  final double _distance;

  double get distance {
    final position = listPosition;
    return position == null
        ? _distance
        : (position.row - position.focus.value).toDouble();
  }

  final bool isManualScrolling;
  final bool blurEnabled;
  final bool inViewport;
  final double fontSize;
  final double inactiveScale;
  final bool translationHighlightOnly;
  final bool experimentalRichInlineFontSizeGlitching;
  final bool experimentalAnnotationFontSizeGlitching;

  /// User setting: fall back from the default line-wide band to the per-part
  /// lift-off, where only a long part runs a progress wipe.
  final bool reduceMotion;

  /// Rich-sync word segments shorter than this are rendered as a whole instead
  /// of animating a per-word progress wipe. See `_RichPartState`.
  final Duration richSyncThreshold;
  final Duration adjustedPosition;
  final bool isPlaying;

  /// Bumped by the provider on every resync (line change, seek, backward jump).
  /// Lets the rich-sync animation restart even when a seek lands on a position
  /// equal to the one already shown, e.g. double-tapping the current line to
  /// replay it from its start.
  final int resyncGeneration;

  const LyricLine({
    super.key,
    required this.lyric,
    required this.isHighlighted,
    required this.isFocus,
    required this.isPrerendered,
    this.isApproaching = false,
    required this.fontSize,
    required this.inactiveScale,
    required this.translationHighlightOnly,
    required this.experimentalRichInlineFontSizeGlitching,
    required this.experimentalAnnotationFontSizeGlitching,
    this.reduceMotion = false,
    this.richSyncThreshold = const Duration(
      milliseconds: AppDefaults.richSyncThresholdMs,
    ),
    required this.adjustedPosition,
    required this.isPlaying,
    this.resyncGeneration = 0,
    this.listPosition,
    this._distance = 0,
    this.isManualScrolling = false,
    this.blurEnabled = true,
    this.inViewport = true,
  });

  @override
  Widget build(BuildContext context) {
    final lyric = this.lyric;
    final isHighlighted = this.isHighlighted;
    final isFocus = this.isFocus;
    final inViewport = this.inViewport;
    final fontSize = this.fontSize;
    final inactiveScale = this.inactiveScale;
    final translationHighlightOnly = this.translationHighlightOnly;

    // Layout follows the focus row alone: a row can keep its highlight after
    // the focus moved on (an overlapping line that is still sounding), and a
    // row above the focus that changed its height mid-track would slide the
    // whole column without a re-anchor. Paint (opacity, scale, blur, the sweep
    // and the line-wide band) follows [isHighlighted] alone.
    final bool shouldDisplayTranslation =
        (isFocus || !translationHighlightOnly) &&
        lyric.translation != null &&
        lyric.translation!.isNotEmpty;

    final lineStyle = TextStyle(
      fontFamily: 'Outfit',
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      color: Colors.white,
      height: 1.2,
    );

    final scaledText = AnimatedScale(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutQuart,
      scale: isHighlighted ? 1.0 : inactiveScale,
      alignment: Alignment.centerLeft,
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutQuart,
        style: lineStyle,
        child: Builder(
          builder: (context) {
            final mainText = (lyric.inlineParts?.isNotEmpty ?? false)
                ? _KeepRich(
                    lyric: lyric,
                    rich: isHighlighted || isPrerendered,
                    active: _wordsActive,
                    inViewport: inViewport,
                    builder: (context, rich) => _buildText(context, rich: rich),
                  )
                : _buildText(context, rich: false);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Rich and plain text differ in height by a pixel or two
                // (Outfit lays a line of placeholders out slightly taller).
                // Ease the switch instead of shifting the rows around it.
                AnimatedSize(
                  duration: lyricRowFocusInDuration,
                  curve: lyricRowFocusInCurve,
                  alignment: Alignment.topLeft,
                  clipBehavior: Clip.none,
                  child: mainText,
                ),
                if (lyric.hasBackground)
                  // Same easing as the main text for the rich/plain switch.
                  AnimatedSize(
                    duration: lyricRowFocusInDuration,
                    curve: lyricRowFocusInCurve,
                    alignment: Alignment.topLeft,
                    clipBehavior: Clip.none,
                    child: _KeepRich(
                      lyric: lyric,
                      rich:
                          (isHighlighted || isPrerendered) &&
                          LyricBackgroundLine.isTimed(lyric.backgroundParts!),
                      active: _wordsActive,
                      inViewport: inViewport,
                      builder: (context, rich) => LyricBackgroundLine(
                        parts: _getMergedInlineParts(lyric.backgroundParts!),
                        rich: rich,
                        lineWide: !reduceMotion,
                        adjustedPosition: adjustedPosition,
                        isPlaying: isPlaying,
                        isHighlighted: _wordsActive,
                        resyncGeneration: resyncGeneration,
                        richSyncThreshold: richSyncThreshold,
                        experimentalRichInlineFontSizeGlitching:
                            experimentalRichInlineFontSizeGlitching,
                      ),
                    ),
                  ),
                _buildTranslationSwitcher(shouldDisplayTranslation),
              ],
            );
          },
        ),
      ),
    );

    // Keep the same subtree when entering/leaving the viewport so _RowFocus
    // can snap the blur on entry without remounting the text or its animations.
    final position = listPosition;
    final focused = position == null
        ? _buildRowFocus(scaledText)
        : ListenableBuilder(
            listenable: inViewport
                ? position.focus
                : const AlwaysStoppedAnimation<int>(0),
            builder: (context, child) => _buildRowFocus(child!),
            child: scaledText,
          );

    return AnimatedPadding(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutQuart,
      padding: EdgeInsets.symmetric(
        vertical: isFocus ? 20 : 12,
        horizontal: 24,
      ),
      child: focused,
    );
  }

  Widget _buildRowFocus(Widget child) {
    const minOpacity = 0.4;
    final delta = distance.abs();
    final opacity = !inViewport
        ? minOpacity
        : isHighlighted
        ? 1.0
        : isManualScrolling
        ? 0.55
        : isApproaching
        ? 0.7
        : (minOpacity / (delta * 0.5 + 1)).clamp(0.05, minOpacity);
    final blur =
        inViewport && !_wordsActive && !isManualScrolling && blurEnabled
        ? (delta * 1.5).clamp(0.0, 4.0)
        : 0.0;
    return _RowFocus(
      opacity: opacity,
      dimWords: _wordsActive,
      sigma: blur,
      focusing: _wordsActive,
      manualScrolling: isManualScrolling,
      inViewport: inViewport,
      child: child,
    );
  }

  /// Whether the words play: on the current row, and already on the next
  /// one while it approaches, so it is dimmed and waiting like the current
  /// row and its first word starts on time. The scale follows
  /// [isHighlighted]; padding and the translation stay on the focus row
  /// ([distance] `0`) so an overlapping lit row does not change its height.
  bool get _wordsActive => isHighlighted || isApproaching;

  Widget _buildTranslationSwitcher(bool shouldDisplayTranslation) {
    final translation = lyric.translation;
    return AnimatedSwitcher(
      duration: _translationAnimationDuration,
      reverseDuration: _translationReverseAnimationDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) {
        final children = <Widget>[...previousChildren, ?currentChild];
        if (children.isEmpty) return const SizedBox.shrink();
        return Stack(
          alignment: AlignmentDirectional.topStart,
          children: children,
        );
      },
      transitionBuilder: (child, animation) {
        final offset = Tween<Offset>(
          begin: const Offset(0, -0.12),
          end: Offset.zero,
        ).animate(animation);

        return FadeTransition(
          opacity: animation,
          child: SizeTransition(
            sizeFactor: animation,
            alignment: AlignmentDirectional.topStart,
            child: SlideTransition(position: offset, child: child),
          ),
        );
      },
      child: shouldDisplayTranslation
          ? Builder(
              key: ValueKey<String>('translation:$translation'),
              builder: (context) {
                final style = DefaultTextStyle.of(context).style;
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    translation!,
                    style: style.copyWith(
                      fontSize: (style.fontSize! * 0.65).roundToDouble(),
                      height: 1.2,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                    textAlign: TextAlign.left,
                  ),
                );
              },
            )
          : const SizedBox.shrink(key: ValueKey<String>('translation:none')),
    );
  }

  /// Ruby for rich (word level) lines.
  ///
  /// An annotated kanji run is rendered as one plain ruby block (`青空月光` with
  /// あおぞらげっこう above it) even when the rich sync payload splits it into
  /// several parts: parts cannot share one reading, and repeating the reading
  /// above each of them would print it once per kanji. Everything outside the
  /// annotated runs stays a rich widget, so the progress wipe is kept where it
  /// can be.
  Widget _buildRichAnnotatedText(
    BuildContext context,
    List<FuriganaAnnotation> annotations,
    List<LyricInlinePart> parts,
  ) {
    final text = lyric.text;
    final baseStyle = DefaultTextStyle.of(context).style;
    final annotationStyle = baseStyle.copyWith(
      fontSize: (baseStyle.fontSize ?? 36) * 0.42,
      height: 1.0,
      fontWeight: FontWeight.w600,
      color: Colors.white60,
    );
    final richTextStyle = baseStyle.copyWith(
      color: Colors.white,
      fontSize: experimentalRichInlineFontSizeGlitching
          ? (baseStyle.fontSize ?? 36) / 0.9
          : baseStyle.fontSize,
      height: 1.2,
    );

    // Word level ranges in line coordinates. Richify can merge parts from
    // another provider, whose boundaries do not line up, so each part is
    // re-anchored in the line text instead of trusting the running offset.
    final ranges = <({int start, int end, LyricInlinePart part})>[];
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

    final spans = <InlineSpan>[];

    void addRichRange(int from, int to) {
      if (to <= from) return;
      for (final range in ranges) {
        final clipStart = from > range.start ? from : range.start;
        final clipEnd = to < range.end ? to : range.end;
        if (clipEnd <= clipStart) continue;
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _RichPart(
              text: text.substring(clipStart, clipEnd),
              startTime: range.part.startTime,
              endTime: range.part.endTime,
              style: richTextStyle,
              adjustedPosition: adjustedPosition,
              isPlaying: isPlaying,
              isHighlighted: _wordsActive,
              richSyncThreshold: richSyncThreshold,
              resyncGeneration: resyncGeneration,
            ),
          ),
        );
      }
    }

    final sorted = [...annotations]..sort((a, b) => a.start.compareTo(b.start));
    var cursor = 0;
    for (final annotation in sorted) {
      final start = annotation.start.clamp(0, text.length);
      final end = annotation.end.clamp(0, text.length);
      if (end <= start) continue;
      addRichRange(cursor, start);
      // The annotated run may span several word level parts; they are merged
      // into one rich part (keeping its style and progress wipe) instead of
      // being flattened to plain text, and the reading is stacked above it.
      final covered = [
        for (final range in ranges)
          if (range.start < end && range.end > start) range,
      ];
      final richBase = _RichPart(
        text: text.substring(start, end),
        startTime: covered.isEmpty
            ? Duration.zero
            : covered.first.part.startTime,
        endTime: covered.isEmpty ? Duration.zero : covered.last.part.endTime,
        style: richTextStyle,
        adjustedPosition: adjustedPosition,
        isPlaying: isPlaying,
        isHighlighted: _wordsActive,
        richSyncThreshold: richSyncThreshold,
        resyncGeneration: resyncGeneration,
      );

      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: RubyText(
            reading: Text(
              annotation.reading,
              style: annotationStyle,
              maxLines: 1,
              overflow: TextOverflow.clip,
            ),
            base: richBase,
          ),
        ),
      );
      cursor = end;
    }
    addRichRange(cursor, text.length);

    return Text.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.left,
      style: baseStyle,
    );
  }

  /// Renders the line as ruby text: each annotated run shows its reading above
  /// the original characters. Flutter has no ruby support, so every run becomes
  /// a [WidgetSpan] holding a two line column.
  Widget _buildAnnotatedText(
    BuildContext context,
    List<FuriganaAnnotation> annotations,
  ) {
    final baseStyle = DefaultTextStyle.of(context).style;
    // On the platforms that shrink the text inside a widget span, the ruby base
    // has to grow the same way the rich parts do, otherwise the annotated kanji
    // print smaller than the kana around them.
    final annotationBaseStyle = experimentalAnnotationFontSizeGlitching
        ? baseStyle.copyWith(fontSize: (baseStyle.fontSize ?? 36) / 0.9)
        : null;
    final annotationStyle = baseStyle.copyWith(
      fontSize: (baseStyle.fontSize ?? 36) * 0.42,
      height: 1.0,
      fontWeight: FontWeight.w600,
      color: Colors.white60,
    );

    final text = lyric.text;
    final spans = <InlineSpan>[];
    var index = 0;
    for (final annotation in annotations) {
      if (annotation.start > index) {
        spans.add(TextSpan(text: text.substring(index, annotation.start)));
      }
      if (annotation.end > annotation.start) {
        spans.add(
          WidgetSpan(
            // `RubyText` reports the base text's baseline, so the kanji stays
            // exactly on the line's baseline with the reading above it.
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: RubyText(
              reading: Text(
                annotation.reading,
                style: annotationStyle,
                maxLines: 1,
                overflow: TextOverflow.clip,
              ),
              base: Text(
                text.substring(annotation.start, annotation.end),
                style: annotationBaseStyle,
              ),
            ),
          ),
        );
      }
      index = annotation.end;
    }
    if (index < text.length) {
      spans.add(TextSpan(text: text.substring(index)));
    }

    return Text.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.left,
      style: baseStyle,
    );
  }

  Widget _buildText(BuildContext context, {required bool rich}) {
    final parts = rich ? lyric.inlineParts : null;
    final annotations = lyric.annotations;
    if (parts == null || parts.isEmpty || (reduceMotion && parts.length == 1)) {
      if (annotations != null && annotations.isNotEmpty) {
        return _buildAnnotatedText(context, annotations);
      }
      return Text(
        parts?.singleOrNull?.text ?? lyric.text,
        textAlign: TextAlign.left,
        style: DefaultTextStyle.of(context).style,
      );
    }

    if (!reduceMotion && parts.length > 1) {
      return _buildLineWide(context);
    }
    if (annotations != null && annotations.isNotEmpty) {
      return _buildRichAnnotatedText(context, annotations, parts);
    }

    final richTextStyle = DefaultTextStyle.of(context).style.copyWith(
      color: Colors.white,
      fontSize: experimentalRichInlineFontSizeGlitching
          ? DefaultTextStyle.of(context).style.fontSize! / 0.9
          : DefaultTextStyle.of(context).style.fontSize!,
      height: 1.2,
    );

    final inlineParts = _getMergedInlineParts(parts);

    return Text.rich(
      TextSpan(
        children: inlineParts.map<InlineSpan>((part) {
          if (part.text.trim().isEmpty) {
            return TextSpan(text: part.text, style: richTextStyle);
          }
          return WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _RichPart(
              text: part.text,
              startTime: part.startTime,
              endTime: part.endTime,
              style: richTextStyle,
              adjustedPosition: adjustedPosition,
              isPlaying: isPlaying,
              isHighlighted: _wordsActive,
              richSyncThreshold: richSyncThreshold,
              resyncGeneration: resyncGeneration,
            ),
          );
        }).toList(),
      ),
      textAlign: TextAlign.left,
    );
  }

  /// Line-wide rich wipe: one soft band sweeps across the whole line instead
  /// of each word wiping on its own. See [LineWideLyric].
  Widget _buildLineWide(BuildContext context) {
    final baseStyle = DefaultTextStyle.of(context).style;
    final richTextStyle = baseStyle.copyWith(
      color: Colors.white,
      fontSize: experimentalRichInlineFontSizeGlitching
          ? (baseStyle.fontSize ?? 36) / 0.9
          : baseStyle.fontSize,
      height: 1.2,
    );

    final annotations = lyric.annotations;
    final parts = lyric.inlineParts!;
    final annotated = annotations != null && annotations.isNotEmpty;
    return LineWideLyric(
      text: lyric.text,
      parts: annotated ? parts : _getMergedInlineParts(parts),
      annotations: annotated ? annotations : null,
      style: richTextStyle,
      annotationStyle: annotated
          ? baseStyle.copyWith(
              fontSize: (baseStyle.fontSize ?? 36) * 0.42,
              height: 1.0,
              fontWeight: FontWeight.w600,
              color: Colors.white60,
            )
          : null,
      adjustedPosition: adjustedPosition,
      isPlaying: isPlaying,
      resyncGeneration: resyncGeneration,
      isHighlighted: _wordsActive,
    );
  }

  List<LyricInlinePart> _getMergedInlineParts(List<LyricInlinePart> parts) {
    final cached = _mergedInlinePartsCache[parts];
    if (cached != null) {
      return cached;
    }

    final merged = _mergeAttachedPunctuation(parts);
    _mergedInlinePartsCache[parts] = merged;
    return merged;
  }

  List<LyricInlinePart> _mergeAttachedPunctuation(List<LyricInlinePart> parts) {
    if (parts.length < 2) return parts;

    final merged = <LyricInlinePart>[];
    for (int i = 0; i < parts.length; i++) {
      final part = parts[i];
      final next = i + 1 < parts.length ? parts[i + 1] : null;

      if (_isSingleQuote(part.text) &&
          merged.isNotEmpty &&
          !_isWhitespace(merged.last.text)) {
        final previous = merged.removeLast();
        if (next != null && !_isWhitespace(next.text)) {
          merged.add(
            LyricInlinePart(
              startTime: previous.startTime,
              endTime: _latestEndTime(previous.endTime, next.endTime),
              text: previous.text + part.text + next.text,
            ),
          );
          i++;
        } else {
          merged.add(
            LyricInlinePart(
              startTime: previous.startTime,
              endTime: _latestEndTime(previous.endTime, part.endTime),
              text: previous.text + part.text,
            ),
          );
        }
      } else if (merged.isNotEmpty &&
          _isAttachablePunctuation(part.text) &&
          !_endsWithWhitespace(merged.last.text)) {
        final previous = merged.removeLast();
        merged.add(
          LyricInlinePart(
            startTime: previous.startTime,
            endTime: _latestEndTime(previous.endTime, part.endTime),
            text: previous.text + part.text,
          ),
        );
      } else {
        merged.add(part);
      }
    }

    return merged;
  }

  bool _isSingleQuote(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    return trimmed.split('').every((char) => char == '\'' || char == '’');
  }

  bool _isAttachablePunctuation(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    if (trimmed.contains(_wordOrNumberPattern)) {
      return false;
    }
    if (trimmed.contains(_bracketOrQuotePattern)) {
      return false;
    }
    return trimmed.contains(_punctuationOrSymbolPattern);
  }

  bool _endsWithWhitespace(String text) {
    return text.isNotEmpty && text[text.length - 1].trim().isEmpty;
  }

  bool _isWhitespace(String text) {
    return text.trim().isEmpty;
  }

  Duration _latestEndTime(Duration a, Duration b) {
    return a > b ? a : b;
  }
}

class _RichPart extends StatefulWidget {
  final String text;
  final Duration startTime;
  final Duration endTime;
  final TextStyle style;
  final Duration adjustedPosition;
  final bool isPlaying;
  final bool isHighlighted;
  final Duration richSyncThreshold;
  final int resyncGeneration;

  const _RichPart({
    required this.text,
    required this.startTime,
    required this.endTime,
    required this.style,
    required this.adjustedPosition,
    required this.isPlaying,
    required this.isHighlighted,
    required this.richSyncThreshold,
    required this.resyncGeneration,
  });

  @override
  State<_RichPart> createState() => _RichPartState();
}

class _RichPartState extends State<_RichPart>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Timer? _startTimer;
  bool _hasReachedStartTime = false;
  static const Duration _defaultProgressAnimationDuration = Duration(
    milliseconds: 500,
  );
  static const Duration _positionResyncThreshold = Duration(milliseconds: 400);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.endTime - widget.startTime,
    );
    _syncControllerWithPlayback();
  }

  @override
  void didUpdateWidget(_RichPart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final durationChanged =
        widget.endTime - widget.startTime !=
        oldWidget.endTime - oldWidget.startTime;
    if (durationChanged) {
      _controller.duration = widget.endTime - widget.startTime;
    }

    final timingChanged =
        widget.startTime != oldWidget.startTime ||
        widget.endTime != oldWidget.endTime;
    final playbackChanged = widget.isPlaying != oldWidget.isPlaying;
    final positionDelta = widget.adjustedPosition - oldWidget.adjustedPosition;
    final positionJumped =
        positionDelta < Duration.zero ||
        positionDelta > _positionResyncThreshold;
    // A resync landing on the same position (double-tap replay) leaves
    // adjustedPosition unchanged, so re-sync on the generation bump too.
    final resynced = widget.resyncGeneration != oldWidget.resyncGeneration;

    if (durationChanged ||
        timingChanged ||
        playbackChanged ||
        positionJumped ||
        resynced ||
        !widget.isPlaying) {
      _syncControllerWithPlayback();
    }
  }

  @override
  void dispose() {
    _startTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _syncControllerWithPlayback() {
    _startTimer?.cancel();

    final duration = widget.endTime - widget.startTime;
    final durationMs = duration.inMilliseconds;

    if (durationMs <= 0) {
      if (widget.adjustedPosition < widget.startTime) {
        _hasReachedStartTime = false;
        if (_controller.value != 0) _controller.value = 0;
        if (_controller.isAnimating) _controller.stop();
        if (widget.isPlaying) {
          _startTimer = Timer(widget.startTime - widget.adjustedPosition, () {
            if (!mounted || !widget.isPlaying) return;
            setState(() {
              _hasReachedStartTime = true;
            });
            _controller.value = 1.0;
          });
        }
        return;
      }

      _hasReachedStartTime = true;
      if (_controller.value != 1) _controller.value = 1;
      if (_controller.isAnimating) _controller.stop();
      return;
    }

    if (widget.adjustedPosition < widget.startTime) {
      _hasReachedStartTime = false;
      if (_controller.value != 0) _controller.value = 0;
      if (_controller.isAnimating) _controller.stop();
      if (widget.isPlaying) {
        _startTimer = Timer(widget.startTime - widget.adjustedPosition, () {
          if (!mounted || !widget.isPlaying) return;
          setState(() {
            _hasReachedStartTime = true;
          });
          _controller.value = 0.0;
          _controller.forward();
        });
      }
      return;
    }

    if (widget.adjustedPosition >= widget.endTime) {
      _hasReachedStartTime = true;
      if (_controller.value != 1) _controller.value = 1;
      if (_controller.isAnimating) _controller.stop();
      return;
    }

    _hasReachedStartTime = true;

    final double targetProgress =
        (widget.adjustedPosition - widget.startTime).inMilliseconds /
        durationMs;

    if (!widget.isPlaying) {
      if ((_controller.value - targetProgress).abs() > 0.01) {
        _controller.value = targetProgress;
      }
      if (_controller.isAnimating) _controller.stop();
      return;
    }

    final double diffMs = ((_controller.value - targetProgress) * durationMs)
        .abs();
    if (_controller.value == 0.0 || diffMs > 400) {
      _controller.value = targetProgress;
    }

    if (!_controller.isAnimating && _controller.value < 1.0) {
      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = widget.endTime - widget.startTime;
    final rowOpacity = LyricRowOpacity.maybeOf(context);

    final baseText = Text(
      widget.text,
      textAlign: TextAlign.left,
      style: widget.style,
    );

    return AnimatedBuilder(
      animation: Listenable.merge([_controller, ?rowOpacity?.opacity]),
      builder: (context, child) {
        final progress = _controller.value;
        final bool isLifting = _hasReachedStartTime;
        final bool isShort =
            duration < widget.richSyncThreshold ||
            (widget.text.length <= 1 &&
                widget.text.contains(
                  RegExp(r'[\p{P}\p{S}]', unicode: true),
                )); // check for punctuation

        // A row that loses the highlight lets its sung words settle with the
        // row's fade-out, so they are back on the baseline when it switches
        // to plain text, instead of dropping 2px then.
        final bool lifted = isLifting && widget.isHighlighted;
        return RepaintBoundary(
          child: AnimatedContainer(
            duration: !widget.isHighlighted
                ? lyricRowFocusOutDuration
                : isShort
                ? _defaultProgressAnimationDuration
                : duration + const Duration(milliseconds: 150),
            curve: widget.isHighlighted
                ? Curves.easeOutQuint
                : lyricRowFocusOutCurve,
            transform: Matrix4.translationValues(0, lifted ? -2 : 0, 0),
            child: Stack(
              children: [
                AnimatedOpacity(
                  duration: isShort && isLifting
                      ? const Duration(milliseconds: 75)
                      : Duration.zero,
                  opacity: isShort && isLifting
                      ? 1.0
                      : rowOpacity?.dimAlpha ??
                            (widget.isHighlighted ? 0.4 : 1.0),
                  child: child!,
                ),
                if (isLifting && !isShort)
                  Positioned.fill(
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (Rect bounds) {
                        if (bounds.width <= 0) {
                          return const LinearGradient(
                            colors: [Colors.transparent, Colors.transparent],
                          ).createShader(bounds);
                        }
                        final totalWidth = bounds.width;
                        final fadeWidth = totalWidth * 0.15;
                        final pRight = totalWidth * progress * 1.15;
                        final pLeft = pRight - fadeWidth;

                        final alignLeft = (pLeft / totalWidth) * 2 - 1;
                        final alignRight = (pRight / totalWidth) * 2 - 1;

                        return LinearGradient(
                          begin: Alignment(alignLeft, 0),
                          end: Alignment(alignRight, 0),
                          // Transparent white, not Colors.transparent: fading
                          // toward transparent black goes through grey and
                          // dips below the dim base just ahead of the edge.
                          colors: const [Colors.white, Color(0x00FFFFFF)],
                        ).createShader(bounds);
                      },
                      child: child, // Uses the exact same cached Text layout
                    ),
                  ),
              ],
            ),
          ),
        );
      },
      child: baseText,
    );
  }
}

/// A row's focus styling: its opacity and its blur, tweened.
///
/// Losing focus during playback is slow, and the blur holds sharp for a
/// moment first, so for a beat the outgoing and incoming rows are both
/// readable. Gaining focus, and any change made by starting or ending a manual
/// scroll, is quick. A row that has only just learned it is in the viewport
/// (a seek mounts rows before layout says so) snaps its blur instead.
class _RowFocus extends StatefulWidget {
  const _RowFocus({
    required this.opacity,
    required this.dimWords,
    required this.sigma,
    required this.focusing,
    required this.manualScrolling,
    required this.inViewport,
    required this.child,
  });

  final double opacity;
  final bool dimWords;
  final double sigma;

  /// Becoming current or about to: always the quick transition.
  final bool focusing;
  final bool manualScrolling;
  final bool inViewport;
  final Widget child;

  @override
  State<_RowFocus> createState() => _RowFocusState();
}

class _RowFocusState extends State<_RowFocus>
    with SingleTickerProviderStateMixin {
  static const Curve _blurOutCurve = Interval(
    0.35,
    1,
    curve: Curves.easeInOutCubic,
  );

  late final AnimationController _blur = AnimationController(
    vsync: this,
    value: 1,
  );
  late double _from = widget.sigma;
  late double _to = widget.sigma;
  Curve _blurCurve = lyricRowFocusInCurve;

  /// How the latest opacity change animates. Decided only when the target
  /// changes, so later rebuilds do not swap the curve mid-tween.
  bool _quickFade = true;

  double get _sigma =>
      lerpDouble(_from, _to, _blurCurve.transform(_blur.value))!;

  @override
  void didUpdateWidget(_RowFocus oldWidget) {
    super.didUpdateWidget(oldWidget);
    final manualToggled = widget.manualScrolling != oldWidget.manualScrolling;
    if (widget.opacity != oldWidget.opacity) {
      _quickFade = widget.focusing || manualToggled;
    }
    if (widget.sigma == _to) return;
    if (!widget.inViewport || !oldWidget.inViewport) {
      _blur.value = 1;
      _from = _to = widget.sigma;
      return;
    }
    _from = _sigma;
    _to = widget.sigma;
    final slow = _to > _from && !manualToggled;
    _blurCurve = slow ? _blurOutCurve : lyricRowFocusInCurve;
    _blur.duration = slow ? lyricRowFocusOutDuration : lyricRowFocusInDuration;
    _blur.forward(from: 0);
  }

  @override
  void dispose() {
    _blur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Impeller's blur radius is zero up to half a physical pixel of sigma.
    // Opening a filter layer that early can clip the first glyph diagonally
    // as the row shrinks. The row scale is inside the filter.
    final minSigma = 0.5 / MediaQuery.devicePixelRatioOf(context);
    return _AnimatedRowOpacity(
      duration: _quickFade ? lyricRowFocusInDuration : lyricRowFocusOutDuration,
      curve: _quickFade ? lyricRowFocusInCurve : lyricRowFocusOutCurve,
      opacity: widget.opacity,
      dimWords: widget.dimWords,
      child: AnimatedBuilder(
        animation: _blur,
        child: widget.child,
        builder: (context, child) {
          final sigma = _sigma;
          return ImageFiltered(
            enabled: sigma > minSigma,
            imageFilter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
            child: child,
          );
        },
      ),
    );
  }
}

class _AnimatedRowOpacity extends ImplicitlyAnimatedWidget {
  const _AnimatedRowOpacity({
    required this.opacity,
    required this.dimWords,
    required this.child,
    required super.duration,
    required super.curve,
  });

  final double opacity;
  final bool dimWords;
  final Widget child;

  @override
  ImplicitlyAnimatedWidgetState<_AnimatedRowOpacity> createState() =>
      _AnimatedRowOpacityState();
}

class _AnimatedRowOpacityState
    extends ImplicitlyAnimatedWidgetState<_AnimatedRowOpacity> {
  Tween<double>? _opacity;
  Tween<double>? _unsungOpacity;
  late Animation<double> _rowFade;
  late Animation<double> _unsungFade;

  @override
  void didUpdateWidget(_AnimatedRowOpacity oldWidget) {
    // The implicit animation replaces its curve before evaluating the old
    // tweens. Capture their displayed values first so reversing a focus fade
    // with a different curve starts at exactly the same brightness.
    final rowOpacity = _rowFade.value;
    final unsungOpacity = _unsungFade.value;
    super.didUpdateWidget(oldWidget);
    if (widget.opacity != oldWidget.opacity ||
        widget.dimWords != oldWidget.dimWords) {
      _opacity!.begin = rowOpacity;
      _unsungOpacity!.begin = unsungOpacity;
    }
  }

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _opacity = visitor(
      _opacity,
      widget.opacity,
      (dynamic value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
    _unsungOpacity = visitor(
      _unsungOpacity,
      widget.opacity * (widget.dimWords ? 0.4 : 1.0),
      (dynamic value) => Tween<double>(begin: value as double),
    ) as Tween<double>?;
  }

  @override
  void didUpdateTweens() {
    _rowFade = animation.drive(_opacity!);
    _unsungFade = animation.drive(_unsungOpacity!);
  }

  @override
  Widget build(BuildContext context) => LyricRowOpacity(
    opacity: _rowFade,
    unsungOpacity: _unsungFade,
    child: FadeTransition(opacity: _rowFade, child: widget.child),
  );
}

/// Whether a row renders rich (per-word) text.
///
/// A row whose words were [active] stays rich until it leaves the viewport,
/// even if it was prerendered as an adjacent row in between. Switching mid-fade
/// would turn unsung words white; switching later would shift a settled list.
class _KeepRich extends StatefulWidget {
  const _KeepRich({
    required this.lyric,
    required this.rich,
    required this.active,
    required this.inViewport,
    required this.builder,
  });

  final Lyric lyric;
  final bool rich;
  final bool active;
  final bool inViewport;
  final Widget Function(BuildContext context, bool rich) builder;

  @override
  State<_KeepRich> createState() => _KeepRichState();
}

class _KeepRichState extends State<_KeepRich> {
  /// The viewport flag can read false for a frame while a list rebuild
  /// settles, so a held row lets go only once it has stayed out this long.
  static const Duration _outOfViewGrace = Duration(milliseconds: 250);

  bool _holding = false;
  Timer? _release;
  ({double width, double height})? _offscreenSize;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _offscreenSize = null;
  }

  @override
  void didUpdateWidget(_KeepRich oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lyric != widget.lyric) _offscreenSize = null;
    if (_offscreenSize != null && (widget.inViewport || widget.rich)) {
      _offscreenSize = null;
      _holding = true;
    }
    if (oldWidget.rich && oldWidget.active) _holding = true;
    if (!_holding) return;
    if (widget.rich || widget.active || widget.inViewport) {
      _release?.cancel();
      _release = null;
      return;
    }
    _release ??= Timer(_outOfViewGrace, () {
      _release = null;
      if (!mounted || widget.rich || widget.active || widget.inViewport) return;
      // An offscreen row still contributes to the scroll extent. Replacing
      // word placeholders with plain text can change wrapping and move every
      // visible row after the scroll has already settled.
      final box = context.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        _offscreenSize = (
          width: box.constraints.maxWidth,
          height: box.size.height,
        );
      }
      setState(() => _holding = false);
    });
  }

  @override
  void dispose() {
    _release?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.builder(context, widget.rich || _holding);
    final size = _offscreenSize;
    if (size == null) return child;
    // Discard the measurement when the text style or scaling changes.
    DefaultTextStyle.of(context);
    MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth != size.width) return child;
        return SizedBox(height: size.height, child: child);
      },
    );
  }
}
