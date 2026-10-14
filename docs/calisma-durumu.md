# Çalışma durumu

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
