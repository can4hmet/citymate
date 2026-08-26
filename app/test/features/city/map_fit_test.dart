import 'dart:math' as math;

import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/map_fit.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

LatLngBounds box(double south, double west, double north, double east) =>
    LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('zoomToFit', () {
    test('halves the zoom step when the box doubles', () {
      // One zoom level is a factor of two, by definition. If this ever
      // stops holding, the projection maths below it is wrong.
      const size = Size(400, 800);
      final small = zoomToFit(box(0, 0, 1, 1), size);
      final large = zoomToFit(box(0, 0, 2, 2), size);
      expect(small - large, closeTo(1, 0.001));
    });

    test('fits the axis that runs out first', () {
      // A wide box on a tall screen is limited by width, and the answer
      // must not be the height's more generous zoom.
      const tall = Size(400, 1200);
      final wide = box(0, 0, 1, 20);
      final byWidth = zoomToFit(wide, tall);
      expect(byWidth, lessThan(zoomToFit(box(0, 0, 1, 1), tall)));
    });

    test('gives a bigger screen a closer zoom for the same box', () {
      final bounds = box(36, 26, 42, 45);
      expect(
        zoomToFit(bounds, const Size(800, 1600)),
        greaterThan(zoomToFit(bounds, const Size(400, 800))),
      );
    });

    test('leaves the padding it was asked for', () {
      final bounds = box(36, 26, 42, 45);
      const size = Size(400, 800);
      expect(
        zoomToFit(bounds, size, padding: 0.2),
        lessThan(zoomToFit(bounds, size, padding: 0)),
      );
    });

    test('answers rather than throwing when the screen has no size', () {
      // Happens for one frame during layout, and a NaN zoom is a black map.
      expect(zoomToFit(box(36, 26, 42, 45), Size.zero), 0);
    });

    test(
      'puts the whole country on a small phone at a plausible zoom',
      () async {
        final atlas = await loadProvinceAtlas(rootBundle);
        final turkey = unionOf(atlas.provinces.map((p) => p.bounds));
        final zoom = zoomToFit(turkey, const Size(320, 568));
        // Turkey spans ~19° of longitude, and MapLibre's zoom is defined
        // against a 512 px tile, so 320 pt of screen has to hold 22.8° once
        // the padding is added — a shade over zoom 3. Reading this as 4-5 is
        // the 256 px raster convention, which is exactly the off-by-one this
        // range is here to catch.
        expect(zoom, greaterThan(3));
        expect(zoom, lessThan(4));
      },
    );

    test('puts one province on the same phone much closer in', () async {
      final atlas = await loadProvinceAtlas(rootBundle);
      final mersin = atlas.bySlug('mersin')!;
      final zoom = zoomToFit(mersin.bounds, const Size(320, 568));
      // Mersin is 2.6° across — wide for a province, and 260 km of
      // coastline is why. On a 320 pt screen that is a shade over zoom 6,
      // about two levels closer in than the country.
      expect(zoom, greaterThan(5.8));
      expect(zoom, lessThan(7));
    });
  });

  group('centreOf', () {
    test('is the projected middle, which is north of the numeric one', () {
      // Mercator stretches the north, so the visual centre of a tall
      // northern box sits above the average of its two latitudes.
      final bounds = box(36, 26, 42, 45);
      final centre = centreOf(bounds);
      expect(centre.latitude, greaterThan(39));
      expect(centre.latitude, lessThan(39.1));
      expect(centre.longitude, closeTo(35.5, 0.001));
    });

    test('is the box itself when the box is a point', () {
      final centre = centreOf(box(36.8, 34.6, 36.8, 34.6));
      expect(centre.latitude, closeTo(36.8, 0.0001));
      expect(centre.longitude, closeTo(34.6, 0.0001));
    });
  });

  group('unionOf', () {
    test('grows to contain every box it is given', () {
      final union = unionOf([box(36, 26, 38, 30), box(40, 40, 42, 45)]);
      expect(union.southwest.latitude, 36);
      expect(union.southwest.longitude, 26);
      expect(union.northeast.latitude, 42);
      expect(union.northeast.longitude, 45);
    });

    test('contains every province it was built from', () async {
      final atlas = await loadProvinceAtlas(rootBundle);
      final turkey = unionOf(atlas.provinces.map((p) => p.bounds));
      for (final province in atlas.provinces) {
        expect(
          turkey.contains(province.centre),
          isTrue,
          reason: '${province.name} falls outside the country',
        );
      }
    });

    test('refuses an empty list rather than inventing a box', () {
      expect(() => unionOf(const <LatLngBounds>[]), throwsArgumentError);
    });
  });

  group('the two together', () {
    test('frame the country without cropping it', () async {
      // The real check: at the computed zoom and centre, is every corner of
      // the country actually on screen? Worked back through the projection
      // rather than trusted.
      final atlas = await loadProvinceAtlas(rootBundle);
      final turkey = unionOf(atlas.provinces.map((p) => p.bounds));
      const size = Size(412, 915);
      final zoom = zoomToFit(turkey, size);
      final centre = centreOf(turkey);

      final worldPixels = 512 * math.pow(2, zoom);
      final halfWidthDegrees = size.width / worldPixels * 360 / 2;
      expect(
        centre.longitude - halfWidthDegrees,
        lessThan(turkey.southwest.longitude),
      );
      expect(
        centre.longitude + halfWidthDegrees,
        greaterThan(turkey.northeast.longitude),
      );
    });
  });

  group('tightenToViewport', () {
    // The cage constrains the camera, not the screen. Left at the country's
    // own extent it lets the map be dragged until half the screen is empty
    // sheet — which is exactly what it did.
    const zoom = 5.0;
    const screen = Size(412, 915);

    test('pulls the cage in by half a screen on each side', () {
      final cage = box(39, 26, 39, 44);
      final tight = tightenToViewport(cage, screen, zoom);
      expect(tight.southwest.longitude, greaterThan(26));
      expect(tight.northeast.longitude, lessThan(44));
    });

    test('leaves the parallel alone', () {
      final cage = box(39, 26, 39, 44);
      final tight = tightenToViewport(cage, screen, zoom);
      expect(tight.southwest.latitude, 39);
      expect(tight.northeast.latitude, 39);
    });

    test('insets by exactly what the viewport covers, less the margin', () {
      final cage = box(39, 26, 39, 44);
      final tight = tightenToViewport(cage, screen, zoom, margin: 0);
      final worldPixels = 512 * math.pow(2, zoom);
      final expected = screen.width / 2 / worldPixels * 360;
      expect(tight.southwest.longitude - 26, closeTo(expected, 0.0001));
    });

    test('collapses when there is nothing left to pan', () {
      // A box narrower than the screen: the camera has one place to be.
      final cage = box(39, 34, 39, 35);
      final tight = tightenToViewport(cage, screen, zoom);
      expect(tight.southwest.longitude, tight.northeast.longitude);
      expect(tight.southwest.longitude, closeTo(34.5, 0.0001));
    });
  });

  group('the two together', () {
    test('frame the country without cropping it', () async {
      // The real check: at the computed zoom and centre, is every corner of
      // the country actually on screen? Worked back through the projection
      // rather than trusted.
      final atlas = await loadProvinceAtlas(rootBundle);
      final turkey = unionOf(atlas.provinces.map((p) => p.bounds));
      const size = Size(412, 915);
      final zoom = zoomToFit(turkey, size);
      final centre = centreOf(turkey);

      final worldPixels = 512 * math.pow(2, zoom);
      final halfWidthDegrees = size.width / worldPixels * 360 / 2;
      expect(
        centre.longitude - halfWidthDegrees,
        lessThan(turkey.southwest.longitude),
      );
      expect(
        centre.longitude + halfWidthDegrees,
        greaterThan(turkey.northeast.longitude),
      );
    });
  });
}
