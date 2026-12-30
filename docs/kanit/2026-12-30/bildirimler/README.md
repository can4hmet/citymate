# Bildirimler

## APK’da deneme

1. Güncel `dev/cloud-readiness` dalından derlediğin uygulamada **Ayarlar → Bildirimler** ekranını aç. Misafir olarak da deneyebilirsin.
2. **Test bildirimi gönder** düğmesine dokun. Telefon izin isterse bildirimlere izin ver.
3. Android’de bildirim panelini aşağı çek. CityMate altında **Test bildirimi** satırını ara. Dokunduğunda uygulama açılır. Denemeyi tekrarlarsan aynı satır güncellenir.
4. İzin kapalıysa **Cihaz ayarlarını aç** düğmesiyle izin ver. Android’de yalnızca **Test bildirimleri** kanalı kapalıysa o kanalı etkinleştir. CityMate’e dönüp yeniden dene.

Bu deneme cihazda çalışır. Sunucuya mesaj göndermez, hesap tercihini değiştirmez ve internet gerektirmez. Telefonun isteği kabul etmesi ekranın üstünde bir başlık görüneceğini garanti etmez. Sessiz mod, Odak, Rahatsız Etmeyin veya kanal ayarları sesi ve görünümü etkileyebilir.

## Görüntüler

| Açık tema | Koyu tema |
| --- | --- |
| [![Test düğmesi ve türler](acik-01-bildirimler.png)](acik-01-bildirimler.png) | [![Yeniden girişte kayıtlı seçim](koyu-01-bildirimler.png)](koyu-01-bildirimler.png) |
| [![Cihaz isteği kabul edince](acik-02-test.png)](acik-02-test.png) | [![Test kanalı kapalıyken](koyu-02-test.png)](koyu-02-test.png) |
| [![Yorum yanıtı kanalı değişince](acik-04-tercihler.png)](acik-04-tercihler.png) | [![Yeni oturumda aynı seçim](koyu-04-tercihler.png)](koyu-04-tercihler.png) |

[Varsayılan anlık bildirim tercihi](acik-03-kanal.png)

Görseller uygulamanın Flutter test yüzeyinden alındı. İşletim sisteminin kabul ve kapalı kanal yanıtları testte canlandırıldı. Fiziksel cihazın bildirim paneli henüz doğrulanmadı.

## Hesaba bağlı tercihler

Randevu hatırlatmaları, işletme duyuruları, yorum yanıtları ve nöbetçi eczane uyarılarında anlık bildirim açık başlar. E-posta ve SMS ayrı ayrı açılır. Sunucu bu kanallar için doğrulanmış iletişim bilgisi arar. Fiyat ve menü takibi geçerli Premium hakkı gerektirir. Kampanyalar için açık rıza ayrı kalır.

Hesap tercihleri sunucuda saklanır. Gönderim kararı yerel Supabase’de sınandı. Bu aşamada sağlayıcı üzerinden uzaktan bildirim, e-posta veya SMS gönderimi yapılmıyor. [Sessiz saatler](../sessiz-saatler/README.md) açıkken de yerel test çalışır.

## Kontroller

- İki geçici hesapla çalışan [sunucu testi](../../../../tools/cloud/check_notification_preferences.py) yetkiyi, 15 tür ve kanal birleşimini, Premium süresini ve hesapların birbirinden ayrılmasını denetledi.
- Flutter ekranından yorum yanıtlarında anlık bildirim kapatıldı ve e-posta açıldı. Yeniden giriş, veri aktarımı ve sunucudaki karar aynı seçimi gösterdi. Diğer hesapta varsayılan korundu.
- [Cihaz köprüsü](../../../../app/test/features/settings/notification_device_test.dart) · [Kayıt ve oturum](../../../../app/test/features/settings/notification_preferences_test.dart) · [Ekranlar](../../../../app/test/features/settings/notification_pages_test.dart) · [Kurulum](../../../supabase-kurulum.md#3h-bildirim-türleri)

## Görsel kararlar

[Önceki Bildirimler ekranındaki](../ayarlar-gorunum/acik-06-bildirimler.png) gruplar korundu. [Konum tercihlerindeki](../konum/koyu-02-konum.png) gibi cihaz izniyle hesap seçimi ayrıldı. [Şifre ekranındaki](../koyu-tema/sonra-05-sifre.png) tek ana düğme düzeni kullanıldı. Kanallar bir alt sayfada açılır.
