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
/// A verified code or link grants a recovery session. Leaving without
/// changing the password must end that session on this device.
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

  Future<void> _finish({bool cancel = false}) async {
    if (_isSubmitting) return;
    final repository = ref.read(authRepositoryProvider);
    if (cancel && !repository.currentState.requiresPasswordReset) {
      context.go(AppRoutes.signIn);
      return;
    }
    if (!cancel && !PasswordPolicy.isAcceptable(_password.text)) {
      setState(() {});
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _failure = null;
    });

    try {
      if (cancel) {
        await repository.signOut();
        return;
      }
      await repository.updatePassword(_password.text);

      if (_signOutEverywhere) {
        // Order matters: the password is changed first, so a session
        // revoked here cannot be used to change it back.
        try {
          await repository.signOut(allDevices: true);
        } on AuthFailure {
          if (repository.currentState.isAuthenticated) rethrow;
          // Local sign-out already removed this route. The root messenger
          // can still report that remote sessions may be active.
          if (messenger.mounted) {
            messenger.showSnackBar(
              const SnackBar(
                content: Text(
                  'Şifreniz değişti ancak diğer cihazlardan çıkış doğrulanamadı.',
                ),
              ),
            );
          }
        }
        return;
      }

      if (!mounted) return;
      // Still signed in on this device, and the password is now theirs
      // again — nothing left to do but carry on.
      context.go(AppRoutes.home);
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = failure;
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final failure = _failure;

    // Local sign-out can arrive before network revocation completes.
    // Leave immediately, without a return target back to this form.
    ref.listen(authControllerProvider, (previous, next) {
      if (!next.isAuthenticated &&
          (_isSubmitting || (previous?.requiresPasswordReset ?? false))) {
        context.go(AppRoutes.signIn);
      }
    });
    final recovering = ref.watch(
      authControllerProvider.select((s) => s.requiresPasswordReset),
    );
    final toggleSignOut = _isSubmitting
        ? null
        : () => setState(() => _signOutEverywhere = !_signOutEverywhere);
    final form = AuthShell(
      title: 'Yeni şifrenizi belirleyin',
      subtitle: 'Bundan sonra kullanacağınız şifreyi yazın.',
      onBack: () => _finish(cancel: true),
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
          onSubmitted: (_) => _finish(),
        ),
        const SizedBox(height: AppSpacing.half + 2),
        PasswordStrengthMeter(password: _password.text),
        const SizedBox(height: AppSpacing.space2),
        Semantics(
          checked: _signOutEverywhere,
          enabled: !_isSubmitting,
          onTap: toggleSignOut,
          label:
              'Diğer tüm cihazlardan çıkış yap. Şifrenizi başkası biliyorsa '
              'onun oturumu da kapanır.',
          excludeSemantics: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: toggleSignOut,
                child: SizedBox.square(
                  dimension: 44,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox.square(
                      dimension: 22,
                      child: Checkbox(
                        value: _signOutEverywhere,
                        onChanged: toggleSignOut == null
                            ? null
                            : (_) => toggleSignOut(),
                        activeColor: colors.brand,
                        checkColor: colors.onBrand,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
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
          onPressed: _isSubmitting ? null : _finish,
        ),
      ],
    );
    return PopScope<Object?>(
      canPop: !recovering && !_isSubmitting,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && recovering) await _finish(cancel: true);
      },
      child: form,
    );
  }
}
