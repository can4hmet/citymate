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
    _skyline(canvas, size, warm);
  }

  /// The city itself, along the bottom edge.
  ///
  /// **Two rows, not one.** A single silhouette is a sticker; a far row
  /// sitting behind a near one, each moving at its own speed as the pages
  /// go by, is a horizon. The near row carries the landmarks a skyline is
  /// recognised by (a dome, a tower, a bridge span) so it reads as a city
  /// rather than as a bar chart.
  ///
  /// In the dark theme the windows are lit. Which windows are lit is a
  /// function of the page offset rather than of a timer, so the city
  /// changes as you move through the flow and costs nothing when you stop
  /// (§1.9 does not count idle frames as free).
  void _skyline(Canvas canvas, Size size, Color glow) {
    final base = size.height;
    for (final layer in [1, 0]) {
      final far = layer == 1;
      final drift = -page * (far ? 10.0 : 26.0);
      final height = size.height * (far ? 0.085 : 0.150);
      final colour = dark
          ? Color.lerp(ground, glow, far ? 0.16 : 0.30)!
          : Color.lerp(ground, dot, far ? 0.12 : 0.22)!;

      final rng = math.Random(far ? 7 : 11);
      // Collected while the silhouette is built, lit after it is filled:
      // windows drawn first are painted over by their own building.
      final blocks = <Rect>[];
      final path = Path()..moveTo(-60 + drift, base);
      var x = -60 + drift;
      var index = 0;
      while (x < size.width + 80) {
        // Wider and fewer than the first attempt, which produced a row of
        // thin pickets that read as a bar chart. Real skylines are mostly
        // broad blocks with a few tall ones.
        final w = 44 + rng.nextDouble() * 58;
        final tall = !far && index % 4 == 1;
        final h = height * (tall ? 1.0 : 0.36 + rng.nextDouble() * 0.42);
        final top = base - h;

        switch (index % 5) {
          case 3 when !far:
            // A dome, the one shape that says "this is a city and not an
            // office park".
            path
              ..lineTo(x, top)
              ..arcToPoint(
                Offset(x + w, top),
                radius: Radius.circular(w * 0.62),
              )
              ..lineTo(x + w, base);
          case 1 when !far:
            // A setback: the block steps in before it stops.
            final inset = w * 0.22;
            path
              ..lineTo(x, top + h * 0.30)
              ..lineTo(x + inset, top + h * 0.30)
              ..lineTo(x + inset, top)
              ..lineTo(x + w - inset, top)
              ..lineTo(x + w - inset, top + h * 0.30)
              ..lineTo(x + w, top + h * 0.30)
              ..lineTo(x + w, base);
          default:
            path
              ..lineTo(x, top)
              ..lineTo(x + w, top)
              ..lineTo(x + w, base);
        }

        if (!far && index % 7 == 2) {
          // A mast on the roof, as its own closed shape so it does not
          // cut a notch in the outline.
          final mx = x + w / 2;
          path
            ..moveTo(mx - 1.6, top)
            ..lineTo(mx - 1.6, top - h * 0.42)
            ..lineTo(mx + 1.6, top - h * 0.42)
            ..lineTo(mx + 1.6, top)
            ..close()
            ..moveTo(x + w, base);
        }

        if (!far) blocks.add(Rect.fromLTWH(x, top, w, h));
        x += w + 4;
        index++;
      }
      path
        ..lineTo(size.width + 80, base)
        ..close();
      canvas.drawPath(path, Paint()..color = colour);
      for (final block in blocks) {
        if (dark) {
          _windows(canvas, block.left, block.top, block.width, block.height);
        } else {
          _facade(canvas, block, colour);
        }
      }
    }
  }

  /// Daylight has no lit windows, so the light theme gets the other half
  /// of what makes a facade legible: a darker face on one side of each
  /// block, as though the sun were off to the left. Without it the light
  /// silhouette is a flat cut-out.
  void _facade(Canvas canvas, Rect block, Color colour) {
    canvas.drawRect(
      Rect.fromLTWH(block.left, block.top, block.width * 0.34, block.height),
      Paint()..color = Color.lerp(colour, dot, 0.22)!.withValues(alpha: 0.55),
    );
    for (var wy = block.top + 12; wy < block.bottom - 10; wy += 15) {
      canvas.drawRect(
        Rect.fromLTWH(
          block.left + block.width * 0.44,
          wy,
          block.width * 0.4,
          2,
        ),
        Paint()..color = dot.withValues(alpha: 0.14),
      );
    }
  }

  /// Lit windows. Sparse on purpose: a fully lit facade is a grid, and a
  /// grid at this size is moire rather than a building.
  void _windows(Canvas canvas, double x, double top, double w, double h) {
    // Lamplight, not brand blue: a window lit in the same colour as the
    // building it is cut into disappears. This is artwork lighting, so it
    // is a literal colour rather than a palette role.
    const lamp = Color(0xFFFFD8A3);
    // Seeded from the building's own position and nothing else. Tying
    // this to the page offset meant the lit windows reshuffled while you
    // swiped, which reads as a glitch rather than as a city: buildings do
    // not rearrange their lights when you turn your head.
    final rng = math.Random((x * 13).round());
    final paint = Paint();
    for (var wy = top + 10.0; wy < top + h - 8; wy += 13) {
      for (var wx = x + 8.0; wx < x + w - 8; wx += 12) {
        // The page offset walks the seed, so the pattern of lit windows
        // shifts as the flow moves without anything animating on a clock.
        final lit = rng.nextDouble();
        if (lit > 0.42) continue;
        paint.color = lamp.withValues(alpha: 0.30 + 0.55 * (1 - lit / 0.42));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(wx, wy, 3.4, 5),
            const Radius.circular(1),
          ),
          paint,
        );
      }
    }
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

    // **Drawn the way a map draws a road, not as a dashed line.** A single
    // dashed stroke is a graph; a wide casing with a brighter core inside
    // it is the shape every map in the world uses for a road, and it is
    // what makes this legible as something you travel along rather than
    // as decoration.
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

    // The dashes go *inside* the road as its centre line, which is the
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

    // Stops along it, and one marker sitting where the flow currently is.
    // Something moving along a road is the last piece of evidence that it
    // is a road; it rides the page offset, so it moves when you do.
    for (var i = 0; i < pageCount + 2; i++) {
      final f = (i + 0.5) / (pageCount + 2);
      final at = _onRoute(size, shift, span, f);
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

    // **Anchored to the screen, not to the road.** Riding a fixed
    // fraction of the route walked the marker off the right edge after
    // the second page and the road lost the one thing travelling on it.
    // Solving for the fraction that lands at a fixed point instead keeps
    // it in view while the road slides underneath, which is also how a
    // navigation view behaves.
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

  @override
  bool shouldRepaint(_FieldPainter old) =>
      old.page != page ||
      old.pageCount != pageCount ||
      old.ground != ground ||
      old.dark != dark;
}
