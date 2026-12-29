import 'dart:async';

import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/email_change.dart';
import 'package:citymate/features/auth/presentation/auth_failure_messages.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/settings/application/email_change_controller.dart';
import 'package:citymate/features/settings/presentation/widgets/contact_change_form.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EmailChangeRow extends ConsumerWidget {
  const EmailChangeRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    if (!canEditEmail(session)) return const SizedBox.shrink();
    ref.watch(emailChangeProvider);
    bool sameSession() =>
        context.mounted &&
        identical(
          ref.read(authControllerProvider).sessionKey,
          session.sessionKey,
        );
    return SettingsRow(
      label: 'E-posta adresi',
      value: session.user!.email,
      onTap: () async {
        if (!sameSession() || ModalRoute.isCurrentOf(context) != true) return;
        unawaited(ref.read(emailChangeProvider.notifier).sync());
        await openSettingsPage(
          context,
          _EmailEditor(sessionKey: session.sessionKey),
        );
        if (context.mounted &&
            sameSession() &&
            ref.read(emailChangeProvider).confirmed) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('E-posta adresin güncellendi.')),
          );
        }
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
  final _code = TextEditingController();
  ContactStep _step = ContactStep.entry;

  @override
  void initState() {
    super.initState();
    _draft.text = ref.read(emailChangeProvider).info?.pending ?? '';
  }

  bool get _editing => _step == ContactStep.entry;
  String get _address => _draft.text.trim().toLowerCase();
  bool get _active {
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return false;
    final session = ref.read(authControllerProvider);
    return canEditEmail(session) &&
        identical(session.sessionKey, widget.sessionKey);
  }

  @override
  void dispose() {
    _draft.dispose();
    _code.dispose();
    super.dispose();
  }

  String? _validation(EmailChange info) =>
      _address == info.current.toLowerCase()
      ? 'Bu adresi zaten kullanıyorsun.'
      : validateEmail(_address);

  void _go(ContactStep step) {
    _code.clear();
    ref.read(emailChangeProvider.notifier).clearError();
    setState(() => _step = step);
  }

  void _back() {
    if (!_active || ref.read(emailChangeProvider).busy) return;
    if (_editing) {
      Navigator.of(context).pop();
    } else {
      _go(ContactStep.entry);
    }
  }

  void _refresh(EmailStatus? before, EmailStatus after) {
    if (!_active || after.busy) return;
    if (after.confirmed) {
      Navigator.of(context).pop();
    } else if (after.info?.pending != before?.info?.pending) {
      // A different device may have replaced the pending request.
      _code.clear();
      _draft.text = after.info?.pending ?? '';
      setState(() => _step = ContactStep.entry);
    }
  }

  Future<void> _submit({bool resend = false}) async {
    if (!_active) return;
    final state = ref.read(emailChangeProvider);
    if (state.busy) return;
    final auth = ref.read(emailChangeProvider.notifier);
    final info = state.info;
    if (info == null) {
      await auth.sync();
    } else if (_editing) {
      if (_validation(info) != null) return;
      if (!resend && _address == info.pending?.toLowerCase()) {
        _go(
          state.verified == info.current
              ? ContactStep.next
              : ContactStep.current,
        );
        return;
      }
      final result = await auth.sync(email: _address);
      if (!_active || result?.pending == null) return;
      _draft.text = result!.pending!;
      _go(ContactStep.current);
    } else {
      final address = _step == ContactStep.current
          ? info.current
          : info.pending;
      if (address == null || _code.text.length != 6) return;
      final verification = auth.verify(info, address, _code.text);
      _code.clear();
      final result = await verification;
      if (_active && result != null && result.matches(info)) {
        // A restored request can also have accepted the new address first.
        _go(address == info.current ? ContactStep.next : ContactStep.current);
      }
    }
  }

  String _message(AuthFailure failure) => switch (failure) {
    InvalidCodeFailure() =>
      'Kod hatalı veya süresi dolmuş. Yeni kod istemek için önceki adıma dön.',
    NetworkFailure() ||
    RateLimitedFailure() ||
    InvalidEmailFailure() => authFailureMessage(failure),
    InvalidCredentialsFailure() => 'Oturumun doğrulanamadı. Tekrar giriş yap.',
    EmailAlreadyRegisteredFailure() =>
      'Bu adres kullanılamıyor. Farklı bir adres dene.',
    _ => 'E-posta işlemi tamamlanamadı. Tekrar dene.',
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
    ref.listen(emailChangeProvider, _refresh);
    final state = ref.watch(emailChangeProvider);
    final info = state.info;
    final unchanged = info?.pending?.toLowerCase() == _address;
    final validation = _editing && info != null ? _validation(info) : null;
    final ready =
        info == null ||
        (_editing ? validation == null : _code.text.length == 6);
    return PopScope<void>(
      canPop: _editing && !state.busy,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: ContactChangeForm(
        step: _step,
        loaded: info != null,
        current: info?.current,
        pending: info?.pending,
        input: _editing ? _draft : _code,
        busy: state.busy,
        error: state.failure != null
            ? _message(state.failure!)
            : _draft.text.isEmpty
            ? null
            : validation,
        onBack: _back,
        onChanged: () {
          ref.read(emailChangeProvider.notifier).clearError();
          setState(() {});
        },
        submit: state.busy || !ready ? null : _submit,
        options: _editing && unchanged && !state.busy
            ? PopupMenuButton<bool>(
                icon: const Icon(AppIcons.more),
                tooltip: 'Diğer seçenekler',
                itemBuilder: (_) => [
                  if (state.verified == null)
                    const PopupMenuItem(
                      value: false,
                      child: Text('Mevcut adresimi zaten doğruladım'),
                    ),
                  const PopupMenuItem(
                    value: true,
                    child: Text('Kodları yeniden gönder'),
                  ),
                ],
                onSelected: (resend) {
                  if (!_active || ref.read(emailChangeProvider).busy) return;
                  if (resend) {
                    unawaited(_submit(resend: true));
                  } else {
                    _go(ContactStep.next);
                  }
                },
              )
            : null,
      ),
    );
  }
}
