import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

/// The transition every pushed route uses.
///
/// **Two implementations, because "go back" is not one gesture.** Every
/// platform has taught its users a way out of a screen and they are not the
/// same way:
///
/// * On **iOS** it is a drag from the left edge, and it is not decoration —
///   an iPhone has no back button, so a screen without it is a screen you
///   can only leave by finding a control. `CupertinoPage` brings the real
///   thing: the interactive pop, the parallax on the page underneath, and
///   the rubber-banding when a drag is abandoned. None of that is
///   reproducible with a `CustomTransitionPage`, and an approximation of a
///   system gesture is worse than not having it — it feels broken rather
///   than absent.
///
/// * On **Android** it is the system back gesture and button, which the
///   Navigator already answers. What it needed was the manifest flag that
///   turns on predictive back (see `AndroidManifest.xml`), so the gesture
///   previews the screen behind it instead of cutting to it.
///
/// So iOS gets its own page and everything else keeps the app's own soft
/// fade-and-scale, shortened to near-zero when the system's reduce-motion
/// setting is on (CLAUDE.md §1.5).
Page<T> buildAppTransitionPage<T>({
  required LocalKey key,
  required Widget child,
  required bool reducedMotion,
}) {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return CupertinoPage<T>(key: key, child: child);
  }

  final duration = reducedMotion
      ? const Duration(milliseconds: 1)
      : const Duration(milliseconds: 320);

  return CustomTransitionPage<T>(
    key: key,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: child,
        ),
      );
    },
  );
}
