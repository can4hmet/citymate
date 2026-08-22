import 'dart:async';

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/verification_channel.dart';
import 'package:citymate/features/auth/domain/verification_purpose.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_notice.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:citymate/features/auth/presentation/widgets/otp_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// "Type the code we sent you."
///
/// **One screen for both channels.** Signing up with an address and
/// signing in with a number end in the same place: six digits, a resend
/// with a countdown, and a way back to change what you typed. Splitting it
/// into an email screen and a phone screen would have duplicated the
/// cooldown, the lockout and the error handling, and the two copies would
/// have drifted the first time one of them was fixed.
///
/// **The code, not only the link.** Sign-up sends both; the link opens a
/// browser and hopes the person comes back, while the code is typed into
/// the app they are already looking at. §1.11 asks for the code, and this
/// is it.
class VerifyCodeScreen extends ConsumerStatefulWidget {
  const VerifyCodeScreen({
    required this.channel,
    required this.destination,
    super.key,
    this.purpose = VerificationPurpose.signUp,
    this.returnTo,
  });

  final VerificationChannel channel;

  /// What the digits are for. The screen is identical either way; the
  /// endpoint they are checked against and the screen after them are not.
  final VerificationPurpose purpose;

  /// The address or the E.164 number the code went to. Display and resend
  /// input only — never a claim about who the user is.
  final String destination;

  /// Where the user was heading before they were asked to verify.
  final String? returnTo;

  @override
  ConsumerState<VerifyCodeScreen> createState() => _VerifyCodeScreenState();
}

class _VerifyCodeScreenState extends ConsumerState<VerifyCodeScreen> {
  /// Matches the server's own send limit with a little headroom.
  static const Duration _cooldown = Duration(seconds: 60);

  final _code = TextEditingController();

  Timer? _ticker;
  int _secondsLeft = 0;
  bool _isVerifying = false;
  bool _isSending = false;
  bool _resent = false;
  AuthFailure? _failure;

  @override
  void initState() {
    super.initState();
    // The code was sent by whoever navigated here, so the countdown starts
    // now rather than on arrival at the resend button: offering "resend"
    // one second after the first message is how people end up with four
    // codes and no idea which one is live.
    _startCooldown();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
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

  Future<void> _verify(String code) async {
    if (_isVerifying) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _isVerifying = true;
      _failure = null;
    });

    try {
      final repository = ref.read(authRepositoryProvider);
      // A password reset is checked against a different endpoint from an
      // account activation, and the same six digits fail against the
      // wrong one — so the purpose decides the call, not the channel.
      final resetting = widget.purpose == VerificationPurpose.passwordReset;
      switch (widget.channel) {
        case VerificationChannel.email when resetting:
          await repository.verifyPasswordResetCode(
            email: widget.destination,
            code: code,
          );
        case VerificationChannel.email:
          await repository.verifyEmailCode(
            email: widget.destination,
            code: code,
          );
        case VerificationChannel.phone:
          await repository.verifyPhoneCode(
            phone: widget.destination,
            code: code,
          );
      }
      if (!mounted) return;
      // A reset ends in choosing a password, not in the app: the session
      // it just produced was reached without one, and leaving someone
      // inside on those terms is how a recovery link becomes a way in.
      if (resetting) {
        context.go(AppRoutes.newPassword);
        return;
      }
      // Otherwise: verified *and* signed in — both channels return a
      // session — so the destination is wherever they were going.
      context.go(safeReturnTarget(widget.returnTo));
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _failure = failure;
        // Cleared so the next attempt starts from an empty field rather
        // than asking the user to delete six wrong digits first.
        _code.clear();
      });
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  Future<void> _resend() async {
    if (_isSending || _secondsLeft > 0) return;
    setState(() {
      _isSending = true;
      _failure = null;
      _resent = false;
    });

    try {
      final repository = ref.read(authRepositoryProvider);
      switch (widget.channel) {
        case VerificationChannel.email
            when widget.purpose == VerificationPurpose.passwordReset:
          await repository.sendPasswordReset(widget.destination);
        case VerificationChannel.email:
          await repository.resendConfirmationEmail(widget.destination);
        case VerificationChannel.phone:
          await repository.startPhoneVerification(phone: widget.destination);
      }
      if (!mounted) return;
      setState(() => _resent = true);
      _startCooldown();
    } on AuthFailure catch (failure) {
      if (!mounted) return;
      setState(() => _failure = failure);
      // A rate limit is the one failure the countdown answers, so start it
      // instead of leaving the button pressable.
      if (failure is RateLimitedFailure) _startCooldown();
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  /// Where "wrong address / wrong number" goes back to.
  void _changeDestination() {
    switch (widget.channel) {
      case VerificationChannel.email
          when widget.purpose == VerificationPurpose.passwordReset:
        context.go(AppRoutes.forgotPassword);
      case VerificationChannel.email:
        context.go(AppRoutes.signUp);
      case VerificationChannel.phone:
        context.go(AppRoutes.phoneSignIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final failure = _failure;
    final onCooldown = _secondsLeft > 0;
    final byEmail = widget.channel == VerificationChannel.email;
    // A mangled deep link can arrive with nothing to verify. Rather than
    // showing six empty boxes that could never succeed, the screen says so
    // and offers the way back.
    final hasDestination = widget.destination.trim().isNotEmpty;

    final resetting = widget.purpose == VerificationPurpose.passwordReset;

    return AuthScaffold(
      title: resetting
          ? 'Kodu girin'
          : byEmail
          ? 'E-postanızı doğrulayın'
          : 'Numaranızı doğrulayın',
      subtitle: hasDestination
          ? (resetting
                ? 'Şifrenizi sıfırlamak için gönderdiğimiz altı haneli kodu '
                      'girin. Ardından yeni şifrenizi belirleyeceksiniz.'
                : byEmail
                ? 'Size altı haneli bir kod gönderdik. Kodu girdiğinizde '
                      'hesabınız etkinleşir.'
                : 'Size SMS ile altı haneli bir kod gönderdik.')
          : 'Kodun nereye gönderildiğini bu ekrandan okuyamıyoruz.',
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.signIn),
      children: [
        if (!hasDestination)
          AppButton(
            label: 'Giriş ekranına dön',
            onPressed: () => context.go(AppRoutes.signIn),
          )
        else ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.space2),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        byEmail ? 'GÖNDERİLDİĞİ ADRES' : 'GÖNDERİLDİĞİ NUMARA',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: colors.textTertiary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.half),
                      Text(
                        widget.destination,
                        style: AppTextStyles.body
                            .weighted(FontWeight.w800)
                            .copyWith(color: colors.textPrimary),
                      ),
                    ],
                  ),
                ),
                // Right where the mistake becomes visible. Someone who
                // mistyped their number finds out on this screen, and the
                // fix has to be here rather than two taps back.
                TextButton(
                  onPressed: _isVerifying ? null : _changeDestination,
                  child: const Text('Değiştir'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.space3),
          if (failure != null) ...[
            AuthNotice(message: authFailureMessage(failure)),
            const SizedBox(height: AppSpacing.space3),
          ] else if (_resent) ...[
            AuthNotice(
              message: byEmail
                  ? 'Yeni kod e-posta ile gönderildi.'
                  : 'Yeni kod SMS ile gönderildi.',
              tone: AuthNoticeTone.success,
            ),
            const SizedBox(height: AppSpacing.space3),
          ],
          OtpField(
            controller: _code,
            enabled: !_isVerifying,
            hasError: failure is InvalidCodeFailure,
            onCompleted: _verify,
          ),
          const SizedBox(height: AppSpacing.space3),
          // No "Doğrula" button: the field submits on its sixth digit. The
          // progress line below is what tells the user something is
          // happening, and it takes the space a button would have.
          if (_isVerifying)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colors.brand,
                  ),
                ),
                const SizedBox(width: AppSpacing.space1),
                Text(
                  'Kod doğrulanıyor…',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            )
          else
            Text(
              byEmail
                  ? 'Kod birkaç dakika içinde gelmezse spam klasörünü '
                        'kontrol edin.'
                  : 'SMS birkaç dakika içinde gelmezse numaranızı kontrol '
                        'edin.',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: colors.textTertiary,
                height: 1.5,
              ),
            ),
          const SizedBox(height: AppSpacing.space3),
          AppButton(
            label: onCooldown
                ? 'Yeni kod gönder ($_secondsLeft sn)'
                : 'Yeni kod gönder',
            variant: AppButtonVariant.secondary,
            isLoading: _isSending,
            onPressed: onCooldown || _isSending || _isVerifying
                ? null
                : _resend,
          ),
          // **The link is a second door to the same room.** The
          // confirmation email carries both a code and a link; whoever
          // tapped the link has already confirmed the address in a
          // browser, and coming back to six empty boxes with nothing left
          // to type is a dead end. Email only: an SMS has no link in it.
          if (byEmail && !resetting) ...[
            const SizedBox(height: AppSpacing.space1),
            AppButton(
              label: 'Bağlantıya tıkladım, giriş yapayım',
              variant: AppButtonVariant.text,
              onPressed: _isVerifying
                  ? null
                  : () => context.go(
                      widget.returnTo == null
                          ? AppRoutes.signIn
                          : AppRoutes.signInPathReturningTo(widget.returnTo!),
                    ),
            ),
          ],
        ],
      ],
    );
  }
}
