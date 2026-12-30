import 'package:citymate/core/theme/contrast_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HighContrastRow extends ConsumerStatefulWidget {
  const HighContrastRow({super.key});

  @override
  ConsumerState<HighContrastRow> createState() => _HighContrastRowState();
}

class _HighContrastRowState extends ConsumerState<HighContrastRow> {
  bool _saving = false;
  bool _failed = false;

  Future<void> _save(bool enabled) async {
    if (_saving || MediaQuery.highContrastOf(context)) return;
    setState(() {
      _saving = true;
      _failed = false;
    });
    final saved = await ref
        .read(contrastModeProvider.notifier)
        .save(
          enabled ? ContrastMode.enhanced : ContrastMode.system,
        );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _failed = !saved;
    });
  }

  @override
  Widget build(BuildContext context) {
    const label = 'Yüksek kontrast';
    if (MediaQuery.highContrastOf(context)) {
      return const SettingsRow(
        label: label,
        value: 'Açık',
        subtitle: 'Telefonun erişilebilirlik ayarını izler.',
      );
    }
    final colors = context.colors;
    return Semantics(
      liveRegion: _saving || _failed,
      child: SwitchListTile(
        value: ref.watch(contrastModeProvider) == ContrastMode.enhanced,
        onChanged: _saving ? null : _save,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
        ),
        title: Text(
          label,
          style: AppTextStyles.body
              .weighted(FontWeight.w600)
              .copyWith(
                color: colors.textPrimary,
              ),
        ),
        subtitle: Text(
          _failed
              ? 'Yüksek kontrast kaydedilemedi. Tekrar dokun.'
              : _saving
              ? 'Kaydediliyor…'
              : 'Yazıları ve çizgileri daha net gösterir.',
          style: AppTextStyles.bodySmall.copyWith(
            color: _failed ? colors.error : colors.textSecondary,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}
