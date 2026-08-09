import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// A mesh gradient: several soft colour centres bleeding into each other,
/// rather than one colour sliding into another along a straight line.
///
/// This replaces the linear-gradient hero the auth screens used to open
/// on. That treatment — a blue sweep at the top, a flat sheet below it —
/// is the single most common onboarding background there is, and it looked
/// it. A mesh field is the current idiom precisely because it is *not*
/// directional: the colour has no start and no end, so it reads as
/// atmosphere rather than as a banner.
///
/// **Why these colours.** The three brand-gradient stops carry most of it.
/// Two category hues (hospital's cyan, barber's violet) sit at the edges
/// at low opacity — not decoration smuggled in, but the same palette the
/// map uses, which is what keeps the field recognisably *this* product's
/// rather than a stock wallpaper.
///
/// **Cost.** Radial gradients with soft alpha falloff, painted straight to
/// the canvas — deliberately no `ImageFilter.blur`, which would add a
/// full-screen GPU pass per frame for a look these gradients already give
/// (§1.9). The drift is one slow finite pass, not a loop, for the same
/// reason the transit band is: a background that repaints forever while
/// someone reads a form is work the app should not be doing.
class MeshField extends StatefulWidget {
  const MeshField({super.key, this.intensity = 1.0});

  /// Scales every blob's opacity. Screens that carry a lot of text over
  /// the field (the sign-up form) turn it down; the splash turns it up.
  final double intensity;

  @override
  State<MeshField> createState() => _MeshFieldState();
}

class _MeshFieldState extends State<MeshField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 20),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _drift.value = 0.5;
    } else {
      unawaited(_drift.forward());
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _drift,
        builder: (context, _) => CustomPaint(
          painter: _MeshPainter(
            drift: Curves.easeInOut.transform(_drift.value),
            base: colors.background,
            isDark: isDark,
            intensity: widget.intensity,
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _MeshPainter extends CustomPainter {
  _MeshPainter({
    required this.drift,
    required this.base,
    required this.isDark,
    required this.intensity,
  });

  final double drift;
  final Color base;
  final bool isDark;
  final double intensity;

  /// Each blob: colour, resting position in fractional coordinates, how far
  /// it drifts, and its radius as a fraction of the diagonal.
  static const List<(Color, Offset, Offset, double)> _blobs = [
    (AppColors.gradientTop, Offset(0.18, 0.12), Offset(0.08, 0.05), 0.62),
    (AppColors.gradientMid, Offset(0.85, 0.22), Offset(-0.07, 0.09), 0.58),
    (AppColors.gradientBottom, Offset(0.62, 0.78), Offset(0.05, -0.08), 0.70),
    (AppColors.categoryHospital, Offset(0.05, 0.68), Offset(0.09, 0.04), 0.44),
    (AppColors.categoryBarber, Offset(0.92, 0.92), Offset(-0.06, -0.06), 0.40),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = base);

    final diagonal = math.sqrt(
      size.width * size.width + size.height * size.height,
    );

    for (var i = 0; i < _blobs.length; i++) {
      final (colour, rest, travel, radiusFactor) = _blobs[i];

      // Each blob drifts on its own phase so the field breathes rather
      // than sliding as one sheet.
      final phase = math.sin((drift + i * 0.17) * math.pi);
      final centre = Offset(
        (rest.dx + travel.dx * phase) * size.width,
        (rest.dy + travel.dy * phase) * size.height,
      );
      final radius = diagonal * radiusFactor;

      // Dark themes can carry far more colour before text stops reading;
      // in light mode the same opacity would turn a white form grey.
      final peak = (isDark ? 0.42 : 0.20) * intensity;

      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              colour.withValues(alpha: peak),
              colour.withValues(alpha: peak * 0.45),
              colour.withValues(alpha: 0),
            ],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: centre, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_MeshPainter old) =>
      old.drift != drift ||
      old.base != base ||
      old.isDark != isDark ||
      old.intensity != intensity;
}
