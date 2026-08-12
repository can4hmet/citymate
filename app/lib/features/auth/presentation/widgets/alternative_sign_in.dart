import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/presentation/widgets/brand_marks.dart';
import 'package:flutter/material.dart';

/// The "or continue with" row: Google, Apple, phone.
///
/// **Phone replaces the GitHub button the reference design carries.** A
/// developer-account provider makes sense on a developer tool; CityMate is
/// a city guide for people who mostly signed up for things with a phone
/// number, and §1.11 already requires phone sign-in with a six-digit code.
///
/// **None of the three is connected yet, and each says so when tapped.**
/// Google and Apple need their providers enabled in the Supabase project;
/// phone needs an SMS provider configured on top of that. §1.6 forbids a
/// button that does nothing when pressed — it does not require every
/// method to exist before the screen that will hold them can. What it
/// rules out is silence, so each of these answers, names what is missing,
/// and points at the method that does work. The moment a provider is
/// switched on, one branch here is replaced by the real call and nothing
/// else on this screen changes.
class AlternativeSignIn extends StatelessWidget {
  const AlternativeSignIn({required this.enabled, super.key});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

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
            for (final method in _Method.values) ...[
              if (method != _Method.values.first)
                const SizedBox(width: AppSpacing.space2),
              _MethodButton(
                method: method,
                enabled: enabled,
                onPressed: () => _explain(context, method),
              ),
            ],
          ],
        ),
      ],
    );
  }

  void _explain(BuildContext context, _Method method) {
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(
            '${method.label} ile giriş henüz açık değil. Şimdilik '
            'e-posta ve şifrenizle giriş yapabilirsiniz.',
          ),
        ),
      );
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
          color: colors.surfaceMuted.withValues(alpha: 0.55),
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

/// The circular brand mark that opens the panel in the reference design.
class AuthBrandMark extends StatelessWidget {
  const AuthBrandMark({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: 66,
      height: 66,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.surfaceMuted.withValues(alpha: 0.5),
        border: Border.all(color: colors.hairline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space1 + 2),
        child: Image.asset(
          'assets/brand/mark.png',
          fit: BoxFit.contain,
          semanticLabel: 'CityMate',
        ),
      ),
    );
  }
}
