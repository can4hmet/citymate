import 'dart:async';

import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/features/auth/application/splash_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The launch screen: the lockup, and then the app opening out of it.
///
/// **Nothing is assembled here.** The screen begins the way the platform
/// splash left it — the whole lockup, centred, at rest — and the only
/// motion is its exit. Drawing a logo out of parts is a title sequence,
/// and a title sequence is something the user sits through on every single
/// launch; the first thing this app should do is get out of the way.
///
/// **The exit runs from the inside out.** The dot in the pin opens into a
/// disc of the brand gradient that grows until it fills the frame, and the
/// lockup dissolves as that disc passes over it. The next screen is then
/// revealed by a circle growing from the same point, so launch, hand-over
/// and first screen are one continuous opening rather than three cuts.
/// That point is the pin, which is the one gesture this product owns: a
/// place, and the city spreading out from it.
///
/// **The ground is light because the mark requires it.** The pin is not
/// drawn; it is the *hole* in the C, negative space the background shows
/// through. On navy or on the blue gradient that hole fills with the same
/// colour as the stroke around it: the pin vanishes and what is left reads
/// as a lopsided letter. It stays light in both themes — an identity that
/// changes colour with a system setting reads as two different apps.
///
/// **It holds the route until the exit finishes.** The session usually
/// resolves in a frame or two, so without [SplashGate] the router would
/// leave mid-animation. Under reduced motion the whole thing is skipped:
/// the gate opens on the next frame and the app arrives with a plain fade.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sequence = AnimationController(
    vsync: this,
    // A real beat on the lockup before anything moves, then an opening
    // slow enough to watch. The first version ran in 1.25s and read as a
    // flicker — the mark was gone before the eye had settled on it.
    duration: const Duration(milliseconds: 2600),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _sequence.value = 1;
      _open();
    } else {
      unawaited(_sequence.forward().then((_) => _open()));
    }
  }

  /// Lets the router move on. Guarded because the controller can complete
  /// after this screen is gone — a fast session plus a fast finger.
  void _open() {
    if (!mounted) return;
    ref.read(splashGateProvider.notifier).open();
  }

  @override
  void dispose() {
    _sequence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final height = constraints.maxHeight;

          // Sized and placed so the mark lands where the platform splash
          // already drew it: centred, at roughly a third of the width.
          // Any other size or position turns the hand-over into a jump.
          final lockupWidth = (width * 0.58).clamp(180.0, 320.0);
          final lockupHeight = lockupWidth * 1148 / 1024;
          final lockupTop =
              (height - lockupHeight) / 2 - lockupHeight * (markCentre - 0.5);
          final dot = Offset(width / 2, lockupTop + lockupHeight * markCentre);

          return Stack(
            fit: StackFit.expand,
            children: [
              // Flat, not a gradient: it has to equal a single Android
              // colour resource, and a large flat field is also where
              // 8-bit gradient banding shows up worst.
              const ColoredBox(color: AppColors.lightBackground),
              const GrainOverlay(),
              Positioned(
                top: lockupTop,
                left: (width - lockupWidth) / 2,
                width: lockupWidth,
                height: lockupHeight,
                child: AnimatedBuilder(
                  animation: _sequence,
                  builder: (context, child) {
                    final t = _sequence.value;
                    // Leaves by being overtaken rather than by shrinking
                    // away: it holds still and is gone by the time the
                    // disc has passed it.
                    final gone = Curves.easeIn.transform(_curve(t, 0.44, 0.66));
                    return Opacity(
                      opacity: 1 - gone,
                      // The lockup is the only thing on this screen, so
                      // its label has to survive the fade — a fully
                      // transparent Opacity drops semantics by default,
                      // and a screen reader would then announce nothing
                      // at all while the session resolves.
                      alwaysIncludeSemantics: true,
                      child: Transform.scale(
                        scale: 1 + 0.06 * gone,
                        child: child,
                      ),
                    );
                  },
                  child: Image.asset(
                    'assets/brand/logo_full.png',
                    fit: BoxFit.contain,
                    semanticLabel: 'CityMate, Şehir Rehberi',
                  ),
                ),
              ),
              // Above the lockup: the disc is what takes the screen.
              IgnorePointer(
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _sequence,
                    builder: (context, _) => CustomPaint(
                      painter: _OpeningPainter(t: _sequence.value, dot: dot),
                      size: Size(width, height),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Where the mark's optical centre sits inside the 1024x1148 lockup, as a
/// fraction of its height.
///
/// Public because the route that follows has to open from the same point;
/// deriving it twice from two different guesses is how a hand-over drifts
/// a few dozen pixels and stops reading as one move.
const double markCentre = 0.42;

/// Eased 0..1 slice of the master timeline.
double _curve(double t, double start, double end) =>
    ((t - start) / (end - start)).clamp(0.0, 1.0);

/// The dot opening into the brand.
///
/// One disc in the brand gradient, growing from the pin's dot until it
/// covers the frame, with a soft ring running a beat ahead of its edge —
/// the shape a location mark makes when it confirms a point, which is
/// exactly what the pin is doing here.
class _OpeningPainter extends CustomPainter {
  const _OpeningPainter({required this.t, required this.dot});

  final double t;
  final Offset dot;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = _maxReach(size);

    // The ring leaves first and travels faster, so the edge of the move
    // is visible before the fill arrives.
    final lead = Curves.easeOutCubic.transform(_curve(t, 0.30, 0.88));
    if (lead > 0 && lead < 1) {
      canvas.drawCircle(
        dot,
        reach * lead,
        Paint()
          ..color = AppColors.brand.withValues(alpha: 0.28 * (1 - lead))
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    final progress = Curves.easeInOutCubic.transform(_curve(t, 0.40, 1));
    if (progress <= 0) return;

    final radius = reach * progress;
    canvas.drawCircle(
      dot,
      radius,
      Paint()
        ..shader = AppGradients.vertical.createShader(
          Rect.fromCircle(center: dot, radius: radius),
        ),
    );
  }

  /// Distance to the farthest corner, so the disc finishes off-screen
  /// rather than visibly stopping at the frame.
  double _maxReach(Size size) {
    final dx = dot.dx > size.width / 2 ? dot.dx : size.width - dot.dx;
    final dy = dot.dy > size.height / 2 ? dot.dy : size.height - dot.dy;
    return Offset(dx, dy).distance;
  }

  @override
  bool shouldRepaint(_OpeningPainter old) => old.t != t || old.dot != dot;
}
