import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/controls/flash_notice.dart';
import 'package:citymate/design_system/components/controls/neon_field.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/components/controls/text_link.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/verification_channel.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/auth/presentation/widgets/alternative_sign_in.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_shell.dart';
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
/// **Two fields, and nothing else stacked under them.** This screen used to
/// carry, below the submit button, an "or" rule, three method circles, a
/// full-width "continue as guest" button and a switch-to-signup line: four
/// separate ways *out* arranged vertically under the one way *in*. The
/// guest door moved to the top-right corner, where an escape hatch belongs
/// and where it stops competing with the primary action, and the reset link
/// moved onto the password field's own label. What is left under the button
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
  final GlobalKey _noticeKey = GlobalKey();

  bool _isSubmitting = false;

  /// Set the first time submit is pressed on an incomplete form.
  ///
  /// **The button is never disabled**, which is the call sign-up makes too
  /// and for the same reason: a greyed-out primary action is the only thing
  /// on the screen a person can press to ask "what am I missing", and
  /// greying it out is refusing to answer. Pressing it names the empty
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
      await _signInOrVerify();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => _failure = failure);
      // Scrolling to submit above the keyboard can leave the newly inserted
      // notice above the viewport. Allow room for the floating back control
      // and the form's entrance animation without moving a visible notice.
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || _failure != failure) return;
        final notice = _noticeKey.currentContext;
        if (notice == null) return;
        final box = notice.findRenderObject()! as RenderBox;
        final top = box.localToGlobal(Offset.zero).dy;
        if (top >= MediaQuery.paddingOf(context).top + kToolbarHeight) return;
        await Scrollable.ensureVisible(
          notice,
          alignment: .2,
          duration: context.reducedMotion
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _signInOrVerify() async {
    // The fields stay editable. Sign-in, resend and verification must all
    // use the same address even if the user types during either request.
    final email = _email.text.trim();
    final repository = ref.read(authRepositoryProvider);
    try {
      await repository.signInWithEmail(email: email, password: _password.text);
    } on EmailNotConfirmedFailure {
      if (!mounted) return;
      // Only open code entry after a successful resend. If sending fails,
      // _submit displays the failure and re-enables the form for a retry.
      await repository.resendConfirmationEmail(email);
      if (!mounted) return;
      await context.push(
        AppRoutes.verifyCodePath(
          channel: VerificationChannel.email.wireValue,
          destination: email,
          returnTo: widget.returnTo,
        ),
      );
      return;
    }
    if (!mounted) return;
    // Replace sign-in and reject any destination outside the app.
    context.go(safeReturnTarget(widget.returnTo));
  }

  @override
  Widget build(BuildContext context) {
    final failure = _failure;
    // **A returnTo does not by itself mean a guard sent them.**
    //
    // The first-run flow's "Zaten hesabım var" also arrives with one, set to
    // home, because the same screen has to know where to go afterwards. Read
    // as a guard it produced three wrong answers at once: the copy said they
    // had been stopped mid-action, the guest door was hidden on the grounds
    // that they had already chosen something needing an account, and the
    // back arrow pointed at a stack that does not exist.
    //
    // A guard always returns them to the *specific* screen they were
    // refused, so a returnTo of home is the one value that cannot have come
    // from one.
    final cameFromGuard =
        widget.returnTo != null && widget.returnTo != AppRoutes.home;

    return AuthShell(
      eyebrow: 'Hesabınız',
      title: cameFromGuard ? 'Önce giriş yapın' : 'Tekrar hoş geldiniz',
      subtitle: cameFromGuard
          ? 'Giriş yaptıktan sonra bıraktığınız yere dönersiniz.'
          : 'Favorileriniz, yorumlarınız ve randevularınız hesabınızda '
                'sizi bekliyor.',
      // **Two different arrows, and at most one of them appears.**
      //
      // The floating one undoes a push, so it is present exactly when there
      // is something to pop — reached from the account screen or the sign-up
      // form. The card's own arrow is not a stack control: it is the only
      // exit a guard-redirected user has, because a guard replaces the stack
      // rather than pushing and also takes the guest door away (they already
      // chose an action that needs an account, so "keep looking around"
      // returns them to a wall).
      //
      // Walked in from the end of the first-run flow, neither applies:
      // nothing to pop, nothing behind it, and "Misafir" already in the
      // opposite corner. An arrow pointing at nothing is worse than none.
      // Home rather than the returnTo: that destination is guarded, which
      // is why they are standing here, so sending a guest to it would only
      // bounce them straight back to this screen.
      outerBack: context.canPop() ? () => context.go(AppRoutes.home) : null,
      onBack: !context.canPop() && cameFromGuard
          ? () => context.go(AppRoutes.home)
          : null,
      // Only offered when the user arrived on their own. Someone sent here
      // by a guard already chose the action that needs an account, so "keep
      // looking around" would just return them to a wall.
      trailing: cameFromGuard
          ? null
          : CardTextAction(
              label: 'Misafir',
              icon: AppIcons.proceed,
              onPressed: _isSubmitting
                  ? null
                  : () => context.go(AppRoutes.home),
            ),
      secondary: AlternativeSignIn(
        enabled: !_isSubmitting,
        returnTo: widget.returnTo,
      ),
      footer: AuthSwitchLink(
        question: 'Hesabınız yok mu?',
        action: 'Kayıt olun',
        onPressed: _isSubmitting
            ? null
            : () => context.push(
                AppRoutes.authPath(AppRoutes.signUp, returnTo: widget.returnTo),
              ),
      ),
      children: [
        if (failure != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space2 + 4),
            child: FlashNotice(
              key: _noticeKey,
              message: authFailureMessage(failure),
            ),
          ),
        NeonField(
          key: const ValueKey('email'),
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
        NeonField(
          key: const ValueKey('password'),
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
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        // **Under the field, not on its label line.** On the label it was
        // level with the word "ŞİFRE" and read as part of the field's name;
        // under the box it reads as what to do when the box is the problem,
        // which is when anybody looks for it.
        Align(
          alignment: Alignment.centerRight,
          child: TextLink(
            label: 'Şifremi unuttum',
            onPressed: _isSubmitting
                ? null
                : () => context.push(
                    AppRoutes.authPath(
                      AppRoutes.forgotPassword,
                      returnTo: widget.returnTo,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        PulseButton(
          label: 'Giriş yapın',
          trailingIcon: AppIcons.proceed,
          isLoading: _isSubmitting,
          onPressed: _isSubmitting ? null : _submit,
        ),
      ],
    );
  }
}
