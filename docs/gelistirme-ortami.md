# CityMate geliştirme ortamı

## Codex ile devam etme

[Bulut ağ ayarları için kopyalanabilir alan adları](ag-erisimi.md)

Çalışma klasörü `C:\Users\can\Desktop\citymate`; Flutter projesi `app/`
altındadır. Codex ve VS Code'da depo kökünü açın.

- `AGENTS.md`: ürün kapsamı, kalite kuralları ve adım adım çalışma ilkesi.
- `.codex/agents/`: planlama, arayüz, uygulama, backend ve inceleme rolleri.
- `.agents/skills/`: projeye ait çalışma yönergeleri.
- `docs/auth-redesign.md`, `docs/onboarding-redesign.md`: mevcut tasarım kararları.
- `docs/veri-kaynaklari.md`: harita verisinin kaynak ve lisans kayıtları.
- `docs/kod-haritasi.md`: güncel açılış, auth, şehir/harita ve backend mimarisi.
- `docs/proje-incelemesi.md`: 17 Eylül incelemesi, eksikler ve temizlik adayları.

Önceki Claude dosyaları geçmiş bağlam için korunur. `.codex/hooks.json` içindeki
Claude araç adlarına bağlı kuralların bu ortamda çalıştığı doğrulanmış değildir;
kod araştırmasında `AGENTS.md` içindeki graphify kurallarını ayrıca izleyin.

## Windows araçları

15 Eylül 2026 tarihinde bu bilgisayarda doğrulanan kurulum:

| Araç | Sürüm / konum |
|---|---|
| Flutter | stable 3.38.4 — `C:\flutter\flutter` |
| Dart | 3.10.3, Flutter ile birlikte |
| Android SDK | `C:\Users\can\AppData\Local\Android\sdk` |
| Android build tools | 36.1.0; platform `android-37.0` kurulu |
| Java | Android Studio1 ile gelen JDK 21.0.8 |
| Android lisansları | Kabul edilmiş |
| VS Code eklentileri | Dart, Flutter ve OpenAI Codex kurulu |
| Emülatör profilleri | `Pixel_4`, `Pixel_9`, `flutter_emulator` |

Flutter'ı veya paketleri kurulum sırasında yükseltmeyin. Mevcut CI da Flutter
3.38.4 kullanır; paketler `app/pubspec.lock` ile sabitlenir. Android projesi
AGP 8.13.2, Kotlin 2.4.0, Gradle 8.14, JDK 21 ve compileSdk 37 kullanır.

Kontrol komutları:

```powershell
flutter doctor -v
flutter devices
flutter emulators
```

`flutter doctor`, Chrome ve Visual Studio için uyarı verir. Bu mobil projenin
Android geliştirmesini engellemez. iOS derlemesi için macOS/Xcode veya mevcut
Codemagic akışı kullanılır.

## Yerel bağlantı ayarları

Depo kökünde `.env` ve `dart_define.json` bulunur; ikisi de Git dışındadır.
Mevcut dosyaları koruyun. Başka bir bilgisayarda ilk kurulum:

```powershell
if (!(Test-Path .env)) { Copy-Item .env.example .env }
# .env dosyasında SUPABASE_URL ve SUPABASE_PUBLISHABLE_KEY alanlarını doldurun.
powershell -NoProfile -ExecutionPolicy Bypass -File tools/make_dart_define.ps1
```

PowerShell yardımcısı `.env` içeriğini komut olarak çalıştırmaz; yalnızca gerekli
iki alanı okuyup JSON üretir. Değerleri terminale yazdırmaz. Eksik veya geçersiz
ayar varsa mevcut çıktıyı değiştirmeden durur. `Bypass` yalnızca bu komutun
PowerShell süreci için geçerlidir; bilgisayarın kalıcı güvenlik ayarını değiştirmez.

İstemci için publishable/anon anahtar kullanılır; yönetici anahtarı eklenmez.
Uygulama `--dart-define-from-file` olmadan bağlantı ayarlarını okuyamaz.
Backend kurulumunun ayrıntıları `supabase/README.md` ve
`docs/supabase-kurulum.md` içindedir.

## Günlük geliştirme

### Android Studio

Android Studio'da Flutter projesi olarak
`C:\Users\can\Desktop\citymate\app` klasörünü açın. Run → Edit Configurations
altında `main.dart` yapılandırmasının **Additional run args** alanı:

```text
--dart-define-from-file=../dart_define.json
```

Yerel `app/.idea/runConfigurations/main_dart.xml` dosyasına bu parametre eklendi.
Bu dosya Git dışında olduğundan başka bilgisayarda aynı ayar yeniden yapılır.
Giriş dosyası `lib/main.dart`, Flutter SDK `C:\flutter\flutter` olmalı.
Device Manager'dan emülatör veya bağlı Android telefon seçilip Run kullanılır.
IDE dosyayı açıkken önbelleğe aldıysa Edit Configurations ekranından değeri kontrol edin.

### Terminal ve VS Code

Depo kökünden:

```powershell
Set-Location app
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter emulators --launch Pixel_4
flutter devices
flutter run --dart-define-from-file=../dart_define.json
```

Birden fazla cihaz görünüyorsa `flutter devices` çıktısındaki Android cihazını
`flutter run -d <cihaz-kimliği> --dart-define-from-file=../dart_define.json`
ile seçin. Gerçek telefon için USB hata ayıklamayı açıp bağlantı iznini onaylayın.

VS Code'da **CityMate (debug)** yapılandırmasını ve Android cihazını seçip F5'e
basın. **CityMate (profile)** performans ölçümü içindir. `Terminal → Run Task`
altında ortam dosyası, bağımlılık, analiz, test ve Android APK görevleri vardır.

Android derlemesini cihaz bağlamadan kontrol etmek için `app/` içinde:

```powershell
flutter build apk --debug --dart-define-from-file=../dart_define.json
```

Çıktı: `app/build/app/outputs/flutter-apk/app-debug.apk`. Debug APK geliştirme
içindir; mağaza yayını değildir.

PowerShell yardımcısının sahte verilerle kontrolleri, depo kökünden:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/tests/make_dart_define_test.ps1
```

## Devralma doğrulaması — 15 Eylül 2026

- `flutter pub get --enforce-lockfile`: başarılı; kilitli sürümler korundu.
- `flutter analyze --no-pub`: sorun bulunmadı.
- `flutter test --no-pub --reporter expanded`: 485 test geçti.
- `flutter build apk --debug --no-pub --dart-define-from-file=../dart_define.json`:
  başarılı.
- `Pixel_4` emülatörüne APK kuruldu; uygulama işlemi ve ön plandaki
  `MainActivity` doğrulandı, ilk tanıtım ekranı görsel olarak kontrol edildi.
  İlk `am start -W` çağrısı zaman aşımı verdi; sonraki işlem/ekran kontrolü
  uygulamanın açıldığını gösterdi.
- PowerShell yardımcısı gerçek yerel ayarlarla çalıştırıldı; önceki JSON ile
  karşılaştırıldığında iki bağlantı değeri aynı kaldı.
- PowerShell 5.1 üzerinde yardımcının 10 sahte veri testi geçti; bağımsız
  incelemede engelleyici bulgu çıkmadı.
- `graphify update .` başarıyla çalıştı. O tarihte eksik olan SQL ayrıştırıcısı
  17 Eylül'de kuruldu; aşağıdaki güncel kayda bakın. Belge anlamlarının tamamı
  AST güncellemesinde yeniden çıkarılmaz.

Bu kontroller yerel geliştirme ortamını ve mevcut testleri doğrular. Canlı
backend işlemleri, iOS derlemesi, tüm ekranların kabul testleri ve gerçek cihaz
performansı bu devralma kontrolünün kapsamında değildir.

## iPhone: GitHub → Codemagic → Sideloadly / AltStore

1. Gönderilecek değişiklikleri `git status` / diff ile gözden geçirip kendi
   commit ve push işlemini yapın. `.env` ve `dart_define.json` Git dışında kalır.
2. Codemagic'te doğru branch/commit için **ios-unsigned** workflow'unu elle başlatın.
   Push tek başına derleme başlatmaz; mevcut YAML'da bu bilinçli bir tercihtir.
3. Codemagic'in `supabase` ortam grubunda `SUPABASE_URL` ve
   `SUPABASE_PUBLISHABLE_KEY` tanımlı olmalı. Yerel JSON buluta taşınmaz.
4. Başarılı derlemeden `CityMate-unsigned.ipa` indirin; kullandığınız
   Sideloadly/AltStore akışıyla yeniden imzalayıp iPhone'a yükleyin.
5. İlk açılışı tekrar tekrar denemek için **ios-onboarding-test** seçin;
   çıktısı `CityMate-onboarding-test.ipa` ve `ALWAYS_ONBOARDING=true` içerir.
   Normal davranış testi için günlük IPA'ya dönün.

`preview` workflow'u iOS simulator için `.app` üretir; iPhone IPA'sı değildir.
`ios-testflight` ayrı Apple/ASC kurulumu ve yayın akışıdır. Mevcut sideload
yöntemini kullanmak için ona geçmek gerekmez. Bu incelemede yeni bulut
derlemesi veya iPhone kurulumu yapılmadı.

## Android: Codemagic APK akışları

`codemagic.yaml` içinde Android için de elle başlatılan üç akış var:

| Workflow | İndirilecek çıktı | Kullanım |
|---|---|---|
| `android-apk` | `CityMate.apk` | Normal kullanım, release modunda cihaz testi |
| `android-onboarding-test` | `CityMate-onboarding-test.apk` | Her açılışta onboarding; `ALWAYS_ONBOARDING=true` |
| `android-preview` | `CityMate-preview.apk` | Debug APK; Codemagic App Preview / Quick Launch |

Değişiklikler GitHub'a gönderildikten sonra Codemagic'te ilgili dal için
**Check for configuration file** seçilir ve istenen workflow elle başlatılır.
Push tek başına derleme başlatmaz. Başarılı derlemenin **Artifacts** bölümünden
APK indirilir. Önizleme hizmetinin kullanılabilirliği Codemagic hesabına bağlıdır.

Üç akış da mevcut `supabase` ortam grubundaki `SUPABASE_URL` ve
`SUPABASE_PUBLISHABLE_KEY` değerlerini kullanır; eksikler derlemeden önce hata
verir. Değerler YAML'a yazılmaz ve doğrulama adımı tarafından basılmaz.
Flutter 3.38.4 ve Java 21 kullanılır; paketler kilit dosyasıyla çözülür.
Normal ve onboarding akışlarında analiz ve testler derlemeden önce çalışır.

SDK adımı `platforms;android-37.0` ve AGP'nin kullandığı
`build-tools;35.0.0` paketlerini kurar. `sdkmanager --sdk_root` ve
`flutter config --android-sdk` aynı SDK dizinini seçer.

`app/android/build.gradle.kts`, SDK 37 kullanan uygulama ve eklenti
modüllerine `finalizeDsl` aşamasında `compileSdkMinor = 0` uygular.
Böylece AGP `android-37.0` hedefini ister. Önceki `android-37` sembolik
bağlantısı CI hatasını çözmedi; klasörün bulunması SDK'nın Gradle tarafından
tanındığını kanıtlamıyor. SDK dosyaları/metadata değiştirilmez.
[AGP'nin compileSdkMinor ayarı](https://developer.android.com/reference/tools/gradle-api/8.13/com/android/build/api/dsl/CommonExtension#compileSdkMinor()).

Paketler çekildikten sonra üç Android akışı da `tools/android/verify_sdk.gradle`
kontrolünü çalıştırır. Bu kontrol her SDK 37 modülünün hedefini ve AGP'nin
gerçekte çözdüğü `android.jar` dosyasını doğrular; yalnız dosya varlığına bakmaz.
Yerelde aynı kontrol `app/android` içinden çalıştırılabilir:

```powershell
.\gradlew.bat -I ../../tools/android/verify_sdk.gradle verifyCitymateSdk
```

**İmza:** Projenin mevcut Gradle ayarı release modunda da debug anahtarı
kullanır. Bunlar cihazda deneme APK'larıdır; Play Store yayını değildir.
CI makinelerinde test imzası değişebileceğinden önceki kurulumun üzerine
güncelleme garanti edilmez. Kalıcı yayın anahtarı ve Google Play dağıtımı
ayrı kurulmalıdır. iOS TestFlight akışı olduğu gibi korunmuştur.

Kaynaklar: [Flutter YAML akışları](https://docs.codemagic.io/yaml-quick-start/building-a-flutter-app/),
[Android önizleme](https://docs.codemagic.io/yaml-distributing/app-preview/),
[YAML şeması](https://codemagic.io/codemagic-schema.json).

## Güncel doğrulama — 17 Eylül 2026

- `master`, `cdc8833`: `flutter analyze --no-pub` temiz;
  `flutter test --no-pub --reporter expanded` ile **510 test geçti**.
- Android Studio bağlantı parametresi yerel run configuration dosyasına eklendi.
- Supabase yönetim sorgusu **INACTIVE** döndürdü. Canlı auth testleri için
  backend erişiminin yeniden sağlanması gerekiyor; bu işlem yapılmadı.
- Graphify `0.9.33` mevcut; `graphifyy[sql]==0.9.33` ek desteği kuruldu.
  Migration sembolleri grafikten sorgulanabiliyor.
- İnceleme, önerilen düzeltme sırası ve silinmeden listelenen gereksiz dosya
  adayları: [proje-incelemesi.md](proje-incelemesi.md).

Graphify komutu yeni terminalde bulunamazsa bu bilgisayardaki tam yolu:

```powershell
& 'C:\Users\can\AppData\Local\Python\pythoncore-3.14-64\Scripts\graphify.exe' query 'CityScreen MapSurfaceSpec' --budget 1200
```

Grafik değişiklik sonrasında depo kökünde `graphify update .` ile güncellenir.
Mevcut grafik ve bilgi notları temizlik sırasında korunur.
