import 'package:citymate/features/city/data/city_mask.dart' show featureForSlug;
import 'package:citymate/features/city/data/detailed_province_geometry.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/geo_fixtures.dart';
import '../../support/geojson_geometry.dart';

/// The geometry a city screen actually cuts its mask from — CLAUDE.md §2's
/// edge, looked at from a city's distance. `provinces.geojson` (behind
/// `loadProvinceAtlas`) simplifies every province hard for the all-81
/// picker; these tests hold the promise that the city screen never draws
/// that coarse copy for its own boundary, and that a bundled per-province
/// file really is loaded rather than assumed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadGeoFixtures);

  test('detailedProvinceAsset points at the per-slug bundle path', () {
    expect(
      detailedProvinceAsset('mersin'),
      'assets/geo/cities/mersin.geojson',
    );
  });

  test('loads a real, valid geometry for a province', () async {
    final geometry = await loadDetailedProvinceGeometry(rootBundle, 'mersin');
    expect(geometry['type'], anyOf('Polygon', 'MultiPolygon'));
    expect(vertexCount(geometry), greaterThan(0));
  });

  test(
    'is drawn at a meaningfully finer resolution than the same province '
    'in the country atlas — for a small, a coastal and an island-heavy '
    'province alike',
    () async {
      // `* 3` mirrors geo_assets_test.dart's version of this same check,
      // which runs across all 81 provinces: the measured margin there
      // ranges from 4.71x (Konya, the lowest) to 288x (İstanbul, the
      // highest), so `* 3` sits comfortably below that floor for this
      // three-slug sample too.
      for (final slug in ['aksaray', 'mersin', 'istanbul']) {
        final detailed = await loadDetailedProvinceGeometry(rootBundle, slug);
        final coarse =
            featureForSlug(testProvinceAtlas.geoJson, slug)!['geometry']
                as Map<String, dynamic>;
        final detailedPoints = vertexCount(detailed);
        final coarsePoints = vertexCount(coarse);
        expect(
          detailedPoints,
          greaterThan(coarsePoints * 3),
          reason:
              '$slug detailed ($detailedPoints pts) is not meaningfully '
              'finer than the coarse atlas copy ($coarsePoints pts) — is '
              'the loader accidentally reading the simplified file?',
        );
      }
    },
  );

  test('fails rather than silently returning nothing for an unknown slug', () async {
    await expectLater(
      loadDetailedProvinceGeometry(rootBundle, 'atlantis'),
      throwsA(anything),
    );
  });

  group('detailedProvinceGeometryProvider', () {
    test('loads the same geometry the plain function does, by slug', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final fromProvider = await container.read(
        detailedProvinceGeometryProvider('mersin').future,
      );
      final fromFunction = await loadDetailedProvinceGeometry(
        rootBundle,
        'mersin',
      );

      expect(fromProvider, fromFunction);
    });

    test(
      "is autoDispose — releases a slug's cached geometry once nothing is "
      'watching it any more',
      () async {
        // A session that visits several cities must not accumulate every
        // one of them: this provider is a *family*, so — unlike
        // provinceAtlasProvider, which caches exactly one ~310KB document
        // for the whole app — every distinct slug visited gets its own
        // cache entry, and İstanbul alone decodes to several times its
        // 1.48MB source JSON (CLAUDE.md §1.9). A city screen is the only
        // watcher for a given slug and is pushed/popped by GoRouter, so
        // once it is popped and nothing else references the slug, the
        // cached geometry should be released rather than retained for the
        // app's lifetime.
        final container = ProviderContainer();
        addTearDown(container.dispose);

        final cityScreenWatch = container.listen(
          detailedProvinceGeometryProvider('mersin'),
          (previous, next) {},
        );
        await container.read(
          detailedProvinceGeometryProvider('mersin').future,
        );
        expect(
          container.exists(detailedProvinceGeometryProvider('mersin')),
          isTrue,
        );

        // Leaving the city screen drops the only listener for this slug.
        cityScreenWatch.close();
        await container.pump();

        expect(
          container.exists(detailedProvinceGeometryProvider('mersin')),
          isFalse,
          reason:
              'detailedProvinceGeometryProvider must be autoDispose: '
              'without it, every province a session visits stays decoded '
              "in memory for the app's lifetime instead of being released "
              'once the city screen watching it is popped',
        );
      },
    );
  });
}
