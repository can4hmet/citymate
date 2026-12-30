# Şehir haritası: Claude'dan devralınan kararlar

17 Eylül 2026. Kaynak: bu projeye ait son Claude oturumunun kullanıcı mesajları,
plan özeti ve `a45a58f` → `cdc8833` commit'leri. Geçmiş fiyat tahminleri güncel
teklif olarak taşınmadı.

## Kullanıcının onayladığı yön

- Geçici bir güzel görünüm yerine gerçek şehir haritasını tamamlamak.
- En uzak görünümde şehir kimliği; yakınlaştıkça yol, yerleşim, sokak ve bina
  ayrıntılarının kademeli ortaya çıkması.
- Bütün illeri açmak; açık/yakında ayrımını kaldırmak.
- Android testinde Pixel 4 yerine daha yeni cihaz kullanmak; şu anda Pixel 9 açık.
- İlk aşamada mevcut maliyetsiz harita altyapısıyla ilerlemek.

## Nerede kalınmıştı?

| İş | Devralmadaki durum |
|---|---|
| A1: 81 ili açma | Tamam, `44e1f63` |
| A2: açık/yakında etiketlerini kaldırma | Tamam, `0035f1b` |
| A3: gereksiz isOpen alanını kaldırma | Tamam, `cdc8833` |
| B0: 81 ilin dört ekran boyutundaki varış zoom ölçümü | Test mevcut, `44e1f63` |
| A4: şehirlerde yüksek ayrıntılı il sınırları | Kalmış; mevcut şehir maskesi ülke atlasının sade sınırını kullanıyor |
| B1–B3: zoom sınırları, katman/etiket kademeleri, cihaz kontrolü | Kalmış |

Claude son mesajında A iş grubunun tamamlandığını söylemiş, ardından oturum
limiti dolmuş. İşletme ekranları veya veri toplama backend'i bitmiş değil.

## Veri kaynağı kararları ve açık noktalar

15–16 Eylül tarihli mesajlarda kullanıcı, Apple Maps'in veri sağlayıcılarını
anlatan dosyaya karşılık Google Maps'in eşdeğer listesini, uydu görünümünü ve
360 derece/3B seçeneklerini istemiş. Claude'un bulduğu
[Google Maps veri sağlayıcıları ve atıfları](https://www.google.com/help/legalnotices_maps/)
bağlantısı yeniden doğrulandı. Bu bir sağlayıcı/atıf listesi; CityMate için
seçilmiş bir indirme API'si veya uygulanmış veri toplama hattı değil.

| Veri | Mevcut karar | Uygulama biçimi |
|---|---|---|
| Sokak haritası, yollar, bina geometrisi | OpenStreetMap tabanlı OpenFreeMap | MapLibre vektör karolarını kullanır; stil CityMate tarafından yönetilir. |
| İl sınırları | Depodaki HDX kökenli kaynak | Ülke için sade atlas, şehir için ayrı ayrıntılı asset üretimi. Kaynak/lisans kaydı `veri-kaynaklari.md`. |
| İşletme, menü, saat, yorum | CityMate'in kendi verisi hedeflenmiş | Gerçek içeriğin toplanması, sahiplik doğrulaması, içe aktarma ve güncelleme sistemi henüz tasarlanıp uygulanmamış. Kesin bir üçüncü taraf işletme API'si seçildiğine dair kayıt bulunmadı. |
| Toplu taşıma | Belediyelerin açık verileri / GTFS konuşulmuş | Şehir bazında erişilebilir feed, lisans, güncellik ve dönüşüm hattı ayrıca belirlenecek. |
| Uydu | [Copernicus Sentinel-2](veri-kaynaklari.md#uydu-görünümü--copernicus-sentinel-2) | 81 ilin 2025 yazına ait görüntüleri uygulamada. [Geçiş ve il sınırı](kanit/2026-12-30/uydu/README.md) yerelde doğrulandı. Yol ve adlar OpenFreeMap üzerinden gelir. |
| Basit 3B binalar | MapLibre bina yükseltme seçeneği konuşulmuş | OSM yükseklik bilgisinin bulunduğu yerlerde değerlendirilebilir; fotogerçekçi görüntü değildir. |
| Look Around / fotogerçekçi 3B | Araştırılmış, sağlayıcı kararı yok | Sokak panoraması ile havadan fotogerçekçi 3B farklı ürünler; kapsam, Türkiye kapsaması, maliyet ve lisans ayrı doğrulanacak. |

OpenFreeMap, kamu servisini anahtarsız ve ücretsiz sunuyor; ticari kullanıma
izin veriyor, SLA garantisi vermiyor. Bu nedenle bu seçim, gelecekte işletim
maliyeti veya sağlayıcı değişimi ihtiyacının hiç olmayacağı anlamına gelmez.
[Sağlayıcının açıklaması](https://openfreemap.org/).

Önceki konuşmadaki “ücretli sağlayıcılarda kendi pinini/temanı kullanamazsın”
ve “fotogerçekçi 3B yalnız sağlayıcının kendi motorunda çalışır” genellemeleri
kesin mimari kısıt olarak alınmadı. Örneğin Google, 3D Tiles'ın uygun özel veya
açık kaynak renderer ile gösterilebildiğini açıkça belgeliyor. Bu, bütün kullanım
şartlarının kendiliğinden uygun olduğu anlamına gelmez; seçilecek ürün ayrıca
incelenir. [Google 3D Tiles](https://developers.google.com/maps/documentation/tile/3d-tiles-overview).

## İlk devralma aşamasının sınırı

İlk aşama ayrıntılı sınır, ekrana uygun yakınlaştırma tabanı, kademeli
kartografik detay ve Android kontrolüyle sınırlıydı. Uydu görünümü
30 Aralık 2026 tarihinde ayrı bir adımda eklendi. Ücretli sağlayıcı
ve fotogerçekçi 3B bu çalışmanın dışında kaldı.

Zoom değerleri Apple/Google'dan birebir kopyalanmayacak: harita motorunun tile
boyutu, enlem, ekran ve ilin kapsamı gerçek görünür ölçeği etkiliyor. Mevcut
81 il ölçümüyle uyumlu CityMate eşikleri seçilecek. Başvuru kaynakları:

- [Google: zoom seviyesine göre görünürlük](https://developers.google.com/maps/documentation/javascript/cloud-customization/zoom-levels)
- [Mapbox: zoom, tile boyutu ve yer ölçeği](https://docs.mapbox.com/help/glossary/zoom-level/)
- [MapLibre: yerel zoom ifadeleri](https://maplibre.org/maplibre-style-spec/expressions/)

Tamamlanma ölçütleri: 81 ayrıntılı sınırın bütünlüğü; ilk görünümde seçili şehrin
adı dışında altlık etiketi olmaması; yakınlaştıkça kademeli detay; açık/koyu tema;
native stil doğrulaması, Flutter testleri ve Pixel 9'da gerçek render kontrolü.
iOS için aynı stil kullanılır, fakat bu Windows çalışması iPhone kabul testi
yerine geçmez.
