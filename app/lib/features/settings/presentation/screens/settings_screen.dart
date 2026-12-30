import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/turkish_fold.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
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
    final showSkyline =
        MediaQuery.sizeOf(context).width >= 360 &&
        MediaQuery.textScalerOf(context).scale(20) <= 24 &&
        (guest || (user != null && user.displayName.characters.length <= 14));
    return _AccountBanner(
      showSkyline: showSkyline,
      onTap: guest
          ? () => openSignIn(context)
          : available
          ? () => openSettingsPage(context, const AccountSettings())
          : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space2),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.onBrand.withValues(alpha: .88),
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: user != null
                    ? ProfileAvatarView(
                        name: user.displayName,
                        avatar: user.avatar,
                        size: 54,
                      )
                    : CircleAvatar(
                        radius: 27,
                        backgroundColor: AppColors.lightBackground,
                        child: Icon(
                          guest ? AppIcons.guest : AppIcons.person,
                          color: AppColors.gradientBottom,
                        ),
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
                          color: AppColors.onBrand,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    guest ? 'Giriş yapın' : 'Hesabım',
                    style: AppTextStyles.bodySmall
                        .weighted(FontWeight.w600)
                        .copyWith(
                          color: AppColors.onBrand,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.space1),
            if (guest || available)
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.gradientBottom.withValues(
                    alpha: .66,
                  ),
                  border: Border.all(
                    color: AppColors.onBrand.withValues(alpha: .35),
                  ),
                ),
                child: const SizedBox.square(
                  dimension: 30,
                  child: Icon(
                    AppIcons.forward,
                    size: 18,
                    color: AppColors.onBrand,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AccountBanner extends StatelessWidget {
  const _AccountBanner({
    required this.showSkyline,
    required this.onTap,
    required this.child,
  });

  final bool showSkyline;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(settingsRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        gradient: AppGradients.primaryButton,
        border: Border.all(color: AppColors.gradientTop.withValues(alpha: .58)),
        boxShadow: [
          BoxShadow(
            color: AppColors.gradientBottom.withValues(alpha: .24),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -6,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: Stack(
          children: [
            if (showSkyline)
              Positioned.fill(
                child: IgnorePointer(
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback: (bounds) => LinearGradient(
                      colors: [
                        Colors.transparent,
                        AppColors.onBrand.withValues(alpha: .45),
                      ],
                      stops: const [.66, .94],
                    ).createShader(bounds),
                    child: Image.asset(
                      'assets/city/skyline.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.bottomRight,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onTap,
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
