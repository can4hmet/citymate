import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/flash_notice.dart';
import 'package:citymate/design_system/components/controls/neon_field.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_shell.dart';
import 'package:citymate/features/auth/presentation/widgets/password_strength_meter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The end of "şifremi unuttum": choosing the new one.
///
/// **Only reachable with a verified code.** Getting here means the code
/// screen has already exchanged six digits for a session, so the person
/// holding this screen has proved they can read the account's inbox. That
/// session is the authority for the change — there is no old password to
/// ask for, because the whole premise is that it is forgotten.
///
/// **Signing out everywhere is offered here and ticked by default.** §1.11
/// asks for it on this path specifically, and the reason is the common
/// case: most people reset a password because they think someone else has
/// it. Changing the password alone does not end the sessions that person
/// already holds — revoking every refresh token does. It stays a choice
/// because someone resetting a password they merely forgot has no reason
/// to be signed out of their tablet.
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _password = TextEditingController();

  bool _signOutEverywhere = true;
  bool _isSubmitting = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !PasswordPolicy.isAcceptable(_password.text)) {
      setState(() {});
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _failure = null;
    });

    try {
      final repository = ref.read(authRepositoryProvider);
      await repository.updatePassword(_password.text);

      if (_signOutEverywhere) {
        // Order matters: the password is changed first, so a session
        // revoked here cannot be used to change it back.
        await repository.signOut(allDevices: true);
        if (!mounted) return;
        context.go(AppRoutes.signIn);
        return;
      }

      if (!mounted) return;
      // Still signed in on this device, and the password is now theirs
      // again — nothing left to do but carry on.
      context.go(AppRoutes.home);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => _failure = failure);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final failure = _failure;

    return AuthShell(
      title: 'Yeni şifrenizi belirleyin',
      subtitle:
          'Kodu doğruladınız. Şimdi bundan sonra kullanacağınız şifreyi '
          'yazın.',
      onBack: () => context.go(AppRoutes.signIn),
      children: [
        if (failure != null) ...[
          FlashNotice(message: authFailureMessage(failure)),
          const SizedBox(height: AppSpacing.space3),
        ],
        NeonField(
          key: const ValueKey('password'),
          label: 'Yeni şifre',
          leadingIcon: AppIcons.password,
          controller: _password,
          obscureText: true,
          autofocus: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.half + 2),
        PasswordStrengthMeter(password: _password.text),
        const SizedBox(height: AppSpacing.space2),
        Semantics(
          checked: _signOutEverywhere,
          label:
              'Diğer tüm cihazlardan çıkış yap. Şifrenizi başkası biliyorsa '
              'onun oturumu da kapanır.',
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: Checkbox(
                      value: _signOutEverywhere,
                      onChanged: _isSubmitting
                          ? null
                          : (value) => setState(
                              () => _signOutEverywhere = value ?? false,
                            ),
                      activeColor: colors.brand,
                      checkColor: colors.onBrand,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.space1),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space1 + 3),
                  child: Text(
                    'Diğer tüm cihazlardan çıkış yapılsın. Şifrenizi '
                    'başkasının bildiğinden şüpheleniyorsanız bunu açık '
                    'bırakın.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: colors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        PulseButton(
          label: 'Şifremi güncelleyin',
          trailingIcon: AppIcons.proceed,
          isLoading: _isSubmitting,
          onPressed: _isSubmitting ? null : _submit,
        ),
      ],
    );
  }
}
