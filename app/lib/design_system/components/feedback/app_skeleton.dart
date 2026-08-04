import 'package:citymate/core/utils/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Skeleton loading placeholder — CLAUDE.md §1.2/§1.5 explicitly forbid a
/// plain spinning ring; content-shaped bones that crossfade into the real
/// content once it arrives are the required pattern instead.
///
/// Wraps [Skeletonizer], retinted to the app's own elevated-surface/border
/// tokens instead of the package's default gray, so the loading state
/// matches the current theme (dark or light) rather than looking generic.
class AppSkeleton extends StatelessWidget {
  const AppSkeleton({required this.isLoading, required this.child, super.key});

  final bool isLoading;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Skeletonizer(
      enabled: isLoading,
      effect: ShimmerEffect(
        baseColor: colors.elevatedSurface,
        highlightColor: colors.border,
      ),
      child: child,
    );
  }
}
