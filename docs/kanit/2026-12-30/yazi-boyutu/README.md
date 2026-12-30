# CityMate’te yazı boyutu

**Ayarlar → Görünüm → Yazı boyutu** bölümünden seçtiğin boyut hemen
uygulanır. Sistem, telefonunun yazı ayarını kullanır. Büyük, telefonun
gösterdiği metni %10, Daha büyük ise %20 büyütür. Sistem’e dokunarak
ek büyütmeyi kaldırabilirsin. Tercihin bu cihazda kalır.

## Açık görünüm

| Sistem | Büyük | Daha büyük |
| --- | --- | --- |
| [![Sistem boyutu, açık](acik-01-sistem.png)](acik-01-sistem.png) | [![Yüzde on büyütme, açık](acik-02-buyuk.png)](acik-02-buyuk.png) | [![Yüzde yirmi büyütme, açık](acik-03-daha-buyuk.png)](acik-03-daha-buyuk.png) |

## Koyu görünüm

| Sistem | Büyük | Daha büyük |
| --- | --- | --- |
| [![Sistem boyutu, koyu](koyu-01-sistem.png)](koyu-01-sistem.png) | [![Yüzde on büyütme, koyu](koyu-02-buyuk.png)](koyu-02-buyuk.png) | [![Yüzde yirmi büyütme, koyu](koyu-03-daha-buyuk.png)](koyu-03-daha-buyuk.png) |

## Ayarlar ana sayfasında Daha büyük seçimi

| Açık | Koyu |
| --- | --- |
| [![Ayarlar, açık](acik-04-ayarlar.png)](acik-04-ayarlar.png) | [![Ayarlar, koyu](koyu-04-ayarlar.png)](koyu-04-ayarlar.png) |

## Küçük ekran ve erişilebilirlik

Aşağıdaki örneklerde 320 × 640 ekran, telefonda %180 yazı ve CityMate’te
Daha büyük seçimi birlikte kullanıldı. Bu doğrusal test ayarında toplam
ölçek %216 oldu. Doğrusal olmayan sistemlerde her metnin boyutunu önce
telefon belirler.

| Yazı boyutu | İl listesi | İl araması | Doğrulama |
| --- | --- | --- | --- |
| [![Büyük yazı önizlemesi](dar-02-onizleme.png)](dar-02-onizleme.png) | [![Uzun il adları](il-dar.png)](il-dar.png) | [![Afyonkarahisar araması](il-arama.png)](il-arama.png) | [![Örnek alıcı adresi ve kod alanı](kod-dar.png)](kod-dar.png) |

Görseller Flutter test ortamında uygulamanın kendi yazı tipleriyle,
iki kat çözünürlükte alındı. İlk üç bölümde ekran 390 × 844 mantıksal
piksel. Misafir profili ve örnek e-posta adresi kullanıldı. Gerçek ileti
gönderilmedi. Fiziksel cihaz denemesi bekliyor.

[Tercih ve uygulama testleri](../../../../app/test/core/theme/text_size_controller_test.dart) ·
[Seçim ve kayıt hatası](../../../../app/test/features/settings/text_size_choice_test.dart) ·
[İl listesi](../../../../app/test/features/city/city_canvas_screen_test.dart) ·
[Harita etiketleri](../../../../app/test/features/map/map_style_test.dart)
