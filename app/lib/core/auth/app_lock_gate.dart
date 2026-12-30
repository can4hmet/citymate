import 'dart:async';

import 'package:citymate/core/auth/app_lock_controller.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/backdrop/auth_backdrop.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

bool _blocked(AppLockState state) =>
    state.loading || state.readFailed || state.locked;

/// Lives above the Router so even a dialog or a new deep link stays covered.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  final _pointers = <int>{};
  bool _routerCanPop = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(
      appLockControllerProvider.select(_blocked),
      (previous, blocked) {
        if (blocked) {
          // Offstage blocks new touches. Cancel any gesture already in flight.
          _pointers
            ..forEach(WidgetsBinding.instance.cancelPointer)
            ..clear();
        }
        if (previous == null && !blocked) return;
        // Android may otherwise handle back itself when the router is at root.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          NavigationNotification(
            canHandlePop: _locked || _routerCanPop,
          ).dispatch(context);
        });
      },
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _locked => _blocked(ref.read(appLockControllerProvider));

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      ref.read(appLockControllerProvider.notifier).lifecycle(state);

  // Registered before the Router's back dispatcher, including predictive back.
  @override
  Future<bool> didPopRoute() async => _locked;

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) => _locked;

  void _continue() {
    final state = ref.read(appLockControllerProvider);
    if (state.loading || state.busy) return;
    final controller = ref.read(appLockControllerProvider.notifier);
    if (state.readFailed) {
      unawaited(controller.load());
    } else if (state.locked) {
      unawaited(controller.unlock());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appLockControllerProvider);
    final blocked = _blocked(state);
    return Stack(
      fit: StackFit.expand,
      children: [
        NotificationListener<NavigationNotification>(
          onNotification: (event) {
            _routerCanPop = event.canHandlePop;
            return blocked;
          },
          child: Visibility(
            visible: !blocked,
            maintainState: true,
            child: Listener(
              onPointerDown: (event) => _pointers.add(event.pointer),
              onPointerUp: (event) => _pointers.remove(event.pointer),
              onPointerCancel: (event) => _pointers.remove(event.pointer),
              child: widget.child,
            ),
          ),
        ),
        if (blocked) _LockPanel(state: state, onPressed: _continue),
      ],
    );
  }
}

class _LockPanel extends StatelessWidget {
  const _LockPanel({required this.state, required this.onPressed});

  final AppLockState state;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final message = state.loading
        ? 'Kilit ayarı kontrol ediliyor…'
        : state.message ??
              (state.readFailed
                  ? 'Kilit ayarı okunamadı. Tekrar dene.'
                  : 'Biyometrik doğrulama veya bu cihazın ekran kilidiyle devam et.');
    return Material(
      color: colors.voidColor,
      child: AuthBackdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.space3),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Column(
                  spacing: AppSpacing.space2,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(AppIcons.appLock, size: 64, color: colors.accent),
                    Semantics(
                      header: true,
                      child: Text(
                        state.loading ? 'CityMate' : 'CityMate kilitli',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.headingLarge.copyWith(
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.body.copyWith(
                          color:
                              !state.loading &&
                                  (state.readFailed || state.message != null)
                              ? colors.error
                              : colors.textSecondary,
                        ),
                      ),
                    ),
                    if (!state.loading)
                      FilledButton(
                        onPressed: state.busy ? null : onPressed,
                        child: Text(
                          state.busy
                              ? 'Doğrulanıyor…'
                              : state.readFailed
                              ? 'Tekrar dene'
                              : 'Kilidi aç',
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
