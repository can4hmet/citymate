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
import 'package:citymate/features/auth/domain/verification_channel.dart';
import 'package:citymate/features/auth/domain/verification_purpose.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Password reset request.
///
/// The screen has two states and the second one is the point: after a
/// successful submit it reports that *if* an account exists at that
/// address, a link is on its way. It never confirms that the account
/// exists. A reset form that says "no such user" is an
/// account-enumeration endpoint, and this is the most commonly missed
/// place to leak it (§1.11).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.returnTo});

  final String? returnTo;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();

  bool _isSubmitting = false;
  bool _isSent = false;

  /// Set when the address turned out to have no account. Cleared on the
  /// next keystroke — a typo is the likeliest reason it is set, so the fix
  /// is to keep typing.
  bool _unregistered = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || validateEmail(_email.text) != null) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _failure = null;
      _unregistered = false;
    });

    try {
      final repository = ref.read(authRepositoryProvider);

      // **This screen tells the truth about whether the address is
      // registered, and it is the only one that does.** The safe wording
      // — "if an account exists, a code is on its way" — costs a real
      // person a real thing: mistype your address and you wait for a
      // message that was never sent, with no way to find out. The trade
      // was made deliberately (see AuthRepository.isEmailRegistered);
      // sign-in stays vague so a password guess is still indistinguishable
      // from an unknown user.
      final registered = await repository.isEmailRegistered(_email.text);
      if (!mounted) return;
      if (!registered) {
        setState(() => _unregistered = true);
        return;
      }

      await repository.sendPasswordReset(_email.text);
      if (!mounted) return;
      setState(() => _isSent = true);
    } on AuthFailure catch (failure) {
      // Only genuinely operational failures surface here — network and
      // rate limit. "No such account" is not among them by design.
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
      title: _isSent ? 'Kod gönderildi' : 'Şifrenizi mi unuttunuz?',
      subtitle: _isSent
          // No hedge any more: this screen checks first and says so when
          // there is no account, so "if an account exists" would be the
          // one uncertain sentence on a screen that just resolved the
          // uncertainty.
          ? 'Altı haneli sıfırlama kodunu gönderdik. Kod 1 saat boyunca '
                'geçerlidir.'
          : 'E-posta adresinizi girin, şifrenizi sıfırlamanız için bir kod '
                'gönderelim.',
      onBack: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutes.signInPathReturningTo(widget.returnTo)),
      children: [
        if (failure != null) ...[
          FlashNotice(message: authFailureMessage(failure)),
          const SizedBox(height: AppSpacing.space3),
        ] else if (_unregistered) ...[
          const FlashNotice(
            message:
                'Bu e-posta adresine kayıtlı bir hesap bulamadık. Adresi '
                'kontrol edin ya da bu adresle kayıt olun.',
          ),
          const SizedBox(height: AppSpacing.space3),
        ],
        if (_isSent) ...[
          Text(
            _email.text.trim(),
            style: AppTextStyles.body
                .weighted(FontWeight.w800)
                .copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.space2),
          Text(
            'E-posta birkaç dakika içinde gelmezse spam klasörünü kontrol '
            'edin.',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textTertiary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.space3),
          // **The way on, not just an acknowledgement.** This screen used
          // to end here: a sentence saying a link had been sent and a
          // button back to sign-in. The link went to a browser and the
          // reset ended nowhere the app could see, so a forgotten password
          // could not actually be changed. The code is typed into the
          // screen this button opens.
          PulseButton(
            label: 'Kodu girin',
            trailingIcon: AppIcons.proceed,
            onPressed: () => context.push(
              AppRoutes.verifyCodePath(
                channel: VerificationChannel.email.wireValue,
                destination: _email.text.trim(),
                purpose: VerificationPurpose.passwordReset.wireValue,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.space2),
          PulseButton(
            label: 'Başka bir adres deneyin',
            variant: PulseButtonVariant.quiet,
            onPressed: () => setState(() => _isSent = false),
          ),
          const SizedBox(height: AppSpacing.half),
          PulseButton(
            label: 'Giriş ekranına dön',
            variant: PulseButtonVariant.quiet,
            onPressed: () =>
                context.go(AppRoutes.signInPathReturningTo(widget.returnTo)),
          ),
        ] else ...[
          NeonField(
            key: const ValueKey('email'),
            label: 'E-posta',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            validator: validateEmail,
            autofocus: true,
            onChanged: (_) => setState(() => _unregistered = false),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.space3),
          if (_unregistered) ...[
            PulseButton(
              label: 'Bu adresle kayıt olun',
              trailingIcon: AppIcons.proceed,
              onPressed: () => context.pushReplacement(
                AppRoutes.authPath(AppRoutes.signUp, returnTo: widget.returnTo),
              ),
            ),
            const SizedBox(height: AppSpacing.space2),
          ],
          PulseButton(
            // Steps aside when there is no account to reset: two filled
            // buttons stacked read as two equal choices, and here they are
            // not — signing up is the way forward, retrying the reset only
            // makes sense after fixing a typo.
            variant: _unregistered
                ? PulseButtonVariant.secondary
                : PulseButtonVariant.primary,
            label: 'Sıfırlama kodu gönder',
            isLoading: _isSubmitting,
            onPressed: validateEmail(_email.text) == null && !_isSubmitting
                ? _submit
                : null,
          ),
        ],
      ],
    );
  }
}
