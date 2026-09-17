import 'package:flutter_test/flutter_test.dart';

/// Every vertex in a Polygon or MultiPolygon, ring by ring.
///
/// Shared between the asset-contract tests (`geo_assets_test.dart`) and the
/// detailed per-city geometry tests
/// (`detailed_province_geometry_test.dart`), both of which need to tell a
/// simplified ring from a source-resolution one by counting its points.
Iterable<List<dynamic>> ringsOf(Map<String, dynamic> geometry) sync* {
  final coordinates = geometry['coordinates'] as List<dynamic>;
  switch (geometry['type']) {
    case 'Polygon':
      for (final ring in coordinates) {
        yield ring as List<dynamic>;
      }
    case 'MultiPolygon':
      for (final polygon in coordinates) {
        for (final ring in polygon as List<dynamic>) {
          yield ring as List<dynamic>;
        }
      }
    default:
      fail('unexpected geometry type ${geometry['type']}');
  }
}

/// The total point count across every ring of a Polygon or MultiPolygon.
int vertexCount(Map<String, dynamic> geometry) =>
    ringsOf(geometry).fold(0, (sum, ring) => sum + ring.length);
