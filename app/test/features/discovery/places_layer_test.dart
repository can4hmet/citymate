import 'dart:convert';

import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/city/data/city_mask.dart';
import 'package:citymate/features/discovery/data/discovery_repository.dart';
import 'package:citymate/features/map/data/map_style.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const place = (
    id: 'public-id',
    name: 'Yayın',
    address: 'Örnek adres',
    latitude: 36.8,
    longitude: 34.6,
  );
  Map<String, dynamic> style(List<PublishedPlace> points) {
    final text = buildCityMapStyle(
      paintedBaseStyle: '{"sources":{},"layers":[]}',
      palette: MapTheme.defaultDark.palette,
      voidColour: AppColors.darkVoid,
      cityGeometry: const {
        'type': 'Polygon',
        'coordinates': [
          [
            [32, 36],
            [35, 37],
            [35, 36],
            [32, 36],
          ],
        ],
      },
      hospitals: points,
      hospitalColor: AppColors.categoryHospital,
    );
    return jsonDecode(text) as Map<String, dynamic>;
  }

  test(
    'No visible publications means no hospital source, layer or stale ids',
    () {
      final json = style([]);
      expect(json['sources'] as Map, isNot(contains(cityPlacesSourceId)));
      expect(jsonEncode(json), isNot(contains(cityPlacesLayerId)));
    },
  );
  test('The hospital layer uses GeoJSON coordinates and a public id only', () {
    final json = style([place]);
    final sources = json['sources'] as Map<String, dynamic>;
    final data =
        (sources[cityPlacesSourceId] as Map<String, dynamic>)['data']
            as Map<String, dynamic>;
    final features = (data['features'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    expect(features.single['properties'], {'place_id': place.id});
    expect(features.single['geometry'], {
      'type': 'Point',
      'coordinates': [34.6, 36.8],
    });
    final layers = (json['layers'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    final ids = layers.map((item) => item['id']).toList();
    expect(
      ids.indexOf(cityPlacesLayerId),
      lessThan(ids.indexOf(cityMaskLayerId)),
    );
    final point = layers.singleWhere((item) => item['id'] == cityPlacesLayerId);
    expect(
      (point['paint'] as Map<String, dynamic>)['circle-color'],
      mapCssColour(AppColors.categoryHospital),
    );
  });
}
