import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/cards/app_card.dart';
import 'package:citymate/design_system/components/chips/app_chip.dart';
import 'package:citymate/design_system/components/feedback/app_empty_state.dart';
import 'package:citymate/design_system/components/feedback/app_skeleton.dart';
import 'package:citymate/design_system/components/glass/app_glass_button.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:citymate/design_system/components/inputs/app_text_field.dart';
import 'package:citymate/design_system/components/navigation/app_top_bar.dart';
import 'package:citymate/design_system/components/sheets/app_bottom_sheet.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_home_screen.dart'
    show ShowcaseHomeScreen;
import 'package:citymate/features/showcase/presentation/showcase_category.dart';
import 'package:citymate/features/showcase/presentation/widgets/showcase_section.dart';
import 'package:flutter/material.dart';

/// Live, interactive demo for one [ShowcaseCategory] — see
/// [ShowcaseHomeScreen] for what this increment is and isn't.
class ShowcaseDetailScreen extends StatelessWidget {
  const ShowcaseDetailScreen({required this.categorySlug, super.key});

  final String categorySlug;

  @override
  Widget build(BuildContext context) {
    final category = ShowcaseCategory.fromSlug(categorySlug);

    final colors = context.colors;
    final stop = ShowcaseCategory.values.indexOf(category) + 1;

    // The Hero lives in the body, not AppBar's `leading` — overriding
    // `leading` would replace Flutter's automatic back button, breaking
    // navigation back to the showcase home screen.
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppTopBar(title: category.title),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.space2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Arriving at a stop: the marker that travelled here from the
              // index, the section's position on the line, and a full-bleed
              // rule. A different rhythm from the home screen's rail on
              // purpose — §1.2 asks for variety between screens.
              Row(
                children: [
                  Hero(
                    tag: category.heroTag,
                    child: Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: colors.background,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: colors.accentStrong,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        category.icon,
                        size: 14,
                        color: colors.accentStrong,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space1),
                  Text(
                    'DURAK ${stop.toString().padLeft(2, '0')} / '
                    '${ShowcaseCategory.values.length}',
                    style: context.typography.labelSmall.copyWith(
                      color: colors.textTertiary,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.space2),
              Container(height: 1.5, color: colors.accentStrong),
              const SizedBox(height: AppSpacing.space3),
              switch (category) {
                ShowcaseCategory.colors => const _ColorsDemo(),
                ShowcaseCategory.typography => const _TypographyDemo(),
                ShowcaseCategory.buttons => const _ButtonsDemo(),
                ShowcaseCategory.cardsChips => const _CardsChipsDemo(),
                ShowcaseCategory.inputs => const _InputsDemo(),
                ShowcaseCategory.loadingStates => const _LoadingStatesDemo(),
                ShowcaseCategory.bottomSheets => const _BottomSheetsDemo(),
                ShowcaseCategory.icons => const _IconsDemo(),
                ShowcaseCategory.glass => const _GlassDemo(),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.name, this.color);

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: context.colors.border),
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        Expanded(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: context.typography.body.copyWith(
              color: context.colors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ColorsDemo extends StatelessWidget {
  const _ColorsDemo();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ShowcaseSection(
      title: 'Semantik Renkler',
      description:
          'Bu ekranın kendisi hangi temada olduğunuza göre bu renkleri '
          'kullanır — sağ üstteki tema düğmesiyle koyu, açık ve sistem '
          'arasında geçiş yapabilirsiniz.',
      children: [
        _Swatch('Zemin', colors.background),
        _Swatch('Yüzey', colors.surface),
        _Swatch('Yükseltilmiş yüzey', colors.elevatedSurface),
        _Swatch('Kenarlık', colors.border),
        _Swatch('Marka (Pin Kırmızısı)', colors.brandPrimary),
        _Swatch('Vurgu (Turkuaz)', colors.accent),
        _Swatch('Premium (Altın)', colors.premiumGold),
        const SizedBox(height: AppSpacing.space3),
        Text(
          'KATEGORİ PİNLERİ · EŞİT AĞIRLIK',
          style: context.typography.labelSmall.copyWith(
            color: colors.textTertiary,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: AppSpacing.half),
        Text(
          'Altısı da tek bir açıklık ve tek bir doygunlukta türetildi; '
          'yalnızca ton değişir. Böylece hiçbiri diğerinden fazla bağırmaz.',
          style: context.typography.bodySmall.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        _Swatch('Eczane', colors.categories.pharmacy),
        _Swatch('Kafe', colors.categories.cafe),
        _Swatch('Restoran', colors.categories.restaurant),
        _Swatch('Market', colors.categories.market),
        _Swatch('Hastane', colors.categories.hospital),
        _Swatch('Berber / Kuaför', colors.categories.barber),
        const SizedBox(height: AppSpacing.space3),
        Text(
          'ULAŞIM HATLARI · BİR TON DAHA SAKİN',
          style: context.typography.labelSmall.copyWith(
            color: colors.textTertiary,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: AppSpacing.half),
        Text(
          'Bir hat, bir pinden çok daha geniş alan kaplar; bu yüzden '
          'doygunluğu bir kademe düşüktür.',
          style: context.typography.bodySmall.copyWith(
            color: colors.textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        for (final mode in TransitMode.values)
          _Swatch(_transitLabel(mode), colors.transit.of(mode)),
      ],
    );
  }
}

String _transitLabel(TransitMode mode) => switch (mode) {
  TransitMode.minibus => 'Minibüs / Dolmuş',
  TransitMode.bus => 'Otobüs',
  TransitMode.sea => 'Deniz ulaşımı',
  TransitMode.metro => 'Metro',
  TransitMode.tram => 'Tramvay',
};

class _TypographyDemo extends StatelessWidget {
  const _TypographyDemo();

  static const _sampleTurkish =
      "İstanbul'da güneşli bir öğleden sonra, Şişli'deki çay bahçesinde "
      'oturup çok özlediğim menemeni yiyorum.';

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final color = context.colors.textPrimary;

    return ShowcaseSection(
      title: 'Tipografi',
      description:
          'Baloo 2 (başlıklar) ve Manrope (gövde/etiket), Türkçe '
          'karakterlerle uzun bir cümlede taşma testi.',
      children: [
        Text('Display', style: typography.display.copyWith(color: color)),
        Text(_sampleTurkish, style: typography.heading.copyWith(color: color)),
        Text(_sampleTurkish, style: typography.body.copyWith(color: color)),
        Text(
          _sampleTurkish.toUpperCase(),
          style: typography.label.copyWith(color: color),
        ),
      ],
    );
  }
}

class _ButtonsDemo extends StatefulWidget {
  const _ButtonsDemo();

  @override
  State<_ButtonsDemo> createState() => _ButtonsDemoState();
}

class _ButtonsDemoState extends State<_ButtonsDemo> {
  bool _loading = false;

  Future<void> _simulateLoading() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(seconds: 1));
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return ShowcaseSection(
      title: 'Butonlar',
      description:
          'Devam Et butonuna dokunduğunuzda 1 saniyeliğine gerçek bir '
          'yükleme durumuna geçer.',
      children: [
        AppButton(
          label: 'Devam Et',
          isLoading: _loading,
          onPressed: _simulateLoading,
        ),
        const SizedBox(height: AppSpacing.space1),
        AppButton(
          label: 'İkincil İşlem',
          variant: AppButtonVariant.secondary,
          onPressed: () {},
        ),
        const SizedBox(height: AppSpacing.space1),
        const AppButton(label: 'Devre Dışı', onPressed: null),
        const SizedBox(height: AppSpacing.space1),
        AppButton(
          label: 'Metin Butonu',
          variant: AppButtonVariant.text,
          onPressed: () {},
        ),
      ],
    );
  }
}

class _CardsChipsDemo extends StatefulWidget {
  const _CardsChipsDemo();

  @override
  State<_CardsChipsDemo> createState() => _CardsChipsDemoState();
}

class _CardsChipsDemoState extends State<_CardsChipsDemo> {
  final Set<String> _selected = {'Eczane'};

  @override
  Widget build(BuildContext context) {
    const categories = ['Eczane', 'Restoran', 'Market', 'Hastane', 'Kafe'];

    return ShowcaseSection(
      title: 'Kartlar & Çipler',
      description: 'Kategori filtre çipleri — birden fazlası seçilebilir.',
      children: [
        const AppCard(
          child: Text('Bu bir varsayılan, yükseltilmiş karttır.'),
        ),
        const SizedBox(height: AppSpacing.space1),
        const AppCard(
          variant: AppCardVariant.outlined,
          child: Text('Bu bir kenarlıklı karttır.'),
        ),
        const SizedBox(height: AppSpacing.space2),
        Wrap(
          spacing: AppSpacing.space1,
          runSpacing: AppSpacing.space1,
          children: categories
              .map(
                (label) => AppChip(
                  label: label,
                  selected: _selected.contains(label),
                  onSelected: (value) => setState(() {
                    if (value) {
                      _selected.add(label);
                    } else {
                      _selected.remove(label);
                    }
                  }),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _InputsDemo extends StatelessWidget {
  const _InputsDemo();

  static String? _emailValidator(String? value) {
    if (value == null || value.isEmpty) return 'E-posta gerekli';
    if (!value.contains('@')) return 'Geçerli bir e-posta girin';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return const ShowcaseSection(
      title: 'Girdiler',
      description: 'Yazdıkça doğrulanan gerçek bir e-posta alanı.',
      children: [
        AppTextField(
          label: 'E-posta',
          helperText: 'Sadece bildirimler için kullanılır',
          validator: _emailValidator,
          keyboardType: TextInputType.emailAddress,
        ),
        SizedBox(height: AppSpacing.space2),
        AppTextField(label: 'Şifre', obscureText: true),
      ],
    );
  }
}

class _LoadingStatesDemo extends StatefulWidget {
  const _LoadingStatesDemo();

  @override
  State<_LoadingStatesDemo> createState() => _LoadingStatesDemoState();
}

class _LoadingStatesDemoState extends State<_LoadingStatesDemo> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ShowcaseSection(
      title: 'Yükleme & Boş Durumlar',
      description:
          'İskelet yer tutucu 2 saniye sonra gerçek içeriğe döner. Aşağıda '
          'dört boş durum çeşidi canlı gösterilir.',
      children: [
        AppSkeleton(
          isLoading: _loading,
          child: const AppCard(
            child: Row(
              children: [
                CircleAvatar(radius: 20),
                SizedBox(width: AppSpacing.space2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Mahalle Eczanesi'),
                      Text('0.4 km · Açık'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.space3),
        const AppCard(
          variant: AppCardVariant.outlined,
          child: AppEmptyState(
            variant: AppEmptyStateVariant.empty,
            title: 'Henüz favori yok',
            message: 'Beğendiğin işletmeleri favorilere ekle.',
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        const AppCard(
          variant: AppCardVariant.outlined,
          child: AppEmptyState(
            variant: AppEmptyStateVariant.error,
            title: 'Bir şeyler ters gitti',
            message: 'Lütfen tekrar deneyin.',
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        const AppCard(
          variant: AppCardVariant.outlined,
          child: AppEmptyState(
            variant: AppEmptyStateVariant.offline,
            title: 'İnternet bağlantısı yok',
            message: 'Bağlantı geldiğinde içerik otomatik güncellenir.',
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        const AppCard(
          variant: AppCardVariant.outlined,
          child: AppEmptyState(
            variant: AppEmptyStateVariant.noResults,
            title: 'Sonuç bulunamadı',
            message: 'Farklı bir arama terimi deneyin.',
          ),
        ),
      ],
    );
  }
}

class _BottomSheetsDemo extends StatelessWidget {
  const _BottomSheetsDemo();

  @override
  Widget build(BuildContext context) {
    return ShowcaseSection(
      title: 'Alt Paneller',
      description: 'Fizik tabanlı sürüklenerek kapatılabilen alt panel.',
      children: [
        AppButton(
          label: 'Ulaşım Türü Seç',
          onPressed: () => showAppBottomSheet<void>(
            context: context,
            builder: (_) => const Padding(
              padding: EdgeInsets.all(AppSpacing.space2),
              child: Text('Metro, Tramvay, Otobüs, Vapur…'),
            ),
          ),
        ),
      ],
    );
  }
}

class _IconsDemo extends StatelessWidget {
  const _IconsDemo();

  @override
  Widget build(BuildContext context) {
    const entries = <(String, IconData)>[
      ('Palet', AppIcons.palette),
      ('Yazı Tipi', AppIcons.typography),
      ('Buton', AppIcons.buttons),
      ('Kart', AppIcons.cards),
      ('Girdi', AppIcons.inputs),
      ('Katman', AppIcons.loadingStates),
      ('Panel', AppIcons.bottomSheets),
      ('Kilit', AppIcons.premiumLock),
    ];

    return ShowcaseSection(
      title: 'İkonlar',
      description:
          'Emoji kullanılmaz — tüm ikonlar aynı çizgi kalınlığı ve optik '
          'boyuttaki tutarlı bir setten (Lucide) gelir.',
      children: [
        Wrap(
          spacing: AppSpacing.space3,
          runSpacing: AppSpacing.space2,
          children: entries
              .map(
                (entry) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(entry.$2, color: context.colors.textPrimary),
                    const SizedBox(height: AppSpacing.half),
                    Text(entry.$1, style: context.typography.labelSmall),
                  ],
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _GlassDemo extends StatelessWidget {
  const _GlassDemo();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ShowcaseSection(
      title: 'Cam Yüzeyler',
      description:
          'Cam yalnızca haritanın üstünde anlamlıdır: arkasındaki sokakları '
          'bulanıklaştırıp bağlamı korur. Düz bir zeminde ise bedava değil '
          '— sadece GPU harcar. Aşağıdaki panel gerçek içeriğin üstünde '
          'duruyor; sağdaki ikinci panel aynı bileşenin buzlanma kapalı '
          'hâli, zayıf donanım için geri çekilme yolu.',
      children: [
        SizedBox(
          height: 168,
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadii.card),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        colors.categories.hospital,
                        colors.categories.barber,
                        colors.categories.cafe,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: AppSpacing.space2,
                right: AppSpacing.space2,
                bottom: AppSpacing.space2,
                child: AppGlassSurface(
                  padding: const EdgeInsets.all(AppSpacing.space2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Mahalle Eczanesi',
                        style: context.typography.heading.copyWith(
                          color: colors.textPrimary,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '0,4 km · Nöbetçi',
                        style: context.typography.bodySmall.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: AppSpacing.space2,
                top: AppSpacing.space2,
                child: AppGlassButton(
                  label: 'UYDU',
                  icon: AppIcons.loadingStates,
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        AppGlassSurface(
          frosted: false,
          padding: const EdgeInsets.all(AppSpacing.space2),
          child: Text(
            'Buzlanma kapalı: aynı bileşen, BackdropFilter yok.',
            style: context.typography.bodySmall.copyWith(
              color: colors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
