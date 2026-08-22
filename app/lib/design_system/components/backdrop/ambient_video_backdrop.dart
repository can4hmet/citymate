import 'dart:async';
import 'dart:ui' as ui;

import 'package:citymate/core/utils/performance_tier.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// The moving ground the auth flow stands on: a looping clip, blurred past
/// the point of being readable as footage, under a scrim heavy enough that
/// the type on top never has to compete with it.
///
/// **Why a clip and not a painter.** Every generated backdrop this project
/// tried — drifting colour blobs, a procedural street grid, an animated
/// mesh — had the same tell: the movement was periodic and you could see
/// the period. Ten seconds in you knew what the next ten looked like.
/// Filmed light does not do that, and the price of admitting it is two
/// files in the bundle.
///
/// **It is deliberately hard to describe.** The brief asked for a
/// background that reflects the app "ama aşırı belli etmeyen" — without
/// announcing itself. So the clip arrives under a heavy fixed blur and a
/// scrim: what survives is motion, depth and a slow shift of light. Nobody
/// should be able to say what the video is *of*, and nobody should need to.
///
/// Three ways it steps down, all of them silent:
///
/// * **Reduced motion.** Holds on one frame. That setting exists to stop
///   things moving, and a moving background is the most literal reading of
///   the request on the whole screen.
/// * **A device that cannot keep up.** [PerformanceTier] drops the blur
///   first, then playback (§1.9). The blur goes first because it costs a
///   full-screen GPU pass every frame and is the part nobody looks at.
/// * **Anything at all going wrong.** A missing asset, a codec the device
///   refuses, a platform with no video support: [_Fallback] paints instead
///   and the screen above it never learns the difference.
///
/// While backgrounded the controller is paused — §1.9 rules out burning
/// battery on work nobody is watching.
class AmbientVideoBackdrop extends StatefulWidget {
  const AmbientVideoBackdrop({required this.child, super.key});

  final Widget child;

  @override
  State<AmbientVideoBackdrop> createState() => _AmbientVideoBackdropState();
}

class _AmbientVideoBackdropState extends State<AmbientVideoBackdrop>
    with WidgetsBindingObserver {
  /// Enough to destroy legibility of the footage without turning it into a
  /// flat wash. Fixed, never animated — CLAUDE.md §10 pins blur radii for
  /// the same reason: an animating blur re-uploads the filter every frame.
  static const double _blurSigma = 22;

  static const String _darkAsset = 'assets/backdrop/ambient_dark.mp4';
  static const String _lightAsset = 'assets/backdrop/ambient_light.mp4';

  VideoPlayerController? _controller;
  String? _loadedAsset;
  bool _failed = false;

  /// Set once the first frame is decoded, so the fade from the painted
  /// fallback to the clip runs exactly once rather than on every rebuild.
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    unawaited(_load(isDark ? _darkAsset : _lightAsset));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;
    if (state == AppLifecycleState.resumed) {
      if (_shouldPlay) unawaited(controller.play());
    } else {
      unawaited(controller.pause());
    }
  }

  bool get _shouldPlay {
    if (!mounted) return false;
    if (context.reducedMotion) return false;
    return PerformanceScope.of(context).playsVideo;
  }

  Future<void> _load(String asset) async {
    if (_loadedAsset == asset) return;
    _loadedAsset = asset;

    final previous = _controller;
    // Not awaited before the replacement is built: disposing a controller
    // can take a frame or two on Android, and holding the screen on the
    // fallback for that long reads as a flicker when all that changed was
    // the theme.
    unawaited(previous?.dispose());

    final controller = VideoPlayerController.asset(asset);
    _controller = controller;

    try {
      await controller.initialize();
      if (!mounted || _controller != controller) return;
      await controller.setLooping(true);
      // Muted, always. A background that makes noise is not a background,
      // and a login screen is the last place anyone wants sound.
      await controller.setVolume(0);
      if (_shouldPlay) await controller.play();
      if (!mounted || _controller != controller) return;
      setState(() {
        _ready = true;
        _failed = false;
      });
    } on Object {
      // Deliberately broad. Every failure here has the same answer — paint
      // the fallback — and none of them is worth telling the user about on
      // a screen whose job is to accept a password.
      if (!mounted || _controller != controller) return;
      setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_controller?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tier = PerformanceScope.of(context);
    final controller = _controller;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Playback follows the tier and the accessibility setting, and both can
    // change after the controller is already running.
    if (controller != null && controller.value.isInitialized) {
      if (_shouldPlay && !controller.value.isPlaying) {
        unawaited(controller.play());
      } else if (!_shouldPlay && controller.value.isPlaying) {
        unawaited(controller.pause());
      }
    }

    final showVideo =
        !_failed &&
        _ready &&
        controller != null &&
        controller.value.isInitialized;

    Widget ground = _Fallback(isDark: isDark);
    if (showVideo) {
      Widget video = _CoveredVideo(controller: controller);
      if (tier.blursBackdrop) {
        video = ImageFiltered(
          imageFilter: ui.ImageFilter.blur(
            sigmaX: _blurSigma,
            sigmaY: _blurSigma,
            // Clamped, not the default decal: a decal edge samples
            // transparent black past the bounds and leaves a dark halo
            // down all four sides of the screen.
            tileMode: TileMode.clamp,
          ),
          child: video,
        );
      }
      ground = Stack(
        fit: StackFit.expand,
        children: [
          _Fallback(isDark: isDark),
          // 700ms, not the usual 200. The clip arrives whenever the decoder
          // is ready, which is not a moment the user caused; a quick fade
          // there reads as a glitch, a slow one reads as the screen
          // settling.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOut,
            builder: (context, t, child) => Opacity(opacity: t, child: child),
            child: video,
          ),
        ],
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: ground),
        // The scrim is what makes the rest of the screen possible, and it
        // is sized in contrast terms rather than taste terms. Text on the
        // card sits on the card, but the mark, the footer link and the back
        // control sit directly on this, and they have to clear 4.5:1
        // against the brightest frame the clip ever shows.
        IgnorePointer(child: _Scrim(isDark: isDark)),
        if (tier.drawsGrain) const IgnorePointer(child: _Grain()),
        widget.child,
      ],
    );
  }
}

/// Scales the clip to cover the screen without distorting it.
///
/// [BoxFit.cover] cannot be handed straight to [VideoPlayer], which sizes
/// itself to its parent; the standard shape is a [FittedBox] wrapped around
/// a box of the video's own dimensions.
class _CoveredVideo extends StatelessWidget {
  const _CoveredVideo({required this.controller});

  final VideoPlayerController controller;

  @override
  Widget build(BuildContext context) {
    final size = controller.value.size;
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: VideoPlayer(controller),
      ),
    );
  }
}

/// What the screen looks like before the first frame decodes, and instead
/// of the clip if it never does.
///
/// Not a flat colour: a flat colour under a card with a glowing edge looks
/// like a rendering error. Two off-centre pools of brand light over the
/// void colour give the card something to sit on, and they are the same
/// two colours the clip resolves to once it is blurred — so the crossfade
/// is a change of texture, not of palette.
class _Fallback extends StatelessWidget {
  const _Fallback({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final base = isDark ? AppColors.darkVoid : AppColors.lightVoid;
    return DecoratedBox(
      decoration: BoxDecoration(color: base),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(-0.7, -0.9),
            radius: 1.4,
            colors: [
              AppColors.gradientTop.withValues(alpha: isDark ? 0.30 : 0.24),
              base.withValues(alpha: 0),
            ],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.9, 0.8),
              radius: 1.3,
              colors: [
                AppColors.gradientBottom.withValues(
                  alpha: isDark ? 0.34 : 0.20,
                ),
                base.withValues(alpha: 0),
              ],
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Everything between the moving ground and the interface.
///
/// Three layers, one job each: a flat wash that sets the floor on contrast,
/// a vertical gradient that darkens the top and bottom where the mark and
/// the footer link sit, and a vignette that pulls the eye to the middle
/// where the card is.
class _Scrim extends StatelessWidget {
  const _Scrim({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final base = isDark ? AppColors.darkVoid : AppColors.lightVoid;

    // The light theme needs more, not less. Dark type over a bright moving
    // ground is harder to hold than light type over a dark one, because the
    // clip's own highlights come up to meet it.
    final washOpacity = isDark ? 0.58 : 0.72;
    final edgeOpacity = isDark ? 0.86 : 0.90;

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: base.withValues(alpha: washOpacity)),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                base.withValues(alpha: edgeOpacity),
                base.withValues(alpha: 0),
                base.withValues(alpha: 0),
                base.withValues(alpha: edgeOpacity),
              ],
              stops: const [0, 0.28, 0.62, 1],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 1.1,
              colors: [
                base.withValues(alpha: 0),
                base.withValues(alpha: isDark ? 0.55 : 0.42),
              ],
              stops: const [0.45, 1],
            ),
          ),
        ),
      ],
    );
  }
}

/// A single dust of noise over the whole screen.
///
/// Ported from the `repeating-conic-gradient` overlay Uiverse authors put
/// on neumorphic surfaces (LilaRest's `quick-dragonfly-7`, adamgiebl's
/// `wise-moth-35`), and it is here for the reason it is there: a blurred
/// gradient in 8-bit colour bands, and a little noise breaks the bands up.
class _Grain extends StatelessWidget {
  const _Grain();

  @override
  Widget build(BuildContext context) {
    return const RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _GrainPainter()),
    );
  }
}

class _GrainPainter extends CustomPainter {
  const _GrainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // A fixed lattice rather than random dots: noise regenerated on every
    // repaint crawls, which is far more visible than the banding it was
    // added to hide. Drawn as one path of 1px rects so the whole layer is a
    // single draw call rather than tens of thousands.
    const spacing = 3.0;
    final path = Path();
    for (var y = 0.0; y < size.height; y += spacing) {
      final offset = (y ~/ spacing).isEven ? 0.0 : spacing / 2;
      for (var x = offset; x < size.width; x += spacing) {
        path.addRect(Rect.fromLTWH(x, y, 1, 1));
      }
    }
    canvas.drawPath(path, Paint()..color = const Color(0x0AFFFFFF));
  }

  @override
  bool shouldRepaint(_GrainPainter oldDelegate) => false;
}
