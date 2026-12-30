# Harita önbelleği

**Ayarlar → Veri ve depolama → Önbelleği temizle**

İnternetten gelen geçici harita dosyaları silinir. İndirilen bölgelere bağlı
kayıtlar, oturum ve tercihler korunur. Haritayı yeniden açarken internet
gerekebilir. İşlem sürerken sayfadan ayrılabilirsin.

## Depolama ve onay

| Açık tema | Koyu tema |
| --- | --- |
| [![Önbelleği temizle satırı](acik-depolama.png)](acik-depolama.png) | [![Koyu temada depolama](koyu-depolama.png)](koyu-depolama.png) |
| [![Geçici dosyalar için onay](acik-onay.png)](acik-onay.png) | [![Koyu temada onay paneli](koyu-onay.png)](koyu-onay.png) |

## Sonuç ve tekrar deneme

İşlem başarısız olursa aynı satıra dokunup tekrar deneyebilirsin.
Boşalan alanın boyutu yalnızca bu işlemden anlaşılamadığı için gösterilmez.

| Başarı | Hata |
| --- | --- |
| [![Temizlik tamamlandı](acik-basarili.png)](acik-basarili.png) | [![Tekrar deneme açıklaması](koyu-hata.png)](koyu-hata.png) |

| Tekrar deneme sonrası | 320 × 640 · %216 yazı |
| --- | --- |
| [![Koyu temada işlem tamamlandı](koyu-basarili.png)](koyu-basarili.png) | [![Büyük yazıyla onay ve vazgeçme](dar-onay.png)](dar-onay.png) |

## Doğrulama

Görüntüler CityMate uygulamasından Flutter test ortamında, uygulamanın
yazı tipleriyle alındı. Başarı ve hata yanıtları platform kanalında
canlandırıldı. Android ve iOS cihazında temizlik henüz denenmedi.

- [Satır testleri](../../../../app/test/features/settings/map_cache_row_test.dart)
  iptal, geri, çift dokunma, uzun işlem, yeniden açma ve hata sonrası denemeyi kapsar.
- [Ayarlar testi](../../../../app/test/features/settings/settings_navigation_test.dart)
  Türkçe karakter kullanmadan aramayı, doğru işlemin çağrılmasını ve
  şehir haritası tercihlerinin korunmasını denetler.
- [Android](https://github.com/maplibre/maplibre-native/blob/android-v13.5.0/platform/default/src/mbgl/storage/offline_database.cpp)
  ve [iOS](https://github.com/maplibre/maplibre-native/blob/ios-v6.28.0/platform/default/src/mbgl/storage/offline_database.cpp)
  kaynaklarındaki `clearAmbientCache` sorguları geçici SQLite verisiyle
  sınandı. Her platformda iki bölgenin ortak kayıtları dahil altı bağlı
  kayıt korundu. On geçici kayıt silindi. İkinci çağrıda veri değişmedi.

Panel için [oturum onayı](../oturumlar/acik-03-onay.png),
[sessiz saatlerin ana eylemi](../sessiz-saatler/acik-03-aralik.png)
ve [konum grubunun koyu renkleri](../konum/koyu-02-konum.png) esas alındı.
