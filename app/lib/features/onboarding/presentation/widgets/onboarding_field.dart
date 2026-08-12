import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// The ground the whole first-run flow stands on.
///
/// **One field, every step.** The slides used to sit on a mesh with a
/// ribbon over it while the steps after them sat on the same mesh with
/// nothing, so the flow changed character halfway through. This is the
/// single ground for all of it: slides, theme, both permissions, the
/// paywall and the last page.
///
/// Three layers, in order: the theme's page colour, two soft lights in the
/// brand family, and a dotted grid with a dashed route running across it.
/// The dots and the route are what make it the *product's* ground rather
/// than a gradient — a city guide is points and the lines between them,
/// and that is exactly what a dot grid with a route through it is.
///
/// **The lights drift with the page.** Their hue follows the fractional
/// page offset, so moving through the flow moves through the brand's own
/// range rather than repainting the same picture behind every step. The
/// route slides at a third of that speed, which is what reads as depth.
///
/// Nothing here animates on a timer. Its only input is the page offset, so
/// it costs nothing while nobody is moving (§1.9).
class OnboardingField extends StatelessWidget {
  const OnboardingField({
    required this.page,
    required this.pageCount,
    super.key,
  });

  /// Fractional page position, so the field tracks a drag in progress
  /// rather than snapping when the page settles.
  final double page;

  final int pageCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _FieldPainter(
          page: page,
          pageCount: pageCount,
          ground: colors.background,
          dot: colors.textTertiary,
          dark: Theme.of(context).brightness == Brightness.dark,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _FieldPainter extends CustomPainter {
  const _FieldPainter({
    required this.page,
    required this.pageCount,
    required this.ground,
    required this.dot,
    required this.dark,
  });

  final double page;
  final int pageCount;
  final Color ground;
  final Color dot;
  final bool dark;

  /// The brand's own range, walked from one end to the other across the
  /// flow. Not three unrelated colours: three points on one hue line, so
  /// the ground changes without the app looking like it changed brand.
  static const _stops = [
    Color(0xFF1C7DEE),
    Color(0xFF0E8CA8),
    Color(0xFF5A4BD8),
  ];

  Color _hueAt(double t) {
    final scaled = (t.clamp(0.0, 1.0)) * (_stops.length - 1);
    final i = scaled.floor().clamp(0, _stops.length - 2);
    return Color.lerp(_stops[i], _stops[i + 1], scaled - i)!;
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);

    final t = pageCount <= 1 ? 0.0 : page / (pageCount - 1);
    final warm = _hueAt(t);
    final cool = _hueAt((t + 0.35) % 1);

    // Two lights, placed off opposite corners so the ground has a
    // direction rather than a centre.
    _light(
      canvas,
      size,
      Offset(size.width * (0.18 + 0.10 * t), size.height * 0.24),
      size.shortestSide * 0.95,
      warm.withValues(alpha: dark ? 0.30 : 0.20),
    );
    _light(
      canvas,
      size,
      Offset(size.width * (0.88 - 0.12 * t), size.height * 0.74),
      size.shortestSide * 1.05,
      cool.withValues(alpha: dark ? 0.26 : 0.16),
    );

    _dots(canvas, size);
    _route(canvas, size, warm);
  }

  void _light(Canvas canvas, Size size, Offset centre, double r, Color colour) {
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [colour, colour.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: centre, radius: r)),
    );
  }

  /// The dot grid. Fades out through the upper third, where the heading
  /// sits: texture behind display type is noise, not texture.
  void _dots(Canvas canvas, Size size) {
    const step = 26.0;
    final paint = Paint();
    for (var y = step; y < size.height; y += step) {
      final depth = (y / size.height).clamp(0.0, 1.0);
      final alpha = (depth < 0.34 ? depth / 0.34 : 1.0) * (dark ? 0.16 : 0.13);
      paint.color = dot.withValues(alpha: alpha);
      for (var x = step; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.2, paint);
      }
    }
  }

  /// One dashed route crossing the whole flow, moving at a third of the
  /// page speed. It is the line between the points the grid implies, and
  /// it is what ties the slides together as one surface to travel along.
  void _route(Canvas canvas, Size size, Color colour) {
    final span = size.width * (pageCount + 2);
    final shift = -page * size.width * 0.34 - size.width;

    final path = Path();
    const steps = 60;
    for (var i = 0; i <= steps; i++) {
      final f = i / steps;
      final x = shift + span * f;
      final y =
          size.height * 0.56 +
          math.sin(f * math.pi * 3.4) * size.height * 0.11 +
          math.sin(f * math.pi * 8.1) * size.height * 0.03;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final paint = Paint()
      ..color = colour.withValues(alpha: dark ? 0.34 : 0.26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    // Dashed by hand: Flutter has no dash phase, and a solid line here
    // reads as a graph rather than as a route.
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 14, metric.length)),
          paint,
        );
        d += 26;
      }
    }

    // A stop every so often, so the route is a route and not a stripe.
    for (var i = 0; i < pageCount + 2; i++) {
      final x = shift + span * ((i + 0.5) / (pageCount + 2));
      final f = (i + 0.5) / (pageCount + 2);
      final y =
          size.height * 0.56 +
          math.sin(f * math.pi * 3.4) * size.height * 0.11 +
          math.sin(f * math.pi * 8.1) * size.height * 0.03;
      canvas
        ..drawCircle(
          Offset(x, y),
          5,
          Paint()..color = AppColors.lightSurface.withValues(alpha: 0.9),
        )
        ..drawCircle(
          Offset(x, y),
          5,
          Paint()
            ..color = colour.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
    }
  }

  @override
  bool shouldRepaint(_FieldPainter old) =>
      old.page != page ||
      old.pageCount != pageCount ||
      old.ground != ground ||
      old.dark != dark;
}
