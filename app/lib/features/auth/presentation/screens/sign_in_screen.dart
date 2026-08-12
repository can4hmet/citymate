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
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/auth/presentation/widgets/alternative_sign_in.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_notice.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Sign-in.
///
/// Reached two ways, and the difference matters: opened deliberately from
/// the account screen, or thrown up in front of a guest who just tried to
/// review or book something. In the second case [returnTo] carries where
/// they were going, the copy acknowledges it, and the route guard puts
/// them back there afterwards rather than dropping them on the home
/// screen (§1.11).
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
    final cameFromGuard = widget.returnTo != null;

    return AuthScaffold(
      title: 'Giriş yapın',
      subtitle: cameFromGuard
          ? 'Giriş yaptıktan sonra bıraktığınız yere dönersiniz.'
          : 'Devam etmek için hesabınıza giriş yapın.',
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.home),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              'Hesabınız yok mu?',
              style: AppTextStyles.body.copyWith(color: colors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: _isSubmitting
                ? null
                : () => context.push(AppRoutes.signUp),
            child: const Text('Kayıt olun'),
          ),
        ],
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
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.half),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _isSubmitting
                ? null
                : () => context.push(AppRoutes.forgotPassword),
            child: const Text('Şifremi unuttum'),
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        AppButton(
          label: 'Giriş yapın',
          trailingIcon: AppIcons.proceed,
          isLoading: _isSubmitting,
          onPressed: _canSubmit ? _submit : null,
        ),
        const SizedBox(height: AppSpacing.space3),
        AlternativeSignIn(enabled: !_isSubmitting),
        // Only offered when the user arrived on their own. Someone sent
        // here by a guard already chose the action that needs an account,
        // so "continue as guest" would just return them to a wall.
        if (!cameFromGuard) ...[
          const SizedBox(height: AppSpacing.space1),
          AppButton(
            label: 'Misafir olarak devam et',
            variant: AppButtonVariant.text,
            onPressed: _isSubmitting ? null : () => context.go(AppRoutes.home),
          ),
        ],
      ],
    );
  }
}
