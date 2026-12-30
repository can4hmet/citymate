# Uygulama kilidi

**Ayarlar → Gizlilik ve güvenlik → Uygulama kilidi** anahtarı bu telefondaki CityMate’i korur. Anahtarı açmak veya kapatmak için telefonun ekran kilidiyle ya da desteklenen biyometrik yöntemle kimliğini doğrula.

| Açık tema | Koyu tema |
| --- | --- |
| [![Bu cihazda uygulama kilidi açık](ayar-acik.png)](ayar-acik.png) | [![Koyu temada uygulama kilidi açık](ayar-koyu.png)](ayar-koyu.png) |
| [![Arka plandan dönüşte kilit ekranı](kilit-acik.png)](kilit-acik.png) | [![Koyu temada kilit ekranı](kilit-koyu.png)](kilit-koyu.png) |

## Doğrulama kapsamı

Flutter testinde ayar açıldı, uygulama odağı kaybetti, geri dönüldü ve **Kilidi aç** ile aynı sayfaya ulaşıldı. Görsellerde cihaz doğrulamasının başarılı dönüşü test hizmetiyle sağlandı. Telefonun doğrulama ekranı görüntülere dahil edilmedi. Burada görünen diğer ayarlar, bu adımın kaydedildiği tarihteki durumu gösterir.

Telefon, kilit tercihini güvenli depolamada tutar. Uygulama cihaz şifresini veya biyometrik veriyi almaz. Ayar okunamazsa uygulama içeriği kapalı kalır. Oturumu kapatmak cihazın kilit ayarını sıfırlamaz.

Yayım öncesinde Android ve iPhone üzerinde ilk açılış, arka plandan dönüş, uygulama değiştirici önizlemesi, kimlik doğrulamasını iptal etme, ekran kilidini değiştirme ve kilidi kapatma sınanmalı. Özellikle Android 7–9 üzerinde yalnız PIN ile açılan sistem penceresinin ayrı bir etkinlik başlatabildiği durumları kontrol et.
