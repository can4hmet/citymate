# Sokak ve Uydu

**Ayarlar → Görünüm → Varsayılan harita görünümü** bölümünde seçtiğin
görünüm bu telefonda kaydedilir. İlk açılışta Sokak seçilidir. Şehir
haritasının sağ üstündeki düğme, dokunduğunda açılacak görünümü gösterir.
Bu geçiş yalnızca açık haritayı etkiler.

## Görünüm ayarları

| Açık | Koyu |
| --- | --- |
| [![Görünüm ayarları, açık](acik-01-gorunum.png)](acik-01-gorunum.png) | [![Görünüm ayarları, koyu](koyu-01-gorunum.png)](koyu-01-gorunum.png) |

## Mersin · Uydu görüntüsü ve il sınırı

Bu iki önizlemede uydu katmanını ve il sınırını görebilirsin. Test
ortamında canlı OpenFreeMap bağlantısı engellendiği için yol ve yer
adları bu görsellerde yok. Uygulama, bağlantı kontrolü başarısız olursa
Sokak görünümüne döner. Kayıtlı tercih korunur.

| Açık | Koyu |
| --- | --- |
| [![Mersin uydu katmanı, açık](acik-02-uydu.png)](acik-02-uydu.png) | [![Mersin uydu katmanı, koyu](koyu-02-uydu.png)](koyu-02-uydu.png) |

**Contains modified Copernicus Sentinel data (2025)**

[81 ilin görüntüleri](../../../veri-kaynaklari.md#uydu-görünümü--copernicus-sentinel-2)
Temmuz ve Ağustos 2025’te çekildi. İl ve çevresini görmek için uygun.
Yakın planda bina ayrıntısı sınırlı. Yollar ve adlar internet bağlantısı
gerektirir.

## Nasıl kontrol edildi?

- Flutter testinde 390 × 844 mantıksal piksel, iki kat çıktı çözünürlüğü,
  uygulama yazı tipleri ve azaltılmış hareket kullanıldı. Görünüm
  sayfasından Uydu seçilip Mersin açıldı.
- Şehir önizlemelerinde Flutter arayüzünün harita alanına Linux üzerinde
  MapLibre Native 6.4.1 ile üretilmiş görüntü yerleştirildi. Paketlenmiş
  JPEG, uygulamanın gerçek başlangıç kamerası, dört köşe koordinatı,
  ayrıntılı il maskesi ve kenar çizgisi kullanıldı. Canlı vektör kaynağı
  bu çizimden çıkarıldı. Android veya iOS cihaz görüntüsü alınmadı.
- Vektörlü iki tam stil, uydu katmanıyla birlikte 43’er katman üzerinden
  doğrulandı. Ayrı bir yerel denemede Türkçe mahalle ve sokak adları içeren
  test karosu aynı sembol kurallarıyla iki temada çizildi. Örnek adlar
  uygulama verilerine ve bu önizlemelere eklenmedi.
- [Tercih, etiket ve görüntü testleri](../../../../app/test/features/map/satellite_test.dart) ·
  [Şehir geçişleri ve hata durumları](../../../../app/test/features/city/satellite_view_test.dart) ·
  [Ayarlar ve kayıt hatası](../../../../app/test/features/settings/settings_navigation_test.dart)
