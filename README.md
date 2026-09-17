# CityMate

Navigasyon değil, bilgi: seçtiğiniz şehirdeki işletmeleri ve ulaşım ağını tek haritada keşfedin.

Tam ürün spesifikasyonu ve Codex çalışma kuralları için [AGENTS.md](AGENTS.md)
dosyasına bakın. [CLAUDE.md](CLAUDE.md) önceki çalışma bağlamını korur.

## Monorepo Yapısı

```
app/          Flutter uygulaması (iOS + Android)
supabase/     Backend — Postgres şeması, RLS politikaları ve tetikleyiciler
docs/         Tasarım kararlarının kaydı
```

## Geliştirme Durumu

Spec §1.14 ("Aşamalı Uygulama") sırasıyla ilerliyor. Mevcut kodun kapsadığı alanlar:

1. **Proje iskeleti + tasarım sistemi** — palet, tipografi, bileşen vitrini.
2. **Kimlik doğrulama akışı** — kayıt, e-posta doğrulama, giriş, şifremi
   unuttum, oturum yönetimi, hesap ekranı; sunucu tarafında `profiles` +
   eklemeli rıza defteri ve RLS.
3. **İlk açılış akışı** — dört tanıtım slaydı, tema seçimi, bildirim ve
   konum ön izni, paywall, hesap seçimi.
4. **Şehir seçimi ve harita** — 81 ilin sınır verileri, şehir seçimi ve
   MapLibre tabanlı harita çalışmaları.

Bu liste yayın onayı değildir; her özelliğin tamamlanması AGENTS.md §1.6'daki
kontrollerle doğrulanır. Yeni işe başlamadan ilgili kod, test ve tasarım
notları birlikte okunmalıdır.

17 Eylül 2026 devralma belgeleri:
[Kod haritası](docs/kod-haritasi.md) ·
[İnceleme, eksikler ve temizlik adayları](docs/proje-incelemesi.md).

## Çalıştırma

Uygulama Supabase URL'sini ve halka açık istemci anahtarını derleme zamanında
alır; bu değerler uygulama çıktısında bulunur, sır saklama yöntemi değildir.
Yönetici anahtarı istemciye eklenmez (§1.8). Ayrıntılı Windows ve Codex kurulumu:
[Geliştirme ortamı](docs/gelistirme-ortami.md).

Windows PowerShell'de, depo kökünden:

```powershell
# Yalnızca .env yoksa oluşturun; mevcut ayarların üzerine yazmayın.
if (!(Test-Path .env)) { Copy-Item .env.example .env }
# .env içindeki SUPABASE_URL ve SUPABASE_PUBLISHABLE_KEY alanlarını doldurun.
powershell -NoProfile -ExecutionPolicy Bypass -File tools/make_dart_define.ps1
```

macOS/Linux'ta, yalnızca ilk kurulumda:

```bash
cp .env.example .env      # SUPABASE_URL ve SUPABASE_PUBLISHABLE_KEY doldurun
tools/make_dart_define.sh # .env'den dart_define.json üretir
```

Sonra her çalıştırmada:

```bash
cd app
flutter pub get --enforce-lockfile
flutter run --dart-define-from-file=../dart_define.json
```

`--dart-define-from-file` olmadan uygulama açılışta bilerek durur:
`SUPABASE_URL ve SUPABASE_PUBLISHABLE_KEY tanımlı değil`. Sessizce yanlış
bir sunucuya bağlanmaktansa açıkça durmak tercih edildi.

`.env` ve `dart_define.json` ikisi de git dışıdır.

VS Code'da depo kökünü açın, bir Android cihazı/emülatörü seçin ve
**CityMate (debug)** ile F5'e basın. `Terminal → Run Task` altında ortam
dosyası, bağımlılık, analiz, test ve Android derleme görevleri bulunur.

Android Studio'da `app/` klasörünü açın; Flutter run configuration içindeki
**Additional run args** alanı `--dart-define-from-file=../dart_define.json`
olmalı. iPhone testinde GitHub'a gönderilen commit için Codemagic'te
**ios-unsigned** akışını elle başlatıp IPA'yı Sideloadly/AltStore ile yükleyin.
Ayrıntılar [geliştirme rehberinde](docs/gelistirme-ortami.md).

## Test

```bash
cd app
flutter analyze
flutter test
```

## Backend

Şema, politikalar ve migration'ların nasıl uygulanacağı için
[supabase/README.md](supabase/README.md).
