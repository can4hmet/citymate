import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/city/data/city_mask.dart';
import 'package:citymate/features/map/application/map_view_mode.dart';
import 'package:citymate/features/map/data/map_style.dart';
import 'package:citymate/features/map/data/satellite.dart';
import 'package:citymate/features/map/presentation/widgets/city_map_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/geo_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadGeoFixtures);

  test(
    'street by default, saved choice survives reopening and malformed preferences',
    () async {
      for (final invalid in [null, 42, 'satellite-old']) {
        SharedPreferences.setMockInitialValues({
          'map_view': ?invalid,
        });
        final prefs = await SharedPreferences.getInstance();
        ProviderContainer open() => ProviderContainer(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        );
        final app = open();
        expect(app.read(mapViewModeProvider), MapViewMode.street);
        expect(
          await app
              .read(mapViewModeProvider.notifier)
              .save(MapViewMode.satellite),
          isTrue,
        );
        app.dispose();
        final fresh = open();
        expect(fresh.read(mapViewModeProvider), MapViewMode.satellite);
        expect(
          await fresh
              .read(mapViewModeProvider.notifier)
              .save(MapViewMode.street),
          isTrue,
        );
        expect(prefs.get('map_view'), 'street');
        fresh.dispose();
      }
    },
  );

  test(
    'every city has a decodable, bounded image in the Flutter bundle',
    () async {
      final container = ProviderContainer(
        overrides: [labelServiceProvider.overrideWith((_) async {})],
      );
      addTearDown(container.dispose);
      expect(testProvinceAtlas.provinces, hasLength(81));
      for (final city in testProvinceAtlas.provinces) {
        final image = await container.read(satelliteImageProvider(city).future);
        expect(image.province, same(city));
        final buffer = await ui.ImmutableBuffer.fromUint8List(image.bytes);
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        expect(descriptor.width, inInclusiveRange(1, 2048), reason: city.slug);
        expect(descriptor.height, inInclusiveRange(1, 2048), reason: city.slug);
        final codec = await descriptor.instantiateCodec(targetWidth: 64);
        final frame = await codec.getNextFrame();
        expect(frame.image.width, 64);
        frame.image.dispose();
        codec.dispose();
        descriptor.dispose();
        buffer.dispose();
      }
    },
  );

  test(
    'unavailable labels prevent a switch to an unlabelled satellite map',
    () async {
      final container = ProviderContainer(
        overrides: [
          labelServiceProvider.overrideWith(
            (_) async => throw const FormatException('offline'),
          ),
        ],
      );
      addTearDown(container.dispose);
      final city = testProvinceAtlas.bySlug('mersin')!;
      await expectLater(
        container.read(satelliteImageProvider(city).future),
        throwsA(isA<FormatException>()),
      );
    },
  );

  test(
    'TileJSON check rejects a portal, oversized and insecure responses',
    () async {
      Stream<List<int>> content(String text) => Stream.value(utf8.encode(text));
      await verifyLabelManifest(
        content('{"tiles":["https://example.org/{z}/{x}/{y}.pbf"]}'),
      );
      for (final value in [
        '<html/>',
        '{"tiles":[]}',
        '{"tiles":["http://example.org"]}',
        '{"tiles":[null]}',
        '{"tiles":["https://"]}',
      ]) {
        await expectLater(
          verifyLabelManifest(content(value)),
          throwsFormatException,
        );
      }
      await expectLater(
        verifyLabelManifest(
          Stream.fromIterable([
            Uint8List(1024 * 1024),
            [1],
          ]),
        ),
        throwsFormatException,
      );
    },
  );

  test('georeferenced image covers the exact atlas bounds clockwise', () {
    final city = testProvinceAtlas.bySlug('mersin')!;
    final quad = SatelliteImage(city, Uint8List(0)).corners;
    final sw = city.bounds.southwest;
    final ne = city.bounds.northeast;
    expect(quad.topLeft, LatLng(ne.latitude, sw.longitude));
    expect(quad.topRight, ne);
    expect(quad.bottomRight, LatLng(sw.latitude, ne.longitude));
    expect(quad.bottomLeft, sw);
  });

  test(
    'at first map idle a whole province needs visible place names',
    () async {
      final bounds = testProvinceAtlas.bySlug('mersin')!.bounds;
      const size = ui.Size(390, 844);
      final map = _LabelMap(bounds);
      expect(await satelliteLabelsMissing(map, bounds, size), isTrue);
      expect(map.checked, ui.Offset.zero & size);
      map.labels = ['Mersin'];
      expect(await satelliteLabelsMissing(map, bounds, size), isFalse);
      map
        ..checked = null
        ..visible = LatLngBounds(
          southwest: const LatLng(36.70, 34.51),
          northeast: const LatLng(36.72, 34.55),
        )
        ..labels = [];
      expect(await satelliteLabelsMissing(map, bounds, size), isFalse);
      expect(
        map.checked,
        isNull,
        reason: 'A close crop can legitimately be empty',
      );
    },
  );

  for (final theme in MapTheme.values) {
    test(
      'satellite preserves labels, roads, mask and pins on ${theme.name}',
      () {
        final hybrid = buildCityMapStyle(
          paintedBaseStyle: buildMapStyle(
            testBasemapSkeleton,
            theme.palette,
            satellite: true,
          ),
          cityGeometry: testDetailedGeometry['mersin']!,
          palette: theme.palette,
          voidColour: theme.land,
          hospitalColor: theme.water,
          hospitals: const [
            (
              id: '1',
              name: 'Hospital',
              address: '',
              latitude: 36.8,
              longitude: 34.6,
            ),
          ],
        );
        final style = jsonDecode(hybrid) as Map<String, dynamic>;
        final layers = (style['layers'] as List).cast<Map<String, dynamic>>();
        final ids = layers.map((l) => l['id']).toList();
        final anchor = ids.indexOf(satelliteAnchor);
        expect(anchor, greaterThan(0));
        for (final id in [
          'highway_name_other',
          'place_other',
          'place_suburb',
          'place_city',
          cityPlacesLayerId,
          cityMaskLayerId,
          cityEdgeLayerId,
        ]) {
          expect(ids.indexOf(id), greaterThanOrEqualTo(anchor));
        }
        for (final l in layers.where((layer) => layer['type'] == 'symbol')) {
          final paint = l['paint'] as Map<String, dynamic>;
          expect(paint['text-color'], '#ffffff');
          expect(paint['text-halo-width'], greaterThanOrEqualTo(1.4));
        }
        expect(ids.last, cityEdgeLayerId);
        expect(ids, contains('highway_major_inner'));
        expect(hybrid, isNot(contains('data:image')));
      },
    );
  }
}

class _LabelMap implements MapLibreMapController {
  _LabelMap(this.visible);
  LatLngBounds visible;
  List<String> labels = [];
  ui.Rect? checked;

  @override
  Future<LatLngBounds> getVisibleRegion() async => visible;

  @override
  Future<List<String>> queryRenderedFeaturesInRect(
    ui.Rect rect,
    List<String> layerIds,
    String? filter,
  ) async {
    expect(layerIds, contains('place_city'));
    expect(layerIds, everyElement(startsWith('place_')));
    checked = rect;
    return labels;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
