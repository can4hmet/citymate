import 'dart:math' as math;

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
              fontSize: 12,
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
  });

  /// Where its middle sits, in world units.
  final Offset world;

  final String slug;

  /// Its size in screen pixels — type does not grow when the country does.
  final Size size;
}

/// Decides which names are drawn, once per scale rather than once per frame.
///
/// **Resolved in world space, deliberately.** Deciding collisions in screen
/// space would mean a different answer every time the canvas is dragged a
/// pixel, and a map whose names flicker on and off while you move it is
/// worse than one with fewer names. The scale is fixed once the opening
/// zoom has landed, so a single pass holds for the whole session.
///
/// Largest province first: where two names cannot both fit, the one with
/// more room to be labelled in keeps it, and the small one is in the list
/// view — which is why §4 requires the list to be a full alternative rather
/// than a fallback.
///
/// [overhang] is how far a name may spill past its own province, as a
/// fraction of its width. Zero would silence half the country: "Osmaniye" is
/// wider than Osmaniye. A quarter lets a name lean on its neighbour without
/// leaving the shape it belongs to.
List<PlacedLabel> placeLabels({
  required ProvinceShapes shapes,
  required ProvinceLabels labels,
  required double scale,
  double overhang = 0.26,
  double gap = 3,
}) {
  if (scale <= 0) return const [];
  final placed = <PlacedLabel>[];
  final taken = <Rect>[];

  for (final shape in shapes.byArea) {
    final size = labels.sizeOf(shape.slug);
    if (size == null || size.isEmpty) continue;

    final width = size.width / scale;
    final height = size.height / scale;
    // Room in the shape itself, before anyone else is considered.
    if (shape.bounds.width < width * (1 - overhang)) continue;
    if (shape.bounds.height < height) continue;

    final box = Rect.fromCenter(
      center: shape.centre,
      width: width + gap * 2 / scale,
      height: height + gap * 2 / scale,
    );
    if (taken.any((other) => other.overlaps(box))) continue;

    taken.add(box);
    placed.add(PlacedLabel(slug: shape.slug, world: shape.centre, size: size));
  }

  return List.unmodifiable(placed);
}

/// The sparse field of lit points printed across the sheet.
///
/// It exists for one reason: a map that can only be dragged needs the ground
/// to show that it is moving. The country sliding against a perfectly even
/// fill reads as the country moving on its own; against a field of points it
/// reads as a sheet being pulled. §1.2 counts an even fill among the tells
/// of generated work, and this is the least that fixes it.
///
/// Generated from a fixed seed so the field is the same on every launch —
/// a texture that reshuffles itself between sessions is noise, not a
/// surface.
List<Offset> buildDustField(Rect ground, {int count = 240, int seed = 24}) {
  final random = math.Random(seed);
  return List<Offset>.generate(
    count,
    (_) => Offset(
      ground.left + random.nextDouble() * ground.width,
      ground.top + random.nextDouble() * ground.height,
    ),
    growable: false,
  );
}
