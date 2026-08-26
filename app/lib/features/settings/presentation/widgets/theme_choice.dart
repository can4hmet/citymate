import 'dart:async';

import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Light, dark or whatever the phone says — as one control.
///
/// **This is the setting §10 promised and the app did not have.** The theme
/// could be chosen once, in the first-run flow, and then never again: the
/// document said "Ayarlar → Görünüm'den her zaman değiştirilebilir" and
/// there was no such row. It is three options, so it is a segmented control
/// rather than a switch — a two-state switch cannot say "follow the system",
/// which is the value the app actually starts on.
///
/// The selected pill slides between the three rather than blinking from one
/// to the next; the mechanism is the one every good CSS toggle uses (a
/// single moving indicator behind static labels), and it is what makes the
/// control read as one thing with three positions instead of three buttons.
class ThemeChoice extends ConsumerWidget {
  const ThemeChoice({super.key});

  static const _options = <(ThemeMode, String, IconData)>[
    (ThemeMode.light, 'Açık', AppIcons.themeLight),
    (ThemeMode.dark, 'Koyu', AppIcons.themeDark),
    (ThemeMode.system, 'Sistem', AppIcons.themeSystem),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final still = context.reducedMotion;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mode = ref.watch(themeModeControllerProvider);
    final index = _options.indexWhere((option) => option.$1 == mode);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space2,
        AppSpacing.space2 - 2,
        AppSpacing.space2,
        AppSpacing.space2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(AppIcons.appearance, size: 16, color: colors.textSecondary),
              const SizedBox(width: AppSpacing.space1),
              Text(
                'Tema',
                style: AppTextStyles.body.copyWith(color: colors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space1 + 4),
          LayoutBuilder(
            builder: (context, constraints) {
              final slot = constraints.maxWidth / _options.length;
              return SizedBox(
                height: 46,
                child: Stack(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: colors.surfaceMuted.withValues(
                          alpha: isDark ? 0.7 : 0.9,
                        ),
                        borderRadius: BorderRadius.circular(
                          AppRadii.control - 2,
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                    AnimatedPositioned(
                      duration: still
                          ? Duration.zero
                          : const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      left: slot * index + 3,
                      top: 3,
                      width: slot - 6,
                      height: 40,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppGradients.vertical,
                          borderRadius: BorderRadius.circular(
                            AppRadii.control - 5,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (final option in _options)
                          Expanded(
                            child: _Option(
                              label: option.$2,
                              icon: option.$3,
                              selected: option.$1 == mode,
                              onTap: () {
                                unawaited(HapticFeedback.selectionClick());
                                unawaited(
                                  ref
                                      .read(
                                        themeModeControllerProvider.notifier,
                                      )
                                      .setThemeMode(option.$1),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final still = context.reducedMotion;
    final tint = selected ? colors.onBrand : colors.textSecondary;

    return Semantics(
      button: true,
      selected: selected,
      label: '$label tema',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedDefaultTextStyle(
          duration: still ? Duration.zero : const Duration(milliseconds: 200),
          style: AppTextStyles.labelSmall.copyWith(color: tint),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  duration: still
                      ? Duration.zero
                      : const Duration(milliseconds: 260),
                  curve: Curves.easeOutBack,
                  scale: selected ? 1.1 : 1,
                  child: Icon(icon, size: 15, color: tint),
                ),
                const SizedBox(width: AppSpacing.half + 2),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
