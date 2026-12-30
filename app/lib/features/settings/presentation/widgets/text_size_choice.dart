import 'dart:async';

import 'package:citymate/core/theme/text_size_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TextSizeChoice extends ConsumerStatefulWidget {
  const TextSizeChoice({super.key});

  @override
  ConsumerState<TextSizeChoice> createState() => _TextSizeChoiceState();
}

class _TextSizeChoiceState extends ConsumerState<TextSizeChoice> {
  static const _options = <(AppTextSize, String, String?)>[
    (AppTextSize.system, 'Sistem', null),
    (AppTextSize.large, 'Büyük', '+%10'),
    (AppTextSize.larger, 'Daha büyük', '+%20'),
  ];

  AppTextSize? _saving;
  AppTextSize? _failed;

  Future<void> _save(BuildContext row, AppTextSize size) async {
    final previous = ref.read(textSizeProvider);
    if (_saving != null || previous == size) return;
    setState(() {
      _saving = size;
      _failed = null;
    });
    final saved = await ref.read(textSizeProvider.notifier).save(size);
    if (!mounted) return;
    setState(() {
      _saving = null;
      if (!saved) _failed = size;
    });
    // The groups above this one can wrap onto extra lines after a resize.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!row.mounted || ModalRoute.isCurrentOf(row) != true) return;
      unawaited(
        Scrollable.ensureVisible(
          row,
          alignmentPolicy: size.factor < previous.factor && saved
              ? ScrollPositionAlignmentPolicy.keepVisibleAtStart
              : ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(textSizeProvider);
    final colors = context.colors;
    return SettingsGroup(
      title: 'Yazı boyutu',
      footnote:
          'Cihazındaki yazı boyutunu temel alır. Seçimin yalnızca CityMate’i etkiler.',
      children: [
        ColoredBox(
          color: colors.accent.withValues(alpha: .08),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space2),
            child: Row(
              children: [
                Icon(AppIcons.exploreCity, color: colors.accent, size: 20),
                const SizedBox(width: AppSpacing.space1 + AppSpacing.half),
                Expanded(
                  child: Text(
                    'Yakınındaki yerleri keşfet',
                    style: AppTextStyles.body.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        for (final (size, label, value) in _options)
          Builder(
            builder: (row) => Semantics(
              liveRegion: true,
              child: SettingsRow(
                label: label,
                value: value,
                selected: selected == size,
                subtitle: _failed == size
                    ? 'Yazı boyutu kaydedilemedi. Tekrar dokun.'
                    : _saving == size
                    ? 'Kaydediliyor…'
                    : null,
                onTap: _saving == null ? () => _save(row, size) : null,
              ),
            ),
          ),
      ],
    );
  }
}
