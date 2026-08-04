import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shared page-transition builder for every go_router route — a soft
/// fade+scale morph, shortened to near-zero when the system's reduce-motion
/// setting is on (CLAUDE.md §1.5). Reusable as-is for the city selection→
/// map signature zoom transition later (increment 3) instead of inventing a
/// second transition mechanism per feature.
CustomTransitionPage<T> buildAppTransitionPage<T>({
  required LocalKey key,
  required Widget child,
  required bool reducedMotion,
}) {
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
