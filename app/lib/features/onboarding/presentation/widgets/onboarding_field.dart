import 'dart:math' as math;

import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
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
    final dark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _FieldPainter(
              page: page,
              pageCount: pageCount,
              ground: colors.background,
              dot: colors.textTertiary,
              dark: dark,
              categories: dark
                  ? const AppCategoryColors.dark()
                  : const AppCategoryColors.light(),
            ),
            size: Size.infinite,
          ),
          // **The city is the artwork, not a drawing of one.** It is line
          // art on transparency (see tools/city/prepare_skyline.py), so a
          // single colour filter paints it for whichever theme is on:
          // white on the dark ground, dark ink on the light one.
          //
          // Two copies side by side, shifted by the page offset, so the
          // horizon travels with the flow instead of sitting still behind
          // it. Ignores pointers: it is scenery.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Opacity(
                // Heavier on the light theme than on the dark one. The
                // same alpha over a pale ground puts far less contrast
                // under a hairline than it does over a dark one, and the
                // city faded out to nearly nothing.
                opacity: dark ? 0.55 : 0.72,
                child: ColorFiltered(
                  colorFilter: ColorFilter.mode(
                    dark ? AppColors.lightSurface : const Color(0xFF122136),
                    BlendMode.srcIn,
                  ),
                  child: _Horizon(page: page),
                ),
              ),
            ),
          ),
        ],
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
    required this.categories,
  });

  final double page;
  final int pageCount;
  final Color ground;
  final Color dot;
  final bool dark;

  /// The pins standing beside the road are the product's own category
  /// pins, in the product's own category colours (§10).
  final AppCategoryColors categories;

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

    // **Places along the road, one to a page.** The route used to be a
    // road with nothing on it, which is a road to nowhere: the flow is
    // about a city full of businesses and the ground under it named none
    // of them. One pin per page, alternating above and below so the road
    // has two sides, drawn small enough to stay scenery — the slide's own
    // artwork is the subject, this is what it is standing on.
    for (var i = 0; i < pageCount + 2; i++) {
      final at = _onRoute(size, shift, span, (i + 0.5) / (pageCount + 2));
      // **Not on top of the waypoint.** The pin and the road's own marker
      // used to sit at the same fraction along the route, which read as
      // one confused symbol — a stop and a business claiming the same
      // spot. The business stands a little way further down the road.
      final beside = _onRoute(size, shift, span, (i + 0.16) / (pageCount + 2));
      final (glyph, colour_) = _wayside[i % _wayside.length];
      // Clear of the road itself — a pin sitting on the carriageway reads
      // as a marker on the line rather than as somewhere beside it — and
      // clamped, because the road wanders far enough that a pin on its low
      // side could land on the page dots underneath.
      // Right at the kerb: the pin's tip almost touches the road above it,
      // and the one on the other side sits just under it. Further out and
      // the pins stop reading as places *on* this road and start looking
      // like unrelated marks floating near it.
      final kerb = beside.translate(0, i.isEven ? -24 : 18);
      _waysidePin(
        canvas,
        Offset(kerb.dx, kerb.dy.clamp(0.0, size.height * 0.83)),
        colour_,
        glyph,
      );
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

  /// **Low, and flatter than it was.** The route used to run across the
  /// middle of the screen at a third of the height in amplitude, which put
  /// it exactly where every step's content sits: the slides' collage, the
  /// theme cards, the permission previews. It was a road drawn mostly
  /// behind cards. Down here it crosses the open band between whatever the
  /// step is carrying and the controls under it, so the one line tying the
  /// steps together is actually visible on all of them.
  /// Who is on the road. Cycled, so a longer flow keeps getting places
  /// rather than repeating the same one twice in a row.
  List<(IconData, Color)> get _wayside => [
    (AppIcons.categoryCafe, categories.cafe),
    (AppIcons.categoryPharmacy, categories.pharmacy),
    (AppIcons.categoryMarket, categories.market),
    (AppIcons.categoryBarber, categories.barber),
    (AppIcons.categoryRestaurant, categories.restaurant),
    (AppIcons.categoryHospital, categories.hospital),
  ];

  /// The same teardrop the map draws, at scenery size.
  void _waysidePin(Canvas canvas, Offset centre, Color colour, IconData glyph) {
    const r = 10.0;
    final path = Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: centre, radius: r)),
      Path()
        ..moveTo(centre.dx - r * 0.62, centre.dy + r * 0.6)
        ..lineTo(centre.dx, centre.dy + r * 2.05)
        ..lineTo(centre.dx + r * 0.62, centre.dy + r * 0.6)
        ..close(),
    );

    canvas
      ..drawPath(
        path,
        Paint()
          ..color = colour.withValues(alpha: dark ? 0.85 : 0.9)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.4),
      )
      ..drawPath(
        path,
        Paint()
          ..color = ground
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );

    final glyphPainter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(glyph.codePoint),
        style: TextStyle(
          fontSize: 10,
          fontFamily: glyph.fontFamily,
          package: glyph.fontPackage,
          color: ground,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    glyphPainter.paint(
      canvas,
      centre - Offset(glyphPainter.width / 2, glyphPainter.height / 2),
    );
  }

  Offset _onRoute(Size size, double shift, double span, double f) => Offset(
    shift + span * f,
    size.height * 0.78 +
        math.sin(f * math.pi * 3.4) * size.height * 0.055 +
        math.sin(f * math.pi * 8.1) * size.height * 0.018,
  );

  @override
  bool shouldRepaint(_FieldPainter old) =>
      old.page != page ||
      old.pageCount != pageCount ||
      old.ground != ground ||
      old.dark != dark;
}

/// The skyline artwork, laid end to end and slid by the page offset.
///
/// Two copies rather than one: a single image would run out on a wide
/// screen or once the parallax has moved it, and the seam between two
/// copies of a horizon is far less noticeable than its end.
class _Horizon extends StatelessWidget {
  const _Horizon({required this.page});

  final double page;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // A third of the page's own speed, the same lag the road runs at, so
    // the two read as parts of one landscape.
    final shift = (-page * width * 0.33) % width;

    return SizedBox(
      height: width * 0.30,
      child: OverflowBox(
        maxWidth: width * 3,
        alignment: Alignment.bottomLeft,
        child: Transform.translate(
          offset: Offset(shift - width, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Image.asset(
                  'assets/city/skyline.png',
                  width: width,
                  fit: BoxFit.fitWidth,
                  excludeFromSemantics: true,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
