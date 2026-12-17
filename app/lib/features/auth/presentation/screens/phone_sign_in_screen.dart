import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/flash_notice.dart';
import 'package:citymate/design_system/components/controls/neon_field.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/verification_channel.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/auth/presentation/widgets/auth_shell.dart';
import 'package:citymate/features/auth/presentation/widgets/consent_section.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Sign in — or sign up — with a phone number.
///
/// **There is no separate phone sign-up, and that is not a shortcut.**
/// With no password to choose and no address to confirm, "create an
/// account with this number" and "sign in with this number" are the same
/// two steps: send a code, check it. Offering two buttons that do the
/// same thing would be asking the user about our data model.
///
/// The consequence is that this screen has to collect at sign-up time what
/// a sign-up form would have collected — a name, and agreement to the
/// documents §12 requires — while staying out of the way of someone who
/// already has an account. Both are optional-looking and neither is:
/// the name is used only if an account is created, and the consent is
/// mandatory because it might be.
class PhoneSignInScreen extends ConsumerStatefulWidget {
  const PhoneSignInScreen({super.key, this.returnTo});

  final String? returnTo;

  @override
  ConsumerState<PhoneSignInScreen> createState() => _PhoneSignInScreenState();
}

class _PhoneSignInScreenState extends ConsumerState<PhoneSignInScreen> {
  final _phone = TextEditingController();
  final _name = TextEditingController();

  bool _accepted = false;
  bool _triedToSubmit = false;
  bool _isSubmitting = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _triedToSubmit = true);
    final phone = normalisePhone(_phone.text);
    if (phone == null || !_accepted || _isSubmitting) return;

    final decision = ConsentDecisions(
      documentVersion: LegalDocuments.currentVersion,
      accepted: _accepted,
    );
    FocusScope.of(context).unfocus();
    setState(() {
      _isSubmitting = true;
      _failure = null;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .startPhoneVerification(phone: phone, displayName: _name.text);
      if (!mounted) return;
      // push, not go: "Değiştir" on the code screen comes back here with
      // the number still typed in.
      await context.push(
        AppRoutes.verifyCodePath(
          channel: VerificationChannel.phone.wireValue,
          destination: phone,
          returnTo: widget.returnTo,
        ),
        extra: (destination: phone, decision: decision),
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
    final colors = context.colors;
    final failure = _failure;

    return AuthShell(
      // The same arrival scene sign-in uses: a different door into the same
      // account, not a different kind of screen.
      title: 'Telefonla devam edin',
      subtitle:
          'Numaranıza altı haneli bir kod göndereceğiz. Hesabınız yoksa '
          'kod doğrulandığında oluşturulur.',
      onBack: () => context.canPop()
          ? context.pop()
          : context.go(AppRoutes.signInPathReturningTo(widget.returnTo)),
      children: [
        if (failure != null) ...[
          FlashNotice(message: authFailureMessage(failure)),
          const SizedBox(height: AppSpacing.space3),
        ],
        NeonField(
          key: const ValueKey('phone'),
          label: 'Telefon',
          hint: '0555 111 22 33',
          leadingIcon: AppIcons.phone,
          controller: _phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.telephoneNumber],
          // Digits, spaces and a leading + only: everything else is noise
          // normalisePhone would strip anyway, and rejecting it at the
          // keyboard is quieter than rejecting it at submit.
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9+ ]')),
            LengthLimitingTextInputFormatter(17),
          ],
          validator: validatePhone,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.space1 + 4),
        NeonField(
          key: const ValueKey('name'),
          label: 'Adınız',
          hint: 'İlk kez giriyorsanız',
          leadingIcon: AppIcons.person,
          controller: _name,
          keyboardType: TextInputType.name,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.name],
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.space1),
        Text(
          'Adınız yalnızca hesabınız ilk kez oluşturulurken kullanılır; '
          'boş bırakırsanız sonradan Hesabım’dan ekleyebilirsiniz.',
          style: AppTextStyles.bodySmall.copyWith(
            color: colors.textTertiary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        // **The same widget the email form uses, not a copy of it.** This
        // screen started with its own consent block and the duplicate went
        // wrong in the way duplicates do: the document names ended up as
        // three loose buttons under the sentence that had just named them,
        // wrapping onto two ragged lines. ConsentSection sets them as
        // links inside the sentence itself, which is both tidier and the
        // shape §12 asks for — the documents openable from where they are
        // mentioned.
        ConsentSection(
          acceptedRequired: _accepted,
          enabled: !_isSubmitting,
          showRequiredError: _triedToSubmit,
          onRequiredChanged: (value) => setState(() => _accepted = value),
        ),
        const SizedBox(height: AppSpacing.space2),
        PulseButton(
          label: 'Kod gönderin',
          trailingIcon: AppIcons.proceed,
          isLoading: _isSubmitting,
          // Not disabled while incomplete: a greyed-out button says
          // nothing about which field is the problem. Pressing it marks
          // the form as attempted and shows every unmet rule at once.
          onPressed: _isSubmitting ? null : _submit,
        ),
        const SizedBox(height: AppSpacing.space2),
        PulseButton(
          label: 'E-posta ile devam edin',
          variant: PulseButtonVariant.quiet,
          onPressed: _isSubmitting
              ? null
              : () => context.canPop()
                    ? context.pop()
                    : context.go(
                        AppRoutes.signInPathReturningTo(widget.returnTo),
                      ),
        ),
      ],
    );
  }
}
