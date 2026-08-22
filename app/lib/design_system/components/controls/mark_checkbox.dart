import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A checkbox that draws its own tick.
///
/// Material's [Checkbox] arrives with a 48×48 tap target it will not give
/// up, a ripple, a hard-coded 2px border radius and a tick animation with
/// no hook to slow down or restyle. On a consent row — the one control in
/// this product with a legal consequence — it is worth more than that.
///
/// The tick is drawn along its own length rather than faded in, which is
/// what every animated checkbox on Uiverse does with `stroke-dasharray` and
/// `stroke-dashoffset` (`LeonKohli/average-impala-100` is the clearest
/// example, and its `bookmark-pop` overshoot is the box scale here). Flutter
/// has no dash-offset on a stroke, so the path is rebuilt each frame up to
/// the drawn length — the same result, computed rather than declared.
///
/// Ticking is the affirmative act, so it is the one that gets the
/// overshoot and the haptic; unticking simply reverses.
class MarkCheckbox extends StatefulWidget {
  const MarkCheckbox({
    required this.value,
    required this.onChanged,
    super.key,
    this.hasError = false,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Drawn in the error colour when a required consent was not given and
  /// submit was pressed anyway.
  final bool hasError;

  final String? semanticLabel;

  @override
  State<MarkCheckbox> createState() => _MarkCheckboxState();
}

class _MarkCheckboxState extends State<MarkCheckbox>
    with SingleTickerProviderStateMixin {
  static const double _boxSize = 24;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: const Duration(milliseconds: 200),
    value: widget.value ? 1 : 0,
  );

  @override
  void didUpdateWidget(MarkCheckbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) return;
    if (context.reducedMotion) {
      _controller.value = widget.value ? 1 : 0;
      return;
    }
    unawaited(widget.value ? _controller.forward() : _controller.reverse());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle() {
    final onChanged = widget.onChanged;
    if (onChanged == null) return;
    if (!widget.value) unawaited(HapticFeedback.selectionClick());
    onChanged(!widget.value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabled = widget.onChanged != null;

    return Semantics(
      checked: widget.value,
      enabled: enabled,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? _toggle : null,
        // 44 for the touch target, 24 for the box. §1.6 asks for the first
        // and the design asks for the second; a padded GestureDetector is
        // how both are true at once.
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => SizedBox(
                width: _boxSize,
                height: _boxSize,
                child: CustomPaint(
                  painter: _MarkPainter(
                    progress: _controller.value,
                    enabled: enabled,
                    hasError: widget.hasError,
                    border: colors.border,
                    errorColor: colors.error,
                    fill: colors.surfaceMuted,
                    isDark: isDark,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter({
    required this.progress,
    required this.enabled,
    required this.hasError,
    required this.border,
    required this.errorColor,
    required this.fill,
    required this.isDark,
  });

  final double progress;
  final bool enabled;
  final bool hasError;
  final Color border;
  final Color errorColor;
  final Color fill;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    // The box overshoots to 112% at the midpoint and settles back — the
    // `bookmark-pop` keyframe, which is the whole reason the tick registers
    // as a decision rather than a state change.
    final pop = progress == 0 || progress == 1
        ? 1.0
        : 1 + 0.12 * Curves.easeOut.transform(1 - (progress - 0.5).abs() * 2);

    final side = size.width * pop;
    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: side,
      height: side,
    );
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(8));

    final fillAlpha = enabled ? (isDark ? 0.5 : 0.7) : (isDark ? 0.25 : 0.45);
    canvas.drawRRect(
      rrect,
      Paint()..color = fill.withValues(alpha: fillAlpha * (1 - progress)),
    );

    if (progress > 0) {
      // The brand gradient floods in from the top-left corner, which is the
      // corner the tick is about to start from.
      //
      // The fade is baked into the gradient's own stops rather than set on
      // the Paint: once a shader is assigned, `Paint.color` is ignored
      // entirely, so the obvious `..color = white.withValues(alpha: t)`
      // silently does nothing and the fill snaps to full strength on the
      // first frame.
      canvas.drawRRect(
        rrect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.gradientTop.withValues(alpha: progress),
              AppColors.gradientBottom.withValues(alpha: progress),
            ],
          ).createShader(rect),
      );
    }

    final strokeColor = hasError
        ? errorColor
        : progress > 0.5
        ? Colors.transparent
        : border.withValues(alpha: enabled ? 1 : 0.45);

    if (strokeColor.a > 0) {
      canvas.drawRRect(
        rrect.deflate(0.85),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.7
          ..color = strokeColor,
      );
    }

    if (progress <= 0.25) return;

    // The tick starts a quarter of the way in, so the box has visibly
    // filled before the mark appears inside it.
    final t = ((progress - 0.25) / 0.75).clamp(0.0, 1.0);
    final w = size.width;
    final h = size.height;
    final a = Offset(w * 0.26, h * 0.52);
    final b = Offset(w * 0.44, h * 0.70);
    final c = Offset(w * 0.75, h * 0.31);

    final firstLength = (b - a).distance;
    final total = firstLength + (c - b).distance;
    final drawn = total * Curves.easeOutCubic.transform(t);

    final path = Path()..moveTo(a.dx, a.dy);
    if (drawn <= firstLength) {
      final k = firstLength == 0 ? 0.0 : drawn / firstLength;
      path.lineTo(a.dx + (b.dx - a.dx) * k, a.dy + (b.dy - a.dy) * k);
    } else {
      final k = ((drawn - firstLength) / (c - b).distance).clamp(0.0, 1.0);
      path
        ..lineTo(b.dx, b.dy)
        ..lineTo(b.dx + (c.dx - b.dx) * k, b.dy + (c.dy - b.dy) * k);
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = AppColors.onBrand,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.enabled != enabled ||
      oldDelegate.hasError != hasError ||
      oldDelegate.border != border ||
      oldDelegate.fill != fill ||
      oldDelegate.isDark != isDark;
}
