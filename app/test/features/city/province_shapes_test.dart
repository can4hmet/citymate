import 'package:citymate/features/city/data/province_labels.dart';
import 'package:citymate/features/city/data/province_shapes.dart';
import 'package:citymate/features/city/domain/canvas_camera.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/geo_fixtures.dart';

/// The country as the canvas holds it: paths, hits and names.
CanvasFraming _framing(ProvinceShapes shapes) => CanvasFraming(
  viewport: const Size(412, 915),
  obscured: const EdgeInsets.only(top: 108, bottom: 120),
  country: shapes.country,
);

Map<String, Offset> _preferred() => {
  for (final province in testProvinceAtlas.provinces)
    province.slug: projectDegrees(
      Offset(province.centre.longitude, province.centre.latitude),
    ),
};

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

    test('reach every one of the eighty-one provinces', () {
      // "Bazı illerde hiç isim yok" was the old rule showing through: a
      // name was only drawn where the name fitted inside the province, and
      // at this scale most Turkish province names are wider than the
      // province they belong to. Every one of them is on the map now —
      // inside its own shape where there is room, and set beside it with a
      // dot and a leader where there is not.
      final placed = placeLabels(
        shapes: shapes,
        labels: labels,
        scale: _framing(shapes).restingScale(),
        preferred: _preferred(),
      );
      expect(placed.map((label) => label.slug).toSet(), hasLength(81));
    });

    test('stand inside their own province when they stand alone', () {
      // The other half of the complaint: names outside their province and
      // names lying across a border. A name with no leader is a name
      // claiming the shape it is written on, so it had better be on it.
      final placed = placeLabels(
        shapes: shapes,
        labels: labels,
        scale: _framing(shapes).restingScale(),
        preferred: _preferred(),
      );
      for (final label in placed.where((label) => label.leader == null)) {
        expect(
          shapes.bySlug(label.slug)!.path.contains(label.world),
          isTrue,
          reason: label.slug,
        );
      }
    });

    test('put a leader on every name that had to be set outside', () {
      final placed = placeLabels(
        shapes: shapes,
        labels: labels,
        scale: _framing(shapes).restingScale(),
        preferred: _preferred(),
      );
      final callouts = placed.where((label) => label.leader != null);
      expect(callouts, isNotEmpty);
      for (final label in callouts) {
        // The dot belongs to the province; the word does not have to.
        expect(
          shapes.bySlug(label.slug)!.path.contains(label.leader!),
          isTrue,
          reason: label.slug,
        );
      }
    });

    test('write the big ones on themselves rather than beside themselves', () {
      final placed = placeLabels(
        shapes: shapes,
        labels: labels,
        scale: _framing(shapes).restingScale(),
        preferred: _preferred(),
      );
      final inside = {
        for (final label in placed)
          if (label.leader == null) label.slug,
      };
      for (final big in ['konya', 'ankara', 'sivas', 'erzurum', 'antalya']) {
        expect(inside, contains(big));
      }
    });

    test('never sit on top of one another', () {
      final scale = _framing(shapes).restingScale();
      final placed = placeLabels(
        shapes: shapes,
        labels: labels,
        scale: scale,
        preferred: _preferred(),
      );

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

    test('lean on the shape rather than the bounding box', () {
      // Hatay is a hook and Mersin wraps a bay: the middle of the box
      // around either of them is water, and anchoring a name there is what
      // put names in the sea and across borders.
      for (final slug in ['hatay', 'mersin', 'antalya']) {
        final shape = shapes.bySlug(slug)!;
        final anchor = labelAnchors(
          shape,
          null,
        ).firstWhere(shape.path.contains);
        expect(shape.path.contains(anchor), isTrue, reason: slug);
      }
    });
  });

  group('the sheet', () {
    test('is starred the same way on every launch', () {
      final ground = shapes.country.inflate(45);
      expect(
        buildStarField(ground).map((star) => star.at),
        buildStarField(ground).map((star) => star.at),
      );
    });

    test('keeps its stars inside the sheet', () {
      final ground = shapes.country.inflate(45);
      for (final star in buildStarField(ground)) {
        expect(ground.contains(star.at), isTrue);
      }
    });

    test('scatters them evenly rather than in heaps', () {
      // Uniform random points clump — that is what uniform random does, and
      // it is why the first field looked swept into piles with bald patches
      // between them. One point per cell of a grid, jittered inside its own
      // cell, keeps the density even without printing a lattice.
      final ground = shapes.country.inflate(45);
      final stars = buildStarField(ground);
      expect(stars.length, greaterThan(200));

      // Quarter the sheet and count: no quarter may hold less than half of
      // what an even scatter would put there.
      final counts = List<int>.filled(4, 0);
      for (final star in stars) {
        final column = star.at.dx < ground.center.dx ? 0 : 1;
        final row = star.at.dy < ground.center.dy ? 0 : 1;
        counts[row * 2 + column]++;
      }
      final even = stars.length / 4;
      for (final count in counts) {
        expect(count, greaterThan(even * 0.6));
      }
    });

    test('gives them a spread of sizes, so the field has depth', () {
      final stars = buildStarField(shapes.country.inflate(45));
      final sizes = stars.map((star) => star.size).toList()..sort();
      expect(sizes.last, greaterThan(sizes.first * 2));
    });
  });
}
