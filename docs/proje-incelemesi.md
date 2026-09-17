# CityMate proje incelemesi

**Tarih:** 17 Eylül 2026 · **Kod:** `master`, `cdc8833` ve yerel ortam hazırlığı değişiklikleri.

## Sonuç

Geliştirmeye devam edilebilen bir Flutter temeli var: tasarım sistemi, ilk açılış,
kimlik doğrulama altyapısı, 81 il seçimi ve gerçek MapLibre şehir haritası.
Mevcut ürün henüz işletme/ulaşım platformunun tamamı değil. İlk öncelik yeni
ekran eklemekten önce canlı backend erişimi, kayıt onayları ve hesap akışındaki
eksikleri kapatmak olmalı.

**Güncel yerel sonuç:** `flutter analyze --no-pub` temiz; `flutter test --no-pub
--reporter expanded` ile **510 test geçti**. Bu sonuç iPhone, canlı Supabase veya
mağaza yayını doğrulaması değildir.

## 1. İncelemenin kapsamı

Rapor yazılmadan hemen önce Git tarafından izlenen ve ignore edilmeyen yerel
dosyaların envanterinde **641 dosya** vardı. Sonradan eklenen bu rapor sayıma
dahil değildir. Üretilen dosyalar ayrıca boyut ve tür açısından tarandı.

| Alan | Dosya | İnceleme biçimi |
|---|---:|---|
| `app/lib` | 130 | Yapısal indeks, bağımlılık/çağrı taraması; açılış, auth, yönlendirme, harita ve izin akışlarında kaynak incelemesi |
| `app/test` | 43 | Testlerin kapsamı, kritik senaryolar ve tüm Flutter testlerinin çalıştırılması |
| `app/assets` | 18 | Kullanım referansları, veri üretimi, font ve lisans kayıtları; bütün görsellerin tasarım kabulü yapılmadı |
| `app/android` | 32 | Manifest, Gradle/JDK, yerel çalıştırma ve imzalama ayarları |
| `app/ios` | 40 | Podfile, Info.plist, Xcode proje/başlatma dosyaları ve CI ilişkisi |
| `supabase` | 4 | Üç migration'ın şema, yetki, tetikleyici ve RPC incelemesi; README |
| `tools` | 15 | Ortam, harita/veri ve görsel üretim araçları; eski çıktıların kullanım taraması |
| `.agents`, `.claude`, `.codex`, `docs`, kök | Kalan | Yönergeler, mevcut raporlar, tekrarlar ve güncellik |

Bu çalışma her dosyanın her satırının elle denetlendiği, her ekranın cihazda
denendiği veya güvenlik açığı bulunmadığı iddiası taşımaz. Metin dosyaları için
envanter ve Graphify yapısal taraması, kritik akışlar için daha derin kaynak
incelemesi yapıldı. Sırlar rapora kopyalanmadı. Yerel ayrıntılı envanter
`graphify-out/audit/inventory.json` içindedir; bu klasör Git dışındadır.

Güncel mimari anlatımı: [Kod haritası](kod-haritasi.md).

## 2. Ortamda hazırlananlar

- Flutter 3.38.4 / Dart 3.10.3 ve Android araçları mevcut. Flutter sürümü CI ile uyumlu.
- Windows için güvenli `.env` → `dart_define.json` yardımcısı ve 10 sahte veri kontrolü hazır.
- VS Code çalıştırma/görev ayarları ve kurulum belgeleri hazır.
- Android Studio'nun yerel `app/.idea/runConfigurations/main_dart.xml` dosyasında
  bağlantı parametresi eksikti. `--dart-define-from-file=../dart_define.json`
  eklendi. Bu yerel dosya Git dışındadır; yeni bilgisayar kurulumu için aynı ayar
  [geliştirme rehberinde](gelistirme-ortami.md) anlatılır. IDE'den yeniden Run
  tuşuna basılarak bu değişiklik ayrıca denenmedi.
- Graphify zaten kurulu: `graphifyy 0.9.33`. Eksik SQL desteği
  `graphifyy[sql]==0.9.33` ile tamamlandı; migration sembolleri artık sorgulanabiliyor.

## 3. Öncelikli bulgular

### P1 — Canlı backend şu anda etkin değil

17 Eylül'deki salt okunur Supabase yönetim sorgusunda mevcut CityMate projesi
**`INACTIVE`** döndü. Proje yeniden etkinleştirilmedi; migration veya kullanıcı
verisi değiştirilmedi. Canlı giriş, SMS, Google ve hesap silme kabul testleri
bu yüzden tamamlanmış sayılmaz. Önceki advisor çağrısının boş sonuç vermesi,
etkin olmayan veritabanı için güvenlik onayı olarak kullanılmamalı.

### P1 — Kayıt onayı kanıtı, kayıt yolları arasında tutarlı değil

- Telefon formu onay kutusunu kontrol ediyor fakat OTP isteğine belge sürümü ve
  onay kararını taşımıyor: `phone_sign_in_screen.dart:63–74`,
  `supabase_auth_repository.dart:157–170`.
- Google düğmesi zorunlu kayıt onayı seçilmeden çalışabiliyor. OAuth sonrası
  eksik onayı tamamlatan bir yönlendirme kapısı yok:
  `sign_up_screen.dart:168`, `alternative_sign_in.dart:134–139`,
  `core/routing/auth_redirect.dart:46–56`.
- Sunucu tetikleyicisi `terms`, `privacy`, `kvkk_notice` satırlarını her yeni
  kullanıcı için doğrudan `true` yazıyor; sürüm yoksa `unknown` kullanıyor.
  Dolayısıyla bir satırın varlığı, ilgili ekranda gerçekten onay toplandığının
  kanıtı değil. Kaynak: [auth migration](../supabase/migrations/20260816171932_auth_foundation.sql), `handle_new_user`, satır 168–182.

**Önerilen düzeltme:** hesap oluşturmayı ve onay tamamlamayı ayrı durumlar
olarak modellemek; geçerli belge sürümünü ve sunucu zamanını doğrulayan tek
sunucu yolu oluşturmak; e-posta/telefon/Google için aynı kuralları test etmek.

### P1 — Onay kaydının zamanını istemci belirleyebiliyor

`user_consents.recorded_at` için `default now()` var, fakat tabloya verilen
genel `INSERT` yetkisi bu sütuna açık değer göndermeyi engellemiyor. RLS sadece
`user_id` sahipliğini kontrol ediyor. İstemci kendi kayıtlarına gelecekte bir
zaman yazabilir; pazarlama tercihi en yeni `recorded_at` üzerinden okunduğundan
bu, daha sonraki gerçek tercihleri gölgeleyebilir.

Kaynak: aynı migration, satır 69, 234–250;
`supabase_auth_repository.dart:333–340`.
Sunucunun yönettiği zaman alanı ve izin verilen onay türleri sınırlandırılmalı.
Bu, başka kullanıcının satırına erişildiği iddiası değildir.

### P1 — Android konum isteğinde yaklaşık konum desteği eksik

[Manifest](../app/android/app/src/main/AndroidManifest.xml) yalnızca
`ACCESS_FINE_LOCATION` bildiriyor. Android 12 ve üzerinde hassas konum
isteniyorsa `ACCESS_COARSE_LOCATION` ile birlikte istenmesi gerekiyor;
bazı Android 12 sürümleri yalnız FINE isteğini yok sayıyor.
Yaklaşık konum seçimi de uygulama akışında denenmeli.
[Android'in resmi açıklaması](https://developer.android.com/develop/sensors-and-location/location/permissions/runtime).

### P2 — Doğrulama e-postası yeniden gönderilemezse hata ekrana yansımıyor

`sign_in_screen.dart:100–119` içinde `EmailNotConfirmedFailure` yakalanınca
`resendConfirmationEmail` bekleniyor. Bu `catch` içinden yükselen ikinci hata,
yanındaki `AuthFailure` yakalayıcısına girmez. Ağ/rate-limit hatasında bekleme
biter fakat ekranın hata mesajı doldurulmaz. Ayrı hata yakalama ve bu durumu
hedefleyen test gerekli. Bulguyu kaynak akışı doğruluyor; canlı hata üretilmedi.

### P2 — Yeni kayıt, kullanıcının dönmek istediği ekranı kaybediyor

Giriş ekranı `returnTo` taşıyor ancak kayıt bağlantısı düz `AppRoutes.signUp`
açıyor. `SignUpScreen` bu değeri almıyor ve başarılı kayıt/doğrulama ana sayfaya
dönüyor. Kaynak: `sign_in_screen.dart:189`, `sign_up_screen.dart:51,122–131`.
Özellikle misafirken başlatılan bir işlemi kayıt sonrası sürdürme gereksinimi
için düzeltilmeli.

### P2 — Şifre kurtarmada yönlendirme yarışı ihtimali

Repository, Supabase auth olay türünü atıp sadece oturumu eşliyor. Kurtarma OTP'si
oturum oluşturduğunda router kullanıcıyı normal giriş yapmış kabul edebiliyor;
doğrulama ekranı ise yeni şifre ekranına geçmeden 520 ms bekliyor.
Kök giriş rotasından başlayan sıfırlamada bu arada ekranın kaldırılması olası.

Kaynak: `supabase_auth_repository.dart:23–25,269–276`,
`auth_redirect.dart:46–54`, `verify_code_screen.dart:149–156`.
**Bu bir kaynak çıkarımıdır; hata cihazda yeniden üretilmedi.** Mevcut test,
Ayarlar üzerinden açılan başarılı sıfırlama yolunu kapsıyor. Kök giriş ve
kurtarma bağlantısı için ayrıca test gerekir; bütün sıfırlamalar bozuk denemez.

### P2 — Haritanın ağ/yerel eklenti hata durumu eksik

Güncel şehir ekranında siluet yükleme zemini, asset okuma hatası ve eksik geometri
mesajı var. Buna karşılık `MapSurfaceSpec` sadece `onReady` taşıyor;
`onStyleLoadedCallback` başarısına bağlı görünürlük için ağ hatası, zaman aşımı
ve tekrar deneme yolu yok. Ağ/harita sağlayıcısı arızasında siluet üzerinde
kalma veya eksik tile gösterme olasılığı cihazda denenmeli.

Kaynak: [city_map_view.dart](../app/lib/features/map/presentation/widgets/city_map_view.dart),
[city_screen.dart](../app/lib/features/city/presentation/screens/city_screen.dart).
Eski “şehir ekranında hiçbir yükleme/hata durumu yok” tespiti güncel kod için geçerli değildir.

## 4. Ürün kapsamındaki açıklar

| Alan | Mevcut durum |
|---|---|
| Apple ile giriş | Düğme mevcut, işlem henüz kullanılamadığı mesajını gösteriyor. |
| Profil düzenleme, oturum içinden şifre değiştirme, bağlı hesaplar, cihaz oturumları | Ayarlar'da `_soon` bildirimleri; tamamlanmış işlemler değiller. |
| İşletme başvurusu | Açıklama ve destek e-postası var; uygulama içi sahiplik doğrulama akışı yok. |
| MFA aracını kaybedince hesap kurtarma | İncelenen uygulama akışlarında yok. |
| Şehir seçimi | **81 ilin tamamı açık.** `Province.isOpen` kaldırılmış. |
| Türkiye'den seçilen şehre sürekli kamera geçişi | `_open` tercihi kaydedip doğrudan rota değiştiriyor; şehir kendi sınırına sığmış başlayıp siluetten görünüyor. İstenen kesintisiz seçili ile uçuş henüz yok. |
| İl adlarının sınır içinde kalması | Yerleşim algoritması zor durumlarda kontrolü gevşetiyor; bütün yazı kutusunun il içinde kalmasını garanti etmiyor. Tek tek görünen taşmalar bu incelemede ölçülmedi. |
| İşletmeler, arama/filtre, favoriler, yorumlar, randevu, ulaşım | Ürün özellikleri olarak henüz tamamlanmış değiller; mevcut backend yalnız auth temeli. |
| Uydu, indirilebilir çevrimdışı şehir, mağaza aboneliği | Yol haritası işi. Yerel sınır verisi, çevrimdışı şehir paketi anlamına gelmiyor. |
| Premium | Onboarding'de teklif önizlemesi var. Satın alma/geri yükleme kullanılamadığını bildiriyor; gerçek mağaza doğrulaması yok. |

İlgili kaynaklar: `alternative_sign_in.dart:124–130`,
`settings_screen.dart:482–537,1175–1195`, `city_canvas_screen.dart:132–139`,
`app_router.dart:149`, `province_labels.dart:197,319–337`,
`first_run_flow_screen.dart:193,427,455`.

## 5. Android Studio ve Codemagic değerlendirmesi

### Kullanılan akış

**Android:** Android Studio'da `app/` açılır → cihaz/emülatör seçilir → Flutter
çalıştırma ayarı yerel `dart_define.json` dosyasını okur.

**iPhone:** GitHub'a istenen commit gönderilir → Codemagic'te derleme elle
başlatılır → IPA indirilir → Sideloadly/AltStore ile imzalanıp yüklenir.
Depoda otomatik push tetiklemesinin bulunmaması mevcut tercihle uyumlu.

| Codemagic workflow | Çıktı | Kullanım / kontrol |
|---|---|---|
| `ios-unsigned` | `CityMate-unsigned.ipa` | Günlük iPhone sideload testi; analyze ve test adımları var. |
| `ios-onboarding-test` | `CityMate-onboarding-test.ipa` | `ALWAYS_ONBOARDING=true`; her açılışta ilk kullanım akışı. Analyze/test var. |
| `preview` | iOS simulator `Runner.app` | iPhone'a yüklenen IPA değildir. Analyze/test adımı yok. |
| `ios-testflight` | İmzalı IPA + TestFlight yayını | Apple/ASC kurulumu ister; kullanıcının şu anki yolu değil. Analyze/test adımı yok. |

`ios-unsigned`, `flutter build ios --release --no-codesign` çıktısını
`Payload/Runner.app` altında zipliyor. Bu, depoda tanımlanan sideload paketleme
yolu; son IPA bu inceleme sırasında üretilip telefona kurulmadı.
Codemagic Flutter derleme ve imzalama ayrımı:
[Flutter rehberi](https://docs.codemagic.io/yaml-quick-start/building-a-flutter-app/),
[iOS imzalama](https://docs.codemagic.io/yaml-code-signing/signing-ios/).

### İyileştirme ve yayın öncesi kontroller

- CI `supabase` grubundaki iki değişkeni kullanıyor. Grup değerleri görülmedi;
  eksik değişken için derlemenin başında açık doğrulama adımı yok.
- Flutter sabit, fakat `xcode: latest` / CocoaPods seçimi hareketli ve
  `app/ios/Podfile.lock` yok. Başarılı iOS toolchain'i kaydetmek ve kilitlemek
  derlemeyi yeniden üretmeyi kolaylaştırır. Bu, mevcut derlemenin kesin bozuk
  olduğu anlamına gelmez.
- CI'da `flutter pub get --enforce-lockfile` kullanılmıyor; yerelde kullanılan
  kilit doğrulaması CI'a da taşınmalı. TestFlight kullanılacağı zaman analyze/test
  kalite kapısı ona da eklenmeli.
- Android release yapılandırması debug anahtarıyla imzalanıyor
  (`app/android/app/build.gradle.kts:42`). Yerel test için yeterli; mağaza yayın
  anahtarı kurulmuş sayılmaz.
- Android'de secure-storage yedekleme istisnası görülmedi. Paket belgesi,
  geri yükleme sonrası anahtar çözülememesi için yedekleme ayarını ele almayı
  öneriyor. Bu arıza cihazda üretilmedi.
  [flutter_secure_storage 11.0.0](https://pub.dev/packages/flutter_secure_storage/versions/11.0.0).
- iOS'ta `PERMISSION_LOCATION=1` yerine yalnız ön plan konumuna uygun
  `PERMISSION_LOCATION_WHENINUSE` seçimi değerlendirilmeli. **Mevcut ayardan
  kesin çökme sonucu çıkarılmadı:** kilitli Apple eklentisi 9.5.0, bulunan
  `NSLocationWhenInUseUsageDescription` ile WhenInUse isteğine geçebiliyor.
  Öneri gereksiz Always desteğini derlememek içindir.
  [permission_handler rehberi](https://github.com/Baseflow/flutter-permission-handler/blob/main/permission_handler/README.md).
- `integration_test/` yok; harita ve izin eklentilerini kullanan gerçek cihaz
  akışları widget testlerinden ayrı doğrulanmalı. `RunnerTests.swift` boş şablon.
- Hukuki metinlerin onayı ve `assets/city/plan.jpg` kullanım lisansı için
  depoda tamamlanmış yayın kanıtı yok; kaynak yorumları da lisans işini açık bırakıyor.

## 6. Backend'de iyi kurulanlar ve kalan riskler

İyi temeller: `profiles` ve `user_consents` üzerinde RLS açık ve zorlanıyor;
kişisel satırlar `auth.uid()` ile sınırlı. Profil güncelleme yetkisi yalnız
`display_name` sütununda. Hesap silme RPC'si oturum kimliğini kontrol ediyor,
`auth.users` üzerinden silip bağlı satırları cascade ile temizliyor.
Üretim açılışı gerçek repository kullanıyor; sessiz fake fallback yok.

`email_registered` RPC'si anonim kullanıcıya bir e-postanın kayıtlı olup
olmadığını söylüyor. Bu, mevcut yorumlarda belirtilmiş bilinçli UX kararı;
inceleme sırasında değiştirilmedi. Ancak göç dosyasında RPC'ye özel hız sınırı
yok. Supabase Auth endpoint limitleri, Data API üzerinden çalışan bu RPC'nin
aynı limitlerle korunduğunu kanıtlamaz. Bu tercihle devam edilecekse kötüye
kullanım önlemi ayrıca doğrulanmalı.
[Auth limitleri](https://supabase.com/docs/guides/auth/rate-limits),
[Data API güvenliği](https://supabase.com/docs/guides/api/securing-your-api).

Yerel Supabase `config.toml` ve otomatik SQL/RLS test takımı bulunmuyor.
Kullanıcı A'nın kullanıcı B'yi okuyamaması/yazamaması, onay zamanının sunucuya
ait olması ve hesap silme gibi kritik kurallar için tekrarlanabilir test gerekir.
Yeni işletme tabloları eklenirken `account_type=business`, doğrulanmış işletme
sahipliği yerine kullanılmamalı; kayıt metadatasından gelebilen bir seçim.

## 7. Gereksiz dosya ve temizlik adayları

**Hiçbir dosya silinmedi.** Boyutlar 17 Eylül taramasındaki değerlerdir; yeni
derleme/test sırasında değişir. Alt klasörleri tekrar toplayarak çifte sayım yapılmadı.

| Aday | Boyut / gerekçe | Değerlendirme |
|---|---|---|
| `app/build/` | 2287,2 MiB | Üretilmiş derleme/test çıktısı. Yeniden oluşturulur; saklanacak APK varsa önce ayırmak gerekir. |
| `app/.dart_tool/` | 443,2 MiB | Flutter/Dart önbelleği. Temizlik sonrası pub get/derleme gerekir. |
| `app/android/.gradle/` | 48,5 MiB | Projeye ait Gradle önbelleği. Yeniden üretilebilir. |
| **Üstteki üçü toplam** | **Yaklaşık 2,7 GiB** | Kaynak kod değil; yalnız disk temizliği sağlar, uygulama paketini küçültmez. |
| `tools/icons/make_launcher_icons.py` | Eski genel pin ikonunu üretir | Yeni `process_logo.py` ile aynı Android çıktılarını yazar; yanlışlıkla çalıştırılması gerçek logoyu değiştirebilir. Arşivleme/kaldırma adayı. |
| `tools/city/generate_streets.py` | Eski `CityRoad` / `RoadRank` / `CityRoundabout` çıktıları | Güncel uygulamada bu tiplerin tüketicisi bulunmadı. Eski prototip aracı adayı. |
| `tools/city/trace_arterials.py` | Eski `CityPin`/arterial çıktıları | Güncel uygulamada çıktının tüketicisi bulunmadı. Girdi görselinin kendisi kullanılıyor. |
| `.agents/skills` ve `.claude/skills` | 153 birebir kopya grubu | Araç uyumluluğu için tutulmuş olabilir. Tek kaynak üzerinden bakım düşünülebilir; körlemesine silinmemeli. |
| Kök `AGENTS.md` / `CLAUDE.md` | Birebir aynı ürün metni | İki aracın giriş noktası olabilir; silmek yerine tek metne yönlendirme seçeneği. |
| `CityMapView` widget sarmalayıcısı | Yalnız kendi widget testi oluşturuyor | Birleştirme adayı; aynı dosyadaki MapSurface altyapısı üretimde kullanılıyor. Dosyanın tamamı silinemez. |
| `app/ios/RunnerTests/RunnerTests.swift` | Boş test şablonu | Gerçek teste dönüştürülmeli veya hedefiyle birlikte düzenlenmeli. Tek dosyayı silmek yeterli değil. |
| `graphify-out` tarihli yedekleri | Beynin eski kopyaları | İsteğe bağlı saklama politikası; güncel grafik ve bilgi notları korunmalı. |

**Gereksiz sayılmayanlar:** `assets/city/plan.jpg` hâlâ `permission_preview.dart:195`
tarafından kullanılıyor. İki `fake_map_surface.dart` da farklı testlerce
kullanılıyor. `FakeAuthRepository`, debug `showcase`, font lisansları, logo
kaynak görseli, coğrafi kaynak verileri, `skyline_source.png`, `.git` ve güncel
Graphify grafiği korunmalı. Aynı piksele sahip iOS ikonları veya aynı metne sahip
platform manifestleri, farklı platform/density görevleri nedeniyle gerekli olabilir.

## 8. Graphify'nin devam eden rolü

Mevcut grafiği ve geçmişini koruyarak `graphify update .` kullanıldı. SQL parser
kurulumundan sonra `email_registered`, `handle_new_user`, `delete_own_account`,
`user_consents` sorguları migration düğümlerini buluyor.

Bu beyin, araştırmaya giriş ve dosyalar arası bağlantı bulma aracıdır; güncel
kaynak dosyanın yerine geçmez. Özellikle aynı skill'in iki kopyası geniş
sorguları kalabalıklaştırıyor. Mevcut grafik yönsüz olduğundan kenarlardan
kesin çağrı yönü çıkarılmamalı. Son yapısal tanıda kopuk uç veya birebir
yinelenen kenar bulunmadı; 14 öz-döngü raporlandı. AST güncellemesi tüm eski
belgelerin anlamını yeniden yorumlamaz.

Belge yazımı sırasında yapılan ara ölçümde grafik **7.030 düğüm, 8.794 bağlantı,
502 topluluk** içeriyordu; güncel sayılar `graphify-out/GRAPH_REPORT.md` içindedir.
İnceleme özeti `graphify-out/memory/` sorgu hafızasına ayrıca kaydedildi. Bundan sonra önce
dar bir `graphify query`, sonra ilgili kaynak/test ve iş sonunda
`graphify update .` sırası izlenebilir.

## 9. Doğrulama kaydı ve sonraki sıra

| Kontrol | Sonuç / sınır |
|---|---|
| 17 Eylül: `flutter analyze --no-pub` | Sorun yok |
| 17 Eylül: `flutter test --no-pub --reporter expanded` | **510 test geçti**, güncel `cdc8833` üzerinde |
| 15 Eylül: kilitli pub get, debug APK, Pixel_4 açılışı | Başarılı; daha sonraki şehir değişikliklerinin native cihaz kabulü değildir |
| 17 Eylül: PowerShell ortam yardımcısı | 10 sahte veri testi yeniden çalıştırıldı, tamamı geçti |
| Android Studio / VS Code / belgeler | Run XML, referans dosyalar, görev JSON'ları ve dört belgenin yerel bağlantıları doğrulandı; git diff --check temiz |
| Supabase yönetim durumu | 17 Eylül: `INACTIVE`; canlı veri/sağlayıcı kabul testi yok |
| Codemagic / IPA / Sideloadly–AltStore | Yapılandırma incelendi; yeni bulut derlemesi ve iPhone kurulumu yapılmadı |
| Gerçek cihaz performansı / erişilebilirlik / offline | Tam kabul testi yapılmadı |

Önerilen uygulama sırası:

1. Supabase erişimini geri getirmek; Google/SMS/yönlendirme ayarlarını gerçek cihazda doğrulamak.
2. Kayıt onayı ve onay zamanı açıklarını sunucu kuralları ve SQL testleriyle kapatmak.
3. Android konum izni, auth hata/geri dönüş/kurtarma yolları; sonra eksik hesap işlemleri.
4. Haritanın ağ hata durumu ve şehir geçişi; Android ve sideload edilmiş iPhone'da kabul testi.
5. Bu temel tamamlandıktan sonra tek bir işletme keşif akışını uçtan uca geliştirmek.

Bu çalışma uygulama özelliklerini veya canlı backend'i değiştirmedi;
ortam ayarları, bilgi haritası ve inceleme belgelerini hazırladı. Commit,
GitHub push, Codemagic yayını ve dosya temizliği yapılmadı.
