import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/discovery/application/discovery_controller.dart';
import 'package:citymate/features/discovery/presentation/discovery_widgets.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BlockedPage extends ConsumerWidget {
  const BlockedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    final busy = ref.watch(blockControllerProvider);
    final member = session.isAuthenticated && canReadPublications(session);
    return PopScope<void>(
      canPop: !busy,
      child: SettingsPage(
        title: 'Engellenenler',
        emblem: const SettingsCategoryIcon(
          icon: AppIcons.shield,
          tint: AppColors.settingsBlue,
        ),
        action: !member || busy
            ? null
            : SettingsHeaderButton(
                label: 'Engellenenleri yenile',
                icon: AppIcons.refresh,
                onPressed: () => ref.invalidate(ownBlocksProvider),
              ),
        children: [
          if (session is AuthGuest)
            SettingsGroup(
              children: [
                SettingsRow(
                  label: 'Giriş yapın',
                  subtitle: 'Engellediğin kullanıcıları ve işletmeleri yönet.',
                  onTap: () => openSignIn(context),
                ),
              ],
            )
          else if (!member)
            const Text('Hesap doğrulaması gerekli.')
          else
            DiscoveryRows<BlockedItem>(
              provider: ownBlocksProvider,
              empty: 'Henüz engellediğin bir kullanıcı veya işletme yok.',
              row: (item) => SettingsRow(
                label: item.label,
                subtitle: item.kind == BlockKind.place
                    ? 'İşletme'
                    : 'Kullanıcı',
                value: 'Engeli kaldır',
                onTap: busy
                    ? null
                    : () => confirmBlockChange(
                        context,
                        ref,
                        sessionKey: session.sessionKey,
                        action: BlockAction.remove,
                        label: item.label,
                        kind: item.kind,
                        id: item.id,
                      ),
              ),
            ),
          if (busy)
            Semantics(
              liveRegion: true,
              child: const Text('Engel kaldırılıyor…'),
            ),
        ],
      ),
    );
  }
}
