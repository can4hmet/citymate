import 'dart:async';
import 'dart:ui' as ui;

import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/onboarding/presentation/widgets/city_map_geometry.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Which part of the city each slide is about.
enum CityStory {
  /// The plan settles in, then businesses land on it.
  discover,

  /// The transit lines run along its arterials.
  transit,

  /// The city fills in behind a moving edge, taken offline.
  offline,
}

/// The city the intro slides are built around: a supplied plan, with the
/// product's own pins and lines drawn onto it.
///
/// **The plan is artwork now, not a generator.** Several rounds went into
/// drawing it from data — a generator that grew local streets off traced
/// arterials, cut them where they met the river, gave each district its
/// own grain. It got close, and close was the problem: a generated plan
/// and a designed one are different objects, and every remaining oddity
/// read as a bug rather than as a place. Supplying the plan removes that
/// whole class of defect in one step and puts the effort where it belongs,
/// on what CityMate draws *onto* a map.
///
/// [CityMapGeometry] still holds the arterials, but as geometry only,
/// never drawn: they are what the transit lines are pinned to, traced from
/// this same image so that a line lands on a road.
///
/// **It fades at the top and bottom, and nowhere else.** Those two do real
/// work: they are what stops the heading and the button sitting on top of
/// a map. A matching pair of blurred side fades was tried and removed —
/// softening the map as it ran off the left and right edges read as a lens
/// defect rather than as depth, and it cost two `saveLayer`s and a
/// full-screen blur every frame to get there.
///
/// The fade is an alpha mask rather than a fill, over a wash of white that
/// lifts the plan off the moving mesh behind it, so the page shows through
/// instead of being covered.
class CityCanvas extends StatefulWidget {
  const CityCanvas({
    required this.story,
    required this.active,
    super.key,
    this.overlay,
  });

  final CityStory story;

  /// True when this slide is on screen. A `PageView` builds every child up
  /// front, so without this all three cities would animate at once behind
  /// the first slide and be finished before anyone arrived.
  final bool active;

  /// Small floating panel — a legend, a download chip — laid over the map
  /// at the bottom. Belongs on the map rather than in a card beside it,
  /// which is where map legends live everywhere else.
  final Widget? overlay;

  @override
  State<CityCanvas> createState() => _CityCanvasState();
}

/// Decoded once for the whole app rather than once per slide: three slides
/// share one plan, and decoding the same JPEG three times on the second
/// screen of a cold start is three times the work for the same pixels.
Future<ui.Image>? _planFuture;

Future<ui.Image> _loadPlan() {
  return _planFuture ??= rootBundle
      .load('assets/city/plan.jpg')
      .then((data) => ui.instantiateImageCodec(data.buffer.asUint8List()))
      .then((codec) => codec.getNextFrame())
      .then((frame) => frame.image);
}

class _CityCanvasState extends State<CityCanvas>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  ui.Image? _plan;

  @override
  void initState() {
    super.initState();
    unawaited(
      _loadPlan().then((image) {
        if (mounted) setState(() => _plan = image);
      }),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(CityCanvas old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _sync();
  }

  void _sync() {
    if (!widget.active) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _draw.value = 1;
      return;
    }
    // From zero each time the slide is returned to: swiping back should
    // replay the arrival, not reveal a finished picture.
    unawaited(_draw.forward(from: 0));
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _draw,
              builder: (context, _) => CustomPaint(
                painter: _CityPainter(
                  story: widget.story,
                  progress: _draw.value,
                  colors: colors,
                  isDark: Theme.of(context).brightness == Brightness.dark,
                  textDirection: Directionality.of(context),
                  plan: _plan,
                ),
                size: Size.infinite,
              ),
            ),
          ),
        ),
        if (widget.overlay != null)
          Positioned(left: 0, right: 0, bottom: 0, child: widget.overlay!),
      ],
    );
  }
}

class _CityPainter extends CustomPainter {
  _CityPainter({
    required this.story,
    required this.progress,
    required this.colors,
    required this.isDark,
    required this.textDirection,
    required this.plan,
  });

  final CityStory story;
  final double progress;
  final AppColorScheme colors;

  /// The plan artwork is a daylight map. In dark mode it has to be taken
  /// to night, or it sits on the page as a lit rectangle.
  final bool isDark;

  final TextDirection textDirection;
  final ui.Image? plan;

  /// Icon glyphs are laid out by [TextPainter], which is not free, so the
  /// six of them are built once per paint rather than once per pin per
  /// frame.
  final _glyphs = <IconData, TextPainter>{};

  /// **Map ink follows the map, not the app.** The plan is daylight
  /// artwork in both themes — dark mode only dims it — so the pins and
  /// lines drawn on it have to be the colours meant for a light ground.
  /// Taking them from the theme instead put the dark palette's bright
  /// pinks and cyans, which are tuned for a night map, on a beige one; the
  /// pins came out looking like neon stickers.
  static const _categories = AppCategoryColors.light();
  static const _transit = AppTransitColors.light();

  /// The casing under a transit line, the rim round a pin and the fill of
  /// a stop. All three separate a mark from the map beneath it, so all
  /// three are the map's own paper colour.
  static const Color _paper = AppColors.lightSurface;

  @override
  void paint(Canvas canvas, Size size) {
    if (plan == null) return;

    // Clipped first, and this is load-bearing: the vertical mask below is
    // a `drawRect` over this box, so anything painted outside it would
    // never be masked and would survive at full strength exactly where the
    // drawing is meant to have faded away.
    //
    // **One layer, and only a vertical fade.** There used to be two: a
    // blurred copy of the plan masked to the left and right edges, and a
    // sharp one masked to the middle, so the map went soft as it ran off
    // the sides. It read as a lens defect rather than as depth, and it
    // cost two `saveLayer`s and a full-screen blur every frame. The top
    // and bottom fades stay, because those do real work: they are what
    // stops the heading and the button sitting on top of a map.
    canvas
      ..clipRect(Offset.zero & size)
      ..saveLayer(Offset.zero & size, Paint());
    _paintPlan(canvas, size);
    // Everything from here is positioned in the *plan's* coordinates, not
    // the screen's, so it lands where it was traced.
    final frame = _frameFor(plan!, size);
    canvas
      ..save()
      ..translate(frame.origin.dx, frame.origin.dy);
    switch (story) {
      case CityStory.discover:
        _paintPins(canvas, frame.size);
      case CityStory.transit:
        _paintRoutes(canvas, frame.size);
      case CityStory.offline:
        _paintOffline(canvas, frame.size);
    }
    canvas
      ..restore()
      ..drawRect(
        Offset.zero & size,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
            Offset(size.width / 2, 0),
            Offset(size.width / 2, size.height),
            const [
              Color(0x00000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x00000000),
            ],
            const [0, 0.07, 0.79, 0.90],
          ),
      )
      ..restore();
  }

  /// A wash of white, then the plan over it.
  ///
  /// The wash does two jobs: it lifts the map off the coloured, moving
  /// mesh behind it so the streets read as ink on paper, and it gives the
  /// drawing somewhere to end other than a hard line. Partial on purpose —
  /// the mesh still shows through at the edges.
  void _paintPlan(Canvas canvas, Size size) {
    final image = plan!;

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(size.width / 2, 0),
          Offset(size.width / 2, size.height),
          [
            colors.surface.withValues(alpha: 0),
            colors.surface.withValues(alpha: 0.72),
            colors.surface.withValues(alpha: 0.72),
            colors.surface.withValues(alpha: 0),
          ],
          const [0, 0.14, 0.78, 0.94],
        ),
    );

    // Settles rather than cuts: a small scale-down under a fade, so the
    // plan arrives instead of appearing.
    final arrival = const Interval(
      0,
      0.45,
      curve: Curves.easeOutCubic,
    ).transform(progress);
    if (arrival <= 0) return;

    final scale = 1.03 - 0.03 * arrival;
    canvas.drawImageRect(
      image,
      _sourceFor(image, size),
      Rect.fromCenter(
        center: size.center(Offset.zero),
        width: size.width * scale,
        height: size.height * scale,
      ),
      Paint()
        // Held back deliberately. The plan is the ground, not the subject:
        // at full strength its beiges and greens compete with six category
        // pins and four transit lines drawn over it, and those are what
        // the slide is about.
        ..colorFilter = ColorFilter.mode(
          colors.surface.withValues(alpha: isDark ? 0.18 : 0.30),
          BlendMode.srcATop,
        )
        ..color = Colors.white.withValues(alpha: arrival)
        ..filterQuality = FilterQuality.medium,
    );

    if (!isDark) return;

    // Dimmed, not darkened. The artwork is a daylight plan and in dark
    // mode it arrived as a lit rectangle with a hard edge where the page
    // ended and the map began, so it needs *some* knock-down — but the
    // first attempt multiplied it toward navy and took the whole map to
    // near-black, which lost the streets, the river and the parks in one
    // move. A map nobody can read is worse than a map that is too bright.
    //
    // A light veil takes the edge off the contrast with the page while
    // leaving every feature legible.
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0B1526).withValues(alpha: 0.28),
    );
  }

  /// Where the whole plan would sit if none of it had been cropped away.
  ///
  /// The plan is drawn cover-cropped, so the visible box shows only part
  /// of it. Pins and transit lines are traced in the plan's own normalised
  /// coordinates, which means multiplying those by the *box* size puts
  /// them in the wrong place — subtly near the middle, badly at the edges.
  /// This returns the virtual size and origin the uncropped plan occupies,
  /// and the drawing translates into it. Stroke widths are unaffected,
  /// because the fix is a translation and a larger frame rather than a
  /// canvas scale.
  ({Size size, Offset origin}) _frameFor(ui.Image image, Size box) {
    final source = _sourceFor(image, box);
    final width = box.width * image.width / source.width;
    final height = box.height * image.height / source.height;
    return (
      size: Size(width, height),
      origin: Offset(
        -source.left / image.width * width,
        -source.top / image.height * height,
      ),
    );
  }

  /// The largest centred crop of the plan that fills the box.
  ///
  /// Cover, not contain: the plan is square and the slide is portrait, so
  /// containing it would leave bands of nothing across the screen. What is
  /// cropped is a sliver from the top and bottom, both of which the
  /// vertical fade removes anyway.
  Rect _sourceFor(ui.Image image, Size size) {
    final imageAspect = image.width / image.height;
    final boxAspect = size.width / size.height;
    if (boxAspect > imageAspect) {
      final height = image.width / boxAspect;
      return Rect.fromLTWH(
        0,
        (image.height - height) / 2,
        image.width.toDouble(),
        height,
      );
    }
    final width = image.height * boxAspect;
    return Rect.fromLTWH(
      (image.width - width) / 2,
      0,
      width,
      image.height.toDouble(),
    );
  }

  /// Proportional to the drawing, clamped so it never becomes a dot on a
  /// small phone or a balloon on a tablet.
  double _pinRadius(Size size) => (size.width * 0.034).clamp(9.0, 16.0);

  void _paintPins(Canvas canvas, Size size) {
    for (var i = 0; i < CityMapGeometry.pins.length; i++) {
      final pin = CityMapGeometry.pins[i];
      final t = Curves.easeOutBack.transform(
        ((progress - (0.42 + i * 0.08)) / 0.30).clamp(0.0, 1.0),
      );
      if (t <= 0) continue;

      final centre = Offset(pin.at.dx * size.width, pin.at.dy * size.height);
      // Falls the last stretch into place rather than fading up: a pin
      // that appears has been placed, a pin that drops has landed.
      _drawPin(
        canvas,
        centre.translate(0, -(1 - t.clamp(0.0, 1.0)) * 26),
        _pinRadius(size) * t.clamp(0.0, 1.0),
        _categories.of(pin.category),
        pin.category.icon,
      );
    }
  }

  /// The pin: one unioned silhouette, a rim in the surface colour, and the
  /// category glyph knocked into the head.
  ///
  /// The glyph is the point. Six colours alone cannot tell anyone which
  /// pin is the pharmacy — that asks them to learn a legend before they
  /// can read the map, which is the work a map exists to save.
  void _drawPin(
    Canvas canvas,
    Offset centre,
    double r,
    Color color,
    IconData icon,
  ) {
    if (r <= 0.5) return;
    final head = Offset(centre.dx, centre.dy - r * 0.35);
    final silhouette = Path.combine(
      PathOperation.union,
      Path()..addOval(Rect.fromCircle(center: head, radius: r)),
      Path()
        ..moveTo(head.dx - r * 0.6, head.dy + r * 0.62)
        ..lineTo(head.dx, head.dy + r * 2.0)
        ..lineTo(head.dx + r * 0.6, head.dy + r * 0.62)
        ..close(),
    );

    canvas
      ..drawPath(
        silhouette,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      )
      ..drawPath(silhouette, Paint()..color = color)
      ..drawPath(
        silhouette,
        Paint()
          ..color = _paper
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.19,
      );

    final glyph = _glyphFor(icon, r * 1.05, _paper);
    glyph.paint(canvas, head - Offset(glyph.width / 2, glyph.height / 2));
  }

  TextPainter _glyphFor(IconData icon, double size, Color color) {
    final cached = _glyphs[icon];
    if (cached != null && cached.text!.style!.fontSize == size) return cached;
    final painter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontSize: size,
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          color: color,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    _glyphs[icon] = painter;
    return painter;
  }

  /// The casing-and-colour pair every printed transit map uses to lift a
  /// line off the streets under it. Without the casing these were four
  /// coloured threads lost in the plan.
  void _drawLine(Canvas canvas, Path line, Size size, Color color) {
    final width = 5.4 * (size.width / 900);
    canvas
      ..drawPath(
        line,
        Paint()
          ..color = _paper
          ..strokeWidth = width * 2.1
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(
        line,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
  }

  /// One stop: a white disc with the line's colour round it, which is how
  /// every transit map marks one.
  void _drawStop(Canvas canvas, Offset at, Color colour) {
    canvas
      ..drawCircle(at, 5, Paint()..color = _paper)
      ..drawCircle(
        at,
        5,
        Paint()
          ..color = colour
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  /// Lines run along the plan's arterials, drawing themselves, stops
  /// appearing only behind the drawing head.
  void _paintRoutes(Canvas canvas, Size size) {
    for (var i = 0; i < CityMapGeometry.routes.length; i++) {
      final route = CityMapGeometry.routes[i];
      final t = Curves.easeInOutCubic.transform(
        ((progress - (0.40 + i * 0.09)) / 0.42).clamp(0.0, 1.0),
      );
      if (t <= 0) continue;

      final colour = _transit.of(route.mode);
      _drawLine(canvas, route.pathOn(size, drawn: t), size, colour);

      for (final stop in route.stops(size, count: 6, drawn: t)) {
        _drawStop(canvas, stop, colour);
      }
    }
  }

  /// The city fills in behind a moving edge: what has been downloaded
  /// carries its lines and pins, what has not is still bare plan.
  void _paintOffline(Canvas canvas, Size size) {
    final edge = const Interval(
      0.38,
      0.94,
      curve: Curves.easeInOut,
    ).transform(progress);
    if (edge <= 0) return;
    final x = size.width * edge;

    canvas
      ..save()
      ..clipRect(Rect.fromLTWH(0, 0, x, size.height));

    for (final route in CityMapGeometry.routes) {
      final colour = _transit.of(route.mode);
      _drawLine(canvas, route.pathOn(size), size, colour);
      // The same stops the transit slide shows. Without them the two
      // slides drew visibly different networks, and this one is meant to
      // be the same city with the connection switched off.
      for (final stop in route.stops(size, count: 6)) {
        _drawStop(canvas, stop, colour);
      }
    }
    for (final pin in CityMapGeometry.pins) {
      _drawPin(
        canvas,
        Offset(pin.at.dx * size.width, pin.at.dy * size.height),
        _pinRadius(size),
        _categories.of(pin.category),
        pin.category.icon,
      );
    }
    canvas.restore();

    if (edge < 1) {
      canvas.drawRect(
        Rect.fromLTWH(x - 1.5, 0, 3, size.height),
        Paint()..color = colors.brand.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(_CityPainter old) =>
      old.progress != progress ||
      old.story != story ||
      old.colors != colors ||
      old.isDark != isDark ||
      old.plan != plan;
}
