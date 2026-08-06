# Palet türetme

`app/lib/design_system/tokens/app_colors.dart` içindeki hex değerleri elle
seçilmedi; OKLCH'de belirlenen parametrelerden hesaplandı. `oklch.py` o
dönüşümü içerir, böylece palet yeniden üretilebilir ve denetlenebilir.

## Neden OKLCH

OKLCH algısal olarak tekdüzedir: aynı sayısal adım, hangi ton olursa olsun
aynı görsel adım gibi görünür. Bu, "hiçbir kategori diğerinden fazla
bağırmasın" kuralını gözle değil ölçüyle uygulanabilir kılar.

## Sistemin üç kuralı

1. **Yükseklik role göre.** Marka en yüksek doygunlukta (C 0.145–0.165),
   kategori pinleri bir kademe altında (C 0.115), ulaşım hatları en sakin
   (C 0.095) — çünkü bir hat, bir pinden çok daha geniş alan kaplar.
2. **Aile içinde eşit ağırlık.** Her kategori tek bir açıklık ve tek bir
   doygunluk paylaşır, yalnızca ton değişir.
3. **Ton aralığı.** Aile içinde en az 40°, marka tonlarından en az ~29°.

## Ölçülen sonuç

| | Eski (spec) | Yeni |
|---|---|---|
| Kategori parlaklık yayılımı | 3.06x | 1.12x |
| Eczane ↔ marka kırmızısı | 11° | 38° |
| Restoran ↔ premium altın | 1.1° | 30° |
| Kategori min. kontrast (koyu) | — | 6.53:1 |
| Kategori min. kontrast (açık) | — | 3.56:1 |

## Çalıştırma

```bash
python tools/palette/oklch.py
```

Bu kuralların ihlali `app/test/design_system/tokens/palette_system_test.dart`
tarafından yakalanır — testler hex değerlerini değil, kuralların kendisini
doğrular.
