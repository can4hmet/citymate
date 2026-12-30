import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/settings/data/device_sessions_repository.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _title = 'Oturum açık cihazlar';

class DeviceSessionsRow extends ConsumerWidget {
  const DeviceSessionsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = ref.watch(authControllerProvider).sessionKey;
    return SettingsRow(
      label: _title,
      onTap: () {
        if (ModalRoute.isCurrentOf(context) != true) return;
        unawaited(openSettingsPage(context, _DeviceSessions(sessionKey: key)));
      },
    );
  }
}

class _DeviceSessions extends ConsumerStatefulWidget {
  const _DeviceSessions({required this.sessionKey});
  final Object sessionKey;

  @override
  ConsumerState<_DeviceSessions> createState() => _DeviceSessionsState();
}

enum _Action { refresh, more, signOut }

class _DeviceSessionsState extends ConsumerState<_DeviceSessions> {
  late final AppLifecycleListener _lifecycle;
  DialogRoute<bool>? _dialog;
  DevicePage? _page;
  _Action? _busy;
  String? _error;
  bool _confirmed = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _sync);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_sync()));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  bool _owns(AuthState state) =>
      state.isAuthenticated &&
      !state.needsRegistration &&
      !state.requiresPasswordReset &&
      identical(state.sessionKey, widget.sessionKey);

  bool get _active =>
      mounted &&
      (ModalRoute.isCurrentOf(context) ?? false) &&
      _owns(ref.read(authControllerProvider));

  Future<void> _sync([_Action action = _Action.refresh]) async {
    if (!_active || _busy != null || _dialog != null) return;
    setState(() {
      _busy = action;
      _error = null;
      _confirmed = false;
    });
    try {
      final repository = ref.read(deviceSessionsRepositoryProvider);
      final key = widget.sessionKey;
      final previous = _page?.sessions ?? const <DeviceSession>[];
      final result = switch (action) {
        _Action.refresh => await repository.read(key),
        _Action.more => await repository.read(key, offset: previous.length),
        _Action.signOut => await repository.signOutOthers(key),
      };
      if (!_active) return;
      if (action == _Action.signOut) {
        if (result.hasMore ||
            result.sessions.length != 1 ||
            !result.sessions.single.isCurrent) {
          throw DeviceSessionFailure.unconfirmed;
        }
        _confirmed = true;
      }
      _page = action == _Action.more
          ? DevicePage(
              sessions: [...previous, ...result.sessions],
              hasMore: result.hasMore,
            )
          : result;
    } on Object catch (error) {
      if (!_active) return;
      _page = null;
      _error = switch (error) {
        DeviceSessionFailure.network =>
          'İnternet bağlantını kontrol edip tekrar dene.',
        DeviceSessionFailure.denied =>
          'Oturumun doğrulanamadı. Tekrar giriş yap.',
        DeviceSessionFailure.busy =>
          'Çıkış işlemi sürüyor. Biraz bekleyip listeyi yenile.',
        DeviceSessionFailure.unconfirmed =>
          'Çıkış doğrulanamadı. Oturumları tekrar kontrol et.',
        _ => 'Oturumlara şu anda ulaşılamıyor. Daha sonra tekrar dene.',
      };
    } finally {
      if (_active) setState(() => _busy = null);
    }
  }

  Future<void> _confirm() async {
    if (!_active || _busy != null || _dialog != null) return;
    final dialog = _dialog = DialogRoute<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Diğer oturumlar kapatılsın mı?'),
        content: const Text(
          'Bu oturum açık kalacak. Diğer oturumlarda erişim anahtarının süresi dolana kadar hesabın kullanılabilir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Çıkış yap'),
          ),
        ],
      ),
    );
    final accepted = await Navigator.of(context).push(dialog);
    _dialog = null;
    if (accepted ?? false) await _sync(_Action.signOut);
  }

  @override
  Widget build(BuildContext context) {
    if (!_owns(ref.watch(authControllerProvider))) {
      final route = ModalRoute.of(context)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final dialog = _dialog;
        if (dialog != null && dialog.isActive) {
          dialog.navigator?.removeRoute(dialog);
        }
        if (route.isActive) route.navigator?.removeRoute(route);
      });
      return const SizedBox.shrink();
    }
    final sessions = _page?.sessions;
    final message =
        _error ??
        switch (_busy) {
          _Action.signOut => 'Diğer oturumlardan çıkış yapılıyor…',
          _Action.refresh || _Action.more => 'Oturumlar yükleniyor…',
          null when _confirmed => 'Diğer oturumlardan çıkış yapıldı.',
          null when sessions?.length == 1 => 'Başka açık oturum yok.',
          _ => null,
        };
    return PopScope<void>(
      canPop: _busy != _Action.signOut,
      child: SettingsPage(
        title: _title,
        emblem: const SettingsCategoryIcon(
          icon: AppIcons.devices,
          tint: AppColors.settingsBlue,
        ),
        action: _busy != null
            ? null
            : SettingsHeaderButton(
                label: 'Oturumları yenile',
                icon: AppIcons.refresh,
                onPressed: _sync,
              ),
        children: [
          if (sessions != null && sessions.isNotEmpty)
            SettingsGroup(title: 'Bu oturum', children: [_row(sessions.first)]),
          if (sessions != null && sessions.length > 1) ...[
            SettingsGroup(
              title: 'Diğer oturumlar',
              children: [for (final session in sessions.skip(1)) _row(session)],
            ),
            if (_busy == null) ...[
              if (_page!.hasMore)
                TextButton(
                  onPressed: () => _sync(_Action.more),
                  child: const Text('Daha fazla göster'),
                ),
              TextButton(
                onPressed: _confirm,
                style: TextButton.styleFrom(
                  foregroundColor: context.colors.error,
                ),
                child: const Text(
                  'Diğer oturumlardan çıkış yap',
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ],
          if (message != null)
            Semantics(
              liveRegion: true,
              child: Text(
                message,
                style: AppTextStyles.body.copyWith(
                  color: _error == null
                      ? context.colors.textSecondary
                      : context.colors.error,
                ),
              ),
            ),
          if (_error != null)
            TextButton(onPressed: _sync, child: const Text('Tekrar dene')),
        ],
      ),
    );
  }

  Widget _row(DeviceSession session) => SettingsRow(
    label: switch (session.platform) {
      'android' => 'Android',
      'ios' => 'iOS',
      _ => session.isCurrent ? 'Bu cihaz' : 'Diğer oturum',
    },
    subtitle: [
      'Giriş ${_date(session.startedAt)}',
      if (session.refreshedAt case final refreshed?)
        'Yenileme ${_date(refreshed)}',
    ].join('\n'),
  );

  String _date(DateTime timestamp) {
    final t = timestamp.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.day)}.${two(t.month)}.${t.year} ${two(t.hour)}:${two(t.minute)}';
  }
}
