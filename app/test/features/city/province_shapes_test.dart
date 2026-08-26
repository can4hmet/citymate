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
      labels = ProvinceLabels(
        provinces: testProvinceAtlas.provinces,
        ink: const Color(0xFFFFFFFF),
        halo: const Color(0x88000000),
        selectionInk: const Color(0xFFFFFFFF),
        selectionHalo: const Color(0x88000000),
        textScaler: TextScaler.noScaling,
      );
    });
    tearDownAll(() => labels.dispose());

    List<PlacedLabel> place() => placeLabels(
      shapes: shapes,
      labels: labels,
      scale: _framing(shapes).restingScale(),
      preferred: _preferred(),
    );

    test('are laid out for every province, at every size', () {
      for (final province in testProvinceAtlas.provinces) {
        for (final step in ProvinceLabels.steps) {
          expect(
            labels.sizeOf(province.slug, step),
            isNotNull,
            reason: '${province.slug} at $step',
          );
        }
      }
    });

    test('come in three sizes, none of them unreadable', () {
      // The reference map sets ninety per cent of the country at one size
      // and drops two small steps for the tightest few. An earlier version
      // had seven steps down to half size, which is how a name ends up
      // technically present and impossible to read.
      expect(ProvinceLabels.steps, hasLength(3));
      expect(ProvinceLabels.steps.first, 1);
      expect(ProvinceLabels.steps.last, greaterThanOrEqualTo(0.8));
    });

    test('get smaller as the step does', () {
      final big = labels.sizeOf('kahramanmaras', 1)!;
      final small = labels.sizeOf('kahramanmaras', ProvinceLabels.steps.last)!;
      expect(small.width, lessThan(big.width));
      expect(small.height, lessThan(big.height));
    });

    test('are drawn in a different colour over a selected province', () {
      // The bug this fixes: the province you touch turns brand blue and its
      // own name stays in map ink, so the one province you can definitely
      // identify becomes the one you cannot read.
      final plain = labels.painter('mersin', 1, selected: false)!;
      final chosen = labels.painter('mersin', 1, selected: true)!;
      expect(identical(plain, chosen), isFalse);
    });

    test('reach every one of the eighty-one provinces', () {
      // The reference map has no unlabelled province and neither does this
      // one. A shape that says nothing about itself is a shape §1.6 has no
      // room for.
      expect(place().map((label) => label.slug).toSet(), hasLength(81));
    });

    test('are anchored on their own province, every one of them', () {
      // Not "every pixel inside" — the reference does not manage that either
      // and does not try. What has to hold is that the name is standing on
      // the shape it names.
      for (final label in place()) {
        expect(
          shapes.bySlug(label.slug)!.path.contains(label.world),
          isTrue,
          reason: label.slug,
        );
      }
    });

    test('seat the great majority properly, not just touching', () {
      // Anchored is the floor; seated — the full height and the middle of
      // the word on the province — is what nearly all of them get.
      final scale = _framing(shapes).restingScale();
      final seated = place().where((label) {
        final shape = shapes.bySlug(label.slug)!;
        return seatsOn(
          shape.path,
          label.world,
          label.size.width / scale,
          label.size.height / scale,
        );
      });
      expect(seated.length, greaterThan(70));
    });

    test('write most of the country at full size', () {
      // Shrinking is what a tight province costs, not the house style. The
      // reference sets seventy-two of eighty-one at one size.
      final placed = place();
      final full = placed.where((label) => label.step == 1);
      expect(full.length, greaterThan(placed.length * 0.7));
    });

    test('shrink exactly the provinces a real map shrinks', () {
      // The reference writes these smaller than the rest; so does this. Not
      // an exhaustive list — ours is a wider typeface than the reference's
      // condensed one, so a few more provinces need the step — but every one
      // the cartographer shrank had better be in ours.
      final small = {
        for (final label in place())
          if (label.step < 1) label.slug,
      };
      for (final tight in [
        'kirikkale',
        'sakarya',
        'zonguldak',
        'batman',
        'kilis',
        'osmaniye',
        'nevsehir',
        'kahramanmaras',
      ]) {
        expect(small, contains(tight));
      }
    });

    test('leave the big ones alone', () {
      final placed = {for (final label in place()) label.slug: label};
      for (final big in ['konya', 'ankara', 'sivas', 'erzurum', 'antalya']) {
        expect(placed[big]!.step, 1, reason: big);
      }
    });

    test('practically never sit on top of one another', () {
      // Practically, not absolutely, and the exception is deliberate: when a
      // province is so tight that every anchor on it is already spoken for,
      // the name goes down anyway. A name crowding its neighbour is a
      // smaller failure than a province with nothing written on it, and the
      // reference map has no unlabelled provinces either.
      final scale = _framing(shapes).restingScale();
      final boxes = place()
          .map(
            (label) => Rect.fromCenter(
              center: label.world,
              width: label.size.width / scale,
              height: label.size.height / scale,
            ),
          )
          .toList();
      var clashes = 0;
      for (var i = 0; i < boxes.length; i++) {
        for (var j = i + 1; j < boxes.length; j++) {
          if (boxes[i].overlaps(boxes[j])) clashes++;
        }
      }
      expect(clashes, lessThanOrEqualTo(2));
    });

    test(
      'are decided once for a scale, so a drag cannot make them flicker',
      () {
        // Placement is resolved in world units. The same scale therefore
        // gives the same answer wherever the camera happens to be looking —
        // the difference between a map with fewer names and a map whose
        // names blink on and off while it moves.
        const scale = 22.0;
        final first = placeLabels(shapes: shapes, labels: labels, scale: scale);
        final again = placeLabels(shapes: shapes, labels: labels, scale: scale);
        expect(
          first.map((label) => label.slug),
          again.map((label) => label.slug),
        );
      },
    );

    test('can be placed a slice at a time, to the same answer', () {
      // The screen runs the placer on a three-millisecond budget so it never
      // owns a frame. Sliced or not, it has to decide the same thing.
      final whole = place();
      final placer = LabelPlacer(
        shapes: shapes,
        labels: labels,
        scale: _framing(shapes).restingScale(),
        preferred: _preferred(),
      );
      var slices = 0;
      while (!placer.done) {
        placer.step(const Duration(microseconds: 300));
        slices++;
        expect(slices, lessThan(200), reason: 'the placer never finished');
      }
      expect(placer.placed.length, whole.length);
      expect(
        placer.placed.map((label) => label.slug),
        whole.map((label) => label.slug),
      );
    });

    test('offer the centroid before anything else', () {
      // Measured against the reference map, the cartographer's own anchors
      // sit a mean of 11 km from the polygon centroid, 15 from the middle of
      // the bounding box and 17 from the pole of inaccessibility. The
      // centroid is not a guess.
      for (final slug in ['konya', 'ankara', 'sivas']) {
        final shape = shapes.bySlug(slug)!;
        expect(labelAnchors(shape, null).first, shape.centroid);
      }
    });

    test('let a long name spill rather than shrink it out of legibility', () {
      // Kahramanmaraş is wider than Kahramanmaraş at any size worth reading,
      // and the reference lets its last letters cross into Adıyaman. What is
      // not allowed is the name drifting off the province altogether.
      final scale = _framing(shapes).restingScale();
      final label = place().firstWhere((l) => l.slug == 'kahramanmaras');
      final shape = shapes.bySlug('kahramanmaras')!;
      expect(shape.path.contains(label.world), isTrue);
      expect(label.size.width / scale, greaterThan(shape.bounds.width * 0.6));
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
