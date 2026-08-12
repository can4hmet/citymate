import 'dart:async';

import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// Shown only while the stored session is read out of secure storage —
/// usually a single frame, occasionally a few hundred milliseconds on a
/// cold start when the Keystore has to be woken.
///
/// **It shows the actual logo.** Not the mark with the wordmark re-set in
/// Baloo 2 beside it, which is what it used to do: the drawn "CityMate"
/// and the typeset one are different letterforms, and putting one where
/// the other belongs is the sort of thing that reads as *off* long before
/// anyone can say why. `tools/icons/process_logo.py` lifts the whole
/// lockup — mark, wordmark, ŞEHİR REHBERİ rule — out of the source
/// artwork, and this screen draws that.
///
/// **The ground is light because the mark requires it.** The pin is not
/// drawn; it is the *hole* in the C, negative space the background shows
/// through. Earlier versions put the mark on navy and then on a blue
/// gradient, which fills the hole with the same colour as the stroke
/// around it: the pin vanishes and what is left reads as a lopsided
/// letter. It stays light in both themes — a launch screen is the app
/// introducing itself, and an identity that changes colour with a system
/// setting reads as two different apps.
///
/// **It continues the platform splash rather than replacing it.** Android
/// paints `windowSplashScreenBackground` before Flutter has an engine, and
/// this appears at the exact moment that disappears; `values/colors.xml`
/// carries the same hex, and the mark is already at rest when the first
/// frame lands rather than flying in from somewhere else.
///
/// The only motion is what the platform splash cannot do: two rings ping
/// outward from the pin, a location mark confirming a point. Additive —
/// remove it and the composition is unchanged, which is exactly what
/// reduced motion does (§1.5).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ping = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _ping.value = 1;
    } else {
      unawaited(_ping.forward());
    }
  }

  @override
  void dispose() {
    _ping.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Wide enough to be the subject, short of the margins a lockup needs
    // to breathe. Capped so it does not become a billboard on a tablet.
    final lockupWidth = (width * 0.58).clamp(180.0, 320.0);

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Flat, not a gradient: it has to equal a single Android colour
          // resource, and a large flat field is also where 8-bit gradient
          // banding shows up worst.
          const ColoredBox(color: AppColors.lightBackground),
          const GrainOverlay(),
          // Optical centre, not geometric — a lockup placed at exactly 50%
          // reads as sitting low.
          Align(
            alignment: const Alignment(0, -0.10),
            child: SizedBox(
              width: lockupWidth,
              child: AspectRatio(
                // The source lockup's own proportions (1024 × 1148).
                aspectRatio: 1024 / 1148,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: AnimatedBuilder(
                          animation: _ping,
                          builder: (context, _) =>
                              CustomPaint(painter: _PingPainter(_ping.value)),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: Image.asset(
                        'assets/brand/logo_full.png',
                        fit: BoxFit.contain,
                        // The entire screen is this one image, so without
                        // a label a screen reader announces nothing at
                        // all while the session resolves.
                        semanticLabel: 'CityMate, Şehir Rehberi',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rings expanding from the pin and fading as they go.
class _PingPainter extends CustomPainter {
  const _PingPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    // Centred on the pin's head, not on the lockup: the wordmark below it
    // means the box's own centre sits well below the thing pinging.
    final centre = Offset(size.width / 2, size.height * 0.30);

    for (var i = 0; i < 2; i++) {
      final phase = (t * 1.7 - i * 0.34).clamp(0.0, 1.0);
      if (phase <= 0 || phase >= 1) continue;

      canvas.drawCircle(
        centre,
        size.width * (0.34 + phase * 0.30),
        Paint()
          ..color = AppColors.brand.withValues(alpha: (1 - phase) * 0.30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6,
      );
    }
  }

  @override
  bool shouldRepaint(_PingPainter old) => old.t != t;
}
