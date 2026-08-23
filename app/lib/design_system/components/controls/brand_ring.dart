import 'dart:async';

import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// An even ring in the brand's light blue, with one bright point travelling
/// around it.
///
/// **Painted, not decorated, and that is the whole reason this widget
/// exists.** [Border] inside a [BoxDecoration] was the obvious way to draw
/// these rings and it produced visibly uneven ones: a fractional width lands
/// between device pixels, and because a box border is built as four
/// sub-paths rather than one stroked outline, the top and bottom edges
/// resolve their coverage differently. On a 2.75× screen the result reads as
/// a hand-drawn rectangle — thicker along the bottom, thinner across the
/// top. One stroked path at a single width has no seams to disagree about.
///
/// The travelling light is measured along that same path with
/// `PathMetrics`, so it follows the corners exactly instead of being
/// approximated by a rotating sweep gradient.
///
/// **A beam, not a dot.** The first version drew a bright core with a glow
/// around it and it read as a bead sliding along a wire — a hard object on
/// the ring rather than light in it, and loud enough to pull the eye off the
/// form. What is here now has no endpoints at all: the segment is stroked in
/// pieces whose opacity rises and falls across its length, so it fades up
/// out of the ring and back down into it. Flutter cannot run a gradient
/// along a curved path, and this is what it has instead.
///
/// Endless by design; §1.5 wants a lit edge to stay lit rather than run once
/// and stop. Stilled by reduced motion and by [AmbientMotion.debugStill].
class BrandRing extends StatefulWidget {
  const BrandRing({
    required this.child,
    super.key,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.width = 1.2,
    this.enabled = true,
  });

  final Widget child;

  /// Ignored when [shape] is a circle.
  final BorderRadius? borderRadius;

  final BoxShape shape;
  final double width;

  /// A disabled control keeps the ring and loses the beam: the edge still
  /// says "this is a control", the movement no longer says "press me".
  final bool enabled;

  @override
  State<BrandRing> createState() => _BrandRingState();
}

class _BrandRingState extends State<BrandRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // Slow. A point that laps a 38px pill quickly is a loading indicator;
    // one this slow is a highlight that happens to move.
    duration: const Duration(milliseconds: 4200),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.reducedMotion || AmbientMotion.debugStill) {
      // Parked a third of the way round: across the top edge, off-centre, so
      // a still ring still looks lit rather than merely outlined.
      _controller.value = 0.32;
      return;
    }
    unawaited(_controller.repeat());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => CustomPaint(
          foregroundPainter: _RingPainter(
            progress: _controller.value,
            width: widget.width,
            radius: widget.borderRadius,
            isCircle: widget.shape == BoxShape.circle,
            showBeam: widget.enabled,
            isDark: isDark,
          ),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.width,
    required this.radius,
    required this.isCircle,
    required this.showBeam,
    required this.isDark,
  });

  final double progress;
  final double width;
  final BorderRadius? radius;
  final bool isCircle;
  final bool showBeam;
  final bool isDark;

  /// The brand's light blue at the strength each theme needs.
  ///
  /// [AppColors.gradientTop] is the top stop of the gradient every primary
  /// surface in the product carries, so it is *the* bright blue rather than a
  /// new accent. On a pale card it is too light to read as an edge, so light
  /// mode takes the middle stop — the same colour a step down the same
  /// sweep.
  Color get _edge => isDark ? AppColors.gradientTop : AppColors.gradientMid;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = (Offset.zero & size).deflate(width / 2);
    final rrect = isCircle
        ? RRect.fromRectAndRadius(bounds, Radius.circular(bounds.shortestSide))
        : (radius ?? BorderRadius.circular(999)).toRRect(bounds);

    final path = Path()..addRRect(rrect);

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = _edge.withValues(alpha: showBeam ? 0.8 : 0.32),
    );

    if (!showBeam) return;

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final length = metric.length;
    if (length <= 0) return;

    final head = length * progress;
    // A fraction of the perimeter rather than a fixed length, so the beam
    // reads the same on a 42px circle and a 160px pill.
    final beamLength = length * 0.26;

    // Enough pieces that the ramp between them is below a pixel at these
    // sizes, few enough to stay one cheap pass. Butt caps: a round cap on an
    // interior piece is a bulge, and bulges are what made the first version
    // look like a bead.
    const pieces = 18;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 1.4
      ..strokeCap = StrokeCap.butt;

    for (var i = 0; i < pieces; i++) {
      final from = i / pieces;
      final to = (i + 1) / pieces;

      // Brightest around four fifths along, so the beam leans forward: most
      // of it trails the leading edge, which is what makes a moving light
      // read as moving rather than as a symmetric smear.
      final t = (from + to) / 2;
      final fade = t < 0.8 ? t / 0.8 : (1 - t) / 0.2;
      final alpha = _peak * Curves.easeInOut.transform(fade.clamp(0.0, 1.0));
      if (alpha <= 0.01) continue;

      var start = head - beamLength * (1 - from);
      var end = head - beamLength * (1 - to);
      // extractPath does not wrap, so a piece crossing the seam is drawn
      // where it belongs rather than skipped — otherwise the beam goes
      // briefly bald once per lap.
      if (start < 0) start += length;
      if (end <= 0) end += length;
      if (end < start) {
        canvas
          ..drawPath(
            metric.extractPath(start, length),
            paint..color = _edge.withValues(alpha: alpha),
          )
          ..drawPath(
            metric.extractPath(0, end),
            paint..color = _edge.withValues(alpha: alpha),
          );
        continue;
      }
      canvas.drawPath(
        metric.extractPath(start, end),
        paint..color = _edge.withValues(alpha: alpha),
      );
    }
  }

  /// How bright the beam gets at its brightest.
  ///
  /// Deliberately under half. These rings sit on the two smallest controls
  /// on the screen and the form is what the person is here for; a highlight
  /// that competes with the submit button is a highlight in the wrong place.
  static const double _peak = 0.45;

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.width != width ||
      oldDelegate.radius != radius ||
      oldDelegate.isCircle != isCircle ||
      oldDelegate.showBeam != showBeam ||
      oldDelegate.isDark != isDark;
}
