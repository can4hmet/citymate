# Konum tercihleri

**Ayarlar → Gizlilik ve güvenlik → Konum tercihleri** ile **Ayarlar → Konum ve harita → Konum izni** aynı ekranı açar. **Haritada konumumu göster** başlangıçta kapalıdır. Telefon konum erişimine izin vermiyorsa tercih açık olsa da konumun görünmez.

| İzin vermeden önce | İzin verildikten sonra |
| --- | --- |
| [![Konum izni kapalı](acik-01-izin.png)](acik-01-izin.png) | [![Konum izni verildi](acik-02-konum.png)](acik-02-konum.png) |

| Yeniden girişte | Tercih kapatıldığında |
| --- | --- |
| [![Kayıtlı tercih](koyu-02-konum.png)](koyu-02-konum.png) | [![Konum izni değişmeden kaldı](koyu-03-kapali.png)](koyu-03-kapali.png) |

## Verinin tutulduğu yer

- Giriş yaptıysan hesabındaki tek bir açık/kapalı değeri telefondan bağımsız olarak kaydedilir. Misafir tercihi yalnız bu cihazda kalır.
- Telefon izni ayrı yönetilir. İzin geri alınırsa veya konum servisi kapatılırsa konum noktası gösterilmez. Şehir seçimi ve harita kullanılabilir.
- Hesaba GPS koordinatı, cihaz izni veya konum geçmişi yazılmaz. Harita otomatik olarak konumunu takip etmez.

## Test

Flutter ekranı üzerinden geçici bir hesapla tercih açıldı. Çıkış ve yeni girişten sonra diğer ayar yoluyla aynı tercih okundu. Koyu temada tercih kapatıldı ve ayrı bir istekle yerel Supabase’den kapalı olduğu doğrulandı. Hesap silindi. Görüntüler bu akıştan alındı.

Telefonun izin ve servis yanıtları testte benzetildi. [Harita testi](../../../../app/test/features/settings/location_controller_test.dart) MapLibre’a giden görünürlük kararını denetler. Gerçek konum noktası, yaklaşık ve hassas izinler ile telefon ayarlarından geri dönüş Android ve iPhone üzerinde ayrıca sınanacak.
