import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/device_preference.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/discovery/presentation/blocked_page.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:citymate/features/legal/domain/legal_document.dart';
import 'package:citymate/features/map/application/distance_unit.dart';
import 'package:citymate/features/map/application/map_view_mode.dart';
import 'package:citymate/features/settings/data/store_review.dart';
import 'package:citymate/features/settings/presentation/screens/account_export_page.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:citymate/features/settings/presentation/screens/issue_report_page.dart';
import 'package:citymate/features/settings/presentation/screens/location_preferences.dart';
import 'package:citymate/features/settings/presentation/screens/notification_pages.dart';
import 'package:citymate/features/settings/presentation/screens/premium_section.dart';
import 'package:citymate/features/settings/presentation/screens/restore_purchases_section.dart';
import 'package:citymate/features/settings/presentation/screens/second_factor_settings.dart';
import 'package:citymate/features/settings/presentation/widgets/app_lock_row.dart';
import 'package:citymate/features/settings/presentation/widgets/high_contrast_row.dart';
import 'package:citymate/features/settings/presentation/widgets/map_cache_row.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_info.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
import 'package:citymate/features/settings/presentation/widgets/store_review_row.dart';
import 'package:citymate/features/settings/presentation/widgets/text_size_choice.dart';
import 'package:citymate/features/settings/presentation/widgets/theme_choice.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

enum Preference {
  privacy(
    'Gizlilik ve güvenlik',
    AppIcons.shield,
    AppColors.settingsBlue,
    'iki adımlı doğrulama uygulama kilidi biyometrik pin konum engellenenler veri indir kvkk',
  ),
  notifications(
    'Bildirimler',
    AppIcons.notification,
    AppColors.settingsCoral,
    'test bildirimi gönder cihaz izin anlık e-posta SMS pazarlama duyuru kampanya hatırlatma eczane randevu sessiz saatler yorum fiyat menü',
  ),
  subscription(
    'Abonelik ve ödeme',
    AppIcons.payment,
    AppColors.settingsPurple,
    'premium üyelik satın alımları geri yükle',
  ),
  appearance(
    'Görünüm',
    AppIcons.moonStar,
    AppColors.settingsIndigo,
    'kişiselleştirme tema koyu açık sistem yazı boyutu metin puntoları büyüt daha büyük okunabilirlik uydu sokak harita',
  ),
  location(
    'Konum ve harita',
    AppIcons.exploreCity,
    AppColors.settingsGreen,
    'şehir seçimi değiştir şehirler mesafe birimi il kilometre km mil mi metre fit ft ölçeği ölçek toplu taşıma izin',
  ),
  storage(
    'Veri ve depolama',
    AppIcons.disk,
    AppColors.settingsSlate,
    'çevrimdışı şehir paketleri indir harita önbellek önbelleği önbelleğini temizle geçici dosyaları sil alan aç',
  ),
  language(
    'Dil ve bölge',
    AppIcons.globe,
    AppColors.settingsCyan,
    'türkçe uygulama dili Türkiye',
  ),
  accessibility(
    'Erişilebilirlik',
    AppIcons.standing,
    AppColors.settingsBlue,
    'hareketi azalt animasyon yüksek kontrast okunabilirlik belirgin kenarlık',
  ),
  support(
    'Yardım ve destek',
    AppIcons.help,
    AppColors.settingsOrange,
    'iletişim sık sorulan sorular hata bildir sorun işletme başvuru değerlendir mağaza puan google play app store',
  ),
  about(
    'Uygulama hakkında',
    AppIcons.info,
    AppColors.settingsGray,
    'hukuki koşullar sürüm notları haklar kullanım gizlilik politikası kvkk yasal sözleşme',
  )
  ;

  const Preference(this.title, this.icon, this.tint, this.keywords);
  final String title;
  final IconData icon;
  final Color tint;
  final String keywords;
}

class PreferencePage extends ConsumerWidget {
  const PreferencePage({required this.section, super.key});
  final Preference section;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsPage(
    title: section.title,
    emblem: SettingsCategoryIcon(icon: section.icon, tint: section.tint),
    children: switch (section) {
      Preference.privacy => [
        const SettingsGroup(
          title: 'Hesap güvenliği',
          children: [SecondFactorRow(), AppLockRow()],
        ),
        SettingsGroup(
          title: 'Kişisel veriler',
          footnote:
              'KVKK başvuruları için e-posta adresine dokunup kopyalayabilirsin.',
          children: [
            _location(context, 'Konum tercihleri'),
            SettingsRow(
              label: 'Engellenenler',
              onTap: () => openSettingsPage(context, const BlockedPage()),
            ),
            SettingsRow(
              label: 'Verilerimi indir',
              onTap: () => openSettingsPage(context, const AccountExportPage()),
            ),
            _document(context, LegalDocuments.privacy),
            _document(context, LegalDocuments.kvkk),
            _contact(context, 'KVKK iletişimi', 'destek@citymate.app'),
          ],
        ),
      ],
      Preference.notifications => notificationSections(context, ref),
      Preference.subscription => const [
        PremiumSection(),
        RestorePurchasesSection(),
      ],
      Preference.appearance => [
        const ThemeChoice(),
        _DeviceChoice<MapViewMode>(
          title: 'Varsayılan harita görünümü',
          footnote:
              'Uydu görüntüleri 2025 yazına ait. Yol ve yer adları için internet gerekir.',
          failure: 'Harita görünümü kaydedilemedi. Tekrar dokun.',
          provider: mapViewModeProvider,
          options: const [
            (
              MapViewMode.street,
              'Sokak',
              AppIcons.viewMap,
              AppColors.settingsBlue,
            ),
            (
              MapViewMode.satellite,
              'Uydu',
              AppIcons.globe,
              AppColors.settingsGreen,
            ),
          ],
        ),
        const TextSizeChoice(),
      ],
      Preference.location => [
        SettingsGroup(
          children: [
            SettingsRow(
              label: 'Şehir seçimi',
              onTap: () => context.go(AppRoutes.citySelect),
            ),
            _location(context, 'Konum izni'),
          ],
        ),
        _DeviceChoice<DistanceUnit>(
          title: 'Mesafe birimi',
          footnote: 'Harita ölçeği seçtiğin birimle gösterilir.',
          failure: 'Mesafe birimi kaydedilemedi. Tekrar dokun.',
          provider: distanceUnitProvider,
          options: const [
            (
              DistanceUnit.km,
              'Kilometre (km)',
              AppIcons.transitRoute,
              AppColors.settingsGreen,
            ),
            (
              DistanceUnit.mi,
              'Mil (mi)',
              AppIcons.globe,
              AppColors.settingsBlue,
            ),
          ],
        ),
        const SettingsGroup(
          title: 'Yakında',
          children: [
            SettingsInfo(
              'Toplu taşıma katmanı',
              'Ulaşım verileri eklendiğinde hatları ve durakları haritada gösterebileceksin.',
            ),
          ],
        ),
      ],
      Preference.storage => const [
        SettingsGroup(children: [MapCacheRow()]),
        SettingsGroup(
          children: [
            SettingsInfo(
              'Cihazda tutulan tercihler',
              'Seçtiğin şehir, tema, yazı boyutu, varsayılan harita görünümü ve mesafe birimi bu cihazda saklanır. Bunları Ayarlar’dan değiştirebilirsin.',
            ),
            SettingsInfo(
              'Harita verileri',
              'İl sınırları ve uydu görüntüleri uygulamayla birlikte gelir. Sokaklar ve yer adları internetten yüklenir. Önbelleği temizlediğinde bu bilgiler haritayı açtıkça yeniden indirilir.',
            ),
          ],
        ),
        SettingsGroup(
          title: 'Yakında',
          children: [
            SettingsInfo(
              'Çevrimdışı şehirler',
              'Şehir paketleri kullanıma açıldığında indirmelerini ve kapladıkları alanı burada görebileceksin.',
            ),
          ],
        ),
      ],
      Preference.language => const [
        SettingsGroup(
          footnote:
              'CityMate şu an Türkçe kullanılabilir. Yeni diller eklendiğinde buradan seçim yapabileceksin.',
          children: [
            SettingsRow(label: 'Uygulama dili', value: 'Türkçe'),
            SettingsRow(label: 'Bölge', value: 'Türkiye'),
          ],
        ),
      ],
      Preference.accessibility => [
        SettingsGroup(
          children: [
            SettingsRow(
              label: 'Hareketi azalt',
              value: context.reducedMotion ? 'Açık' : 'Kapalı',
              subtitle: 'Cihazın erişilebilirlik ayarlarını izler.',
            ),
            const HighContrastRow(),
          ],
        ),
      ],
      Preference.support => [
        SettingsGroup(
          children: [
            SettingsRow(
              label: 'Sık sorulan sorular',
              onTap: () => openSettingsPage(context, const _Help()),
            ),
            SettingsRow(
              label: 'Hata veya sorun bildir',
              onTap: () => openSettingsPage(context, const IssueReportPage()),
            ),
            if (ref.watch(storeReviewProvider) case final store?)
              StoreReviewRow(key: ObjectKey(store), store: store),
            businessApplication,
          ],
        ),
        SettingsGroup(
          title: 'İletişim',
          footnote:
              'E-posta adresini kopyalamak için dokun. Şifrelerini ve doğrulama kodlarını paylaşma.',
          children: [
            _contact(context, 'Destek talebi', 'destek@citymate.app'),
            _contact(
              context,
              'Güvenlik sorunu bildir',
              'security@citymate.app',
            ),
          ],
        ),
        if (ref.watch(storeReviewProvider) == null)
          const SettingsGroup(
            title: 'Yakında',
            children: [
              SettingsInfo(
                StoreReviewRow.label,
                'Mağaza bağlantısı doğrulandığında bu satır CityMate’in mağaza sayfasını açacak. Puanını yalnızca mağazada verebilirsin.',
              ),
            ],
          ),
      ],
      Preference.about => [
        SettingsGroup(
          title: 'Yasal belgeler',
          children: [
            for (final document in LegalDocuments.byId.values)
              _document(context, document),
          ],
        ),
        const SettingsGroup(
          title: 'CityMate',
          children: [
            SettingsInfo(
              'Sürüm notları',
              'Bu sürümde profilini düzenleyebilir, tema seçebilir ve e-posta adresini iki ayrı kodla değiştirebilirsin.',
              value: appVersion,
            ),
            SettingsInfo(
              'Harita kaynakları',
              'İdari sınırlar HDX verilerine, harita altlığı OpenStreetMap katkıcılarının verilerine dayanır.\n\n'
                  '81 ilin uydu görünümünde 2025 yazına ait Sentinel-2 görüntüleri kullanılır.\n\n'
                  'Contains modified Copernicus Sentinel data (2025)',
            ),
          ],
        ),
      ],
    },
  );

  Widget _location(BuildContext context, String label) => SettingsRow(
    label: label,
    onTap: () async {
      if (ModalRoute.isCurrentOf(context) != true) return;
      await openSettingsPage(context, const LocationPreferencesPage());
    },
  );

  Widget _document(BuildContext context, LegalDocument document) => SettingsRow(
    label: document.title,
    onTap: () => context.push(AppRoutes.legalDocumentPath(document.id)),
  );

  Widget _contact(BuildContext context, String title, String address) =>
      SettingsRow(
        label: title,
        subtitle: address,
        icon: AppIcons.copy,
        onTap: () async {
          var message = 'Adres kopyalandı.';
          try {
            await Clipboard.setData(ClipboardData(text: address));
          } on PlatformException {
            message = 'Adres kopyalanamadı.';
          }
          if (context.mounted) {
            ScaffoldMessenger.of(context)
              ..clearSnackBars()
              ..showSnackBar(SnackBar(content: Text(message)));
          }
        },
      );
}

class _DeviceChoice<T extends Enum> extends ConsumerStatefulWidget {
  const _DeviceChoice({
    required this.title,
    required this.footnote,
    required this.failure,
    required this.provider,
    required this.options,
  });

  final String title;
  final String footnote;
  final String failure;
  final NotifierProvider<DevicePreference<T>, T> provider;
  final List<(T, String, IconData, Color)> options;

  @override
  ConsumerState<_DeviceChoice<T>> createState() => _DeviceChoiceState<T>();
}

class _DeviceChoiceState<T extends Enum>
    extends ConsumerState<_DeviceChoice<T>> {
  T? _saving;
  T? _failed;

  Future<void> _save(T mode) async {
    if (_saving != null || ref.read(widget.provider) == mode) return;
    setState(() {
      _saving = mode;
      _failed = null;
    });
    final saved = await ref.read(widget.provider.notifier).save(mode);
    if (!mounted) return;
    setState(() {
      _saving = null;
      if (!saved) _failed = mode;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(widget.provider);
    return SettingsGroup(
      title: widget.title,
      footnote: widget.footnote,
      children: [
        for (final (mode, label, icon, tint) in widget.options)
          Semantics(
            liveRegion: true,
            child: SettingsRow(
              label: label,
              icon: icon,
              tint: tint,
              selected: selected == mode,
              subtitle: _failed == mode
                  ? widget.failure
                  : _saving == mode
                  ? 'Kaydediliyor…'
                  : null,
              onTap: _saving == null ? () => _save(mode) : null,
            ),
          ),
      ],
    );
  }
}

class _Help extends StatelessWidget {
  const _Help();

  @override
  Widget build(BuildContext context) => const SettingsPage(
    title: 'Sık sorulan sorular',
    emblem: SettingsCategoryIcon(
      icon: AppIcons.help,
      tint: AppColors.settingsOrange,
    ),
    children: [
      SettingsGroup(
        children: [
          SettingsInfo(
            'Şehrimi nasıl değiştiririm?',
            'Ayarlar → Konum ve harita → Şehir seçimi yolunu izle. Haritadan veya aramadan bir şehir seç.',
          ),
          SettingsInfo(
            'E-posta adresimi nasıl değiştiririm?',
            'Ayarlar’da profil kartına, ardından E-posta adresi satırına dokun. Önce mevcut adresine, sonra yeni adresine gelen kodu gir. Her adımda Kontrol et düğmesine dokun.',
          ),
          SettingsInfo(
            'Koyu temayı nasıl açarım?',
            'Ayarlar → Görünüm bölümünde Koyu’yu seç. Telefonunun temasını izlemek için Sistem’i seçebilirsin.',
          ),
          SettingsInfo(
            'Kampanya iznimi nasıl geri çekerim?',
            'Hesabına giriş yap. Ayarlar → Bildirimler bölümünde Kampanya ve duyurular seçeneğini kapat.',
          ),
        ],
      ),
    ],
  );
}

/// Matches the marketing version in pubspec.yaml.
const appVersion = '0.1.0';
