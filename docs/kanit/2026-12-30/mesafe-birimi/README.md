# Mesafe birimi

**Ayarlar → Konum ve harita → Mesafe birimi** içinden Kilometre veya Mil
seç. Şehir haritasının sol altındaki çizgi, haritanın merkezindeki yaklaşık
uzunluğu gösterir. Yakınlaştırdıkça çizginin değeri değişir. Kısa mesafeler
metre (m) veya fit (ft) olarak görünür. Telefonun konum izni gerekmez.

## Seçim ve sonuç

| Kilometre · Açık tema | Mil · Koyu tema |
| --- | --- |
| [![Konum ve harita sayfasında Kilometre seçili](acik-km-ayar.png)](acik-km-ayar.png) | [![Konum ve harita sayfasında Mil seçili](koyu-mi-ayar.png)](koyu-mi-ayar.png) |
| [![Mersin il görünümünde 50 km](acik-km-harita.png)](acik-km-harita.png) | [![Mersin il görünümünde 20 mi](koyu-mi-harita.png)](koyu-mi-harita.png) |
| [![Mersin kıyısına yaklaşınca 5 km](acik-km-yakin.png)](acik-km-yakin.png) | [![Mersin kıyısına yaklaşınca 2 mi](koyu-mi-yakin.png)](koyu-mi-yakin.png) |

Her iki temada iki birim de kullanılabilir. Aynı kadrajda çizgilerin
uzunlukları farklıdır. Her biri kendi biriminde okunaklı bir sayıya karşılık
gelir. Ölçeğin üzerinden haritayı kaydırabilirsin.

## Büyük yazı

[320 × 640 ekranda %216 metin ölçeğiyle Mil seçimi](dar-mi-secim.png)

## Nasıl doğrulandı?

Flutter test ortamında uygulamanın kendi yazı tipleriyle ayarlar ve şehir
ekranı açıldı. Şehir ekranında mobil platform görünümü yerine Linux
MapLibre Native 6.4.1 ile aynı kamera ve ekran boyutunda yerelde çizilen
Mersin görüntüsü kullanıldı. Harita üzerindeki düğmeler ve ölçek Flutter
bileşenleridir. Yakınlaştırılan kadrajın merkez koordinatları 36,83° K ve
34,53° D, yakınlaştırma düzeyi 9,75. Çevrimiçi yollar ve etiketler bu
görüntülerde yok. [Uydu kaynağı ve atıf](../../../veri-kaynaklari.md#uydu-görünümü--copernicus-sentinel-2).

Yedi farklı ölçümde iki nokta arasındaki yatay açıklık MapLibre çizimi
üzerinde ölçüldü. Flutter testlerindeki uzunluklarla fark en çok 0,05
mantıksal piksel oldu. Kamera konumu, yakınlaştırma, birim değişimi,
görünüm değişimi, hastane listesi ve hata halinde yeniden deneme
kontrol edildi. Android ve iOS cihazlarında canlı harita, ekran okuyucu
ve hareket performansı ayrıca doğrulanmalı.
