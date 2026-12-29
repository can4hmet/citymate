import 'dart:async';

import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/presentation/form_validators.dart';
import 'package:citymate/features/settings/data/phone_change_repository.dart';
import 'package:citymate/features/settings/presentation/widgets/contact_change_form.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool _allowed(AuthState session) =>
    session.isAuthenticated &&
    !session.needsRegistration &&
    !session.requiresPasswordReset;

class PhoneChangeRow extends ConsumerWidget {
  const PhoneChangeRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    if (!_allowed(session)) return const SizedBox.shrink();
    bool active() {
      final latest = ref.read(authControllerProvider);
      return _allowed(latest) &&
          identical(latest.sessionKey, session.sessionKey);
    }

    return SettingsRow(
      label: 'Telefon',
      value: 'Ekle veya değiştir',
      onTap: () async {
        if (!active() || ModalRoute.isCurrentOf(context) != true) return;
        var saved = false;
        await openSettingsPage(
          context,
          _PhoneEditor(
            sessionKey: session.sessionKey,
            onSaved: () => saved = true,
          ),
        );
        if (saved && context.mounted && active()) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Telefon numaran güncellendi.')),
          );
        }
      },
    );
  }
}

class _PhoneEditor extends ConsumerStatefulWidget {
  const _PhoneEditor({required this.sessionKey, required this.onSaved});
  final Object sessionKey;
  final VoidCallback onSaved;

  @override
  ConsumerState<_PhoneEditor> createState() => _PhoneEditorState();
}

class _PhoneEditorState extends ConsumerState<_PhoneEditor> {
  final _draft = TextEditingController();
  final _code = TextEditingController();
  bool _loaded = false;
  bool _busy = false;
  String? _current;
  PhoneChallenge? _challenge;
  PhoneChangeFailure? _failure;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_submit()));
  }

  @override
  void dispose() {
    _draft.dispose();
    _code.dispose();
    super.dispose();
  }

  bool _sameSession(AuthState session) =>
      _allowed(session) && identical(session.sessionKey, widget.sessionKey);

  bool get _active =>
      mounted &&
      (ModalRoute.isCurrentOf(context) ?? false) &&
      _sameSession(ref.read(authControllerProvider));

  // Reject malformed pasted prefixes before normalisePhone strips punctuation.
  String? get _validation {
    final raw = _draft.text.trim();
    final error = validatePhone(raw);
    if (error != null) return error;
    final compact = raw.replaceAll(RegExp('[ ()-]'), '');
    if (!RegExp(r'^(?:\+?90|0)?5[0-9]{9}$').hasMatch(compact)) {
      return 'Geçerli bir cep telefonu numarası gir. Örneğin 0555 111 22 33.';
    }
    return normalisePhone(raw) == _current
        ? 'Bu numarayı zaten kullanıyorsun.'
        : null;
  }

  void _back() {
    if (!_active || _busy) return;
    if (_challenge == null) {
      Navigator.of(context).pop();
      return;
    }
    _code.clear();
    setState(() {
      _challenge = null;
      _failure = null;
    });
  }

  Future<void> _submit() async {
    if (!_active || _busy) return;
    final challenge = _challenge;
    if (_loaded &&
        (challenge == null ? _validation != null : _code.text.length != 6)) {
      return;
    }
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      final userId = ref.read(authControllerProvider).user!.id;
      final phones = ref.read(phoneChangeRepositoryProvider);
      if (!_loaded) {
        final number = await phones.read(userId);
        if (!_active) return;
        _current = number;
        _loaded = true;
      } else if (challenge == null) {
        final first = await phones.start(userId, normalisePhone(_draft.text)!);
        if (!_active) return;
        if (first.current != (_current != null)) {
          // The server saw a different account state. Reload before retrying.
          _loaded = false;
          throw PhoneChangeFailure.unavailable;
        }
        _challenge = first;
      } else {
        final code = _code.text;
        _code.clear();
        final next = await phones.verify(userId, challenge, code);
        if (!mounted || !_active) return;
        if (next == null) {
          widget.onSaved();
          Navigator.of(context).pop();
        } else {
          _challenge = next;
        }
      }
    } on Object catch (error) {
      if (!_active) return;
      _failure = error is PhoneChangeFailure
          ? error
          : PhoneChangeFailure.unavailable;
      if (_failure == PhoneChangeFailure.expired) _challenge = null;
    } finally {
      if (_active) setState(() => _busy = false);
    }
  }

  String? get _message => switch (_failure) {
    PhoneChangeFailure.invalid =>
      _challenge == null
          ? 'Bu numara kullanılamıyor. Farklı bir numara dene.'
          : 'Kod hatalı. SMS ile gelen kodu kontrol et.',
    PhoneChangeFailure.expired =>
      'Kodun süresi doldu. Yeniden kod almak için Devam et’e dokun.',
    PhoneChangeFailure.limited =>
      'Çok fazla deneme yaptın. Bir süre bekleyip tekrar dene.',
    PhoneChangeFailure.denied => 'Oturumun doğrulanamadı. Tekrar giriş yap.',
    PhoneChangeFailure.network =>
      'İnternet bağlantısı kurulamadı. Bağlantını kontrol edip tekrar dene.',
    PhoneChangeFailure.unavailable =>
      'Telefon doğrulaması şu anda kullanılamıyor. Daha sonra tekrar dene.',
    null => _draft.text.isEmpty || _challenge != null ? null : _validation,
  };

  @override
  Widget build(BuildContext context) {
    if (!_sameSession(ref.watch(authControllerProvider))) {
      final route = ModalRoute.of(context)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
      return const SizedBox.shrink();
    }

    final busy = _busy || (!_loaded && _failure == null);
    final editing = _challenge == null;
    final ready =
        !_loaded || (editing ? _validation == null : _code.text.length == 6);
    return PopScope<void>(
      canPop: editing && !busy,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _back();
      },
      child: ContactChangeForm(
        phone: true,
        loaded: _loaded,
        current: _current,
        pending: normalisePhone(_draft.text),
        step: switch (_challenge?.current) {
          null => ContactStep.entry,
          true => ContactStep.current,
          false => ContactStep.next,
        },
        input: editing ? _draft : _code,
        busy: busy,
        error: _message,
        onBack: _back,
        onChanged: () => setState(() => _failure = null),
        submit: busy || !ready ? null : _submit,
      ),
    );
  }
}
