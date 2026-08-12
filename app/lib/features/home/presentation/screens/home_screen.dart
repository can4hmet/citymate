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
/// What it is honestly missing is the city map, which CLAUDE.md's own
/// increment order (§1.14) puts *after* auth as its own piece of work.
/// This is the shape of "between those two increments" — not a stand-in
/// for the map, and not a "yakında" page either: everything on it does
/// something real.
///
/// **The legal documents used to be the largest thing here.** Three
/// full-width rows, under their own section heading, directly beneath the
/// only other content — which made the first screen after sign-up look
/// like a terms-and-conditions index. Nobody opens a city guide to read a
/// privacy policy. The documents still have to be reachable (§12 requires
/// it, and store review checks for it), so they are still here, but as one
/// quiet line of links at the foot of the page: present, findable, and not
/// competing with anything. A signed-in user reaches the same documents,
/// with more room, from Hesabım.
///
/// **A guest is not asked to sign up twice.** They already chose "misafir
/// olarak devam et" one screen earlier; repeating the pitch as this page's
/// entire content ignores an answer they just gave. It is one compact card
/// they can leave alone.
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
                else
                  const _GuestNudge(),
                const SizedBox(height: AppSpacing.space6),
                const _LegalFooter(),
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
                        // Silhouette, not the full-colour mark: this sits
                        // on the brand hero, and the colour mark's pin is
                        // a hole that would fill with the hero behind it.
                        Image.asset(
                          'assets/brand/mark_mono.png',
                          width: 28,
                          height: 28,
                          color: colors.onBrand,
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
                          ? 'Şehrinizi seçmeye hazır mısınız?'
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

/// One card, for someone who has already said they want to look around
/// without an account. It offers, it does not insist, and it says what an
/// account is actually for rather than asking for one in the abstract.
class _GuestNudge extends StatelessWidget {
  const _GuestNudge();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Misafir olarak geziyorsunuz',
            style: AppTextStyles.body
                .weighted(FontWeight.w800)
                .copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.half),
          Text(
            'Keşfetmek için hesap gerekmiyor. Yorum yazmak, favori eklemek '
            've randevu almak istediğinizde hesabınızı oluşturursunuz.',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.space2),
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Hesap oluşturun',
                  onPressed: () => context.push(AppRoutes.signUp),
                ),
              ),
              const SizedBox(width: AppSpacing.space1),
              Expanded(
                child: AppButton(
                  label: 'Giriş yapın',
                  variant: AppButtonVariant.secondary,
                  onPressed: () => context.push(AppRoutes.signIn),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The legal documents, as a footer.
///
/// Reachable — §12 requires that, and so does store review — but sized and
/// coloured like the small print it is. A `Wrap` rather than a `Row` so
/// three long Turkish titles at a large text scale reflow onto more lines
/// instead of clipping the third one off the edge.
class _LegalFooter extends StatelessWidget {
  const _LegalFooter();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final documents = LegalDocuments.byId.values.toList();

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.space1,
      runSpacing: AppSpacing.half,
      children: [
        for (var i = 0; i < documents.length; i++) ...[
          if (i > 0)
            Text(
              '·',
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textTertiary,
              ),
            ),
          InkWell(
            onTap: () => context.push(
              AppRoutes.legalDocumentPath(documents[i].id),
            ),
            child: Padding(
              // Keeps the tap target at 44px tall even though the text is
              // 14px — §1.6's floor applies to small print too.
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.space1 + 4,
                horizontal: AppSpacing.half,
              ),
              child: Text(
                documents[i].title,
                style: AppTextStyles.bodySmall.copyWith(
                  color: colors.textTertiary,
                  decoration: TextDecoration.underline,
                  decorationColor: colors.hairline,
                ),
              ),
            ),
          ),
        ],
      ],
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
