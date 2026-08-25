import 'dart:async';

import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/feedback/app_empty_state.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/presentation/widgets/account_button.dart';
import 'package:citymate/features/city/application/selected_city_controller.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:citymate/features/city/presentation/widgets/city_search_field.dart';
import 'package:citymate/features/city/presentation/widgets/province_canvas.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Where the app begins: pick the city it is going to be about.
///
/// **One screen with two ways of reading the same 81 provinces.** The map is
/// the one that means something — a country drawn as shapes on the app's own
/// ground, with the open city brighter than the rest — but §4 requires the
/// list to be a *full* alternative rather than a fallback, because a map is
/// unusable with a screen reader and hard work outdoors. Everything the map
/// can do the list can do, and the toggle between them is one tap that never
/// leaves the screen.
///
/// **Searching always shows the list**, whichever mode is on. Filtering a map
/// answers a question nobody asked: if you typed "sirnak" you want to be told
/// where Şırnak is, and a shape that stayed the same colour in the corner of
/// the screen is not that.
///
/// **A tap on a shape opens a card; a tap on a row goes straight in.** Not an
/// inconsistency — a tap on a 3 mm polygon is a guess, and the card is what
/// confirms which guess landed. A row has a name written on it and there is
/// nothing to confirm.
class CityCanvasScreen extends ConsumerStatefulWidget {
  const CityCanvasScreen({super.key});

  @override
  ConsumerState<CityCanvasScreen> createState() => _CityCanvasScreenState();
}

class _CityCanvasScreenState extends ConsumerState<CityCanvasScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _listMode = false;
  Province? _selected;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _searching => _query.trim().isNotEmpty;

  void _handleQuery(String value) {
    setState(() {
      _query = value;
      // A selection made on the map has nothing to do with what is being
      // typed, and leaving its card up over a list of results is a stale
      // answer to a new question.
      _selected = null;
    });
  }

  void _handleShapeTap(Province province) {
    unawaited(HapticFeedback.selectionClick());
    setState(() => _selected = province);
  }

  void _handleRowTap(Province province) {
    if (province.isOpen) {
      unawaited(_open(province));
    } else {
      // Never a silent refusal (§1.6): a closed province says so, in the
      // same card the map uses.
      unawaited(HapticFeedback.selectionClick());
      setState(() => _selected = province);
    }
  }

  Future<void> _open(Province province) async {
    unawaited(HapticFeedback.mediumImpact());
    await ref.read(selectedCityControllerProvider.notifier).select(province.slug);
    if (!mounted) return;
    context.go(AppRoutes.cityPath(province.slug));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final atlas = ref.watch(provinceAtlasProvider);

    return Scaffold(
      backgroundColor: colors.voidColor,
      // The chrome floats over the map, so the map has to reach the top of
      // the screen rather than starting under a status bar.
      body: atlas.when(
        loading: () => const _CanvasLoading(),
        error: (error, stack) => _CanvasError(
          onRetry: () => ref.invalidate(provinceAtlasProvider),
        ),
        data: _buildCanvas,
      ),
    );
  }

  Widget _buildCanvas(ProvinceAtlas atlas) {
    final results = atlas.search(_query);
    final showList = _listMode || _searching;

    return Stack(
      children: [
        Positioned.fill(
          child: ProvinceCanvas(
            atlas: atlas,
            selected: _selected,
            onProvinceTapped: _handleShapeTap,
            // What floats over the map. The camera frames the country
            // inside what is left, because the first version framed it
            // inside the whole screen and put İstanbul and the Black Sea
            // coast behind the search panel — drawn, but neither visible
            // nor tappable.
            obscured: EdgeInsets.only(
              top: _chromeHeight(context),
              bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.space3,
            ),
          ),
        ),
        // The list sits over the map rather than replacing it, so switching
        // back does not cost a map reload — and so the shapes are still
        // there, behind, when a search is cleared.
        if (showList)
          Positioned.fill(
            child: ColoredBox(
              color: context.colors.background,
              child: _ProvinceList(
                provinces: results,
                query: _query,
                topInset: _chromeHeight(context),
                onTap: _handleRowTap,
              ),
            ),
          ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _Chrome(
            search: _search,
            onQueryChanged: _handleQuery,
            listMode: _listMode,
            onModeChanged: (value) => setState(() => _listMode = value),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _SelectionSheet(
            province: _selected,
            onOpen: _open,
            onDismiss: () => setState(() => _selected = null),
          ),
        ),
      ],
    );
  }

  /// How far down the screen the floating chrome reaches, so the list can
  /// start below it instead of under it.
  double _chromeHeight(BuildContext context) =>
      MediaQuery.paddingOf(context).top + 132;
}

/// Title, search and the map/list toggle, floating over the canvas.
class _Chrome extends StatelessWidget {
  const _Chrome({
    required this.search,
    required this.onQueryChanged,
    required this.listMode,
    required this.onModeChanged,
  });

  final TextEditingController search;
  final ValueChanged<String> onQueryChanged;
  final bool listMode;
  final ValueChanged<bool> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return AppGlassSurface(
      borderRadius: const BorderRadius.vertical(
        bottom: Radius.circular(AppRadii.sheet),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.space2,
        MediaQuery.paddingOf(context).top + AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Hangi şehirdesiniz?',
                  style: AppTextStyles.heading.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
              _ModeToggle(listMode: listMode, onChanged: onModeChanged),
              // The only way to an account from the app's landing screen,
              // and therefore the only way in for a guest as well.
              const AccountButton(),
            ],
          ),
          const SizedBox(height: AppSpacing.space1 + 4),
          CitySearchField(controller: search, onChanged: onQueryChanged),
        ],
      ),
    );
  }
}

/// Two states of one control, not two buttons: the icon shows what tapping
/// it will give you, which is the convention people already read.
class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.listMode, required this.onChanged});

  final bool listMode;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: listMode ? 'Harita görünümüne geç' : 'Liste görünümüne geç',
      child: InkWell(
        onTap: () => onChanged(!listMode),
        borderRadius: BorderRadius.circular(999),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            listMode ? AppIcons.viewMap : AppIcons.viewList,
            size: 22,
            color: colors.textSecondary,
          ),
        ),
      ),
    );
  }
}

/// The 81 provinces as rows — search results, or the whole list.
class _ProvinceList extends StatelessWidget {
  const _ProvinceList({
    required this.provinces,
    required this.query,
    required this.topInset,
    required this.onTap,
  });

  final List<Province> provinces;
  final String query;
  final double topInset;
  final void Function(Province province) onTap;

  @override
  Widget build(BuildContext context) {
    if (provinces.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(top: topInset),
        child: AppEmptyState(
          variant: AppEmptyStateVariant.noResults,
          title: 'Böyle bir şehir yok',
          message:
              '"$query" ile eşleşen bir il bulamadık. '
              'Yazımı değiştirip yeniden deneyin.',
        ),
      );
    }

    return ListView.builder(
      // Lazily built, because §1.9 is explicit that a list does not pay for
      // rows nobody is looking at — and because the keyboard can leave very
      // little of this one on screen.
      padding: EdgeInsets.fromLTRB(
        AppSpacing.space2,
        topInset + AppSpacing.space1,
        AppSpacing.space2,
        AppSpacing.space6 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      itemCount: provinces.length,
      itemBuilder: (context, index) =>
          _ProvinceRow(province: provinces[index], onTap: onTap),
    );
  }
}

class _ProvinceRow extends StatelessWidget {
  const _ProvinceRow({required this.province, required this.onTap});

  final Province province;
  final void Function(Province province) onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final open = province.isOpen;

    return Semantics(
      button: true,
      label: open
          ? '${province.name}, açık'
          : '${province.name}, yakında açılacak',
      child: InkWell(
        onTap: () => onTap(province),
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space2,
            vertical: AppSpacing.space1 + 6,
          ),
          child: Row(
            children: [
              // The plate code. Every Turkish province has one, everyone
              // knows their own, and it makes an 81-row list scannable by
              // something other than reading each name.
              SizedBox(
                width: 34,
                child: Text(
                  province.id,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: colors.textTertiary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  province.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.body.copyWith(
                    color: open ? colors.textPrimary : colors.textSecondary,
                  ),
                ),
              ),
              if (open)
                Icon(
                  AppIcons.forward,
                  size: 18,
                  color: colors.textTertiary,
                )
              else
                const _SoonBadge(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoonBadge extends StatelessWidget {
  const _SoonBadge();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'yakında',
        style: AppTextStyles.labelSmall.copyWith(color: colors.textTertiary),
      ),
    );
  }
}

/// The card that opens when a shape is tapped.
///
/// Slides rather than appears, and holds its space with a zero-height box
/// when there is nothing selected, so the map does not jump as it comes and
/// goes. Flattened to an instant swap under reduce-motion (§1.5).
class _SelectionSheet extends StatelessWidget {
  const _SelectionSheet({
    required this.province,
    required this.onOpen,
    required this.onDismiss,
  });

  final Province? province;
  final void Function(Province province) onOpen;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final still = context.reducedMotion;
    final colors = context.colors;
    final current = province;

    return AnimatedSwitcher(
      duration: still ? Duration.zero : const Duration(milliseconds: 260),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) => SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.25),
          end: Offset.zero,
        ).animate(animation),
        child: FadeTransition(opacity: animation, child: child),
      ),
      // Nothing selected: nothing here. The legal documents used to sit in
      // this space and they were wrong in it — three underlined links lying
      // across the middle of Anatolia, on the one screen whose whole subject
      // is the country underneath them. §12 requires them to be reachable,
      // not to be on every screen; they are in Hesabım, which the icon in
      // the header opens.
      child: current == null
          ? const SizedBox(key: ValueKey('none'), width: double.infinity)
          : Padding(
              key: ValueKey(current.slug),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.space2,
                0,
                AppSpacing.space2,
                MediaQuery.paddingOf(context).bottom + AppSpacing.space2,
              ),
              child: AppGlassSurface(
                padding: const EdgeInsets.all(AppSpacing.space3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            current.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.headingLarge.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Kapat',
                          child: InkWell(
                            onTap: onDismiss,
                            borderRadius: BorderRadius.circular(999),
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(
                                AppIcons.clearSearch,
                                size: 20,
                                color: colors.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.space1),
                    Text(
                      current.isOpen
                          ? 'İşletmeler, ulaşım ve şu an açık olanlar '
                                'bu şehirde hazır.'
                          : 'Bu ili henüz açmadık. Hazır olduğunda '
                                'burada görünecek.',
                      style: AppTextStyles.body.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space3),
                    if (current.isOpen)
                      // No province name in the label, on purpose. Turkish
                      // suffixes follow vowel harmony — Mersin'e, Adana'ya,
                      // İstanbul'a — so "${name}'e gir" is wrong for most
                      // of the 81. The name is the card's heading; the
                      // button only has to say what happens.
                      AppButton(
                        label: 'Bu şehri aç',
                        trailingIcon: AppIcons.proceed,
                        onPressed: () => onOpen(current),
                      )
                    else
                      Row(
                        children: [
                          Icon(
                            AppIcons.comingSoon,
                            size: 18,
                            color: colors.textTertiary,
                          ),
                          const SizedBox(width: AppSpacing.space1),
                          Text(
                            'Yakında',
                            style: AppTextStyles.label.copyWith(
                              color: colors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

/// While the boundaries are being read off disk.
///
/// Not a spinner (§1.2): the ground is already the colour it will be, and
/// what arrives on top of it is shapes. A ring turning in the middle of an
/// empty screen would say less than the empty screen does.
class _CanvasLoading extends StatelessWidget {
  const _CanvasLoading();

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: context.colors.voidColor, child: const SizedBox.expand());
}

/// When the boundaries cannot be read at all.
///
/// Only reachable if the asset is missing or corrupt, which means a broken
/// build rather than a broken network — but a screen with no answer for it
/// is a screen with a blank state, and §1.6 does not allow one.
class _CanvasError extends StatelessWidget {
  const _CanvasError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AppEmptyState(
      variant: AppEmptyStateVariant.error,
      title: 'Harita açılamadı',
      message:
          'Şehir sınırları okunamadı. Uygulamayı kapatıp yeniden açmak '
          'çoğu zaman yeterli oluyor.',
      actionLabel: 'Yeniden dene',
      onAction: onRetry,
    );
  }
}
