import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/widgets/brand_marks.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The "or continue with" row: Google, Apple, phone.
///
/// **Phone replaces the GitHub button the reference design carries.** A
/// developer-account provider makes sense on a developer tool; CityMate is
/// a city guide for people who mostly signed up for things with a phone
/// number, and §1.11 already requires phone sign-in with a six-digit code.
///
/// Phone opens its own screen and works end to end. Google makes the real
/// call and comes back with `ProviderUnavailableFailure` until the
/// provider is switched on in the Supabase project — which is a server
/// state, so the screen reports it rather than pretending the button is
/// decorative. Apple is the one method still stubbed: it needs a paid
/// Apple developer account before there is anything to call.
class AlternativeSignIn extends ConsumerStatefulWidget {
  const AlternativeSignIn({required this.enabled, super.key, this.returnTo});

  final bool enabled;

  /// Carried through the phone flow so a guest who was stopped mid-action
  /// lands back where they were.
  final String? returnTo;

  @override
  ConsumerState<AlternativeSignIn> createState() => _AlternativeSignInState();
}

class _AlternativeSignInState extends ConsumerState<AlternativeSignIn> {
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = widget.enabled && !_busy;

    return Column(
      children: [
        // Hairlines as sized boxes rather than `Divider`s, and the label
        // flexible. `Divider` carries its own intrinsic width, so two of
        // them either side of a fixed-width label overflowed the row by
        // 134px on a 320px phone — before any text scaling was applied.
        Row(
          children: [
            Expanded(child: Container(height: 1, color: colors.hairline)),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space2,
                ),
                child: Text(
                  'veya',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
              ),
            ),
            Expanded(child: Container(height: 1, color: colors.hairline)),
          ],
        ),
        const SizedBox(height: AppSpacing.space2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final method in _offeredMethods) ...[
              if (method != _offeredMethods.first)
                const SizedBox(width: AppSpacing.space2),
              _MethodButton(
                method: method,
                enabled: enabled,
                onPressed: () => _start(method),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// **Apple appears on Apple platforms and nowhere else.**
  ///
  /// It used to be offered everywhere and it could not work anywhere: the
  /// provider needs a paid Apple developer account, so on Android it was a
  /// button whose entire behaviour was a snackbar explaining that it does
  /// nothing. §1.6 does not allow a control that cannot do its job, and
  /// Apple's own rule is narrower than the button implied — "Sign in with
  /// Apple" is required alongside other social logins *on Apple platforms*,
  /// not on Android. Hiding it there removes a dead control and breaks no
  /// guideline; the case is still here for when iOS ships.
  static final List<_Method> _offeredMethods = [
    _Method.google,
    if (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS)
      _Method.apple,
    _Method.phone,
  ];

  Future<void> _start(_Method method) async {
    switch (method) {
      case _Method.phone:
        final path = widget.returnTo == null
            ? AppRoutes.phoneSignIn
            : '${AppRoutes.phoneSignIn}?${AppRoutes.returnToParam}='
                  '${Uri.encodeQueryComponent(widget.returnTo!)}';
        await context.push(path);
      case _Method.google:
        await _signInWithGoogle();
      case _Method.apple:
        // The only stub left, and it names what is missing rather than
        // failing silently (§1.6).
        _say(
          'Apple ile giriş henüz açık değil. E-posta veya telefonla devam '
          'edebilirsiniz.',
        );
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      // Nothing else to do on success: the session arrives on the auth
      // state stream once the browser hands the callback back, and the
      // route guard moves the user on.
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _say(authFailureMessage(failure));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _say(String message) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

enum _Method {
  google('Google'),
  apple('Apple'),
  phone('Telefon')
  ;

  const _Method(this.label);

  final String label;
}

class _MethodButton extends StatelessWidget {
  const _MethodButton({
    required this.method,
    required this.enabled,
    required this.onPressed,
  });

  final _Method method;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: '${method.label} ile giriş yapın',
      child: SizedBox(
        // 56, not the 44 floor: these sit in a row of three with nothing
        // else competing for the width, and a cramped circle in that much
        // space reads as an afterthought.
        width: 56,
        height: 56,
        child: Material(
          // Opaque. The translucency was for a glass panel that no longer
          // exists; over the sheet it only made the fill look faded.
          color: colors.surfaceMuted,
          shape: CircleBorder(side: BorderSide(color: colors.hairline)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: Center(
              child: Opacity(
                opacity: enabled ? 1 : 0.45,
                child: switch (method) {
                  _Method.google => const GoogleMark(size: 24),
                  _Method.apple => AppleMark(
                    size: 24,
                    color: colors.textPrimary,
                  ),
                  // The curved handset rather than a slab: "telephone" the
                  // method, not "a phone" the object.
                  _Method.phone => Icon(
                    AppIcons.phone,
                    size: 23,
                    color: colors.textPrimary,
                  ),
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The reassurance line under the panel.
///
/// One short sentence, and it has to be true: the app stores its session
/// keys in the device's secure area and talks to the server over TLS only
/// (§1.8). A trust badge that is not backed by anything is the kind of
/// thing that costs more than it earns.
class SecurityNote extends StatelessWidget {
  const SecurityNote({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(AppIcons.shield, size: 15, color: colors.textTertiary),
        const SizedBox(width: AppSpacing.half),
        Flexible(
          child: Text(
            'Bilgileriniz şifreli olarak saklanır',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textTertiary,
            ),
          ),
        ),
      ],
    );
  }
}
