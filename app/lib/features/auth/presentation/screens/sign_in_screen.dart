import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/inputs/app_text_field.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/verification_channel.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/auth/presentation/widgets/alternative_sign_in.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_header_band.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_notice.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_switch_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Sign-in.
///
/// Reached two ways, and the difference matters: opened deliberately from
/// the account screen, or thrown up in front of a guest who just tried to
/// review or book something. In the second case [returnTo] carries where
/// they were going, the copy acknowledges it, and the route guard puts them
/// back there afterwards rather than dropping them on the home screen
/// (§1.11).
///
/// **Two fields, and nothing else stacked under them.** The screen used to
/// carry, below the submit button, an "or" rule, three method circles, a
/// full-width "continue as guest" button and a switch-to-signup line: four
/// separate ways out arranged vertically under the one way *in*. The guest
/// door moved to the band's top-right corner, where an escape hatch belongs
/// and where it stops competing with the primary action, and the reset link
/// moved onto the password field's own label. What is left below the button
/// is the three alternative methods and one line pointing at sign-up.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key, this.returnTo});

  /// Set when a guard sent the user here. Never trusted as a destination —
  /// resolveAuthRedirect validates it before anyone is sent to it.
  final String? returnTo;

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _isSubmitting = false;

  /// Set the first time submit is pressed on an incomplete form.
  ///
  /// **The button is never disabled**, which is the same call sign-up
  /// makes and for the same reason: a greyed-out primary action is the only
  /// thing on the screen a person can press to ask "what am I missing", and
  /// greying it out is refusing to answer. It also left this screen opening
  /// with no filled control on it at all — the one thing the eye should
  /// land on, rendered as a hollow outline. Pressing it names the empty
  /// field instead, on the field itself.
  bool _attempted = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_isSubmitting &&
      _email.text.trim().isNotEmpty &&
      _password.text.isNotEmpty;

  Future<void> _submit() async {
    setState(() => _attempted = true);
    if (!_canSubmit) return;

    // Dismiss the keyboard first: the result notice renders above the
    // fields, and on a short screen the keyboard would cover it.
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _failure = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .signInWithEmail(email: _email.text, password: _password.text);
      if (!mounted) return;
      // go, not push: the sign-in screen must not stay on the stack behind
      // the destination. safeReturnTarget rejects anything that is not a
      // plain in-app path, so a hostile ?from= lands on home instead.
      context.go(safeReturnTarget(widget.returnTo));
    } on EmailNotConfirmedFailure {
      if (!mounted) return;
      // Not an error notice: the account exists and the only thing left to
      // do is type the code. Sending them straight there — with a fresh one
      // on its way — is the whole answer, and leaving them on this form to
      // work it out is not.
      await ref
          .read(authRepositoryProvider)
          .resendConfirmationEmail(_email.text);
      if (!mounted) return;
      await context.push(
        AppRoutes.verifyCodePath(
          channel: VerificationChannel.email.wireValue,
          destination: _email.text.trim(),
          returnTo: widget.returnTo,
        ),
      );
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
    final cameFromGuard = widget.returnTo != null;

    return AuthScaffold(
      // Three routes running in and meeting one pin: the account is already
      // out there and this screen is the arrival.
      scene: AuthBandScene.arrival,
      title: cameFromGuard ? 'Önce giriş yapın' : 'Tekrar hoş geldiniz',
      subtitle: cameFromGuard
          ? 'Giriş yaptıktan sonra bıraktığınız yere dönersiniz.'
          : 'Favorileriniz, yorumlarınız ve randevularınız hesabınızda '
                'sizi bekliyor.',
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
      // Only offered when the user arrived on their own. Someone sent here
      // by a guard already chose the action that needs an account, so
      // "keep looking around" would just return them to a wall.
      trailing: cameFromGuard
          ? null
          : BandTextAction(
              label: 'Misafir',
              icon: AppIcons.proceed,
              onPressed: _isSubmitting ? null : () => context.go(AppRoutes.home),
            ),
      secondary: AlternativeSignIn(
        enabled: !_isSubmitting,
        returnTo: widget.returnTo,
      ),
      footer: AuthSwitchLink(
        question: 'Hesabınız yok mu?',
        action: 'Kayıt olun',
        onPressed: _isSubmitting ? null : () => context.push(AppRoutes.signUp),
      ),
      children: [
        if (failure != null) ...[
          AuthNotice(message: authFailureMessage(failure)),
          const SizedBox(height: AppSpacing.space3),
        ],
        AppTextField(
          label: 'E-posta',
          hint: 'ornek@site.com',
          leadingIcon: AppIcons.mail,
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.username, AutofillHints.email],
          validator: validateEmail,
          // Named on the field rather than in a notice above the form: an
          // empty box is a problem with one specific box, and the sentence
          // saying so belongs under it.
          errorText: _attempted && _email.text.trim().isEmpty
              ? 'E-posta adresinizi girin.'
              : null,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _passwordFocus.requestFocus(),
        ),
        const SizedBox(height: AppSpacing.space2),
        AppTextField(
          label: 'Şifre',
          leadingIcon: AppIcons.password,
          controller: _password,
          focusNode: _passwordFocus,
          obscureText: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          errorText: _attempted && _password.text.isEmpty
              ? 'Şifrenizi girin.'
              : null,
          labelAction: _InlineLink(
            label: 'Şifremi unuttum',
            onPressed: _isSubmitting
                ? null
                : () => context.push(AppRoutes.forgotPassword),
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.space3),
        AppButton(
          label: 'Giriş yapın',
          trailingIcon: AppIcons.proceed,
          isLoading: _isSubmitting,
          onPressed: _isSubmitting ? null : _submit,
        ),
      ],
    );
  }
}

/// A link sized to sit on a field's label line without making the line
/// taller than a touch target.
class _InlineLink extends StatelessWidget {
  const _InlineLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: context.colors.brand,
        // shrinkWrap plus an explicit 44 floor: Material's padded default
        // would add 48px of tap target to a 21px line of text and undo the
        // row this control was moved here to save.
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
        textStyle: AppTextStyles.bodySmall.weighted(FontWeight.w700),
      ),
      child: Text(label),
    );
  }
}
