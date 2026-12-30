import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/application/second_factor_provider.dart';
import 'package:citymate/features/auth/domain/second_factor.dart';
import 'package:citymate/features/auth/presentation/widgets/authenticator_code.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Only the router can move a verified session past this challenge.
class SecondFactorScreen extends ConsumerWidget {
  const SecondFactorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    if (!session.requiresSecondFactor || session.user == null) {
      return const SizedBox.shrink();
    }
    return _Challenge(
      key: ObjectKey(session.sessionKey),
      sessionKey: session.sessionKey,
    );
  }
}

class _Challenge extends ConsumerStatefulWidget {
  const _Challenge({required this.sessionKey, super.key});
  final Object sessionKey;

  @override
  ConsumerState<_Challenge> createState() => _ChallengeState();
}

class _ChallengeState extends ConsumerState<_Challenge> {
  List<AuthenticatorDevice> _devices = [];
  bool _busy = false;
  bool _lost = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_sync()));
  }

  bool get _active {
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return false;
    final session = ref.read(authControllerProvider);
    return session.requiresSecondFactor &&
        identical(widget.sessionKey, session.sessionKey);
  }

  bool get _backup => _lost && _devices.length > 1;

  Future<void> _sync([String? code]) async {
    if (!_active || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repository = ref.read(secondFactorProvider);
      final key = widget.sessionKey;
      if (code != null) {
        final device = _devices[_backup ? 1 : 0];
        await repository.verify(key, device.id, code);
      } else {
        final devices = await repository.devices(key);
        if (!_active) return;
        if (devices.isEmpty) throw SecondFactorFailure.unavailable;
        _devices = devices;
      }
    } on Object catch (error) {
      if (_active) _error = secondFactorMessage(error);
    } finally {
      if (_active) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    if (!_active || _busy) return;
    setState(() => _busy = true);
    await ref.read(authControllerProvider.notifier).signOut();
    if (_active) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) unawaited(_cancel());
    },
    child: SettingsPage(
      title: 'İki adımlı doğrulama',
      onBack: _cancel,
      children: [
        Icon(AppIcons.shield, size: 56, color: context.colors.accent),
        if (_devices.isEmpty) ...[
          if (_error case final message?) ...[
            AuthenticatorError(message),
            TextButton(onPressed: _sync, child: const Text('Tekrar dene')),
          ] else
            const Text(
              'Doğrulayıcılar yükleniyor…',
              textAlign: TextAlign.center,
            ),
        ] else ...[
          Semantics(
            header: true,
            liveRegion: true,
            child: Text(
              _backup ? 'Yedek doğrulayıcı' : 'Ana doğrulayıcı',
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyLarge.weighted(FontWeight.w800),
            ),
          ),
          AuthenticatorCode(
            key: ValueKey(_lost),
            autofocus: !_lost,
            busy: _busy,
            error: _error,
            verify: _sync,
          ),
          if (_lost)
            Semantics(
              liveRegion: true,
              child: Text(
                _backup
                    ? 'Giriş yaptıktan sonra Gizlilik ve güvenlik bölümünden kayıp doğrulayıcıyı kaldır.'
                    : 'Yedek doğrulayıcı kayıtlı değil. Doğrulama uygulamanın yedeğini geri yükleyip tekrar dene. Kodsuz giriş yapılamaz.',
                textAlign: TextAlign.center,
              ),
            ),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                    _error = null;
                    _lost = !_lost;
                  }),
            child: Text(
              _lost ? 'Ana doğrulayıcıya dön' : 'Cihazıma erişemiyorum',
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ],
    ),
  );
}
