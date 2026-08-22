import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/performance_tier.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// The container the whole auth flow lives inside, and the one place in the
/// product that is allowed to show off.
///
/// **The signature is the edge.** A band of brand light travels around the
/// card's border, decelerating, and comes to rest at the top-left corner
/// where the eye starts reading. It is the CSS `conic-gradient` border
/// trick — Uiverse's `ShadowShahriar/nervous-goat-3` masks a rotating conic
/// gradient to a ring, `SelfMadeSystem/swift-bullfrog-34` spins one behind
/// a card and blurs a copy of it for bloom — rebuilt as a [SweepGradient]
/// stroked onto a rounded-rect path, which is what Flutter has instead of
/// `mask-composite`.
///
/// **It stops.** CLAUDE.md §1.5 asks for lines that draw themselves, flow
/// for a while and then settle, explicitly not an infinite loop, because
/// §1.9 does not count idle frames as free. So the sweep runs a little over
/// two revolutions on a decelerating curve and then the controller is
/// done: a card sitting untouched on a table costs nothing.
///
/// **One pane of glass, and nothing glass inside it.** §10 forbids nesting
/// blurred surfaces — two stacked panels double a ~1.2ms GPU cost for a
/// difference nobody can see. This is the only [BackdropFilter] on the
/// screen; the controls inside it use flat translucent fills.
class AuroraCard extends StatefulWidget {
  const AuroraCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.fromLTRB(24, 28, 24, 24),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  State<AuroraCard> createState() => _AuroraCardState();
}

class _AuroraCardState extends State<AuroraCard>
    with SingleTickerProviderStateMixin {
  /// Revolutions before the light settles. Two and a bit: one full lap
  /// reads as a loading spinner, three is a fairground.
  static const double _turns = 2.35;
  static const Duration _settleDuration = Duration(milliseconds: 5200);

  /// Where the light comes to rest — measured from the top edge, so the
  /// bright point lands just before the top-left corner, above the first
  /// line of type.
  static const double _restAngle = -math.pi * 0.78;

  static const double _radius = 30;
  static const double _borderWidth = 1.4;
  static const double _blurSigma = 28;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _settleDuration,
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.reducedMotion ||
        PerformanceScope.of(context) == PerformanceTier.minimal) {
      // Straight to the resting frame. The edge is still lit and still
      // asymmetric — the thing that was removed is the travel, not the
      // decoration, which is what the setting actually asks for.
      _controller.value = 1;
      return;
    }
    unawaited(_controller.forward());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tier = PerformanceScope.of(context);

    // Glass needs something behind it worth refracting, and here there is:
    // a moving clip. On a device that has already dropped the backdrop's
    // own blur, a second full-screen blur is the last thing to add back.
    final useGlass = tier.blursBackdrop;

    final surface = colors.surface.withValues(
      alpha: useGlass ? (isDark ? 0.62 : 0.72) : (isDark ? 0.94 : 0.97),
    );

    Widget body = DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(_radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            // A specular lift across the top-left face, so the pane reads
            // as tilted into the light rather than as a flat rectangle of
            // translucent paint.
            Colors.white.withValues(alpha: isDark ? 0.055 : 0.42),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0, 0.55],
        ),
      ),
      child: Padding(padding: widget.padding, child: widget.child),
    );

    if (useGlass) {
      body = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: _blurSigma, sigmaY: _blurSigma),
        child: body,
      );
    }

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeOutQuart.transform(_controller.value);
          final angle = _restAngle + (1 - t) * _turns * 2 * math.pi;
          return CustomPaint(
            painter: _EdgeLightPainter(
              angle: angle,
              // The light is brightest while it travels and calms down as
              // it settles, so the card arrives with presence and then
              // stops asking for attention.
              intensity: isDark ? 1 : 0.82,
              travelling: 1 - t,
              radius: _radius,
              width: _borderWidth,
              restColor: colors.border,
              isDark: isDark,
            ),
            child: child,
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: body,
        ),
      ),
    );
  }
}

/// Strokes the card's outline with a rotating sweep of brand colour, plus a
/// blurred copy of the same stroke for bloom.
class _EdgeLightPainter extends CustomPainter {
  const _EdgeLightPainter({
    required this.angle,
    required this.intensity,
    required this.travelling,
    required this.radius,
    required this.width,
    required this.restColor,
    required this.isDark,
  });

  final double angle;
  final double intensity;

  /// 1 while the light is moving, 0 once it has settled. Drives the bloom,
  /// which is the expensive half: at rest there is no blurred pass at all.
  final double travelling;

  final double radius;
  final double width;
  final Color restColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(width / 2),
      Radius.circular(radius - width / 2),
    );

    // The resting hairline underneath, so the three quarters of the border
    // the light is not currently on still reads as an edge rather than
    // fading into the backdrop.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = restColor.withValues(alpha: isDark ? 0.55 : 0.75),
    );

    // Four stops rather than a smooth two-colour sweep: a hard-ish arrival
    // and a long tail is what makes it read as one travelling light instead
    // of a rainbow ring. The last stop repeats the first so the seam at
    // 360° is invisible.
    final sweep = SweepGradient(
      transform: GradientRotation(angle),
      colors: [
        AppColors.gradientTop.withValues(alpha: 0.95 * intensity),
        AppColors.gradientMid.withValues(alpha: 0.65 * intensity),
        AppColors.gradientBottom.withValues(alpha: 0),
        AppColors.gradientBottom.withValues(alpha: 0),
        AppColors.gradientTop.withValues(alpha: 0.95 * intensity),
      ],
      stops: const [0, 0.10, 0.30, 0.88, 1],
    ).createShader(rect);

    if (travelling > 0.02) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 4
          ..shader = sweep
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 9 * travelling),
      );
    }

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = sweep,
    );
  }

  @override
  bool shouldRepaint(_EdgeLightPainter oldDelegate) =>
      oldDelegate.angle != angle ||
      oldDelegate.travelling != travelling ||
      oldDelegate.restColor != restColor ||
      oldDelegate.isDark != isDark;
}
