import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/settings/application/location_controller.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LocationPreferencesPage extends ConsumerWidget {
  const LocationPreferencesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(locationControllerProvider);
    final controller = ref.read(locationControllerProvider.notifier);
    final colors = context.colors;
    final enabled = state.enabled;
    final busy = state.busy || state.saving;
    final unavailable =
        state.access != LocationAccess.granted || state.serviceEnabled != true;
    final message = switch (state) {
      LocationState(saving: true) => 'Kaydediliyor…',
      LocationState(enabled: null, failed: false) =>
        'Konum tercihi yükleniyor…',
      LocationState(busy: true) => 'Konum durumu kontrol ediliyor…',
      LocationState(failed: true) =>
        state.message ?? 'Konum tercihin alınamadı.',
      _ => state.message,
    };
    return SettingsPage(
      title: 'Konum tercihleri',
      emblem: const SettingsCategoryIcon(
        icon: AppIcons.location,
        tint: AppColors.settingsGreen,
      ),
      action: busy || enabled == null
          ? null
          : SettingsHeaderButton(
              label: 'Konum durumunu yenile',
              icon: AppIcons.refresh,
              onPressed: controller.refresh,
            ),
      children: [
        if (enabled != null)
          SettingsGroup(
            title: 'Harita',
            footnote:
                'Yalnızca harita açıkken, verdiğin izne göre yaklaşık veya hassas konumun kullanılır. Konum geçmişi tutulmaz. GPS konumun hesabına gönderilmez.',
            children: [
              SwitchListTile(
                value: enabled,
                onChanged: busy
                    ? null
                    : (value) => controller.setEnabled(value: value),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space2,
                ),
                activeTrackColor: colors.brand,
                activeThumbColor: colors.onBrand,
                title: Text(
                  'Haritada konumumu göster',
                  style: AppTextStyles.body
                      .weighted(FontWeight.w600)
                      .copyWith(color: colors.textPrimary),
                ),
                subtitle: Text(
                  state.guest
                      ? 'Misafirsin. Tercihin yalnızca bu cihazda saklanır.'
                      : 'Tercihin hesabında saklanır.',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        if (message != null)
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              style: AppTextStyles.body.copyWith(
                color: state.failed || state.message != null
                    ? colors.error
                    : colors.textSecondary,
              ),
            ),
          ),
        if (state.failed && !busy)
          TextButton(
            onPressed: controller.refresh,
            child: const Text('Tekrar dene'),
          ),
        if (enabled != null)
          SettingsGroup(
            title: 'Bu cihaz',
            footnote: enabled && !busy && unavailable
                ? 'Tercihin açık ama bu cihazda konumun gösterilemiyor.'
                : null,
            children: [
              SettingsRow(
                label: 'Konum izni',
                value: switch (state.access) {
                  LocationAccess.granted => 'İzin verildi',
                  LocationAccess.denied => 'İzin verilmedi',
                  LocationAccess.blocked => 'Engellendi',
                  LocationAccess.restricted => 'Kısıtlı',
                  LocationAccess.unknown => 'Bilinmiyor',
                },
                subtitle: state.access == LocationAccess.restricted
                    ? 'Telefonundaki kısıtlamalar konum erişimini engelliyor.'
                    : null,
              ),
              SettingsRow(
                label: 'Konum servisi',
                value: switch (state.serviceEnabled) {
                  true => 'Açık',
                  false => 'Kapalı',
                  null => 'Bilinmiyor',
                },
                subtitle: state.serviceEnabled == false
                    ? 'Telefonunda Ayarlar > Konum bölümünden açabilirsin.'
                    : null,
              ),
              if (!busy && state.access == LocationAccess.denied)
                SettingsRow(
                  label: 'İzin ver',
                  onTap: controller.requestPermission,
                ),
              if (!busy && state.access == LocationAccess.blocked)
                SettingsRow(
                  label: 'Uygulama ayarlarını aç',
                  onTap: controller.openSettings,
                ),
            ],
          ),
      ],
    );
  }
}
