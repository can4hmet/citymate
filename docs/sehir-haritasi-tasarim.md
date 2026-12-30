# Şehir haritası ekranı — görsel iyileştirme kaydı

CLAUDE.md §1.3 her ekran için en az üç referansın incelenmesini ve alınan
kararın gerekçesinin not edilmesini şart koşuyor. Bu dosya o kaydı tutar.

## Neyin yerine geçti

Önceki durum dört ayrı kuralı aynı anda çiğniyordu:

| Sorun | Kural |
|---|---|
| Yükleniyor durumu boş `SizedBox.expand()` — ve stil çözüldükten sonra harita hazır olana kadar da aynı boşluk sürüyor | §1.6 madde 2 — her durum tasarlanmalı |
| Şehir değiştir kontrolü `viewList` (liste) glifiyle çiziliyor | §10 — ikon tutarlılığı, bir glif tek bir anlam taşır |
| Şehir adı `label` stiliyle (Manrope 800, UI etiketi) yazılıyor | §10 — özel isim bir buton başlığı gibi dizilmemeli |
| OSM atıf rozeti üst-sol köşede, rayın altında kalıyor | §12 — atıf zorunlu ve görünür kalmalı, üst üste binmemeli |

## Referanslar

**1. Citymapper — şehir/yer görünümü.** Bu ürün sınıfına en yakın rakip:
tek şehir odaklı, ulaşım bilgili bir rehber. Harita neredeyse çıplak; üstte
iki kontrolden fazlası yok. Bu yüzden: rayı üç bölgeye indirdik (çık, kimlik,
hesap) — dördüncü bir öğe eklemedik.

**2. Google Maps — tek nokta görünümü.** Kontrol köşeleri ile atıf/telif
köşesi hiçbir zaman üst üste binmiyor, hep karşılıklı köşelerde. Bu yüzden:
atıf rozetini üst-sol raydan alıp boş kalan sağ-alt köşeye taşıdık.

**3. Airbnb — harita görünümü.** Liste kartındaki kompakt kimlik biçimini
(plaka gibi) haritanın kendi üstündeki etiketlerde de birebir kullanıyor —
aynı ürün içinde aynı kimlik dilini tekrar ediyor. Bu yüzden: seçim
kartındaki (`_Selection`) plaka + isim eşleşmesini burada da, ölçeği
küçültülmüş hâliyle, aynen kullandık — yeni bir kimlik biçimi icat etmedik.

## Kararlar

**Yükleniyor durumu — ilin kendi silueti.** `ProvinceOutline` ve
`ProvinceGlyph` zaten paketten, ekran dışı bir iş parçacığında ayrıştırılmış
durumda; kart boyutundaki (64px) bileşeni büyük ölçekte yeniden çağırmak,
yeni bir çizim yolu açmaktan daha ucuz ve daha doğru. Renk her zaman
`colors.brand` — bu ekrana yalnızca zaten açık bir il için girilir, kapalı
duruma hiç girmez.

**Boşluk üç kademeli, tek gösterim.** Atlas henüz yokken zemin tek başına;
il bilgisi varken plaka+isim; siluet ayrıştığında o da kendi ayrılmış
boşluğuna soluklanarak eklenir. Hiçbir kademe bir öncekinin yerini
"değiştirmiyor" — üstüne ekleniyor, böylece hiçbir yeniden düzenleme
(reflow) yaşanmıyor.

**Asıl boşluk, isimlendirilenin bir katman altındaydı.** `base.when()`
çözüldüğü an yükleniyor dalı devre dışı kalıyor, ama harita yüzeyi kendi
`_ready` bayrağı gelene kadar hâlâ görünmez (opaklık 0) — bu yüzden gerçek
boşluk stil JSON'unun okunmasıyla değil, harita karosunun yüklenmesiyle
sınırlı, ve daha uzun sürüyor. Siluet sahnesini `base.when()`'in bir dalı
değil, yığının kalıcı alt katmanı yaptık; harita üstüne çöktüğünde
kaybolmuş gibi görünüyor, aslında hep oradaydı.

**"Şehir değiştir" ikonu — `map-pinned`.** Önerilen üç adaydan
(`arrow-left-right`, `repeat`, `map-pinned`) ikisi soyut (takas, döngü);
`map-pinned` hedef ekranın kendisini — üstünde pin olan bir harita —
çiziyor, bu yüzden etiket okunmadan önce bile ne yaptığını söylüyor. Aynı
zamanda mevcut dekoratif `mapPin` ikonunun yerini alıyor, rayda iki farklı
harita-ailesi glifi yerine tek, işlevsel bir tane bırakıyor.

**Atıf — sağ-alt köşe.** Eklentinin kendi varsayılanı zaten bu; kod
tarafında sabit `topLeft` değeri raydaki çakışmanın doğrudan sebebiydi.
Bu ekran atıfı gösteren tek yüzey olduğu için değişiklik güvenli.

## Kabul ölçütleri

1. Ne atlas ne de harita stili yüklenirken ekranda boş, içeriksiz bir kare
   yok — her ikisinde de ilin kendi verisiyle bir şey görünüyor.
2. Harita hazır olana kadar (stil çözüldükten sonra bile) siluet sahnesi
   görünür kalıyor; harita üstüne kesintisiz soluklanarak biniyor.
3. Ray: doğru ikon, başlık stilinde şehir adı, atıf rayla çakışmıyor.
4. Temel bir baz katmanı hatası veya geometri eksikliği gerçek bir
   `AppEmptyState` ile karşılanıyor, boş kare kalmıyor.
5. İki temada da, uzun il adlarında (Kahramanmaraş, Afyonkarahisar) taşma
   yok.
6. `flutter analyze` temiz, mevcut testler geçiyor.

---

# Zoom motoru — kademeli detay ayarları (B2)

81 il açıldıktan sonra (§14 sapması, bkz. commit `44e1f63`) varış zoom'u
ile en uzak/en yakın uçlar ölçüldü (B0, `arrival_zoom_test.dart`): küçük
telefonda Antalya z5.97'de, Yalova z9.24'te açılıyor. OpenFreeMap'ten
devralınan stil zaten kademeli (bina minzoom 12, yol katmanları z6-11
arası geçiş yapıyor) — bu tur, devralınanı CityMate'in kendi sözlerine
(§4, §10) uydurmak için ayar, sıfırdan sistem değil.

## Referanslar ve kararlar

**1. Varış anı (z6-7, büyük iller) — kabul edildi, ekleme yapılmadı.**
Google Maps ve Apple Maps'in bölgesel/geniş zoom görünümü aynı katman
ailesini gösteriyor: anayol iskeleti, su, yerleşim tonu, büyük yer
etiketleri — rastgele eksik değil, tutarlı bir hiyerarşi. Dosyada
doğrulandı: `landuse_park` zoom sınırı yok (her zaman çizilir),
`landuse_residential` maxzoom 9 (varışta zaten görünür). Citymapper
referansı (bu dosyanın ilk bölümü) zaten "seyrek ama yapılı" felsefesini
onaylamıştı. Yapay bir highway_minor erken-belirme veya doku eklemek,
veri zaten doğru şeyi söylerken çözülmemiş bir soruna çözüm üretmek olur.

**2. `place_suburb`/`place_other` (mahalle-semt) maxzoom 15/14 → 18.**
OSM Carto (osm.org'un kendi varsayılan stili) aynı etiket sınıfını z18'e
kadar tutuyor — CLAUDE.md §4'ün iki kez tekrarladığı "sokak, mahalle ve
semt isimleri okunabilir kalır" sözü burada kırılıyordu. `place_other`
katmanı Türkiye verisinde *mahalle* sınıfını taşıyor (`neighbourhood`
filtresi) — sadece `place_suburb`'ü düzeltmek sözün yarısını kırık
bırakırdı. `place_city_large` (büyük şehir adı) maxzoom 12'de kalıyor —
zaten `building` minzoom 12 ile aynı noktada, "artık şehrin içindesin"
anını iki katman birden işaretliyor, dokunulmadı.

**3. Bina belirmesi — sert anahtar yerine opaklık rampası.**
Mapbox Streets aynı OSM-ailesi veride binaları tek karede değil,
kısa bir zoom aralığında belirterek çiziyor; Google/Apple'ın "hiçbir
durum aniden değişmez" kuralıyla aynı aile. minzoom 12 sabit kalıyor
(OSM topluluk kuralı ile devralınan stilin kendisi burada zaten
örtüşüyor, dokunulmadı) — üstüne
`fill-opacity: interpolate linear zoom 12→0, 13→0.35, 14→1.0` eklendi.
Dürüstlük notu: OpenMapTiles'ın `building` katmanında büyüklük/sıra
alanı yok, yani Mapbox'taki gibi "önce büyük binalar" sıralaması
yapılamıyor — bu sadece zamanlamayı yumuşatıyor, sırayı değil.

**4. z11 anayol devri — sert anahtar yerine 1 birimlik geçiş (z10.5-11.5).**
Ölçüldü: z11'de `highway_major_subtle` (~5px, roadCasing) tek karede
`highway_major_casing` (~3.5px) + `highway_major_inner` (~2.4px,
paletin en parlak rengi) ikilisine dönüşüyor — hem kalınlık hem parlaklık
aynı anda sıçrıyor. CLAUDE.md §1.5'in "aynı amaçlı öğe aniden değişmez"
ilkesiyle aynı kategori. Geçiş genişliği (1 birim) rastgele değil —
dosyanın kendi `highway_major_subtle` kalınlık rampası da z6-8 arası,
yani 2 birimlik bir hız zaten var; 1 birim ondan daha da yumuşak.

**5. Uzun Türkçe isimler — `text-padding: 4` (5 yer-etiketi katmanı).**
Dosyada `text-padding` hiç kullanılmıyor (varsayılan 2px), `text-size`
hiçbir yer etiketinde zoom'a göre değişmiyor — yoğunluk tamamen maxzoom
kesimiyle kontrol ediliyor (madde 2). OSM Carto yer etiketlerinde daha
cömert boşluk (5px+) kullanıyor — Kahramanmaraş/Afyonkarahisar gibi uzun
adların komşu etiketle çakışmaması için doğrudan emsal. `text-size`
küçültülmedi: dosyada hiç örneği yok ve zaten okunaklı kısa adları
gereksiz yere küçültürdü — çakışmayı MapLibre'nin çakışma motoru çözüyor,
glif boyutu değil.

**6. `boundary_state` şehir ekranında filtrelendi (`buildCityMapStyle`
içinde, üreticide değil).** Kanıt mantıksal: `boundary_state` (admin_level
4, il sınırı) hiç zoom sınırı olmadan her yerde çiziliyor; şehir maskesi
(`city_mask.dart`) açık ilin dışındaki her şeyi zemin rengiyle kaplıyor —
yani maskenin deliği dışında kalan hiçbir `boundary_state` parçası görünmez
kalır, delikteki tek parça da tam olarak açık ilin kendi sınırıdır. Bu,
`cityEdgeLayerId`'in zaten çizdiği aynı çizgi — iki ayrı kaynaktan
(OSM'in kendi çizgisi vs. CityMate'in `provinces.geojson`'ı) aynı sınırı
çizmek, köşelerde birbirinden kayan iki çizgi demek. `city_mask.dart`'ın
kendi yorumu bu riski zaten adlandırmış ("bir buçuk piksel kayan iki
kenar, istenmeyen bir parlama gibi okunur") — aynı mantık buraya da
uygulandı. Seçici/il seçimi ekranı `boundary_state`'e komşu illerin
sınırları için hâlâ ihtiyaç duyabileceğinden üreticiden değil, sadece
şehir ekranının kendi stil birleştirme adımından kaldırıldı.

## Kabul ölçütleri (B2)

1. Her zoom kademesi (z8, z11, z12, z14, z16) tasarlanmış bir durum —
   hiçbiri "tesadüfen öyle çıktı" değil.
2. İl seçimi ve şehir haritası uygulamayla birlikte açık ve koyu görünüme geçer. Sistem seçiliyken telefondaki tema değişimi de sınanır.
3. Uzun Türkçe adlarda (Kahramanmaraş, Afyonkarahisar, Şereflikoçhisar)
   her kademede çakışma/taşma yok.
4. Hiçbir geçiş tek karede "sıçramıyor" — bina belirmesi, anayol devri,
   ikisi de rampalı.
5. `boundary_state` ile `cityEdgeLayerId` arasında çift çizgi/parlama yok.
6. Gerçek OpenFreeMap karoları üzerinde, gerçek ilde test edilmiş —
   sahte veri yok.
7. `flutter analyze` temiz, native stil doğrulaması ve testler geçiyor.
