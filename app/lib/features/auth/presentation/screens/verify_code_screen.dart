import 'dart:async';

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/code_cells.dart';
import 'package:citymate/design_system/components/controls/flash_notice.dart';
import 'package:citymate/design_system/components/controls/orbit_dots.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/components/controls/text_link.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/verification_channel.dart';
import 'package:citymate/features/auth/domain/verification_purpose.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_shell.dart';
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
    this.consents,
  });

  final VerificationChannel channel;
  final VerificationConsent? consents;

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

  /// Set the instant the server accepts the code, and never cleared: the
  /// screen is leaving. It runs the confirmation flush across the six cells
  /// so the last thing the user sees is the code being accepted rather than
  /// an abrupt route change (§1.5 — meaningful actions get a small
  /// celebration, not a cut).
  bool _isVerified = false;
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
      final consent =
          !resetting && widget.consents?.destination == widget.destination
          ? widget.consents?.decision
          : null;
      switch (widget.channel) {
        case VerificationChannel.email when resetting:
          await repository.verifyPasswordResetCode(
            email: widget.destination,
            code: code,
          );
          // The same auth redirect handles recovery codes and links.
          return;
        case VerificationChannel.email:
          await repository.verifyEmailCode(
            consents: consent,
            email: widget.destination,
            code: code,
          );
        case VerificationChannel.phone:
          await repository.verifyPhoneCode(
            consents: consent,
            phone: widget.destination,
            code: code,
          );
      }
      if (!mounted) return;
      setState(() => _isVerified = true);
      // Long enough for the flush to cross all six cells and be read as an
      // answer, short enough that nobody waiting to get in notices they
      // waited. Aborted if the screen goes away first.
      await Future<void>.delayed(const Duration(milliseconds: 520));
      if (!mounted) return;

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
        context.go(
          AppRoutes.authPath(AppRoutes.signUp, returnTo: widget.returnTo),
        );
      case VerificationChannel.phone:
        context.go(
          AppRoutes.authPath(AppRoutes.phoneSignIn, returnTo: widget.returnTo),
        );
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

    void goToSignIn() => context.go(
      AppRoutes.signInPathReturningTo(resetting ? null : widget.returnTo),
    );

    return AuthShell(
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
      onBack: () => context.canPop() ? context.pop() : goToSignIn(),
      children: [
        if (!hasDestination)
          PulseButton(
            label: 'Giriş ekranına dön',
            onPressed: goToSignIn,
          )
        else ...[
          Container(
            padding: const EdgeInsets.all(AppSpacing.space2),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.space1,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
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
                // Right where the mistake becomes visible. Someone who
                // mistyped their number finds out on this screen, and the
                // fix has to be here rather than two taps back.
                TextLink(
                  label: 'Değiştir',
                  onPressed: _isVerifying ? null : _changeDestination,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.space3),
          if (failure != null) ...[
            FlashNotice(message: authFailureMessage(failure)),
            const SizedBox(height: AppSpacing.space3),
          ] else if (_resent) ...[
            FlashNotice(
              message: byEmail
                  ? 'Yeni kod e-posta ile gönderildi.'
                  : 'Yeni kod SMS ile gönderildi.',
              tone: FlashTone.success,
            ),
            const SizedBox(height: AppSpacing.space3),
          ],
          CodeCells(
            controller: _code,
            enabled: !_isVerifying,
            hasError: failure is InvalidCodeFailure,
            isVerified: _isVerified,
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
                // Not a CircularProgressIndicator: §1.2 rules out the
                // spinning ring, and shrinking it to 16px does not make it a
                // different thing.
                OrbitDots(color: colors.accent, width: 34, height: 14),
                const SizedBox(width: AppSpacing.space1),
                Flexible(
                  child: Text(
                    'Kod doğrulanıyor…',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: colors.textSecondary,
                    ),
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
          PulseButton(
            label: onCooldown
                ? 'Yeni kod gönder ($_secondsLeft sn)'
                : 'Yeni kod gönder',
            variant: PulseButtonVariant.secondary,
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
            PulseButton(
              label: 'Bağlantıya tıkladım, giriş yapayım',
              variant: PulseButtonVariant.quiet,
              onPressed: _isVerifying ? null : goToSignIn,
            ),
          ],
        ],
      ],
    );
  }
}
