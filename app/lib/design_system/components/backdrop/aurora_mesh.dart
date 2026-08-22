import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A full-screen mesh of coloured light, drifting.
///
/// Five soft blobs on independent orbits over a base wash. No blur filter
/// and no `saveLayer`: each blob is a `RadialGradient` shader whose alpha
/// runs to zero at its own edge, which is what makes the overlaps read as
/// one continuous field rather than five circles. That matters for §1.9 —
/// this is the one thing painting every frame while someone reads a form,
/// so it has to cost about as much as a gradient fill, which it does.
///
/// **Two palettes, not one recoloured.** The light mesh is high-key and
/// held inside the mark's own cyan-to-indigo sweep: the form floating on
/// it is a near-white glass panel, so the ground has to stay light enough
/// for the panel to read as *lighter still*, and quiet enough that it is
/// the panel being looked at. The dark mesh runs violet through magenta
/// into indigo and cyan — saturated, but at a lightness where white text
/// on a dark panel keeps its contrast. Tinting one palette toward the
/// other would give a washed-out dark mode and a muddy light one.
///
/// **The motion has to be visible or it is not worth painting.** The first
/// version ran one orbit over ninety seconds, which works out at roughly a
/// tenth of a degree per frame: technically animated, indistinguishable
/// from a still image. The blobs now travel far enough and fast enough
/// that the colour under the panel is plainly different from one glance to
/// the next, which is the entire reason this surface exists.
///
/// Still one finite pass rather than `repeat()`: it runs for a minute and
/// a quarter, longer than anyone spends signing in, then stops instead of
/// painting a frame every 16ms forever (§1.9). A widget test can settle.
class AuroraMesh extends StatefulWidget {
  const AuroraMesh({super.key});

  @override
  State<AuroraMesh> createState() => _AuroraMeshState();
}

class _AuroraMeshState extends State<AuroraMesh>
    with SingleTickerProviderStateMixin {
  late final AnimationController _drift = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 75),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      // A quarter in, where the composition happens to sit best — not
      // zero, which is the one frame that reads as "not started yet".
      _drift.value = 0.25;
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
    final dark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _drift,
        builder: (context, _) => CustomPaint(
          painter: _MeshPainter(phase: _drift.value, dark: dark),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// One blob: a hue, where it starts, how fast and how far it wanders, and
/// how large it is relative to the screen.
class _Blob {
  const _Blob({
    required this.color,
    required this.origin,
    required this.radius,
    required this.speed,
    required this.sweep,
    required this.opacity,
  });

  final Color color;
  final Offset origin;

  /// As a fraction of the screen's longest side.
  final double radius;

  /// Orbits per full pass. Deliberately non-integer and mutually
  /// non-repeating, so the five never return to the same arrangement.
  ///
  /// Six to fifteen over the 75-second pass, which puts one circuit at
  /// five to twelve seconds: unmistakably moving at a glance, still slow
  /// enough never to pull the eye off the form in front of it.
  final double speed;

  /// How far it wanders from [origin], as a fraction of the screen.
  final Offset sweep;

  final double opacity;
}

const _lightBase = Color(0xFFEDF2FB);
const _darkBase = Color(0xFF0A0716);

/// **The light mesh is the brand's own hue range, not a pastel rainbow.**
/// The first version ran cyan, candy pink, lilac and butter yellow at
/// almost full strength: five hues spread right around the wheel, most of
/// them warm, none of them CityMate's. Under a white glass panel it read
/// as a phone wallpaper — the sign-in screen looked like it belonged to a
/// different product than the blue-gradient mark sitting in the middle of
/// it — and §10 is explicit that colour outside the brand and the map is
/// not decoration.
///
/// So this stays inside the mark's own sweep (cyan → blue → indigo) with
/// one soft teal for depth, and it sits at roughly half the strength it
/// did. Half-strength is not timidity: the panel over it is near-white, so
/// what the ground has to be is *quieter than the panel*, and a pastel at
/// 0.9 is not quiet. The motion is unchanged and is still plainly visible
/// — moving colour reads at far lower saturation than static colour does.
const _lightBlobs = <_Blob>[
  _Blob(
    color: Color(0xFF6FC6F2),
    origin: Offset(0.18, 0.16),
    radius: 0.78,
    speed: 11,
    sweep: Offset(0.34, 0.26),
    opacity: 0.44,
  ),
  _Blob(
    color: Color(0xFF93B4F5),
    origin: Offset(0.86, 0.24),
    radius: 0.70,
    speed: 8.3,
    sweep: Offset(0.30, 0.30),
    opacity: 0.40,
  ),
  _Blob(
    color: Color(0xFFAFAEEE),
    origin: Offset(0.24, 0.78),
    radius: 0.82,
    speed: 13.7,
    sweep: Offset(0.32, 0.24),
    opacity: 0.36,
  ),
  _Blob(
    color: Color(0xFF7FD6CE),
    origin: Offset(0.80, 0.86),
    radius: 0.66,
    speed: 9.4,
    sweep: Offset(0.28, 0.28),
    opacity: 0.34,
  ),
  _Blob(
    color: Color(0xFF5C9CEE),
    origin: Offset(0.52, 0.50),
    radius: 0.60,
    speed: 6.1,
    sweep: Offset(0.38, 0.34),
    opacity: 0.32,
  ),
];

const _darkBlobs = <_Blob>[
  // **Five hues, none of them loud.** The first dark palette was two deep
  // crimsons against a teal, and the crimson took over: the screen read as
  // a warning rather than as a surface, and two colours doing all the work
  // left it flat wherever they were not. This runs violet through magenta
  // into indigo and cyan, with one warm rose kept small and dim enough to
  // warm a corner rather than claim one.
  _Blob(
    color: Color(0xFF7A4BD8),
    origin: Offset(0.20, 0.18),
    radius: 0.86,
    speed: 12.2,
    sweep: Offset(0.30, 0.26),
    opacity: 0.88,
  ),
  _Blob(
    color: Color(0xFFC154C7),
    origin: Offset(0.84, 0.26),
    radius: 0.68,
    speed: 7.6,
    sweep: Offset(0.28, 0.30),
    opacity: 0.66,
  ),
  _Blob(
    color: Color(0xFF2B3F9E),
    origin: Offset(0.16, 0.72),
    radius: 0.92,
    speed: 10.4,
    sweep: Offset(0.32, 0.26),
    opacity: 0.90,
  ),
  _Blob(
    color: Color(0xFF1F8FA8),
    origin: Offset(0.88, 0.80),
    radius: 0.62,
    speed: 14.3,
    sweep: Offset(0.26, 0.24),
    opacity: 0.62,
  ),
  _Blob(
    color: Color(0xFFB05A86),
    origin: Offset(0.52, 0.52),
    radius: 0.58,
    speed: 8.8,
    sweep: Offset(0.34, 0.30),
    opacity: 0.46,
  ),
];

class _MeshPainter extends CustomPainter {
  const _MeshPainter({required this.phase, required this.dark});

  final double phase;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final blobs = dark ? _darkBlobs : _lightBlobs;

    canvas.drawRect(rect, Paint()..color = dark ? _darkBase : _lightBase);

    for (final blob in blobs) {
      final t = phase * blob.speed * math.pi * 2;
      final centre = Offset(
        size.width * (blob.origin.dx + blob.sweep.dx * math.cos(t)),
        size.height * (blob.origin.dy + blob.sweep.dy * math.sin(t * 0.83)),
      );
      final radius = size.longestSide * blob.radius;

      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              blob.color.withValues(alpha: blob.opacity),
              blob.color.withValues(alpha: blob.opacity * 0.55),
              blob.color.withValues(alpha: 0),
            ],
            // Held near full strength through the middle, then dropped
            // off a long tail: a linear falloff leaves a visible disc edge
            // wherever two blobs overlap.
            stops: const [0, 0.42, 1],
          ).createShader(Rect.fromCircle(center: centre, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(_MeshPainter old) =>
      old.phase != phase || old.dark != dark;
}
