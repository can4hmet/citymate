# Çalışma durumu

## 14 Aralık 2026 · Ortam yayımlandı, yeni görevde doğrulama bekliyor

CityMate için yeni bir yapılandırma sürümü yayımlandı. Kurulum sohbetinin kaynak sürümü son yayımlanan sürümden farklı. Eski oturumda dört alan adı HTTP 403 verdi ve Codemagic anahtarı sürece aktarılmadı. Bu sonuç yeni sürümde anahtarın geçerliliğini göstermez.

**Sıradaki iş** — Yeni bir Codex Cloud sohbetinde `citymate` ortamını seç. Önce çalışan sürümü yayımlanan sürümle karşılaştır. Ayarları yeniden girmeden dört alan adını ve HTTP gizli anahtarının hazır olduğunu kontrol et. Anahtar değerini göstermeden yalnızca Codemagic uygulama listesinden CityMate erişimini doğrula. Flutter sürüm manifestini ve kurulu araçları denetle. Sonra aşağıdaki kurulum kontrollerine devam et. Yeni özellik, ücretli işlem, derleme başlatma veya üretim değişikliği yok.

## 14 Aralık 2026 · Bulut ortamı ve teknik devir

**Yayın öncesi not** — Ortam taslağının çalışan makineye uygulanıp uygulanmadığını kontrol et. Resmî Flutter arşivi ve Codemagic erişimini tekrar dene. Ücret ve yetki doğrulanmadan derleme veya Quick Launch başlatma. Yeni özellik çalışmasına geçme. [Çalışma sistemi ve yaklaşık bir yıllık plan](teknik-plan.md) bu oturumda oluşturuldu.

Ana dal `a622cc090a5ceebf7d09d9ec3aacd3f314fa820f`. Flutter analizi ve tam test paketi #3 başında (`59cf735`) çalıştı. Ana dal ile üç PR'ın `app/` Git ağacı aynı (`51132e8be911e5370fbbb4dd5d703b6d97001558`). Etkileşim kontrolü ana dal tabanlı `docs/engineering-handover` üzerinde yapıldı. Bu devir yalnız dokümantasyon ve test görüntüleri içerir.

### Doğrulama

| Alan | Gözlenen sonuç |
|---|---|
| Araçlar | Linux x86_64, Java 21, Flutter 3.38.4 (`66dd93f9a27f`), Dart 3.10.3, DevTools 2.51.1. Flutter kaynağı GitHub etiketiyle eşleşti. Sabit sürüm nedeniyle doctor kanal/upstream uyarısı veriyor. |
| Flutter | `flutter pub get --enforce-lockfile` geçti. Kilit dosyası değişmedi. `flutter analyze --no-pub` temiz. `flutter test --no-pub --concurrency=3 --reporter expanded` 526 geçti, 0 hata, 0 atlama. |
| Harita araçları | 11 stil testi ve 81 ili denetleyen 1 sınır testi geçti. İzole Python ortamında Shapely 2.2.0, TopoJSON 2.2. |
| Ajan ve beceriler | Altı TOML ile yönlendirme becerisi geçici dizinde yeniden üretildi ve kaynaklarla eşleşti. 39 Codex ve 33 Claude beceri dosyası envantere alındı. Bu dokümantasyon işinde altı ajan ayrı görevlerde çalıştırılmadı. `CLAUDE.md` ve ürün gereksinimleri aynı. |
| Graphify | İzole 0.9.130, yerel AST ve `CityScreen MapSurfaceSpec` sorgusu geçti. Desteklenmeyen dosya türleri ve `tools/android/verify_sdk.gradle` ayrıştırma uyarısı var. İlgili satırları kaynaktan doğrula. |
| Supabase | CLI 3.6.0 ve yalnız yerel Docker. PostgreSQL 17.12, Auth, REST, Kong, Mailpit. Üç migration uygulandı. Şema denetimi temiz. İki ayrı test hesabı oluşturuldu, her hesap yalnız kendi profilini ve dört rıza satırını okudu. İki hesap da kendi silme RPC'siyle silindi. Son kullanıcı, profil ve rıza sayıları sıfır. Bu deneme tüm yetki kurallarını, e-posta doğrulamasını veya uzak projeyi kapsamaz. |
| Codemagic | CLI 0.73.2 çalıştı. YAML ve Bash kontrolleri geçti. API ile şema adresleri ağda HTTP 403 aldı. Hesap, son derleme, artifact ve Quick Launch doğrulanmadı. |

### Etkileşimli ekran kontrolü

Gerçek `CityMateApp`, Türkçe yerelleştirme, depodaki fontlar, yönlendirici ve yerel Supabase istemcisi kullanıldı. Tercihler test belleğinde. Koordinatlar 390 × 844 mantıksal piksel. Dört tanıtım sayfası kaydırıldı, başlama düğmesine basıldı, koyu tema seçildi ve bildirim hazırlığına geçildi. İlk sürümde test aracının kapanışı takıldı. İstemci ve abonelik yaşam döngüsünü gerçek asenkron bağlama alıp tekrar çalıştırınca ek kontrol geçti. Dört kare iki çalıştırmada bayt düzeyinde aynıydı.

| Tanıtım | Tema seçimi | Koyu tema | Bildirim hazırlığı |
|---|---|---|---|
| [Ekran](kanit/2026-12-14/tanitim.png) | [Ekran](kanit/2026-12-14/tema-acik.png) | [Ekran](kanit/2026-12-14/tema-koyu.png) | [Ekran](kanit/2026-12-14/bildirim.png) |

Bu Flutter widget oturumunda işletim sistemi izinleri, güvenli depolama, uygulama içi canlı giriş, yerel MapLibre yüzeyi ve cihaz performansı doğrulanmadı. Android SDK ve KVM yok. iOS için macOS gerekir. Web ve Linux hedefleri depoda tanımlı değil. Önceki Mersin/Tarsus bulgusu açık.

### Yeniden çalıştırma

1. Her yeni kabukta `cd /workspace/citymate && source /workspace/cm-tools/activate`. Klasör yoksa kayıtlı ortam kurulum betiğini çalıştır. Bulut taslağında kurulum ve başlangıç yönergeleri mevcut. Yeni yayımlanmış bir görevden geri yükleme henüz denenmedi.
2. `/workspace/cm-tools/start-local.sh` izole `/workspace/cm-local` kopyasında Supabase'i başlatır ve iki geçici hesapla yerel kontrol yapar. Uygulama migration'larıyla kopya farklıysa durur. Gizli değer içerebilen CLI durum çıktısını paylaşma. Yerel veri dışında işlem yapma.
3. `cd /workspace/citymate/app && city-inspect --check` 15 kare üretip metinleri denetler. Elle inceleme için `city-inspect` çalıştır. İkinci kabukta `cd /workspace/cm-tools/view` ardından en yeni `frame-N.png` dosyasına bak. İlk geçişi tamamlamak için `printf '%s\n' wait >send && mv send next` kullan. Aynı yolla `'drag 355 420 -335 0'`, `'tap 199 798'` veya `stop` gönder. Her komuttan sonra yeni kareyi bekle. Görüntüler iki kat ölçekte. Kişisel veriyle kayıt yapma.
4. Resmî arşiv alan adı engelliyken test SDK'sı için Flutter GitHub etiketi ve Cirrus Labs'ın GHCR Linux amd64 imajındaki test önbelleği kullanıldı. OCI manifest özeti `sha256:987f5af471faccea4d8340a3ea01a7f0c8a44824452702e1997575c54d85e59c`, katman özeti `sha256:9cbe18f5667c067a537b3caa804fcddd85d24882b1134ba5d4ccd7d7e713db8e`. İkinci SDK dizininde SHA-256 ve paket kurulumu tekrar geçti. Resmî arşivle birebir karşılaştırma yapılmadı. Bu yolun kapsamı Linux analizi ve widget testleri.

### Pull request incelemesi

Üçü de bu incelemede açık taslak. GitHub başlık SHA'ları Git referanslarıyla eşleşti. Her birinde check-run ve commit status sayısı sıfırdı. Birleştirme yapılmadı.

- [#1](https://github.com/can4hmet/citymate/pull/1) · `b03bebf` · Dört iOS iş akışında paket kilidi zorlanıyor. Var olan analiz, test ve derleme adımlarında `--no-pub` var. Üç Android tanımı aynı, otomatik tetikleyici yok. Önizleme ve TestFlight kendi başına tam test paketi çalıştırmıyor. Aynı SHA için test kanıtı ve macOS derlemesi bekleniyor.
- [#2](https://github.com/can4hmet/citymate/pull/2) · `0fdcec0` · Önceki AGENTS metni korunmuş. Kalite kuralları uygun. Ortam erişimiyle ilgili ilk gözlemleri bu kayıtla güncelle. Yayımlama sırasını #3 ile tutarlı hale getir. Önce doğrula, sonra ürün sahibine sun.
- [#3](https://github.com/can4hmet/citymate/pull/3) · `59cf735` · `bash -n`, eksik checkout ve yarım SDK dizini hata kontrolleri geçti. Resmî manifest isteği HTTP 403 aldığı için bu betiğin uçtan uca kabulü açık. Mevcut önbellekte ayrıca Dart sürümünü ve SDK kaynağını denetle. Linux masaüstü önbelleği ile başsız test ihtiyaçlarını ayrı değerlendir.

Ücretli işlem, üretim değişikliği, otomatik derleme, ana dala gönderim veya yayın yapılmadı.

## Önceki devir

14 Ekim 2026. Önce `git status --short` ve son commit'leri kontrol et;
bu dosya bir devir notudur, test kanıtı değildir.

## Son iş — Android Codemagic APK akışları (Codex)

- Kullanıcı mevcut iOS YAML akışlarının Android APK karşılıklarını istedi.
  `android-apk`, `android-onboarding-test`, `android-preview` eklendi.
  Dört iOS akışı aynı kaldı; yedi akışın tamamı elle başlatılıyor.
- Ortak ortam: Flutter 3.38.4, Java 21, mevcut `supabase` grubu. SDK 37.0
  kurulumu var; SDK 37 modülleri Gradle'da açıkça 37.0 hedefini seçiyor.
  Paket kilidi korunur; normal/onboarding akışları analiz ve test çalıştırır.
- Öz denetim: Codemagic'in canlı JSON şeması, YAML mirası, tüm yeni Bash
  adımlarının sözdizimi ve eski iOS tanımlarının birebir eşitliği doğrulandı.
  İlk SDK kontrolü yalnız dosya varlığını deniyordu; kullanıcı CI'da
  `Failed to find target with hash string 'android-37'` hatası aldı.
  Dizin bağlantısı kaldırıldı; `compileSdkMinor = 0` uygulama ve eklentilere
  ortak uygulanıyor. Üç Android akışında gerçek AGP hedefi/boot classpath
  kontrolü (`tools/android/verify_sdk.gradle`) var. SDK Manager ve Flutter
  aynı SDK kökünü kullanıyor.
- Düzeltme doğrulaması: AGP kontrolü `:app` ve `:flutter_secure_storage`
  için `android-37.0` ve gerçek `android.jar` yolunu doğruladı.
  `flutter build apk --release --no-pub` + `ALWAYS_ONBOARDING=true` ile
  onboarding APK'sı yerelde başarıyla derlendi (89,5 MB). YAML şeması,
  üç Android akışının SDK kontrolü ve Bash sözdizimi geçti; iOS akışları aynı.
  Bu sonuç Codemagic makinesinde yeni bir derleme yapıldığı anlamına gelmez.
- Kullanıcının yeni logu: `Verify Gradle SDK targets` adımında
  `./gradlew: Permission denied`. `app/android/gradlew` Git izni `100644` idi.
  Yeni SDK kontrolü
  wrapper'ı Flutter build'den önce doğrudan çağırdığından temiz macOS/Linux
  checkout'unda çalıştırma izni gerekir. Git izni `100755` yapıldı; dosyanın
  içeriği değişmedi. İzin kontrolü önce başarısız, düzeltme sonrası başarılı;
  Bash sözdizimi de doğrulandı. Güncel commit ile yeni Codemagic derlemesi
  bekleniyor; bulutta başarılı APK henüz doğrulanmadı.
- Yerelde `flutter build apk --release --no-pub` ve `--debug --no-pub`,
  mevcut git dışı dart-define dosyasıyla başarılı: release 89,5 MB, debug
  yaklaşık 220 MB. Release derlemesinde CupertinoIcons fontu ve eski Android
  API kullanımı uyarıları var; derlemeyi durdurmadı. Onboarding varyantı ve
  geçici macOS SDK kurulumu bulutta ayrıca çalıştırılmadı.
- İmza mevcut debug anahtarı; bunlar test APK'ları, Play Store yayını değil.
  Keystore, backend ve cihaz kurulumları değiştirilmedi.
  Codemagic bulut derlemesi yapılmadı. Ayrıntılar `docs/gelistirme-ortami.md`.
- Sırada: Codemagic'te YAML'ı yeniden tara, istenen Android akışını elle
  çalıştır, APK'yı gerçek cihazda dene.
  Aşağıdaki harita/veri işleri önceki oturumdan devam ediyor.

## Önceki tamamlanan iş (18 Eylül 2026, Claude)

- `ae2f3ac`: 81 ilin ayrı ayrıntılı sınırları (A4).
- `48f7068`: kamera zoom sınırları (B1) + zoom kademeli stil ayarları (B2:
  mahalle/semt etiketleri artık sokak seviyesinde kaybolmuyor, bina belirmesi
  rampalı, z11 anayol geçişi çapraz-soluklu, uzun Türkçe adlarda etiket
  boşluğu, `boundary_state` şehir ekranında filtrelendi).
- `4c8e56e`: ajan pipeline'ı geri getirildi (Codex tek-ajana geçmişti),
  maliyet/risk kademeli inceleme kuralı eklendi, her ajan graphify-first
  yönelmeye zorlandı (planner/ui-agent'a Bash eklendi ki çağırabilsinler).
- `9180fd4`: Ponytail skill'i `.agents/skills/` altına kuruldu (altı dosya).
- `3b6acee`: ajan tanımları projeye özel bilgiyle donatıldı, yeni **data-agent**
  eklendi, Codex kopyaları artık üretiliyor.

## Ajan/araç düzeni — değişti, okumadan dokunma

**Altı ajan var**, dördü ana zincir (planner → ui-agent → builder → reviewer),
ikisi dışarıda: **supabase-agent** (şema, RLS, migration) ve yeni **data-agent**
(işletme/ulaşım verisi kaynak bulma, lisans kapısı, temizleme, `tools/` altındaki
Python hatları ve `docs/veri-kaynaklari.md` köken defteri). İşletme verisi işi
başladığında builder'a değil data-agent'a gider.

**`.codex/agents/*.toml` artık üretilen dosyalardır** — elle düzenleme.
Kaynak `.claude/agents/*.md`; düzenledikten sonra
`python tools/agents/sync_codex_agents.py` çalıştır. Aynı script
`dispatching-citymate-agents` skill'inin `.agents/` kopyasını da üretir.
(Sebep: ikisi bir kere zaten birbirinden ayrı düşmüştü.)

**İnceleme derinliği risk ile ölçeklenir**, alışkanlıkla değil — üç kademe
`dispatching-citymate-agents/SKILL.md` içinde: doküman/tek dosya mekanik iş =
kendi diff'ini oku, dispatch yok; gerçek özellik/UI = normal inceleme; üreteç
script'i, varlık hattı, RLS/auth/ödeme = bağımsız yeniden doğrulama. Aşağı
yuvarlama, yukarı yuvarla — ama her şeyi en üst kademede inceletme, bu oturumda
iki aracın da kotasını bitiren alışkanlık tam olarak buydu.

**`docs/kod-haritasi.md` içinde iki yeni bölüm var ve kod yazmadan önce
okunmalıdır:** "Tekrar eden tuzaklar" (hepsi bu depoda gerçekten çıkmış hata:
`build()` içinde `CurvedAnimation`, tek controller'ı paylaşan iki widget, drag
callback'e bağlanmış fling iptali, yazı ölçeğini yutan `FittedBox`,
`autoDispose`'suz family provider, `pumpAndSettle`'ı asan Riverpod retry) ve
"Test konvansiyonları" (gerçek `MapLibreMap` pump edilmez, `FakeMapSurface` /
`geo_fixtures` / `AmbientMotion.debugStill` nasıl kullanılır).

## Açık iş — sonraki tur bundan başlasın

**Etiket/ilk-kadraj bug'ı (Codex'in önceki notundan, henüz doğrulanmadı/düzeltilmedi):**
İlk kadrajda sağdaki Tarsus etiketi il maskesinde kesiliyor; harita üzerinde
Mersin adı görünmüyor. §2'nin "yalnızca şehir ismi + kademeli detay" hedefi
bu haliyle tamamlanmamış. Önce gerçek cihaz/emülatörde tekrar doğrula (B1/B2
commit'i bu bug'dan önce mi sonra mı çekildi belli değil), sonra kök nedeni
bul — muhtemelen `city_mask.dart`'ın maske/kenar katmanlarının kesişimi veya
`place_city_large`/`place_town` filtre mantığı.

**B3 (planın son fazı, hiç başlanmadı):** düşük donanımlı cihazda (Pixel 9,
profil modu) zoom taraması, bina katmanının z12'de açılırken kare düşürüp
düşürmediği, çevrimdışı davranışın (glyph sunucusu ağdan — §4'ün "hiçbir yazı
ağdan inmez" sözü şehir ekranında hâlâ kırık, bilinen ve kayıtlı) yazıya
dökülmesi.

**İşletme verisi (ayrı, büyük iş, hiç başlanmadı):** Foursquare Open Source
Places önerildi (ücretsiz, Apache 2.0 — Google Places ToS kalıcı depolamayı
yasaklıyor, bu yüzden elendi), konum doğruluğu + çalışma saatleri öncelik,
Mersin'den başlayıp tek tek genişleme. Bkz. `docs/harita-devralma.md`.

## Bilinen riskler

- `app/assets/map/openfreemap_base.json` **üretilen** dosya — asla elle
  düzenlenmez, `tools/map/pin_basemap_style.py` yeniden çalıştırılarak
  üretilir (canlı OpenFreeMap donor'unu çeker; donor kayması varsa
  beklenmeyen katman farkları çıkabilir, ayrı bir iş olarak ele alınmalı).
- Bu repo hem Claude hem Codex tarafından aynı anda düzenlenebiliyor —
  commit atmadan önce `git status`/`git diff` ile üstüne yazmadığından emin ol.

Kaynaklar: [Ponytail](https://github.com/DietrichGebert/ponytail),
[Codex yapılandırması](https://developers.openai.com/codex/config-reference/),
[AGENTS.md yüklemesi](https://developers.openai.com/codex/guides/agents-md/).
