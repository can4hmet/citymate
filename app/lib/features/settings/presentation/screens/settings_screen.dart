import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/core/utils/turkish_fold.dart';
import 'package:citymate/design_system/components/controls/brand_ring.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/settings/application/profile_controller.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:citymate/features/settings/presentation/screens/preference_pages.dart';
import 'package:citymate/features/settings/presentation/widgets/profile_avatar_view.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Only the category index is part of the app-level router. Every subsection
/// belongs to this visit to Settings, including its scroll and search state.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _query = TextEditingController();
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _closeSearch() {
    _query.clear();
    setState(() => _searching = false);
  }

  void _back() {
    if (_searching) return _closeSearch();
    if (Navigator.canPop(context)) {
      Navigator.of(context).pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final query = _normalize(_query.text).split(' ');
    // Filtering the list must not dispose the profile and issue a network
    // request each time the account card becomes visible again.
    final profile = ref.watch(profileControllerProvider);
    final groups = [
      for (final group in _groups)
        group.where((section) => section.matches(query)).toList(),
    ];
    final account = _matches(
      query,
      'Hesabım hesap profil ad soyad fotoğraf avatar telefon e-posta şifre parola değiştir bağlı hesaplar oturum cihaz çıkış giriş hesabımı sil işletme',
    );
    return PopScope<void>(
      canPop: !_searching,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _searching) _closeSearch();
      },
      child: SettingsPage(
        onBack: _back,
        action: _searching
            ? null
            : SettingsHeaderButton(
                label: 'Ayarlarda ara',
                icon: AppIcons.search,
                onPressed: () => setState(() => _searching = true),
              ),
        children: [
          if (_searching)
            TextField(
              controller: _query,
              autofocus: true,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) => setState(() {}),
              style: AppTextStyles.body.copyWith(color: colors.textPrimary),
              decoration: InputDecoration(
                hintText: 'Ayarlarda ara',
                hintStyle: AppTextStyles.body.copyWith(
                  color: colors.textSecondary,
                ),
                fillColor: colors.surface,
                filled: true,
                prefixIcon: Icon(
                  AppIcons.search,
                  color: colors.textSecondary,
                  size: 20,
                ),
                suffixIcon: _query.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Aramayı temizle',
                        icon: const Icon(AppIcons.clearSearch, size: 20),
                        onPressed: () => setState(_query.clear),
                      ),
                border: OutlineInputBorder(
                  borderSide: BorderSide.none,
                  borderRadius: BorderRadius.circular(AppRadii.control),
                ),
              ),
            )
          else
            Semantics(
              header: true,
              child: Text(
                'Ayarlar',
                style: AppTextStyles.body
                    .weighted(FontWeight.w800)
                    .copyWith(
                      color: colors.textPrimary,
                      fontSize: 32,
                      letterSpacing: -1.5,
                      height: 1.2,
                    ),
              ),
            ),
          if (account) _AccountCard(profile: profile),
          for (final group in groups)
            if (group.isNotEmpty)
              SettingsGroup(
                index: true,
                children: [
                  for (final section in group)
                    SettingsRow(
                      label: section.title,
                      icon: section.icon,
                      tint: section.tint,
                      onTap: () => openSettingsPage(
                        context,
                        PreferencePage(section: section),
                      ),
                    ),
                ],
              ),
          if (!account && groups.every((g) => g.isEmpty))
            Semantics(
              liveRegion: true,
              child: Text(
                'Sonuç bulunamadı',
                style: AppTextStyles.body.copyWith(color: colors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

const _groups = <List<Preference>>[
  [Preference.privacy, Preference.notifications, Preference.subscription],
  [
    Preference.appearance,
    Preference.location,
    Preference.storage,
    Preference.language,
    Preference.accessibility,
  ],
  [Preference.support, Preference.about],
];

String _normalize(String text) => foldTurkish(text).replaceAll('-', '');
bool _matches(List<String> query, String labels) {
  final text = _normalize(labels);
  return query.every(text.contains);
}

extension on Preference {
  bool matches(List<String> query) => _matches(query, '$title $keywords');
}

class _AccountCard extends ConsumerWidget {
  const _AccountCard({required this.profile});
  final AsyncValue<SettingsProfile?> profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    final guest = session.user == null;
    final available =
        !guest && !session.needsRegistration && !session.requiresPasswordReset;
    final user = available && !profile.isLoading
        ? profile.asData?.value?.user
        : null;
    final colors = context.colors;
    return _AccountBanner(
      onTap: guest
          ? () => openSignIn(context)
          : available
          ? () => openSettingsPage(context, const AccountSettings())
          : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space2),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.all(2),
              child: user != null
                  ? ProfileAvatarView(
                      name: user.displayName,
                      avatar: user.avatar,
                      size: 54,
                    )
                  : CircleAvatar(
                      radius: 27,
                      backgroundColor: colors.surfaceMuted,
                      child: Icon(
                        guest ? AppIcons.guest : AppIcons.person,
                        color: colors.textSecondary,
                      ),
                    ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    guest
                        ? 'Misafir'
                        : user?.displayName ??
                              (profile.hasError
                                  ? 'Profil yüklenemedi'
                                  : 'Profil yükleniyor…'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body
                        .weighted(FontWeight.w800)
                        .copyWith(
                          fontSize: 20,
                          letterSpacing: -.65,
                          height: 1.3,
                          color: colors.textPrimary,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    guest ? 'Giriş yapın' : 'Hesabım',
                    style: AppTextStyles.bodySmall
                        .weighted(FontWeight.w600)
                        .copyWith(
                          color: colors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.space1),
            if (guest || available)
              SizedBox.square(
                dimension: 30,
                child: Icon(
                  AppIcons.forward,
                  size: 18,
                  color: colors.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AccountBanner extends StatefulWidget {
  const _AccountBanner({required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  State<_AccountBanner> createState() => _AccountBannerState();
}

class _AccountBannerState extends State<_AccountBanner> {
  ScrollPosition? _scroll;
  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.of(context).position;
    if (_scroll != position) {
      _scroll?.removeListener(_checkVisibility);
      _scroll = position..addListener(_checkVisibility);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  // A SingleChildScrollView keeps the card mounted below the header even
  // when scrolled away. Only rebuild when it crosses the viewport edge.
  void _checkVisibility() {
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    if (RenderAbstractViewport.maybeOf(box) case final RenderBox viewport
        when viewport.hasSize) {
      final top = box.localToGlobal(Offset.zero, ancestor: viewport).dy;
      final visible = top < viewport.size.height && top + box.size.height > 0;
      if (_visible != visible) setState(() => _visible = visible);
    }
  }

  @override
  void dispose() {
    _scroll?.removeListener(_checkVisibility);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(settingsRadius);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: context.colors.surface,
          borderRadius: corners,
          clipBehavior: Clip.antiAlias,
          child: InkWell(onTap: widget.onTap, child: widget.child),
        ),
        // Only the light remounts when motion changes. Keep the decoded photo,
        // focus and ink response on their own, stationary surface.
        Positioned.fill(
          child: IgnorePointer(
            child: TickerMode(
              enabled: widget.onTap != null && _visible,
              child: BrandRing(
                key: ValueKey(context.reducedMotion),
                borderRadius: corners,
                enabled: widget.onTap != null,
                glow: true,
                width: 1.4,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
