# Yüksek kontrast

**Ayarlar → Erişilebilirlik → Yüksek kontrast**

Yazılar, çizgiler ve seçili düğmeler daha belirgin görünür. Açık ya da
koyu tema seçimin ve yazı boyutun korunur. Tercih bu telefonda saklanır.

## Açık ve koyu temada karşılaştırma

Tam boy görmek için bir görüntüye dokun.

| Varsayılan | Yüksek kontrast |
| --- | --- |
| [![Açık tema, varsayılan](acik-normal.png)](acik-normal.png) | [![Açık tema, yüksek kontrast](acik-yuksek.png)](acik-yuksek.png) |
| [![Koyu tema, varsayılan](koyu-normal.png)](koyu-normal.png) | [![Koyu tema, yüksek kontrast](koyu-yuksek.png)](koyu-yuksek.png) |

## Yüksek kontrast açıkken

| Açık tema | Koyu tema |
| --- | --- |
| [![Gruplu ayarlar listesi](acik-ayarlar.png)](acik-ayarlar.png) | [![Koyu temada ayarlar](koyu-ayarlar.png)](koyu-ayarlar.png) |
| [![Giriş alanları ve ana düğme](acik-giris.png)](acik-giris.png) | [![Koyu temada giriş](koyu-giris.png)](koyu-giris.png) |
| [![Önbellek onay paneli](acik-onay.png)](acik-onay.png) | [![Koyu temada onay paneli](koyu-onay.png)](koyu-onay.png) |

## Telefon ayarı ve büyük yazı

Telefon yüksek kontrastı bildirdiğinde uygulama kendiliğinden uyum sağlar.
Satırda “Açık” yazar. Telefonun ayarını kapattığında önceki uygulama
tercihin geri gelir. Flutter 3.38.4 bu bilgiyi iOS'tan alabiliyor.
Android'de uygulama içindeki anahtarı kullanabilirsin.

| Sistem ayarı etkin | 320 × 640, %216 yazı, sayfanın sonu |
| --- | --- |
| [![Sistem ayarına bağlı satır](koyu-sistem.png)](koyu-sistem.png) | [![Büyük yazıyla kaydırılmış sayfa ve anahtar](dar-alt.png)](dar-alt.png) |

## Ölçüm ve kapsam

Açık temada küçük gri yazının ana zeminle kontrastı 3,30:1'den 5,13:1'e çıktı.
Aşağıdaki değerler [renk testlerindeki](../../../../app/test/core/theme/high_contrast_test.dart)
eşleşmelerin en düşük oranlarıdır. Zeminler sayfa, kart ve ikincil yüzeydir.

| Ölçüm | Açık | Koyu |
| --- | ---: | ---: |
| Varsayılan temada üç metin rengi | 4,59:1 | 4,97:1 |
| Yüksek kontrastta metin, vurgu ve durum renkleri | 7,45:1 | 8,89:1 |
| Yüksek kontrastta kenarlık ve ayırıcılar | 4,04:1 | 4,24:1 |
| Mavi ana düğmede beyaz yazı, yüksek kontrast | 8,78:1 | 8,78:1 |

Bu ölçüm uygulamanın tamamı için uygunluk belgesi sağlamaz. Harita verisi
ve kategori renkleri bu ölçümün dışında.

Görüntüler Flutter test ortamında CityMate ekranları ve uygulamanın yazı
tipleriyle alındı. Normal ekran 390 × 844. Hareket azaltma açık, oturum
misafir, sistem sinyalleri benzetildi. Fiziksel telefonda TalkBack ve
VoiceOver kontrolleri bekliyor.

Önceki tasarımlardan [ayar satırı](../konum/acik-02-konum.png),
[büyük yazı](../yazi-boyutu/dar-02-onizleme.png) ve
[onay paneli](../onbellek/koyu-onay.png) referans alındı.
