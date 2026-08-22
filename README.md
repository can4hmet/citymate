# CityMate

Navigasyon değil, bilgi: seçtiğiniz şehirdeki işletmeleri ve ulaşım ağını tek haritada keşfedin.

Tam ürün spesifikasyonu için [CLAUDE.md](CLAUDE.md) dosyasına bakın.

## Monorepo Yapısı

```
app/          Flutter uygulaması (iOS + Android)
supabase/     Backend — Postgres şeması, RLS politikaları ve tetikleyiciler
docs/         Tasarım kararlarının kaydı
```

## Geliştirme Durumu

Spec §1.14 ("Aşamalı Uygulama") sırasıyla ilerliyor. Tamamlananlar:

1. **Proje iskeleti + tasarım sistemi** — palet, tipografi, bileşen vitrini.
2. **Kimlik doğrulama akışı** — kayıt, e-posta doğrulama, giriş, şifremi
   unuttum, oturum yönetimi, hesap ekranı; sunucu tarafında `profiles` +
   eklemeli rıza defteri ve RLS.
3. **İlk açılış akışı** — dört tanıtım slaydı, tema seçimi, bildirim ve
   konum ön izni, paywall, hesap seçimi.

Sırada: şehir seçimi ve tek şehir haritası.

## Çalıştırma

Uygulama Supabase bağlantı bilgilerini derleme zamanında okur, koda gömmez
(§1.8). İlk kurulumda bir kez:

```bash
cp .env.example .env      # SUPABASE_URL ve SUPABASE_PUBLISHABLE_KEY doldurun
tools/make_dart_define.sh # .env'den dart_define.json üretir
```

Sonra her çalıştırmada:

```bash
cd app
flutter pub get
flutter run --dart-define-from-file=../dart_define.json
```

`--dart-define-from-file` olmadan uygulama açılışta bilerek durur:
`SUPABASE_URL ve SUPABASE_PUBLISHABLE_KEY tanımlı değil`. Sessizce yanlış
bir sunucuya bağlanmaktansa açıkça durmak tercih edildi.

`.env` ve `dart_define.json` ikisi de git dışıdır.

## Test

```bash
cd app
flutter analyze
flutter test
```

## Backend

Şema, politikalar ve migration'ların nasıl uygulanacağı için
[supabase/README.md](supabase/README.md).
