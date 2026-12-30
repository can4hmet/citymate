# CityMate kod haritası

Temel kaynak yapısı 17 Eylül 2026 tarihli `cdc8833` sürümüne dayanır.
Kimlik doğrulama ve onay şeması 17 Aralık 2026 tarihinde güncellendi.
Bu belge sorumlulukları anlatır; yayın onayı değildir.
Eksikler: [Proje incelemesi](proje-incelemesi.md).
Çalıştırma: [Geliştirme ortamı](gelistirme-ortami.md).

## Depo

| Konum | Görev |
|---|---|
| `app/` | Flutter uygulaması, Android/iOS projeleri, testler ve varlıklar |
| `supabase/migrations/` | Auth şeması, RLS, tetikleyiciler ve RPC'ler |
| `tools/` | Ortam ayarları, coğrafi veri, harita stili ve görsel üretimi |
| `docs/` | Mimari, tasarım kararları, kurulum, lisans ve inceleme |
| `codemagic.yaml` | Elle başlatılan dört iOS ve üç Android APK derleme akışı |
| `.agents/skills/`, `.codex/` | Codex yönergeleri ve proje araç ayarları |
| `.claude/` | Önceki çalışma bağlamı ve skill kopyaları |
| `graphify-out/` | Git dışındaki yerel bilgi grafiği, geçmiş ve inceleme envanteri |

Android Studio'da `app/` açılır. iOS için GitHub'daki commit Codemagic'te
`ios-unsigned` ile derlenir; IPA Sideloadly/AltStore'a verilir.

## Açılış ve veri akışı

```mermaid
flowchart TD
  Main[main.dart] --> Boot[bootstrap.dart]
  Boot --> Env[Derleme zamanı bağlantı ayarları]
  Boot --> Secure[SecureSessionStorage]
  Boot --> SB[Supabase.initialize]
  Boot --> Prefs[SharedPreferences]
  Boot --> Scope[ProviderScope ve gerçek repository]
  Scope --> App[CityMateApp / MaterialApp.router]
  App --> Router[go_router]
  Router --> Gates[Splash + onboarding + oturum + seçili şehir]
  Gates --> Intro[İlk açılış]
  Gates --> Auth[Giriş / kayıt / doğrulama]
  Gates --> Picker[Türkiye il seçimi]
  Picker --> City[MapLibre şehir haritası]
```

`core/config/env_config.dart` gerekli derleme parametrelerini denetler.
`bootstrap.dart` tercihleri ve güvenli oturum deposunu kurar, Supabase'i başlatır,
gerçek `SupabaseAuthRepository` nesnesini provider'a bağlar. Eksik bağlantıda
üretim sessizce fake backend'e dönmez. `app.dart` tema ve router'ı birleştirir.

Oturum FlutterSecureStorage'da; tema, yazı boyutu, onboarding, harita görünümü ve seçili şehir SharedPreferences'ta.
İstemci publishable/anon anahtarı bir sır veya yetkilendirme sınırı değildir;
kişisel verinin sınırı sunucudaki RLS ve grant kurallarıdır.

## Katmanlar ve ortak altyapı

Özelliklerde çoğunlukla `domain / data / application / presentation` düzeni
var: modeller/sözleşmeler, erişim/uygulama, durum yönetimi ve ekranlar.
Her klasör için katı bağımlılık garantisi yok; şehir çizim verisi Flutter
geometri türlerini de kullanıyor. Riverpod provider'ları elle yazılıyor;
`@riverpod` kod üretimi kullanılmıyor.

| Konum (`app/lib/` altında) | Görev |
|---|---|
| `core/routing/app_routes.dart` | Rota sabitleri, giriş/doğrulama URL üretimi |
| `core/routing/app_router.dart` | Ekran ağacı ve durum değişince router yenileme |
| `core/routing/auth_redirect.dart` | Açılış, misafir ve üye kuralları, öncelikli şifre kurtarma, eksik belge kabulü ve güvenli dönüş hedefi |
| `core/routing/app_route_transitions.dart` | Sayfa geçişleri ve azaltılmış hareket |
| `core/auth/secure_session_storage.dart` | Supabase oturumunun güvenli depolaması |
| `core/theme/` | Açık/koyu tema, anlamsal renkler, kategori paleti, tipografi ve tercih |
| `core/utils/` | Türkçe arama, kontrast, context kısayolları, azaltılmış hareket |

## Kimlik doğrulama — features/auth

- `domain/auth_repository.dart`: e-posta kaydı/girişi, telefon OTP, Google ve Apple,
  şifre sıfırlama, e-posta değişikliği, profil okuma, ad ve fotoğraf değişikliği, onay tercihleri,
  çıkış ve hesap silme sözleşmesi.
- `domain/`: AppUser, auth durumları/hataları, şifre politikası,
  ConsentDecisions, RegistrationStatus, doğrulama kanalı/amacı ve kayıt sonucu.
- `data/supabase_auth_repository.dart`: gerçek Supabase işlemleri;
  `supabase_auth_error_mapper.dart`: hata dönüşümleri.
- `data/fake_auth_repository.dart`: testlerdeki bellek içi uygulama;
  normal çalıştırmanın Supabase'siz modu değil.
- `application/auth_controller.dart`: repository ve auth durum provider'ları.
  `splash_gate.dart`: açılış animasyonu bitene kadar yönlendirmeyi bekletir.
- `presentation/screens/`: splash, giriş, kayıt, telefon, doğrulama,
  eksik belge kabulü, şifremi unuttum ve yeni şifre.
- `presentation/widgets/`: auth_shell, alternatif giriş, onay bölümü,
  pazarlama tercihi, şifre gücü, hesap kapısı ve marka görselleri.
- `form_validators.dart` / `auth_failure_messages.dart`: form kuralları
  ve Türkçe hata metinleri.

Apple ile tarayıcıdan giriş, sunucu yapılandırmasına bağlıdır. Eski belgelerdeki
`account_screen.dart`, `auth_scaffold.dart`, `otp_field.dart`,
`auth_notice.dart` güncel dosya adları değil. Hesap işlemleri Ayarlar'da;
ortak kontroller tasarım sisteminde.

## Ayarlar — features/settings

`/ayarlar` misafirlere açık. `presentation/screens/settings_screen.dart`
profil kartı, Türkçe arama ve gruplu listeyi gösterir. Profil kartının
mavi kenarı `design_system/components/controls/brand_ring.dart` içindeki
`BrandRing` ile çizilir. `glow` yalnız bu kartta açılır. Kart görünümden
çıktığında `TickerMode` hareketi durdurur. `account_settings.dart`
hesap işlemlerini, `preference_pages.dart` on kategoriyi yönetir.
`presentation/widgets/settings_page.dart` alt sayfaları Navigator ile açar.
Giriş ekranındaki `AuthBackdrop` zeminini paylaşır. `settings_entrance.dart`
içeriği sayfa açılışında bir kez hareket ettirir. Sistem hareketi azaltıyorsa
hem bu hareket hem de sayfa geçişi atlanır. `settings_group.dart` ortak
başlığı, grup ve satırları içerir. `SettingsCategoryIcon` kategori simgesini
listeyle sayfa başlığı arasında paylaşır. `settings_info.dart` bilgi panellerini açar. Tema
`theme_choice.dart` üzerinden değiştirilir. İletişim izni oturuma bağlı
`MarketingConsentRow` ile Bildirimler sayfasındadır.
Koyu temada zemin ve kartlar `design_system/tokens/app_colors.dart` içinden,
bağlantı ve simgeler `AppColorScheme.accent` üzerinden boyanır. Marka
dolgusu `brand` olarak kalır. Giriş ve Ayarlar `AuthBackdrop` ışığını,
şehir seçimi `ProvinceCanvasPalette` renklerini kullanır.
[Önceki ve yeni görünümler](kanit/2026-12-30/koyu-tema/README.md).

[MapCacheRow](../app/lib/features/settings/presentation/widgets/map_cache_row.dart)
depolama sayfasındaki yerel MapLibre temizliğini yönetir. Onay sonrası
`clearAmbientCache` çağrılır. Sayfadan çıkıp geri dönüldüğünde aynı
işlemin durumu izlenir. Sonuç gelene kadar yeni işlem başlatılamaz.
[Akış ve testler](kanit/2026-12-30/onbellek/README.md)

[Ayarların saklandığı yerler](ayar-verileri.md) ·
[Gruplu liste ve doğrulama](kanit/2026-12-29/ayarlar/README.md) ·
[İç sayfaların açık ve koyu teması](kanit/2026-12-30/ayarlar-gorunum/README.md) ·
[Hareketli profil kartı](kanit/2026-12-30/ayarlar-profil-karti/README.md).

Profil bilgileri için `features/settings/application/profile_controller.dart`
Ayarlar açıkken onaylı oturumun profilini okur. Kayıt yanıtı yalnız başladığı
oturumda geçerlidir. `presentation/widgets/profile_editor.dart` bu veriyi
düzenler. `features/auth/domain/display_name.dart` kayıt ve profil formundaki
ortak doğrulamayı içerir. Sunucu tarafı için [profil adı kurallarına](../supabase/README.md#profil-adı) bakın.

[Özel profil fotoğrafı](../supabase/README.md#özel-profil-fotoğrafı) için
`features/settings/data/avatar_picker.dart` galeriden gelen tek kareyi
cihazda ortadan kırpar. `features/auth/domain/profile_avatar.dart`
168 × 168 RGB8 verisini doğrular. `profile_avatar_view.dart` Ayarlar
başlığında ve düzenleyicide fotoğrafı veya adın ilk harfini gösterir.
`ProfileController.save` değişen alanları `updateProfile` ile tek istekte
gönderir. `avatar_rgb` yoksa kayıt korunur, açıkça `null` ise silinir.
`tools/cloud/check_local.py` içindeki `check_avatars` sunucu sözleşmesini
iki hesapla doğrular.

E-posta için `presentation/widgets/email_editor.dart` adresi ve iki
doğrulama adımını, `contact_change_form.dart` görünümü ve tek kod alanını
yönetir. Altı rakam girilince yalnız “Kontrol et” etkinleşir.
`application/email_change_controller.dart` ekran açıldığında ve bekleyen
istekle uygulamaya dönüldüğünde Auth verisini okur. İlk adımın ilerlemesi
yalnızca aynı oturum ve adres çifti için bellekte tutulur. Auth hangi
adresin onaylandığını bildirmediğinden bekleyen istekte adres sayfasının
“Diğer seçenekler” menüsünden ikinci adıma dönülebilir. Adım seçimi
sunucunun iki onay koşulunu değiştirmez.
`SupabaseAuthRepository` her koddan önce kullanıcıyı ve adres çiftini Auth
üzerinden tekrar denetler. `verifyOTP(emailChange)` için geçici bir GoTrue
istemcisi kullanır. İkinci kodda gelen oturum ana oturumun yerine geçmez.
Ana oturumu yeniler ve geçici oturumu yerel kapsamda kapatır. `AuthState.sessionKey` bellekteki
oturumları ayırır. Aynı kişi yeniden giriş yapsa bile eski sonuçlar geçersizdir.
`profiles` tablosuna e-posta yazılmaz. Yerel test `check_email_change`,
eski ve yeni adreslerin onay sırasını iki hesapta tersine çevirir.
[Şablon ve dağıtım denetimi](../supabase/README.md#e-posta-değişikliği) iki adres için de zorunludur.

Telefon ekleme ve değişiklik ekranı `presentation/widgets/phone_editor.dart`
içinde. E-posta ile `contact_change_form.dart` ortak kullanılır.
`data/phone_change_repository.dart` doğrulanmış numarayı Auth üzerinden okur.
İstek kimliği ve kod [phone-change](../supabase/functions/phone-change/handler.ts)
işlevine gider. [Sunucu denetimleri ve yerel test](../supabase/README.md#telefon-ekleme-ve-değiştirme)
eski numaranın doğrulanmasını ve son güncelleme yetkisini kapsar.

Şifre değiştirme ekranı `presentation/widgets/password_editor.dart`
içinde. `AuthRepository.changePassword` geçici bir Auth istemcisiyle mevcut
şifreyi denetler. Aynı hesap ve oturum için asıl istemciye iki şifre de
iletilir. `updatePassword` ise kurtarma ekranında kullanılır.
[Sunucu ayarları](supabase-kurulum.md#0-hesap-doğrulaması-ve-şifre-değişikliği).

Bağlı hesaplar ekranı `presentation/screens/linked_accounts.dart` içinde.
`data/linked_accounts_repository.dart` oturumu ve kimlikleri Auth üzerinden,
kullanılabilir giriş yöntemlerini `features/auth/data/enabled_providers.dart`
ile kontrol eder. Bağlantı kaldırma, onaydan sonra güncel kimliğe ve kalan
yöntemlere bakar. Bağlamadan sonra ekrana dönüşte liste yenilenir.
[Flutter görüntüleri](kanit/2026-12-30/bagli-hesaplar/README.md) ·
[Sağlayıcı ayarları](supabase-kurulum.md#2c-bağlı-hesaplar)

Oturum listesi `presentation/screens/device_sessions.dart` içinde.
`data/device_sessions_repository.dart` güncel oturumu ve hesap değişimini
denetler. Liste `list_own_sessions` üzerinden gelir. Diğer oturumlar
`SignOutScope.others` ile kapatılır ve işlem sonrası liste yeniden okunur.
[Flutter görüntüleri](kanit/2026-12-30/oturumlar/README.md) ·
[Sunucu ayarları](supabase-kurulum.md#3c-oturum-açık-cihazlar)

`presentation/screens/second_factor_settings.dart` birincil ve yedek TOTP
kurulumunu gösterir. Giriş rotası `features/auth/presentation/screens/second_factor_screen.dart`
ile açılır. `features/auth/data/supabase_second_factor.dart` Supabase Auth
faktörlerini yönetir. `requiresSecondFactor` yönlendirmesi parola kurtarma
ve onay akışlarından önce çalışır. Telefon, e-posta ve TOTP kodları aynı
`design_system/components/controls/verification_code_field.dart` alanını kullanır.
[Flutter görüntüleri](kanit/2026-12-30/iki-adim/README.md) ·
[Sunucu ve kurtarma denetimi](supabase-kurulum.md#3d-iki-adımlı-doğrulama)

Uygulama kilidinde `core/auth/app_lock_gate.dart` tüm yönlendiriciyi örter.
`app_lock_controller.dart` ilk okuma, uygulama yaşam döngüsü ve doğrulama
sırasını yönetir. `bootstrap.dart` üzerinden bağlanan `app_lock_service.dart`
sistem doğrulamasını çağırır. Güvenli depoda cihazın kilit tercihi tutulur.
[İki temada görünüm ve cihaz denetimleri](kanit/2026-12-30/uygulama-kilidi/README.md)

Konum tercihleri `presentation/screens/location_preferences.dart` üzerinden
iki ayar satırından açılır. `data/location_repository.dart` misafiri yerel
tercihe, hesabı iki RPC’ye bağlar. `application/location_controller.dart`
cihaz iznini, servis durumunu ve yaşam döngüsünü denetler. `city_screen.dart`
ile `city_map_view.dart` yalnız görünür rotada `MapSurfaceSpec.showLocation`
üzerinden MapLibre noktasını açar. [Ekranlar](kanit/2026-12-30/konum/README.md)
· [Veritabanı ve testler](supabase-kurulum.md#3e-konum-tercihleri)

### Yardım ve destek

- `presentation/screens/preference_pages.dart` içinden
  [IssueReportPage](../app/lib/features/settings/presentation/screens/issue_report_page.dart)
  açılır. Form, taslak ve kayıt numarası bellekteki oturuma bağlıdır.
  Gönderim onaylandıktan sonra açıklama formdan kaldırılır.
- [IssueReporter](../app/lib/features/settings/data/issue_report.dart)
  `bootstrap.dart` üzerinden gerçek Supabase istemcisine bağlanır.
  Her gönderim aynı konu ve açıklamayla yeniden denenebilir.
  Yeni gönderimin anahtarıyla kullanıcının gördüğü kayıt numarası ayrıdır.
- [Sunucu sözleşmesi](supabase-kurulum.md#3l-sorun-bildirimleri)
  ve [veritabanı testi](../tools/cloud/check_support_reports.py) misafir
  ve üye yetkilerini kapsar. `data/account_export.dart` yalnızca üyenin
  kendi bildirimlerindeki beş alanı dosyaya alır. Önceki sunucularda
  bildirim alanları hiç gelmezse eski biçimle devam eder.
- [Form görüntüleri](kanit/2026-12-30/sorun-bildir/README.md) ·
  [Arayüz testleri](../app/test/features/settings/issue_report_page_test.dart) ·
  [Gönderim testleri](../app/test/features/settings/issue_report_test.dart)

- [Uygulamayı değerlendir](kanit/2026-12-30/magaza/README.md) için
  `tools/cloud/check_store_listing.py` yayıncı ile uygulama kimliğini
  denetler. `codemagic.yaml` uygun platformun sonucunu Flutter'a iletir.
  `data/store_review.dart` yalnızca resmî HTTPS hedeflerini oluşturur.
  `presentation/widgets/store_review_row.dart` aynı anda bir işlem başlatır.
  Önizleme, kontrol başarısızlığı veya eksik kimlik durumunda
  `PreferencePage` bilgi satırını korur.

### Bildirim türleri ve cihaz testi

- `presentation/screens/preference_pages.dart` ve `notification_pages.dart` test düğmesini, kanal özetlerini ve ayrıntı sayfalarını açar. Pazarlama rızası `MarketingConsentRow` içinde kalır.
- `data/notification_device.dart` izin için `permission_handler`, yerel test için `citymate/notifications` kanalını kullanır. Android’de `TestNotification.kt` ve `ic_stat_citymate.xml`, iOS’ta `Runner/AppDelegate.swift` sistem bildirimini oluşturur. Bu yol Supabase’e bağlı değildir.
- `data/notification_repository.dart` ve `application/notification_controller.dart` hesaba bağlı sunucu değerlerini okur. Her işlem yalnız ilgili tür ve kanalı günceller. `data/account_export.dart` geçerli tercihleri JSON’a ekler.
- [Telefonda deneme](kanit/2026-12-30/bildirimler/README.md) · [Veritabanı ve yetkiler](supabase-kurulum.md#3h-bildirim-türleri)

### Sessiz saatler

- `presentation/screens/quiet_hours_page.dart` saat seçimini düzenler. `data/quiet_hours.dart` hesap ayarını doğrular. `citymate/notifications` kanalında `timeZone` telefonun saat dilimini okur. Hesap ayarı kullanıcı kaydedene kadar değişmez.
- `NotificationController.saveQuietHours` oturumu ve devam eden yazma işlemini kontrol eder. Yanıt kaybolursa sunucuyu tekrar okur. `NoticeSettings` kanalları ve `quiet_hours` alanını birlikte taşır. Aynı alan hesap dışa aktarımına girer.
- [Ekranlar ve testler](kanit/2026-12-30/sessiz-saatler/README.md) · [Sunucu kararı](supabase-kurulum.md#3i-sessiz-saatler)

### CityMate Premium

- `settings/presentation/screens/preference_pages.dart` içindeki abonelik bölümünü `premium_section.dart` çizer. Aktif hesaplar fiyat ve menü bildirimlerini `notification_pages.dart` üzerinden yönetir.
- `features/premium/data/premium_repository.dart` oturumu kontrol ederek `get_premium_status()` çağırır. `domain/premium_access.dart` tarihleri ve durumun tutarlılığını denetler. `application/premium_access_provider.dart` oturum değiştiğinde, uygulama öne geldiğinde ve sıradaki başlangıç veya bitiş anında sunucuyu tekrar okur.
- [Ekranlar ve testler](kanit/2026-12-30/premium/README.md) · [Sunucu ve veri aktarımı](supabase-kurulum.md#3j-premium-erişimi)

### Mağazadan geri yükleme

- `settings/presentation/screens/restore_purchases_section.dart` abonelik sayfasındaki giriş, yükleme ve sonuç durumunu yönetir. `features/premium/data/purchase_restore.dart` mağaza desteğini okur, kullanıcı dokununca yerel sorguyu başlatır ve sonucu ilk oturumla doğrular.
- `citymate/purchases` kanalı Android'de `PurchaseRestore.kt` ile Play Billing aboneliklerini, iOS 15 ve üzerinde `Runner/AppDelegate.swift` ile StoreKit 2 haklarını kontrol eder. Satın alma başlatmaz.
- [Edge işlevi](../supabase/functions/restore-purchases/handler.ts) oturumu ve doğrulama girişimini, [mağaza istemcileri](../supabase/functions/restore-purchases/stores.ts) ürün ve ortam denetimini, [yanıt kuralları](../supabase/functions/restore-purchases/receipts.ts) hesap bağı ve dönem seçimini üstlenir.
- [Ekranlar ve testler](kanit/2026-12-30/geri-yukleme/README.md) · [Kurulum ve kapsam](supabase-kurulum.md#3k-satın-alımları-geri-yükleme)

### Hesap verilerinin indirilmesi

- `presentation/screens/account_export_page.dart` Gizlilik ve güvenlik içinden açılır. Oturuma ait ekran değiştiğinde eski işlemin durumu temizlenir.
- `data/account_export.dart` içinde `SupabaseExportApi` hesaba ait sayfaları alır. `AccountExporter` alanları sınırlar, fotoğrafı PNG’ye çevirir, JSON’u hazırlar ve yazma öncesinde oturumu tekrar denetler.
- `bootstrap.dart` oturum, uygulama kilidi ve ön plan denetimlerini bağlar. `citymate/account_export` kanalı Android’de `AccountExportPicker.kt`, iOS’ta `Runner/AppDelegate.swift` üzerinden çalışır. Seçilen hedef hazır olunca yerel kod içeriği bir kez ister.
- [Göç ve erişim](supabase-kurulum.md#3g-verilerimi-indir) · [Görseller, dosya alanları ve testler](kanit/2026-12-30/verilerimi-indir/README.md)

## Hastaneler ve engeller — features/discovery

- `data/discovery_repository.dart` oturuma bağlı Supabase çağrılarını yürütür. `bootstrap.dart` gerçek depoyu sağlar. Her sayfa en fazla 20 satır alır.
- `application/discovery_controller.dart` aramayı şehir ve sorguya, yorumları işletmeye göre ayırır. `BlockController` işlem sonucu gelince üç listeyi yeniler.
- `city_screen.dart` Mersin için yüklenmiş sonuçları `city_mask.dart` ile kategori renginde harita katmanına çevirir. Arama bütün yayındaki kayıtları sunucuda tarar.
- `presentation/place_page.dart` listeyi, işletme kartını ve yorumları sunar. `presentation/blocked_page.dart` Gizlilik ve güvenlik içinden açılır. Onay ve sayfalama `presentation/discovery_widgets.dart` içinde.
- [Yetkiler ve yayım](supabase-kurulum.md#3f-engellenenler) · [Flutter testleri](../app/test/features/discovery) · [Yerel sunucu testi](../tools/cloud/check_blocks.py) · [İki temada ekranlar](kanit/2026-12-30/engellenenler/README.md)

## Yazı boyutu

`features/settings/presentation/widgets/text_size_choice.dart` seçimi ve
canlı önizlemeyi gösterir. `core/theme/text_size_controller.dart` her metin
boyutu için telefonun döndürdüğü değeri kullanır. `app.dart` ölçeği
`AppLockGate` ve yönlendiricinin üzerinde tek kez uygular. Harita görünümü
ve yazı boyutu `core/utils/device_preference.dart` üzerinden ayrı
anahtarlarla kaydedilir. Başarısız yazmada önceki seçim korunur.

Şehir görünümünde `map_style.dart` sembol katmanlarının özgün yazı boyutlarını
aynı ölçekle işler. `city_screen.dart` ölçek değiştiğinde önbellekteki stili
yeniler. İl seçiminde `province_list_view.dart` satır ölçülerini harf
dizinindeki atlamalarda da kullanır. [İki tema ve küçük ekran örnekleri](kanit/2026-12-30/yazi-boyutu/README.md).

## Şehir seçimi — features/city

`CityCanvasScreen`, Flutter `ProvinceCanvas` çizimi, jestler ve kamera
matematiği kullanır. Ülke ekranı native MapLibre yüzeyi değildir.
**81 ilin tamamı seçilebilir; isOpen ayrımı kaldırıldı.**

| Bölüm | Dosyalar / görev |
|---|---|
| Domain | `province.dart`: il; `canvas_camera.dart`: hareket; `map_fit.dart`: sınırı sığdırma |
| Veri | `province_repository.dart`: yerel atlas; `province_shapes.dart`: geometri; `province_labels.dart`: etiket |
| Çizim | `province_outline.dart`, `province_canvas_palette.dart`; `city_mask.dart`: dış alan maskesi |
| Tercih | `selected_city_controller.dart`: seçili slug |
| Ekran | `city_canvas_screen.dart`: arama/liste/seçim; `city_screen.dart`: tek şehir |
| Widget | Canvas, il listesi/arama sonucu, şehir kartı/dock ve görsel bitişler |

İl tercihi kaydedilince rota değişir. Ülkenin açılış hareketi ve şehrin varış
silueti mevcut; seçilen ile kesintisiz kamera uçuşu açık bir gereksinim.

## Native şehir haritası — features/map

`data/map_style.dart`, paketlenmiş OpenFreeMap stil iskeletini uygulamanın
anlamsal renkleriyle boyar. `presentation/widgets/city_map_view.dart`,
`MapSurfaceSpec` ve değiştirilebilir yüzey builder'ı üzerinden MapLibre'yi bağlar.
Testler native yüzey yerine fake yüzey verir.

İl seçimi `ProvinceCanvasPalette.of` ile, şehir haritası `MapTheme.defaultFor`
ile etkin uygulama parlaklığını izler. `ThemeChoice` içindeki Açık, Koyu ve
Sistem ayarları cihazda tutulur. Harita için ayrı bir renk tercihi veya üyelik
sorgusu yoktur. [İki görünüm ve kontroller](kanit/2026-12-30/harita-renkleri/README.md).

Üretimde `CityScreen` bu yüzey altyapısını doğrudan kullanır. İlk kamera ilin
tam sınırını sığdırır. Kamera sınırı, ters maske ve kontur şehir odağını sağlar.
Dış alan opak maskeyle kapatılır; bu, motorun yalnız şehir içi tile indirdiği
anlamına gelmez. Stil hazır olunca native yüzey siluet üzerinde görünür.

[Sokak ve Uydu](kanit/2026-12-30/uydu/README.md) için
`application/map_view_mode.dart` açılış tercihini, `CityScreen` geçici seçimi
yönetir. `data/satellite.dart` OpenFreeMap TileJSON kaydını kontrol eder ve
yalnızca açık ilin görüntüsünü okur. `city_map_view.dart` görüntüyü aynı
MapLibre yüzeyine, yer adları ve yolların altına yerleştirir. İlk çizim
durduğunda bütün il görünüyorsa yer adlarını denetler. Kaynak ya da katman
hatasında açık harita Sokak'a döner. Ayarlardaki kayıt korunur.

Sınırlar, stil ve [81 il görüntüsü](../app/assets/map/satellite) yereldir.
[Üretim ve lisans](veri-kaynaklari.md#uydu-görünümü--copernicus-sentinel-2)
`tools/map/build_satellite.py` ile izlenir. Yol ve etiket karoları ağdan
gelir. Tam çevrimdışı şehir paketi ve ulaşım katmanları bekliyor.

### Mesafe birimi ve harita ölçeği

`features/map/application/distance_unit.dart` cihazdaki mesafe birimini
yönetir. Konum ve harita sayfasıyla Görünüm sayfası aynı seçim bileşenini
kullanır. `MapSurfaceSpec.onCameraMove` verilen yüzeylerde MapLibre
kamera takibi açılır. `CityScreen` ilk kadrajı, hareketleri ve son kamera
konumunu dinler. Enlem veya yakınlaştırma değiştiğinde yalnızca ölçek
yenilenir. `features/city/domain/map_fit.dart` merkezdeki metre/piksel
oranını hesaplar. `features/map/presentation/widgets/map_scale_bar.dart`
seçilen birimde sığan en büyük 1, 2 veya 5 katını gösterir.
[Örnekler ve ölçüm](kanit/2026-12-30/mesafe-birimi/README.md).

## İlk açılış ve diğer özellikler

`features/onboarding/presentation/screens/first_run_flow_screen.dart`:
dört tanıtım → tema → bildirim/konum ön izni → Premium önizlemesi → hesap seçimi.
`onboarding_controller.dart` tamamlanmayı saklar; `ALWAYS_ONBOARDING`
özel test derlemesinde tekrar gösterir.

`slide_artwork.dart`, `onboarding_field.dart`, `permission_preview.dart`,
`theme_preview_card.dart`, `premium_offer.dart`, `slide_autoplay.dart`
görsel ve hareketi sağlar. Tanıtım çizimleri çalışan işletme/transit servisi değildir.

| Özellik | Görev / sınır |
|---|---|
| `settings` | Tema, profil adı ve fotoğrafı, hesap, izin, pazarlama tercihi ve hukuki bağlantılar; bazı satırlar yalnız mesaj gösterir. |
| `legal` | Belge modeli, sürümlü metin ve okuma ekranı; hukukçu onayı ayrıca gerekir. |
| `premium` | Tanıtımda plan önizlemesi, ayarlarda sunucudan okunan erişim durumu. Geri yükleme yerelde doğrulandı. Yeni satış ve gerçek mağaza denemeleri bekliyor. |
| `showcase` | Debug tasarım vitrini; release'te rota eklenmez. |

Eski `features/home/home_screen.dart` özeti geçersiz; ana deneyim şehir
seçimi ve şehir ekranıdır.

## Tasarım sistemi

`design_system/tokens/`: renk, gradyan, boşluk, yarıçap ve metin ölçekleri.
Tema bağları `core/theme/` içinde. `icons/app_icons.dart`, Lucide ikonlarını
uygulamanın ortak arayüzüne bağlar.

`components/` genel buton/input/kart/chip/sheet/skeleton yanında
`neon_field`, `code_cells`, `mark_checkbox`, `flash_notice`, `provider_tile`
gibi özel kontroller içerir. Backdrop, cam yüzeyler ve `motion/ambient_motion.dart`
hareketi sağlar. Azaltılmış hareket ortak yardımcıyla okunur.

Manrope, Baloo Two ve Caveat lisanslarıyla paketlenir. Ülke etiketleri yerel
Flutter fontlarını kullanır; native harita yazı kaynağı ayrıca stil/MapLibre
üzerinden değerlendirilir.

## Backend

| Migration | İçerik |
|---|---|
| `20260816171932_auth_foundation.sql` | profiles, user_consents, indeksler, kayıt/güncelleme tetikleyicileri, RLS ve yetkiler |
| `20260817104029_account_deletion.sql` | Kendi hesabını silme RPC'si |
| `20260817195025_email_lookup.sql` | Şifre sıfırlama UX'i için e-posta varlığını sorgulayan RPC |
| `20261216130128_restrict_consent_writes.sql` | Pazarlama tercihi, sunucu zamanı ve kayıt sırası |
| `20261216182912_require_explicit_registration_consent.sql` | Zorunlu belgelerin açık kabulü, sürüm doğrulaması ve koşullu yazma yetkileri |
| `20261221115134_validate_profile_display_name.sql` | Yeni ve değişen profil adlarının sunucuda doğrulanması |
| `20261222003622_add_private_profile_avatar.sql` | Profil sahibine özel, sabit boyutlu fotoğraf alanı ve sütun güncelleme yetkisi |

Sonraki göçler için [kurulum sırasına](supabase-kurulum.md) bak. Pilot yerler,
yorumlar ve engeller ile bildirim tercihleri ve Premium hakları yerel
şemada bulunur. Mağazadan geri yükleme için sunucu işlevi ve ürün yapılandırması ayrıca gerekir. Bir göç dosyası,
canlı projeye uygulandığının kanıtı değildir. 17 Eylül'de yönetim API'si
`INACTIVE` döndürdü. [Backend README](../supabase/README.md) ve
[inceleme](proje-incelemesi.md) birlikte okunmalı.

## Araçlar ve varlık üretimi

- `tools/make_dart_define.ps1` / `.sh`: yerel istemci yapılandırması.
- `tools/geo/build_boundaries.py`: kaynak sınır/meta verisinden GeoJSON üretir.
- [`tools/transit/check_gtfs.py`](../tools/transit/README.md) yerel GTFS
  arşivinde sabit saatli otobüs seferlerini, takvimi ve durak sırasını
  denetler. `check_feed_days` birden çok hizmet gününü hat ve yön
  bazında karşılaştırır. `mersin.py` uygulamanın il sınırını kullanır ve durakların
  güzergâh üzerinde doğru yönde eşleşmesini sınar. Araç veri yüklemez.
  Python 3.11+ ve Shapely ile `python3 -m unittest discover -s tools/transit` çalıştır.
- [Mersin çevrimdışı harita denetimi](cevrimdisi-harita.md) için
  [check_offline_map.py](../tools/map/check_offline_map.py) yerel kapsamı
  raporlar. [offline_coverage.py](../tools/map/offline_coverage.py) il ve
  dikdörtgen için XYZ kümelerini hesaplar. [offline_region.py](../tools/map/offline_region.py)
  tek bölgeli MapLibre kopyasını salt okunur denetler ve ölçer.
- `tools/map/pin_basemap_style.py`: dış stil iskeletini sabitler, renk
  rollerini ayırır ve etiketleri düzenler.
- `tools/icons/process_logo.py`: gerçek logodan marka varlıkları/native ikonlar.
  Eski `make_launcher_icons.py` aynı çıktılarla çakışabilir.
- `tools/city/prepare_skyline.py`: kaynak görselden siluet. Diğer eski şehir
  üreticileri için temizlik raporuna bakılmalı.
- `tools/palette/oklch.py`: renk hesapları. Python araçlarının bağımlılıkları
  tek requirements dosyasında henüz sabitlenmemiş.

Kaynak/lisans: [Veri kaynakları](veri-kaynaklari.md).

## Tekrar eden tuzaklar

Aşağıdakilerin **hepsi bu projede gerçek bulgu olarak çıktı**, teorik değil.
Yeni kod yazan veya inceleyen herkes (ajan ya da insan) önce buraya bakar.

**Flutter / animasyon**

- `CurvedAnimation`'ı `build()` içinde kurma. `reverseCurve` verildiğinde
  kurucu `parent.addStatusListener` çağırır; her rebuild yeni bir dinleyici
  bırakır ve eskisi hiç temizlenmez. State içinde `late final` alan olarak tut
  (`_controlsAnim` doğru örnek).
- Aynı anda ekranda olan iki widget'ı tek bir canlı `AnimationController`'dan
  besleme. Çıkmakta olan kart ile yeni giren kart aynı controller'ı okursa,
  yeni seçim eski kartın opaklığını geri yükseltir (titreme). Her girişe kendi
  controller'ını veren `AnimatedSwitcher`'a bırak.
- Fling/atalet iptali `onHorizontalDragStart` ile çalışmaz: tanıyıcı, parmak
  touch-slop kadar hareket edip arena'yı kazanana dek tetiklenmez. Parmak
  değdiği anda durdurmak için `Listener.onPointerDown` kullan.
- Değişken (variable) fontta tek başına `fontWeight` hiçbir şey yapmaz —
  ağırlık `fontVariations` içindeki `wght` ekseniyle verilir.

**Erişilebilirlik**

- [Yüksek kontrast](kanit/2026-12-30/yuksek-kontrast/README.md) için
  `features/settings/presentation/widgets/high_contrast_row.dart` cihaz
  tercihini `core/theme/contrast_controller.dart` üzerinden kaydeder.
  `app.dart` bu tercihle `MediaQuery.highContrastOf` sinyalini birleştirir.
  Telefonun sinyali korunur. Etkin renkler için `context.colors` ve
  `context.colors.highContrast` kullan. Ortak anahtar renkleri `AppTheme` içinde.
- Kontrast değişince açık formun kaybolmaması için cam yüzeylerde
  `BackdropFilter.enabled` değişir. Açık diyalog, girilmiş metin ve seçili
  temayı [geçiş testi](../app/test/core/theme/contrast_activation_test.dart)
  iki temada da denetler.
- `FittedBox(fit: BoxFit.scaleDown)` bir metni sığdırmak için küçültürken
  işletim sisteminin yazı boyutu ayarını da iptal eder: kullanıcı yazıyı
  büyütür, metin büyümez. Taşma için `Flexible` + `TextOverflow.ellipsis`
  kullan, ölçek küçültme değil.
- Her satırda aynı olan bir semantics etiketi bilgi taşımaz ("İstanbul, açık"
  81 satırda aynıysa sil). `Semantics(button: true)` rolü zaten söyler.

**Riverpod**

- `FutureProvider.family` varsayılan olarak her anahtar için bir kopyayı
  süresiz tutar. Ziyaret başına büyük nesne (şehir geometrisi gibi) yükleyen
  family provider `autoDispose` olmalı. Tüm uygulama için tek, küçük ve
  değişmeyen belge (`provinceAtlasProvider`) canlı kalabilir — ikisi aynı şey
  değil.
- Riverpod 3'ün varsayılan retry politikası düz `Exception`'ları 10 kez
  yeniden dener, `Error` alt sınıflarını denemez. Testte hata durumu
  kurarken `Exception` atarsan `pumpAndSettle` geri dönmez; `StateError` gibi
  bir `Error` kullan (üretimde de eksik asset zaten `FlutterError` atar).

**Üretilen dosyalar — elle düzenlenmez**

- `app/assets/geo/provinces.geojson`, `app/assets/geo/cities/*.geojson`:
  `tools/geo/build_boundaries.py` üretir.
- `app/assets/map/openfreemap_base.json`: `tools/map/pin_basemap_style.py`
  üretir. Bu betik **canlı** OpenFreeMap stilini indirir — yeniden çalıştırmak
  masum değildir, donor kaymış olabilir. Ürettikten sonra diff'i katman katman
  kontrol et; beklenmeyen katman farkı varsa dur ve ayrı iş olarak ele al.
- Marka ikonları: `tools/icons/process_logo.py`.

**İki ayrı render motoru — karıştırma**

- İl seçimi ekranı (`province_canvas.dart`) el yazımı `CustomPainter`'dır,
  MapLibre değildir. Zoom/kamera/jest davranışı orada Flutter tarafında.
- Şehir ekranı (`city_screen.dart`) gerçek MapLibre'dir; zoom'a göre katman
  görünürlüğü stil belgesindeki `minzoom`/`maxzoom`/`interpolate` ifadeleriyle
  çözülür — Dart tarafında zoom dinleyicisi yazma, motorun kendi mekanizması
  varken.

## Test konvansiyonları

- **Gerçek `MapLibreMap` widget'ı testte pump edilmez.** Platform view'dır;
  `app/test/support/fake_map_surface.dart` içindeki `FakeMapSurface` yüzeyi
  değiştirir ve verilen `MapSurfaceSpec`'i kaydeder. Yüzeye ne gittiğini
  doğrulamak için spec'i oku, widget'ı değil.
- `app/test/support/geo_fixtures.dart`: `loadGeoFixtures` (setUpAll'da),
  `testProvinceAtlas`, `geoOverrides`. Ayrıntılı şehir geometrisi sahte-async
  bölgesi dışında önceden yüklenir — yeni bir slug'a giren test yazarsan
  fixture'a eklemen gerekebilir.
- `AmbientMotion.debugStill = true`: sonsuz/ortam animasyonlarını durdurur,
  aksi halde `pumpAndSettle` hiç dönmez. Ama tek seferlik animasyonlar
  `context.reducedMotion` okur — ikisi farklı bayrak, hangisinin test edilen
  widget'ı sustur(ma)dığını kontrol et.
- Aynı `testWidgets` gövdesinde iki kez `pumpWidget` çağırıyorsan araya
  `await tester.pumpWidget(const SizedBox.shrink())` koy; aksi halde eleman
  ağacı yeniden kullanılır ve `autoDispose` zamanlayıcıları çakışır.
- Üretilen varlıkların sözleşmesi `app/test/assets/geo_assets_test.dart`
  içinde tutulur (81 dosya, alan varlığı, boyut bütçeleri, çözünürlük oranı).

## Testler ve Graphify

`app/test/` core/domain/widget ve sahte bağımlılıklı akışları test eder.
Auth testleri gerçek router'ı kullanır; canlı Supabase'e bağlanmaz.
Harita testleri geometri, stil, maske, kamera, 81 il varış ölçeği ve yüzey
sözleşmesini kapsar; telefonda MapLibre render'ını kanıtlamaz.

17 Eylül'de analiz temiz ve **510 test başarılı**. Gerçek SMS/OAuth, iPhone
izinleri, native harita ağı, düşük donanım ve uçak modu ayrıca cihazda
denenmelidir. `integration_test/` takımı yok.

```powershell
graphify query 'SupabaseAuthRepository auth_redirect' --budget 1200
graphify query 'CityScreen MapSurfaceSpec city_mask' --budget 1200
graphify query 'user_consents handle_new_user' --budget 1200
graphify update .
```

Mevcut grafik korunur; SQL desteği kuruludur. Dar sorgudan sonra kaynak/test
okunur. Grafik yönsüzdür; skill kopyaları gürültü oluşturabilir.
`codebase-memory` için ayrıca proje indeksi varsayılmamalı: devralmada
kullanılan mevcut beyin Graphify'dir.
