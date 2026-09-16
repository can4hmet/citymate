import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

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
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Turkey, drawn by Flutter on the app's own sheet.
///
/// **There is no map engine behind this screen any more, and that is the
/// fix.** The previous version ran MapLibre: a platform view, a 310 KB style
/// document re-encoded whenever the theme changed, and eighty-one province
/// names rasterised into PNGs before the first frame was allowed to appear
/// because a symbol layer cannot draw type without a glyph server the app
/// deliberately cannot reach (§9). That is where the second of blank screen
/// on launch came from, and where the stall on every theme switch came from.
///
/// Everything here is a `CustomPaint` over paths projected once at load. The
/// canvas opens showing the whole country, then zooms to the scale it works
/// at while the internal borders and the names ink themselves in — the
/// screen's signature, and the answer to arriving on half a map with no
/// explanation.
///
/// **Nothing here paints a frame it does not owe.** The sheet is rendered
/// once and cached as an image; the country repaints only when the camera
/// moves, and once the descent has landed it is a recorded `Picture` rather
/// than three hundred path calls a frame. A picker nobody is touching
/// produces no frames at all — measured at nought to four per cent of a CPU
/// against the sixty-five the drifting version cost. That is what §1.9 means
/// by a screen that does not stutter.
class ProvinceCanvas extends ConsumerStatefulWidget {
  const ProvinceCanvas({
    required this.atlas,
    required this.onProvinceTapped,
    this.selected,
    this.onReady,
    this.onEmptyTap,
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

  /// Called when a tap lands on the sheet rather than on a province.
  ///
  /// The empty ground is the "outside" of everything floating over the map,
  /// so a tap on it is how a card gets closed and a keyboard gets put away
  /// — the same gesture people already use on every map they own.
  final VoidCallback? onEmptyTap;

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
  ///
  /// **Deliberately not stopped by a touch.** A finger landing mid-descent
  /// only ever cancels [_fling] (see the `Listener` in [build]); parking the
  /// camera at whatever scale the descent happened to be at would leave it
  /// somewhere [_ensurePlacement] never laid names out for, and the labels
  /// would overlap until the descent's own scale caught back up.
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: CanvasDescent.duration,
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

  /// The country and the names, each recorded once they have stopped
  /// changing. See [_LandCache].
  final _LandCache _land = _LandCache();
  final _LandCache _names = _LandCache();

  CanvasFraming? _framing;
  double _centreX = 0;
  bool _started = false;
  bool _ready = false;

  /// The palette the recordings were warmed for. A theme change makes
  /// every one of them wrong, and the frame that notices is the frame that
  /// would otherwise rebuild them.
  ProvinceCanvasPalette? _warmedFor;

  ProvinceLabels? _labels;
  _LabelKey? _labelKey;
  List<PlacedLabel> _placed = const [];
  LabelPlacer? _placer;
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
      return;
    }
    if (context.reducedMotion || AmbientMotion.debugStill) {
      // Straight to the resting frame. "Reduce motion" means the country is
      // simply already there, never that the screen opens on a state the
      // animation was meant to leave.
      _intro.value = 1;
    } else {
      unawaited(_intro.forward());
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
    _camera.dispose();
    _labels?.dispose();
    _land.dispose();
    _names.dispose();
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

  /// One tick of the glide.
  ///
  /// The simulation runs in scroll pixels, the camera in world units, and
  /// that division is the only thing this has left to do — the physics
  /// decides where the throw goes, where it stops, and what the end of the
  /// country means. `animateWith` ends the ticker when the simulation is
  /// done, so there is no frame here that nobody asked for (§1.9).
  void _handleFling() {
    final framing = _framing;
    if (framing == null) return;
    final scale = _scale;
    _centreX = framing.clamp(Offset(_fling.value / scale, 0), scale).dx;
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
        if (!mounted) return;
        widget.onReady?.call();
        // While the descent is still holding its opening frame — the first
        // tenth of it does not move — is the cheapest moment in the whole
        // sequence to spend ten milliseconds.
        _warm();
      });
    }
  }

  void _handleDragStart(DragStartDetails details) => _fling.stop();

  void _handleDragUpdate(DragUpdateDetails details) {
    final framing = _framing;
    if (framing == null) return;
    final scale = _scale;
    // Drag right, the country goes right, so the camera goes left — and it
    // goes a little further than the finger did. See [CanvasDrag.gain].
    _centreX = framing
        .clamp(
          Offset(_centreX - CanvasDrag.pan(details.delta.dx, scale), 0),
          scale,
        )
        .dx;
    _syncCamera();
  }

  /// Hands the throw to the platform's scroll physics.
  ///
  /// **The whole point of doing it this way.** The version before this ran
  /// its own `FrictionSimulation` with its own drag constant and its own
  /// test for when the glide had ended — and the test was wrong in a way
  /// that could only show up on a device: a friction simulation starts *at*
  /// the position it is handed, so on the very first tick the camera had
  /// not moved yet, the "have we been pinned against the cage?" check saw
  /// no movement and said yes, and the coast was cancelled before it began.
  /// It survived only when a frame happened to land late enough for two
  /// doubles to differ, which is what "one throw in ten glides" was.
  ///
  /// A scroll simulation has none of those parts to get wrong. It knows its
  /// own extent, so the cage is the physics' business rather than ours; it
  /// knows when it is done, so nothing has to guess; and it is the one the
  /// rest of the device already uses, so a flick here decelerates exactly
  /// like a flick anywhere else.
  void _handleDragEnd(DragEndDetails details) {
    final framing = _framing;
    if (framing == null) return;
    final scale = _scale;
    final range = framing.panRange(scale);
    if (range.isEmpty) return;

    final physics = ScrollConfiguration.of(context).getScrollPhysics(context);
    final metrics = FixedScrollMetrics(
      minScrollExtent: range.min,
      maxScrollExtent: range.max,
      pixels: _centreX * scale,
      viewportDimension: framing.visible.width,
      axisDirection: AxisDirection.right,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );

    final simulation = physics.createBallisticSimulation(
      metrics,
      CanvasDrag.throwAt(details.velocity.pixelsPerSecond.dx),
    );
    // Null when there is nothing to settle: too slow to be a throw, and
    // already inside its extent.
    if (simulation == null) return;
    unawaited(_fling.animateWith(simulation));
  }

  void _handleTapUp(TapUpDetails details, ProvinceShapes shapes) {
    final world = _camera.value.toWorld(details.localPosition);
    var slug = shapes.hitTest(world);
    // A finger is eight millimetres across and Kilis is three. Without the
    // second chance, aiming at a small province lands on the sheet and the
    // screen appears not to have noticed (§1.6).
    slug ??= shapes.nearest(world, 22 / _camera.value.scale);
    if (slug == null) {
      widget.onEmptyTap?.call();
      return;
    }
    final province = widget.atlas.bySlug(slug);
    if (province != null) widget.onProvinceTapped(province);
  }

  ProvinceLabels _labelsFor(_LabelKey key, ProvinceCanvasPalette palette) {
    if (_labelKey == key && _labels != null) return _labels!;
    _labels?.dispose();
    _labelKey = key;
    return _labels = ProvinceLabels(
      provinces: widget.atlas.provinces,
      ink: palette.labelInk,
      halo: palette.labelHalo,
      selectionInk: palette.selectionInk,
      selectionHalo: palette.selectionHalo,
      textScaler: key.textScaler,
    );
  }

  /// Works out where every name goes — after the frame, and a slice at a
  /// time.
  ///
  /// Placing eighty-one names means several thousand `Path.contains` calls
  /// against shapes that may need the word shrunk or turned to fit. That is
  /// tens of milliseconds, and the frame it used to land in whole was the
  /// first frame of the opening descent. Run three milliseconds at a time it
  /// never owns a frame, and the names are finished well before they are due
  /// to fade in.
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
    _placer = LabelPlacer(
      shapes: shapes,
      labels: labels,
      scale: scale,
      preferred: _preferred,
    );
    _scheduleSlice(key);
  }

  void _scheduleSlice(Object key) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _placedFor != key) return;
      final placer = _placer;
      if (placer == null) return;
      // A millisemi-second, not three. In a debug build a frame is already
      // most of its budget, and three more on top of it is a dropped frame
      // — twenty of them in a row, landing over the second half of the
      // descent, which is precisely where the stutter was.
      placer.step(const Duration(milliseconds: 1, microseconds: 500));
      setState(() => _placed = placer.placed);
      if (!placer.done) {
        _scheduleSlice(key);
        return;
      }
      _warmNames();
    });
  }

  /// Builds the two recordings before the frame that first draws them.
  ///
  /// **This is what the stutter at the end of the descent was.** The camera
  /// lands, `detail` reaches one, and in that single frame the country
  /// stopped being three hundred live path calls and became a `Picture` —
  /// recorded right there, in the last frame of the animation. The names
  /// did the same a moment later. Both are made in advance now: the country
  /// while the opening frame is still being held, the names as soon as the
  /// placer finishes, both well before anything asks to draw them.
  void _warm() {
    final framing = _framing;
    final shapes = ref.read(provinceShapesProvider);
    if (framing == null || shapes == null) return;
    final palette = ProvinceCanvasPalette.of(Theme.of(context).brightness);
    if (_warmedFor == palette) return;
    _warmedFor = palette;
    final scale = framing.restingScale();
    _land.obtain(
      Object.hash(palette, shapes, scale),
      () => recordCountry(
        shapes: shapes,
        palette: palette,
        stars: _stars ??= buildStarField(shapes.country.inflate(45)),
        scale: scale,
      ),
    );
  }

  void _warmNames() {
    final framing = _framing;
    final labels = _labels;
    if (framing == null || labels == null || _placed.isEmpty) return;
    final scale = framing.restingScale();
    _names.obtain(
      Object.hash(labels, _placed, widget.selected?.slug, scale),
      () => recordNames(
        labels: labels,
        placed: _placed,
        selected: widget.selected?.slug,
        scale: scale,
      ),
    );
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
          final sky = _Sky(palette: palette);
          if (shapes == null || viewport.isEmpty) {
            // The sheet is already the colour it will be, so an empty frame
            // says everything a spinner would and costs nothing (§1.2).
            return sky;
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
          // A theme change swaps every colour in both recordings. Rebuild
          // them after this frame rather than inside the one that draws.
          if (_warmedFor != palette) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              _warm();
              _warmNames();
            });
          }

          return Listener(
            // A `HorizontalDragGestureRecognizer` does not call `onStart`
            // until the pointer has moved past touch-slop *and* won the
            // arena — so a bare touch on a gliding map, with no drag after
            // it, would never reach `_handleDragStart` and the fling would
            // keep carrying the camera under the finger. `onPointerDown`
            // fires during hit-test dispatch, ahead of every recognizer, so
            // it is the one place guaranteed to run before either a tap or
            // a drag is decided — which also matters for correctness, not
            // only feel: `_handleTapUp` hit-tests `_camera.value` at
            // tap-resolution time, so a tap on a still-gliding map can
            // otherwise resolve against a province it was never over.
            onPointerDown: (_) {
              if (_fling.isAnimating) _fling.stop();
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _handleTapUp(details, shapes),
              onHorizontalDragStart: _handleDragStart,
              onHorizontalDragUpdate: _handleDragUpdate,
              onHorizontalDragEnd: _handleDragEnd,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  sky,
                  AnimatedBuilder(
                    animation: _intro,
                    builder: (context, _) => CustomPaint(
                      painter: _LandPainter(
                        repaint: _camera,
                        camera: _camera,
                        shapes: shapes,
                        palette: palette,
                        cache: _land,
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
                            selected: widget.selected?.slug,
                            cache: _names,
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

/// The sheet the country lies on.
///
/// **Rendered once, and then it never repaints.** The field was four
/// `RadialGradient` circles the better part of a screen across, painted
/// straight onto the canvas on every vsync so they could drift. That was
/// exactly "animasyon bittiği anda kasmaya başlıyor": while the descent ran
/// everything was repainting anyway, and the moment it landed this was the
/// only thing left running — measured at sixty-five per cent of a CPU with
/// nobody touching the screen, against nought to four with it stopped.
///
/// Caching it into a picture and redrawing that a few times a second did not
/// fix it either: on a software rasteriser a full-screen blit is expensive
/// enough that three a second still cost the same sixty-five per cent. There
/// is no version of a full-screen animated backdrop that is free, and §1.9
/// does not trade frames for decoration.
///
/// So the light is still there and it no longer moves. What moves on this
/// screen is the descent, and the sheet sliding under the country when it is
/// dragged — motion that means something, which is what §1.5 asks for, as
/// against a field wandering behind a map nobody is looking at.
///
/// The field is very low frequency, so it is rendered at half the screen's
/// size and scaled back up: a fraction of the pixels, and no difference
/// anyone can see.
class _Sky extends StatefulWidget {
  const _Sky({required this.palette});

  final ProvinceCanvasPalette palette;

  @override
  State<_Sky> createState() => _SkyState();
}

class _SkyState extends State<_Sky> {
  /// Where in the pools' orbits the still frame is taken. A quarter turn in,
  /// where the composition happens to sit best — not zero, which is the one
  /// arrangement that reads as "not started yet".
  static const double _phase = 0.18;

  final ValueNotifier<ui.Image?> _frame = ValueNotifier(null);
  Size _size = Size.zero;

  @override
  void didUpdateWidget(_Sky oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.palette != widget.palette) _render();
  }

  @override
  void dispose() {
    _frame.value?.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _adopt(Size size) {
    if (_size == size) return;
    _size = size;
    _render();
  }

  void _render() {
    if (_size.isEmpty) return;
    // Half the logical size. The pools have no detail finer than a fifth of
    // the screen, so there is nothing here for the extra pixels to carry.
    final width = math.max(80, (_size.width / 2).round());
    final height = math.max(80, (_size.height / 2).round());

    final recorder = ui.PictureRecorder();
    paintAuroraField(
      Canvas(recorder),
      Size(width.toDouble(), height.toDouble()),
      widget.palette,
      _phase,
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();

    final previous = _frame.value;
    _frame.value = image;
    previous?.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (size != _size && !size.isEmpty) {
          // Rendering during layout is safe: it writes a notifier and
          // touches no element in the tree.
          _adopt(size);
        }
        return CustomPaint(
          painter: _SkyPainter(frame: _frame, ground: widget.palette.ground),
          size: Size.infinite,
        );
      },
    ),
  );
}

/// Paints the field at whatever size it is given.
///
/// Public to this library so the sheet can be rendered small and blown up;
/// nothing about it assumes screen resolution.
void paintAuroraField(
  Canvas canvas,
  Size size,
  ProvinceCanvasPalette palette,
  double phase,
) {
  canvas.drawRect(Offset.zero & size, Paint()..color = palette.ground);

  for (final pool in palette.pools) {
    final angle = phase * pool.speed * math.pi * 2;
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

class _SkyPainter extends CustomPainter {
  _SkyPainter({required this.frame, required this.ground})
    : super(repaint: frame);

  final ValueNotifier<ui.Image?> frame;
  final Color ground;

  @override
  void paint(Canvas canvas, Size size) {
    // Under the picture, not instead of it: the first frame arrives a beat
    // after layout, and a transparent hole would show the scaffold through.
    canvas.drawRect(Offset.zero & size, Paint()..color = ground);
    final image = frame.value;
    if (image == null) return;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_SkyPainter old) =>
      old.frame != frame || old.ground != ground;
}

/// The country, recorded once it has stopped changing.
///
/// While the descent runs, the internal borders are fading in and the scale
/// is moving, so every frame is genuinely different and the paths are drawn
/// live. The moment it lands, all three hundred-odd path calls become one
/// `Picture` — and a pan is then a transform over a recording rather than
/// eighty-one shadows, eighty-one coasts, eighty-one fills and eighty-one
/// borders walked through the canvas bindings again.
class _LandCache {
  ui.Picture? picture;
  Object? key;

  /// The recording for [key], made by [build] the first time it is asked
  /// for and kept until the key changes.
  ui.Picture obtain(Object key, ui.Picture Function() build) {
    final existing = picture;
    if (existing != null && this.key == key) return existing;
    picture?.dispose();
    final made = build();
    picture = made;
    this.key = key;
    return made;
  }

  void dispose() {
    picture?.dispose();
    picture = null;
    key = null;
  }
}

/// Records the finished country: its stars, its shadow, its provinces and
/// its borders, in world space at [scale].
///
/// Top-level so the screen can make it *before* the frame that needs it.
/// The descent ends by swapping three hundred live path calls for this one
/// picture, and building it in that frame is a stutter exactly where the
/// animation lands — see [_ProvinceCanvasState._warm].
ui.Picture recordCountry({
  required ProvinceShapes shapes,
  required ProvinceCanvasPalette palette,
  required List<Star> stars,
  required double scale,
}) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  // No culling in the recording: it is drawn under a transform and Skia
  // clips what falls off the glass far more cheaply than Dart can decide
  // not to send it.
  paintStars(canvas, palette, stars, scale, null);
  paintCountry(canvas, shapes, palette, scale, 1, null);
  return recorder.endRecording();
}

/// Records every name, in world space at [scale].
ui.Picture recordNames({
  required ProvinceLabels labels,
  required List<PlacedLabel> placed,
  required String? selected,
  required double scale,
}) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (final label in placed) {
    final painter = labels.painter(
      label.slug,
      label.step,
      selected: label.slug == selected,
    );
    if (painter == null) continue;
    canvas
      ..save()
      ..translate(label.world.dx, label.world.dy)
      // Sized in screen pixels: type does not grow when the country does.
      // Undoing the camera's scale here is what lets the whole layer live
      // in one world-space recording.
      ..scale(1 / scale);
    painter.paint(
      canvas,
      Offset(-label.size.width / 2, -label.size.height / 2),
    );
    canvas.restore();
  }
  return recorder.endRecording();
}

/// The stars printed on the sheet.
///
/// They exist so that a map which can only be dragged shows the ground
/// moving: the country sliding against an even fill reads as the country
/// moving on its own, and against a field of points it reads as a sheet
/// being pulled.
///
/// Drawn in world space but sized in screen pixels — the texture travels
/// with the country without growing when it does — so they can go into the
/// same recording the country does and cost nothing to drag.
void paintStars(
  Canvas canvas,
  ProvinceCanvasPalette palette,
  List<Star> stars,
  double scale,
  Rect? visible,
) {
  final core = Paint();
  final glow = Paint();
  for (final star in stars) {
    if (visible != null && !visible.contains(star.at)) continue;
    glow.color = palette.dustGlow.withValues(
      alpha: palette.dustGlow.a * star.glow,
    );
    core.color = palette.dust.withValues(alpha: palette.dust.a * star.glow);
    canvas
      ..drawCircle(star.at, star.size * 1.5 / scale, glow)
      ..save()
      ..translate(star.at.dx, star.at.dy)
      ..scale(star.size / scale)
      ..drawPath(starGlyph, core)
      ..restore();
  }
}

/// Everything about the country that does not depend on the selection.
///
/// [visible] culls when it is given; a recording passes null.
void paintCountry(
  Canvas canvas,
  ProvinceShapes shapes,
  ProvinceCanvasPalette palette,
  double scale,
  double detail,
  Rect? visible,
) {
  bool wanted(ProvinceShape shape) =>
      visible == null || shape.bounds.overlaps(visible);

  // The country's shadow, and it is a real one: the same geometry in a
  // darker tone, pushed down and to the right. Every internal border is
  // then covered by the province drawn on top of it, so all that survives
  // is a soft edge along the coast — the country reading as a cut sheet
  // lying on the sheet rather than a shape painted into it.
  final shadow = Paint()
    ..color = palette.shadow.withValues(alpha: 0.5)
    ..style = PaintingStyle.fill;
  canvas
    ..save()
    ..translate(1.5 / scale, 5 / scale);
  for (final shape in shapes.byArea) {
    if (wanted(shape)) canvas.drawPath(shape.path, shadow);
  }
  canvas.restore();

  // **The country's own outline, and only its own.** Every province is
  // stroked before any of them is filled: a stroke sits half inside its
  // province and half outside, so along a shared border both halves end up
  // under a fill and vanish, and the only stroke that survives is the outer
  // half of the coast. That is what the opening frame needs — §4 asks for
  // Turkey's own borders while the camera is still descending.
  final coast = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4 / scale
    ..strokeJoin = StrokeJoin.round
    ..color = palette.landEdge;
  for (final shape in shapes.byArea) {
    if (wanted(shape)) canvas.drawPath(shape.path, coast);
  }

  final land = Paint()..color = palette.land;
  for (final shape in shapes.byArea) {
    if (wanted(shape)) canvas.drawPath(shape.path, land);
  }

  if (detail > 0.01) {
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9 / scale
      ..strokeJoin = StrokeJoin.round
      ..color = palette.landEdge.withValues(alpha: detail);
    for (final shape in shapes.byArea) {
      if (wanted(shape)) canvas.drawPath(shape.path, edge);
    }
  }
}

/// The country: its stars, its shadow, its provinces and its borders.
class _LandPainter extends CustomPainter {
  const _LandPainter({
    required this.camera,
    required this.shapes,
    required this.palette,
    required this.cache,
    required this.stars,
    required this.selected,
    required this.detail,
    required super.repaint,
  });

  final ValueNotifier<CanvasCamera> camera;
  final ProvinceShapes shapes;
  final ProvinceCanvasPalette palette;
  final _LandCache cache;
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

    canvas
      ..save()
      ..translate(view.focus.dx, view.focus.dy)
      ..scale(view.scale)
      ..translate(-view.centre.dx, -view.centre.dy);

    if (detail >= 1) {
      // Stars and country in one recording: a drag is then a transform over
      // a picture instead of three hundred paths and three hundred stars
      // walked through the canvas bindings again, every frame.
      canvas.drawPicture(_recording(view.scale));
    } else {
      paintStars(canvas, palette, stars, view.scale, visible);
      paintCountry(canvas, shapes, palette, view.scale, detail, visible);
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

  /// The finished country, recorded once per palette and scale.
  ui.Picture _recording(double scale) => cache.obtain(
    Object.hash(palette, shapes, scale),
    () => recordCountry(
      shapes: shapes,
      palette: palette,
      stars: stars,
      scale: scale,
    ),
  );

  @override
  bool shouldRepaint(_LandPainter old) =>
      old.shapes != shapes ||
      old.palette != palette ||
      old.stars != stars ||
      old.selected != selected ||
      old.detail != detail;
}

/// The names, drawn by the same canvas as the borders under them.
///
/// Every one of them is horizontal and centred on its own province, at one
/// of three sizes. No leaders, no dots, nothing turned: see [placeLabels]
/// for where those rules came from.
///
/// Recorded once, like the country. Eighty-one paragraphs walked through the
/// canvas bindings on every frame of a drag is the same waste the paths
/// were, and the answer is the same: record them in world space at the
/// resting scale, then drag a transform over the recording.
class _LabelPainter extends CustomPainter {
  const _LabelPainter({
    required this.camera,
    required this.labels,
    required this.placed,
    required this.selected,
    required this.cache,
    required super.repaint,
  });

  final ValueNotifier<CanvasCamera> camera;
  final ProvinceLabels labels;
  final List<PlacedLabel> placed;
  final String? selected;
  final _LandCache cache;

  @override
  void paint(Canvas canvas, Size size) {
    final view = camera.value;
    if (view.scale <= 0) return;
    canvas
      ..save()
      ..translate(view.focus.dx, view.focus.dy)
      ..scale(view.scale)
      ..translate(-view.centre.dx, -view.centre.dy)
      ..drawPicture(_recording(view.scale))
      ..restore();
  }

  ui.Picture _recording(double scale) => cache.obtain(
    Object.hash(labels, placed, selected, scale),
    () => recordNames(
      labels: labels,
      placed: placed,
      selected: selected,
      scale: scale,
    ),
  );

  @override
  bool shouldRepaint(_LabelPainter old) =>
      old.labels != labels || old.placed != placed || old.selected != selected;
}
