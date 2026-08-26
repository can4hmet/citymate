import 'package:citymate/features/city/data/province_labels.dart';
import 'package:citymate/features/city/data/province_shapes.dart';
import 'package:citymate/features/city/domain/canvas_camera.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/geo_fixtures.dart';

/// The country as the canvas holds it: paths, hits and names.
void main() {
  // Paths belong to the engine, so this needs bindings — but nothing here
  // needs a frame.
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadGeoFixtures);

  late ProvinceShapes shapes;
  setUpAll(() => shapes = buildProvinceShapes(testProvinceOutlines));

  group('the shapes', () {
    test('are all eighty-one, and none of them is empty', () {
      expect(shapes.byArea, hasLength(81));
      for (final shape in shapes.byArea) {
        expect(shape.bounds.isEmpty, isFalse, reason: shape.slug);
      }
    });

    test('come largest first, which is the order names are placed in', () {
      for (var i = 1; i < shapes.byArea.length; i++) {
        expect(
          shapes.byArea[i - 1].extent,
          greaterThanOrEqualTo(shapes.byArea[i].extent),
        );
      }
      // Konya is the largest province in Turkey by a wide margin, and it
      // is also the widest, so it wins on the bounding box too.
      expect(shapes.byArea.first.slug, 'konya');
    });

    test('contain every province they were built from', () {
      for (final province in testProvinceAtlas.provinces) {
        expect(
          shapes.country.contains(shapes.bySlug(province.slug)!.centre),
          isTrue,
          reason: province.slug,
        );
      }
    });
  });

  group('a tap', () {
    test('lands on the province it is inside', () {
      final ankara = shapes.bySlug('ankara')!;
      expect(shapes.hitTest(ankara.centre), 'ankara');
    });

    test('finds a small province rather than the big one around it', () {
      // Yalova sits inside Bursa's bounding box and is a fraction of its
      // size. Testing the largest shape first would hand every tap on the
      // eastern Marmara coast to Bursa.
      final yalova = shapes.bySlug('yalova')!;
      expect(shapes.hitTest(yalova.centre), 'yalova');
    });

    test('lands on nothing when it is out at sea', () {
      // Well south of the coast, in the Mediterranean.
      expect(shapes.hitTest(Offset(worldX(32), worldY(33))), isNull);
    });

    test('is forgiven when it just misses a small province', () {
      final kilis = shapes.bySlug('kilis')!;
      // A finger's width off the middle of Kilis, at a plausible scale.
      final near = kilis.centre + const Offset(0.35, 0);
      expect(shapes.nearest(near, 1.2), isNotNull);
    });

    test('is not forgiven from the other side of the country', () {
      expect(shapes.nearest(Offset(worldX(26), worldY(36)), 0.2), isNull);
    });
  });

  group('the names', () {
    late ProvinceLabels labels;
    setUpAll(() {
      labels = ProvinceLabels.of(
        provinces: testProvinceAtlas.provinces,
        ink: const Color(0xFFFFFFFF),
        halo: const Color(0x88000000),
        selectionInk: const Color(0xFFFFFFFF),
        selectionHalo: const Color(0x88000000),
        textScaler: TextScaler.noScaling,
      );
    });
    tearDownAll(() => labels.dispose());

    test('are laid out for every province, in both inks', () {
      for (final province in testProvinceAtlas.provinces) {
        expect(labels.sizeOf(province.slug), isNotNull, reason: province.slug);
        expect(
          labels.painter(province.slug, selected: true),
          isNotNull,
          reason: province.slug,
        );
      }
    });

    test('are drawn in a different colour over a selected province', () {
      // The bug this fixes: the province you touch turns brand blue and its
      // own name stays in map ink, so the one province you can definitely
      // identify becomes the one you cannot read.
      final plain = labels.painter('mersin', selected: false)!;
      final chosen = labels.painter('mersin', selected: true)!;
      expect(identical(plain, chosen), isFalse);
    });

    test('mostly fit at the resting scale, and the biggest always do', () {
      final framing = CanvasFraming(
        viewport: const Size(412, 915),
        obscured: const EdgeInsets.only(top: 108, bottom: 120),
        country: shapes.country,
      );
      final placed = placeLabels(
        shapes: shapes,
        labels: labels,
        scale: framing.restingScale(),
      );
      final slugs = placed.map((label) => label.slug).toSet();

      // Not all eighty-one: Yalova is three millimetres across and its name
      // is longer than it is. The list view carries every one of them.
      expect(placed.length, greaterThan(40));
      for (final big in ['konya', 'ankara', 'sivas', 'erzurum', 'antalya']) {
        expect(slugs, contains(big));
      }
    });

    test('never sit on top of one another', () {
      final framing = CanvasFraming(
        viewport: const Size(412, 915),
        obscured: const EdgeInsets.only(top: 108, bottom: 120),
        country: shapes.country,
      );
      final scale = framing.restingScale();
      final placed = placeLabels(shapes: shapes, labels: labels, scale: scale);

      final boxes = placed
          .map(
            (label) => Rect.fromCenter(
              center: label.world,
              width: label.size.width / scale,
              height: label.size.height / scale,
            ),
          )
          .toList();
      for (var i = 0; i < boxes.length; i++) {
        for (var j = i + 1; j < boxes.length; j++) {
          expect(
            boxes[i].overlaps(boxes[j]),
            isFalse,
            reason: '${placed[i].slug} and ${placed[j].slug}',
          );
        }
      }
    });

    test(
      'are decided once for a scale, so a drag cannot make them flicker',
      () {
        // Placement is resolved in world units. The same scale therefore
        // gives the same answer wherever the camera happens to be looking —
        // which is the difference between a map with fewer names and a map
        // whose names blink on and off while it moves.
        const scale = 18.0;
        final first = placeLabels(shapes: shapes, labels: labels, scale: scale);
        final again = placeLabels(shapes: shapes, labels: labels, scale: scale);
        expect(
          first.map((label) => label.slug),
          again.map((label) => label.slug),
        );
      },
    );

    test('thin out rather than pile up when the country is drawn small', () {
      final near = placeLabels(shapes: shapes, labels: labels, scale: 18);
      final far = placeLabels(shapes: shapes, labels: labels, scale: 6);
      expect(far.length, lessThan(near.length));
    });
  });

  group('the sheet', () {
    test('is dusted the same way on every launch', () {
      final ground = shapes.country.inflate(60);
      expect(buildDustField(ground), buildDustField(ground));
    });

    test('keeps its dust inside the sheet', () {
      final ground = shapes.country.inflate(60);
      for (final point in buildDustField(ground)) {
        expect(ground.contains(point), isTrue);
      }
    });
  });
}
