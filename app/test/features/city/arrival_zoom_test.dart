/// A diagnostic, not a UI test: it measures the zoom the city screen
/// arrives at for every one of the 81 provinces (open or not — the
/// geometry exists for all of them, see `Province.isOpen`), across a
/// spread of real device sizes, and prints the result as a table so a
/// human can judge whether any province opens too zoomed out to look
/// finished (§1.6).
///
/// Nothing here is mocked. It reads the real bundled
/// `assets/geo/provinces.geojson` through `loadProvinceAtlas`, and
/// computes the zoom through the real `zoomToFit` — the same two calls
/// `city_screen.dart` makes to build its `initialCameraPosition`.
library;

// The whole point of this file is the printed table — the numbers feed a
// design decision, not just a pass/fail — so `avoid_print` is switched off
// for it rather than fought line by line.
// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Real device classes the map has to arrive well on, in logical pixels:
/// a small Android phone, an iPhone 14/15-class phone, an iPhone Pro
/// Max-class phone, and a small tablet.
const List<Size> _viewports = [
  Size(360, 640),
  Size(393, 852),
  Size(430, 932),
  Size(800, 1280),
];

/// A regression floor, not an aspirational design target.
///
/// The real measured minimum across all 81 provinces and all four
/// viewports is Antalya at 5.97 (360×640) — and at z6 the style still
/// shows motorway casing/inner (minzoom 6), `highway_major_subtle`
/// (6–11), water, land and boundaries, so that is a legitimate "whole
/// large province, deliberately zoomed to show it all" arrival rather
/// than a blank screen. This test's job is only to catch a future data or
/// geometry change making some province's arrival worse than what was
/// actually measured here — not to decide how tight the real floor
/// should be. That design question (accept it as-is, add a camera
/// min-zoom clamp, adjust the style at low zoom, ...) belongs to Phase
/// B1/B2, which looks at this same printed table to decide.
const double _zoomFloor = 5.9;

/// One province's measurements, gathered once and printed twice — sorted
/// by zoom, then sorted by bounding-box overshoot.
class _Measurement {
  _Measurement({
    required this.name,
    required this.id,
    required this.zooms,
    required this.overshoot,
  });

  final String name;
  final String id;

  /// Arrival zoom at each of [_viewports], same order.
  final List<double> zooms;

  /// Bounding-box area ÷ true polygon area. 1.0 is a shape that fills its
  /// own box; provinces with a distant island or exclave (Çanakkale,
  /// Muğla, Balıkesir, İstanbul, Antalya) run much higher, because the box
  /// has to stretch out to the island while the shape itself does not.
  final double overshoot;

  double get minZoom => zooms.reduce((a, b) => a < b ? a : b);
}

/// The unsigned area of one GeoJSON linear ring, in raw degree units.
///
/// Rings close (first point equals last — asserted in
/// `geo_assets_test.dart`), so the closing "edge" is a zero-length pair
/// that contributes nothing on its own; there is no need to wrap around.
double _ringArea(List<dynamic> ring) {
  var sum = 0.0;
  for (var i = 0; i < ring.length - 1; i++) {
    final a = (ring[i] as List<dynamic>).cast<num>();
    final b = (ring[i + 1] as List<dynamic>).cast<num>();
    sum += a[0] * b[1] - b[0] * a[1];
  }
  return (sum / 2).abs();
}

/// The area of one Polygon's ring list: the first ring is the shape, every
/// ring after it is a hole cut from that shape. Correct regardless of
/// which winding direction the source data happens to use, because it
/// never reads a sign from the shoelace sum — only a ring's position in
/// the list.
double _ringsArea(List<dynamic> rings) {
  if (rings.isEmpty) return 0;
  var area = _ringArea(rings.first as List<dynamic>);
  for (final hole in rings.skip(1)) {
    area -= _ringArea(hole as List<dynamic>);
  }
  return area;
}

/// The true area of a province's geometry, `Polygon` or `MultiPolygon`, in
/// raw degree units — the same units a bounding box's width-times-height
/// is measured in, so the two divide cleanly into an overshoot ratio.
double _polygonArea(Map<String, dynamic> geometry) {
  final coordinates = geometry['coordinates'] as List<dynamic>;
  switch (geometry['type']) {
    case 'Polygon':
      return _ringsArea(coordinates);
    case 'MultiPolygon':
      var total = 0.0;
      for (final polygon in coordinates) {
        total += _ringsArea(polygon as List<dynamic>);
      }
      return total;
    default:
      throw FormatException('unexpected geometry type ${geometry['type']}');
  }
}

String _pad(String value, int width) =>
    value.length >= width ? '$value ' : value + ' ' * (width - value.length);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'arrival zoom does not regress below its measured floor for any '
    'province, at any device size (diagnostic report, see printed table)',
    () async {
      // The same document the map draws from, read once — see
      // `ProvinceAtlas.geoJson`'s own reasoning for why the list and the
      // shapes must come from one parse rather than two.
      final atlas = await loadProvinceAtlas(rootBundle);
      final document = jsonDecode(atlas.geoJson) as Map<String, dynamic>;
      final features = (document['features'] as List<dynamic>)
          .cast<Map<String, dynamic>>();

      final areaBySlug = <String, double>{
        for (final feature in features)
          (feature['properties'] as Map<String, dynamic>)['slug'] as String:
              _polygonArea(feature['geometry'] as Map<String, dynamic>),
      };

      final measurements = <_Measurement>[];
      for (final province in atlas.provinces) {
        // Unnamed here: this is exactly `zoomToFit`'s own default padding,
        // axis and overscan, which is also exactly what `city_screen.dart`
        // calls it with today (it passes none, and gets these).
        final zooms = [
          for (final size in _viewports) zoomToFit(province.bounds, size),
        ];

        final boundsArea =
            (province.bounds.northeast.longitude -
                    province.bounds.southwest.longitude)
                .abs() *
            (province.bounds.northeast.latitude -
                    province.bounds.southwest.latitude)
                .abs();
        final polygonArea = areaBySlug[province.slug] ?? 0;
        final overshoot = polygonArea > 0
            ? boundsArea / polygonArea
            : double.infinity;

        measurements.add(
          _Measurement(
            name: province.name,
            id: province.id,
            zooms: zooms,
            overshoot: overshoot,
          ),
        );
      }

      final header =
          '${_pad('il', 18)}${_pad('id', 5)}'
          '${_pad('360x640', 10)}${_pad('393x852', 10)}'
          '${_pad('430x932', 10)}${_pad('800x1280', 10)}';

      final byZoom = [...measurements]
        ..sort((a, b) => a.minZoom.compareTo(b.minZoom));
      print('=== Arrival zoom by province, widest (most zoomed out) first ===');
      print(header);
      for (final m in byZoom) {
        final cells = m.zooms
            .map((z) => _pad(z.toStringAsFixed(2), 10))
            .join();
        print('${_pad(m.name, 18)}${_pad(m.id, 5)}$cells');
      }

      final byOvershoot = [...measurements]
        ..sort((a, b) => b.overshoot.compareTo(a.overshoot));
      print('');
      print(
        '=== Bounding-box overshoot (bbox area ÷ polygon area), '
        'worst first ===',
      );
      for (final m in byOvershoot) {
        final ratio = m.overshoot.isFinite
            ? '${m.overshoot.toStringAsFixed(2)}x'
            : 'n/a';
        print('${_pad(m.name, 18)}${_pad(m.id, 5)}$ratio');
      }

      final violations = <String>[];
      for (final m in measurements) {
        for (var i = 0; i < _viewports.length; i++) {
          final zoom = m.zooms[i];
          if (zoom < _zoomFloor) {
            final size = _viewports[i];
            violations.add(
              '${m.name} (${m.id}) at ${size.width.toInt()}x'
              '${size.height.toInt()}: zoom ${zoom.toStringAsFixed(2)} '
              '< $_zoomFloor',
            );
          }
        }
      }

      print('');
      print('=== Regression floor violations (zoom < $_zoomFloor) ===');
      print(violations.isEmpty ? 'none' : violations.join('\n'));

      expect(
        violations,
        isEmpty,
        reason:
            'arrival zoom regressed below the measured floor '
            '($_zoomFloor) for:\n${violations.join('\n')}',
      );
    },
  );
}
