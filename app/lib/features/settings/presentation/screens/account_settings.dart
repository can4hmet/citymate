import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/presentation/widgets/delete_account_button.dart';
import 'package:citymate/features/settings/application/email_change_controller.dart';
import 'package:citymate/features/settings/application/profile_controller.dart';
import 'package:citymate/features/settings/presentation/screens/linked_accounts.dart';
import 'package:citymate/features/settings/presentation/widgets/email_editor.dart';
import 'package:citymate/features/settings/presentation/widgets/password_editor.dart';
import 'package:citymate/features/settings/presentation/widgets/phone_editor.dart';
import 'package:citymate/features/settings/presentation/widgets/profile_avatar_view.dart';
import 'package:citymate/features/settings/presentation/widgets/profile_editor.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_info.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

void openSignIn(BuildContext context) =>
    context.push(AppRoutes.signInPathReturningTo(AppRoutes.settings));

const businessApplication = SettingsInfo(
  'İşletme hesabı başvurusu',
  'İşletmenin size ait olduğunu doğruladıktan sonra işletme profilinizi yönetebilirsiniz. '
      'Uygulama içi başvuru açılana kadar destek@citymate.app adresine yazabilirsiniz.',
);

class AccountSettings extends ConsumerWidget {
  const AccountSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    final member = session.user;
    if (member == null ||
        session.needsRegistration ||
        session.requiresPasswordReset) {
      return SettingsPage(
        title: 'Hesabım',
        children: [
          if (member == null)
            SettingsGroup(
              children: [
                SettingsRow(
                  label: 'Giriş yapın',
                  onTap: () => openSignIn(context),
                ),
              ],
            ),
        ],
      );
    }
    final result = ref.watch(profileControllerProvider);
    // AsyncValue can retain an earlier account on refresh.
    final profile = result.isLoading ? null : result.asData?.value;
    final user = profile?.user;
    final edit = profile == null || profile.saving
        ? null
        : () => editProfile(context, ref, profile);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SettingsPage(
      title: 'Hesabım',
      children: [
        if (user != null)
          Center(
            child: TextButton(
              onPressed: edit,
              style: TextButton.styleFrom(
                foregroundColor: dark
                    ? AppColors.gradientTop
                    : AppColors.gradientBottom,
                textStyle: AppTextStyles.bodySmall.weighted(FontWeight.w700),
              ),
              child: Column(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppGradients.diagonal,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gradientMid.withValues(alpha: .25),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                          spreadRadius: -3,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: dark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: ProfileAvatarView(
                            name: user.displayName,
                            avatar: user.avatar,
                            size: 76,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space1),
                  Text(
                    profile!.saving ? 'Kaydediliyor…' : 'Fotoğrafı değiştir',
                  ),
                ],
              ),
            ),
          )
        else if (result.hasError)
          SettingsGroup(
            children: [
              SettingsRow(
                label: 'Profil yüklenemedi',
                value: 'Tekrar dene',
                onTap: () => ref.invalidate(profileControllerProvider),
              ),
            ],
          )
        else
          const Center(child: Text('Profil yükleniyor…')),
        SettingsGroup(
          title: 'Kişisel bilgiler',
          children: [
            if (user != null)
              SettingsRow(
                label: 'Ad soyad',
                value: user.displayName,
                onTap: edit,
              ),
            if (canEditEmail(session)) const EmailChangeRow(),
            const PhoneChangeRow(),
          ],
        ),
        const SettingsGroup(
          title: 'Hesap yönetimi',
          children: [
            PasswordChangeRow(),
            LinkedAccountsRow(),
            SettingsInfo(
              'Oturum açık cihazlar',
              'Cihaz yönetimi kullanıma açıldığında oturumlarını görebilecek ve başka cihazlardan çıkış yapabileceksin.',
              value: 'Yakında',
            ),
          ],
        ),
        if (user != null)
          SettingsGroup(
            title: 'Üyelik',
            children: [
              SettingsRow(
                label: 'Hesap türü',
                value: user.accountType == AccountType.business
                    ? 'İşletme hesabı'
                    : 'Kişisel hesap',
              ),
              if (user.accountType == AccountType.user) businessApplication,
            ],
          ),
        SettingsGroup(
          children: [
            SettingsRow(
              icon: AppIcons.signOut,
              label: 'Çıkış yap',
              onTap: () => _confirmSignOut(context, ref),
            ),
          ],
        ),
        Center(
          child: DeleteAccountButton(
            userId: member.id,
            key: ValueKey(session.sessionKey),
          ),
        ),
      ],
    );
  }
}

Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
  final key = ref.read(authControllerProvider).sessionKey;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: const Text('Çıkış yapılsın mı?'),
      content: const Text(
        'Bu cihazdaki oturumun kapatılacak. Hesabın ve kayıtlı bilgilerin korunacak.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Çıkış yap'),
        ),
      ],
    ),
  );
  if (confirmed != true ||
      !context.mounted ||
      !identical(key, ref.read(authControllerProvider).sessionKey)) {
    return;
  }
  await ref.read(authControllerProvider.notifier).signOut();
  if (context.mounted &&
      !ref.read(authRepositoryProvider).currentState.isAuthenticated) {
    context.go(AppRoutes.home);
  }
}
