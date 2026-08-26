import 'package:citymate/features/city/data/province_outline.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:flutter/services.dart';

/// The bundled geography, loaded once and handed to widget tests ready-made.
///
/// A `testWidgets` body runs inside a fake-async zone, and real file I/O
/// never completes in one — so a `FutureProvider` that reads an asset stays
/// on `loading` through every `pumpAndSettle`, and the screen under test is
/// a blank box that fails every finder with no error to explain it. That
/// cost an hour once; hence this file.
///
/// Loading happens in `setUpAll`, which is outside the zone, and the
/// providers are then overridden with values that are already there.
late ProvinceAtlas testProvinceAtlas;
late String testBasemapSkeleton;

/// Every province's geometry, parsed on the way in.
///
/// The picker draws these itself now, so a test without them is a test of a
/// blank sheet. Parsed here rather than through [provinceOutlinesProvider],
/// which hands the work to an isolate — and an isolate never reports back
/// inside a `testWidgets` fake-async zone.
late Map<String, ProvinceOutline> testProvinceOutlines;

/// Call from `setUpAll`.
Future<void> loadGeoFixtures() async {
  testProvinceAtlas = await loadProvinceAtlas(rootBundle);
  testBasemapSkeleton = await rootBundle.loadString(
    'assets/map/openfreemap_base.json',
  );
  testProvinceOutlines = parseProvinceOutlines(testProvinceAtlas.geoJson);
}

/// Overrides that hand a widget test the real assets without any awaiting.
///
/// Both providers accept a synchronous return, which lands them on
/// `AsyncData` in the first frame rather than after a future nobody can
/// wait for.
// Type left to inference: Riverpod has renamed the override type across
// major versions, and naming it here would pin this file to one of them.
// Lazily built, so it is created after `loadGeoFixtures` has run.
// ignore: specify_nonobvious_property_types
final geoOverrides = [
  provinceAtlasProvider.overrideWith((ref) => testProvinceAtlas),
  provinceOutlinesProvider.overrideWith((ref) => testProvinceOutlines),
  basemapSkeletonProvider.overrideWith((ref) => testBasemapSkeleton),
];
