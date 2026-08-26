import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/city/data/province_canvas_palette.dart';
import 'package:citymate/features/city/data/province_labels.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/data/province_shapes.dart';
import 'package:citymate/features/city/domain/canvas_camera.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/city/presentation/widgets/canvas_finish.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Turkey, drawn by Flutter on the app's own sheet.
///
/// **There is no map engine behind this screen any more, and that is the
/// fix.** The previous version ran MapLibre: a platform view, a 310 KB style
/// document re-encoded whenever the theme changed, and eighty-one province
/// names rasterised into PNGs before the first frame was allowed to appear
/// because a symbol layer cannot draw type without a glyph server the app
/// deliberately cannot reach (§9). That is where the second of blank screen
/// on launch came from, where the stall on every theme switch came from, and
/// why names culled themselves at the edge of the viewport during a drag.
///
/// Everything here is a `CustomPaint` over paths projected once at load. The
/// canvas opens showing the whole country, then zooms to the scale it works
/// at while the internal borders and the names ink themselves in — the
/// screen's signature, and the answer to arriving on half a map with no
/// explanation.
///
/// The camera runs along one parallel: the country already fills the height,
/// so there is nothing north or south to look at. Dragging sideways stops
/// when the coast reaches the edge of the screen (see [CanvasFraming.clamp]).
class ProvinceCanvas extends ConsumerStatefulWidget {
  const ProvinceCanvas({
    required this.atlas,
    required this.onProvinceTapped,
    this.selected,
    this.onReady,
    this.obscured = EdgeInsets.zero,
    this.descend = true,
    super.key,
  });

  final ProvinceAtlas atlas;

  /// Called when a tap lands on a province — open or closed. A closed one
  /// still answers; §1.6 leaves no room for a shape that swallows a tap.
  final void Function(Province province) onProvinceTapped;

  /// The province drawn with a highlight, if any.
  final Province? selected;

  /// Called once the country is on screen.
  final VoidCallback? onReady;

  /// How much of the canvas is covered by things floating over it — the rail
  /// above, the dock below. The country is framed inside what is left, not
  /// inside the whole screen: fitting to the full height puts İstanbul and
  /// the Black Sea coast behind the dock, where they can be neither seen nor
  /// tapped.
  final EdgeInsets obscured;

  /// Whether to play the opening descent, or hold still on its first frame.
  ///
  /// **False behind the launch portal.** The splash builds this screen live
  /// behind the opening dot so that the portal opens onto the real thing —
  /// and the splash runs for 3.6 seconds, more than twice the length of the
  /// descent. So the copy behind the portal finished its zoom while it was
  /// still a keyhole; the router then replaced it with a second, freshly
  /// built copy, and that one started the descent again. The portal opened
  /// onto a zoomed-in country, which jumped back out and zoomed in a second
  /// time. Held on frame one, the two copies are identical at the hand-over
  /// and the descent happens once, in front of somebody.
  final bool descend;

  @override
  ConsumerState<ProvinceCanvas> createState() => _ProvinceCanvasState();
}

class _ProvinceCanvasState extends ConsumerState<ProvinceCanvas>
    with TickerProviderStateMixin {
  /// The opening descent: the whole country, then the scale it works at.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: CanvasDescent.duration,
  );

  /// The light moving under the sheet. Finite, not `repeat()` — three
  /// minutes is longer than anyone spends choosing a city, and §1.9 does not
  /// count painting a frame every 16 ms forever as free.
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 180),
  );

  /// Momentum after a drag. Unbounded because a friction simulation runs
  /// past its own end and is clamped by the cage rather than by the
  /// controller.
  late final AnimationController _fling = AnimationController.unbounded(
    vsync: this,
  );

  /// What the painters watch. Held in a notifier rather than in `setState`
  /// so a drag repaints the canvas without rebuilding the widget tree over
  /// it — sixty times a second, that difference is the drag being smooth.
  final ValueNotifier<CanvasCamera> _camera = ValueNotifier(
    const CanvasCamera(centre: Offset.zero, scale: 1, focus: Offset.zero),
  );

  CanvasFraming? _framing;
  double _centreX = 0;
  bool _started = false;
  bool _ready = false;

  ProvinceLabels? _labels;
  _LabelKey? _labelKey;
  List<PlacedLabel> _placed = const [];
  Object? _placedFor;

  /// The sheet's stars, generated once. Rebuilding them in `build` meant
  /// hundreds of fresh objects every frame of the opening descent.
  List<Star>? _stars;

  /// Where the atlas says each province's name belongs, projected. Offered
  /// to the placer first, before anything is derived from the geometry.
  late final Map<String, Offset> _preferred = {
    for (final province in widget.atlas.provinces)
      province.slug: projectDegrees(
        Offset(province.centre.longitude, province.centre.latitude),
      ),
  };

  @override
  void initState() {
    super.initState();
    _intro.addListener(_syncCamera);
    _fling.addListener(_handleFling);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (!widget.descend) {
      // Scenery behind the portal: the first frame of the descent, held.
      _drift.value = 0.18;
      return;
    }

    if (context.reducedMotion || AmbientMotion.debugStill) {
      // Straight to the resting frame. "Reduce motion" means the country is
      // simply already there, never that the screen opens on a state the
      // animation was meant to leave.
      _intro.value = 1;
      _drift.value = 0.18;
    } else {
      unawaited(_intro.forward());
      unawaited(_drift.forward());
    }
  }

  @override
  void dispose() {
    _intro
      ..removeListener(_syncCamera)
      ..dispose();
    _fling
      ..removeListener(_handleFling)
      ..dispose();
    _drift.dispose();
    _camera.dispose();
    _labels?.dispose();
    super.dispose();
  }

  double get _scale {
    final framing = _framing;
    if (framing == null) return 1;
    return CanvasDescent.scaleAt(framing, _intro.value);
  }

  void _syncCamera() {
    final framing = _framing;
    if (framing == null) return;
    final scale = _scale;
    _camera.value = CanvasCamera(
      centre: framing.clamp(Offset(_centreX, 0), scale),
      scale: scale,
      focus: framing.focus,
    );
  }

  void _handleFling() {
    final framing = _framing;
    if (framing == null) return;
    _centreX = framing.clamp(Offset(_fling.value, 0), _scale).dx;
    _syncCamera();
  }

  void _adopt(CanvasFraming framing) {
    if (_framing == framing) return;
    final first = _framing == null;
    _framing = framing;
    if (first) _centreX = framing.country.center.dx;
    _syncCamera();
    if (!_ready) {
      _ready = true;
      // After the frame: the callback usually lands in a `setState` on the
      // screen above, and a screen may not be marked dirty while it builds.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onReady?.call();
      });
    }
  }

  void _handleDragStart(DragStartDetails details) => _fling.stop();

  void _handleDragUpdate(DragUpdateDetails details) {
    final framing = _framing;
    if (framing == null) return;
    final scale = _scale;
    // Drag right, the country goes right, so the camera goes left.
    _centreX = framing
        .clamp(Offset(_centreX - details.delta.dx / scale, 0), scale)
        .dx;
    _syncCamera();
  }

  void _handleDragEnd(DragEndDetails details) {
    final framing = _framing;
    if (framing == null) return;
    final scale = _scale;
    final velocity = -details.velocity.pixelsPerSecond.dx / scale;
    if (velocity.abs() < 1) return;
    unawaited(
      _fling.animateWith(
        // 0.135 is Flutter's own scroll friction. A dragged atlas page that
        // stops dead the instant a finger leaves it is the one thing that
        // makes a hand-built canvas feel hand-built.
        FrictionSimulation(0.135, _centreX, velocity),
      ),
    );
  }

  void _handleTapUp(TapUpDetails details, ProvinceShapes shapes) {
    final world = _camera.value.toWorld(details.localPosition);
    var slug = shapes.hitTest(world);
    // A finger is eight millimetres across and Kilis is three. Without the
    // second chance, aiming at a small province lands on the sheet and the
    // screen appears not to have noticed (§1.6).
    slug ??= shapes.nearest(world, 22 / _camera.value.scale);
    if (slug == null) return;
    final province = widget.atlas.bySlug(slug);
    if (province != null) widget.onProvinceTapped(province);
  }

  ProvinceLabels _labelsFor(_LabelKey key, ProvinceCanvasPalette palette) {
    if (_labelKey == key && _labels != null) return _labels!;
    _labels?.dispose();
    _labelKey = key;
    return _labels = ProvinceLabels.of(
      provinces: widget.atlas.provinces,
      ink: palette.labelInk,
      halo: palette.labelHalo,
      selectionInk: palette.selectionInk,
      selectionHalo: palette.selectionHalo,
      textScaler: key.textScaler,
    );
  }

  /// Works out where every name goes — **after** the frame, never in it.
  ///
  /// Placing eighty-one names means several thousand `Path.contains` calls
  /// (see [placeLabels]), which is tens of milliseconds. Spending them
  /// inside `build` would put the whole cost in the first frame of the
  /// descent, which is the one frame on this screen that must not stutter.
  /// The names are not due until well into the descent anyway.
  void _ensurePlacement(
    ProvinceShapes shapes,
    ProvinceLabels labels,
    double scale,
  ) {
    // Keyed on the painters as well as the scale: a change of theme leaves
    // the scale alone but hands over a different set, and a change of text
    // size changes how wide every name is without moving the camera at all.
    final key = Object.hash(scale, identityHashCode(labels));
    if (_placedFor == key) return;
    _placedFor = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _placedFor != key) return;
      final placed = placeLabels(
        shapes: shapes,
        labels: labels,
        scale: scale,
        preferred: _preferred,
      );
      if (!mounted || _placedFor != key) return;
      setState(() => _placed = placed);
    });
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final palette = ProvinceCanvasPalette.of(brightness);
    final shapes = ref.watch(provinceShapesProvider);

    return ColoredBox(
      color: palette.ground,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final viewport = constraints.biggest;
          if (shapes == null || viewport.isEmpty) {
            // The sheet is already the colour it will be, so an empty frame
            // says everything a spinner would and costs nothing (§1.2).
            return _Sky(palette: palette, drift: _drift);
          }

          final framing = CanvasFraming(
            viewport: viewport,
            obscured: widget.obscured,
            country: shapes.country,
          );
          // Adopting during build is safe: it only writes a notifier, and
          // nothing in this tree rebuilds off one.
          _adopt(framing);

          final labels = _labelsFor(
            _LabelKey(
              palette: palette,
              textScaler: MediaQuery.textScalerOf(context),
            ),
            palette,
          );
          _ensurePlacement(shapes, labels, framing.restingScale());

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) => _handleTapUp(details, shapes),
            onHorizontalDragStart: _handleDragStart,
            onHorizontalDragUpdate: _handleDragUpdate,
            onHorizontalDragEnd: _handleDragEnd,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _Sky(palette: palette, drift: _drift),
                AnimatedBuilder(
                  animation: _intro,
                  builder: (context, _) => CustomPaint(
                    painter: _LandPainter(
                      repaint: _camera,
                      camera: _camera,
                      shapes: shapes,
                      palette: palette,
                      stars: _stars ??= buildStarField(
                        shapes.country.inflate(45),
                      ),
                      selected: widget.selected?.slug,
                      detail: CanvasDescent.bordersAt(_intro.value),
                    ),
                    size: Size.infinite,
                  ),
                ),
                AnimatedBuilder(
                  animation: _intro,
                  builder: (context, _) {
                    final opacity = CanvasDescent.namesAt(_intro.value);
                    if (opacity <= 0.01 || _placed.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return Opacity(
                      opacity: opacity,
                      child: CustomPaint(
                        painter: _LabelPainter(
                          repaint: _camera,
                          camera: _camera,
                          labels: labels,
                          placed: _placed,
                          palette: palette,
                          selected: widget.selected?.slug,
                        ),
                        size: Size.infinite,
                      ),
                    );
                  },
                ),
                Positioned.fill(
                  child: CanvasFinish(
                    ground: palette.ground,
                    topBand: widget.obscured.top + 40,
                    bottomBand: widget.obscured.bottom + 40,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// What a set of laid-out names was made for.
@immutable
class _LabelKey {
  const _LabelKey({required this.palette, required this.textScaler});

  final ProvinceCanvasPalette palette;
  final TextScaler textScaler;

  @override
  bool operator ==(Object other) =>
      other is _LabelKey &&
      other.palette == palette &&
      other.textScaler == textScaler;

  @override
  int get hashCode => Object.hash(palette, textScaler);
}

/// The sheet, and the light moving under it.
///
/// Its own repaint boundary: this is the one layer painting continuously,
/// and it must not drag the country's layer into a repaint with it. It also
/// does not move with the camera — the sheet is the room the country is in,
/// not part of the projection.
class _Sky extends StatelessWidget {
  const _Sky({required this.palette, required this.drift});

  final ProvinceCanvasPalette palette;
  final Animation<double> drift;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _SkyPainter(repaint: drift, phase: drift, palette: palette),
      size: Size.infinite,
    ),
  );
}

class _SkyPainter extends CustomPainter {
  const _SkyPainter({
    required this.phase,
    required this.palette,
    required super.repaint,
  });

  final Animation<double> phase;
  final ProvinceCanvasPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = palette.ground);

    final t = phase.value;
    for (final pool in palette.pools) {
      final angle = t * pool.speed * math.pi * 2;
      final centre = Offset(
        size.width * (pool.origin.dx + pool.sweep.dx * math.cos(angle)),
        size.height * (pool.origin.dy + pool.sweep.dy * math.sin(angle * 0.83)),
      );
      final radius = size.longestSide * pool.radius;
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              pool.colour.withValues(alpha: pool.opacity),
              pool.colour.withValues(alpha: pool.opacity * 0.5),
              pool.colour.withValues(alpha: 0),
            ],
            // Held near strength through the middle, then a long tail: a
            // linear falloff leaves a visible disc edge wherever two pools
            // overlap, and four discs is a pattern rather than a field.
            stops: const [0, 0.44, 1],
          ).createShader(Rect.fromCircle(center: centre, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter old) => old.palette != palette;
}

/// The country: its stars, its shadow, its provinces and its borders.
class _LandPainter extends CustomPainter {
  const _LandPainter({
    required this.camera,
    required this.shapes,
    required this.palette,
    required this.stars,
    required this.selected,
    required this.detail,
    required super.repaint,
  });

  final ValueNotifier<CanvasCamera> camera;
  final ProvinceShapes shapes;
  final ProvinceCanvasPalette palette;
  final List<Star> stars;
  final String? selected;

  /// How far in the internal borders are. Zero is the opening frame, where
  /// the country is one silhouette and nothing else — its own outline is the
  /// only boundary that means anything before a province has been chosen.
  final double detail;

  @override
  void paint(Canvas canvas, Size size) {
    final view = camera.value;
    final visible = view.visibleWorld(size).inflate(4);

    _paintStars(canvas, view, visible);

    canvas
      ..save()
      ..translate(view.focus.dx, view.focus.dy)
      ..scale(view.scale)
      ..translate(-view.centre.dx, -view.centre.dy);

    // The country's shadow, and it is a real one: the same geometry in a
    // darker tone, pushed down and to the right. Every internal border is
    // then covered by the province drawn on top of it, so all that survives
    // is a soft edge along the coast — the country reading as a cut sheet
    // lying on the sheet rather than a shape painted into it.
    final drop = 5 / view.scale;
    final shadow = Paint()
      ..color = palette.shadow.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;
    canvas
      ..save()
      ..translate(1.5 / view.scale, drop);
    for (final shape in shapes.byArea) {
      if (!shape.bounds.overlaps(visible)) continue;
      canvas.drawPath(shape.path, shadow);
    }
    canvas.restore();

    // **The country's own outline, and only its own.** Every province is
    // stroked before any of them is filled: a stroke sits half inside its
    // province and half outside, so along a shared border both halves end
    // up under a fill and vanish, and the only stroke that survives is the
    // outer half of the coast. That is what the opening frame needs — §4
    // asks for Turkey's own borders while the camera is still descending,
    // and the internal ones would say nothing until a province can be
    // picked out.
    final coast = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4 / view.scale
      ..strokeJoin = StrokeJoin.round
      ..color = palette.landEdge;
    for (final shape in shapes.byArea) {
      if (!shape.bounds.overlaps(visible)) continue;
      canvas.drawPath(shape.path, coast);
    }

    final land = Paint()..color = palette.land;
    for (final shape in shapes.byArea) {
      if (!shape.bounds.overlaps(visible)) continue;
      canvas.drawPath(shape.path, land);
    }

    if (detail > 0.01) {
      final edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9 / view.scale
        ..strokeJoin = StrokeJoin.round
        ..color = palette.landEdge.withValues(alpha: detail);
      for (final shape in shapes.byArea) {
        if (!shape.bounds.overlaps(visible)) continue;
        canvas.drawPath(shape.path, edge);
      }
    }

    final chosen = selected == null ? null : shapes.bySlug(selected!);
    if (chosen != null) {
      canvas
        ..drawPath(
          chosen.path,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [palette.selectionTop, palette.selectionBottom],
            ).createShader(chosen.bounds),
        )
        ..drawPath(
          chosen.path,
          Paint()
            ..style = PaintingStyle.stroke
            // Thin. A heavy ring around a province the size of a fingertip
            // reads as a sticker stuck over the map rather than as the map
            // answering a touch.
            ..strokeWidth = 1.6 / view.scale
            ..strokeJoin = StrokeJoin.round
            ..color = palette.selectedEdge,
        );
    }

    canvas.restore();
  }

  /// The stars on the sheet, drawn in screen space from world positions:
  /// they travel with the country, which is what shows the sheet is being
  /// pulled rather than the country moving on its own.
  ///
  /// One reused `Paint` and one shared glyph under a transform, rather than
  /// a radial shader per point — forty-odd are on screen at any moment, and
  /// a shader each is forty shaders built per frame for a texture nobody is
  /// meant to look at directly (§1.9).
  void _paintStars(Canvas canvas, CanvasCamera view, Rect visible) {
    final core = Paint();
    final glow = Paint();
    for (final star in stars) {
      if (!visible.contains(star.at)) continue;
      final at = view.toScreen(star.at);
      glow.color = palette.dustGlow.withValues(
        alpha: palette.dustGlow.a * star.glow,
      );
      core.color = palette.dust.withValues(alpha: palette.dust.a * star.glow);
      canvas
        ..drawCircle(at, star.size * 1.5, glow)
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(star.size)
        ..drawPath(starGlyph, core)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_LandPainter old) =>
      old.shapes != shapes ||
      old.palette != palette ||
      old.stars != stars ||
      old.selected != selected ||
      old.detail != detail;
}

/// The names, drawn by the same canvas as the borders under them.
class _LabelPainter extends CustomPainter {
  const _LabelPainter({
    required this.camera,
    required this.labels,
    required this.placed,
    required this.palette,
    required this.selected,
    required super.repaint,
  });

  final ValueNotifier<CanvasCamera> camera;
  final ProvinceLabels labels;
  final List<PlacedLabel> placed;
  final ProvinceCanvasPalette palette;
  final String? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final view = camera.value;
    final bounds = Offset.zero & size;

    final leader = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = palette.labelInk.withValues(alpha: 0.45);
    final dot = Paint()..color = palette.labelInk.withValues(alpha: 0.85);

    for (final label in placed) {
      final centre = view.toScreen(label.world);
      // Culled against the screen by the middle of the word, so the margin
      // has to be wider than the longest word: at 64 the "a" of
      // Afyonkarahisar disappeared while the "hisar" was still on screen.
      if (!bounds.inflate(140).contains(centre)) continue;

      final anchor = label.leader;
      if (anchor != null) {
        // A name set beside its province has to say which one it belongs
        // to, or it is a word floating over a neighbour. A dot on the
        // province and a hairline to the edge of the word says it in the
        // least ink a map can spend.
        final from = view.toScreen(anchor);
        canvas
          ..drawLine(from, _edgeOf(centre, label.size, from), leader)
          ..drawCircle(from, 2.2, dot);
      }

      final at = centre - Offset(label.size.width / 2, label.size.height / 2);
      labels
          .painter(label.slug, selected: label.slug == selected)
          ?.paint(canvas, at);
    }
  }

  /// Where a line drawn towards the middle of a name should stop: on the
  /// edge of the word, not under it.
  static Offset _edgeOf(Offset centre, Size size, Offset from) {
    final delta = from - centre;
    if (delta == Offset.zero) return centre;
    final halfWidth = size.width / 2 + 3;
    final halfHeight = size.height / 2 + 2;
    final scale = math.min(
      delta.dx == 0 ? double.infinity : halfWidth / delta.dx.abs(),
      delta.dy == 0 ? double.infinity : halfHeight / delta.dy.abs(),
    );
    return centre + delta * math.min(1, scale);
  }

  @override
  bool shouldRepaint(_LabelPainter old) =>
      old.labels != labels ||
      old.placed != placed ||
      old.palette != palette ||
      old.selected != selected;
}
