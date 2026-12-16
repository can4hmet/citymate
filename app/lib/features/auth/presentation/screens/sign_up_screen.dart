import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/design_system/components/controls/flash_notice.dart';
import 'package:citymate/design_system/components/controls/neon_field.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';
import 'package:citymate/features/auth/domain/sign_up_outcome.dart';
import 'package:citymate/features/auth/domain/verification_channel.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/auth/presentation/widgets/alternative_sign_in.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_shell.dart';
import 'package:citymate/features/auth/presentation/widgets/consent_section.dart';
import 'package:citymate/features/auth/presentation/widgets/password_strength_meter.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Account creation.
///
/// **Where a successful submit lands is the server's call.** If the project
/// confirms addresses, sign-up returns no session and this screen hands over
/// to the code step — dropping an unconfirmed user into the app would leave
/// them apparently signed in with an account that cannot be used. If
/// confirmation is switched off, the session arrives with the account and
/// the code step would be a screen waiting for a message nobody is sending.
/// See [SignUpOutcome].
///
/// **There is no account-type choice here any more.** Every account starts
/// as a personal one. A business account is not a different signup — it is
/// a *claim over a real business* that §6 requires be verified by phone,
/// document or posted code before it means anything, so putting it in front
/// of every new user was asking a question almost none of them have a
/// reason to answer, at the worst possible moment. Business owners apply
/// from Hesabım after they have an account, which is also where the
/// verification steps belong.
///
/// This is the longest form in the product — three fields, a live strength
/// meter and a consent block — and it is the one that decides whether the
/// flow fits a screen. It gets there by having nothing on it that is not
/// load-bearing: no repeated brand mark, no separate row for anything the
/// form already says, and the encryption note as a single line at the very
/// bottom rather than a block of reassurance.
class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key, this.returnTo});

  final String? returnTo;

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

  void _goToSignIn() => context.canPop()
      ? context.pop()
      : context.go(AppRoutes.signInPathReturningTo(widget.returnTo));

  Future<void> _submit() async {
    setState(() => _triedToSubmit = true);
    if (!_isFormValid || _isSubmitting) return;

    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _failure = null;
    });

    final email = _email.text.trim();
    try {
      final outcome = await ref
          .read(authRepositoryProvider)
          .signUpWithEmail(
            email: email,
            password: _password.text,
            displayName: _name.text,
            // Always personal. See the class doc for why the choice moved.
            accountType: AccountType.user,
            consents: const ConsentDecisions(
              documentVersion: LegalDocuments.currentVersion,
              // Never given here. The optional marketing consent is not
              // asked for on this form — see ConsentSection for why — so a
              // new account starts with it refused, and Ayarlar →
              // Bildirimler is the only place it can be turned on.
              marketing: false,
            ),
          );
      // During a back transition the form is still mounted, but replacing
      // the top route would now replace the screen the user returned to.
      if (!mounted || !(ModalRoute.isCurrentOf(context) ?? false)) return;
      switch (outcome) {
        // Confirmation is off on this project: the account is live and the
        // session already exists, so sending them to a code screen would be
        // asking for a code nobody will send.
        case SignUpOutcome.signedIn:
          context.go(safeReturnTarget(widget.returnTo));
        // Replaces rather than pushes: coming "back" to a filled-in sign-up
        // form after the account already exists only invites a second,
        // pointless attempt.
        case SignUpOutcome.verificationRequired:
          context.pushReplacement(
            AppRoutes.verifyCodePath(
              channel: VerificationChannel.email.wireValue,
              destination: email,
              returnTo: widget.returnTo,
            ),
          );
      }
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => _failure = failure);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;

    return AuthShell(
      // Two settled lines and a third being laid down beside them. The
      // network is gaining something, which is what this screen does.
      title: 'Hesabınızı oluşturun',
      subtitle:
          'Yorumlarınız, favorileriniz ve randevularınız hesabınıza bağlı '
          'kalır.',
      // **Both controls, and they are not the same control.** The card's
      // says where this screen sits in the sequence — behind it is sign-in,
      // and the word is there because an arrow alone does not name the
      // destination. The floating one leaves the flow altogether: it used to
      // pop, which from here landed on sign-in, so the two arrows on this
      // screen both pointed backwards and went to different places.
      outerBack: context.canPop() ? () => context.go(AppRoutes.home) : null,
      onBack: _goToSignIn,
      // The short form on the control, the polite one in prose. A button
      // label names an action; it does not ask for it.
      backLabel: 'Giriş yap',
      // The same three methods sign-in offers, in the same place on the
      // screen. Someone who would rather not invent another password wants
      // that option at the moment they are being asked to invent one, not
      // only afterwards.
      secondary: AlternativeSignIn(
        enabled: !_isSubmitting,
        returnTo: widget.returnTo,
      ),
      // **No switch-flow line at the foot of this screen.** Sign-in has one
      // because sign-up is somewhere a person may not have realised they
      // needed to go. The reverse is not true: nobody arrives at the sign-up
      // form without having just come from sign-in, and the card's own back
      // arrow already goes back there. A second control saying the same
      // thing at the bottom of the longest form in the product is a row of
      // height spent on a decision already made.
      // The one screen that carries it: §1.8 promises encrypted storage and
      // this is the moment somebody first hands over something to store.
      footnote: const SecurityNote(),
      children: [
        if (failure != null) ...[
          FlashNotice(message: authFailureMessage(failure)),
          // The one failure with a working way out: the account exists, so
          // offer the door rather than leaving the message to be read and
          // acted on by hand.
          if (failure is EmailAlreadyRegisteredFailure) ...[
            const SizedBox(height: AppSpacing.space1 + AppSpacing.half),
            PulseButton(
              label: 'Giriş yapın',
              variant: PulseButtonVariant.secondary,
              onPressed: _goToSignIn,
            ),
          ],
          const SizedBox(height: AppSpacing.space3),
        ],
        NeonField(
          key: const ValueKey('name'),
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
        const SizedBox(height: AppSpacing.space1 + AppSpacing.half),
        NeonField(
          key: const ValueKey('email'),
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
        const SizedBox(height: AppSpacing.space1 + AppSpacing.half),
        NeonField(
          key: const ValueKey('password'),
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
          enabled: !_isSubmitting,
          showRequiredError: _triedToSubmit,
          onRequiredChanged: (v) => setState(() => _acceptedRequired = v),
        ),
        const SizedBox(height: AppSpacing.space2),
        PulseButton(
          label: 'Hesap oluşturun',
          trailingIcon: AppIcons.proceed,
          isLoading: _isSubmitting,
          // Deliberately NOT disabled while the form is incomplete. A
          // greyed-out button tells the user nothing about which field is
          // the problem; pressing it marks the form as attempted and shows
          // every unmet rule at once.
          onPressed: _isSubmitting ? null : _submit,
        ),
      ],
    );
  }
}
