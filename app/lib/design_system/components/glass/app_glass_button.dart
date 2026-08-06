import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

/// A control that floats over the map.
///
/// This is the shape CLAUDE.md §4 asks for by name: a quick toggle "always
/// reachable on top of the map" for switching between Sokak and Uydu. It
/// is glass because it sits over live map content — the blur keeps the
/// street underneath legible as context while the label stays readable.
///
/// Not a general-purpose button. Anything on a solid background should use
/// `AppButton`, which costs nothing to draw; see [AppGlassSurface] for why
/// blur without something behind it is pure expense.
class AppGlassButton extends StatelessWidget {
  const AppGlassButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    super.key,
    this.selected = false,
    this.frosted = true,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  /// Marks the active choice in a pair of controls, e.g. Sokak vs Uydu.
  final bool selected;
  final bool frosted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = onPressed != null;
    final foreground = !enabled
        ? colors.textTertiary
        : selected
        ? colors.accentStrong
        : colors.textPrimary;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: label,
      child: AppGlassSurface(
        frosted: frosted,
        borderRadius: BorderRadius.circular(AppRadii.chip),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(AppRadii.chip),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: foreground),
                    const SizedBox(width: AppSpacing.half + 2),
                    Text(
                      label,
                      style: context.typography.label.copyWith(
                        color: foreground,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
