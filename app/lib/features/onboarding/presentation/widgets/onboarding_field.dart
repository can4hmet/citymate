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

  /// The city itself, drawn as line art along the bottom edge.
  ///
  /// **Outline, not silhouette.** A filled skyline is a block of colour
  /// that has to compete with the cards above it, and the lit-window
  /// version of it was doing exactly that. Drawn as thin strokes it reads
  /// as an engraving of a city instead: present at a glance, invisible
  /// when you are reading, and it works in both themes by changing one
  /// colour rather than a whole treatment. Dark ink on the light theme,
  /// white on the dark one.
  ///
  /// **The landmarks are what make it a skyline.** A row of boxes is a
  /// bar chart no matter how varied the boxes are. A dome, a wheel, a
  /// clock tower and a suspension bridge are the shapes that say "city",
  /// and they sit among ordinary blocks rather than replacing them.
  ///
  /// Two depths, each drifting at its own speed as the pages move, so the
  /// horizon has distance in it.
  void _skyline(Canvas canvas, Size size) {
    final base = size.height;
    final ink = dark ? AppColors.lightSurface : const Color(0xFF122136);

    for (var depth = 0; depth < 2; depth++) {
      final near = depth == 1;
      final drift = -page * (near ? 20.0 : 8.0);
      final ceiling = size.height * (near ? 0.135 : 0.085);
      final pen = Paint()
        ..color = ink.withValues(alpha: near ? (dark ? 0.62 : 0.5) : 0.26)
        ..style = PaintingStyle.stroke
        ..strokeWidth = near ? 1.5 : 1.1
        ..strokeJoin = StrokeJoin.round;

      final rng = math.Random(near ? 23 : 9);
      var x = -70 + drift;
      var index = 0;
      while (x < size.width + 90) {
        final w = 20 + rng.nextDouble() * (near ? 40 : 26);
        final h = ceiling * (0.32 + math.pow(rng.nextDouble(), 1.5) * 1.35);

        // Landmarks go on the near layer only, spaced so they never
        // collide: a skyline with two ferris wheels is a fairground.
        final landmark = near ? index % 7 : -1;
        switch (landmark) {
          case 1:
            _dome(canvas, pen, x, base, w, h);
          case 3:
            _wheel(canvas, pen, x, base, w, ceiling);
          case 5:
            _clockTower(canvas, pen, x, base, w, h);
          default:
            _block(canvas, pen, x, base, w, h, rng, near);
        }

        x += w + 2 + rng.nextDouble() * 4;
        index++;
      }

      if (near) _bridge(canvas, pen, size, drift, ceiling);
    }
  }

  /// An ordinary block, with floors ruled across it. The rules are what
  /// stop the outline reading as an empty box.
  void _block(
    Canvas canvas,
    Paint pen,
    double x,
    double base,
    double w,
    double h,
    math.Random rng,
    bool near,
  ) {
    final top = base - h;
    canvas.drawPath(
      Path()
        ..moveTo(x, base)
        ..lineTo(x, top)
        ..lineTo(x + w, top)
        ..lineTo(x + w, base),
      pen,
    );

    if (!near || h < 26) return;
    for (var y = top + 8; y < base - 6; y += 9) {
      canvas.drawLine(Offset(x + 3, y), Offset(x + w - 3, y), pen);
    }
    // A mast on some of the taller ones.
    if (rng.nextDouble() < 0.3) {
      final mx = x + w / 2;
      canvas.drawLine(Offset(mx, top), Offset(mx, top - h * 0.22), pen);
    }
  }

  void _dome(
    Canvas canvas,
    Paint pen,
    double x,
    double base,
    double w,
    double h,
  ) {
    final top = base - h;
    final r = w * 0.5;
    canvas
      ..drawPath(
        Path()
          ..moveTo(x, base)
          ..lineTo(x, top + h * 0.30)
          ..arcToPoint(
            Offset(x + w, top + h * 0.30),
            radius: Radius.circular(r),
          )
          ..lineTo(x + w, base),
        pen,
      )
      // The lantern on top, which is the detail that makes it a dome and
      // not a hill.
      ..drawLine(
        Offset(x + w / 2, top + h * 0.30 - r),
        Offset(x + w / 2, top - h * 0.06),
        pen,
      )
      ..drawLine(
        Offset(x + w * 0.30, base - h * 0.28),
        Offset(x + w * 0.70, base - h * 0.28),
        pen,
      );
  }

  void _clockTower(
    Canvas canvas,
    Paint pen,
    double x,
    double base,
    double w,
    double h,
  ) {
    final tw = math.min(w, 18);
    final top = base - h * 1.35;
    canvas
      ..drawPath(
        Path()
          ..moveTo(x, base)
          ..lineTo(x, top + tw * 0.9)
          ..lineTo(x + tw / 2, top)
          ..lineTo(x + tw, top + tw * 0.9)
          ..lineTo(x + tw, base),
        pen,
      )
      ..drawCircle(Offset(x + tw / 2, top + tw * 1.6), tw * 0.3, pen);
  }

  void _wheel(
    Canvas canvas,
    Paint pen,
    double x,
    double base,
    double w,
    double ceiling,
  ) {
    final r = math.min(w * 0.62, ceiling * 0.5);
    final centre = Offset(x + w / 2, base - r - ceiling * 0.18);
    canvas
      ..drawCircle(centre, r, pen)
      ..drawCircle(centre, r * 0.16, pen);
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      canvas.drawLine(
        centre + Offset(math.cos(a), math.sin(a)) * (r * 0.16),
        centre + Offset(math.cos(a), math.sin(a)) * r,
        pen,
      );
    }
    canvas
      ..drawLine(centre, Offset(centre.dx - r * 0.5, base), pen)
      ..drawLine(centre, Offset(centre.dx + r * 0.5, base), pen);
  }

  /// A suspension bridge, drawn once and parked where the road meets the
  /// horizon. Every skyline drawing worth looking at has one thing that
  /// spans rather than stands.
  void _bridge(
    Canvas canvas,
    Paint pen,
    Size size,
    double drift,
    double ceiling,
  ) {
    final left = size.width * 0.52 + drift;
    final span = size.width * 0.42;
    final deck = size.height - ceiling * 0.34;
    final towerTop = deck - ceiling * 0.75;

    for (final tx in [left, left + span]) {
      canvas
        ..drawPath(
          Path()
            ..moveTo(tx - 5, size.height)
            ..lineTo(tx - 5, towerTop)
            ..lineTo(tx + 5, towerTop)
            ..lineTo(tx + 5, size.height),
          pen,
        )
        ..drawLine(
          Offset(tx - 5, towerTop + 10),
          Offset(tx + 5, towerTop + 10),
          pen,
        );
    }

    canvas
      ..drawLine(Offset(left, deck), Offset(left + span, deck), pen)
      ..drawPath(
        Path()
          ..moveTo(left, towerTop + 4)
          ..quadraticBezierTo(
            left + span / 2,
            deck - 4,
            left + span,
            towerTop + 4,
          ),
        pen,
      );

    for (var i = 1; i < 6; i++) {
      final f = i / 6;
      final hx = left + span * f;
      final hy =
          (1 - f) * (1 - f) * (towerTop + 4) +
          2 * (1 - f) * f * (deck - 4) +
          f * f * (towerTop + 4);
      canvas.drawLine(Offset(hx, hy), Offset(hx, deck), pen);
    }
  }

  @override
  bool shouldRepaint(_FieldPainter old) =>
      old.page != page ||
      old.pageCount != pageCount ||
      old.ground != ground ||
      old.dark != dark;
}
