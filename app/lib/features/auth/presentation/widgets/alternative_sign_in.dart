import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/provider_tile.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/widgets/brand_marks.dart';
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
/// Google and Apple return through the same registered mobile callback.
/// Disabled providers are reported before the browser opens.
class AlternativeSignIn extends ConsumerStatefulWidget {
  const AlternativeSignIn({required this.enabled, super.key, this.returnTo});

  final bool enabled;

  /// Carried through phone and browser sign-in so a guest stopped mid-action lands
  /// back where they were.
  final String? returnTo;

  @override
  ConsumerState<AlternativeSignIn> createState() => _AlternativeSignInState();
}

class _AlternativeSignInState extends ConsumerState<AlternativeSignIn> {
  _Method? _busyWith;
  bool _awaitingBrowser = false;

  @override
  Widget build(BuildContext context) {
    // The browser can return after the launch future completes. A pushed
    // form is invisible to the router's redirect, and another form may
    // still be mounted underneath it. Only the visible one can navigate.
    ref.listen(authControllerProvider, (_, next) {
      if (!_awaitingBrowser || !next.isAuthenticated) return;
      _awaitingBrowser = false;
      if (widget.enabled && (ModalRoute.isCurrentOf(context) ?? false)) {
        context.go(safeReturnTarget(widget.returnTo));
      }
    });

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
              // Expanded, so three tiles share whatever the card has rather
              // than each insisting on 62px and the row running off the
              // edge. Each one caps itself at 62 and centres in its share.
              Expanded(
                child: ProviderTile(
                  label: method.label,
                  semanticLabel: '${method.label} ile giriş yapın',
                  enabled: enabled,
                  isBusy: _busyWith == method,
                  onPressed: () => _start(method),
                  child: _markFor(context, method),
                ),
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

  static const List<_Method> _offeredMethods = [
    _Method.phone,
    _Method.google,
    _Method.apple,
  ];

  Future<void> _start(_Method method) async {
    switch (method) {
      case _Method.phone:
        await context.push(
          AppRoutes.authPath(AppRoutes.phoneSignIn, returnTo: widget.returnTo),
        );
      case _Method.google:
      case _Method.apple:
        await _signInWithBrowser(method);
    }
  }

  Future<void> _signInWithBrowser(_Method method) async {
    setState(() => _busyWith = method);
    _awaitingBrowser = true;
    try {
      final auth = ref.read(authRepositoryProvider);
      if (method == _Method.google) {
        await auth.signInWithGoogle();
      } else {
        await auth.signInWithApple();
      }
    } on AuthFailure catch (failure) {
      _awaitingBrowser = false;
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
