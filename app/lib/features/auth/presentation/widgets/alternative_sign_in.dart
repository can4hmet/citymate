import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/provider_tile.dart';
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

/// The "veya" row: Google, Apple, phone.
///
/// **Phone replaces the GitHub button the reference designs carry.** A
/// developer-account provider makes sense on a developer tool; CityMate is
/// a city guide for people who mostly signed up for things with a phone
/// number, and §1.11 already requires phone sign-in with a six-digit code.
///
/// Phone opens its own screen and works end to end. Google makes the real
/// call and comes back with `ProviderUnavailableFailure` until the provider
/// is switched on in the Supabase project — a server state, so the screen
/// reports it rather than pretending the button is decorative. Apple is the
/// one method still stubbed: it needs a paid Apple developer account before
/// there is anything to call.
class AlternativeSignIn extends ConsumerStatefulWidget {
  const AlternativeSignIn({required this.enabled, super.key, this.returnTo});

  final bool enabled;

  /// Carried through the phone flow so a guest stopped mid-action lands
  /// back where they were.
  final String? returnTo;

  @override
  ConsumerState<AlternativeSignIn> createState() => _AlternativeSignInState();
}

class _AlternativeSignInState extends ConsumerState<AlternativeSignIn> {
  _Method? _busyWith;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled && _busyWith == null;

    return Column(
      children: [
        // One word. The longer version — "veya şununla devam edin" — is
        // what the rule is *for*, but between two hairlines on a 360px
        // screen it ellipsised to "veya şununl…", which says less than the
        // short label and looks broken doing it.
        const OrDivider(label: 'veya'),
        const SizedBox(height: AppSpacing.space2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final method in _offeredMethods) ...[
              if (method != _offeredMethods.first)
                const SizedBox(width: AppSpacing.space2),
              ProviderTile(
                label: method.label,
                semanticLabel: '${method.label} ile giriş yapın',
                enabled: enabled,
                isBusy: _busyWith == method,
                onPressed: () => _start(method),
                child: _markFor(context, method),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _markFor(BuildContext context, _Method method) => switch (method) {
    _Method.google => const GoogleMark(size: 24),
    _Method.apple => AppleMark(size: 24, color: context.colors.textPrimary),
    // The curved handset rather than a slab: "telephone" the method, not
    // "a phone" the object.
    _Method.phone => Icon(
      AppIcons.phone,
      size: 23,
      color: context.colors.textPrimary,
    ),
  };

  /// **Apple appears on Apple platforms and nowhere else.**
  ///
  /// It used to be offered everywhere and it could not work anywhere: the
  /// provider needs a paid Apple developer account, so on Android it was a
  /// button whose entire behaviour was a snackbar explaining that it does
  /// nothing. §1.6 does not allow a control that cannot do its job, and
  /// Apple's own rule is narrower than the button implied — "Sign in with
  /// Apple" is required alongside other social logins *on Apple platforms*,
  /// not on Android. Hiding it there removes a dead control and breaks no
  /// guideline; the case stays for when iOS ships.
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
    setState(() => _busyWith = _Method.google);
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      // Nothing else to do on success: the session arrives on the auth
      // state stream once the browser hands the callback back, and the
      // route guard moves the user on.
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      _say(authFailureMessage(failure));
    } finally {
      if (mounted) setState(() => _busyWith = null);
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

/// The reassurance line under the card.
///
/// One short sentence, and it has to be true: the app stores its session
/// keys in the device's secure area and talks to the server over TLS only
/// (§1.8). A trust badge that is not backed by anything costs more than it
/// earns.
class SecurityNote extends StatelessWidget {
  const SecurityNote({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(AppIcons.shield, size: 14, color: colors.textTertiary),
        const SizedBox(width: AppSpacing.half + 2),
        Flexible(
          child: Text(
            'Bilgileriniz şifreli olarak saklanır',
            style: AppTextStyles.bodySmall.copyWith(color: colors.textTertiary),
          ),
        ),
      ],
    );
  }
}
