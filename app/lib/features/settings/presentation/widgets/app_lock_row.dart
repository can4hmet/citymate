import 'package:citymate/core/auth/app_lock_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AppLockRow extends ConsumerWidget {
  const AppLockRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(appLockControllerProvider);
    final colors = context.colors;
    final disabled =
        lock.busy || lock.loading || lock.readFailed || lock.locked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          value: lock.enabled,
          onChanged: disabled
              ? null
              : (value) => ref
                    .read(appLockControllerProvider.notifier)
                    .setEnabled(value: value),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space2,
          ),
          activeTrackColor: colors.brand,
          activeThumbColor: colors.onBrand,
          title: Text(
            'Uygulama kilidi',
            style: AppTextStyles.body
                .weighted(FontWeight.w600)
                .copyWith(
                  color: colors.textPrimary,
                ),
          ),
          subtitle: Text(
            'Bu cihazda CityMate’i açarken ve uygulamaya dönerken biyometrik doğrulama veya ekran kilidi kullan.',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textSecondary,
              height: 1.4,
            ),
          ),
        ),
        if (lock.message case final message?)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space2,
              0,
              AppSpacing.space2,
              AppSpacing.space1,
            ),
            child: Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: AppTextStyles.bodySmall.copyWith(color: colors.error),
              ),
            ),
          ),
      ],
    );
  }
}
