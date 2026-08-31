import 'package:citymate/features/city/domain/canvas_camera.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// The picker's camera, which is now ours rather than a map engine's.
///
/// Every one of these used to be a property of MapLibre that could only be
/// checked by reading a `CameraPosition` back off a faked platform view.
/// They are arithmetic, and they are checked as arithmetic.
void main() {
  // Turkey, near enough: 26°E to 45°E, 36°N to 42°N.
  final country = Rect.fromLTRB(
    worldX(26),
    worldY(42),
    worldX(45),
    worldY(36),
  );

  CanvasFraming framing({
    Size viewport = const Size(412, 915),
    EdgeInsets obscured = const EdgeInsets.only(top: 108, bottom: 120),
  }) => CanvasFraming(
    viewport: viewport,
    obscured: obscured,
    country: country,
  );

  group('the projection', () {
    test('puts north above south, because screens count down', () {
      expect(worldY(42), lessThan(worldY(36)));
    });

    test('round-trips a coordinate', () {
      expect(longitudeAt(worldX(32.85)), closeTo(32.85, 0.000001));
      expect(latitudeAt(worldY(39.93)), closeTo(39.93, 0.000001));
    });

    test('stretches the north, which is what Mercator is', () {
      // A degree of latitude at 42° occupies more of the projection than
      // one at 36°. Plotting degrees as if they were square is what makes
      // every Turkish province a quarter too wide.
      final north = worldY(41) - worldY(42);
      final south = worldY(36) - worldY(37);
      expect(north, greaterThan(south));
    });
  });

  group('the frame', () {
    test('is what is left once the chrome is taken off', () {
      final frame = framing();
      expect(frame.visible.top, 108);
      expect(frame.visible.bottom, 915 - 120);
      // And the camera aims at the middle of *that*, not of the glass —
      // which is what keeps İstanbul off the back of the search dock.
      expect(frame.focus.dy, lessThan(915 / 2));
    });

    test('opens with the whole country inside it', () {
      final frame = framing();
      final scale = frame.openingScale();
      expect(country.width * scale, lessThanOrEqualTo(frame.visible.width));
      expect(country.height * scale, lessThanOrEqualTo(frame.visible.height));
    });

    test('rests closer in than it opens, or the descent is a still image', () {
      final frame = framing();
      expect(frame.restingScale(), greaterThan(frame.openingScale() * 1.5));
    });

    test(
      'rests with the country wider than the screen and shorter than it',
      () {
        // The whole reason the picker is dragged rather than pinched: at rest
        // there is more country than screen sideways and none of it is
        // hidden vertically.
        final frame = framing();
        final scale = frame.restingScale();
        expect(country.width * scale, greaterThan(frame.visible.width));
        expect(country.height * scale, lessThan(frame.visible.height));
      },
    );

    test('answers rather than dividing by zero on a screen with no size', () {
      final frame = framing(viewport: Size.zero, obscured: EdgeInsets.zero);
      expect(frame.openingScale(), isPositive);
      expect(frame.restingScale(), isPositive);
    });
  });

  group('the cage', () {
    test('never leaves the parallel', () {
      final frame = framing();
      final scale = frame.restingScale();
      expect(
        frame.clamp(const Offset(0, -9999), scale).dy,
        country.center.dy,
      );
      expect(
        frame.clamp(const Offset(0, 9999), scale).dy,
        country.center.dy,
      );
    });

    test('stops when the coast reaches the edge of the screen', () {
      final frame = framing();
      final scale = frame.restingScale();
      final west = frame.clamp(Offset(country.left - 500, 0), scale);
      // Dragged as far west as it goes, the westernmost meridian is on
      // screen — not in the middle of it with a screenful of sheet beyond.
      final camera = CanvasCamera(
        centre: west,
        scale: scale,
        focus: frame.focus,
      );
      final edge = camera.toScreen(Offset(country.left, country.top)).dx;
      expect(edge, greaterThan(-1));
      expect(edge, lessThan(frame.visible.width / 2));
    });

    test('pins the centre when there is nothing to pan', () {
      final frame = framing(viewport: const Size(4000, 900));
      final scale = frame.openingScale();
      expect(
        frame.clamp(Offset(country.left, 0), scale).dx,
        country.center.dx,
      );
    });
  });

  group('the camera', () {
    test('round-trips a point through the screen and back', () {
      final frame = framing();
      final camera = frame.camera(frame.restingScale());
      const point = Offset(180, 400);
      final back = camera.toScreen(camera.toWorld(point));
      expect(back.dx, closeTo(point.dx, 0.0001));
      expect(back.dy, closeTo(point.dy, 0.0001));
    });

    test('puts its own centre under the focus', () {
      final frame = framing();
      final camera = frame.camera(frame.restingScale());
      expect(camera.toScreen(camera.centre), camera.focus);
    });

    test('reports the world it can see, for culling', () {
      final frame = framing();
      final camera = frame.camera(frame.restingScale());
      final visible = camera.visibleWorld(const Size(412, 915));
      expect(visible.contains(camera.centre), isTrue);
      expect(visible.width, lessThan(country.width));
    });
  });

  group('the descent', () {
    test('opens on the whole country and lands on the working scale', () {
      final frame = framing();
      expect(
        CanvasDescent.scaleAt(frame, 0),
        closeTo(frame.openingScale(), 0.001),
      );
      expect(
        CanvasDescent.scaleAt(frame, 1),
        closeTo(frame.restingScale(), 0.001),
      );
    });

    test('holds the opening frame long enough to be read', () {
      // A tenth of a second and a half. Without it the country is already
      // growing before anyone has seen its shape, which is the whole thing
      // the descent exists to show.
      final frame = framing();
      expect(
        CanvasDescent.scaleAt(frame, 0.08),
        closeTo(frame.openingScale(), 0.001),
      );
    });

    test('only ever grows', () {
      final frame = framing();
      var previous = CanvasDescent.scaleAt(frame, 0);
      for (var t = 0.05; t <= 1; t += 0.05) {
        final scale = CanvasDescent.scaleAt(frame, t);
        expect(scale, greaterThanOrEqualTo(previous - 0.0001));
        previous = scale;
      }
    });

    test('shows the country alone before it shows any border in it', () {
      // §4: the opening frame carries Turkey's own boundary and nothing
      // else. A province line means nothing until a province is big enough
      // to aim at.
      expect(CanvasDescent.bordersAt(0), 0);
      expect(CanvasDescent.bordersAt(0.3), 0);
      expect(CanvasDescent.bordersAt(1), 1);
    });

    test('brings the names in after the borders, never before', () {
      // Names are placed for the resting scale; any earlier and they arrive
      // on top of one another.
      expect(CanvasDescent.namesAt(0.5), 0);
      expect(CanvasDescent.bordersAt(0.5), greaterThan(0));
      expect(CanvasDescent.namesAt(1), 1);
    });
  });

  group('the feel of a drag', () {
    test('moves the country further than the finger', () {
      // A strict one-to-one is right for a document and wrong for a country
      // two and a half screens wide: it takes three full swipes to cross.
      expect(CanvasDrag.gain, greaterThan(1));
      expect(CanvasDrag.pan(100, 1), greaterThan(100));
    });

    test('but not so far that the map outruns the hand', () {
      // Past about 1.4 the shape you were aiming at is gone before you
      // stop, which reads as slippery rather than light.
      expect(CanvasDrag.gain, lessThanOrEqualTo(1.4));
    });

    test('scales the pan, so a drag covers the same ground at any zoom', () {
      expect(
        CanvasDrag.pan(100, 20),
        closeTo(CanvasDrag.pan(100, 10) / 2, 1e-9),
      );
    });

    test('throws with the same gain it drags with', () {
      // Otherwise a flick would be slower than the drag that preceded it,
      // and the country would appear to brake as the finger leaves.
      expect(
        CanvasDrag.throwAt(600).abs(),
        closeTo(CanvasDrag.pan(600, 1), 1e-9),
      );
    });

    test('throws against the drag, because scroll offsets run the other '
        'way', () {
      // A finger moving right pulls the country right, which walks the
      // camera west — a decreasing scroll offset.
      expect(CanvasDrag.throwAt(600), isNegative);
      expect(CanvasDrag.throwAt(-600), isPositive);
    });
  });

  group('the pannable range', () {
    test('is the same arithmetic the clamp uses', () {
      // One source for "how far west and how far east", so a drag and a
      // throw can never disagree about where the country ends.
      final frame = framing();
      final scale = frame.restingScale();
      final range = frame.panRange(scale);

      expect(
        frame.clamp(Offset(country.left - 999, 0), scale).dx,
        closeTo(range.min / scale, 1e-9),
      );
      expect(
        frame.clamp(Offset(country.right + 999, 0), scale).dx,
        closeTo(range.max / scale, 1e-9),
      );
    });

    test('is in scroll pixels, which is what a scroll physics wants', () {
      // The camera lives in world units and a ballistic simulation lives in
      // screen pixels; this is the one place the two meet.
      final frame = framing();
      final scale = frame.restingScale();
      final range = frame.panRange(scale);
      expect(range.max - range.min, greaterThan(frame.visible.width));
    });

    test('collapses when the country is narrower than the screen', () {
      // Nothing to pan, so nothing to throw: the physics is never asked.
      final frame = framing(viewport: const Size(4000, 900));
      expect(frame.panRange(frame.openingScale()).isEmpty, isTrue);
    });
  });
}
