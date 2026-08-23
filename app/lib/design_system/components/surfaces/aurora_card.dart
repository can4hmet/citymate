import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// The container the whole auth flow lives inside, and the one place in the
/// product that is allowed to show off.
///
/// **The signature is the edge.** A band of brand light travels around the
/// card's border, decelerating, and parks at the top-left corner, where it
/// stays. It is the CSS `conic-gradient` border trick — Uiverse's
/// `ShadowShahriar/nervous-goat-3` masks a rotating conic gradient to a
/// ring, `SelfMadeSystem/swift-bullfrog-34` spins one behind a card and
/// blurs a copy of it for bloom — rebuilt as a [SweepGradient] stroked onto
/// a rounded-rect path, which is what Flutter has instead of
/// `mask-composite`.
///
/// **It parks; it does not switch off.** §1.5 asks for lines that draw
/// themselves, flow for a while and then settle rather than looping forever,
/// and two earlier versions read the second half of that as "and then stop
/// existing": the travelling arc was bright, the parked one lost its halo
/// and its width, and arriving looked like burning out. What settles now is
/// only the *travel*. The arc keeps its thickness and its glow, and a
/// near-white core goes on sliding slowly along its length — the light is
/// parked, not extinguished. Under reduced motion the core stands still
/// too.
///
/// **Under it is a full border that never moves.** The lit arc covers about
/// a third of the perimeter; the rest is an ordinary line in the border
/// colour at full strength, so the card has four visible sides at all times
/// and never blends into the ground behind it.
///
/// **The card is glass, and it is glass without a [BackdropFilter].** The
/// blur was the right tool over a video and is the wrong one over a flat
/// ground: blurring a uniform field returns the same uniform field, so §10's
/// warning applies exactly — a full GPU pass bought for no visible
/// difference. What actually reads as glass is three things the blur was
/// never doing: a translucent fill that lets the backdrop's one pool of
/// brand light show through, a diagonal sheen falling from the top-left
/// corner, and a bright inner edge along the two lit sides. Those are free.
class AuroraCard extends StatefulWidget {
  const AuroraCard({
    required this.child,
    super.key,
    this.padding = const EdgeInsets.fromLTRB(22, 16, 22, 22),
  });

  /// Holds the parked arc's core still, for tests.
  ///
  /// The core is the one deliberately endless animation in the product, and
  /// an endless animation is exactly what `pumpAndSettle` cannot settle: any
  /// test that pumps an auth screen waits for it until it times out. This is
  /// the same escape hatch Flutter gives its own text cursor
  /// ([EditableText.debugDeterministicCursor]) for the same reason, named
  /// after what it does rather than after the test that needed it.
  ///
  /// Off in the product. Set once in a test file's `main`.
  static bool debugStaticCore = false;

  final Widget child;
  final EdgeInsets padding;

  @override
  State<AuroraCard> createState() => _AuroraCardState();
}

class _AuroraCardState extends State<AuroraCard> with TickerProviderStateMixin {
  /// Revolutions before the light settles. Two and a bit: one full lap
  /// reads as a loading spinner, three is a fairground.
  static const double _turns = 2.35;
  static const Duration _settleDuration = Duration(milliseconds: 5200);

  /// Where the light parks.
  ///
  /// The bright band spans the sweep's first tenth, so a rotation of −153°
  /// puts its centre on −135°: the top-left corner. That is where the eye
  /// starts reading, and the near end of the diagonal the card's own
  /// specular highlight runs along.
  static const double _restAngle = -math.pi * 0.85;

  static const double _radius = 30;
  static const double _borderWidth = 1.6;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _settleDuration,
  );

  /// The life inside the parked arc: a bright core sliding from one end of
  /// it to the other and back. Slow and small on purpose — it has to read as
  /// the light being lit, not as a second animation starting.
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  bool _started = false;
  Animation<double>? _routeAnimation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (context.reducedMotion || AuroraCard.debugStaticCore) {
      // Straight to the parked frame, core held mid-arc. The edge is still
      // lit and still asymmetric — what is removed is movement, not the
      // decoration.
      _controller.value = 1;
      _shimmer.value = 0.5;
      return;
    }
    unawaited(_shimmer.repeat(reverse: true));

    // **Held until the page has finished arriving.** Started immediately it
    // ran underneath the push transition: by the time the screen was still
    // the light had already been round twice and parked, so on every screen
    // after the first it looked like it never ran at all. Waiting for the
    // route's own animation makes the sweep the first thing that happens
    // once the page is there.
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null || animation.isCompleted) {
      unawaited(_controller.forward());
      return;
    }
    _routeAnimation = animation..addStatusListener(_onRouteStatus);
  }

  void _onRouteStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _routeAnimation = null;
    if (mounted) unawaited(_controller.forward());
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteStatus);
    _controller.dispose();
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_controller, _shimmer]),
        builder: (context, child) {
          final t = Curves.easeOutQuart.transform(_controller.value);
          return CustomPaint(
            painter: _EdgeLightPainter(
              angle: _restAngle + (1 - t) * _turns * 2 * math.pi,
              travelling: 1 - t,
              core: Curves.easeInOut.transform(_shimmer.value),
              radius: _radius,
              width: _borderWidth,
              restColor: colors.border,
              isDark: isDark,
            ),
            child: child,
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(_radius),
            // Translucent, so the pool of light behind the card shows
            // through it and the panel has something to be *in front of*.
            // Opaque, this was a white rectangle and nothing else.
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                // The sheen: brighter where the light falls, settling across
                // the diagonal. This is what makes the panel read as tilted
                // into the light rather than as a flat rectangle of paint.
                //
                // **Both stops are pulled off the surface colour and held
                // under full opacity.** A card at the surface colour and 86%
                // is a white slab with a rounded corner; what says glass is
                // that the panel is a *shade* — a pale grey lifted off its
                // ground — and that the ground is faintly legible through
                // it. 0.62 → 0.72 is where the pool of light behind it is
                // visible without the text on top of it having to compete.
                Color.lerp(
                  colors.surface,
                  isDark ? Colors.white : const Color(0xFFDDE4EE),
                  isDark ? 0.12 : 0.55,
                )!.withValues(alpha: isDark ? 0.72 : 0.72),
                Color.lerp(
                  colors.surface,
                  isDark ? Colors.white : const Color(0xFFC9D3E2),
                  isDark ? 0.02 : 0.5,
                )!.withValues(alpha: isDark ? 0.58 : 0.62),
              ],
              stops: const [0, 0.7],
            ),
            boxShadow: [
              // §10 separates a card from its ground with a soft shadow in
              // light and a hairline in dark. Both get a shadow here — on a
              // flat ground it is what stops the panel reading as a painted
              // region of the page — and the dark one is simply deeper.
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14),
                blurRadius: 30,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: Padding(padding: widget.padding, child: widget.child),
        ),
      ),
    );
  }
}

/// Strokes the card's outline: a full border that never moves, and over it a
/// travelling arc of brand light that parks at the top-left corner.
class _EdgeLightPainter extends CustomPainter {
  const _EdgeLightPainter({
    required this.angle,
    required this.travelling,
    required this.core,
    required this.radius,
    required this.width,
    required this.restColor,
    required this.isDark,
  });

  final double angle;

  /// 1 while the light is moving, 0 once it has parked. Drives the bloom,
  /// which is the expensive half: parked, there is no blurred pass at all.
  final double travelling;

  /// Where the bright core sits along the lit arc: 0 at its leading edge,
  /// 1 near its tail.
  final double core;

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

    // **The permanent line, at full strength.** This used to be a hairline
    // at half alpha, on the reasoning that the lit arc was the edge and the
    // rest only had to hint at one. On a flat ground that is wrong twice
    // over: three quarters of the card had no visible boundary at all, and
    // the arc then read as a stray highlight rather than as light on an
    // edge. In light mode it also carries a little of the brand, because
    // #C7CEDA between a pale card and a pale ground has almost nothing to be
    // seen against.
    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = isDark
            ? restColor
            : Color.lerp(restColor, AppColors.gradientBottom, 0.42)!,
    );

    // A lit arc across the sweep's first 30%, transparent for the rest, with
    // the same colour at 0 and 1 so the join at 360° is invisible. Inside the
    // arc a near-white core slides between the two bounds below — that is
    // the part that keeps moving after the arc has parked, and it is the
    // whole difference between a light and a painted stripe.
    const coreNear = 0.045;
    const coreFar = 0.225;
    final corePosition = coreNear + (coreFar - coreNear) * core;

    final sweep = SweepGradient(
      transform: GradientRotation(angle),
      colors: [
        AppColors.gradientTop.withValues(alpha: isDark ? 0.85 : 0.95),
        // **The core goes the opposite way in each theme.** On a dark card
        // it brightens toward white, which is what a light does against
        // black. On a pale one white *is* the card, so the same rule made
        // the core invisible — there it deepens toward the gradient's own
        // far end instead. Both read as a hot spot; only the direction of
        // "hot" changes with what it is sitting on.
        if (isDark)
          Color.lerp(AppColors.gradientTop, Colors.white, 0.55)!
        else
          AppColors.gradientBottom,
        AppColors.gradientMid.withValues(alpha: isDark ? 0.45 : 0.6),
        AppColors.gradientBottom.withValues(alpha: 0),
        AppColors.gradientBottom.withValues(alpha: 0),
        AppColors.gradientTop.withValues(alpha: isDark ? 0.85 : 0.95),
      ],
      stops: [0, corePosition, 0.30, 0.42, 0.88, 1],
    ).createShader(rect);

    // **The halo is permanent, and it used to fade out with the travel.**
    // That is what made the light look like it thinned and died as it
    // arrived: the arc itself never changed, but everything around it did,
    // so parking read as switching off. It now keeps a resting glow and only
    // the *extra* spread belongs to the movement. The cost is one blurred
    // stroke on a static painter — drawn once and cached with the layer,
    // not per frame, because a parked card produces no frames at all.
    canvas
      ..drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 4
          ..shader = sweep
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 7 + 9 * travelling),
      )
      // The arc itself, over the permanent line and twice its width. The
      // width and the halo above are both constant: nothing about the arc
      // changes when it parks except that it stops travelling.
      ..drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 2
          ..shader = sweep,
      );
  }

  @override
  bool shouldRepaint(_EdgeLightPainter oldDelegate) =>
      oldDelegate.angle != angle ||
      oldDelegate.travelling != travelling ||
      oldDelegate.core != core ||
      oldDelegate.restColor != restColor ||
      oldDelegate.isDark != isDark;
}
