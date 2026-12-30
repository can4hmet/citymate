# Haritanın açık ve koyu görünümü

**Ayarlar → Görünüm** üzerinden Açık veya Koyu seçildiğinde harita aynı
görünüme geçer. Sistem seçildiğinde telefonun renkleri izlenir. Bu seçim
cihazda saklanır ve üyelik gerektirmez.

| Açık | Koyu |
| --- | --- |
| [![Görünüm ayarları, açık](acik-01-gorunum.png)](acik-01-gorunum.png) | [![Görünüm ayarları, koyu](koyu-01-gorunum.png)](koyu-01-gorunum.png) |
| [![İl seçimi, açık](acik-02-iller.png)](acik-02-iller.png) | [![İl seçimi, koyu](koyu-02-iller.png)](koyu-02-iller.png) |

Görüntüler Flutter test ortamında 390 × 844 mantıksal pikselde, iki kat
çözünürlükte alındı. İl seçimi uygulamanın kendi çizimini, yerel fontlarını
ve paketlenmiş il sınırlarını kullanır. Görüntülere dokunarak büyütebilirsin.

## Kontrol

- Açık, Koyu ve Sistem seçenekleri uygulama içinden seçildi. Tek kayıt
  `theme_mode` olarak kaldı. İlk açılıştaki Premium karşılaştırması ve
  Görünüm sayfası için eski seçeneğin geri gelmediğini sınayan testler var.
- [Önceki sürümle](https://github.com/can4hmet/citymate/commit/5dafc43b87cb0124a24b92075e425bed172a9b6c)
  karşılaştırıldığında açık ve koyu haritanın altı temel rengi aynı.
  İl sınırı maskesi ve kategori renkleri korunuyor.
- Mersin haritası açıkken telefonun görünümü açık → koyu → açık olarak
  değiştirildi. Flutter aynı harita yüzeyini korudu. İlk kamera konumu
  değişmedi. Her iki stilin 42 katmanı da MapLibre stil doğrulamasından geçti.

Mersin kontrolü Flutter’ın MapLibre’ye verdiği stil ve kamera ayarlarını
sınar. Telefonun harita motorunda çizim, yakınlaştırma ve kare süresi
ayrıca kontrol edilmeli.
