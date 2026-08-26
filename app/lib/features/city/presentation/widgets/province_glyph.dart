import 'dart:math' as math;

import 'package:citymate/features/city/data/province_outline.dart';
import 'package:flutter/material.dart';

/// A province's own outline, drawn small.
///
/// **The card's one piece of graphic, and it could not have come from a
/// stock set.** A tap on this map lands on a shape three millimetres across;
/// the card that opens has to say which shape that was, and a name alone
/// makes you look back at the map to check. The silhouette answers it before
/// the name is read.
///
/// Drawn from [ProvinceOutline] — the same document the map draws, straight
/// out of the bundle, so it is as available in aeroplane mode as everything
/// else on this screen (§9).
///
/// **Longitude is squeezed by the cosine of the latitude.** Plotting degrees
/// as if they were square makes every Turkish province about a quarter too
/// wide, which is the difference between "that is Mersin" and "that is a
/// blob". This is the same correction the projection makes; doing it here
/// costs one multiply and makes the shape recognisable.
class ProvinceGlyph extends StatelessWidget {
  const ProvinceGlyph({
    required this.outline,
    required this.colour,
    super.key,
    this.size = 64,
    this.strokeWidth = 1.4,
  });

  final ProvinceOutline outline;
  final Color colour;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _GlyphPainter(
          outline: outline,
          colour: colour,
          strokeWidth: strokeWidth,
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter({
    required this.outline,
    required this.colour,
    required this.strokeWidth,
  });

  final ProvinceOutline outline;
  final Color colour;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final box = outline.bounds;
    if (box.width <= 0 || box.height <= 0) return;

    // Degrees of longitude are shorter than degrees of latitude everywhere
    // but the equator, by the cosine of where you are standing.
    final squeeze = math.cos((box.top + box.bottom) / 2 * math.pi / 180);
    final width = box.width * squeeze;
    final height = box.height;

    // Fitted with a margin, so the stroke is never clipped by the edge of
    // the box the glyph was given.
    final inset = strokeWidth * 2;
    final scale = math.min(
      (size.width - inset * 2) / width,
      (size.height - inset * 2) / height,
    );
    final dx = (size.width - width * scale) / 2;
    final dy = (size.height - height * scale) / 2;

    Offset project(Offset degrees) => Offset(
      dx + (degrees.dx - box.left) * squeeze * scale,
      // Latitude counts north, screens count down.
      dy + (box.bottom - degrees.dy) * scale,
    );

    final path = Path();
    for (final ring in outline.rings) {
      if (ring.length < 3) continue;
      path.moveTo(project(ring.first).dx, project(ring.first).dy);
      for (final point in ring.skip(1)) {
        final at = project(point);
        path.lineTo(at.dx, at.dy);
      }
      path.close();
    }

    canvas
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = colour.withValues(alpha: 0.20),
      )
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeJoin = StrokeJoin.round
          ..color = colour,
      );
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.outline != outline ||
      oldDelegate.colour != colour ||
      oldDelegate.strokeWidth != strokeWidth;
}
