# Sessiz saatler

**Ayarlar → Bildirimler → Sessiz saatler** yolunu aç. Anahtarı açınca
başlangıç ve bitiş saatlerini seç. Telefonun farklı bir saat dilimindeyse
Türkiye saatiyle telefonun saat dilimi arasında seçim yapabilirsin. **Kaydet**
ile değişiklik hesabına geçer. Seyahat etmek kayıtlı saat dilimini değiştirmez.

| Bildirimler | İlk açılış | Saat aralığı |
| --- | --- | --- |
| [![Bildirimler](acik-01-bildirimler.png)](acik-01-bildirimler.png) | [![Kapalı durum](acik-02-kapali.png)](acik-02-kapali.png) | [![Türkiye saatiyle öneri](acik-03-aralik.png)](acik-03-aralik.png) |

| Saat seçimi | Kayıt onayı |
| --- | --- |
| [![24 saatlik seçici](acik-04-saat.png)](acik-04-saat.png) | [![Kaydedilen saatler](acik-05-kayit.png)](acik-05-kayit.png) |

| Yeni oturumda bildirimler | Yeni oturumda saatler |
| --- | --- |
| [![Koyu temada özet](koyu-01-bildirimler.png)](koyu-01-bildirimler.png) | [![Koyu temada ayrıntılar](koyu-05-kayit.png)](koyu-05-kayit.png) |

## Hangi bildirimler etkileniyor?

- Ayar kapalı başlar. Önerilen aralıkta sunucu 22:00’de gönderime izin vermeyi bırakır. Ertesi sabah tam 08:00’de normal kanal tercihleri geçerlidir. Başlangıç ve bitiş aynı olamaz.
- Beş bildirim türünün anlık bildirim, e-posta ve SMS kararları bu saatlere uyar. Ayarı kapattığında kayıtlı saatler ve kanal seçimlerin korunur.
- [Test bildirimi gönder](../bildirimler/README.md) yalnızca sen dokunduğunda çalışır. Sessiz saatlerden bağımsızdır. Cihaz izni ve telefonun ses ayarları geçerlidir.

## Nasıl doğrulandı?

Flutter ekranı yerel Supabase’e bağlandı. Testte telefonun saat dilimi Berlin
olarak verildi. Başlangıç 22:45 yapıldı, bitiş 08:00 kaldı. Berlin seçilip
kaydedildi. Çıkıştan sonra yeni oturum, veri aktarımı ve sunucu kaydı aynı
saatleri gösterdi. İkinci hesabın varsayılanı değişmedi.

Görseller 390 × 844 mantıksal pikselde Flutter testinden alındı. Fiziksel
cihaz, uzak proje ve gerçek bildirim sağlayıcısı kullanılmadı.
Tasarımda [bildirimler listesindeki](../bildirimler/acik-01-bildirimler.png)
gruplar, [kanal ekranındaki](../bildirimler/acik-03-kanal.png) başlık ve
[koyu temadaki](../bildirimler/koyu-04-tercihler.png) renkler kullanıldı.

[Ekran testi](../../../../app/test/features/settings/quiet_hours_page_test.dart) · [Hesap ve kayıt](../../../../app/test/features/settings/notification_preferences_test.dart) · [Sunucu testi](../../../../tools/cloud/check_quiet_hours.py) · [Kurulum](../../../supabase-kurulum.md#3i-sessiz-saatler)
