part of 'lyric_line.dart';

/// Background-vocal sub line ([Lyric.backgroundParts]) drawn under the main
/// line, Unison style: smaller and dimmer, sweeping word by word on its own
/// timing while the row is active.
///
/// Rendering follows the main line: per-word [_RichPart] wipes, the
/// [LineWideLyric] band in line-wide mode, and static text when rich sync is
/// off or the parts carry no timing (zeroed by the timestamp strip, or an
/// untimed `x-bg` span).
class LyricBackgroundLine extends StatelessWidget {
  /// Size relative to the main line font.
  static const double fontScale = 0.6;

  /// Extra dimming on top of the row opacity, in every state.
  static const double opacity = 0.6;

  final List<LyricInlinePart> parts;
  final bool rich;
  final bool lineWide;
  final Duration adjustedPosition;
  final bool isPlaying;
  final bool isHighlighted;
  final int resyncGeneration;
  final Duration richSyncThreshold;

  /// Same correction as the main line: on platforms that shrink text inside
  /// a widget span, the rich and line-wide forms grow by 1 / 0.9 so they
  /// match the static form.
  final bool experimentalRichInlineFontSizeGlitching;

  const LyricBackgroundLine({
    super.key,
    required this.parts,
    required this.rich,
    required this.lineWide,
    required this.adjustedPosition,
    required this.isPlaying,
    required this.isHighlighted,
    required this.resyncGeneration,
    required this.richSyncThreshold,
    this.experimentalRichInlineFontSizeGlitching = false,
  });

  static bool isTimed(List<LyricInlinePart> parts) =>
      parts.any((part) => part.endTime > Duration.zero);

  @override
  Widget build(BuildContext context) {
    final base = DefaultTextStyle.of(context).style;
    final style = base.copyWith(
      fontSize: ((base.fontSize ?? 36) * fontScale).roundToDouble(),
      height: 1.2,
      color: Colors.white,
    );
    final richStyle = experimentalRichInlineFontSizeGlitching
        ? style.copyWith(fontSize: style.fontSize! / 0.9)
        : style;
    // The same untrimmed text in every branch, so plain and rich match.
    final text = parts.map((part) => part.text).join();

    final Widget child;
    if (!rich || !isTimed(parts) || (!lineWide && parts.length == 1)) {
      child = Text(text, style: style, textAlign: TextAlign.left);
    } else if (lineWide && parts.length > 1) {
      child = LineWideLyric(
        text: text,
        parts: parts,
        style: richStyle,
        adjustedPosition: adjustedPosition,
        isPlaying: isPlaying,
        resyncGeneration: resyncGeneration,
        isHighlighted: isHighlighted,
      );
    } else {
      child = Text.rich(
        TextSpan(
          children: [
            for (final part in parts)
              if (part.text.trim().isEmpty)
                TextSpan(text: part.text, style: richStyle)
              else
                WidgetSpan(
                  alignment: PlaceholderAlignment.baseline,
                  baseline: TextBaseline.alphabetic,
                  child: _RichPart(
                    text: part.text,
                    startTime: part.startTime,
                    endTime: part.endTime,
                    style: richStyle,
                    adjustedPosition: adjustedPosition,
                    isPlaying: isPlaying,
                    isHighlighted: isHighlighted,
                    richSyncThreshold: richSyncThreshold,
                    resyncGeneration: resyncGeneration,
                  ),
                ),
          ],
        ),
        textAlign: TextAlign.left,
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Opacity(opacity: opacity, child: child),
    );
  }
}
