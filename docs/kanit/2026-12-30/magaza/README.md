# Uygulamayı değerlendir

**Ayarlar → Yardım ve destek**

CityMate puan toplamaz. Dokunduğunda işletim sistemi doğrulanmış CityMate
bağlantısını mağazada, mağaza uygulaması yoksa tarayıcıda açmayı dener.
Kullanıcı geri döndüğünde bir değerlendirme yapıldığı varsayılmaz.
İptal sonrasında kendiliğinden yeni bir istem gösterilmez.

## Mevcut durum

Türkiye mağaza kayıtları henüz doğrulanamadı. Aşağıdaki ilk iki görüntü
doğrulama bilgisi olmayan sürümün davranışını gösterir.

| Yardım ve destek | Satıra dokunulduğunda |
| --- | --- |
| [![Doğrulanmamış mağaza](acik-kapali.png)](acik-kapali.png) | [![Mağaza bilgisi](bilgi.png)](bilgi.png) |

## Doğrulanmış mağaza senaryosu

Bunlar **Flutter test görüntüleridir**. Platform ve mağaza kayıtları
benzetildi. Gerçek bir yayın veya fiziksel cihaz kanıtı oluşturmazlar.
Mağaza çağrıları yerel test işlevine yönlendirildi.

| Google Play · Açık tema | App Store · Koyu tema |
| --- | --- |
| [![Google Play satırı](android-satir.png)](android-satir.png) | [![App Store satırı](ios-satir.png)](ios-satir.png) |
| [![Google Play bağlantısı açılamadı](android-hata.png)](android-hata.png) | [![App Store bağlantısı açılamadı](ios-hata.png)](ios-hata.png) |

Bağlantı açılamazsa aynı satıra tekrar dokunulabilir.
[320 × 640 ekranda %216 yazı ile hata durumunu incele.](dar-hata.png) İşletim sistemi
bağlantıyı kabul ettikten sonra mağazanın içindeki bağlantı hatalarını
CityMate göremez.

## Doğrulama ve yayım

İki platformda da uygulama kimliği `com.citymate.citymate`.
[Kontrol aracı](../../../../tools/cloud/check_store_listing.py)
önce projedeki kimliği denetler. Yayıncı bilgisi yoksa ağ isteği yapılmaz.
Mağazaya erişim sağlandığında sahibi doğrulanmış yayıncı adını kullan.

| Codemagic iş akışı | İsteğe bağlı ortam değişkeni | Doğrulama |
| --- | --- | --- |
| `android-apk` | `CITYMATE_PLAY_PUBLISHER` | Google Play’de uygulama paketine ait tek kayıt ve geliştirici adı |
| `ios-unsigned`, `ios-testflight` | `CITYMATE_APP_STORE_SELLER` | Apple sorgusunda aynı bundle ID, satıcı adı ve mağaza adresiyle eşleşen sayısal kimlik |

Değişkenler gizli anahtar içermez. Mağaza yayına alındığında her
platform için kontrolü ayrı çalıştır. İlk yayından sonra doğrulanmış
değerin uygulamaya girmesi için yeni bir sürüm gerekir. Yanlış yayıncı,
eksik kayıt veya bağlantı hatası mobil derlemeyi engellemez. İlgili
platformda “Yakında” korunur. Önizleme ve tanıtım testleri değişmedi.

Yerel denetim için depo kökünde, ilgili yayıncı değişkeni tanımlıyken
`python3 tools/cloud/check_store_listing.py android` veya
`python3 tools/cloud/check_store_listing.py ios` kullanılır. Başarılı sonuç
sırasıyla `CITYMATE_PLAY_LISTING` veya `CITYMATE_APP_STORE_LISTING` Flutter
derleme değeridir. [Gerekli ağ adresleri](../../../ag-erisimi.md#yalnızca-ilgili-çalışma-gerektiğinde)
ayrı listelenmiştir.

**Kalan kontrol** — Türkiye mağazalarında uygulama ve yayıncıyı doğrula.
Android ve iPhone’da mağaza açılışını, tarayıcıya geçişi, iptali ve
çevrimdışı durumu dene. Google Play uygulama sayfasına yönlendirir.
App Store bağlantısı `action=write-review` içerir. Puan vermek gerekmez.
