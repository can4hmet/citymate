import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/cards/app_card.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The screen a guest or a signed-in user lands on today.
///
/// This is **not** the "yakında" placeholder §1.2 rules out — every
/// element on it does something real: a signed-in user reaches their
/// account, a guest reaches sign-in or sign-up, and either can read the
/// legal documents. What it is honestly missing is the city map, which
/// CLAUDE.md's own increment order (§1.14) puts *after* auth as its own
/// piece of work — this screen is the honest, functional shape of "in
/// between those two increments," not a stand-in for the map itself.
///
/// The design-system showcase used to live at this route. It still exists
/// — gated behind `kDebugMode` in the router — but a component gallery is
/// a developer tool, and CLAUDE.md is explicit that it must never be
/// something a real user can reach.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final auth = ref.watch(authControllerProvider);
    final user = auth.user;

    return Scaffold(
      backgroundColor: colors.background,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: _Hero(displayName: user?.displayName),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space3,
              AppSpacing.space3,
              AppSpacing.space3,
              AppSpacing.space6,
            ),
            sliver: SliverList.list(
              children: [
                if (user != null)
                  AppCard(
                    child: _LinkRow(
                      icon: AppIcons.person,
                      title: 'Hesabım',
                      subtitle: user.email ?? user.displayName,
                      onTap: () => context.push(AppRoutes.account),
                    ),
                  )
                else ...[
                  Text(
                    'Şehrini keşfetmeye başlamadan önce',
                    style: AppTextStyles.heading.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space1),
                  Text(
                    'Yorum yazmak, favori eklemek ve randevu almak için bir '
                    'hesabın olması yeterli. Keşfetmek için hesap '
                    'gerekmiyor.',
                    style: AppTextStyles.body.copyWith(
                      color: colors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space3),
                  AppButton(
                    label: 'Hesap oluştur',
                    onPressed: () => context.push(AppRoutes.signUp),
                  ),
                  const SizedBox(height: AppSpacing.space1),
                  AppButton(
                    label: 'Giriş yap',
                    variant: AppButtonVariant.secondary,
                    onPressed: () => context.push(AppRoutes.signIn),
                  ),
                ],
                const SizedBox(height: AppSpacing.space4),
                Text(
                  'HUKUKİ',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
                const SizedBox(height: AppSpacing.space1),
                AppCard(
                  child: Column(
                    children: [
                      for (final document in LegalDocuments.byId.values)
                        _LinkRow(
                          icon: AppIcons.externalLink,
                          title: document.title,
                          onTap: () => context.push(
                            AppRoutes.legalDocumentPath(document.id),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.displayName});

  final String? displayName;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadii.sheet),
      ),
      // A DecoratedBox wrapping a naturally-sized Column, not a fixed-height
      // SizedBox: the banner used to be pinned to 176px, which overflowed by
      // 26px the moment a real display name ("Ayşe Gülşah Çiçekoğlu
      // Şahingöz") met a 1.3x system text scale — exactly the combination
      // §1.6 requires testing. Letting the background follow the content's
      // real height instead of the other way round means there is no
      // longer a ceiling to overflow past.
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppGradients.vertical),
        child: Stack(
          children: [
            const Positioned.fill(child: GrainOverlay()),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space3,
                  AppSpacing.half,
                  AppSpacing.space1,
                  AppSpacing.space3,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: Alignment.topRight,
                      child: Builder(
                        builder: (context) => IconButton(
                          onPressed: () => context.push(AppRoutes.account),
                          icon: const Icon(AppIcons.person),
                          color: colors.onBrand,
                          tooltip: 'Hesabım',
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space4),
                    Row(
                      children: [
                        Image.asset(
                          'assets/brand/mark.png',
                          width: 28,
                          height: 28,
                        ),
                        const SizedBox(width: AppSpacing.half),
                        Text(
                          'CityMate',
                          style: AppTextStyles.heading.copyWith(
                            color: colors.onBrand,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.half),
                    Text(
                      displayName == null
                          ? 'Şehrini seçmeye hazır mısın?'
                          : 'Merhaba, $displayName',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(
                        color: colors.onBrand.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Icon(icon, size: 20, color: colors.textSecondary),
            const SizedBox(width: AppSpacing.space1),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.body.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textTertiary,
                      ),
                    ),
                ],
              ),
            ),
            Icon(AppIcons.forward, size: 18, color: colors.textTertiary),
          ],
        ),
      ),
    );
  }
}
