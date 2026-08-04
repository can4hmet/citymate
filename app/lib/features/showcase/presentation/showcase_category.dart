import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:flutter/widgets.dart';

/// The eight design-system areas this increment's showcase proves out —
/// see CLAUDE.md §10. Each maps to one route slug and one detail section.
enum ShowcaseCategory {
  colors('renkler', 'Renkler', AppIcons.palette),
  typography('tipografi', 'Tipografi', AppIcons.typography),
  buttons('butonlar', 'Butonlar', AppIcons.buttons),
  cardsChips('kartlar-cipler', 'Kartlar & Çipler', AppIcons.cards),
  inputs('girdiler', 'Girdiler', AppIcons.inputs),
  loadingStates(
    'yukleme-bos-durumlar',
    'Yükleme & Boş Durumlar',
    AppIcons.loadingStates,
  ),
  bottomSheets('alt-paneller', 'Alt Paneller', AppIcons.bottomSheets),
  icons('ikonlar', 'İkonlar', AppIcons.icons)
  ;

  const ShowcaseCategory(this.slug, this.title, this.icon);

  final String slug;
  final String title;
  final IconData icon;

  static ShowcaseCategory fromSlug(String slug) =>
      values.firstWhere((category) => category.slug == slug);

  String get heroTag => 'showcase-icon-$slug';
}
