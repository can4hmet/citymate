import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Three dots travelling a short arc, one after another — the app's only
/// indeterminate progress indicator.
///
/// CLAUDE.md §1.2 bans "yükleniyor durumunda ekranın ortasında dönen sade
/// bir halka", and a [CircularProgressIndicator] shrunk to 16px is that ring
/// at a smaller size. What this draws instead reads as *work happening in a
/// place* rather than as a wheel turning forever: the dots move along a
/// line, pause at each end, and stay inside the width they were given.
///
/// The one place in the product where an endless loop is correct. It runs
/// only while a request is in flight and stops when the request does, so it
/// never costs an idle frame (§1.9).
class OrbitDots extends StatefulWidget {
  const OrbitDots({
    required this.color,
    super.key,
    this.width = 46,
    this.height = 20,
  });

  final Color color;
  final double width;
  final double height;

  @override
  State<OrbitDots> createState() => _OrbitDotsState();
}

class _OrbitDotsState extends State<OrbitDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) => CustomPaint(
            painter: _OrbitPainter(t: _controller.value, color: widget.color),
          ),
        ),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 3;
    final radius = size.height * 0.16;
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final phase = (t + i / count) % 1;
      // A cosine on the phase gives each dot a slow pause at both ends of
      // its travel, which is what stops three dots on a line reading as a
      // progress bar.
      final eased = 0.5 - 0.5 * math.cos(phase * 2 * math.pi);
      final x = size.width * (0.18 + 0.64 * eased);
      final y =
          size.height / 2 - size.height * 0.12 * math.sin(phase * 2 * math.pi);
      final scale = 0.7 + 0.3 * math.sin(phase * math.pi);
      canvas.drawCircle(
        Offset(x, y),
        radius * scale,
        paint..color = color.withValues(alpha: 0.45 + 0.55 * scale),
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.color != color;
}
