# CityMate

Navigasyon değil, bilgi: seçtiğiniz şehirdeki işletmeleri ve ulaşım ağını tek haritada keşfedin.

Tam ürün spesifikasyonu için [CLAUDE.md](CLAUDE.md) dosyasına bakın.

## Monorepo Yapısı

```
app/          Flutter uygulaması (iOS + Android)
supabase/     Backend (Postgres + Auth + Storage + Realtime + RLS) — increment 2'de doldurulacak
```

## Geliştirme Durumu

**Artım 1 — Proje İskeleti + Tasarım Sistemi** (bkz. spec bölüm 1.14, "Aşamalı Uygulama")

Bu artım auth, harita, gerçek veri veya canlı Supabase bağlantısı içermez — sadece çalışan bir Flutter app kabuğu ve spesifikasyondaki tasarım sistemini (bölüm 10) uçtan uca kanıtlayan bir bileşen vitrini.

## Çalıştırma

```bash
cd app
flutter pub get
flutter run
```

## Test

```bash
cd app
flutter analyze
flutter test
```
