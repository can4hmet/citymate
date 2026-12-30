# Veri Kaynakları

> Uygulamanın içinde duran ve bizim çizmediğimiz her veri burada kayıtlıdır:
> nereden geldi, hangi sürümü, ne zaman indirildi, hangi lisansla ve
> kullanıcıya hangi atfı borçluyuz. CLAUDE.md §12 bu atfı ürünün içinde
> göstermeyi şart koşuyor; buradaki "Atıf" satırları o ekranın kaynağıdır.

---

## İl sınırları

`app/assets/geo/provinces.geojson` ve `app/assets/geo/cities/<slug>.geojson` (81 dosya)

| | |
|---|---|
| **Ne** | Türkiye'nin 81 ilinin idarî sınırları |
| **Nereden** | [`ttezer/turkiye-harita-verisi`](https://github.com/ttezer/turkiye-harita-verisi) → `dist/geojson/provinces.geojson` |
| **Sürüm** | commit `83eeb7a1e0a476dde81ada1a62f803231cf16e61` (8 Temmuz 2026) |
| **İndirme tarihi** | 23 Ağustos 2026 |
| **Asıl kaynak** | [HDX `COD-AB-TUR`](https://data.humdata.org/dataset/cod-ab-tur) — OCHA'nın dağıttığı idarî sınır veri paketi |
| **Depo kodunun lisansı** | MIT |
| **Verinin lisansı** | CC BY-IGO (aşağıdaki nota bakın) |

### Verinin lisansı hakkında dürüst not

Ara deponun kendi `DATA-LICENSE.md` dosyası, il ve ilçe katmanları için
**"beklenen lisans ailesi: CC BY-IGO"** diyor — yani lisansı kendisi
belgelemiyor, HDX'teki asıl veri setine işaret ediyor ve atıf sorumluluğunu
veri sağlayıcısına bırakıyor. Bu bizim için iki şey demek:

1. Atıf HDX/OCHA'ya yapılır, ara depoya değil.
2. **İlk gerçek yayından önce** HDX üzerindeki `COD-AB-TUR` sayfasındaki
   güncel lisans metni birebir okunup buraya yapıştırılır. CLAUDE.md §1.13
   hukuki belgeleri zorunlu çekirdeğe koyuyor; bu satır o çekirdeğin açık
   kalan tek ucudur ve pilot yayından önce kapatılır.

CC BY ailesinin ODbL'e göre avantajı, ürünün kendi verisine share-alike
bulaştırmamasıdır: sınırları kullanmak, CityMate'in işletme verisini açmayı
gerektirmez.

### Atıf (ürün içinde gösterilecek)

> İl sınırları: OCHA / HDX — Türkiye İdarî Sınırları (COD-AB-TUR).

### Üretim

Ham veriye elle dokunulmaz. `tools/geo/source/` altındaki iki dosya kaynaktır,
`app/assets/geo/provinces.geojson` ve `app/assets/geo/cities/` altındaki 81
dosya çıktıdır:

```
python tools/geo/build_boundaries.py
```

| Dosya | SHA-256 (ilk 16) | Boyut |
|---|---|---|
| `tools/geo/source/provinces.geojson` | `b3e4a5247568829c` | 8,46 MB |
| `tools/geo/source/provinces_meta.json` | `c3af25d24aa72b11` | 63,5 KB |

Kaynak dosyalar da depoya girer. Sebebi tek satırla: yukarıdaki depo yarın
silinirse veya yeniden düzenlenirse, bizim çıktımızın nereden geldiği hâlâ
kanıtlanabilir olmalı.

Betiğin neyi neden yaptığı kendi başlığında yazılı; özeti:

- **TopoJSON ara formatı.** Her il ayrı ayrı sadeleştirilirse iki komşunun
  ortak sınırı iki farklı yöne kayar ve ülke her iç sınırında kıl payı
  çatlar. TopoJSON poligonları önce yaylara böler, ortak sınır tek kopya
  olarak sadeleşir. Doğrulandı: 81 ilin birleşiminde **0 iç boşluk, 0
  örtüşme**.
- **Visvalingam-Whyatt sadeleştirme.** Douglas-Peucker bu oranlarda koyları
  kirişe çeviriyor; VW en küçük üçgeni atarak kıyıyı kıyı gibi inceltiyor.
- **İki farklı çözünürlük.** `provinces.geojson` ülke ölçeğinde bakılır,
  sert sadeleştirilir (81 il, 16.845 nokta, 310 KB). `cities/<slug>.geojson`
  maskedir — şehir mesafesinden bakılan tek kenar — ve kaynağın kendi
  çözünürlüğünde kalır; her ilin kendi dosyası vardır, 81 dosya toplamda
  ~8,1 MB **ham/sıkıştırılmamış** (en büyüğü İstanbul, ~1,4 MB — boğaz kıyı
  şeridi ve ada kümesi yüzünden tek başına ayrı bir dosya bütçesine
  tabidir). Mağaza dağıtımı bu varlıkları sıkıştırır; GeoJSON'ın tekrarlı
  yapısı yüzünden gerçek indirme büyümesi ölçülen ~2,4 MB'a yakındır (gzip
  -9, ~3,4:1 oran) — plan onayındaki "~4-6 MB" bütçesinin içinde kalır.
- Boyut bütçeleri betiğin içinde sabittir ve aşılırsa **derleme durur**;
  uygulama boyutu sürpriz değil karardır.

---

## Harita altlığı

`app/assets/map/openfreemap_base.json` ve çalışma anında çekilen karolar

| | |
|---|---|
| **Ne** | Vektör harita karoları, yazı tipleri (glyph) ve sprite'lar |
| **Nereden** | [OpenFreeMap](https://openfreemap.org) — `tiles.openfreemap.org` |
| **Stil iskeleti** | OpenFreeMap "dark" stilinden üretildi; sabitlenen kopya depoda |
| **İndirme tarihi** | 23 Ağustos 2026 |
| **Verinin kaynağı** | OpenStreetMap katkıcıları |
| **Verinin lisansı** | ODbL 1.0 |
| **Yazılım/stil lisansı** | MIT |

### Neden OpenFreeMap

**API anahtarı yok.** CLAUDE.md §1.8 istemciye sır gömülmesini yasaklıyor;
anahtar isteyen her harita sağlayıcısı bu kuralla ya çelişir ya da araya bir
sunucu koymayı gerektirir. Kota da yok, ücret de. Aynı stil ileride kendi
sunucumuzdan servis edilebilir — §9'un çevrimdışı şehir paketlerinin
yürüyeceği yol bu.

### ODbL ne gerektiriyor, ne gerektirmiyor

ODbL bir **veritabanı** lisansıdır ve share-alike koşulu, türetilmiş bir
*veritabanı* dağıtıldığında işler. Harita görüntüsünü uygulamada göstermek
"produced work" üretmektir; bu, CityMate'in kendi işletme veritabanını
açmayı gerektirmez. Gerektirdiği tek şey **görünür atıf**tır. Uygulamada
haritanın üzerindeki atıf düğmesi bu yüzden kapatılmaz
(`city_map_view.dart` içinde gerekçesiyle not edilmiştir).

### Atıf (ürün içinde gösterilecek)

> Harita verisi: © OpenStreetMap katkıcıları — ODbL. Karolar: OpenFreeMap.

### Mersin çevrimdışı harita kapsamı

30 Aralık 2026'da [il sınırı](../app/assets/geo/cities/mersin.geojson) ve
[sabit stil](../app/assets/map/openfreemap_base.json) yerelde incelendi.
[XYZ hesabı](../tools/map/offline_coverage.py) 6–12 düzeylerinde il sınırıyla
kesişen 463 karo, çevre dikdörtgeninde 871 karo buldu. Kenara temas eden
karolar dahil. Bunlar geometrik gereksinimler. Sunucuda gerçekten hangi
karoların bulunduğu ve bunların kaç bayt tuttuğu yerel arşivle doğrulanmalı.
Uygulamada bulunan sınır ve uydu dosyaları tekrar indirme boyutuna eklenmez.
Belediyenin toplu taşıma verisi bu çalışmanın dışında tutuldu.

**Kullanıcı tarafından başlatılan indirme** — OpenFreeMap'in 19 Aralık 2026
tarihli [koşullarına](https://github.com/hyperknot/openfreemap/blob/main/website/content/policies/tos.md#offline-downloads)
göre her indirme en fazla 3.000 karo ve 50 MB olabilir. Uygulamayı tanıtan
benzersiz bir User-Agent ile en fazla dört eşzamanlı istek veya varsayılan
ayarlarıyla MapLibre Native indirmesi gerekir. Büyük alanlar ayrı ayrı
kullanıcı tarafından başlatılabilir. Mersin'de 871 karo sayı sınırının
altında. Gerçek boyut ve istemci başlığı henüz doğrulanmadı. İndirmeyi açmadan
önce [canlı koşulları](https://openfreemap.org/tos/) yeniden kontrol et.
Sunucuda ortak arşiv üretip dağıtmayı bu istisnanın dışında değerlendir.

İlk yerel paket incelemesinde dışarıdan karo indirilmedi. Ağ erişimi açıldıktan
sonra [tek harita görünümünün çizimi](kanit/2026-12-30/canli-harita/README.md)
canlı kaynaklarla denendi. Genel hizmette harita gösterebilmek
toplu indirme veya yeniden dağıtım izni sağlamaz. [MapLibre bölge kopyası](cevrimdisi-harita.md)
dağıtılmadan önce kaynağın sürümünü, ticari saklama ve dağıtım
koşullarını kaydet. OpenStreetMap kaynaklı vektör verisini CityMate işletme
kayıtlarından ayrı tut. Görünür atfı çevrimdışıyken de göster. [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/)
kapsamında türetilmiş veritabanını aynı lisansla paylaşma ve erişime açma
yükümlülüklerini değerlendir. `Noto Sans Regular` glifleri ile `ofm_f384`
simge setinin dağıtım haklarını ve gerekli lisans bildirimlerini ayrıca
doğrula. Stilin MIT lisansı bu dosyaların haklarını tek başına belirlemez.

### Stil iskeleti nasıl üretiliyor

```
python tools/map/pin_basemap_style.py
```

Betik OpenFreeMap'in "dark" stilini indirir ve ondan **renksiz bir iskelet**
üretir: her katmanın hangi rolde boyanacağı `metadata.citymate:roles`
altında yazar, tek bir renk değeri dosyada kalmaz. Renkler uygulama
tarafında `AppColors`'tan gelir (`features/map/data/map_style.dart`), çünkü
§10 bir harita temasını üç token olarak tanımlıyor ve stil dosyasının kendi
hex değerlerini taşıması, ilk düzenlemede sessizce ikiye ayrılacak bir
ikinci palet demek olurdu.

"dark" stilinin seçilme sebebi rengi değil **yapısı**: OpenFreeMap'in dört
stili içinde POI katmanı hiç bulunmayan tek stil odur — altlıkta hiçbir
dükkân, restoran veya marka adı yoktur. §2 haritadaki her noktanın
CityMate'in kendi verisi olmasını istiyor; bunun en temiz yolu, hiç
başkasının verisi olmamış bir stille başlamaktır. Ayrıca çıkarılanlar:

- ülke ve eyalet etiketleri (şehir ölçeğinde gürültü, ülke ölçeğinde
  bizim kendi il etiketlerimizle çakışır),
- tek yön okları (navigasyon işareti; CityMate navigasyon yapmaz, §2),
- hiçbir katmanın kullanmadığı Natural Earth raster kaynağı.

Yeni bir katman bu listede de rol tablosunda da yoksa betik **durur**;
renksiz bir katmanın sessizce yayına çıkması mümkün değildir.

### Bu veriyle ne söylemiyoruz

Sınırlar idarî referanstır; resmî işlem, kadastro veya hukukî delil değildir.
Aynı çekince asıl kaynağın kendi kullanım koşullarında da yazılıdır ve
CLAUDE.md §12'nin "Sorumluluk Reddi" belgesine bu haliyle taşınır.

## İl adlarının harita üzerindeki yerleşimi

Şehir seçim ekranındaki 81 il adının nerede, hangi boyda ve hangi açıyla
yazılacağı tahmin edilerek değil, **basılı bir referans haritası ölçülerek**
belirlendi. Referans:

> *Turkey, administrative divisions — de — colored*, TUBS, Wikimedia Commons,
> CC BY-SA 3.0.
> <https://commons.wikimedia.org/wiki/File:Turkey,_administrative_divisions_-_de_-_colored.svg>

Bu dosyadan **hiçbir koordinat uygulamaya girmedi**; ölçülen şey kararın
kendisiydi. Haritanın 81 il etiketi tek tek çıkarılıp kendi sınır
verimizle karşılaştırıldığında çıkan sonuçlar:

| Ölçüm | Sonuç |
|---|---|
| Döndürülmüş etiket | **0 / 81** — hepsi yatay |
| Kullanılan punto sayısı | **3** (13 pt × 72 il, 12 pt × 5, 11 pt × 4) |
| En küçük punto / en büyük punto | 0,85 |
| Çapanın poligon ağırlık merkezine ortalama uzaklığı | **11 km** |
| Aynı ölçüm, sınırlayıcı kutu ortası | 15 km |
| Aynı ölçüm, erişilemezlik kutbu (*pole of inaccessibility*) | 17 km |
| Adı tamamen il sınırı içinde kalan | 73 / 81 |
| Adı ilin üzerinde ama ucu sınırdan taşan | 7 / 81 |

Küçük puntoyla yazılan iller: Kocaeli, Kahramanmaraş, Nevşehir, Kilis,
Osmaniye (bir kademe); Sakarya, Zonguldak, Kırıkkale, Batman (iki kademe).
Adı taşan iller: Bilecik, Gümüşhane, Kilis, Kırıkkale, Kocaeli, Osmaniye,
Zonguldak.

Buradan çıkan ve `province_labels.dart` içinde uygulanan kurallar:

1. **Hiçbir ad döndürülmez.** Gerçek bir il haritasında yatık yazı yoktur.
2. **Çapa, poligonun ağırlık merkezidir** — ölçüm, kartografın da onu
   kullandığını söylüyor. Ağırlık merkezi denize düşen içbükey illerde
   (Mersin körfezi sarar, Hatay çengeldir) en yakın iç noktaya kaydırılır.
3. **Üç punto vardır**, en küçüğü en büyüğün %85'i. Daha küçüğü okunmuyor
   ve referansta da yok.
4. **Uzun bir adın ucu sınırdan taşabilir.** "Her harf sınır içinde" kuralı
   hiçbir gerçek haritada geçerli değil; onu zorlamak adları yatırmaya ve
   yarı yarıya küçültmeye götürüyor ki ikisi de daha kötü.

Referans haritanın kendi tipografisi *condensed* bir yüzdür; CityMate'in
Manrope'u değildir. Bu yüzden bizde bir kademe küçültülen il sayısı
referanstakinden birkaç tane fazladır — kural aynı, yüzün genişliği farklı.

## Uydu görünümü · Copernicus Sentinel-2

**Kapsam.** Türkiye için seçilmiş tarihli Sentinel-2 Level-2A yüzey
yansıtımından üretilen doğal renkli TCI görüntüleri kullanılır. Kaynak
[Google Cloud açık veri aynasındaki Sentinel-2 SAFE arşivi](https://storage.googleapis.com/gcp-public-data-sentinel-2/?prefix=L2/tiles/36/S/XF/&delimiter=/&max-keys=3).
Çözünürlük 60 m/pikseldir. Bu görüntüler anlık değildir. Bir binanın
girişini veya işletmenin yerini doğrulamak için kullanılmaz.

**Lisans ve kullanım.** [Copernicus Sentinel Data Legal Notice](https://sentinels.copernicus.eu/documents/247904/690755/Sentinel_Data_Legal_Notice)
ve [AB 1159/2013](https://eur-lex.europa.eu/eli/reg_del/2013/1159/oj)
kapsamında Sentinel verisi ücretsiz ve açık kullanıma sunulur. Saklama,
çoğaltma, değiştirme, başka verilerle birleştirme ve ticari uygulamada
dağıtma mümkündür. Aynı lisansla paylaşma şartı yoktur. ESA veya AB'nin
ürünü desteklediği ima edilmemelidir.
[Örnek SAFE kaydının INSPIRE üstverisi](https://storage.googleapis.com/gcp-public-data-sentinel-2/L2/tiles/36/S/XF/S2B_MSIL2A_20250726T082559_N0511_R021_T36SXF_20250726T110230.SAFE/INSPIRE.xml)
kullanımı “no conditions apply”, erişimi “no limitations” olarak kaydeder.
[Açık veri sicili](https://github.com/awslabs/open-data-registry/blob/main/datasets/sentinel-2.yaml)
Sentinel verisinin serbest erişimini ve lisans bağlantısını belgeler.

**Atıf.** Kırpma, farklı sahneleri birleştirme, Web Mercator’a dönüştürme
ve JPEG sıkıştırması değişikliktir. Uydu görünümünde görünür atıf olarak
“Contains modified Copernicus Sentinel data (2025)” gösterilir. Vektör
etiketlerinin ve yolların kendi atıfları ayrıca korunur.

### Kaynak seçimi ve üretim

[Kaynak kaydı](../tools/map/satellite_sources.json), 3 Temmuz–31 Ağustos
2025 arasındaki 208 Sentinel-2B ve Sentinel-2C çekimini 136 MGRS karesi
altında listeler. Her `image` yolu `source` adresine eklenir. Doğal renkli
TCI dosyası, aynı çekimin SCL sınıf maskesi ve SAFE dizinindeki
`INSPIRE.xml` için SHA-256 özetleri ayrı ayrı sabittir. 208 kaydın tamamında
iki kullanım ve erişim alanı denetlendi. Mobil uygulama uydu servisine
bağlanmaz. Uydu rastrı paketle gelir. Sokak ve etiket katmanları kendi
mevcut ağ koşullarına tabidir.

[Üretici](../tools/map/build_satellite.py) önce düşük bulut ve boşluk
oranlı sahneleri seçer. SCL sınıfı 0 ve 1 olan pikselleri kullanmaz.
Bulut, gölge ve sirüs işaretli pikselleri mümkün olduğunda başka bir
çekimdeki geçerli piksellerle değiştirir. UTM bölgelerini birleştirir
ve her ili `provinces.geojson` içindeki kendi `bbox` dikdörtgeniyle
EPSG:3857'ye dönüştürür. Kuzey üst kenardadır. Yatay ve dikey ölçekler
aynıdır. Her örnekleme hücresinin merkezi doğrudan GDAL dönüşümüyle
karşılaştırılır. Eksen başına en çok 3 m hesaplama farkı kabul edilir.
Bu eşik uydunun konum doğruluğunu veya 3 m görüntü çözünürlüğünü anlatmaz.

Üretim ortamı Python 3.13, GDAL 3.10.3 (JP2OpenJPEG), NumPy 2.2.4 ve
Pillow 11.1.0 kullandı. Ayrı bir çalışma dizininde en az 4 GiB boş yer
ayır. Depo kökünde çalıştır.

```sh
/usr/bin/python3 tools/map/build_satellite.py --cache /tmp/citymate-sentinel
/usr/bin/python3 -m unittest discover -s tools/map
```

Varsayılan komut sabit kaynaklardan aynı çıktıları bekler. Önbellek
yeniden kullanılabilir. `--discover` yeni kaynak seçerek kayıt dosyasını
değiştirir. Kaynak yılı değişiminde lisans, atıf, karşılaştırma ve tüm
görüntü denetimleri yeniden yapılmalıdır. Eğik geçiş sınırlarında ve
açık denizde farklı çekimlerin renk geçişleri fark edilebilir.

### İlk üretim denetimi

- 81 il için 81 ayrı JPEG, toplam 28.829.335 bayt. Paket üst sınırı
  35 MiB. En uzun kenar Mersin’de 2048 piksel, diğer illerde en çok 1500
  pikseldir. Kaynak ayrıntısının yetersiz olduğu yüksek yakınlaştırmada
  bina veya kapı ayrıntısı beklenmemelidir.
- Tüm dikdörtgenlerde ve ayrıntılı il sınırlarına değen toplam
  73.351.090 pikselde eksik veri sayısı sıfır. İl maskesi içinde
  bulut, gölge veya sirüs işareti kalan oran yaklaşık %0,27.
  En yüksek oran Çanakkale’de yaklaşık %2,70. Bu ölçü sınıflandırmaya
  dayanır ve tüm görüntülerin bulutsuz olduğu anlamına gelmez.
- [Çevrimdışı denetimler](../tools/map/test_build_satellite.py)
  her ilin varlığını, ayrı dosya özetlerini, Web Mercator en-boy oranını,
  JPEG ve kaynak kayıtlarını, sınıf maskesi ölçülerini ve toplam paket
  boyutunu kontrol eder.

## Mersin belediye otobüsleri · 30 Aralık 2026

**Karar** — Kaynak teknik olarak incelenebiliyor. Bu incelemede ticari
kullanımı, saklamayı, dönüştürmeyi ve yeniden dağıtımı kapsayan açık bir
lisans veya yazılı izin bulunamadı. Zorunlu atıf ve aynı lisansla paylaşım
koşulları belirsiz. Kaynağın telif satırı kullanım izni veya veri tarihi
sayılmadı. CityMate'e tarife, durak veya güzergâh aktarılmadı.
[İzin ve veri erişimi talebi](mersin-ulasim-veri-talebi.md) 30 Aralık 2026
tarihinde belediyeye e-posta ile gönderildi. Yazılı yanıt bekleniyor.

### Resmî kaynakta gözlem

[Ulaşım portalında](https://ulasim.mersin.bel.tr/) [hat ve güzergâh](https://ulasim.mersin.bel.tr/hatveguzergahlar),
[duraklar](https://ulasim.mersin.bel.tr/duraklar), [tarifeler](https://ulasim.mersin.bel.tr/tarifeler)
ve [bölge seçimi](https://ulasim.mersin.bel.tr/geneltarifeler) açıldı.
Belediyenin [Ulaşım Dairesi](https://www.mersin.bel.tr/birimler/ulasim-dairesi-baskanligi)
ve [Toplu Taşıma Şubesi](https://www.mersin.bel.tr/birimler/1-977094947)
sayfaları da kontrol edildi. Olası `acikveri.mersin.bel.tr` adresine
ağ geçidi üzerinden bağlantı kurulamadı. Bu adreste portal olduğu doğrulanmadı.

Hat seçicinin yanıtında 130 farklı hat numarası, 128 gidiş ve 129 dönüş
olmak üzere 257 farklı numara-yön çifti bulundu. Her numaradan iki yön
üretmek güvenli değil. Yalnızca 10M'nin iki yönünde, sayfaların gösterim
için aldığı yanıtlar bellekte karşılaştırıldı. Ham veriler saklanmadı.

| Yön | Güzergâh noktası | Durak | Tarife satırı (hafta içi / cumartesi / pazar) |
| --- | ---: | ---: | ---: |
| 10M gidiş | 177 | 81 | 34 / 22 / 18 |
| 10M dönüş | 280 | 83 | 34 / 22 / 18 |

Her iki yönün çizgisi ve durakları uygulamadaki il sınırı içinde kaldı.
164 durak kaydının tamamı dönen liste sırasıyla kendi çizgisiyle 100 m
içinde eşleşti. İki çizgi de ters çevrilince kontrol başarısız oldu.
Bu bir iç tutarlılık kontrolü. Bağımsız saha ölçümü yapılmadı.
Yönlere ait duraklar ortak olabilir. Tarife satırı sayıları gerçekleşen
veya mutlaka işleyen sefer sayısını göstermez.

Örnek yanıtlarda durak sırasını belirten ayrı bir alan, sefer ile
durakları bağlayan kalıcı kimlik, tarife geçerlilik aralığı, tatil
takvimi veya son güncelleme zamanı görülmedi. Gözlem tarihini tarife
güncelleme tarihi olarak kullanma. Bu web arayüzünü düzenli içe aktarma
servisi olarak kullanmadan önce belediyenin desteklediği erişim yöntemini
ve güncelleme kurallarını doğrula.

### Diğer kaynaklar

[API Deposu](https://github.com/apideposu/public-api-deposu/blob/e48d4b06964ba2a5b7eaa1d768f2b4e5526d7281/README.md)
ve [Türkiye Ulaşım API](https://github.com/uzaylikafasi/turkiye-ulasim-api/blob/232ea6252283aa90d943d48987c85a76874ba848/README.md#L130)
portalın bulunmasına yardımcı oldu. Bu projelerin kod lisansları belediye
verisinin kullanım hakkını belirlemiyor.

| İncelenen katalog sürümü | Kapsam | `mersin` veya `tarsus` metin eşleşmesi |
| --- | --- | --- |
| [MobilityData GTFS Schedule](https://github.com/MobilityData/mobility-database-catalogs/tree/02e9e0f88b741841563ff0a2043e2079fb698474/catalogs/sources/gtfs/schedule) | 2.650 JSON, 26 Türkiye kaydı | 0 |
| [Transitland Atlas](https://github.com/transitland/transitland-atlas/tree/022ad94498864dfbad4e3fb360b757d82bd89659/feeds) | 807 JSON | 0 |

Her iki dizinde `git grep -ilE 'mersin|tarsus'` ile yapılan arama yalnızca
belirtilen sürümleri kapsar. Başka bir ad altında veya farklı bir kaynakta
yayın bulunabilir.

[Yerel GTFS aracı](../tools/transit/README.md) ayrı bir teknik kontroldür.
Mersin için resmî GTFS paketi henüz doğrulanmadı. ZIP denemelerinde yalnızca
test verileri kullanıldı. Portal örneği sadece coğrafi kontrolden geçti.
