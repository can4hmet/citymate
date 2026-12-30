import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/onboarding/presentation/widgets/premium_map.dart';
import 'package:citymate/features/premium/application/premium_access_provider.dart';
import 'package:citymate/features/premium/data/premium_repository.dart';
import 'package:citymate/features/premium/domain/premium_access.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:citymate/features/settings/presentation/screens/notification_pages.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PremiumSection extends ConsumerWidget {
  const PremiumSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    if (session is AuthGuest) {
      return _PremiumCard(
        'Üyeliğini görüntüle',
        action: SettingsRow(
          label: 'Giriş yapın',
          onTap: () => openSignIn(context),
        ),
      );
    }
    if (!canReadPremium(session)) {
      return const _PremiumCard('Hesap doğrulaması gerekli');
    }
    return ref
        .watch(premiumAccessProvider)
        .when(
          skipLoadingOnRefresh: false,
          skipLoadingOnReload: false,
          loading: () => const _PremiumCard('Üyelik kontrol ediliyor…'),
          error: (_, _) => _PremiumCard(
            'Üyelik bilgisi alınamadı.',
            action: SettingsRow(
              label: 'Tekrar dene',
              icon: AppIcons.refresh,
              onTap: () => ref.invalidate(premiumAccessProvider),
            ),
          ),
          data: (access) => _PremiumCard(
            switch (access.status) {
              PremiumStatus.free => 'Ücretsiz plan',
              PremiumStatus.scheduled => 'Başlangıç planlandı',
              PremiumStatus.active => 'Üyeliğin aktif',
              PremiumStatus.expired => 'Üyelik süresi doldu',
              PremiumStatus.revoked => 'Erişim geri alındı',
            },
            access: access,
            action: access.status != PremiumStatus.active
                ? null
                : SettingsRow(
                    label: 'Fiyat ve menü takibi',
                    icon: AppIcons.notification,
                    onTap: () =>
                        _openPricePreferences(context, ref, session.sessionKey),
                  ),
          ),
        );
  }

  Future<void> _openPricePreferences(
    BuildContext context,
    WidgetRef ref,
    Object sessionKey,
  ) async {
    if (!context.mounted) return;
    final current = ref.read(authControllerProvider);
    if (!identical(sessionKey, current.sessionKey) ||
        !canReadPremium(current)) {
      return;
    }
    final latest = ref.read(premiumAccessProvider);
    if (latest.isLoading ||
        latest.asData?.value.status != PremiumStatus.active) {
      return;
    }
    await openNotificationChannels(context, NoticeTopic.price, sessionKey);
  }
}

class _PremiumCard extends StatelessWidget {
  const _PremiumCard(this.status, {this.access, this.action});

  final String status;
  final PremiumAccess? access;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final dates = switch (access?.status) {
      PremiumStatus.active || PremiumStatus.scheduled => [
        ('Başlangıç', access!.startsAt!),
        ('Bitiş', access!.expiresAt!),
      ],
      PremiumStatus.expired => [('Bitiş', access!.expiresAt!)],
      PremiumStatus.revoked => [('Geri alınma', access!.revokedAt!)],
      PremiumStatus.free || null => const <(String, DateTime)>[],
    };
    return SettingsGroup(
      footnote: [
        if (dates.isNotEmpty)
          'Saatler cihazının saat dilimine göre gösterilir.',
        'Uygulama içi satın alma henüz açık değil.',
      ].join(' '),
      children: [
        _Crest(status),
        for (final (title, date) in dates)
          SettingsRow(label: title, value: _local(date)),
        ?action,
      ],
    );
  }

  String _local(DateTime timestamp) {
    final t = timestamp.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.day)}.${two(t.month)}.${t.year} ${two(t.hour)}:${two(t.minute)}';
  }
}

class _Crest extends StatelessWidget {
  const _Crest(this.status);
  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(.72, .12),
          radius: 1.45,
          colors: [
            AppColors.gradientTop.withValues(alpha: .2),
            AppColors.gradientTop.withValues(alpha: 0),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space2),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final showMap =
                constraints.maxWidth >= 280 &&
                MediaQuery.textScalerOf(context).scale(20) <= 24;
            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'CityMate Premium',
                          style: AppTextStyles.headingLarge
                              .weighted(FontWeight.w800)
                              .copyWith(
                                color: colors.textPrimary,
                                fontSize: 28,
                                height: 1.08,
                                letterSpacing: -.45,
                              ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.space1),
                      Semantics(
                        liveRegion: true,
                        child: Row(
                          children: [
                            Icon(
                              AppIcons.rate,
                              size: 18,
                              color: colors.premiumGold,
                            ),
                            const SizedBox(width: AppSpacing.space1),
                            Expanded(
                              child: Text(
                                status,
                                style: AppTextStyles.body
                                    .weighted(FontWeight.w600)
                                    .copyWith(color: colors.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (showMap)
                  SizedBox(
                    width: (constraints.maxWidth * .4).clamp(0.0, 148.0),
                    child: const PremiumMap(),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
