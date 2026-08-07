import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/inputs/app_text_field.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_notice.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_scaffold.dart';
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
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();

  bool _isSubmitting = false;
  bool _isSent = false;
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
    });

    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text);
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

    return AuthScaffold(
      title: _isSent ? 'Bağlantı gönderildi' : 'Şifrenizi mi unuttunuz?',
      subtitle: _isSent
          ? 'Bu adrese ait bir hesap varsa, şifre sıfırlama bağlantısını '
                'gönderdik. Bağlantı 1 saat boyunca geçerlidir.'
          : 'E-posta adresinizi girin, şifrenizi sıfırlamanız için bir '
                'bağlantı gönderelim.',
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.signIn),
      children: [
        if (failure != null) ...[
          AuthNotice(message: authFailureMessage(failure)),
          const SizedBox(height: AppSpacing.space3),
        ],
        if (_isSent) ...[
          Text(
            _email.text.trim(),
            style: AppTextStyles.body.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.space2),
          Text(
            'E-posta gelmezse spam klasörünü kontrol edin. Adresi yanlış '
            'yazdıysanız geri dönüp tekrar deneyebilirsiniz.',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textTertiary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.space3),
          AppButton(
            label: 'Giriş ekranına dön',
            onPressed: () => context.go(AppRoutes.signIn),
          ),
          const SizedBox(height: AppSpacing.space2),
          AppButton(
            label: 'Başka bir adres deneyin',
            variant: AppButtonVariant.text,
            onPressed: () => setState(() => _isSent = false),
          ),
        ] else ...[
          AppTextField(
            label: 'E-posta',
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.email],
            validator: validateEmail,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.space3),
          AppButton(
            label: 'Sıfırlama bağlantısı gönder',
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
