import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/cards/app_card.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/components/navigation/app_top_bar.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/widgets/marketing_consent_row.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The signed-in user's account screen.
///
/// This increment gives it what the auth flow itself needs: identity,
/// account type, the legal documents, and sign-out. The full Settings tree
/// described in §4 (privacy, notifications, appearance, subscription…)
/// arrives with its own increment; nothing here is a placeholder for it —
/// every control on this screen works.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final user = ref.watch(authControllerProvider).user;

    // The route guard means a guest never gets here, so this is a
    // belt-and-braces frame rather than a real state.
    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: colors.background,
      appBar: const AppTopBar(title: 'Hesabım'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space3,
          AppSpacing.space2,
          AppSpacing.space3,
          AppSpacing.space6,
        ),
        children: [
          _IdentityCard(user: user),
          const SizedBox(height: AppSpacing.space4),
          // Where the business-account choice went after it was taken off
          // the sign-up form. It belongs here rather than there because
          // claiming a business is not a kind of signup — §6 requires the
          // claim be verified by phone, document or posted code before it
          // means anything, and none of that can happen before an account
          // exists. A personal user who never taps it never sees any of it.
          if (user.accountType == AccountType.user) ...[
            const _SectionHeading(label: 'İŞLETMENİZ Mİ VAR?'),
            const SizedBox(height: AppSpacing.space1),
            _LinkRow(
              label: 'İşletme hesabı başvurusu',
              onTap: () => _showBusinessApplication(context),
            ),
            const SizedBox(height: AppSpacing.space4),
          ],
          // **Where the optional consent lives.** §12 requires it to be
          // collected separately from the mandatory ones and to be
          // withdrawable at any time; the sign-up form is the wrong place
          // for the first half of that and cannot do the second half at
          // all. Here it is one switch, on its own, next to nothing that
          // depends on it.
          const _SectionHeading(label: 'BİLDİRİMLER'),
          const SizedBox(height: AppSpacing.space1),
          const MarketingConsentRow(),
          const SizedBox(height: AppSpacing.space4),
          const _SectionHeading(label: 'HUKUKİ'),
          const SizedBox(height: AppSpacing.space1),
          for (final document in LegalDocuments.byId.values)
            _LinkRow(
              label: document.title,
              onTap: () =>
                  context.push(AppRoutes.legalDocumentPath(document.id)),
            ),
          const SizedBox(height: AppSpacing.space4),
          PulseButton(
            label: 'Çıkış yap',
            variant: PulseButtonVariant.secondary,
            leadingIcon: AppIcons.signOut,
            onPressed: () => _confirmSignOut(context, ref),
          ),
          const SizedBox(height: AppSpacing.space4),
          // **Last, quiet, and never a filled button.** §1.11 requires the
          // option to exist and to work; §12 makes it a right rather than
          // a courtesy. Neither asks for it to be easy to hit by mistake,
          // and a destructive action sitting under the one people press
          // every day would be.
          Center(
            child: TextButton(
              onPressed: () => _confirmDeletion(context, ref),
              child: Text(
                'Hesabımı sil',
                style: AppTextStyles.bodySmall.copyWith(color: colors.error),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Explains what claiming a business involves before asking for
  /// anything. The verification itself (phone, document or posted code)
  /// is its own increment; this states the requirement plainly rather
  /// than opening a form that cannot yet be completed.
  Future<void> _showBusinessApplication(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('İşletme hesabı başvurusu'),
        content: const Text(
          'İşletmenizi CityMate üzerinde yönetmek için önce sahipliğini '
          'doğrulamamız gerekiyor: işletmenin kayıtlı telefonuna kod '
          'gönderilmesi, vergi levhası yüklenmesi ya da işletme adresine '
          'gönderilen kodun girilmesi.\n\n'
          'Başvuru akışı yakında bu ekrandan açılacak. O ana kadar '
          'destek@citymate.app adresine yazarak başvurabilirsiniz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Anladım'),
          ),
        ],
      ),
    );
  }

  /// Deleting is irreversible, so the dialogue says what goes with it.
  ///
  /// §4 asks for the explanation to be part of the act rather than a line
  /// in a document somewhere: reviews, favourites, appointments and the
  /// consent record all cascade from the account row, and someone pressing
  /// this is entitled to know that before it happens rather than after.
  Future<void> _confirmDeletion(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hesabınız silinsin mi?'),
        content: const Text(
          'Hesabınızla birlikte adınız, yorumlarınız, puanlarınız, favori '
          'listeleriniz, randevularınız ve verdiğiniz onayların kaydı '
          'kalıcı olarak silinir.\n\n'
          'Bu işlem geri alınamaz. Aynı e-posta ile yeniden kayıt '
          'olabilirsiniz, ama eski verileriniz geri gelmez.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hesabımı sil'),
          ),
        ],
      ),
    );

    if (!(confirmed ?? false) || !context.mounted) return;

    try {
      await ref.read(authRepositoryProvider).deleteAccount();
      if (!context.mounted) return;
      context.go(AppRoutes.home);
    } on AuthFailure catch (failure) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(content: Text(authFailureMessage(failure))));
    }
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Çıkış yapılsın mı?'),
        content: const Text(
          'Favorileriniz ve yorumlarınız hesabınızda kalır; tekrar giriş '
          'yaptığınızda hepsi yerinde olur.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Çıkış yap'),
          ),
        ],
      ),
    );

    if (!(confirmed ?? false)) return;
    await ref.read(authControllerProvider.notifier).signOut();
    if (!context.mounted) return;
    // Leaves explicitly rather than waiting for the guard: this screen is
    // usually reached with push, and go_router reports the stack base as
    // the location for pushed routes, so a refresh-driven redirect would
    // not see that the user is standing on a guarded screen.
    context.canPop() ? context.pop() : context.go(AppRoutes.home);
  }
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppCard(
      tone: AppCardTone.emphasis,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            user.accountType == AccountType.business
                ? 'İŞLETME HESABI'
                : 'KİŞİSEL HESAP',
            style: AppTextStyles.labelSmall,
          ),
          const SizedBox(height: AppSpacing.space2),
          Text(user.displayName, style: AppTextStyles.headingLarge),
          const SizedBox(height: AppSpacing.half),
          Text(
            user.email ?? 'Yok',
            style: AppTextStyles.body.copyWith(
              color: colors.onBrand.withValues(alpha: 0.75),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: AppTextStyles.labelSmall.copyWith(
      color: context.colors.textTertiary,
    ),
  );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return InkWell(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: colors.hairline)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.body.copyWith(color: colors.textPrimary),
              ),
            ),
            Icon(AppIcons.externalLink, size: 16, color: colors.textTertiary),
          ],
        ),
      ),
    );
  }
}
