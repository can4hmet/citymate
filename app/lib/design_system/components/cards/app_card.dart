import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

enum AppCardVariant { elevated, outlined }

/// The single card surface used everywhere — a soft custom shadow for
/// [AppCardVariant.elevated] instead of Material's default elevation, and a
/// themed border for [AppCardVariant.outlined]. Optional [onTap] makes it
/// interactive with a proper ≥44px-friendly ripple; omitting it renders a
/// plain, non-interactive surface (no dead ripple on static cards).
///
/// [accentColor], when set, adds a thin color bar along the card's top edge
/// and a second, tinted glow shadow beneath the neutral one — a dimensional
/// layering technique (two shadow depths, one colored) rather than a flat
/// single drop shadow. Used to give repeated card grids individual identity
/// without introducing a new decorative palette (the accent is expected to
/// come from the app's own semantic/category colors).
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.variant = AppCardVariant.elevated,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.space2),
    this.accentColor,
  });

  final Widget child;
  final AppCardVariant variant;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = BorderRadius.circular(AppRadii.card);
    final accent = accentColor;

    final decoration = BoxDecoration(
      color: colors.surface,
      borderRadius: radius,
      border: Border.all(
        color: colors.border,
        width: variant == AppCardVariant.outlined ? 1.5 : 1,
      ),
      boxShadow: variant == AppCardVariant.elevated
          ? [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.24),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
              if (accent != null)
                BoxShadow(
                  color: accent.withValues(alpha: 0.22),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
            ]
          : null,
    );

    final content = Padding(padding: padding, child: child);

    final body = accent == null
        ? content
        : Stack(
            children: [
              content,
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  key: const ValueKey('app-card-accent-bar'),
                  height: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.only(
                      topLeft: radius.topLeft,
                      topRight: radius.topRight,
                    ),
                    gradient: LinearGradient(
                      colors: [accent, accent.withValues(alpha: 0.35)],
                    ),
                  ),
                ),
              ),
            ],
          );

    if (onTap == null) {
      return ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(decoration: decoration, child: body),
      );
    }

    return Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: DecoratedBox(decoration: decoration, child: body),
      ),
    );
  }
}
