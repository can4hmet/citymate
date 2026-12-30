import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/verification_code_field.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/domain/second_factor.dart';
import 'package:flutter/material.dart';

String secondFactorMessage(Object failure) => switch (failure) {
  SecondFactorFailure.changed =>
    'Doğrulayıcı listesi değişti. Listeyi yenileyip tekrar onayla.',
  SecondFactorFailure.invalid =>
    'Kod hatalı veya süresi dolmuş. Uygulamadaki yeni kodu dene.',
  SecondFactorFailure.limited =>
    'Çok fazla deneme yaptın. Biraz bekleyip tekrar dene.',
  SecondFactorFailure.denied => 'Oturumun doğrulanamadı. Tekrar giriş yap.',
  SecondFactorFailure.network =>
    'İnternet bağlantını kontrol edip tekrar dene.',
  SecondFactorFailure.busy => 'Bir işlem sürüyor. Biraz bekleyip tekrar dene.',
  _ => 'Doğrulama şu anda kullanılamıyor. Daha sonra tekrar dene.',
};

class AuthenticatorError extends StatelessWidget {
  const AuthenticatorError(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: AppTextStyles.bodySmall.copyWith(color: context.colors.error),
    ),
  );
}

/// Codes stay in this field until explicit submission, a device change or blur
/// of the application. No auto-fill from an unrelated SMS.
class AuthenticatorCode extends StatefulWidget {
  const AuthenticatorCode({
    required this.verify,
    required this.busy,
    required this.error,
    this.autofocus = false,
    super.key,
  });

  final ValueChanged<String> verify;
  final bool busy;
  final String? error;
  final bool autofocus;

  @override
  State<AuthenticatorCode> createState() => _AuthenticatorCodeState();
}

class _AuthenticatorCodeState extends State<AuthenticatorCode> {
  final _input = TextEditingController();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _clear);
  }

  void _clear() {
    _input.clear();
    setState(() {});
  }

  void _submit() {
    if (widget.busy || _input.text.length != 6) return;
    final code = _input.text;
    _clear();
    widget.verify(code);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final error = _input.text.isEmpty ? widget.error : null;
    return Column(
      spacing: AppSpacing.space2,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Doğrulama uygulamandaki 6 haneli kodu gir.',
          textAlign: TextAlign.center,
        ),
        LayoutBuilder(
          builder: (_, box) => VerificationCodeField(
            input: _input,
            width: box.maxWidth,
            busy: widget.busy,
            autofocus: widget.autofocus,
            obscure: true,
            accent: dark ? AppColors.gradientTop : context.colors.brand,
            hasError: error != null,
            onChanged: () => setState(() {}),
          ),
        ),
        if (error != null) AuthenticatorError(error),
        FilledButton(
          onPressed: widget.busy || _input.text.length != 6 ? null : _submit,
          style: FilledButton.styleFrom(minimumSize: const Size(44, 55)),
          child: Text(widget.busy ? 'Kontrol ediliyor…' : 'Kontrol et'),
        ),
      ],
    );
  }
}
