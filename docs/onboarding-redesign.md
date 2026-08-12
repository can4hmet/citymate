# Onboarding — Baştan Tasarım Planı

> Bu belge, ilk açılış akışının (`first_run_flow_screen.dart`) görsel olarak
> baştan yazılması için hazırlandı. Yeni bir oturumda **ilk iş** budur ve
> tek bir tutarlı geçişte yapılır: üç tanıtım slaydı yeni tasarıma geçip
> sonraki adımlar eski görünümde kalırsa akış bölünmüş görünür.

## Neden yeniden yazılıyor

Üç tanıtım slaydı aynı şehir planının aynı kadrajını kullanıyor ve
üzerlerine sırayla pin, hat ve indirme rozeti biniyor. Sonuç, üç ayrı ekran
değil, içeriği değişen tek bir ekran gibi okunuyor. Tek bir slaydı
değiştirmek (hat şeması denemesi) sorunu çözmedi; ekranın yarısı boş kaldı
ve akışın geri kalanıyla uyumsuzlaştı. Bu yüzden düzeltme değil, yeniden
tasarım gerekiyor.

## Araştırma özeti

- [Dribbble, 2026 UI/UX eğilimleri](https://dribbble.com/resources/agencies/trendsetter-ui-ux-design-agencies-of-2026):
  iri tipografi, katmanlı derinlik, modüler kart düzenleri, anlatıyı taşıyan
  (süslemeyen) hafif animasyon, kontrollü yoğunluk.
- [Dribbble, travel/onboarding koleksiyonu](https://dribbble.com/search/travel-app-onboarding-screen):
  tam ekran fotoğraf kırpması ve üç eşit kart artık şablon işareti sayılıyor;
  ayırt edici işler kompozisyonu her ekranda değiştiriyor.
- [Mobbin, launch screen kılavuzu](https://mobbin.com/glossary/launch-screen):
  açılış ve ilk ekran tek bir sürekli hareket olarak kurgulanmalı (bu kısım
  splash tarafında zaten uygulandı).

Alınan karar: **her slayt kendi kompozisyon ailesini kullanır**, ortak olan
yalnızca tipografi, zemin sistemi ve hareket dili olur.

## Zemin sistemi (tüm adımlarda ortak)

Bugün `MeshField` + `ContinuousRibbon` var ve her adımda aynı. Yerine
**tek bir zemin bileşeni** yazılır: `OnboardingField`.

- Üç katman: (1) tema zemini, (2) marka ailesinden iki yumuşak ışık lekesi,
  (3) ince tane (grain).
- Işık lekelerinin tonu **adım indeksine göre** kayar (mavi → petrol →
  menekşe, hepsi marka ailesi içinde). Kayma `page` kesirli değerine bağlıdır,
  yani kaydırırken sürekli değişir; adım atlarken 400 ms'de yumuşar.
- Şerit (`ContinuousRibbon`) korunur ama zeminin parçası olur, ayrı bir
  katman olarak kalmaz.
- Kural: zemin hiçbir zaman içeriğin okunabilirliğini düşürmez; metin
  bloklarının arkasında lekelerin yoğunluğu %40 azalır.

**Bu zemin akışın tamamında kullanılır** — tanıtım slaytları, tema adımı,
iki izin adımı, paywall ve son sayfa. Tasarımın bozulmaması için bu şart.

## Slayt kompozisyonları

Üçü de `_StepBody`'nin başlık + tek cümle yapısını korur; değişen, altındaki
gövdedir.

### 1. Tek şehir, tek harita — şehir-ada

- Harita tam ekran değil; **şehir sınırı siluetinin içine** kırpılır. Sınırın
  dışı zemin rengidir (§2'nin imza fikri).
- Sınır çizgisi kendini çizer (0–900 ms), ardından kategori pinleri tek tek
  yay fiziğiyle düşer (her biri 90 ms arayla, `easeOutBack`).
- Silueti tutan yeni dosya: `city_island.dart`. Şekil el yapımı bir çokgendir
  ve gerçek bir il sınırı iddiası taşımaz; yorum satırında bu açıkça yazılır.

### 2. Nasıl gideceğinizi bilin — hat şeması

- `transit_diagram.dart` bugün var ve doğru fikir, ama tek başına zayıf.
  Yeniden düzenlenir: şema sola alınır, sağ tarafa **sefer kartı** gelir
  (hat adı, ilk/son sefer, sıklık) ve şema çizilirken kart aşağıdan kayarak
  girer.
- Duraklar gerçek isimlerle kalır. Aktarma rozeti ikincil metin renginde.

### 3. İnternetsiz de yanınızda — kart destesi

- Harita kırpması yok. Şehir paketi üç kartlık bir deste olarak açılır
  (harita, işletme, ulaşım), hafif döndürülmüş, üst üste binmiş.
- Deste açılır (0–700 ms), sonra tek bir "İndirildi" çipine kapanır.
- Yeni dosya: `offline_stack.dart`.

## Sonraki adımların uyumlanması

Yapı değişmez, görünüm hizalanır:

- **Tema adımı**: kartlar aynı kalır, altına yeni zemin gelir; kart gölgesi
  ve kenarlığı slayt kartlarıyla aynı ölçeğe çekilir.
- **İzin adımları**: mevcut önizlemeler (bildirim kartları, konum kartı)
  korunur, kart dili slayt 3'ün destesiyle aynı yarıçap ve gölgeyi kullanır.
- **Paywall**: arma ve tablo aynı; yalnızca zemin ve kart yarıçapı hizalanır.
- **Son sayfa**: aynı; zemin ortak sistemden gelir.

## Hareket kuralları

- Her slaydın girişi kendi kompozisyonunu çizer; hiçbiri döngüye girmez
  (§1.9: boşta kare üretilmez).
- "Hareketi azalt" açıkken tüm zincirler son karesine atlar.
- Sayfa geçişinde zemin lekeleri kesirli sayfa değerini takip eder; içerik
  kademeli olarak (60 ms arayla) girer.
- Animasyonlar yalnızca `transform`/`opacity` üzerinden çalışır.

## Kabul ölçütleri

1. Üç slayt yan yana konduğunda üç ayrı kompozisyon ailesi görünür; hiçbiri
   diğerinin kadrajını tekrarlamaz.
2. Hiçbir ekranda içeriğin yarısından fazlası boş değildir.
3. Tanıtım slaytları ile tema/izin/paywall/son sayfa aynı zemini, aynı kart
   yarıçapını ve aynı gölgeyi kullanır.
4. Açık ve koyu temada cihazda görülür; 390x844 ekranda hiçbir buton katlanmaz.
5. `flutter analyze` temiz, tüm testler geçer, onboarding testleri yeni
   yapıya göre güncellenir.
