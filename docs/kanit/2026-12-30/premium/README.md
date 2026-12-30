# CityMate Premium

**Ayarlar → Abonelik ve ödeme** ekranında hesabının Premium durumunu görürsün.
Başlangıç ve bitiş tarihleri telefonun saat diliminde gösterilir. Bitiş tarihi
erişimin ne zamana kadar geçerli olduğunu belirtir. Mağazanın bir sonraki
ödeme tarihi hakkında bilgi vermez.

| Ücretsiz plan | Planlanmış başlangıç |
| --- | --- |
| [![Ücretsiz hesap](acik-01-ucretsiz.png)](acik-01-ucretsiz.png) | [![Başlangıç ve bitiş](acik-02-planli.png)](acik-02-planli.png) |

| Aktif erişim | Koyu tema |
| --- | --- |
| [![Aktif hesap](acik-05-aktif.png)](acik-05-aktif.png) | [![Aktif hesabın koyu görünümü](koyu-05-aktif.png)](koyu-05-aktif.png) |

| Süresi dolan erişim | Geri alınan erişim |
| --- | --- |
| [![Geçerlilik sona ermiş](acik-03-bitti.png)](acik-03-bitti.png) | [![Erişim geri alınmış](acik-04-geri-alindi.png)](acik-04-geri-alindi.png) |

## Fiyat ve menü takibi

Premium erişimin aktifse kartın altındaki **Fiyat ve menü takibi** satırı
doğrudan bildirim tercihlerine gider. Erişim başladığında hiçbir kanal
kendiliğinden açılmaz. Tercihler hesapta saklanır. Her gönderim kararı
için geçerli erişim ayrıca kontrol edilir.

| Tercih kaydedildi | Yeni oturumda kayıtlı seçim |
| --- | --- |
| [![Anlık bildirim açık](acik-06-takip.png)](acik-06-takip.png) | [![Koyu temada yeniden giriş](koyu-06-takip.png)](koyu-06-takip.png) |

## Doğrulama kapsamı

Flutter ekranı, 390 × 844 mantıksal piksel ve Türkiye saat dilimiyle yerel
Supabase’e bağlandı. Ekranlardaki tarihler geçici test hesaplarına ait.
Beş durumda da indirilen JSON dosyasındaki üyelik ve bildirim alanları
denetlendi. Dosya seçici testte taklit edildi. Geçici dosyalar yerel diske yazıldı. Fiyat takibinde anlık bildirim
seçildi. Çıkıştan sonra aynı hesapta seçim korundu. İkinci hesap ücretsiz
kaldı. Erişim geri alındığında sunucu gönderime izin vermedi.

Üyelik okunamazsa **Tekrar dene** görünür. Fiyat takibi ekranı açıkken süre değişimi,
uygulamaya dönüş, geciken yanıt, kayıt onayı, iki adımlı doğrulama, dar
ekran ve büyük yazı ayrıca sınandı.

Mağaza işlemi, fiziksel cihaz testi veya gerçek uzaktan bildirim gönderimi
yapılmadı. Üretimde kullanım için [veritabanı göçü](../../../supabase-kurulum.md#3j-premium-erişimi)
gereklidir. [Satın alımları geri yükleme](../geri-yukleme/README.md) sonraki adımda yerel olarak sınandı.
Yeni satış ve gerçek mağaza denemeleri henüz yapılmadı.

### Tasarım ve testler

Kartta [açık Premium tanıtımı](../../2026-12-14/premium-acik.webp),
[koyu Premium tanıtımı](../../2026-12-14/premium-koyu.webp) ve
[bildirimlerin grup düzeni](../bildirimler/acik-04-tercihler.png) temel alındı.

[Ekran testi](../../../../app/test/features/settings/premium_section_test.dart) · [Durum ve oturum](../../../../app/test/features/premium/premium_access_test.dart) · [Sunucu testi](../../../../tools/cloud/check_premium_status.py) · [Veri aktarımı](../verilerimi-indir/README.md)
