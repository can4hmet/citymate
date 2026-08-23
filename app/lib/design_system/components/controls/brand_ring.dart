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
/// The travelling point is measured along that same path with
/// `PathMetrics`, so it follows the corners exactly instead of being
/// approximated by a rotating sweep gradient. A short tail is extracted
/// behind it and stroked with a fading gradient — the point is what the eye
/// catches, the tail is what tells it which way round it is going.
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

  /// A disabled control keeps the ring and loses the point: the edge still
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
      // Parked a third of the way round: on the top edge, off-centre, so a
      // still ring still looks lit rather than merely outlined.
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
            showPoint: widget.enabled,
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
    required this.showPoint,
    required this.isDark,
  });

  final double progress;
  final double width;
  final BorderRadius? radius;
  final bool isCircle;
  final bool showPoint;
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
        ..color = _edge.withValues(alpha: showPoint ? 0.85 : 0.35),
    );

    if (!showPoint) return;

    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final length = metric.length;
    if (length <= 0) return;

    final head = length * progress;
    // A tail of a fixed *fraction* rather than a fixed length, so the point
    // reads the same on a 42px circle and a 160px pill.
    final tailLength = length * 0.16;

    // extractPath does not wrap, so a tail crossing the seam is drawn as two
    // pieces. Ignoring that leaves the point briefly bald once per lap.
    void strokeTail(double start, double end) {
      final segment = metric.extractPath(start, end);
      canvas.drawPath(
        segment,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 1.6
          ..strokeCap = StrokeCap.round
          ..color = _edge.withValues(alpha: 0.55),
      );
    }

    final tailStart = head - tailLength;
    if (tailStart < 0) {
      strokeTail(length + tailStart, length);
      strokeTail(0, head);
    } else {
      strokeTail(tailStart, head);
    }

    final tangent = metric.getTangentForOffset(head);
    if (tangent == null) return;
    final centre = tangent.position;

    final core = isDark
        ? Color.lerp(AppColors.gradientTop, Colors.white, 0.7)!
        : AppColors.gradientBottom;

    canvas
      ..drawCircle(
        centre,
        width * 3.2,
        Paint()
          ..color = _edge.withValues(alpha: 0.5)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 2.4),
      )
      ..drawCircle(centre, width * 1.35, Paint()..color = core);
  }

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.width != width ||
      oldDelegate.radius != radius ||
      oldDelegate.isCircle != isCircle ||
      oldDelegate.showPoint != showPoint ||
      oldDelegate.isDark != isDark;
}
