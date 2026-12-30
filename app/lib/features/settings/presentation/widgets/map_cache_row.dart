import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/components/sheets/app_bottom_sheet.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as maplibre;

enum _Status { idle, clearing, cleared, failed }

final NotifierProvider<_Cache, _Status> _cache =
    NotifierProvider.autoDispose<_Cache, _Status>(_Cache.new);

class _Cache extends Notifier<_Status> {
  @override
  _Status build() => _Status.idle;

  Future<void> clear() async {
    if (state == _Status.clearing) return;
    // Keep the single native operation alive if the page is closed and
    // reopened. Once the page is left, discard completed feedback.
    final pending = ref.keepAlive();
    state = _Status.clearing;
    try {
      // Only unpinned resources. Offline regions share this database.
      await maplibre.clearAmbientCache();
      if (ref.mounted) state = _Status.cleared;
    } on Exception {
      if (ref.mounted) state = _Status.failed;
    } finally {
      pending.close();
    }
  }
}

class MapCacheRow extends ConsumerStatefulWidget {
  const MapCacheRow({super.key});

  @override
  ConsumerState<MapCacheRow> createState() => _MapCacheRowState();
}

class _MapCacheRowState extends ConsumerState<MapCacheRow> {
  bool _confirming = false;

  Future<void> _confirm() async {
    if (_confirming || ref.read(_cache) == _Status.clearing) return;
    _confirming = true;
    try {
      final confirmed = await showAppBottomSheet<bool>(
        context: context,
        builder: (_) => const _CacheSheet(),
      );
      if ((confirmed ?? false) && mounted) {
        await ref.read(_cache.notifier).clear();
      }
    } finally {
      _confirming = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(_cache);
    final (icon, color, message) = switch (status) {
      _Status.idle => (
        AppIcons.storage,
        AppColors.settingsBlue,
        'Geçici harita dosyalarını sil.',
      ),
      _Status.clearing => (
        AppIcons.refresh,
        AppColors.settingsIndigo,
        'Temizleniyor… Bu sayfadan çıkabilirsin.',
      ),
      _Status.cleared => (
        AppIcons.fieldValid,
        AppColors.settingsGreen,
        'Harita önbelleği temizlendi.',
      ),
      _Status.failed => (
        AppIcons.emptyError,
        AppColors.settingsCoral,
        'Önbellek temizlenemedi. Tekrar denemek için dokun.',
      ),
    };
    return Semantics(
      liveRegion: status != _Status.idle,
      child: SettingsRow(
        label: 'Önbelleği temizle',
        subtitle: message,
        icon: icon,
        tint: color,
        onTap: status == _Status.clearing ? null : _confirm,
      ),
    );
  }
}

class _CacheSheet extends StatelessWidget {
  const _CacheSheet();

  // The sheet can still receive an activation while it animates out.
  void _answer(BuildContext context, bool confirmed) {
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.pop(context, confirmed);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              children: [
                if (MediaQuery.textScalerOf(context).scale(19) <= 28) ...[
                  const SettingsCategoryIcon(
                    icon: AppIcons.storage,
                    tint: AppColors.settingsBlue,
                  ),
                  const SizedBox(height: AppSpacing.space1),
                ],
                Semantics(
                  header: true,
                  child: Text(
                    'Harita önbelleği',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body
                        .weighted(FontWeight.w800)
                        .copyWith(
                          fontSize: 19,
                          height: 1.25,
                          letterSpacing: -.5,
                          color: context.colors.textPrimary,
                        ),
                  ),
                ),
                const SizedBox(height: AppSpacing.space1),
                Text(
                  'Geçici dosyalar silinir. İndirdiğin şehirler, oturumun ve '
                  'tercihlerin korunur. Harita için internet gerekebilir.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: context.colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.space3),
        PulseButton(
          label: 'Temizle',
          onPressed: () => _answer(context, true),
        ),
        const SizedBox(height: AppSpacing.half),
        TextButton(
          style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: () => _answer(context, false),
          child: const Text('Vazgeç'),
        ),
      ],
    ),
  );
}
