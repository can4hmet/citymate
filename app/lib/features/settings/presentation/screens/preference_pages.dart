import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/presentation/widgets/marketing_consent_row.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:citymate/features/legal/domain/legal_document.dart';
import 'package:citymate/features/settings/presentation/screens/account_settings.dart';
import 'package:citymate/features/settings/presentation/screens/second_factor_settings.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_info.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_page.dart';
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
    'pazarlama duyuru izin kampanya hatırlatma eczane randevu sessiz saatler yorum',
  ),
  subscription(
    'Abonelik ve ödeme',
    AppIcons.payment,
    AppColors.settingsPurple,
    'premium satın alımları geri yükle',
  ),
  appearance(
    'Görünüm',
    AppIcons.moonStar,
    AppColors.settingsIndigo,
    'kişiselleştirme tema koyu açık sistem yazı boyutu uydu sokak harita',
  ),
  location(
    'Konum ve harita',
    AppIcons.exploreCity,
    AppColors.settingsGreen,
    'şehir seçimi değiştir şehirler mesafe il kilometre toplu taşıma izin',
  ),
  storage(
    'Veri ve depolama',
    AppIcons.disk,
    AppColors.settingsSlate,
    'çevrimdışı şehir paketleri önbellek indir bellek',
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
    'hareketi azalt animasyon yüksek kontrast okunabilirlik',
  ),
  support(
    'Yardım ve destek',
    AppIcons.help,
    AppColors.settingsOrange,
    'iletişim sık sorulan sorular hata bildir sorun işletme başvuru değerlendir',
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
          children: [SecondFactorRow()],
        ),
        SettingsGroup(
          title: 'Kişisel veriler',
          footnote:
              'İletişim adresini kopyalamak için dokun. Talebini e-postayla iletebilirsin.',
          children: [
            _document(context, LegalDocuments.privacy),
            _document(context, LegalDocuments.kvkk),
            _contact(context, 'Verilerimi talep et', 'destek@citymate.app'),
          ],
        ),
        const SettingsGroup(
          title: 'Yakında',
          children: [
            SettingsInfo(
              'Uygulama kilidi',
              'Cihaz kilidi desteği eklendiğinde CityMate’i biyometrik doğrulama veya PIN ile açabileceksin.',
            ),
            SettingsInfo(
              'Konum tercihleri',
              'Yakındaki yerleri gösterme özelliğiyle birlikte konum izinlerini ve geçmişini burada yönetebileceksin.',
            ),
            SettingsInfo(
              'Engellenenler',
              'Yorumlar açıldığında görmek istemediğin kullanıcı ve işletmeleri engelleyebileceksin.',
            ),
            SettingsInfo(
              'Verilerimi indir',
              'Otomatik veri indirme hazırlanıyor. Verilerinin bir kopyasını destek@citymate.app adresinden isteyebilirsin.',
            ),
          ],
        ),
      ],
      Preference.notifications => _notifications(context, ref),
      Preference.subscription => const [
        SettingsGroup(
          footnote: 'Şu an uygulama içinde satın alma yapılmıyor.',
          children: [
            SettingsRow(label: 'CityMate', value: 'Ücretsiz'),
          ],
        ),
        SettingsGroup(
          title: 'Yakında',
          children: [
            SettingsInfo(
              'CityMate Premium',
              'Premium abonelik açıldığında çevrimdışı şehirler ve özel harita temaları gibi avantajları buradan inceleyebileceksin.',
            ),
            SettingsInfo(
              'Satın alımları geri yükle',
              'Abonelikler açıldığında cihaz değiştirirsen satın alımlarını aynı mağaza hesabıyla geri yükleyebileceksin.',
            ),
          ],
        ),
      ],
      Preference.appearance => const [
        ThemeChoice(),
        SettingsGroup(
          title: 'Yakında',
          children: [
            SettingsInfo(
              'Harita teması',
              'Harita şu an uygulamanın temasını izliyor. Ek harita temaları Premium ile açılacak.',
            ),
            SettingsInfo(
              'Varsayılan harita görünümü',
              'Uydu haritası eklendiğinde başlangıç görünümünü buradan seçebileceksin.',
              value: 'Sokak',
            ),
            SettingsInfo(
              'Yazı boyutu',
              'CityMate cihazındaki yazı boyutunu kullanır. Uygulamaya özel boyut ayarı hazırlanıyor.',
              value: 'Sistem',
            ),
          ],
        ),
      ],
      Preference.location => [
        SettingsGroup(
          children: [
            SettingsRow(
              label: 'Şehir seçimi',
              onTap: () => context.go(AppRoutes.citySelect),
            ),
            const SettingsInfo(
              'Konum izni',
              'Konum iznini telefonunun ayarlarından değiştirebilirsin. İzin vermeden de şehir seçip haritayı inceleyebilirsin.',
              value: 'Cihaz ayarları',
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
            SettingsInfo(
              'Mesafe birimi',
              'Mesafe bilgileri eklendiğinde kilometre veya mil seçebileceksin.',
            ),
          ],
        ),
      ],
      Preference.storage => const [
        SettingsGroup(
          children: [
            SettingsInfo(
              'Cihazda tutulan tercihler',
              'Seçtiğin şehir ve tema bu cihazda saklanır. İkisini de Ayarlar’dan değiştirebilirsin.',
            ),
            SettingsInfo(
              'Harita verileri',
              'İl sınırları uygulamayla birlikte gelir. Çevrimiçi haritayı kullanırken internet bağlantısı gerekebilir.',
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
            SettingsInfo(
              'Önbelleği temizle',
              'İndirilen içeriklerin yönetimi açıldığında geçici dosyaları buradan silebileceksin.',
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
          ],
        ),
        const SettingsGroup(
          title: 'Yakında',
          children: [
            SettingsInfo(
              'Yüksek kontrast',
              'Yüksek kontrast desteğiyle metinler ve arka plan arasındaki renk farkını artırabileceksin.',
            ),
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
        const SettingsGroup(
          title: 'Yakında',
          children: [
            SettingsInfo(
              'Hata veya sorun bildir',
              'Uygulama içi bildirim formu açılana kadar hata ayrıntılarını destek adresine iletebilirsin.',
            ),
            SettingsInfo(
              'Uygulamayı değerlendir',
              'CityMate mağazada yayımlandığında buradan değerlendirme yapabileceksin.',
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
              'İdari sınırlar HDX verilerine, harita altlığı OpenStreetMap katkıcılarının verilerine dayanır.',
            ),
          ],
        ),
      ],
    },
  );

  Widget _document(BuildContext context, LegalDocument document) => SettingsRow(
    label: document.title,
    onTap: () => context.push(AppRoutes.legalDocumentPath(document.id)),
  );

  List<Widget> _notifications(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authControllerProvider);
    return [
      SettingsGroup(
        title: 'İletişim tercihleri',
        children: [
          if (session.isAuthenticated &&
              !session.needsRegistration &&
              !session.requiresPasswordReset)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space2,
                vertical: AppSpacing.half,
              ),
              child: MarketingConsentRow(key: ValueKey(session.sessionKey)),
            )
          else if (!session.isAuthenticated)
            SettingsRow(
              label: 'Giriş yapın',
              subtitle: 'Kampanya ve duyuru tercihlerini yönet.',
              onTap: () => openSignIn(context),
            )
          else
            const SettingsRow(label: 'Hesap doğrulaması gerekli'),
        ],
      ),
      const SettingsGroup(
        title: 'Yakında',
        children: [
          SettingsInfo(
            'Bildirim türleri',
            'Bildirim altyapısı açıldığında randevu hatırlatmalarını, işletme duyurularını, yorum yanıtlarını ve nöbetçi eczane uyarılarını ayrı ayrı yönetebileceksin.',
          ),
          SettingsInfo(
            'Sessiz saatler',
            'Bildirimler açıldığında uyarı almak istemediğin saatleri seçebileceksin.',
          ),
        ],
      ),
    ];
  }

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
