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
/// Drawn here instead: one [TextPainter] per province, laid out once per
/// theme, painted straight onto the canvas in the same frame as the shape
/// under it. No rasterising, no image registry, no culling but ours.
class ProvinceLabels {
  ProvinceLabels._(this._ink, this._onSelection);

  /// Lays out every name twice — in the map's ink, and in the colour that
  /// survives the brand fill a selected province is painted with.
  ///
  /// The second set is not a nicety. The selected province turns brand blue;
  /// its own name, still in map ink, disappears into it — which is exactly
  /// what "the name and the colour run together" describes.
  factory ProvinceLabels.of({
    required List<Province> provinces,
    required Color ink,
    required Color halo,
    required Color selectionInk,
    required Color selectionHalo,
    required TextScaler textScaler,
  }) {
    TextPainter paint(String name, Color colour, Color glow) => TextPainter(
      text: TextSpan(
        text: name,
        style: AppTextStyles.labelSmall
            .copyWith(
              fontSize: 11,
              letterSpacing: 0.25,
              color: colour,
              height: 1,
              // A soft halo rather than a hard outline: on a canvas the
              // name has to survive whatever tone lands under it, and a
              // stroke makes small type look bolder than it is. Two passes
              // because one is not opaque enough over a border line.
              shadows: [
                Shadow(color: glow, blurRadius: 3.5),
                Shadow(color: glow, blurRadius: 1.5),
              ],
            )
            .weighted(FontWeight.w700),
      ),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
      maxLines: 1,
    )..layout();

    return ProvinceLabels._(
      {
        for (final province in provinces)
          province.slug: paint(province.name, ink, halo),
      },
      {
        for (final province in provinces)
          province.slug: paint(province.name, selectionInk, selectionHalo),
      },
    );
  }

  final Map<String, TextPainter> _ink;
  final Map<String, TextPainter> _onSelection;

  TextPainter? painter(String slug, {required bool selected}) =>
      selected ? _onSelection[slug] : _ink[slug];

  Size? sizeOf(String slug) {
    final painter = _ink[slug];
    return painter == null ? null : Size(painter.width, painter.height);
  }

  void dispose() {
    for (final painter in _ink.values) {
      painter.dispose();
    }
    for (final painter in _onSelection.values) {
      painter.dispose();
    }
  }
}

/// A name that has earned its place on the canvas.
@immutable
class PlacedLabel {
  const PlacedLabel({
    required this.slug,
    required this.world,
    required this.size,
    this.leader,
  });

  /// Where the middle of the name sits, in world units.
  final Offset world;

  final String slug;

  /// Its size in screen pixels — type does not grow when the country does.
  final Size size;

  /// The point the name belongs to, when it could not be written inside its
  /// own province and had to be set beside it. Null means the name is
  /// standing on its own province and needs nothing to say so.
  ///
  /// This is how the small provinces get their names back. Yalova is three
  /// millimetres across at this scale and "Yalova" is nine; a rule that only
  /// writes a name where the name fits leaves a third of the country
  /// unlabelled, which is what "bazı illerde hiç isim yok" was.
  final Offset? leader;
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
/// usually sensible), then the area-weighted centroid, then a coarse grid
/// over the shape. Every one of them is tested against the actual path
/// rather than trusted.
List<Offset> labelAnchors(ProvinceShape shape, Offset? preferred) {
  final candidates = <Offset>[?preferred, shape.centroid, shape.centre];

  // A grid, from the middle outwards, so a name lands as near the middle of
  // its province as the shape allows rather than in whichever corner the
  // scan reached first.
  const steps = 5;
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

/// Whether a name written centred on [at] lies entirely within [path].
///
/// Five points rather than the whole rectangle: the four corners and the
/// middle. A name whose corners are all inside a province is inside it for
/// every purpose a reader has, and testing the outline properly would mean
/// a polygon intersection per province per candidate.
bool _fitsInside(ui.Path path, Offset at, double width, double height) {
  final box = Rect.fromCenter(center: at, width: width, height: height);
  return path.contains(at) &&
      path.contains(box.topLeft) &&
      path.contains(box.topRight) &&
      path.contains(box.bottomLeft) &&
      path.contains(box.bottomRight);
}

/// Decides where every name goes, once per scale rather than once per frame.
///
/// **Resolved in world space, deliberately.** Deciding this in screen space
/// would mean a different answer every time the canvas is dragged a pixel,
/// and a map whose names flicker on and off while you move it is worse than
/// one with fewer names. The scale is fixed once the opening descent has
/// landed, so a single pass holds for the whole session.
///
/// Largest province first: where two names cannot both be placed, the one
/// with more room keeps the better spot.
///
/// Two ways a name can land:
///
/// * **Inside its province**, centred on the best interior anchor that will
///   hold the whole word (see [labelAnchors]).
/// * **Beside it**, with a dot on the province and the name set clear of it,
///   for the provinces that are smaller than their own names. Without this
///   half of Marmara and the whole south-east are anonymous.
List<PlacedLabel> placeLabels({
  required ProvinceShapes shapes,
  required ProvinceLabels labels,
  required double scale,
  Map<String, Offset> preferred = const {},
  double gap = 3,
}) {
  if (scale <= 0) return const [];
  final placed = <PlacedLabel>[];
  final taken = <Rect>[];

  final padding = gap / scale;
  Rect boxAt(Offset at, Size size) => Rect.fromCenter(
    center: at,
    width: size.width / scale + padding * 2,
    height: size.height / scale + padding * 2,
  );
  bool free(Rect box) => !taken.any(box.overlaps);

  for (final shape in shapes.byArea) {
    final size = labels.sizeOf(shape.slug);
    if (size == null || size.isEmpty) continue;
    final width = size.width / scale;
    final height = size.height / scale;
    final anchors = labelAnchors(shape, preferred[shape.slug]);

    // Inside the province, if the province will hold it. The whole word
    // first; then the middle four fifths of it, because a name whose last
    // letter crosses a border still reads as belonging to the province it
    // is standing in, and demanding the full rectangle leaves two thirds of
    // the country calling out to itself.
    var done = false;
    for (final tolerance in const [1.0, 0.78]) {
      for (final anchor in anchors) {
        if (!_fitsInside(
          shape.path,
          anchor,
          width * tolerance,
          height * tolerance,
        )) {
          continue;
        }
        final box = boxAt(anchor, size);
        if (!free(box)) continue;
        taken.add(box);
        placed.add(PlacedLabel(slug: shape.slug, world: anchor, size: size));
        done = true;
        break;
      }
      if (done) break;
    }
    if (done) continue;

    // Beside it, then. The dot goes on the first anchor that is actually in
    // the province; the name goes wherever there is room next to it.
    Offset? dot;
    for (final anchor in anchors) {
      if (shape.path.contains(anchor)) {
        dot = anchor;
        break;
      }
    }
    dot ??= shape.centre;

    final reach = math.max(shape.bounds.width, shape.bounds.height) / 2;
    for (final step in const [0.55, 0.95, 1.45]) {
      final out = reach + width / 2 * 0.55 + step * height * 2;
      // East first, then west, then the two verticals: Turkey is drawn wide,
      // so there is nearly always more room sideways than above.
      final tries = <Offset>[
        dot + Offset(out, 0),
        dot + Offset(-out, 0),
        dot + Offset(0, -out),
        dot + Offset(0, out),
      ];
      for (final at in tries) {
        final box = boxAt(at, size);
        if (!free(box)) continue;
        taken.add(box);
        placed.add(
          PlacedLabel(slug: shape.slug, world: at, size: size, leader: dot),
        );
        done = true;
        break;
      }
      if (done) break;
    }
  }

  return List.unmodifiable(placed);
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
/// **Scattered by jittered grid, not by a bare random pick.** Uniform
/// random points clump — that is what uniform random does, and it is why the
/// first version looked like the stars had been swept into piles with bald
/// patches between them. One point per cell, placed anywhere inside its own
/// cell, gives an even density with no visible lattice: the same trick every
/// renderer uses for sampling.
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
