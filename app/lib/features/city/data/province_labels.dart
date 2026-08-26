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

  /// The size a name is written at when its province has room for it.
  ///
  /// **Taken from a reference map, not chosen here.** The professional map
  /// this was measured against sets ninety per cent of the country at one
  /// size and drops two small steps for the nine tightest provinces —
  /// Kocaeli, Kahramanmaraş, Nevşehir, Kilis and Osmaniye a step down,
  /// Sakarya, Zonguldak, Kırıkkale and Batman two. Nothing on it is smaller
  /// than that. See [steps].
  static const double baseSize = 11.5;

  /// The sizes a name may be written at, largest first.
  ///
  /// Three, and the ratios are the reference map's own: 13, 12 and 11 points
  /// on a map of that width. An earlier version had seven steps down to half
  /// size, which is how a name ends up technically present and unreadable —
  /// §1.6 does not count that as a label, and no real map does it either.
  static const List<double> steps = [1, 0.92, 0.85];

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
              letterSpacing: 0,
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
  });

  /// Where the middle of the name sits, in world units.
  final Offset world;

  final String slug;

  /// Its size in screen pixels at [step] — type does not grow when the
  /// country does.
  final Size size;

  /// Which of [ProvinceLabels.steps] it is written at.
  final double step;
}

/// Where a name may be anchored, best first.
///
/// **The centroid leads, because that is what the reference map does.**
/// Measured against a professional map of the same country, the cartographer's
/// own anchors sit a mean of 11 km from the polygon centroid, 15 km from the
/// middle of the bounding box and 17 km from the pole of inaccessibility.
/// The centroid wins, and it is not close enough to the others to be an
/// accident.
///
/// The rest of the list is a small nudge outwards from there, for the
/// provinces whose centroid is in the sea — Mersin wraps a bay, Hatay is a
/// hook — or whose name will not seat there without landing on a neighbour's.
/// Ordered by distance from the centroid, so a nudged name is nudged as
/// little as the shape allows.
List<Offset> labelAnchors(ProvinceShape shape, Offset? preferred) {
  const steps = 7;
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
    (a, b) => (a - shape.centroid).distanceSquared.compareTo(
      (b - shape.centroid).distanceSquared,
    ),
  );

  return [shape.centroid, ?preferred, ...grid];
}

/// Whether a name of [width] × [height] centred on [at] sits on [path].
///
/// **Not "is every pixel of it inside".** The reference map does not manage
/// that either: of its eighty-one names, seventy-three are wholly within
/// their province, seven have an end crossing the border — Bilecik,
/// Gümüşhane, Kilis, Kırıkkale, Kocaeli, Osmaniye, Zonguldak — and it reads
/// perfectly, because each of those names is unmistakably *centred on* the
/// shape it belongs to. Demanding the whole rectangle is what forced the
/// previous version to shrink names to half size and turn them sideways,
/// which is worse on both counts.
///
/// So what is required is the middle of the word: the anchor, the full
/// height above and below it, and [reach] of its length either side of
/// centre. The last letter of Kahramanmaraş may cross into Adıyaman, exactly
/// as it does on the reference.
///
/// [reach] is relaxed for the handful of provinces narrower than their own
/// name — the same handful the reference map writes small and lets spill.
bool seatsOn(
  ui.Path path,
  Offset at,
  double width,
  double height, {
  double reach = 0.3,
}) {
  final halfHeight = height / 2;
  final span = width * reach;

  bool holds(double dx, double dy) =>
      path.contains(Offset(at.dx + dx, at.dy + dy));

  return path.contains(at) &&
      holds(0, -halfHeight) &&
      holds(0, halfHeight) &&
      holds(-span, -halfHeight) &&
      holds(-span, halfHeight) &&
      holds(span, -halfHeight) &&
      holds(span, halfHeight);
}

/// Where every name goes, worked out once per scale rather than per frame.
///
/// **The rules here are measured off a reference map, not invented.** The
/// map is `Turkey, administrative divisions` by TUBS on Wikimedia Commons
/// (CC BY-SA 3.0), and what it does is: write every name horizontally,
/// centre it on the province's centroid, use one type size for ninety per
/// cent of the country with two small steps down for the tightest few, and
/// let a long name's ends cross the border rather than shrink or turn it.
/// Nothing from that file is shipped — only the shape of the decision. See
/// `docs/veri-kaynaklari.md`.
///
/// The version this replaced turned forty names and shrank some of them to
/// half size, chasing a rule — every letter inside every border — that no
/// map of this country actually follows.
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
    ).where(shape.path.contains).take(14).toList(growable: false);
    if (anchors.isEmpty) return;

    // 1. The ordinary case, and nearly the whole country: the largest size
    //    that seats properly on the province, at the anchor closest to its
    //    centroid.
    for (final step in ProvinceLabels.steps) {
      if (_trySeat(shape, anchors, step, 0.3)) return;
    }

    // 2. A province narrower than its own name. The reference map writes
    //    these small and lets them spill — Kırıkkale, Sakarya, Zonguldak,
    //    Batman — so ask for less and less of the word to be on the shape
    //    rather than shrinking past what can be read.
    final smallest = ProvinceLabels.steps.last;
    for (final reach in const [0.18, 0.0]) {
      if (_trySeat(shape, anchors, smallest, reach)) return;
    }

    // 3. Never leave a province unnamed. The reference has none, the list
    //    view is not a substitute for the map saying what you are looking
    //    at, and §1.6 has no room for a shape that says nothing.
    final size = labels.sizeOf(shape.slug, smallest);
    if (size == null || size.isEmpty) return;
    final box = _boxOf(anchors.first, size.width / scale, size.height / scale);
    _seat(shape, anchors.first, size, smallest, box);
  }

  bool _trySeat(
    ProvinceShape shape,
    List<Offset> anchors,
    double step,
    double reach,
  ) {
    final size = labels.sizeOf(shape.slug, step);
    if (size == null || size.isEmpty) return false;
    final width = size.width / scale;
    final height = size.height / scale;

    for (final anchor in anchors) {
      if (!seatsOn(shape.path, anchor, width, height, reach: reach)) continue;
      final box = _boxOf(anchor, width, height);
      if (_taken.any(box.overlaps)) continue;
      _seat(shape, anchor, size, step, box);
      return true;
    }
    return false;
  }

  void _seat(
    ProvinceShape shape,
    Offset anchor,
    Size size,
    double step,
    Rect box,
  ) {
    _taken.add(box);
    _placed.add(
      PlacedLabel(slug: shape.slug, world: anchor, size: size, step: step),
    );
  }

  /// The box a name occupies, for collision.
  ///
  /// The *whole* word, not the middle of it: two names may each overhang
  /// their own border, but they may never overhang into each other.
  Rect _boxOf(Offset at, double width, double height) {
    final gap = 2.5 / scale;
    return Rect.fromCenter(
      center: at,
      width: width + gap * 2,
      height: height + gap * 2,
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
