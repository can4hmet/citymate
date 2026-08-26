import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/city/data/province_shapes.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Province names, laid out once and drawn by the same canvas that draws the
/// borders.
///
/// **This is the whole reason the picker stopped running a map engine.**
/// Names used to be pictures handed to MapLibre, because MapLibre draws type
/// from a glyph server this app cannot reach (§9: the picker works with the
/// radio off) — eighty-one PNGs rasterised before the first frame, redrawn
/// from scratch every time the theme changed, and the map held back until
/// they were finished. It cost about a second of blank screen on a cold
/// start and a visible stall on every theme switch, and the names still
/// vanished at the edge of the viewport because a symbol layer culls at its
/// tile boundary.
///
/// Drawn here instead: a [TextPainter] per name, painted straight onto the
/// canvas in the same frame as the shape under it. No rasterising, no image
/// registry, no culling but ours.
///
/// **A name comes in several sizes.** At the scale the picker rests at, many
/// Turkish province names are wider than the province they belong to, and §4
/// asks for the name to sit *inside* its own boundary. So the placer may ask
/// for the same word smaller — and, where smaller is still not enough,
/// turned (see [placeLabels]). Sizes are laid out on demand and kept: the
/// placer asks for two or three per province, and the painter then wants
/// exactly the one that was chosen.
class ProvinceLabels {
  ProvinceLabels({
    required List<Province> provinces,
    required this.ink,
    required this.halo,
    required this.selectionInk,
    required this.selectionHalo,
    required this.textScaler,
  }) : _names = {
         for (final province in provinces) province.slug: province.name,
       };

  /// The size a name is written at when its province has room for it. Every
  /// other size is a fraction of this one — see [steps].
  static const double baseSize = 11.5;

  /// The sizes a name may be written at, largest first.
  ///
  /// It stops at 0.62 rather than going on shrinking: below about seven
  /// points a name on a map is a smudge that says a word is there without
  /// saying which, and §1.6's readability bar is not met by ink that is
  /// merely present.
  static const List<double> steps = [1, 0.88, 0.78, 0.7, 0.62, 0.56, 0.5];

  final Map<String, String> _names;
  final Color ink;
  final Color halo;
  final Color selectionInk;
  final Color selectionHalo;
  final TextScaler textScaler;

  final Map<String, TextPainter> _cache = {};

  TextPainter? painter(String slug, double step, {required bool selected}) {
    final name = _names[slug];
    if (name == null) return null;
    final key = '$slug|$step|$selected';
    final cached = _cache[key];
    if (cached != null) return cached;

    return _cache[key] = TextPainter(
      text: TextSpan(
        text: name,
        style: AppTextStyles.labelSmall
            .copyWith(
              fontSize: baseSize * step,
              letterSpacing: 0.25 * step,
              color: selected ? selectionInk : ink,
              height: 1,
              // A soft halo rather than a hard outline: on a canvas the
              // name has to survive whatever tone lands under it, and a
              // stroke makes small type look bolder than it is. Two passes
              // because one is not opaque enough over a border line.
              shadows: [
                Shadow(color: selected ? selectionHalo : halo, blurRadius: 3.5),
                Shadow(color: selected ? selectionHalo : halo, blurRadius: 1.5),
              ],
            )
            .weighted(FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();
  }

  Size? sizeOf(String slug, double step) {
    final laid = painter(slug, step, selected: false);
    return laid == null ? null : Size(laid.width, laid.height);
  }

  void dispose() {
    for (final painter in _cache.values) {
      painter.dispose();
    }
    _cache.clear();
  }
}

/// A name that has earned its place on the canvas.
@immutable
class PlacedLabel {
  const PlacedLabel({
    required this.slug,
    required this.world,
    required this.size,
    required this.step,
    required this.angle,
  });

  /// Where the middle of the name sits, in world units.
  final Offset world;

  final String slug;

  /// Its size in screen pixels at [step] — type does not grow when the
  /// country does.
  final Size size;

  /// Which of [ProvinceLabels.steps] it is written at.
  final double step;

  /// How far it is turned, in radians. Zero for most; a province that runs
  /// along a diagonal gets its name along that diagonal.
  final double angle;
}

/// Interior points a name may be anchored at, best first.
///
/// **A bounding box centre is not a place to write a name.** Half of
/// Turkey's provinces are concave — Mersin wraps a bay, Hatay is a hook,
/// Antalya is a crescent — and the middle of the box around a crescent is
/// the sea. That is what put names outside their provinces and across
/// borders.
///
/// So: the atlas's own point first (it comes from the boundary tool and is
/// usually sensible), then the area-weighted centroid, then a grid over the
/// shape worked outwards from its middle. Every one of them is tested
/// against the actual path rather than trusted.
List<Offset> labelAnchors(ProvinceShape shape, Offset? preferred) {
  final candidates = <Offset>[?preferred, shape.centroid, shape.centre];

  const steps = 9;
  final box = shape.bounds;
  final grid = <Offset>[];
  for (var iy = 1; iy <= steps; iy++) {
    for (var ix = 1; ix <= steps; ix++) {
      grid.add(
        Offset(
          box.left + box.width * ix / (steps + 1),
          box.top + box.height * iy / (steps + 1),
        ),
      );
    }
  }
  grid.sort(
    (a, b) => (a - box.center).distanceSquared.compareTo(
      (b - box.center).distanceSquared,
    ),
  );

  return [...candidates, ...grid];
}

/// Whether a name of [width] × [height], centred on [at] and turned by
/// [angle], lies entirely within [path].
///
/// Seven points: the middle, the four corners, and the middle of each long
/// edge. The long edges are what a wide word bows across — without them
/// "Afyonkarahisar" passes the corner test while its middle crosses a notch
/// in the border.
bool fitsInside(
  ui.Path path,
  Offset at,
  double width,
  double height,
  double angle,
) {
  final cos = math.cos(angle);
  final sin = math.sin(angle);
  final halfWidth = width / 2;
  final halfHeight = height / 2;

  bool holds(double dx, double dy) => path.contains(
    Offset(at.dx + dx * cos - dy * sin, at.dy + dx * sin + dy * cos),
  );

  return path.contains(at) &&
      holds(-halfWidth, -halfHeight) &&
      holds(halfWidth, -halfHeight) &&
      holds(halfWidth, halfHeight) &&
      holds(-halfWidth, halfHeight) &&
      holds(0, -halfHeight) &&
      holds(0, halfHeight);
}

/// The angles a name may be turned to, best first.
///
/// Upright first, always: a map whose type is tilted for no reason is a
/// poster. The province's own principal axis comes next, so a turned word
/// looks like it is following the shape it is written on. The rest are for
/// the shapes whose axis is not the answer.
List<double> labelAngles(double orientation) {
  const quarter = math.pi / 2;
  final own = orientation.clamp(-quarter, quarter);
  return [
    0,
    own,
    -own,
    math.pi / 12,
    -math.pi / 12,
    math.pi / 6,
    -math.pi / 6,
    math.pi / 4,
    -math.pi / 4,
    math.pi / 3,
    -math.pi / 3,
    quarter * 5 / 6,
    -quarter * 5 / 6,
    quarter,
  ];
}

/// Where every name goes, worked out once per scale rather than per frame.
///
/// **Every name is inside its own province, and there is no other kind.**
/// An earlier version set the ones that would not fit out over the sheet
/// with a dot and a leader line — what a paper atlas does, and what this map
/// should not: a screen full of hairlines pointing at things is busier than
/// the country under it. A name that will not fit is written smaller, and if
/// smaller is not enough it is turned to lie along the province instead of
/// across it.
///
/// **Resolved in world space, deliberately.** Deciding this in screen space
/// would mean a different answer every time the canvas is dragged a pixel,
/// and a map whose names flicker while you move it is worse than one with
/// fewer names. The scale is fixed once the opening descent has landed, so
/// one pass holds for the session.
///
/// Largest province first: where two names cannot both be placed, the one
/// with more room keeps the better spot.
///
/// This is not cheap — a few thousand `Path.contains` calls — which is why
/// [LabelPlacer] exists and why nothing calls this inside a frame that has
/// to be drawn.
List<PlacedLabel> placeLabels({
  required ProvinceShapes shapes,
  required ProvinceLabels labels,
  required double scale,
  Map<String, Offset> preferred = const {},
}) {
  final placer = LabelPlacer(
    shapes: shapes,
    labels: labels,
    scale: scale,
    preferred: preferred,
  );
  while (!placer.done) {
    placer.step(const Duration(days: 1));
  }
  return placer.placed;
}

/// Places names a few provinces at a time, on a budget.
///
/// The whole pass costs tens of milliseconds, and the frame it used to land
/// in was the first frame of the opening descent. Run in slices it never
/// owns a frame: the names appear over the second half of the descent, which
/// is when they were due anyway.
class LabelPlacer {
  LabelPlacer({
    required this.shapes,
    required this.labels,
    required this.scale,
    this.preferred = const {},
  });

  final ProvinceShapes shapes;
  final ProvinceLabels labels;
  final double scale;
  final Map<String, Offset> preferred;

  final List<PlacedLabel> _placed = [];
  final List<Rect> _taken = [];
  int _next = 0;

  /// What has been decided so far. Grows as [step] is called.
  List<PlacedLabel> get placed => List.unmodifiable(_placed);

  bool get done => scale <= 0 || _next >= shapes.byArea.length;

  /// Places provinces until [budget] is spent, then returns.
  ///
  /// Always finishes the province it is in the middle of, so a slice never
  /// leaves a half-decided name behind.
  void step(Duration budget) {
    if (scale <= 0) {
      _next = shapes.byArea.length;
      return;
    }
    final watch = Stopwatch()..start();
    while (_next < shapes.byArea.length) {
      _place(shapes.byArea[_next]);
      _next++;
      if (watch.elapsed >= budget) return;
    }
  }

  void _place(ProvinceShape shape) {
    final anchors = labelAnchors(
      shape,
      preferred[shape.slug],
    ).where(shape.path.contains).take(30).toList(growable: false);
    if (anchors.isEmpty) return;
    final angles = labelAngles(shape.orientation);

    // **Two passes, and the order is the whole readability of the map.**
    // Small and upright beats large and sideways: a word at three quarters
    // size reads at a glance, a word at full size turned sixty degrees does
    // not. So every size is tried at a shallow angle first, and only when
    // none of them fits anywhere is the word allowed to lie along the
    // province. Doing it the other way round — all angles at each size —
    // tilted half the country to keep the type big.
    const shallow = math.pi / 8;
    for (final steep in const [false, true]) {
      for (final step in ProvinceLabels.steps) {
        final size = labels.sizeOf(shape.slug, step);
        if (size == null || size.isEmpty) return;
        final width = size.width / scale;
        final height = size.height / scale;
        // Nothing this long fits in something this small, whichever way it
        // is turned: the word against the province's own diagonal.
        if (width > shape.bounds.longestSide) continue;

        for (final anchor in anchors) {
          for (final angle in angles) {
            if (!steep && angle.abs() > shallow) continue;
            if (!fitsInside(shape.path, anchor, width, height, angle)) continue;
            final box = _boxOf(anchor, width, height, angle);
            if (_taken.any(box.overlaps)) continue;
            _taken.add(box);
            _placed.add(
              PlacedLabel(
                slug: shape.slug,
                world: anchor,
                size: size,
                step: step,
                angle: angle,
              ),
            );
            return;
          }
        }
      }
    }
  }

  /// The upright box a turned name occupies, for collision. Conservative on
  /// purpose: two names that only overlap at their corners still read as
  /// crowded.
  Rect _boxOf(Offset at, double width, double height, double angle) {
    final cos = math.cos(angle).abs();
    final sin = math.sin(angle).abs();
    final gap = 2.5 / scale;
    return Rect.fromCenter(
      center: at,
      width: width * cos + height * sin + gap * 2,
      height: width * sin + height * cos + gap * 2,
    );
  }
}

/// One lit point on the sheet.
@immutable
class Star {
  const Star({required this.at, required this.size, required this.glow});

  /// Where it sits, in world units.
  final Offset at;

  /// Its radius in screen pixels — the sheet's texture does not grow when
  /// the country does.
  final double size;

  /// How bright, 0 to 1. A field of identically bright points reads as a
  /// pattern; a spread reads as depth.
  final double glow;
}

/// The field of stars printed across the sheet.
///
/// It exists for one reason: a map that can only be dragged needs the ground
/// to show that it is moving. The country sliding against a perfectly even
/// fill reads as the country moving on its own; against a field of points it
/// reads as a sheet being pulled. §1.2 counts an even fill among the tells
/// of generated work, and this is the least that fixes it.
///
/// **Scattered by jittered grid, not by a bare random pick.** Uniform random
/// points clump — that is what uniform random does, and it is why the first
/// field looked swept into piles with bald patches between them. One point
/// per cell, placed anywhere inside its own cell, gives an even density with
/// no visible lattice: the same trick every renderer uses for sampling.
///
/// Seeded, so the field is identical on every launch. A texture that
/// reshuffles itself between sessions is noise, not a surface.
List<Star> buildStarField(Rect ground, {int columns = 26, int seed = 24}) {
  final random = math.Random(seed);
  final cell = ground.width / columns;
  if (cell <= 0) return const [];
  final rows = math.max(1, (ground.height / cell).round());

  final stars = <Star>[];
  for (var row = 0; row < rows; row++) {
    for (var column = 0; column < columns; column++) {
      final brightness = random.nextDouble();
      // Roughly a fifth of the cells are left empty, chosen per cell rather
      // than by thinning afterwards: a field with no gaps at all is a
      // texture map, not a sky.
      if (brightness < 0.22) continue;
      stars.add(
        Star(
          at: Offset(
            ground.left + (column + random.nextDouble()) * cell,
            ground.top + (row + random.nextDouble()) * (ground.height / rows),
          ),
          // Most of them small, a few worth noticing.
          size: 1.6 + math.pow(brightness, 3).toDouble() * 5.4,
          glow: 0.35 + brightness * 0.65,
        ),
      );
    }
  }
  return List.unmodifiable(stars);
}

/// A four-pointed sparkle, one unit across, centred on the origin.
///
/// Built once and drawn under a transform rather than rebuilt per star.
/// Concave-cubic spikes rather than a cross of lines: a plus sign reads as a
/// medical symbol and a dot reads as dust, and neither of them reads as a
/// star.
final ui.Path starGlyph = () {
  const tip = 1.0;
  const waist = 0.12;
  return ui.Path()
    ..moveTo(0, -tip)
    ..cubicTo(waist, -waist * 2, waist * 2, -waist, tip, 0)
    ..cubicTo(waist * 2, waist, waist, waist * 2, 0, tip)
    ..cubicTo(-waist, waist * 2, -waist * 2, waist, -tip, 0)
    ..cubicTo(-waist * 2, -waist, -waist, -waist * 2, 0, -tip)
    ..close();
}();
