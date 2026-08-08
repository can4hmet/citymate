import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Shown only while the stored session is read out of secure storage —
/// usually a single frame, occasionally a few hundred milliseconds on a
/// cold start when the Keystore has to be woken.
///
/// It carries the one animation this project studied a real reference for
/// by name: Duolingo's owl blinks on its splash, which is a *personality*
/// beat, not decoration — the app introduces itself before it asks
/// anything of you. CityMate's mark has no face to blink, so the
/// equivalent had to be built from what the mark actually is: a location
/// pin. A pin's whole idea is "here" — it drops onto a point and marks it.
/// So the mark drops in with a landing bounce, and the instant it settles,
/// its centre pulses once like a beacon confirming the point — the same
/// gesture Netflix's logo-assembly and McDonald's tray-arrival splashes
/// use (something completes, then confirms it completed), translated into
/// what this specific mark already means.
///
/// Held in one controller and driven by `Interval`s rather than four
/// separate ones: easier to guarantee every stage lands inside the
/// splash's short real lifetime, and trivial to freeze at its finished
/// frame for reduced motion (§1.5) — `_sequence.value = 1` alone leaves
/// mark, glow and wordmark all in their resting state.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sequence = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      _sequence.value = 1;
    } else {
      unawaited(_sequence.forward());
    }
  }

  @override
  void dispose() {
    _sequence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: AppGradients.vertical.colors.last,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(gradient: AppGradients.vertical),
          ),
          const GrainOverlay(),
          Center(
            child: AnimatedBuilder(
              animation: _sequence,
              builder: (context, _) {
                final t = _sequence.value;

                // Stage 1, 0–35%: the mark drops from above and settles
                // with a small overshoot, easeOutBack's own "landing" —
                // exactly the motion picked because the mark is a pin.
                final dropT = const Interval(
                  0,
                  0.35,
                  curve: Curves.easeOutBack,
                ).transform(t);
                final markScale = 0.6 + 0.4 * dropT;
                final markOffsetY = (1 - dropT) * -48;

                // Stage 2, 0.32–0.82%: two beacon pulses centred on the
                // mark, confirming the point it just landed on. A plain
                // sine wave through an Interval, not a repeating
                // AnimationController — it has to run exactly twice and
                // then hold still, which a repeat count does not give you
                // as directly as reading one curve at two points.
                final pulseWindow = const Interval(
                  0.32,
                  0.82,
                ).transform(t);
                final pulse =
                    pulseWindow > 0 && pulseWindow < 1
                        ? (math.sin(pulseWindow * math.pi * 2) + 1) / 2
                        : 0.0;

                // Stage 3, 0.45–0.7: the wordmark fades and lifts in.
                final wordmarkT = const Interval(
                  0.45,
                  0.7,
                  curve: Curves.easeOutCubic,
                ).transform(t);

                // Stage 4, 0.62–1.0: one shimmer sweep across the settled
                // wordmark — a single pass, never a loop.
                final shimmerT = const Interval(
                  0.62,
                  1,
                  curve: Curves.easeInOut,
                ).transform(t);

                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 168,
                      height: 168,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // The beacon glow sits behind the mark and
                          // breathes outward from its centre dot.
                          Opacity(
                            opacity: 0.55 * pulse,
                            child: Container(
                              width: 96 + 40 * pulse,
                              height: 96 + 40 * pulse,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppGradients.glow,
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(0, markOffsetY),
                            child: Transform.scale(
                              scale: markScale,
                              child: Image.asset(
                                'assets/brand/mark.png',
                                width: 132,
                                height: 132,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Opacity(
                      opacity: wordmarkT,
                      child: Transform.translate(
                        offset: Offset(0, (1 - wordmarkT) * 10),
                        child: ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (bounds) {
                            // A bright band sweeping left to right once —
                            // `dx` runs the highlight from off the left
                            // edge to off the right over the shimmer
                            // window, rather than the gradient just fading
                            // in place.
                            final dx = -1 + shimmerT * 3;
                            return LinearGradient(
                              begin: Alignment(dx - 0.3, 0),
                              end: Alignment(dx + 0.3, 0),
                              colors: [
                                colors.onBrand,
                                Colors.white,
                                colors.onBrand,
                              ],
                            ).createShader(bounds);
                          },
                          child: Text(
                            'CityMate',
                            style: AppTextStyles.display.copyWith(
                              color: colors.onBrand,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space1),
                    Opacity(
                      opacity: wordmarkT * 0.85,
                      child: Text(
                        'ŞEHİR REHBERİ',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.onBrand,
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
