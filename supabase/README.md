# Supabase Backend

Reserved for increment 2 (kimlik doğrulama akışı). Bu klasör şu an bilinçli olarak boş bırakılmıştır — `supabase init` gerçek Supabase CLI kurulduğunda çalıştırılıp `config.toml` ve `migrations/` buradan üretilecektir. CLI'nin üreteceği yapıyı şimdiden elle taklit etmek, CLI sürümüyle uyuşmayan ve yanıltıcı sahte bir iskelet bırakma riski taşır.

## Planlanan içerik (increment 2+)

- `config.toml` — proje yapılandırması
- `migrations/` — şema değişiklikleri (kullanıcılar, işletmeler, yorumlar, randevular, RLS politikaları)
- Edge Functions (gerekirse) — sunucu tarafı özel iş mantığı

## Bağlantı

Flutter uygulaması `app/lib/core/config/env_config.dart` üzerinden kök dizindeki `.env` dosyasındaki `SUPABASE_URL` / `SUPABASE_ANON_KEY` değerlerini okuyacak (bkz. `.env.example`).
