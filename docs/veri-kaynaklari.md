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
