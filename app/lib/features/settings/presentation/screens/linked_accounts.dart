import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/presentation/widgets/brand_marks.dart';
import 'package:citymate/features/settings/data/linked_accounts_repository.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LinkedAccountsRow extends ConsumerWidget {
  const LinkedAccountsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = ref.watch(authControllerProvider).sessionKey;
    return SettingsRow(
      label: 'Bağlı hesaplar',
      onTap: () {
        if (ModalRoute.isCurrentOf(context) != true) return;
        unawaited(openSettingsPage(context, _LinkedAccounts(sessionKey: key)));
      },
    );
  }
}

class _LinkedAccounts extends ConsumerStatefulWidget {
  const _LinkedAccounts({required this.sessionKey});
  final Object sessionKey;

  @override
  ConsumerState<_LinkedAccounts> createState() => _LinkedAccountsState();
}

class _LinkedAccountsState extends ConsumerState<_LinkedAccounts> {
  late final AppLifecycleListener _lifecycle;
  DialogRoute<bool>? _dialog;
  List<AccountMethod>? _methods;
  SocialProvider? _pending;
  AccountMethod? _removed;
  String? _message;
  bool _failed = false;
  bool _busy = false;
  bool _resumed = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_pending == null) return;
        // A quick browser return can precede the platform launch response.
        if (_busy) {
          _resumed = true;
        } else {
          unawaited(_sync());
        }
      },
    );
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

  Future<void> _sync({SocialProvider? link, AccountMethod? unlink}) async {
    if (!_active || _busy) return;
    if ((link != null || unlink != null) && _pending != null) return;
    setState(() {
      _busy = true;
      _message = null;
      _failed = false;
      _resumed = false;
    });
    var opening = false;
    try {
      final repository = ref.read(linkedAccountsRepositoryProvider);
      final id = ref.read(authControllerProvider).user!.id;
      if (link != null) {
        opening = true;
        _pending = link;
        await repository.link(id, link).timeout(const Duration(seconds: 30));
        opening = false;
        if (!_active) return;
        if (!_resumed) {
          _message =
              'Tarayıcıda ${link.label} ile devam et. Geri döndüğünde durumu yenileyebilirsin.';
          return;
        }
      } else if (unlink != null) {
        await repository.unlink(id, unlink);
        if (!_active) return;
        _removed = unlink;
      }
      final methods = await repository.read(id);
      if (!_active) return;
      // Only the refreshed list can confirm a browser callback or removal.
      if (_pending case final provider?) {
        final connected = methods.any(
          (m) => m.provider == provider && m.linked,
        );
        _message = connected
            ? '${provider.label} hesabın bağlandı.'
            : '${provider.label} bağlantısı doğrulanmadı. İşlemi tamamladıysan durumu yenile.';
      } else if (_removed case final method?) {
        final remains = methods.any(
          (m) =>
              m.provider == method.provider &&
              m.identityId == method.identityId,
        );
        _message = remains
            ? '${method.provider.label} bağlantısı hâlâ etkin.'
            : '${method.provider.label} bağlantısı kaldırıldı.';
      }
      _methods = methods;
      _pending = null;
      _removed = null;
    } on Object catch (error) {
      if (!_active) return;
      if (opening) _pending = null;
      _failed = true;
      _methods = null;
      _message = switch (error) {
        TimeoutException() || AccountLinkFailure.network =>
          'İnternet bağlantısı kurulamadı. Bağlantını kontrol edip tekrar dene.',
        AccountLinkFailure.disabled =>
          'Bu giriş yöntemi şu anda kullanılamıyor.',
        AccountLinkFailure.protected =>
          'Bağlantıyı kaldırmadan önce başka bir giriş yöntemi ekle.',
        AccountLinkFailure.denied =>
          'Oturumun doğrulanamadı. Tekrar giriş yap.',
        AccountLinkFailure.conflict =>
          'Hesap bağlantısı değişmiş veya başka bir hesapta kullanılıyor. Durumu yenile.',
        AccountLinkFailure.limited =>
          'Çok fazla deneme yaptın. Bir süre bekleyip tekrar dene.',
        _ => 'Bağlı hesaplara şu anda ulaşılamıyor. Daha sonra tekrar dene.',
      };
    } finally {
      if (_active) setState(() => _busy = false);
    }
  }

  String? _masked(AccountMethod method) {
    final local = method.email?.split('@').first.trim();
    if (local == null || local.isEmpty) return null;
    final letters = local.characters;
    return '${letters.first}•••${letters.length > 3 ? letters.last : ''}@•••';
  }

  Future<void> _confirm(AccountMethod method) async {
    if (!_active || _busy || _dialog != null || !method.canUnlink) return;
    final label = method.provider.label;
    final address = _masked(method);
    final dialog = _dialog = DialogRoute<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('$label bağlantısı kaldırılsın mı?'),
        content: Text(
          '${address == null ? '' : '$address\n\n'}Bu hesapla artık CityMate’e giriş yapamazsın. $label hesabın silinmez.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kaldır'),
          ),
        ],
      ),
    );
    final accepted = await Navigator.of(context).push(dialog);
    _dialog = null;
    if (accepted ?? false) await _sync(unlink: method);
  }

  Widget _row(AccountMethod method) {
    final provider = method.provider;
    final email = _masked(method);
    final subtitle = [
      if (method.linked) email == null ? 'Bağlı' : 'Bağlı · $email',
      if (!method.available) 'Bu giriş yöntemi şu anda kullanılamıyor.',
      if (method.linked && !method.canUnlink)
        'Bağlantıyı kaldırmadan önce başka bir giriş yöntemi ekle.',
    ];
    final enabled =
        !_busy &&
        _pending == null &&
        (method.linked ? method.canUnlink : method.available);
    return SettingsRow(
      leading: switch (provider) {
        SocialProvider.google => const GoogleMark(size: 23),
        SocialProvider.apple => AppleMark(
          size: 24,
          color: context.colors.textPrimary,
        ),
      },
      label: provider.label,
      value: !enabled
          ? null
          : method.linked
          ? 'Bağlantıyı kaldır'
          : 'Bağla',
      subtitle: subtitle.isEmpty ? null : subtitle.join('\n'),
      onTap: !enabled
          ? null
          : method.linked
          ? () => _confirm(method)
          : () => _sync(link: provider),
    );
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
    final methods = _methods;
    return PopScope<void>(
      canPop: !_busy,
      child: SettingsPage(
        title: 'Bağlı hesaplar',
        emblem: const SettingsCategoryIcon(
          icon: AppIcons.link,
          tint: AppColors.settingsIndigo,
        ),
        children: [
          if (methods != null && methods.isNotEmpty)
            SettingsGroup(
              title: 'Giriş yöntemleri',
              children: [for (final method in methods) _row(method)],
            ),
          if (_message != null || _busy || methods == null || methods.isEmpty)
            Semantics(
              liveRegion: true,
              child: Text(
                _message ??
                    (methods != null && methods.isEmpty && !_busy
                        ? 'Görüntülenecek giriş yöntemi yok.'
                        : 'Bağlı hesaplar kontrol ediliyor…'),
                style: AppTextStyles.body.copyWith(
                  color: _failed
                      ? context.colors.error
                      : context.colors.textSecondary,
                ),
              ),
            ),
          if (!_busy && (methods != null || _failed))
            Center(
              child: TextButton(
                onPressed: _sync,
                child: Text(_failed ? 'Tekrar dene' : 'Durumu yenile'),
              ),
            ),
        ],
      ),
    );
  }
}
