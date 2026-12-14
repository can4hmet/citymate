import 'dart:async';

import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/features/auth/application/splash_gate.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The launch screen: the dot in the mark opens, and the app is inside it.
///
/// **The dot is a portal, not a transition effect.** CityMate's mark has a
/// single blue dot at the centre of its pin — the point on the map. From
/// the first frame it moves it is already a window: the first screen is
/// alive behind it, and a band of brand colour rides the opening's edge
/// like the rim of a lens as it widens off the frame. Nothing dissolves
/// into the next screen; you go through the dot into it.
///
/// The screen behind the portal is the real first screen, built and
/// running, not a picture of one — which is why the hand-over that follows
/// can be a plain fade with nothing to hide. It is held inert while it is
/// only scenery: no pointer events, and nothing announced to a screen
/// reader, so the same content does not exist twice for assistive tech.
///
/// Nothing is assembled on the way in, nothing bounces, and no ripple
/// pings outward. A logo drawing itself is a title sequence, and a ripple
/// from a point is what every map app has done since 2013.
///
/// **The ground stays light.** On navy or on the blue gradient the pin's
/// hole fills with the same colour as the stroke around it: the pin
/// vanishes and what is left reads as a lopsided letter. It stays light in
/// both themes — an identity that changes colour with a system setting
/// reads as two different apps.
///
/// **It holds the route until the opening finishes.** The stored session
/// usually resolves in a frame or two, so without [SplashGate] the router
/// would leave mid-animation. Under reduced motion the whole thing is
/// skipped: the gate opens on the next frame and the app arrives plainly.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({this.behind, super.key});

  /// The screen the portal opens onto, built and running behind the
  /// ground. The router supplies it rather than this screen naming it: a
  /// launch screen that imports a specific destination cannot be shown
  /// anywhere else, and cannot be pumped in a test without dragging that
  /// destination's whole provider graph in with it.
  final Widget? behind;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sequence = AnimationController(
    vsync: this,
    // A real pause on the lockup first — long enough to read the name —
    // and then the opening. The pause is most of this number.
    duration: const Duration(milliseconds: 3600),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _sequence.value = 1;
      // Updating the router's gate during build would invalidate its parent.
      WidgetsBinding.instance.addPostFrameCallback((_) => _open());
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

          // **Sized so the mark lands exactly where the platform splash
          // drew it**: same width, same centre. The platform icon is about
          // 31% of the screen wide and vertically centred, and the mark is
          // 59.4% of the lockup's width, so the lockup has to be a little
          // over half the screen and hung from the mark rather than from
          // its own box.
          final lockupWidth = (width * 0.52).clamp(170.0, 300.0);
          final lockupHeight = lockupWidth * 1148 / 1024;
          final lockupTop = height / 2 - lockupHeight * _markCentreY;
          final dot = Offset(
            (width - lockupWidth) / 2 + lockupWidth * _dotX,
            lockupTop + lockupHeight * _markCentreY,
          );
          final dotRadius = lockupWidth * _dotRadius;

          return Stack(
            fit: StackFit.expand,
            children: [
              // What is on the other side. Inert: it must not take taps
              // through the portal, and a screen reader must not find two
              // copies of the same screen.
              if (widget.behind != null)
                ExcludeSemantics(
                  child: IgnorePointer(child: widget.behind),
                ),
              // The ground, with the portal cut through it.
              RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _sequence,
                  builder: (context, _) => CustomPaint(
                    painter: _PortalPainter(
                      t: _sequence.value,
                      dot: dot,
                      dotRadius: dotRadius,
                    ),
                    size: Size(width, height),
                  ),
                ),
              ),
              // Grain belongs to the paper, so it leaves with the ground.
              AnimatedBuilder(
                animation: _sequence,
                builder: (context, child) => Opacity(
                  opacity:
                      1 -
                      Curves.easeIn.transform(
                        _curve(_sequence.value, 0.52, 0.78),
                      ),
                  child: child,
                ),
                child: const GrainOverlay(),
              ),
              Positioned(
                top: lockupTop,
                left: (width - lockupWidth) / 2,
                width: lockupWidth,
                height: lockupHeight,
                child: AnimatedBuilder(
                  animation: _sequence,
                  builder: (context, child) {
                    // Gone before the disc starts growing, not during it.
                    // The lockup's own dot is flat paint at the same spot
                    // the portal opens from; fading it out while the
                    // portal grew (the previous window, 0.50–0.66, inside
                    // the portal's own 0.46–1 growth) let the two overlap
                    // and the flat dot read as lingering inside the live
                    // one. Finishing the fade by 0.46 means there is
                    // nothing left to swallow by the time the portal
                    // moves.
                    final t = _sequence.value;
                    return Opacity(
                      opacity:
                          1 - Curves.easeIn.transform(_curve(t, 0.30, 0.46)),
                      // The lockup is the only thing on this screen at
                      // first, so its label has to survive the fade — a
                      // fully transparent Opacity drops semantics by
                      // default, and a screen reader would then announce
                      // nothing at all while the session resolves.
                      alwaysIncludeSemantics: true,
                      child: child,
                    );
                  },
                  child: Image.asset(
                    'assets/brand/logo_full.png',
                    fit: BoxFit.contain,
                    semanticLabel: 'CityMate, Şehir Rehberi',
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

/// Where the dot actually is inside the 1024x1148 lockup artwork, read off
/// the file rather than estimated: its centre sits at 48.8% of the width
/// and 31.8% of the height, with a radius of 6.8% of the width.
///
/// Guessed values put the opening a visible distance from the dot it is
/// supposed to be growing out of, which is the one thing this animation
/// cannot get wrong.
const double _markCentreY = 0.3179;
const double _dotX = 0.4878;
const double _dotRadius = 0.0679;

/// Eased 0..1 slice of the master timeline.
double _curve(double t, double start, double end) =>
    ((t - start) / (end - start)).clamp(0.0, 1.0);

/// The dot as a window, from the first frame it moves.
///
/// **It never becomes a solid disc.** An earlier version filled the circle
/// with brand colour and only opened it near the end, which meant the
/// whole screen went blue for most of the animation and the app appeared
/// at the last moment. Now the opening is a window from the very first
/// pixel it grows by: what you watch is the app arriving, with a band of
/// brand colour riding its edge like the rim of a lens.
class _PortalPainter extends CustomPainter {
  const _PortalPainter({
    required this.t,
    required this.dot,
    required this.dotRadius,
  });

  final double t;
  final Offset dot;
  final double dotRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final reach = _maxReach(size);

    final outer =
        dotRadius +
        (reach * 1.10 - dotRadius) *
            Curves.easeInOutCubic.transform(_curve(t, 0.46, 1));
    // Proportional rather than fixed: a constant band looks like a hairline
    // once the circle is the size of the screen, and like a thick donut
    // while it is still the size of the dot.
    final rim = (outer * 0.09).clamp(3.0, 22.0);
    final inner = (outer - rim).clamp(0.0, outer);

    canvas
      ..saveLayer(rect, Paint())
      ..drawRect(rect, Paint()..color = AppColors.lightBackground)
      ..drawCircle(
        dot,
        outer,
        Paint()
          ..shader = AppGradients.vertical.createShader(
            Rect.fromCircle(center: dot, radius: outer),
          ),
      );

    if (inner > 0) {
      // Cleared rather than filled, so what shows through is the live
      // screen underneath at full strength.
      canvas.drawCircle(dot, inner, Paint()..blendMode = BlendMode.clear);
    }

    canvas.restore();
  }

  double _maxReach(Size size) {
    final dx = dot.dx > size.width / 2 ? dot.dx : size.width - dot.dx;
    final dy = dot.dy > size.height / 2 ? dot.dy : size.height - dot.dy;
    return Offset(dx, dy).distance;
  }

  @override
  bool shouldRepaint(_PortalPainter old) =>
      old.t != t || old.dot != dot || old.dotRadius != dotRadius;
}
