import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:citymate/features/city/data/province_outline.dart';
import 'package:citymate/features/city/domain/canvas_camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The area-weighted centroid of the largest ring, in degrees.
///
/// The largest ring rather than all of them: an island province's centroid
/// taken across every ring lands between the mainland and the island, which
/// is water.
Offset? _centroidOf(List<List<Offset>> rings) {
  List<Offset>? biggest;
  var biggestArea = 0.0;
  for (final ring in rings) {
    final area = _signedArea(ring).abs();
    if (area > biggestArea) {
      biggestArea = area;
      biggest = ring;
    }
  }
  final ring = biggest;
  if (ring == null || biggestArea == 0) return null;

  var x = 0.0;
  var y = 0.0;
  for (var i = 0; i < ring.length; i++) {
    final a = ring[i];
    final b = ring[(i + 1) % ring.length];
    final cross = a.dx * b.dy - b.dx * a.dy;
    x += (a.dx + b.dx) * cross;
    y += (a.dy + b.dy) * cross;
  }
  final area = _signedArea(ring);
  return Offset(x / (6 * area), y / (6 * area));
}

/// The principal axis of the largest ring, in radians.
///
/// Plain covariance of the ring's own points: the direction the shape is
/// most spread along. Longitude is squeezed by the cosine of the latitude
/// first, so a province is measured the shape it is drawn, not the shape
/// raw degrees make it.
double _orientationOf(List<List<Offset>> rings) {
  List<Offset>? biggest;
  var biggestArea = 0.0;
  for (final ring in rings) {
    final area = _signedArea(ring).abs();
    if (area > biggestArea) {
      biggestArea = area;
      biggest = ring;
    }
  }
  final ring = biggest;
  if (ring == null || ring.length < 3) return 0;

  var meanX = 0.0;
  var meanY = 0.0;
  for (final point in ring) {
    meanX += point.dx;
    meanY += point.dy;
  }
  meanX /= ring.length;
  meanY /= ring.length;
  final squeeze = math.cos(meanY * math.pi / 180);

  var xx = 0.0;
  var yy = 0.0;
  var xy = 0.0;
  for (final point in ring) {
    final dx = (point.dx - meanX) * squeeze;
    // World y counts south while latitude counts north, and the label is
    // turned in world space.
    final dy = -(point.dy - meanY);
    xx += dx * dx;
    yy += dy * dy;
    xy += dx * dy;
  }
  if (xx == 0 && yy == 0) return 0;
  return 0.5 * math.atan2(2 * xy, xx - yy);
}

double _signedArea(List<Offset> ring) {
  var sum = 0.0;
  for (var i = 0; i < ring.length; i++) {
    final a = ring[i];
    final b = ring[(i + 1) % ring.length];
    sum += a.dx * b.dy - b.dx * a.dy;
  }
  return sum / 2;
}

/// One province as the canvas draws it: a closed path in world space.
@immutable
class ProvinceShape {
  const ProvinceShape({
    required this.slug,
    required this.path,
    required this.bounds,
    required this.centre,
    required this.centroid,
    required this.orientation,
  });

  final String slug;

  /// Projected into world units (see [kWorldSize]) once, at load. Panning is
  /// a canvas transform, so this is built exactly as many times as the app
  /// is launched.
  final ui.Path path;

  /// The box it occupies, in the same units. What culling and label fitting
  /// are decided from.
  final Rect bounds;

  /// The middle of [bounds]. Fine for a rough distance test; useless as a
  /// place to write a name — the bounding box of a crescent is centred on
  /// the sea.
  final Offset centre;

  /// Which way the province lies, in radians, from its own points.
  ///
  /// A name that will not fit across a province often fits along it —
  /// Karabük, Bartın and Kilis are all longer one way than the other. This
  /// is the first angle a name is offered before any arbitrary one, so a
  /// turned word follows the shape it is written on rather than looking
  /// tilted for the sake of it.
  final double orientation;

  /// The area-weighted centroid of the largest ring.
  ///
  /// Nearer the middle of the *shape* than [centre] is, and the first place
  /// a label is offered — but still outside the province for a concave one,
  /// which is why `labelAnchors` tests it rather than trusting it.
  final Offset centroid;

  /// Rough size, used to decide which name wins when two collide. A big
  /// province keeps its label; Yalova gives way to Bursa.
  double get extent => bounds.width * bounds.height;
}

/// Every province, projected and ready to draw.
@immutable
class ProvinceShapes {
  const ProvinceShapes({required this.byArea, required this.country});

  /// Largest first, which is the order labels are placed in and the reverse
  /// of the order taps are tested in — a small province drawn last is the
  /// one on top, and the one a tap on the overlap should find.
  final List<ProvinceShape> byArea;

  /// The country's own extent, measured from the shapes rather than typed
  /// in, so refreshing the boundary file cannot leave a stale number here.
  final Rect country;

  ProvinceShape? bySlug(String slug) {
    for (final shape in byArea) {
      if (shape.slug == slug) return shape;
    }
    return null;
  }

  /// Which province a world point falls in, or null.
  ///
  /// Tested smallest-first: Yalova sits inside Bursa's bounding box, and
  /// testing the big one first would hand every tap on the Marmara coast to
  /// whichever province happened to be largest.
  String? hitTest(Offset world) {
    for (var i = byArea.length - 1; i >= 0; i--) {
      final shape = byArea[i];
      if (!shape.bounds.contains(world)) continue;
      if (shape.path.contains(world)) return shape.slug;
    }
    return null;
  }

  /// The nearest province to a world point, within [radius] world units.
  ///
  /// The forgiving half of a tap. A finger is eight millimetres across and
  /// Kilis is three; without this, aiming at a small province lands on the
  /// sheet and the screen appears not to have noticed.
  String? nearest(Offset world, double radius) {
    String? best;
    var bestDistance = radius;
    for (final shape in byArea) {
      final distance = (shape.centre - world).distance;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = shape.slug;
      }
    }
    return best;
  }
}

/// Projects parsed outlines into drawable paths.
///
/// The parse itself already happened off the main thread (see
/// [provinceOutlinesProvider]); this is the part that cannot, because a
/// `ui.Path` belongs to the engine. It is a few thousand `lineTo` calls,
/// once per run.
ProvinceShapes buildProvinceShapes(Map<String, ProvinceOutline> outlines) {
  final shapes = <ProvinceShape>[];
  var left = double.infinity;
  var top = double.infinity;
  var right = -double.infinity;
  var bottom = -double.infinity;

  for (final entry in outlines.entries) {
    final path = ui.Path();
    for (final ring in entry.value.rings) {
      if (ring.length < 3) continue;
      final first = projectDegrees(ring.first);
      path.moveTo(first.dx, first.dy);
      for (final point in ring.skip(1)) {
        final at = projectDegrees(point);
        path.lineTo(at.dx, at.dy);
      }
      path.close();
    }

    final box = entry.value.bounds;
    final centroid = _centroidOf(entry.value.rings);
    final orientation = _orientationOf(entry.value.rings);
    // Latitude counts north and world y counts south, so the corners swap.
    final bounds = Rect.fromLTRB(
      worldX(box.left),
      worldY(box.bottom),
      worldX(box.right),
      worldY(box.top),
    );
    if (bounds.isEmpty) continue;

    shapes.add(
      ProvinceShape(
        slug: entry.key,
        path: path,
        bounds: bounds,
        centre: bounds.center,
        centroid: centroid == null ? bounds.center : projectDegrees(centroid),
        orientation: orientation,
      ),
    );
    left = left < bounds.left ? left : bounds.left;
    top = top < bounds.top ? top : bounds.top;
    right = right > bounds.right ? right : bounds.right;
    bottom = bottom > bounds.bottom ? bottom : bounds.bottom;
  }

  shapes.sort((a, b) => b.extent.compareTo(a.extent));
  return ProvinceShapes(
    byArea: List.unmodifiable(shapes),
    country: shapes.isEmpty
        ? Rect.zero
        : Rect.fromLTRB(left, top, right, bottom),
  );
}

/// The shapes, built once the boundaries have been parsed.
///
/// Null until then, which the canvas draws as the empty sheet it is about to
/// fill — a spinner over a surface that is already the right colour says
/// less than the surface does (§1.2).
final provinceShapesProvider = Provider<ProvinceShapes?>((ref) {
  final outlines = ref.watch(provinceOutlinesProvider).value;
  if (outlines == null) return null;
  return buildProvinceShapes(outlines);
});
