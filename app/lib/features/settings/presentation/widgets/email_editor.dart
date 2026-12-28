import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/code_cells.dart';
import 'package:citymate/design_system/components/controls/neon_field.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:citymate/design_system/components/sheets/app_bottom_sheet.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/email_change.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/settings/application/email_change_controller.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EmailChangeRow extends ConsumerWidget {
  const EmailChangeRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    if (!canEditEmail(session)) return const SizedBox.shrink();
    final status = ref.watch(emailChangeProvider);
    return SettingsRow(
      icon: AppIcons.mail,
      label: 'E-posta adresi',
      subtitle: status.info?.pending == null
          ? 'Giriş adresini değiştir'
          : 'Onay bekleniyor',
      onTap: () {
        if (!identical(
          ref.read(authControllerProvider).sessionKey,
          session.sessionKey,
        )) {
          return;
        }
        unawaited(ref.read(emailChangeProvider.notifier).sync());
        unawaited(
          showAppBottomSheet<void>(
            context: context,
            enableDrag: false,
            builder: (_) => _EmailEditor(sessionKey: session.sessionKey),
          ),
        );
      },
    );
  }
}

class _EmailEditor extends ConsumerStatefulWidget {
  const _EmailEditor({required this.sessionKey});
  final Object sessionKey;

  @override
  ConsumerState<_EmailEditor> createState() => _EmailEditorState();
}

class _EmailEditorState extends ConsumerState<_EmailEditor> {
  final _draft = TextEditingController();
  bool _correcting = false;
  bool _renewed = false;
  bool _sending = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  String get _address => _draft.text.trim().toLowerCase();

  String? _validation(EmailChange info) {
    if (_address == info.current.toLowerCase()) {
      return 'Bu adresi zaten kullanıyorsunuz.';
    }
    return validateEmail(_address);
  }

  Future<void> _send() async {
    final status = ref.read(emailChangeProvider);
    final info = status.info;
    if (_sending ||
        status.busy ||
        info == null ||
        _validation(info) != null ||
        !identical(
          ref.read(authControllerProvider).sessionKey,
          widget.sessionKey,
        ) ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _sending = true);
    await ref.read(emailChangeProvider.notifier).sync(email: _address);
    if (!mounted ||
        !identical(
          ref.read(authControllerProvider).sessionKey,
          widget.sessionKey,
        )) {
      return;
    }
    setState(() {
      _sending = false;
      if (ref.read(emailChangeProvider).failure == null) {
        _renewed = _correcting;
        _correcting = false;
        _draft.clear();
      }
    });
  }

  String _message(AuthFailure failure) => switch (failure) {
    InvalidCodeFailure() =>
      'Kod hatalı veya süresi dolmuş. Seçtiğiniz adresi kontrol edin ya da yeni kod isteyin.',
    NetworkFailure() ||
    RateLimitedFailure() ||
    InvalidEmailFailure() => authFailureMessage(failure),
    InvalidCredentialsFailure() =>
      'Oturumunuz doğrulanamadı. Tekrar giriş yapın.',
    EmailAlreadyRegisteredFailure() =>
      'Bu adres kullanılamıyor. Farklı bir adres deneyin.',
    _ => 'E-posta işlemi tamamlanamadı. Tekrar deneyin.',
  };

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider);
    if (!canEditEmail(session) ||
        !identical(session.sessionKey, widget.sessionKey)) {
      final route = ModalRoute.of(context)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
      return const SizedBox.shrink();
    }
    final state = ref.watch(emailChangeProvider);
    final info = state.info;
    final pending = info?.pending;
    final editing =
        info != null && !state.confirmed && (pending == null || _correcting);
    final colors = context.colors;
    final body = AppTextStyles.body.copyWith(color: colors.textPrimary);
    const gap = SizedBox(height: AppSpacing.space2);

    return PopScope<void>(
      canPop: !_sending,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'E-posta adresi',
                  style: AppTextStyles.headingLarge.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              gap,
              if (info != null && pending != null && !editing)
                _AddressCodes(info: info, status: state, renewed: _renewed)
              else if (info != null) ...[
                Text(
                  'Etkin adres',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                Text(info.current, style: body),
                gap,
                if (state.confirmed)
                  Semantics(
                    liveRegion: true,
                    child: Text('E-posta adresiniz güncellendi.', style: body),
                  )
                else if (editing) ...[
                  NeonField(
                    controller: _draft,
                    label: 'Yeni e-posta adresi',
                    enabled: !state.busy,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    leadingIcon: AppIcons.mail,
                    errorText: _draft.text.isEmpty ? null : _validation(info),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _send(),
                  ),
                  gap,
                  Text(
                    _correcting
                        ? 'İki adrese de yeni kodlar gönderilir. Önceki kodlar geçersiz olur.'
                        : 'Her iki adrese de altı haneli birer kod göndereceğiz. İki kodu da girene kadar mevcut adresiniz geçerli kalır.',
                    style: body,
                  ),
                ],
              ],
              if (state.failure case final failure?) ...[
                gap,
                Semantics(
                  liveRegion: true,
                  child: Text(_message(failure), style: body),
                ),
              ],
              if (!state.confirmed) ...[
                gap,
                if (editing)
                  PulseButton(
                    label: _address == pending?.toLowerCase()
                        ? 'Yeniden gönder'
                        : 'Kodları gönder',
                    isLoading: _sending,
                    onPressed: state.busy || _validation(info) != null
                        ? null
                        : _send,
                  )
                else
                  PulseButton(
                    label: info == null ? 'Tekrar dene' : 'Durumu kontrol et',
                    variant: info == null
                        ? PulseButtonVariant.primary
                        : PulseButtonVariant.secondary,
                    isLoading: state.busy,
                    onPressed: state.busy
                        ? null
                        : () => ref.read(emailChangeProvider.notifier).sync(),
                  ),
                if (pending != null && !editing) ...[
                  const SizedBox(height: AppSpacing.space1),
                  PulseButton(
                    label: 'Düzelt veya yeniden gönder',
                    variant: PulseButtonVariant.secondary,
                    onPressed: state.busy
                        ? null
                        : () {
                            ref
                                .read(emailChangeProvider.notifier)
                                .clearCodeError();
                            setState(() {
                              _draft.text = pending;
                              _correcting = true;
                            });
                          },
                  ),
                ],
              ],
              const SizedBox(height: AppSpacing.half),
              PulseButton(
                label: 'Kapat',
                variant: PulseButtonVariant.quiet,
                tone: colors.textPrimary,
                onPressed: _sending ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// GoTrue reports a pending address but not which mailbox was verified.
/// Only advance automatically after a successful check in this sheet.
class _AddressCodes extends ConsumerStatefulWidget {
  const _AddressCodes({
    required this.info,
    required this.status,
    required this.renewed,
  });

  final EmailChange info;
  final EmailStatus status;
  final bool renewed;

  @override
  ConsumerState<_AddressCodes> createState() => _AddressCodesState();
}

class _AddressCodesState extends ConsumerState<_AddressCodes> {
  final _code = TextEditingController();
  bool _useNew = false;
  bool _accepted = false;

  @override
  void initState() {
    super.initState();
    _code.addListener(() {
      if (_code.text.isNotEmpty &&
          widget.status.failure is InvalidCodeFailure) {
        ref.read(emailChangeProvider.notifier).clearCodeError();
      }
    });
  }

  @override
  void didUpdateWidget(_AddressCodes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.info.matches(oldWidget.info)) {
      _code.clear();
      _useNew = false;
      _accepted = false;
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify(String code) async {
    if (!mounted || _code.text != code) return;
    _code.clear();
    if (ModalRoute.isCurrentOf(context) != true) return;
    final info = widget.info;
    final address = _useNew ? info.pending! : info.current;
    final result = await ref
        .read(emailChangeProvider.notifier)
        .verify(info, address, code);
    if (mounted && result != null && result.matches(info)) {
      setState(() {
        _accepted = true;
        _useNew = !_useNew;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final busy = widget.status.busy;
    final text = AppTextStyles.body.copyWith(color: colors.textPrimary);
    const gap = SizedBox(height: AppSpacing.space1);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            _accepted
                ? 'İlk kod doğrulandı.'
                : widget.renewed
                ? 'İki adrese de yeni kodlar gönderildi. Elinizdeki kodun adresini seçin.'
                : 'Kodu aldığınız adresi seçin. Birini doğruladıysanız diğeriyle devam edin.',
            style: text,
          ),
        ),
        gap,
        RadioGroup<bool>(
          groupValue: _useNew,
          onChanged: (value) {
            if (value == null || value == _useNew || busy || _accepted) return;
            _code.clear();
            ref.read(emailChangeProvider.notifier).clearCodeError();
            setState(() => _useNew = value);
          },
          child: Column(
            children: [
              for (final isNew in [false, true])
                Material(
                  color: isNew == _useNew ? colors.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                  child: RadioListTile<bool>(
                    value: isNew,
                    enabled: !busy && !_accepted,
                    contentPadding: EdgeInsets.zero,
                    fillColor: WidgetStatePropertyAll(colors.textPrimary),
                    title: Text(
                      isNew ? 'Yeni adres' : 'Mevcut adres',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      isNew ? widget.info.pending! : widget.info.current,
                      style: text,
                    ),
                    secondary: _accepted && isNew != _useNew
                        ? Icon(
                            AppIcons.fieldValid,
                            color: colors.textPrimary,
                            semanticLabel: 'Doğrulandı',
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        Semantics(
          liveRegion: true,
          child: Text(
            _useNew ? 'Yeni adrese gelen kod' : 'Mevcut adrese gelen kod',
            style: text,
          ),
        ),
        gap,
        CodeCells(
          key: ValueKey(_useNew),
          controller: _code,
          onCompleted: _verify,
          enabled: !busy,
          hasError: widget.status.failure is InvalidCodeFailure,
        ),
      ],
    );
  }
}
