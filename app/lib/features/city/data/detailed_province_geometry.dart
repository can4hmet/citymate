import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where one province's own, unsimplified boundary lives in the bundle.
///
/// A different file, and a different resolution, for every province — see
/// `tools/geo/build_boundaries.py`'s `build_cities`. `provinces.geojson`
/// (behind `loadProvinceAtlas` in `province_repository.dart`) simplifies
/// every province hard, together, for the country-scale picker; this file
/// keeps the source's own coordinates, because it is the mask a city
/// screen cuts the world along (CLAUDE.md §2) — the one edge in the app
/// looked at from a city's distance rather than a country's.
String detailedProvinceAsset(String slug) => 'assets/geo/cities/$slug.geojson';

/// Reads one province's detailed geometry out of its own bundled file.
///
/// Takes the bundle rather than reaching for `rootBundle`, for the same
/// reason `loadProvinceAtlas` does: a test can hand it one, and this stays
/// a plain function, testable without a container.
///
/// **Parses off the main thread.** A city screen calls this once, on
/// arrival, while the map is already mid-transition — the worst possible
/// frame to spend synchronous JSON-decoding on. Most of these 81 files are
/// small, but the largest (Istanbul, for its Bosphorus coastline and its
/// island cluster) is well over a megabyte of JSON, so the parse is handed
/// to an isolate the same way `parseProvinceOutlines` is (see
/// `province_outline.dart`), rather than only when a file happens to be
/// big enough to notice.
Future<Map<String, dynamic>> loadDetailedProvinceGeometry(
  AssetBundle bundle,
  String slug,
) async {
  final document = await bundle.loadString(detailedProvinceAsset(slug));
  return compute(_geometryFromDocument, document);
}

/// Pulls the one feature's geometry out of a city's FeatureCollection.
///
/// Top-level, not a closure: [compute] hands this to a fresh isolate, which
/// cannot see anything captured from the caller's scope.
Map<String, dynamic> _geometryFromDocument(String document) {
  final decoded = jsonDecode(document) as Map<String, dynamic>;
  final features = decoded['features']! as List<dynamic>;
  final feature = features.first as Map<String, dynamic>;
  return feature['geometry']! as Map<String, dynamic>;
}

/// One province's detailed geometry, loaded once per slug and kept for as
/// long as a city screen is actually watching that slug.
///
/// `autoDispose`, unlike `provinceAtlasProvider` — and deliberately so.
/// `provinceAtlasProvider` caches exactly one ~310KB document for the whole
/// app session, so keeping it alive forever costs nothing. This provider is
/// a *family*: every distinct province slug a session visits gets its own
/// cache entry, with no shared budget across them, and the source JSON
/// alone runs well over a megabyte for the largest provinces — several
/// times that once decoded into Dart objects. Without `autoDispose`, a
/// session that browses a handful of cities would retain every one of
/// their decoded geometries for the app's lifetime (CLAUDE.md §1.9). A
/// city screen (`_CityCanvasState` in `city_screen.dart`) is the only
/// place that watches this provider for a given slug, and GoRouter mounts
/// one city screen at a time, so `autoDispose` releases a province's
/// cached geometry as soon as its screen is popped and nothing else
/// references the slug — no manual cache management required.
// Type left to inference, matching `fake_map_surface.dart`'s own family
// override: Riverpod has renamed its generated family types across major
// versions, and naming one here would pin this file to whichever version
// is current for no benefit.
// ignore: specify_nonobvious_property_types
final detailedProvinceGeometryProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>((ref, slug) {
      return loadDetailedProvinceGeometry(rootBundle, slug);
    });
