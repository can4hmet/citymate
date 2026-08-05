import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/widgets.dart';

/// The eight design-system areas this increment's showcase proves out —
/// see CLAUDE.md §10. Each maps to one route slug and one detail section.
///
/// [accentColor] deliberately reuses CityMate's own category-pin and
/// transit-line hex values (not a new decorative palette) — the showcase's
/// signature move is that its own chrome is built from the same color
/// vocabulary it's demonstrating.
enum ShowcaseCategory {
  colors(
    'renkler',
    'Renkler',
    'Koyu ve açık mod, marka ile kategori tonları',
    AppIcons.palette,
    AppColors.accent,
  ),
  typography(
    'tipografi',
    'Tipografi',
    'Baloo 2 başlıklar, Manrope gövde metni',
    AppIcons.typography,
    AppColors.premiumGold,
  ),
  buttons(
    'butonlar',
    'Butonlar',
    'Birincil, ikincil, metin — her durum',
    AppIcons.buttons,
    AppColors.brandPrimary,
  ),
  cardsChips(
    'kartlar-cipler',
    'Kartlar & Çipler',
    'Yüzeyler ve seçilebilir filtreler',
    AppIcons.cards,
    AppColors.categoryMarket,
  ),
  inputs(
    'girdiler',
    'Girdiler',
    'Anlık doğrulama, hata ve başarı durumu',
    AppIcons.inputs,
    AppColors.categoryHospital,
  ),
  loadingStates(
    'yukleme-bos-durumlar',
    'Yükleme & Boş Durumlar',
    'İskelet yükleme, dört boş durum',
    AppIcons.loadingStates,
    AppColors.categoryBarber,
  ),
  bottomSheets(
    'alt-paneller',
    'Alt Paneller',
    'Fizik tabanlı sürüklenebilir panel',
    AppIcons.bottomSheets,
    AppColors.categoryCafe,
  ),
  icons(
    'ikonlar',
    'İkonlar',
    'Tutarlı çizgi kalınlığı, tek optik boyut',
    AppIcons.icons,
    AppColors.transitTram,
  )
  ;

  const ShowcaseCategory(
    this.slug,
    this.title,
    this.hint,
    this.icon,
    this.accentColor,
  );

  final String slug;
  final String title;
  final String hint;
  final IconData icon;
  final Color accentColor;

  static ShowcaseCategory fromSlug(String slug) =>
      values.firstWhere((category) => category.slug == slug);

  String get heroTag => 'showcase-icon-$slug';
}
