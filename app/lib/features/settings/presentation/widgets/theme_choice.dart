import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ThemeChoice extends ConsumerWidget {
  const ThemeChoice({super.key});

  static const _options = <(ThemeMode, String, IconData)>[
    (ThemeMode.light, 'Açık', AppIcons.themeLight),
    (ThemeMode.dark, 'Koyu', AppIcons.themeDark),
    (ThemeMode.system, 'Sistem', AppIcons.themeSystem),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeControllerProvider);
    return SettingsGroup(
      title: 'Tema',
      children: [
        for (final (value, label, icon) in _options)
          SettingsRow(
            label: label,
            icon: icon,
            selected: mode == value,
            onTap: () => ref
                .read(themeModeControllerProvider.notifier)
                .setThemeMode(value),
          ),
      ],
    );
  }
}
