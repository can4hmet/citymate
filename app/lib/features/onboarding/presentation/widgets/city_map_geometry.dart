import 'dart:ui';

import 'package:citymate/core/theme/app_palette_families.dart';

/// Where CityMate's own marks go on the onboarding plan.
///
/// The plan itself is artwork (`assets/city/plan.jpg`) rather than
/// something this file draws. What is here is only what the product adds
/// on top of it: four transit lines and six business pins.
///
/// **Everything is traced from the artwork, not authored against it.** The
/// first attempt placed the lines by eye, and they crossed a map they had
/// no relationship to — four coloured curves lying over yellow roads that
/// went somewhere else. `tools/city/trace_arterials.py` finds the roads by
/// colour and walks their centrelines pixel by pixel, so a line follows a
/// road round its bends instead of approximating it. Re-run the script if
/// the artwork ever changes.
abstract final class CityMapGeometry {
  /// The plan's arterials, traced from the artwork by
  /// `tools/city/trace_arterials.py`. Geometry only: the plan
  /// itself is a bitmap, and these exist so a transit line can
  /// be laid on a road that is actually there.
  static const arterials = <List<Offset>>[
    // metro: 55 points, 1.37 screens
    [
      Offset(0.4239, 0.7842),
      Offset(0.4447, 0.7845),
      Offset(0.4474, 0.7940),
      Offset(0.4658, 0.8137),
      Offset(0.5020, 0.8314),
      Offset(0.5910, 0.8402),
      Offset(0.6040, 0.8381),
      Offset(0.6379, 0.8419),
      Offset(0.6574, 0.8389),
      Offset(0.6742, 0.8467),
      Offset(0.6807, 0.8452),
      Offset(0.6833, 0.8256),
      Offset(0.6984, 0.8225),
      Offset(0.6988, 0.7987),
      Offset(0.7130, 0.7404),
      Offset(0.7202, 0.6928),
      Offset(0.7292, 0.6761),
      Offset(0.7202, 0.6656),
      Offset(0.7305, 0.6563),
      Offset(0.7303, 0.6497),
      Offset(0.7458, 0.6205),
      Offset(0.7654, 0.5953),
      Offset(0.7608, 0.5901),
      Offset(0.7605, 0.5831),
      Offset(0.7648, 0.5663),
      Offset(0.7592, 0.5542),
      Offset(0.7447, 0.5409),
      Offset(0.7339, 0.5335),
      Offset(0.7029, 0.5221),
      Offset(0.6572, 0.5140),
      Offset(0.6303, 0.5158),
      Offset(0.6185, 0.5215),
      Offset(0.5905, 0.5247),
      Offset(0.5649, 0.5197),
      Offset(0.5597, 0.5340),
      Offset(0.5433, 0.5373),
      Offset(0.5474, 0.5549),
      Offset(0.5420, 0.6140),
      Offset(0.5348, 0.6482),
      Offset(0.5244, 0.6640),
      Offset(0.5362, 0.6739),
      Offset(0.5247, 0.6829),
      Offset(0.5089, 0.7223),
      Offset(0.4952, 0.7395),
      Offset(0.4485, 0.7748),
      Offset(0.4376, 0.7769),
      Offset(0.4379, 0.7911),
      Offset(0.4255, 0.7916),
      Offset(0.4119, 0.7979),
      Offset(0.3757, 0.8202),
      Offset(0.3247, 0.8443),
      Offset(0.2847, 0.8594),
      Offset(0.2738, 0.8574),
      Offset(0.2682, 0.8612),
      Offset(0.2623, 0.8735),
    ],
    // tram: 49 points, 1.26 screens
    [
      Offset(0.7717, 0.0023),
      Offset(0.7769, 0.0062),
      Offset(0.7907, 0.0407),
      Offset(0.8143, 0.0769),
      Offset(0.8244, 0.0855),
      Offset(0.8573, 0.1310),
      Offset(0.8678, 0.1539),
      Offset(0.8858, 0.1623),
      Offset(0.8895, 0.1685),
      Offset(0.9123, 0.2428),
      Offset(0.9158, 0.2637),
      Offset(0.9113, 0.2745),
      Offset(0.9274, 0.2868),
      Offset(0.9222, 0.3044),
      Offset(0.9320, 0.3937),
      Offset(0.9298, 0.4094),
      Offset(0.9358, 0.4136),
      Offset(0.9293, 0.4382),
      Offset(0.9359, 0.4422),
      Offset(0.9284, 0.4660),
      Offset(0.9304, 0.5161),
      Offset(0.9231, 0.5271),
      Offset(0.9327, 0.5443),
      Offset(0.9287, 0.5540),
      Offset(0.9265, 0.5975),
      Offset(0.9298, 0.6106),
      Offset(0.9243, 0.7065),
      Offset(0.9201, 0.7328),
      Offset(0.9123, 0.7581),
      Offset(0.9054, 0.7617),
      Offset(0.9056, 0.7698),
      Offset(0.8853, 0.7688),
      Offset(0.8809, 0.7736),
      Offset(0.8804, 0.7818),
      Offset(0.8752, 0.7858),
      Offset(0.8198, 0.8124),
      Offset(0.7386, 0.8355),
      Offset(0.7063, 0.8360),
      Offset(0.7120, 0.8502),
      Offset(0.7108, 0.8583),
      Offset(0.6891, 0.8538),
      Offset(0.6824, 0.8567),
      Offset(0.6848, 0.8739),
      Offset(0.6771, 0.8987),
      Offset(0.6699, 0.9044),
      Offset(0.6688, 0.9109),
      Offset(0.6756, 0.9171),
      Offset(0.6592, 0.9432),
      Offset(0.6318, 0.9611),
    ],
    // bus: 37 points, 0.87 screens
    [
      Offset(0.0011, 0.4595),
      Offset(0.0127, 0.4615),
      Offset(0.0050, 0.4721),
      Offset(0.0128, 0.4828),
      Offset(0.0057, 0.4984),
      Offset(0.0058, 0.5318),
      Offset(0.0123, 0.5436),
      Offset(0.0458, 0.5607),
      Offset(0.0349, 0.5715),
      Offset(0.0383, 0.5771),
      Offset(0.0620, 0.5845),
      Offset(0.0731, 0.5919),
      Offset(0.0876, 0.5939),
      Offset(0.0911, 0.6013),
      Offset(0.1118, 0.6010),
      Offset(0.1362, 0.6144),
      Offset(0.1698, 0.6184),
      Offset(0.1788, 0.6237),
      Offset(0.1902, 0.6171),
      Offset(0.1999, 0.6209),
      Offset(0.2034, 0.6145),
      Offset(0.2250, 0.5993),
      Offset(0.3249, 0.5332),
      Offset(0.3388, 0.5174),
      Offset(0.3521, 0.5135),
      Offset(0.4128, 0.4780),
      Offset(0.4241, 0.4693),
      Offset(0.4292, 0.4572),
      Offset(0.4414, 0.4485),
      Offset(0.4630, 0.4218),
      Offset(0.5065, 0.3949),
      Offset(0.5391, 0.3681),
      Offset(0.5534, 0.3451),
      Offset(0.5620, 0.3193),
      Offset(0.5643, 0.2987),
      Offset(0.5619, 0.2926),
      Offset(0.5494, 0.2915),
    ],
    // minibus: 45 points, 0.88 screens
    [
      Offset(0.5400, 0.6627),
      Offset(0.5243, 0.6670),
      Offset(0.4978, 0.6664),
      Offset(0.4690, 0.6717),
      Offset(0.4589, 0.6688),
      Offset(0.4560, 0.6756),
      Offset(0.3951, 0.6811),
      Offset(0.3605, 0.6892),
      Offset(0.3544, 0.6916),
      Offset(0.3517, 0.7011),
      Offset(0.3379, 0.7006),
      Offset(0.3303, 0.6964),
      Offset(0.3242, 0.7004),
      Offset(0.3114, 0.6881),
      Offset(0.2738, 0.6686),
      Offset(0.2672, 0.6694),
      Offset(0.2613, 0.6623),
      Offset(0.2546, 0.6633),
      Offset(0.2495, 0.6550),
      Offset(0.2373, 0.6487),
      Offset(0.2302, 0.6505),
      Offset(0.2210, 0.6369),
      Offset(0.2016, 0.6308),
      Offset(0.1926, 0.6212),
      Offset(0.1795, 0.6146),
      Offset(0.1834, 0.6049),
      Offset(0.1863, 0.5627),
      Offset(0.1842, 0.5497),
      Offset(0.1901, 0.5355),
      Offset(0.1904, 0.5018),
      Offset(0.2042, 0.4469),
      Offset(0.2027, 0.4405),
      Offset(0.2110, 0.4073),
      Offset(0.2216, 0.3828),
      Offset(0.2413, 0.3640),
      Offset(0.2363, 0.3526),
      Offset(0.2566, 0.3448),
      Offset(0.2845, 0.3406),
      Offset(0.3093, 0.3290),
      Offset(0.3154, 0.3415),
      Offset(0.3219, 0.3410),
      Offset(0.3264, 0.3286),
      Offset(0.3728, 0.3194),
      Offset(0.3759, 0.3132),
      Offset(0.3692, 0.2907),
    ],
  ];

  static const pins = <CityPin>[
    CityPin(BusinessCategory.pharmacy, Offset(0.3692, 0.2907)),
    CityPin(BusinessCategory.cafe, Offset(0.5619, 0.2926)),
    CityPin(BusinessCategory.restaurant, Offset(0.3388, 0.5174)),
    CityPin(BusinessCategory.market, Offset(0.6771, 0.5171)),
    CityPin(BusinessCategory.hospital, Offset(0.2864, 0.6752)),
    CityPin(BusinessCategory.barber, Offset(0.7303, 0.6497)),
  ];

  /// Which arterial each mode runs along. One line per road, so no two
  /// modes are ever drawn on top of each other.
  static const routes = <TransitRoute>[
    TransitRoute(mode: TransitMode.metro, road: 0),
    TransitRoute(mode: TransitMode.tram, road: 1),
    TransitRoute(mode: TransitMode.bus, road: 2),
    TransitRoute(mode: TransitMode.minibus, road: 3),
  ];
}

/// A transit line: one mode, laid along one traced arterial.
class TransitRoute {
  const TransitRoute({required this.mode, required this.road});

  final TransitMode mode;
  final int road;

  /// The line, optionally truncated to [drawn] of its length so it can
  /// draw itself on.
  Path pathOn(Size size, {double drawn = 1}) {
    final full = _spline(CityMapGeometry.arterials[road], size);
    if (drawn >= 1) return full;
    final result = Path();
    for (final metric in full.computeMetrics()) {
      final end = metric.length * drawn.clamp(0.0, 1.0);
      if (end <= 0) continue;
      result.addPath(metric.extractPath(0, end), Offset.zero);
    }
    return result;
  }

  /// Evenly spaced stops along the drawn part, in paint coordinates.
  List<Offset> stops(Size size, {required int count, double drawn = 1}) {
    final metrics = _spline(
      CityMapGeometry.arterials[road],
      size,
    ).computeMetrics().toList();
    if (metrics.isEmpty) return const [];
    final metric = metrics.first;
    final result = <Offset>[];
    for (var i = 0; i < count; i++) {
      // Inset from both ends: a stop sitting exactly on the point where a
      // line runs off the screen reads as the line being cut short.
      final t = 0.06 + 0.88 * (i / (count - 1));
      if (t > drawn) break;
      final tangent = metric.getTangentForOffset(metric.length * t);
      if (tangent != null) result.add(tangent.position);
    }
    return result;
  }
}

class CityPin {
  const CityPin(this.category, this.at);

  final BusinessCategory category;
  final Offset at;
}

/// A Catmull-Rom spline through the traced points, converted to cubics.
///
/// The trace is dense enough that straight segments would look fine at a
/// glance and wrong in motion: a line drawing itself along a chain of
/// short chords visibly ticks round each corner. A spline passes through
/// every traced point and curves between them, which is what a road does.
Path _spline(List<Offset> points, Size size) {
  Offset at(int i) {
    final point = points[i.clamp(0, points.length - 1)];
    return Offset(point.dx * size.width, point.dy * size.height);
  }

  final path = Path()..moveTo(at(0).dx, at(0).dy);
  for (var i = 0; i < points.length - 1; i++) {
    final p0 = at(i - 1);
    final p1 = at(i);
    final p2 = at(i + 1);
    final p3 = at(i + 2);
    path.cubicTo(
      p1.dx + (p2.dx - p0.dx) / 6,
      p1.dy + (p2.dy - p0.dy) / 6,
      p2.dx - (p3.dx - p1.dx) / 6,
      p2.dy - (p3.dy - p1.dy) / 6,
      p2.dx,
      p2.dy,
    );
  }
  return path;
}
