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
    _skyline(canvas, size);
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

  /// One road crossing the whole flow, moving at a third of the page
  /// speed. It is the line between the points the grid implies, and it is
  /// what ties the steps together as one surface to travel along.
  void _route(Canvas canvas, Size size, Color colour) {
    final span = size.width * (pageCount + 2);
    final shift = -page * size.width * 0.34 - size.width;

    final path = Path();
    const steps = 60;
    for (var i = 0; i <= steps; i++) {
      final f = i / steps;
      final at = _onRoute(size, shift, span, f);
      if (i == 0) {
        path.moveTo(at.dx, at.dy);
      } else {
        path.lineTo(at.dx, at.dy);
      }
    }

    // **Drawn the way a map draws a road, not as a dashed line.** A single
    // dashed stroke is a graph; a wide casing with a brighter core inside
    // it is the shape every map uses for a road, and it is what makes this
    // legible as something you travel along rather than as decoration.
    final casing = Paint()
      ..color = colour.withValues(alpha: dark ? 0.22 : 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12
      ..strokeCap = StrokeCap.round;
    final core = Paint()
      ..color = colour.withValues(alpha: dark ? 0.55 : 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final centreLine = Paint()
      ..color = (dark ? AppColors.lightSurface : ground).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawPath(path, casing)
      ..drawPath(path, core);

    // The dashes go inside the road as its centre line, which is the
    // detail that names the shape.
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(
          metric.extractPath(d, math.min(d + 10, metric.length)),
          centreLine,
        );
        d += 22;
      }
    }

    for (var i = 0; i < pageCount + 2; i++) {
      final at = _onRoute(size, shift, span, (i + 0.5) / (pageCount + 2));
      canvas
        ..drawCircle(
          at,
          5,
          Paint()..color = AppColors.lightSurface.withValues(alpha: 0.92),
        )
        ..drawCircle(
          at,
          5,
          Paint()
            ..color = colour.withValues(alpha: 0.8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.5,
        );
    }

    // **Anchored to the screen, not to the road.** Riding a fixed fraction
    // of the route walked the marker off the right edge after the second
    // page and the road lost the one thing travelling on it.
    final anchorX = size.width * 0.42;
    final here = _onRoute(size, shift, span, (anchorX - shift) / span);
    canvas
      ..drawCircle(here, 12, Paint()..color = colour.withValues(alpha: 0.22))
      ..drawCircle(here, 6.5, Paint()..color = colour)
      ..drawCircle(
        here,
        6.5,
        Paint()
          ..color = AppColors.lightSurface
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
  }

  Offset _onRoute(Size size, double shift, double span, double f) => Offset(
    shift + span * f,
    size.height * 0.56 +
        math.sin(f * math.pi * 3.4) * size.height * 0.11 +
        math.sin(f * math.pi * 8.1) * size.height * 0.03,
  );

  /// The city itself, along the bottom edge.
  ///
  /// **Three depths, and every building drawn as its own shape.** The
  /// first version was one row of wide blocks, which reads as five houses
  /// standing in a line rather than as a city. A skyline is dense and
  /// unequal: towers next to low-rises, roofs that step, spires, water
  /// tanks, and enough of them that no single silhouette is the subject.
  ///
  /// Each building is a closed path of its own rather than one long
  /// outline, which is what lets its windows be clipped to it. Drawn as a
  /// single outline, a grid of windows spills past a dome or a setback and
  /// hangs in the sky.
  ///
  /// In the dark theme the windows are lit; in the light theme they are
  /// the shaded flank and floor lines of a daytime facade. Which windows
  /// are lit is fixed per building, so the city does not reshuffle while
  /// you swipe.
  void _skyline(Canvas canvas, Size size) {
    final base = size.height;
    // Far to near. Each layer is dimmer, shorter and slower than the one
    // in front of it, which is what puts distance between them.
    for (var depth = 0; depth < 3; depth++) {
      final near = depth == 2;
      final drift = -page * (6.0 + depth * 12);
      final ceiling = size.height * (0.055 + depth * 0.045);
      final colour = dark
          ? Color.lerp(ground, const Color(0xFF7FB4FF), 0.10 + depth * 0.09)!
          : Color.lerp(ground, dot, 0.08 + depth * 0.08)!;

      final rng = math.Random(17 + depth * 5);
      var x = -70 + drift;
      while (x < size.width + 90) {
        final w = 16 + rng.nextDouble() * (near ? 44 : 30);
        final h = ceiling * (0.30 + math.pow(rng.nextDouble(), 1.6) * 1.4);
        final top = base - h;
        final shape = rng.nextInt(10);
        final path = Path()..moveTo(x, base);

        switch (shape) {
          case 0 when near:
            // Stepped tower: two setbacks on the way up.
            final a = w * 0.18;
            path
              ..lineTo(x, top + h * 0.42)
              ..lineTo(x + a, top + h * 0.42)
              ..lineTo(x + a, top + h * 0.18)
              ..lineTo(x + a * 1.9, top + h * 0.18)
              ..lineTo(x + a * 1.9, top)
              ..lineTo(x + w - a * 1.9, top)
              ..lineTo(x + w - a * 1.9, top + h * 0.18)
              ..lineTo(x + w - a, top + h * 0.18)
              ..lineTo(x + w - a, top + h * 0.42)
              ..lineTo(x + w, top + h * 0.42);
          case 1:
            // Pitched roof, for the low-rise stock between towers.
            path
              ..lineTo(x, top + h * 0.22)
              ..lineTo(x + w / 2, top)
              ..lineTo(x + w, top + h * 0.22);
          case 2 when near:
            // Dome.
            path
              ..lineTo(x, top + h * 0.25)
              ..arcToPoint(
                Offset(x + w, top + h * 0.25),
                radius: Radius.circular(w * 0.55),
              );
          case 3:
            // Slab with a water tank on legs.
            path
              ..lineTo(x, top)
              ..lineTo(x + w, top);
            final tw = w * 0.26;
            final tx = x + w * 0.2;
            canvas.drawRect(
              Rect.fromLTWH(tx, top - h * 0.14, tw, h * 0.10),
              Paint()..color = colour,
            );
          default:
            path
              ..lineTo(x, top)
              ..lineTo(x + w, top);
        }

        path
          ..lineTo(x + w, base)
          ..close();
        canvas.drawPath(path, Paint()..color = colour);

        // A spire on some of the tallest, drawn after the block so it
        // sits on the roof rather than notching it.
        if (near && shape == 4 && h > ceiling * 0.9) {
          final mx = x + w / 2;
          canvas.drawRect(
            Rect.fromLTWH(mx - 1.4, top - h * 0.30, 2.8, h * 0.30),
            Paint()..color = colour,
          );
        }

        if (near || depth == 1) {
          canvas
            ..save()
            ..clipPath(path);
          if (dark) {
            _windows(canvas, x, top, w, h, dim: depth == 1);
          } else {
            _facade(canvas, Rect.fromLTWH(x, top, w, h), colour);
          }
          canvas.restore();
        }

        // Dense: a city has no lawns between its buildings.
        x += w + rng.nextDouble() * 5;
      }
    }
  }

  /// Daylight has no lit windows, so the light theme gets the other half
  /// of what makes a facade legible: a shaded flank and floor lines.
  void _facade(Canvas canvas, Rect block, Color colour) {
    canvas.drawRect(
      Rect.fromLTWH(block.left, block.top, block.width * 0.32, block.height),
      Paint()..color = Color.lerp(colour, dot, 0.30)!.withValues(alpha: 0.5),
    );
    for (var wy = block.top + 10; wy < block.bottom - 6; wy += 13) {
      canvas.drawRect(
        Rect.fromLTWH(
          block.left + block.width * 0.4,
          wy,
          block.width * 0.44,
          1.6,
        ),
        Paint()..color = dot.withValues(alpha: 0.12),
      );
    }
  }

  /// Lit windows, clipped to the building they belong to.
  ///
  /// Sparse on purpose: a fully lit facade is a grid, and a grid at this
  /// size is moire rather than a building.
  void _windows(
    Canvas canvas,
    double x,
    double top,
    double w,
    double h, {
    required bool dim,
  }) {
    // Lamplight, not brand blue: a window lit in the colour of its own
    // building disappears. Artwork lighting, so a literal colour.
    const lamp = Color(0xFFFFD8A3);
    // Seeded from the building's own position and nothing else, so the
    // lights hold still while the pages move.
    final rng = math.Random((x * 13).round());
    final paint = Paint();
    for (var wy = top + 9.0; wy < top + h - 7; wy += 12) {
      for (var wx = x + 6.0; wx < x + w - 5; wx += 10) {
        final lit = rng.nextDouble();
        if (lit > 0.40) continue;
        paint.color = lamp.withValues(
          alpha: (0.28 + 0.5 * (1 - lit / 0.40)) * (dim ? 0.45 : 1),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(wx, wy, 3, 4.4),
            const Radius.circular(1),
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FieldPainter old) =>
      old.page != page ||
      old.pageCount != pageCount ||
      old.ground != ground ||
      old.dark != dark;
}
