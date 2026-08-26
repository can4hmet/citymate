import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// The picker's one real control, docked at the bottom of the map.
///
/// **It used to be a slab across the top**, and that was the fault behind
/// half the screenshot this replaces: a full-width glass panel with a title,
/// two bare icons and a search pill inside it, covering 132pt of the country
/// — including İstanbul — and reading as a pill nested inside a pill.
///
/// Bottom, because that is where a thumb is and because every map product
/// worth copying arrived at the same answer: Apple Maps, Google Maps and
/// Citymapper all dock search at the bottom and leave the map whole. The top
/// of this screen now carries two small pills and nothing else.
///
/// **Colour lives here and almost nowhere else on the screen.** The map is
/// deliberately one material — 81 provinces in one tone, so the single open
/// city is the only thing that stands out. That leaves the interface flat
/// unless something carries the brand, so the dock does: a two-pixel
/// gradient hairline along its top edge, the same three stops as the mark
/// itself. One gradient on the screen, which is the limit §10 sets.
class CitySearchDock extends StatelessWidget {
  const CitySearchDock({
    required this.controller,
    required this.onChanged,
    required this.listMode,
    required this.onModeChanged,
    super.key,
    this.focusNode,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool listMode;
  final ValueChanged<bool> onModeChanged;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final still = context.reducedMotion;

    final dock = AppGlassSurface(
      borderRadius: BorderRadius.circular(AppRadii.cardLarge),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // The brand, as an edge. A gradient this thin cannot be mistaken
          // for a surface, which is the point: it marks the control without
          // competing with the map behind it.
          const _BrandEdge(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space2,
              AppSpacing.space1 + 2,
              AppSpacing.space1,
              AppSpacing.space1 + 2,
            ),
            child: Row(
              children: [
                Icon(AppIcons.search, size: 20, color: colors.textTertiary),
                const SizedBox(width: AppSpacing.space1 + 4),
                Expanded(
                  child: TextField(
                    controller: controller,
                    focusNode: focusNode,
                    onChanged: onChanged,
                    textInputAction: TextInputAction.search,
                    style: AppTextStyles.body.copyWith(
                      color: colors.textPrimary,
                    ),
                    cursorColor: colors.brand,
                    decoration: InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      hintText: 'İl arayın',
                      hintStyle: AppTextStyles.body.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, child) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return Semantics(
                      button: true,
                      label: 'Aramayı temizle',
                      child: InkWell(
                        onTap: () {
                          controller.clear();
                          onChanged('');
                        },
                        borderRadius: BorderRadius.circular(AppRadii.pill),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Icon(
                            AppIcons.clearSearch,
                            size: 18,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  },
                ),
                _ModeToggle(listMode: listMode, onChanged: onModeChanged),
              ],
            ),
          ),
        ],
      ),
    );

    if (still) return dock;
    // Arrives from below rather than appearing. 340ms and a soft curve —
    // the control settles onto the map instead of being switched on.
    return dock
        .animate()
        .fadeIn(duration: 260.ms, curve: Curves.easeOut)
        .slideY(begin: 0.35, end: 0, duration: 340.ms, curve: Curves.easeOutCubic);
  }
}

/// Two pixels of the brand gradient, across the top of the dock.
class _BrandEdge extends StatelessWidget {
  const _BrandEdge();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 2.5,
      width: double.infinity,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppGradients.horizontal,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.cardLarge),
          ),
        ),
      ),
    );
  }
}

/// Map or list, as one control rather than two buttons.
///
/// The icon shows what tapping it will give you, which is the convention
/// people already read. It carries the brand when the list is open, so the
/// screen always says which of the two you are looking at.
class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.listMode, required this.onChanged});

  final bool listMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final still = context.reducedMotion;

    return Semantics(
      button: true,
      label: listMode ? 'Harita görünümüne geç' : 'Liste görünümüne geç',
      child: InkWell(
        onTap: () => onChanged(!listMode),
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: AnimatedContainer(
          duration: still ? Duration.zero : 220.ms,
          curve: Curves.easeOut,
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: listMode ? colors.brand : colors.surfaceMuted,
          ),
          child: Icon(
            listMode ? AppIcons.viewMap : AppIcons.viewList,
            size: 20,
            color: listMode ? colors.onBrand : colors.textSecondary,
          ),
        ),
      ),
    );
  }
}
