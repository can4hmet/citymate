import 'dart:convert';

import 'package:citymate/features/city/data/city_mask.dart';
import 'package:citymate/features/map/data/map_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/geo_fixtures.dart';

/// CLAUDE.md §2's signature made literal: outside the chosen city there is
/// no map, not a dimmed one. These hold the geometry that says so.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadGeoFixtures);

  const square = {
    'type': 'Polygon',
    'coordinates': [
      [
        [0.0, 0.0],
        [1.0, 0.0],
        [1.0, 1.0],
        [0.0, 1.0],
        [0.0, 0.0],
      ],
    ],
  };

  group('worldWithout', () {
    test('is the world with the city as a hole in it', () {
      final mask = worldWithout(square);
      final rings = mask['coordinates'] as List<dynamic>;
      expect(mask['type'], 'Polygon');
      expect(rings, hasLength(2), reason: 'one world, one hole');
      expect((rings.first as List<dynamic>).first, [-180, -85.05112878]);
      expect(rings[1], (square['coordinates']! as List<dynamic>).first);
    });

    test('cuts a hole for every island as well as the mainland', () {
      final mask = worldWithout(const {
        'type': 'MultiPolygon',
        'coordinates': [
          [
            [
              [0.0, 0.0],
              [1.0, 0.0],
              [1.0, 1.0],
              [0.0, 0.0],
            ],
          ],
          [
            [
              [5.0, 5.0],
              [6.0, 5.0],
              [6.0, 6.0],
              [5.0, 5.0],
            ],
          ],
        ],
      });
      expect(mask['coordinates'] as List<dynamic>, hasLength(3));
    });

    test("does not carry the city's own holes back into the mask", () {
      // A lake inside Mersin is inside Mersin. Punching it back through
      // would re-cover it with void, which is not what "outside the city"
      // means.
      final mask = worldWithout(const {
        'type': 'Polygon',
        'coordinates': [
          [
            [0.0, 0.0],
            [4.0, 0.0],
            [4.0, 4.0],
            [0.0, 0.0],
          ],
          [
            [1.0, 1.0],
            [2.0, 1.0],
            [2.0, 2.0],
            [1.0, 1.0],
          ],
        ],
      });
      expect(mask['coordinates'] as List<dynamic>, hasLength(2));
    });

    test('refuses a geometry it cannot cut', () {
      expect(
        () => worldWithout(
          const {'type': 'LineString', 'coordinates': <dynamic>[]},
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('cuts a real province, islands and all', () {
      final feature = featureForSlug(testProvinceAtlas.geoJson, 'mersin')!;
      final geometry = feature['geometry'] as Map<String, dynamic>;
      final mask = worldWithout(geometry);
      expect(
        (mask['coordinates'] as List<dynamic>).length,
        greaterThan(1),
        reason: 'Mersin left no hole',
      );
    });
  });

  group('featureForSlug', () {
    test('finds the province asked for', () {
      final feature = featureForSlug(testProvinceAtlas.geoJson, 'mersin')!;
      expect(
        (feature['properties'] as Map<String, dynamic>)['name'],
        'Mersin',
      );
    });

    test('answers null for a slug nobody has', () {
      expect(featureForSlug(testProvinceAtlas.geoJson, 'atlantis'), isNull);
    });
  });

  group('buildCityMapStyle', () {
    String build({MapTheme theme = MapTheme.defaultDark}) {
      final feature = featureForSlug(testProvinceAtlas.geoJson, 'mersin')!;
      return buildCityMapStyle(
        paintedBaseStyle: buildMapStyle(testBasemapSkeleton, theme.palette),
        palette: theme.palette,
        cityGeometry: feature['geometry'] as Map<String, dynamic>,
        voidColour: const Color(0xFF030711),
      );
    }

    test('puts the mask and the edge last, over everything else', () {
      final style = jsonDecode(build()) as Map<String, dynamic>;
      final ids = (style['layers'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .map((layer) => layer['id'])
          .toList();
      expect(ids[ids.length - 2], cityMaskLayerId);
      expect(ids.last, cityEdgeLayerId);
    });

    test("paints the outside in the app's own ground", () {
      final style = jsonDecode(build()) as Map<String, dynamic>;
      final mask = (style['layers'] as List<dynamic>)
          .cast<Map<String, dynamic>>()
          .firstWhere((layer) => layer['id'] == cityMaskLayerId);
      final paint = mask['paint']! as Map<String, dynamic>;
      expect(paint['fill-color'], '#030711');
      // Two antialiased edges a fraction of a pixel apart read as a glow.
      expect(paint['fill-antialias'], isFalse);
    });

    test('keeps the basemap it was given', () {
      final style = jsonDecode(build()) as Map<String, dynamic>;
      final sources = style['sources'] as Map<String, dynamic>;
      expect(sources.containsKey('openmaptiles'), isTrue);
      expect(sources.containsKey(cityMaskSourceId), isTrue);
      expect(sources.containsKey(cityEdgeSourceId), isTrue);
    });

    for (final theme in MapTheme.values) {
      test('${theme.name} draws its edge in its own palette', () {
        final style = jsonDecode(build(theme: theme)) as Map<String, dynamic>;
        final edge = (style['layers'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .firstWhere((layer) => layer['id'] == cityEdgeLayerId);
        expect(
          (edge['paint']! as Map<String, dynamic>)['line-color'],
          mapCssColour(theme.palette.roadMinor),
        );
      });
    }

    test(
      'drops boundary_state, so it cannot draw a second, out-of-step '
      "province outline next to the app's own",
      () {
        // boundary_state (OSM's admin_level-4 line) is unbounded by zoom and
        // survives the mask everywhere the mask's hole is — which is only
        // along the open province's own edge, i.e. exactly where
        // cityEdgeLayerId already draws. Two independent sources for the
        // same line is the same "a fraction of a pixel apart reads as a
        // glow" risk the mask's own fill-antialias:false comment names,
        // just with two edges instead of two fills.
        final style = jsonDecode(build()) as Map<String, dynamic>;
        final ids = (style['layers'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map((layer) => layer['id']);
        expect(ids, isNot(contains('boundary_state')));
      },
    );

    test(
      'leaves boundary_state alone in the shared painted style the picker '
      'still draws neighbouring provinces with',
      () {
        final painted = buildMapStyle(
          testBasemapSkeleton,
          MapTheme.defaultDark.palette,
        );
        final ids = (jsonDecode(painted) as Map<String, dynamic>)['layers']
            as List<dynamic>;
        expect(
          ids.cast<Map<String, dynamic>>().map((layer) => layer['id']),
          contains('boundary_state'),
        );
      },
    );
  });
}
