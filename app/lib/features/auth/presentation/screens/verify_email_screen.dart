import 'dart:async';

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_notice.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// "Check your inbox."
///
/// The screen a user lands on after signing up, and the one they are sent
/// to if they try to sign in before confirming. Its only real job is the
/// resend button, and the only interesting thing about that button is the
/// cooldown: the server rate-limits resends, so a button that can be
/// pressed freely mostly produces rate-limit errors. The countdown makes
/// the limit visible instead of surprising.
class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({required this.email, super.key});

  final String email;

  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  /// Matches the server's own limit with a little headroom.
  static const Duration _cooldown = Duration(seconds: 60);

  Timer? _ticker;
  int _secondsLeft = 0;
  bool _isSending = false;
  AuthFailure? _failure;
  bool _sentOnce = false;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _ticker?.cancel();
    setState(() => _secondsLeft = _cooldown.inSeconds);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _resend() async {
    if (_isSending || _secondsLeft > 0 || widget.email.isEmpty) return;
    setState(() {
      _isSending = true;
      _failure = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .resendConfirmationEmail(widget.email);
      if (!mounted) return;
      setState(() => _sentOnce = true);
      _startCooldown();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => _failure = failure);
      // A rate limit is the one failure where the countdown is the answer,
      // so start it rather than leaving the button pressable.
      if (failure is RateLimitedFailure) _startCooldown();
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final failure = _failure;
    final onCooldown = _secondsLeft > 0;
    // A deep link can land here with no address — from an email client
    // that mangled the URL, or a hand-typed link. Without one there is
    // nothing to resend to, so the screen says so plainly and sends the
    // user somewhere that works instead of showing an empty box and a
    // button that would fail.
    final hasEmail = widget.email.trim().isNotEmpty;

    return AuthScaffold(
      title: 'Gelen kutunuzu kontrol edin',
      subtitle: hasEmail
          ? 'Hesabınızı etkinleştirmek için size bir doğrulama bağlantısı '
                'gönderdik. Bağlantıya tıkladıktan sonra giriş '
                'yapabilirsiniz.'
          : 'Hangi adrese gönderdiğimizi bu ekrandan okuyamıyoruz. Giriş '
                'yapmayı deneyin: adresiniz doğrulanmamışsa oradan yeni bir '
                'bağlantı isteyebilirsiniz.',
      // Back goes to sign-in, not into the sign-up form: the account
      // already exists, so returning to sign-up would only produce a
      // duplicate attempt.
      onBack: () => context.go(AppRoutes.signIn),
      children: [
        if (!hasEmail) ...[
          AppButton(
            label: 'Giriş ekranına dön',
            onPressed: () => context.go(AppRoutes.signIn),
          ),
        ] else ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.space2),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'GÖNDERİLDİĞİ ADRES',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
                const SizedBox(height: AppSpacing.half),
                Text(
                  widget.email,
                  style: AppTextStyles.body.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.space3),
          if (failure != null) ...[
            AuthNotice(message: authFailureMessage(failure)),
            const SizedBox(height: AppSpacing.space3),
          ] else if (_sentOnce) ...[
            const AuthNotice(
              message: 'Doğrulama e-postası yeniden gönderildi.',
              tone: AuthNoticeTone.success,
            ),
            const SizedBox(height: AppSpacing.space3),
          ],
          Text(
            'E-posta birkaç dakika içinde gelmezse spam veya gereksiz klasörünü '
            'kontrol edin.',
            style: AppTextStyles.bodySmall.copyWith(
              color: colors.textTertiary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: AppSpacing.space3),
          AppButton(
            label: onCooldown
                ? 'Tekrar gönder ($_secondsLeft sn)'
                : 'Doğrulama e-postasını tekrar gönder',
            variant: AppButtonVariant.secondary,
            isLoading: _isSending,
            onPressed: onCooldown || _isSending ? null : _resend,
          ),
          const SizedBox(height: AppSpacing.space2),
          AppButton(
            label: 'Giriş ekranına dön',
            variant: AppButtonVariant.text,
            onPressed: () => context.go(AppRoutes.signIn),
          ),
        ],
      ],
    );
  }
}
