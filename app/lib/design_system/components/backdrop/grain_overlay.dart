import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A static noise texture, painted once.
///
/// Reviewed against the "grainy gradient" tools (fffuel's gggrain,
/// Grainient) that come up whenever a flat brand surface is criticised for
/// looking like a template — a completely even fill is one of the fastest
/// ways to read as machine-generated, and a faint grain is the cheapest
/// fix for it. Those tools bake noise into an SVG filter; this bakes it
/// into a fixed set of dots from a seeded [math.Random], which is enough
/// texture at the low opacity used here and keeps the whole thing native
/// Flutter rather than a new asset pipeline.
///
/// Deliberately static: `shouldRepaint` always returns false, so this
/// paints once per size and Flutter's layer cache does the rest. A grain
/// texture that flickered every frame would cost real GPU time for an
/// effect nobody is meant to consciously notice — exactly the kind of
/// spend §1.9 asks to avoid.
class GrainOverlay extends StatelessWidget {
  const GrainOverlay({super.key, this.opacity = 0.05, this.seed = 11});

  final double opacity;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _GrainPainter(opacity: opacity, seed: seed),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _GrainPainter extends CustomPainter {
  _GrainPainter({required this.opacity, required this.seed});

  final double opacity;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(seed);
    // Density scales with area rather than being a fixed count, so the
    // grain reads the same on a phone header and a tablet one.
    final dotCount = (size.width * size.height / 900).round().clamp(
      120,
      2400,
    );

    final paint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < dotCount; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      // Mostly light specks with a few dark ones: a single tone of grain
      // reads as a screen filter, a mix of light and dark reads as texture.
      final isLight = random.nextDouble() > 0.35;
      final alpha = opacity * (0.4 + random.nextDouble() * 0.6);
      paint.color = (isLight ? Colors.white : Colors.black).withValues(
        alpha: alpha,
      );
      canvas.drawCircle(Offset(x, y), 0.6 + random.nextDouble() * 0.5, paint);
    }
  }

  @override
  bool shouldRepaint(_GrainPainter oldDelegate) => false;
}
