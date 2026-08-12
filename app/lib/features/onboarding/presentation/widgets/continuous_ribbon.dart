import 'dart:math' as math;

import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// One ribbon drawn across every page of the flow, moving as you swipe.
///
/// **This is what makes the pages a set rather than a stack.** Before it,
/// each slide was a self-contained screen that happened to follow another
/// one; swiping felt like changing channels. A single band that runs
/// behind all of them, sliding slower than the pages do, turns the swipe
/// into travel along one continuous thing — you are moving over the
/// ribbon, not replacing one card with the next.
///
/// The parallax factor is what sells it. At 1.0 the ribbon would be stuck
/// to the pages and invisible as a device; at 0 it would be wallpaper.
/// Around a third means it visibly lags behind the content, which is what
/// reads as depth.
///
/// Painted, not animated on a timer: its only input is the page offset, so
/// it costs nothing while nobody is swiping.
class ContinuousRibbon extends StatelessWidget {
  const ContinuousRibbon({
    required this.page,
    required this.pageCount,
    super.key,
  });

  /// Fractional page position from the controller, so the ribbon tracks a
  /// drag in progress rather than snapping when the page settles.
  final double page;

  final int pageCount;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: _RibbonPainter(
          page: page,
          pageCount: pageCount,
          dark: Theme.of(context).brightness == Brightness.dark,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter({
    required this.page,
    required this.pageCount,
    required this.dark,
  });

  final double page;
  final int pageCount;
  final bool dark;

  /// How much slower the ribbon travels than the pages.
  static const _parallax = 0.34;

  @override
  void paint(Canvas canvas, Size size) {
    // The ribbon spans the whole flow plus a screen of overrun at each
    // end, so it never runs out under a bounce.
    final span = size.width * (pageCount + 2);
    final shift = -page * size.width * _parallax - size.width;

    canvas
      ..save()
      ..translate(shift, 0);

    // Two bands, the second narrower and lagging, which gives the shape
    // some thickness without a second colour.
    for (var band = 0; band < 2; band++) {
      final path = Path();
      final amplitude = size.height * (band == 0 ? 0.17 : 0.11);
      final centre = size.height * (band == 0 ? 0.52 : 0.60);
      const steps = 48;

      for (var i = 0; i <= steps; i++) {
        final t = i / steps;
        final x = span * t;
        // Two waves at unrelated wavelengths: one alone reads as a sine,
        // which reads as a graph.
        final y =
            centre +
            math.sin(t * math.pi * 3.1 + band * 0.8) * amplitude +
            math.sin(t * math.pi * 7.3 + band * 1.9) * amplitude * 0.28;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            colors: [
              AppColors.gradientTop.withValues(alpha: 0),
              AppColors.gradientTop.withValues(alpha: dark ? 0.30 : 0.34),
              AppColors.gradientBottom.withValues(alpha: dark ? 0.26 : 0.30),
              AppColors.gradientBottom.withValues(alpha: 0),
            ],
            stops: const [0, 0.22, 0.78, 1],
          ).createShader(Rect.fromLTWH(0, 0, span, size.height))
          ..strokeWidth = size.height * (band == 0 ? 0.14 : 0.08)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          // Soft edges, because a hard-edged band across the page would
          // compete with the map rather than sit behind it.
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            size.height * (band == 0 ? 0.05 : 0.035),
          ),
      );
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(_RibbonPainter old) =>
      old.page != page || old.pageCount != pageCount || old.dark != dark;
}
