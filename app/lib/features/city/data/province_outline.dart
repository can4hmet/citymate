import 'dart:convert';

import 'package:citymate/features/city/data/province_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One province's shape, in degrees, ready to be drawn small.
///
/// The map already draws these shapes from the same file; this is the other
/// place they are needed — the card that opens on a tap shows the province's
/// own silhouette beside its name. Two reasons that is worth the parse:
/// a shape confirms *which* of eighty-one small polygons the tap landed on
/// far faster than a name does, and it is the one graphic on this screen
/// that could not have come from anywhere else.
@immutable
class ProvinceOutline {
  const ProvinceOutline({required this.rings, required this.bounds});

  /// The polygon, or polygons: an island province is several rings and they
  /// are all drawn. Points are `Offset(longitude, latitude)` — degrees, not
  /// pixels; whoever draws them decides the scale.
  final List<List<Offset>> rings;

  /// The box the rings occupy, in the same degrees.
  final Rect bounds;
}

/// Reads every province's geometry out of the atlas document.
///
/// Kept as a plain function so it can run in an isolate (see
/// [provinceOutlinesProvider]) and be tested without one. Holes are dropped:
/// a ring inside a ring is invisible at 60 pixels across, and keeping them
/// would mean carrying a fill rule through to the painter for nothing.
Map<String, ProvinceOutline> parseProvinceOutlines(String geoJson) {
  final document = jsonDecode(geoJson) as Map<String, dynamic>;
  final features = (document['features']! as List<dynamic>)
      .cast<Map<String, dynamic>>();

  final outlines = <String, ProvinceOutline>{};
  for (final feature in features) {
    final properties = feature['properties'];
    final geometry = feature['geometry'];
    if (properties is! Map<String, dynamic> ||
        geometry is! Map<String, dynamic>) {
      continue;
    }
    final slug = properties['slug'];
    if (slug is! String) continue;

    final rings = <List<Offset>>[];
    switch (geometry['type']) {
      case 'Polygon':
        _addPolygon(rings, geometry['coordinates']! as List<dynamic>);
      case 'MultiPolygon':
        for (final polygon in geometry['coordinates']! as List<dynamic>) {
          _addPolygon(rings, polygon as List<dynamic>);
        }
    }
    if (rings.isEmpty) continue;

    outlines[slug] = ProvinceOutline(
      rings: List.unmodifiable(rings),
      bounds: _boundsOf(rings),
    );
  }
  return outlines;
}

/// Takes a polygon's outer ring and ignores its holes.
void _addPolygon(List<List<Offset>> into, List<dynamic> polygon) {
  if (polygon.isEmpty) return;
  final outer = (polygon.first as List<dynamic>)
      .map(
        (point) => Offset(
          ((point as List<dynamic>)[0]! as num).toDouble(),
          (point[1]! as num).toDouble(),
        ),
      )
      .toList(growable: false);
  if (outer.length > 2) into.add(outer);
}

Rect _boundsOf(List<List<Offset>> rings) {
  var left = double.infinity;
  var top = double.infinity;
  var right = -double.infinity;
  var bottom = -double.infinity;
  for (final ring in rings) {
    for (final point in ring) {
      if (point.dx < left) left = point.dx;
      if (point.dx > right) right = point.dx;
      if (point.dy < top) top = point.dy;
      if (point.dy > bottom) bottom = point.dy;
    }
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

/// Every province's shape, parsed once, off the main thread.
///
/// **In an isolate, and not because the file is large.** It is 310 KB, which
/// parses in a few tens of milliseconds on a good phone and rather more on
/// the entry-level Android §1.9 names as the floor — and the moment it would
/// otherwise run is the frame in which somebody has just tapped a province,
/// which is the single worst frame in this screen to spend anything in. It
/// is watched from the screen's build so the work starts while the map is
/// still being looked at, and the card simply omits the silhouette in the
/// unlikely case that a tap beats it.
final provinceOutlinesProvider = FutureProvider<Map<String, ProvinceOutline>>((
  ref,
) async {
  final atlas = await ref.watch(provinceAtlasProvider.future);
  return compute(parseProvinceOutlines, atlas.geoJson);
});
