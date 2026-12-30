import 'dart:async';
import 'dart:typed_data';

import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/application/second_factor_provider.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/second_factor.dart';
import 'package:citymate/features/auth/presentation/widgets/authenticator_code.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

const _title = 'İki adımlı doğrulama';

bool _allowed(AuthState state) =>
    state.isAuthenticated &&
    !state.needsRegistration &&
    !state.requiresPasswordReset &&
    !state.requiresSecondFactor;

class SecondFactorRow extends ConsumerWidget {
  const SecondFactorRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    if (!session.isAuthenticated) {
      return SettingsRow(
        label: _title,
        value: 'Giriş yapın',
        onTap: () => openSignIn(context),
      );
    }
    if (!_allowed(session)) {
      return const SettingsRow(
        label: _title,
        subtitle: 'Hesap doğrulaması gerekli',
      );
    }
    return SettingsRow(
      label: _title,
      onTap: () {
        if (ModalRoute.isCurrentOf(context) != true) return;
        unawaited(
          openSettingsPage(context, _Manager(sessionKey: session.sessionKey)),
        );
      },
    );
  }
}

class _Manager extends ConsumerStatefulWidget {
  const _Manager({required this.sessionKey});
  final Object sessionKey;

  @override
  ConsumerState<_Manager> createState() => _ManagerState();
}

class _ManagerState extends ConsumerState<_Manager> {
  List<AuthenticatorDevice>? _devices;
  DialogRoute<bool>? _dialog;
  AuthenticatorSetup? _setup;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_sync()));
  }

  bool _owns(AuthState state) =>
      _allowed(state) && identical(state.sessionKey, widget.sessionKey);

  bool get _active =>
      mounted &&
      (ModalRoute.isCurrentOf(context) ?? false) &&
      _owns(ref.read(authControllerProvider));

  Future<void> _sync({
    bool enroll = false,
    String? code,
    ({String id, Set<String> devices})? remove,
  }) async {
    if (!_active || _busy || _dialog != null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repository = ref.read(secondFactorProvider);
      final key = widget.sessionKey;
      if (enroll) {
        final setup = await repository.enroll(key);
        if (_active) _setup = setup;
        return;
      }
      if (code != null) {
        await repository.verify(key, _setup!.id, code);
        if (!_active) return;
        setState(() => _setup = null);
      } else if (remove != null) {
        await repository.remove(
          key,
          remove.id,
          confirmedDevices: remove.devices,
        );
        if (!_active) return;
      }
      final devices = await repository.devices(key);
      if (_active) _devices = devices;
    } on Object catch (error) {
      if (!_active) return;
      if (_setup == null) _devices = null;
      _error = secondFactorMessage(error);
    } finally {
      if (_active) setState(() => _busy = false);
    }
  }

  void _abandon() {
    if (!_active || _busy || _setup == null) return;
    setState(() => _setup = null);
    unawaited(_sync());
  }

  Future<void> _confirm(AuthenticatorDevice device, String label) async {
    if (!_active || _busy || _dialog != null) return;
    final devices = _devices!.map((d) => d.id).toSet();
    final last = devices.length == 1;
    final dialog = _dialog = DialogRoute<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('$label kaldırılsın mı?'),
        content: Text(
          last
              ? 'Son doğrulayıcıyı kaldırırsan iki adımlı doğrulama kapanacak. Girişte artık ek kod istenmeyecek.'
              : 'Bu cihazın kodları artık geçerli olmayacak. Diğer doğrulayıcına erişebildiğinden emin ol.',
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
    if (accepted ?? false) {
      await _sync(remove: (id: device.id, devices: devices));
    }
  }

  Widget _row(AuthenticatorDevice device, int index) {
    final label = index == 0 ? 'Ana doğrulayıcı' : 'Yedek doğrulayıcı';
    final t = device.createdAt.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return SettingsRow(
      label: label,
      value: 'Kaldır',
      subtitle:
          'Eklendi ${two(t.day)}.${two(t.month)}.${t.year} ${two(t.hour)}:${two(t.minute)}',
      onTap: () => _confirm(device, label),
    );
  }

  Widget _list(List<AuthenticatorDevice> devices) => SettingsGroup(
    title: 'Doğrulayıcılar',
    footnote: switch (devices.length) {
      0 =>
        'Etkinleştirdiğinde giriş için doğrulama uygulamandaki kod da gerekir.',
      1 =>
        'Bu cihazı kaybedersen hesabına erişimini kaybedebilirsin. Farklı bir cihazda yedek doğrulayıcı kur.',
      _ =>
        'Bir cihazını kaybedersen diğeriyle giriş yapıp kayıp doğrulayıcıyı buradan kaldır.',
    },
    children: [
      if (devices.isEmpty)
        const SettingsRow(label: 'İki adımlı doğrulama kapalı'),
      for (final (index, item) in devices.indexed) _row(item, index),
      if (devices.length < 2)
        SettingsRow(
          label: devices.isEmpty
              ? 'Doğrulayıcı ekle'
              : 'Yedek doğrulayıcı ekle',
          onTap: () => _sync(enroll: true),
        ),
    ],
  );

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
    final setup = _setup;
    return PopScope<void>(
      canPop: !_busy && setup == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _abandon();
      },
      child: SettingsPage(
        key: ValueKey(setup != null),
        title: _title,
        emblem: const SettingsCategoryIcon(
          icon: AppIcons.shield,
          tint: AppColors.settingsBlue,
        ),
        onBack: setup == null ? null : _abandon,
        action: setup == null && !_busy
            ? SettingsHeaderButton(
                label: 'Doğrulayıcıları yenile',
                icon: AppIcons.refresh,
                onPressed: _sync,
              )
            : null,
        children: [
          if (setup != null) ...[
            _Pairing(setup: setup),
            AuthenticatorCode(
              busy: _busy,
              error: _error,
              verify: (code) => _sync(code: code),
            ),
          ] else if (_busy)
            Semantics(
              liveRegion: true,
              child: const Text('Doğrulayıcılar kontrol ediliyor…'),
            )
          else if (_error case final message?) ...[
            AuthenticatorError(message),
            TextButton(onPressed: _sync, child: const Text('Tekrar dene')),
          ] else if (_devices case final devices?)
            _list(devices),
        ],
      ),
    );
  }
}

class _Pairing extends StatefulWidget {
  const _Pairing({required this.setup});
  final AuthenticatorSetup setup;

  @override
  State<_Pairing> createState() => _PairingState();
}

class _PairingState extends State<_Pairing> {
  late final AppLifecycleListener _lifecycle;
  bool _showKey = false;
  bool _showQr =
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () => setState(() {
        _showKey = false;
        _showQr = false;
      }),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpacing.space1,
    children: [
      const Text(
        'Karekodu doğrulama uygulamanla tara veya kurulum anahtarını elle gir. İkisini de kimseyle paylaşma.',
        textAlign: TextAlign.center,
      ),
      if (_showQr)
        ColoredBox(
          color: AppColors.onBrand,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.space2),
            child: SvgPicture(
              _QrLoader(widget.setup.qrSvg),
              width: 200,
              height: 200,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const AuthenticatorError(
                'Karekod okunamadı. Kurulum anahtarını kullan.',
              ),
            ),
          ),
        )
      else
        TextButton(
          onPressed: () => setState(() => _showQr = true),
          child: const Text('Karekodu göster'),
        ),
      TextButton(
        onPressed: () => setState(() => _showKey = !_showKey),
        child: Text(
          _showKey ? 'Kurulum anahtarını gizle' : 'Kurulum anahtarını göster',
          textAlign: TextAlign.center,
        ),
      ),
      if (_showKey)
        ExcludeSemantics(
          child: Text(
            widget.setup.secret,
            style: AppTextStyles.body.weighted(FontWeight.w700),
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
          ),
        ),
    ],
  );
}

// A pairing QR must not remain in flutter_svg's global decoded asset cache.
class _QrLoader extends SvgStringLoader {
  const _QrLoader(super._svg);

  @override
  Future<ByteData> loadBytes(BuildContext? context) {
    final key = cacheKey(context);
    return super.loadBytes(context).whenComplete(() => svg.cache.evict(key));
  }
}
