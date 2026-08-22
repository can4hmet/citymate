import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// The live password meter: three segments and one line of text.
///
/// **Segments rather than one continuous bar.** A single bar filling
/// smoothly says "stronger" without saying *how much stronger*, and there
/// is nothing continuous underneath it to measure — the policy is three
/// discrete rules. Three segments say exactly what they mean: one lit is
/// one rule met.
///
/// **The lit segments carry the brand gradient across all three**, so the
/// third one completing finishes a sweep that started at the first. Each
/// segment is painted with its slice of a single gradient rather than its
/// own copy, which is the difference between a meter that fills and three
/// bars that happen to be next to each other.
///
/// **The colour changes only at the end.** Segments light in brand blue
/// while filling and turn green when all three pass. Colouring the way up
/// red-amber-green makes a half-typed password look like a failure, which
/// is CLAUDE.md §10's "renk veridir" argument applied to a control people
/// meet at their most impatient: the only state worth a functional colour
/// here is *done*.
class StrengthLadder extends StatelessWidget {
  const StrengthLadder({
    required this.satisfied,
    required this.total,
    required this.message,
    super.key,
  });

  /// How many rules currently pass.
  final int satisfied;

  /// How many there are. Read from the policy rather than hard-coded, so
  /// adding a fourth rule does not silently leave a meter that can never
  /// fill.
  final int total;

  /// The one line under the bar: the requirement while empty, what is
  /// still missing once typing starts, a confirmation when done.
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final complete = total > 0 && satisfied >= total;
    final messageColor = complete ? colors.success : colors.textTertiary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 5,
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                for (var i = 0; i < total; i++) ...[
                  if (i > 0) const SizedBox(width: 5),
                  Expanded(
                    child: _Segment(
                      index: i,
                      total: total,
                      lit: i < satisfied,
                      complete: complete,
                      trackColor: colors.border,
                      successColor: colors.success,
                      fullWidth: constraints.maxWidth,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Live region: the meter is the only thing that answers "why can't
        // I submit", and a screen-reader user gets no benefit from three
        // coloured rectangles.
        Semantics(
          liveRegion: true,
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 220),
            style: AppTextStyles.bodySmall.copyWith(
              color: messageColor,
              height: 1.4,
            ),
            child: Text(message),
          ),
        ),
      ],
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.index,
    required this.total,
    required this.lit,
    required this.complete,
    required this.trackColor,
    required this.successColor,
    required this.fullWidth,
  });

  final int index;
  final int total;
  final bool lit;
  final bool complete;
  final Color trackColor;
  final Color successColor;
  final double fullWidth;

  @override
  Widget build(BuildContext context) {
    // 260ms with a slight delay per segment, so filling three at once —
    // which happens on a paste from a password manager — reads as a sweep
    // rather than a flash.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: lit ? 1 : 0),
      duration: Duration(milliseconds: 260 + index * 60),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => CustomPaint(
        painter: _SegmentPainter(
          progress: t,
          complete: complete,
          index: index,
          total: total,
          trackColor: trackColor,
          successColor: successColor,
          fullWidth: fullWidth,
        ),
      ),
    );
  }
}

class _SegmentPainter extends CustomPainter {
  const _SegmentPainter({
    required this.progress,
    required this.complete,
    required this.index,
    required this.total,
    required this.trackColor,
    required this.successColor,
    required this.fullWidth,
  });

  final double progress;
  final bool complete;
  final int index;
  final int total;
  final Color trackColor;
  final Color successColor;
  final double fullWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(3),
    );
    // The empty meter has to be legible as an empty meter. Drawn in the
    // border colour rather than the muted fill: on a translucent card the
    // fill is within a few percent of the card itself, and a track nobody
    // can see reads as three segments that have not loaded.
    canvas.drawRRect(
      track,
      Paint()..color = trackColor.withValues(alpha: 0.55),
    );

    if (progress <= 0) return;

    final filled = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width * progress, size.height),
      const Radius.circular(3),
    );

    if (complete) {
      canvas.drawRRect(filled, Paint()..color = successColor);
      return;
    }

    // The slice of the whole-row gradient that belongs to this segment.
    // Shifting the shader left by the segment's own offset is what makes
    // three separate painters draw one continuous sweep.
    final shaderRect = Rect.fromLTWH(
      -(fullWidth / total) * index,
      0,
      fullWidth,
      size.height,
    );
    canvas.drawRRect(
      filled,
      Paint()
        ..shader = const LinearGradient(
          colors: [
            AppColors.gradientTop,
            AppColors.gradientMid,
            AppColors.gradientBottom,
          ],
        ).createShader(shaderRect),
    );
  }

  @override
  bool shouldRepaint(_SegmentPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.complete != complete ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.fullWidth != fullWidth;
}
