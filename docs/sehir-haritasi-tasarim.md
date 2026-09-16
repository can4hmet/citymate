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
