# Onboarding — Baştan Tasarım Planı

> İlk açılış akışının görsel olarak baştan yazılması için hazırlandı. Yeni
> bir oturumda **ilk iş** budur ve tek bir geçişte yapılır: üç tanıtım
> slaydı yeni tasarıma geçip sonraki adımlar eski görünümde kalırsa akış
> bölünmüş görünür.

## Karar: harita görseli kullanılmıyor

`app/assets/city/plan.jpg` ve ondan türeyen her şey (tam ekran harita
kırpması, `CityCanvas`, `city_map_geometry.dart`, `LocationPreview`'ın
harita arka planı) onboarding'den çıkar. Üç slaydın aynı kadrajı
paylaşması sorunun kendisiydi; hazır bir harita fotoğrafının üstüne katman
bindirmek de ürünün kendi arayüzünü göstermiyor, bir resmi gösteriyor.

Dosya, harita ekranı (Sürüm 1) kendi gerçek harita altlığını kurana kadar
depoda kalabilir ya da silinebilir; onboarding artık ona bağlı olmayacak.

## Referans okuması

Kullanıcının verdiği iki referans setinin ortak yapısı:

- Üstte küçük marka kilidi (işaret + kelime markası).
- Ekranın üst yarısı: **ürünün kendi arayüz parçalarının serbest kolajı** —
  kartlar, satırlar, çipler, rozetler. Hafifçe üst üste binmiş, biri öne
  çıkarılmış, yumuşak ve renk tonlu gölgeli, bazıları 1-2 derece döndürülmüş.
- Arka planda **doku**: noktalı ızgara / kesikli rota çizgisi. Fotoğraf değil.
- Alt yarı: iri, iki satırlık başlık; iki satırlık sessiz alt metin; nokta
  göstergesi; tek birincil buton.
- Koyu referansta aynı yapı, yüzeyler koyu, tek doygun aksan rengi.

Bizde bu yapı doğrudan uygulanabilir: CityMate'in arayüz parçaları zaten var
(işletme kartı, kategori çipi, hat satırı, indirme çipi, nöbetçi eczane
uyarısı). Kolaj bunlardan kurulur — **uydurma bileşen çizilmez, gerçek
bileşenlerin küçültülmüş hâli kullanılır.**

## Zemin sistemi (tüm adımlarda ortak)

Yeni tek bileşen: `OnboardingField`.

- Tema zemini + marka ailesinden iki yumuşak ışık lekesi + ince tane.
- Üstünde **noktalı ızgara** dokusu (§10'un sessiz yüzey kuralına uyacak
  yoğunlukta) ve slayttan slayda süren **kesikli rota çizgisi**; bu çizgi
  kolajdaki kartları birbirine bağlar ve kaydırdıkça kayar.
- Işık lekelerinin tonu kesirli sayfa değerine bağlı olarak kayar (mavi →
  petrol → menekşe, marka ailesi içinde).
- Metin bloklarının arkasında leke yoğunluğu %40 azalır.
- **Akışın tamamında kullanılır**: üç slayt, tema, iki izin, paywall, son
  sayfa. Düzenin bozulmamasının şartı budur.

## Slayt kolajları

Ortak iskelet: marka kilidi (üst), kolaj (üst yarı), başlık + tek cümle,
noktalar, buton (alt). Değişen, kolajın içeriği ve düzenidir.

### 1. Tek şehir, tek harita
- Öne çıkan: bir **işletme kartı** (kapak görseli yerine kategori renkli
  blok, ad, puan, mesafe, "şu an açık" çipi).
- Arkada: iki küçük kart yarısı, üstte kategori çipleri sırası
  (eczane/kafe/market), sağ altta şehir seçimi çipi ("İstanbul").
- Giriş: kartlar aşağıdan yukarı, 70 ms arayla, `easeOutBack`.

### 2. Nasıl gideceğinizi bilin
- Öne çıkan: **hat satırı** (metro rengi, hat adı, ilk/son sefer, sıklık).
- Arkada: durak listesi kartı, "en yakın durak 240 m" rozeti, aktarma çipi.
- Kesikli rota çizgisi bu slaytta kartların arasından geçer; çizim animasyonu
  soldan sağa.

### 3. İnternetsiz de yanınızda
- Öne çıkan: **indirme kartı** ("İstanbul · 48 MB", ilerleme çubuğu dolup
  "İndirildi" rozetine dönüşür).
- Arkada: uçak modu rozeti, çevrimdışı açılan işletme kartı.
- Kapanışta kartlar hafifçe birbirine yaklaşır (paketlenme hissi).

## Sonraki adımların uyumlanması

Yapı değişmez, görünüm hizalanır:

- **Tema adımı**: üç önizleme kartı aynı gölge ve yarıçapı alır; zemin ortak.
- **İzin adımları**: bildirim önizlemesi zaten kart kolajı; konum
  önizlemesindeki harita görseli, noktalı ızgara + konum noktası ile
  değiştirilir.
- **Paywall ve son sayfa**: yalnızca zemin ve kart dili hizalanır.

## Hareket kuralları

- Her slaydın kolajı girişte kademeli kurulur; hiçbiri döngüye girmez
  (§1.9: boşta kare üretilmez).
- Kesikli rota çizgisi yalnızca kaydırma sırasında hareket eder.
- "Hareketi azalt" açıkken tüm zincirler son karesine atlar.
- Yalnızca `transform` ve `opacity` üzerinden çalışır.

## Kabul ölçütleri

1. Hiçbir slaytta harita fotoğrafı yok; görünen her parça ürünün kendi
   arayüzünün bir parçası.
2. Üç slayt yan yana konduğunda üç ayrı kolaj görünür.
3. Hiçbir ekranın yarısından fazlası boş değil.
4. Tanıtım slaytları ile tema/izin/paywall/son sayfa aynı zemini, aynı kart
   yarıçapını ve aynı gölgeyi kullanır.
5. Açık ve koyu temada cihazda görülür; 390x844 ekranda hiçbir buton
   katlanmaz, hiçbir metin kırpılmaz.
6. `flutter analyze` temiz, tüm testler geçer, onboarding testleri yeni
   yapıya göre güncellenir.
