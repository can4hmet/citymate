import 'dart:async';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/discovery/application/discovery_controller.dart';
import 'package:citymate/features/discovery/presentation/discovery_widgets.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _emblem = SettingsCategoryIcon(
  icon: AppIcons.categoryHospital,
  tint: AppColors.settingsCyan,
);

class HospitalListPage extends ConsumerWidget {
  const HospitalListPage({required this.city, super.key});

  final String city;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    if (!canReadPublications(session)) {
      return const SettingsPage(
        title: 'Hastaneler',
        children: [Text('Hesap doğrulaması gerekli.')],
      );
    }
    return _HospitalSearch(
      key: ValueKey((city, ObjectKey(session.sessionKey))),
      city: city,
      sessionKey: session.sessionKey,
    );
  }
}

class _HospitalSearch extends ConsumerStatefulWidget {
  const _HospitalSearch({
    required this.city,
    required this.sessionKey,
    super.key,
  });
  final Object sessionKey;
  final String city;

  @override
  ConsumerState<_HospitalSearch> createState() => _HospitalSearchState();
}

class _HospitalSearchState extends ConsumerState<_HospitalSearch> {
  final _search = TextEditingController();
  String _query = '';
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _update({bool submit = false}) {
    _timer?.cancel();
    final query = _search.text.trim();
    setState(() {
      if (query.isEmpty || submit) {
        _query = query;
      } else if (query != _query && query.runes.length <= 100) {
        _timer = Timer(
          const Duration(milliseconds: 300),
          () => setState(() => _query = query),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = _search.text.trim();
    final tooLong = text.runes.length > 100;
    return SettingsPage(
      title: 'Hastaneler',
      emblem: _emblem,
      children: [
        TextField(
          controller: _search,
          onChanged: (_) => _update(),
          onSubmitted: (_) => _update(submit: true),
          textInputAction: TextInputAction.search,
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          decoration: InputDecoration(
            hintText: 'Hastane ara',
            fillColor: context.colors.surface,
            prefixIcon: const Icon(AppIcons.search),
            errorText: tooLong ? 'En fazla 100 karakter gir.' : null,
            errorMaxLines: 3,
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Aramayı temizle',
                    icon: const Icon(AppIcons.clearSearch),
                    onPressed: () {
                      _search.clear();
                      _update();
                    },
                  ),
          ),
        ),
        if (!tooLong && text == _query)
          DiscoveryRows<PublishedPlace>(
            provider: cityPlacesProvider((city: widget.city, query: _query)),
            empty: 'Hastane bulunamadı.',
            row: (place) => SettingsRow(
              label: place.name,
              subtitle: place.address,
              onTap: () async {
                if (!mounted ||
                    ModalRoute.isCurrentOf(context) != true ||
                    _search.text.trim() != text ||
                    !identical(
                      widget.sessionKey,
                      ref.read(authControllerProvider).sessionKey,
                    )) {
                  return;
                }
                await openSettingsPage(
                  context,
                  PlacePage(place: place, sessionKey: widget.sessionKey),
                );
              },
            ),
          ),
      ],
    );
  }
}

class PlacePage extends ConsumerStatefulWidget {
  const PlacePage({required this.place, this.sessionKey, super.key});
  final Object? sessionKey;
  final PublishedPlace place;

  @override
  ConsumerState<PlacePage> createState() => _PlacePageState();
}

class _PlacePageState extends ConsumerState<PlacePage> {
  late final Object _key;

  @override
  void initState() {
    super.initState();
    _key = widget.sessionKey ?? ref.read(authControllerProvider).sessionKey;
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authControllerProvider);
    if (!identical(session.sessionKey, _key) || !canReadPublications(session)) {
      // A place visible to the previous account may be hidden for the next.
      final route = ModalRoute.of(context)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive && !route.isFirst) {
          route.navigator?.removeRoute(route);
        }
      });
      return const SettingsPage(
        title: 'Hastane',
        children: [Text('Oturum değişti.')],
      );
    }
    final place = widget.place;
    final busy = ref.watch(blockControllerProvider);
    final reviews = placeReviewsProvider(place.id);
    return PopScope<void>(
      canPop: !busy,
      child: SettingsPage(
        title: 'Hastane',
        emblem: _emblem,
        action: busy
            ? null
            : SettingsHeaderButton(
                label: 'Yorumları yenile',
                icon: AppIcons.refresh,
                onPressed: () => ref.invalidate(reviews),
              ),
        children: [
          SettingsGroup(
            children: [
              SettingsRow(label: place.name, subtitle: place.address),
              if (session.isAuthenticated)
                SettingsRow(
                  label: 'İşletmeyi engelle',
                  onTap: busy
                      ? null
                      : () => confirmBlockChange(
                          context,
                          ref,
                          sessionKey: _key,
                          action: BlockAction.place,
                          id: place.id,
                          label: place.name,
                        ),
                ),
            ],
          ),
          if (busy)
            Semantics(liveRegion: true, child: const Text('Kaydediliyor…')),
          DiscoveryRows<PublishedReview>(
            provider: reviews,
            title: 'Yayımlanmış yorumlar',
            empty: 'Henüz yayımlanmış yorum yok.',
            row: (review) => _review(
              review,
              canBlock: session.isAuthenticated && review.canBlock,
              busy: busy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _review(
    PublishedReview review, {
    required bool canBlock,
    required bool busy,
  }) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.space2,
      vertical: AppSpacing.space1,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                review.author,
                style: AppTextStyles.body
                    .weighted(FontWeight.w600)
                    .copyWith(
                      color: context.colors.textPrimary,
                    ),
              ),
            ),
            if (canBlock)
              SizedBox.square(
                dimension: 44,
                child: IconButton(
                  tooltip: '${review.author} adlı yazarı engelle',
                  icon: const Icon(AppIcons.more, size: 21),
                  color: context.colors.textSecondary,
                  onPressed: busy
                      ? null
                      : () => confirmBlockChange(
                          context,
                          ref,
                          sessionKey: _key,
                          action: BlockAction.author,
                          id: review.id,
                          label: review.author,
                        ),
                ),
              ),
          ],
        ),
        if (!canBlock) const SizedBox(height: AppSpacing.half),
        Text(
          review.body,
          style: AppTextStyles.bodySmall.copyWith(
            color: context.colors.textSecondary,
          ),
        ),
      ],
    ),
  );
}
