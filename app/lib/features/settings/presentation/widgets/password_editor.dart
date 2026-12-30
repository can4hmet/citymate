import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/widgets/password_strength_meter.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool _active(AuthState session, Object key) =>
    session.isAuthenticated &&
    !session.needsRegistration &&
    !session.requiresPasswordReset &&
    identical(session.sessionKey, key);

class PasswordChangeRow extends ConsumerWidget {
  const PasswordChangeRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    final key = session.sessionKey;
    if (!_active(session, key)) return const SizedBox.shrink();
    return SettingsRow(
      label: 'Şifre değiştir',
      onTap: () async {
        if (ModalRoute.isCurrentOf(context) != true ||
            !_active(ref.read(authControllerProvider), key)) {
          return;
        }
        var saved = false;
        await openSettingsPage(
          context,
          _PasswordEditor(sessionKey: key, onSaved: () => saved = true),
        );
        if (saved &&
            context.mounted &&
            _active(ref.read(authControllerProvider), key)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Şifren güncellendi.')),
          );
        }
      },
    );
  }
}

class _PasswordEditor extends ConsumerStatefulWidget {
  const _PasswordEditor({required this.sessionKey, required this.onSaved});
  final Object sessionKey;
  final VoidCallback onSaved;

  @override
  ConsumerState<_PasswordEditor> createState() => _PasswordEditorState();
}

class _PasswordEditorState extends ConsumerState<_PasswordEditor> {
  final _current = TextEditingController();
  final _replacement = TextEditingController();
  final _next = FocusNode();
  late final AppLifecycleListener _lifecycle;
  bool _showCurrent = false;
  bool _showNew = false;
  bool _busy = false;
  String? _failure;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () {
        if (_showCurrent || _showNew) setState(_mask);
      },
    );
  }

  void _mask() {
    _showCurrent = false;
    _showNew = false;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _current.dispose();
    _replacement.dispose();
    _next.dispose();
    super.dispose();
  }

  bool get _same =>
      _current.text.isNotEmpty && _current.text == _replacement.text;
  bool get _ready =>
      !_busy &&
      !_same &&
      _current.text.isNotEmpty &&
      PasswordPolicy.isAcceptable(_replacement.text);

  bool get _here =>
      mounted &&
      (ModalRoute.isCurrentOf(context) ?? false) &&
      _active(ref.read(authControllerProvider), widget.sessionKey);

  Future<void> _submit() async {
    if (!_here || !_ready) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _mask();
      _busy = true;
      _failure = null;
    });
    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(
            userId: ref.read(authControllerProvider).user!.id,
            currentPassword: _current.text,
            newPassword: _replacement.text,
          )
          .timeout(const Duration(seconds: 30));
    } on Object catch (error) {
      if (!_here) return;
      if (error is InvalidCredentialsFailure) _current.clear();
      setState(() {
        _busy = false;
        _failure = switch (error) {
          InvalidCredentialsFailure() =>
            'Mevcut şifren doğrulanamadı. Şifreni unuttuysan giriş ekranındaki “Şifremi unuttum” seçeneğini kullan.',
          WeakPasswordFailure() => 'Lütfen daha güçlü bir şifre seç.',
          NetworkFailure() => authFailureMessage(error),
          RateLimitedFailure() => authFailureMessage(error),
          TimeoutException() =>
            'Şifre değişikliği doğrulanamadı. İnternet bağlantını kontrol et.',
          _ => 'Şifren değiştirilemedi. Daha sonra tekrar dene.',
        };
      });
      return;
    }
    if (!mounted || !_here) return;
    TextInput.finishAutofillContext();
    _current.clear();
    _replacement.clear();
    widget.onSaved();
    Navigator.of(context).pop();
  }

  Widget _field({required bool current}) {
    final label = current ? 'Mevcut şifre' : 'Yeni şifre';
    final visible = current ? _showCurrent : _showNew;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Text(
            label,
            style: AppTextStyles.body
                .weighted(FontWeight.w700)
                .copyWith(
                  color: context.colors.textPrimary,
                ),
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        Semantics(
          label: label,
          child: TextField(
            controller: current ? _current : _replacement,
            focusNode: current ? null : _next,
            autofocus: current,
            enabled: !_busy,
            obscureText: !visible,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            keyboardType: TextInputType.visiblePassword,
            autofillHints: current
                ? const [AutofillHints.password]
                : const [AutofillHints.newPassword],
            textInputAction: current
                ? TextInputAction.next
                : TextInputAction.done,
            onSubmitted: current
                ? (_) => _next.requestFocus()
                : (_) => _submit(),
            onChanged: (_) => setState(() => _failure = null),
            decoration: InputDecoration(
              suffixIcon: IconButton(
                tooltip: '${label}yi ${visible ? 'gizle' : 'göster'}',
                icon: Icon(
                  visible ? AppIcons.conceal : AppIcons.reveal,
                  size: 21,
                ),
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        if (current) {
                          _showCurrent = !visible;
                        } else {
                          _showNew = !visible;
                        }
                      }),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_active(ref.watch(authControllerProvider), widget.sessionKey)) {
      final route = ModalRoute.of(context)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
      return const SizedBox.shrink();
    }
    final colors = context.colors;
    final message = _same
        ? 'Yeni şifren mevcut şifrenden farklı olmalı.'
        : _failure;
    return PopScope<void>(
      canPop: !_busy,
      child: SettingsPage(
        title: 'Şifre değiştir',
        emblem: const SettingsCategoryIcon(
          icon: AppIcons.password,
          tint: AppColors.settingsBlue,
        ),
        children: [
          AutofillGroup(
            onDisposeAction: AutofillContextAction.cancel,
            child: SettingsGroup(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.space2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _field(current: true),
                      const SizedBox(height: AppSpacing.space2),
                      _field(current: false),
                      const SizedBox(height: AppSpacing.space1),
                      Theme(
                        data: Theme.of(context).copyWith(
                          extensions: [
                            colors.copyWith(textTertiary: colors.textSecondary),
                          ],
                        ),
                        child: PasswordStrengthMeter(
                          password: _replacement.text,
                        ),
                      ),
                      if (message != null) ...[
                        const SizedBox(height: AppSpacing.space1),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            message,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: colors.error,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          PulseButton(
            label: 'Şifreyi değiştir',
            onPressed: _ready ? _submit : null,
            isLoading: _busy,
          ),
        ],
      ),
    );
  }
}
