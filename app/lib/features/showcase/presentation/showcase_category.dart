import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:flutter/widgets.dart';

/// The eight design-system areas this increment's showcase proves out —
/// see CLAUDE.md §10. Each maps to one route slug and one detail section.
///
/// Sections carry no colour of their own. An earlier version gave each one
/// a category-pin hue, which put decorative colour back into the chrome:
/// a pin colour means "this is a pharmacy", and it means nothing at all
/// attached to the section about bottom sheets. Colour now appears only
/// inside a specimen, where it is the thing being demonstrated.
enum ShowcaseCategory {
  colors(
    'renkler',
    'Renkler',
    'Koyu ve açık mod, marka ile kategori tonları',
    AppIcons.palette,
  ),
  typography(
    'tipografi',
    'Tipografi',
    'Baloo 2 başlıklar, Manrope gövde metni',
    AppIcons.typography,
  ),
  buttons(
    'butonlar',
    'Butonlar',
    'Birincil, ikincil, metin — her durum',
    AppIcons.buttons,
  ),
  cardsChips(
    'kartlar-cipler',
    'Kartlar & Çipler',
    'Yüzeyler ve seçilebilir filtreler',
    AppIcons.cards,
  ),
  inputs(
    'girdiler',
    'Girdiler',
    'Anlık doğrulama, hata ve başarı durumu',
    AppIcons.inputs,
  ),
  loadingStates(
    'yukleme-bos-durumlar',
    'Yükleme & Boş Durumlar',
    'İskelet yükleme, dört boş durum',
    AppIcons.loadingStates,
  ),
  bottomSheets(
    'alt-paneller',
    'Alt Paneller',
    'Fizik tabanlı sürüklenebilir panel',
    AppIcons.bottomSheets,
  ),
  icons(
    'ikonlar',
    'İkonlar',
    'Tutarlı çizgi kalınlığı, tek optik boyut',
    AppIcons.icons,
  ),
  glass(
    'cam',
    'Cam Yüzeyler',
    'Haritanın üstünde yüzen panel ve kontroller',
    AppIcons.bottomSheets,
  )
  ;

  const ShowcaseCategory(this.slug, this.title, this.hint, this.icon);

  final String slug;
  final String title;
  final String hint;
  final IconData icon;

  static ShowcaseCategory fromSlug(String slug) =>
      values.firstWhere((category) => category.slug == slug);

  String get heroTag => 'showcase-icon-$slug';
}
