import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/inputs/app_text_field.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/auth/presentation/widgets/alternative_sign_in.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_notice.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:citymate/features/auth/presentation/widgets/consent_section.dart';
import 'package:citymate/features/auth/presentation/widgets/password_strength_meter.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Account creation.
///
/// Sign-up does not sign anyone in: the project requires a confirmed
/// address, so a successful submit moves to the verify-email step rather
/// than to the app. Anything else would leave a user apparently signed in
/// with an account that cannot actually be used.
///
/// **There is no account-type choice here any more.** Every account starts
/// as a personal one. A business account is not a different signup — it is
/// a *claim over a real business* that §6 requires be verified by phone,
/// document or posted code before it means anything, so putting it in
/// front of every new user was asking a question almost none of them have
/// a reason to answer, at the worst possible moment. Business owners apply
/// from Hesabım after they have an account, which is also where the
/// verification steps belong.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _acceptedRequired = false;
  bool _acceptedMarketing = false;
  bool _triedToSubmit = false;
  bool _isSubmitting = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  bool get _isFormValid =>
      validateDisplayName(_name.text) == null &&
      validateEmail(_email.text) == null &&
      PasswordPolicy.isAcceptable(_password.text) &&
      _acceptedRequired;

  Future<void> _submit() async {
    setState(() => _triedToSubmit = true);
    if (!_isFormValid || _isSubmitting) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _failure = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .signUpWithEmail(
            email: _email.text,
            password: _password.text,
            displayName: _name.text,
            // Always personal. See the class doc for why the choice moved.
            accountType: AccountType.user,
            consents: ConsentDecisions(
              documentVersion: LegalDocuments.currentVersion,
              marketing: _acceptedMarketing,
            ),
          );
      if (!mounted) return;
      // Replaces rather than pushes: coming "back" to a filled-in sign-up
      // form after the account already exists only invites a second,
      // pointless attempt.
      context.pushReplacement(AppRoutes.verifyEmailPathFor(_email.text.trim()));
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

    return AuthScaffold(
      title: 'Hesap oluşturun',
      subtitle: 'Yorumlarınız ve favorileriniz hesabınıza bağlı kalır.',
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.signIn),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              'Zaten hesabınız var mı?',
              style: AppTextStyles.body.copyWith(color: colors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: _isSubmitting
                ? null
                : () => context.canPop()
                      ? context.pop()
                      : context.go(AppRoutes.signIn),
            child: const Text('Giriş yapın'),
          ),
        ],
      ),
      children: [
        if (failure != null) ...[
          AuthNotice(message: authFailureMessage(failure)),
          const SizedBox(height: AppSpacing.space3),
        ],
        AppTextField(
          label: 'Adınız',
          leadingIcon: AppIcons.person,
          hint: 'Ayşe Yılmaz',
          controller: _name,
          textInputAction: TextInputAction.next,
          keyboardType: TextInputType.name,
          autofillHints: const [AutofillHints.name],
          validator: validateDisplayName,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _emailFocus.requestFocus(),
        ),
        const SizedBox(height: AppSpacing.space1 + 4),
        AppTextField(
          label: 'E-posta',
          hint: 'ornek@site.com',
          leadingIcon: AppIcons.mail,
          controller: _email,
          focusNode: _emailFocus,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.email],
          validator: validateEmail,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _passwordFocus.requestFocus(),
        ),
        const SizedBox(height: AppSpacing.space1 + 4),
        AppTextField(
          label: 'Şifre',
          leadingIcon: AppIcons.password,
          controller: _password,
          focusNode: _passwordFocus,
          obscureText: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.half + 2),
        PasswordStrengthMeter(password: _password.text),
        const SizedBox(height: AppSpacing.space2),
        ConsentSection(
          acceptedRequired: _acceptedRequired,
          acceptedMarketing: _acceptedMarketing,
          enabled: !_isSubmitting,
          showRequiredError: _triedToSubmit,
          onRequiredChanged: (v) => setState(() => _acceptedRequired = v),
          onMarketingChanged: (v) => setState(() => _acceptedMarketing = v),
        ),
        const SizedBox(height: AppSpacing.space2),
        AppButton(
          label: 'Hesap oluşturun',
          trailingIcon: AppIcons.proceed,
          isLoading: _isSubmitting,
          // Deliberately NOT disabled while the form is incomplete. A
          // greyed-out button tells the user nothing about which field is
          // the problem; pressing it marks the form as attempted and shows
          // every unmet rule at once.
          onPressed: _isSubmitting ? null : _submit,
        ),
        const SizedBox(height: AppSpacing.space3),
        // The same three methods sign-in offers. Someone who would rather
        // not invent another password wants that option at the moment they
        // are being asked to invent one, not only afterwards.
        AlternativeSignIn(enabled: !_isSubmitting),
      ],
    );
  }
}
