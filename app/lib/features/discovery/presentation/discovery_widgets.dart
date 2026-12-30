import 'package:citymate/design_system/components/feedback/app_empty_state.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/discovery/application/discovery_controller.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DiscoveryRows<T> extends ConsumerWidget {
  const DiscoveryRows({
    required this.provider,
    required this.empty,
    required this.row,
    this.title,
    super.key,
  });

  final AsyncNotifierProvider<DiscoveryFeed<T>, PageSlice<T>> provider;
  final String empty;
  final String? title;
  final Widget Function(T) row;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(provider)
      .when(
        // Previous data can belong to another account, even during a refresh.
        skipLoadingOnRefresh: false,
        loading: () =>
            Semantics(liveRegion: true, child: const Text('Yükleniyor…')),
        error: (_, _) => AppEmptyState(
          variant: AppEmptyStateVariant.error,
          title: 'Liste yüklenemedi.',
          message: 'Bağlantını kontrol edip tekrar dene.',
          actionLabel: 'Tekrar dene',
          onAction: () => ref.invalidate(provider),
        ),
        data: (page) => page.items.isEmpty
            ? AppEmptyState(variant: AppEmptyStateVariant.empty, title: empty)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.space1,
                children: [
                  SettingsGroup(
                    title: title,
                    children: [for (final item in page.items) row(item)],
                  ),
                  if (page.retry)
                    Semantics(
                      liveRegion: true,
                      child: const Text(
                        'Sonraki sayfa yüklenemedi.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  if (page.hasMore)
                    TextButton(
                      onPressed: page.busy
                          ? null
                          : ref.read(provider.notifier).more,
                      child: Text(
                        page.busy
                            ? 'Yükleniyor…'
                            : page.retry
                            ? 'Tekrar dene'
                            : 'Daha fazla göster',
                      ),
                    ),
                ],
              ),
      );
}

/// The dialog and its write belong to the session that showed the item.
Future<void> confirmBlockChange(
  BuildContext context,
  WidgetRef ref, {
  required Object sessionKey,
  required BlockAction action,
  required String label,
  required String id,
  BlockKind? kind,
}) async {
  bool active() {
    if (!context.mounted || ModalRoute.isCurrentOf(context) != true) {
      return false;
    }
    final current = ref.read(authControllerProvider);
    return identical(current.sessionKey, sessionKey) &&
        current.isAuthenticated &&
        canReadPublications(current);
  }

  if (!active() || ref.read(blockControllerProvider)) return;
  final (title, effect) = switch (action) {
    BlockAction.place => (
      'İşletme engellensin mi?',
      'İşletme haritada, listede ve aramada gizlenecek. Yorumlarını da görmeyeceksin.',
    ),
    BlockAction.author => (
      'Yazar engellensin mi?',
      'Bu yazarın hiçbir işletmedeki yorumunu görmeyeceksin.',
    ),
    BlockAction.remove => (
      'Engel kaldırılsın mı?',
      kind == BlockKind.place
          ? 'İşletme yayındaysa haritada ve aramada tekrar görünecek.'
          : 'Bu kullanıcının yayımlanmış yorumlarını yeniden görebileceksin.',
    ),
  };
  final accepted = await showDialog<bool>(
    context: context,
    useRootNavigator: false,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final current = ref.watch(authControllerProvider);
        if (!identical(current.sessionKey, sessionKey) ||
            !canReadPublications(current)) {
          final route = ModalRoute.of(context)!;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (route.isActive) route.navigator?.removeRoute(route);
          });
          return const SizedBox.shrink();
        }
        return AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text('$label\n\n$effect'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Vazgeç'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(action == BlockAction.remove ? 'Kaldır' : 'Engelle'),
            ),
          ],
        );
      },
    ),
  );
  if (accepted != true || !active()) return;
  final result = await ref
      .read(blockControllerProvider.notifier)
      .change(action, id, sessionKey);
  if (!context.mounted || !active() || result == BlockResult.busy) return;
  final message = switch (result) {
    BlockResult.saved => switch (action) {
      BlockAction.place => 'İşletme engellendi.',
      BlockAction.author => 'Yazar engellendi.',
      BlockAction.remove => 'Engel kaldırıldı.',
    },
    BlockResult.changed => 'İçerik değişti. Listeyi tekrar kontrol et.',
    _ => 'İşlem doğrulanamadı. Bağlantını kontrol edip tekrar dene.',
  };
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(SnackBar(content: Text(message)));
  // The operation may have already completed on another device, or the
  // publication may have been withdrawn while the dialog was open.
  if (action == BlockAction.place &&
      (result == BlockResult.saved || result == BlockResult.changed)) {
    Navigator.of(context).pop();
  }
}
