# Mersin çevrimdışı harita denetimi

**30 Aralık 2026** · [Ürün kapsamı](urun-gereksinimleri.md#9-çevrimdışı-kullanım) · [Kaynaklar ve dağıtım koşulları](veri-kaynaklari.md#mersin-çevrimdışı-harita-kapsamı)

Mersin'in sokak haritası için gereken dosyaları yerelde sayabiliyoruz.
Gerçek arşiv henüz ölçülmedi. Harita katmanı tek başına indirilebilir şehir
paketini tamamlamıyor. İşletmeler, menüler, yorum özetleri, ulaşım ve
Premium erişim kontrolü ayrıca doğrulanacak.

## Uygulamanın isteyeceği dosyalar

MapLibre GL 0.27.0'ın Android ve iOS'ta kullandığı `OfflineRegionDefinition`
il çevre dikdörtgenini alıyor. Bu deneme için 6–12 arası yakınlaştırma,
bir XYZ vektör kaynağı ve `includeIdeographs=false` seçildi. 12'nin üstünde
sokak ayrıntısı ve il sınırını geçen ekran kenarları cihazda kontrol edilmeli.

| Yakınlaştırma | İl ile kesişen | Bölge indirmesi |
| --- | ---: | ---: |
| 6 | 4 | 4 |
| 7 | 4 | 4 |
| 8 | 4 | 4 |
| 9 | 10 | 16 |
| 10 | 29 | 48 |
| 11 | 92 | 165 |
| 12 | 320 | 630 |
| **Toplam** | **463** | **871** |

[Sabit stil](../app/assets/map/openfreemap_base.json) için 1 stil, 1 TileJSON,
97 Noto Sans Regular glif aralığı ve 4 simge dosyası gerekiyor. Simge dizini
ile PNG dosyası hem 1× hem 2× çözünürlükte isteniyor. Toplam **974** kaynak
bekleniyor. Sayı, sunucunun tüm bu dosyaları sağladığını kanıtlamıyor.

- [Android 13.5.0](https://github.com/maplibre/maplibre-native/blob/android-v13.5.0/platform/default/src/mbgl/storage/offline_download.cpp) ve [iOS 6.28.0](https://github.com/maplibre/maplibre-native/blob/ios-v6.28.0/platform/default/src/mbgl/storage/offline_download.cpp) için bölge indirme davranışı kontrol edildi.
- [Glif sayacı](https://github.com/maplibre/maplibre-native/blob/android-v13.5.0/include/mbgl/text/glyph_range.hpp), [yerelde üretilen aralıklar](https://github.com/maplibre/maplibre-native/blob/android-v13.5.0/src/mbgl/util/i18n.cpp) ve [çizim ölçüleri](https://github.com/maplibre/maplibre-native/blob/android-v13.5.0/src/mbgl/text/glyph_pbf.cpp) sürüm değişiminde tekrar denetlenmeli.
- Uygulamayla gelen il sınırı 86.288 bayt, uydu görseli 717.163 bayt. Bu iki dosya yeni aktarım hesabının dışında.

## Yerel ölçüm

Python 3.11 veya üstüyle ayrı bir sanal ortamda depo kökünden çalıştır.

```sh
python3 -m pip install -r tools/map/requirements-offline.txt
python3 tools/map/check_offline_map.py --plan
python3 -m unittest discover -s tools/map
```

`--plan` ağ kullanmaz. Kapsamı, dosya sayılarını ve gömülü varlıkları
gösterir. Arşiv yokken `map_export` boş kalır. `--database` için yalnızca
lisansı denetlenmiş, Mersin'e ayrılmış, kapatılmış ve SQLite yazımları
tamamlanmış bir [MapLibre v6 kopyası](https://github.com/maplibre/maplibre-native/blob/android-v13.5.0/platform/default/include/mbgl/storage/offline_schema.hpp)
kullan. Kullanıcının cihazındaki etkin önbelleği kopyalama veya paylaşma.
MapLibre'ın normal dışa aktarımı diğer bölgeleri ve geçici kayıtları da kapsar.

```sh
python3 tools/map/check_offline_map.py --database /veri/mersin.db
```

Tek bölge ve uygulamanın sabit stilindeki katmanlar beklenir. Ölçüm için
salt okunur kopya 256 MiB, tek kaynak 8 MiB, açılmış kaynak toplamı 512 MiB
ile sınırlı. Bu sınırlar denetleyiciye aittir. Yan dosyalar, bağlantısız
kayıtlar, eksik veya yinelenmiş karolar, bozuk sıkıştırma ve uyumsuz
kaynaklar hata verir. Karo içinde Mersin ve Tarsus adlarıyla yol geometrisi,
yazı dosyalarında Türkçe harflerin çizim verisi ve simge dizininde
`circle-11` aranır. Hata halinde araç sıfırdan farklı kodla çıkar ve ölçüm
yazmaz. Çıktıya dosya yolları, içerik ve kaynak adresleri eklenmez.

| Alan | Anlamı |
| --- | --- |
| `gzip_bytes` | SQLite kopyası tek parça gzip düzey 6 ile gönderilirse gövde boyutu |
| `database_bytes` | Bağımsız SQLite dosyasının boyutu |
| `payload_bytes` | Kayıtların veritabanında tutulduğu haliyle toplam boyutu |
| `decoded_bytes` | Sıkıştırması açılan kaynakların toplamı |
| `sha256` | Ölçülen SQLite dosyasının özeti |

Bunlar aynı veriyi farklı aşamalarda ölçer. Birbirine ekleme. Cihazda
bölge birleştirilince değişen alanı ve ağ üzerinden gerçek aktarımı ayrıca
ölç. `city_download_bytes` tüm şehir içeriği doğrulanana kadar `null` kalır.
Araç dosyaları içe aktarmaz, çevrimdışı çizimi ve dağıtım iznini onaylamaz.
