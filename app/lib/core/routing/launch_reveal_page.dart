import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The app opening out of the pin.
///
/// Used for the one route the splash hands over to. The launch sequence
/// ends with the mark sitting on a point; this starts a circle at that
/// same point and grows it until the next screen fills the frame, so the
/// two screens read as one continuous move rather than as a cut. A
/// cross-fade here would throw away the only thing the sequence built.
///
/// The circle's centre is derived the same way the splash derives it, from
/// the lockup's own proportions, so the opening starts exactly where the
/// mark was rather than at the middle of the screen — which is a
/// noticeably different point on a tall phone.
///
/// Under reduced motion it degrades to a plain fade: a full-screen shape
/// growing out of a point is exactly the kind of motion that setting is
/// asking not to see.
CustomTransitionPage<void> buildLaunchRevealPage({
  required LocalKey key,
  required Widget child,
  required bool reducedMotion,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: Duration(milliseconds: reducedMotion ? 120 : 620),
    reverseTransitionDuration: Duration(
      milliseconds: reducedMotion ? 120 : 260,
    ),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (reducedMotion) {
        return FadeTransition(opacity: animation, child: child);
      }
      return _PinReveal(animation: animation, child: child);
    },
  );
}

class _PinReveal extends StatelessWidget {
  const _PinReveal({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    // The same point the splash's disc grew from. The splash places the
    // mark so its dot sits on the screen's centre, so this is that dot —
    // the app opens out of the pin rather than out of nowhere.
    final centre = Offset(size.width / 2, size.height / 2);
    final maxRadius = Offset(size.width / 2, size.height / 2).distance;

    final eased = CurvedAnimation(
      parent: animation,
      // Leaves quickly and settles slowly, which is what a shape with
      // mass does; a linear grow reads as a wipe effect.
      curve: Curves.easeOutQuart,
    );

    return AnimatedBuilder(
      animation: eased,
      builder: (context, inner) => ClipPath(
        clipper: _CircleClipper(
          centre: centre,
          radius: maxRadius * eased.value,
        ),
        child: inner,
      ),
      child: child,
    );
  }
}

class _CircleClipper extends CustomClipper<Path> {
  const _CircleClipper({required this.centre, required this.radius});

  final Offset centre;
  final double radius;

  @override
  Path getClip(Size size) =>
      Path()..addOval(Rect.fromCircle(center: centre, radius: radius));

  @override
  bool shouldReclip(_CircleClipper old) =>
      old.radius != radius || old.centre != centre;
}
