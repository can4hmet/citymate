# Onboarding — Tasarım Kaydı

> Bu dosya bir plan değil, **yapılmış işin kaydı**. Akış tasarlandı,
> cihazda denendi ve üç kez baştan yazıldı; burada duran şey son hâli ve
> ondan önce denenip bırakılanların neden bırakıldığı. Yeni bir tur
> başlarken önce bu liste okunur, aynı çıkmazlara ikinci kez girilmesin.

## Akışın yapısı

Tek route (`FirstRunFlowScreen`), içinde bir `PageView`, dokuz adım.

1–4. Tanıtım slaytları (yerler, hatlar, çevrimdışı, asistan)
5. Tema seçimi (açık / koyu / sistem)
6. Bildirim izni ön hazırlığı
7. Konum izni ön hazırlığı
8. Premium önizlemesi
9. Hesap seçimi (kayıt / giriş / misafir)

Kaydırma yalnızca slaytlar arasında açık; sonraki adımlar karar veya izin
istediği için kazayla geçilemesin diye kilitli.

## Zemin — `OnboardingField`

Bütün adımların altında tek bir yüzey var: tema zemini, marka ailesinden
iki yumuşak ışık, noktalı ızgara, ekranın altından geçen bir **yol** ve
ufuktaki şehir silueti. Yolun kenarında sayfa başına bir işletme pini
duruyor.

Kararların gerekçeleri:

- **Yol aşağıda (0.78h) ve dalgası düz.** Ekranın ortasından geçtiği
  sürümde her adımın içeriği onun üstüne oturuyordu; yol çoğunlukla
  kartların arkasında kalan bir çizgiydi. Aşağıda, içerikle alttaki
  kontroller arasındaki açık bantta geçiyor ve gerçekten görünüyor.
- **Yoldaki pinler durak işaretiyle aynı noktada değil.** Aynı kesirde
  çizildiklerinde tek bir karışık sembol gibi okunuyorlardı.
- **Zemin tüm adımlarda aynı.** Slaytlar bir zeminde, sonraki adımlar
  başka bir zeminde olduğunda akış ortasından ikiye bölünmüş görünüyordu.

## Slayt çizimleri — `SlideArtwork`

**Üç kez baştan yazıldı. Sırasıyla neden:**

1. **Tek harita fotoğrafı, üstüne katman.** Üç slayt aynı kadrajı
   paylaşıyordu; akış "içeriği değişen tek ekran" gibi okunuyordu ve
   ürünü değil, bir resmi gösteriyordu.
2. **Ürünün kendi kartlarından kolaj.** Ürüne sadıktı ama üç slayt da
   aynı yuvarlak kart, aynı kenarlık, aynı gölgeydi — tek görsel dilin üç
   kez tekrarı.
3. **Üç ayrı geometri, ikisi metinden.** Durak listesi ve halka + madde
   listesi, yanındaki tam genişlik haritanın yanında gözle görülür
   şekilde zayıf kalıyordu.

Şimdiki hâl: her slayt **tam genişlik bir çizim** ve her biri farklı
malzemeden.

| Slayt | Çizim | Etkileşim |
|---|---|---|
| Tek şehir, tek harita | Sokaklar, bina blokları, altı kategori pini | Her pin tıklanabilir; seçilen pin büyür ve balonu işletmeyi yazar |
| Nasıl gideceğinizi bilin | Blok ve pin yok; üç güzergâh, seçili hattın durakları isimli | Hat rozetine dokunmak o hattı öne getirir |
| İnternetsiz de yanınızda | Plan soldan sağa renklenirken halka bir kez dolar | Yok — tek "olay" slaydı |
| Şehri bilen bir asistan | Sohbet: soru balonu ve asistanın uygulama içinden verdiği cevap | Örnek sorulara dokunmak cevabı değiştirir |

Ortak olan tek şey hareket (kademeli giriş, sonlu, "hareketi azalt"ta
atlanır) ve palet. Kart paylaşmıyorlar — bilerek.

**Çizim kuralları (üçünde de aynı sebeple):**

- Çizim ekranın iki yanından taşar, üstte ve altta maske ile zemine
  karışır. Maske dikey çalıştığı için hiçbir çizgi üstten veya alttan
  bitmez — biten çizgi, maskenin dışında havada kalan bir uç olarak
  görünüyordu. Hatlar ve sokaklar yalnızca yanlardan çıkar.
- Etiketler kendi durağının tam üstünde, ortalanmış ve opak bir plaka
  üstünde durur. Yana sabit boşlukla asıldıkları sürümde her biri
  durağına farklı uzaklıktaydı ve dağınık görünüyordu; çıplak metin
  hâlinde ise altından hat geçtiğinde okunmuyordu.

## Sonraki adımların görünümü

- **Tema adımı**: üç gerçek uygulama önizlemesi, hiçbiri önceden seçili
  değil — seçilmiş görünen bir varsayılan, kimsenin diğer ikisine
  bakmamasına yol açıyor.
- **İzin adımları**: iznin ne satın aldığı çiziliyor; tek buton, çünkü
  reddetme zaten işletim sisteminin diyaloğunda var.
- **Premium ve son sayfa**: alttaki metinlerin altında zemin sönüyor
  (gradyan scrim). Siluetin üstüne düşen küçük punto okunmuyordu; panel
  yerine scrim, çünkü sert kenarlı bir levha kenarı olmayan bir zeminin
  ortasına çizgi çeker.
- **Son sayfa**: üstte yazılı logo yok. İşaret sayfanın ortasında, yazısız;
  başlığın üstündeki kilit hem aynı ismi iki kez söylüyordu hem de tek
  cümleyi ekranın ortasına itiyordu.

## Premium · 14 Aralık 2026

İzin sorularından sonra kullanıcı ücretsiz devam edebilir veya iki dönemin
fiyatlarını ve özelliklerini inceleyebilir. Bu adımda mağaza bağlantısı yok.
Bir dönemi seçmek abonelik veya deneme başlatmaz. Fiyatların tek kaynağı
`PremiumPlan` olmaya devam eder. Gerçek satış başladığında tutar ve dönem
mağazadan doğrulanmalı.

### İncelenen üç uygulama örneği

Kaynak kodları üzerinden incelenen kararlar aşağıdadır.

| Örnek | Gözlem | CityMate kararı |
|---|---|---|
| [OsmAnd Android · ChoosePlanFragment](https://github.com/osmandapp/OsmAnd/blob/defc50c3e958109cd2ab3b87e84c58cd414d47af/OsmAnd/src/net/osmand/plus/chooseplan/ChoosePlanFragment.java#L124-L189) | Ekran okuyucuya özelliği ve ait olduğu planı birlikte söylüyor. Kullanıcı teklifi erteleyebiliyor. | Her iki sürümdeki haklar ile Premium’a eklenenler ayrı gruplar. Ücretsiz devam düğmesi ekranın altında kalıyor. |
| [RevenueCat iOS · Template2View](https://github.com/RevenueCat/purchases-ios/blob/bea3eb13c9a379ecf9c4e325d2fb21f8690bd9cf/RevenueCatUI/Templates/Template2View.swift#L69-L191) | Dikey yerleşimde kaydırılan içerik, seçili döneme bağlı açıklama ve ayrı alt eylem var. | Yıllık ve aylık seçenekler tam genişlikte iki satır. Fiyat, dönem ve seçim durumu birlikte okunuyor. |
| [Telegram iOS · PremiumIntroScreen](https://github.com/TelegramMessenger/Telegram-iOS/blob/4334a025cfdfcbf10ed5d98d5f07914797e7c19f/submodules/PremiumUI/Sources/PremiumIntroScreen.swift) | Özellikler kendi başlık ve açıklamalarıyla sunuluyor. Koşullar ile gizlilik ayrı bağlantılar. | İlk görünümde üç yarar öne çıkıyor. Tam karşılaştırma isteğe bağlı açılıyor. Belgelerden geri dönünce seçim korunuyor. |

### Yerleşim ve yazı boyutu

- Önceki sürümde fiyatlar ve eylemler sabit alandaydı. Karşılaştırma
  tablosu kalan yüksekliğe göre küçülüyordu. Yeni sürümde başlık, özellikler,
  dönemler ve yasal bağlantılar tek dikey alanda kaydırılır.
- Açık ve koyu tema ortak Baloo 2 ve Manrope stillerini kullanır. Tema
  değişimi puntoyu, ağırlığı, satır yüksekliğini ve harf aralığını değiştirmez.
  Kullanıcının sistem yazı ölçeği her iki temada da geçerlidir.
- Önceki açık tema örneği 360 × 740 ve %130 yazıyla, koyu tema örneği
  390 × 844 ve %100 yazıyla alınmıştı. Tema karşılaştırmasında her iki
  sütun için de aynı ekran ve yazı ölçeği kullanılmalı.
- Başlıktaki minyatür kıyı kenti, indirilen şehir paketini temsil eder.
  Katlı haritadaki büyük işaret küçük ekranda ayrıntıları kapatıyordu.
  Mersin sahilinden esinlenen yeni illüstrasyon CityMate için OpenAI görsel
  üretim aracıyla oluşturuldu. Kule ve sahil temsili, konum verisi içermez.
  `assets/city/premium_coast.webp` saydamdır ve uygulamada paketlenir.
  Görsel yüklenmeden önce de 168/144 oranında yer ayrılır. Genişlik yetmezse
  üstte ortalanır. Fiyat veya karşılaştırma seçimi görseli değiştirmez.
- Birincil düğmelerde aynı üç marka tonu kullanılır. Beyaz yazının doku
  üzerinde okunması için `AppGradients.primaryButton` ilk iki tonu bir kez
  koyulaştırır. Bu düzeltme tüm etkin birincil `AppButton` düğmelerini kapsar.

### Aynı ölçekte iki tema

| Açık · 390 × 844 · %100 | Koyu · 390 × 844 · %100 |
|---|---|
| ![Açık temada Premium ekranı](kanit/2026-12-14/premium-acik.webp) | ![Koyu temada Premium ekranı](kanit/2026-12-14/premium-koyu.webp) |

[Özelliklerin tamamı](kanit/2026-12-14/premium-karsilastirma.webp) ·
[360 × 740 ve %130 yazıyla fiyatlar](kanit/2026-12-14/premium-buyuk-yazi.webp) ·
[320 × 568 ve %200 yazıyla başlık](kanit/2026-12-14/premium-iki-kat.webp)

Görseller Flutter widget testinde uygulamanın kendi fontlarıyla alındı.
Açık ve koyu temada 390 × 844 ve 430 × 932 için %100, 360 × 740 için
%130, 320 × 568 için %150 ve %200 sistem yazı ölçeği kullanıldı.
Her birinde iki izni reddet, Premium ekranında aylık planı seç,
karşılaştırmayı aç ve aşağı kaydır. Fiyatlara ve belgelere erişilebilmeli.
Ücretsiz devam seçeneği kaydırma boyunca erişilebilir kalmalı.

## Açılış (splash) ile ilişkisi

Açılış ekranının portalı **gidilecek ekranı** arkasında çizer. Her açılışta
tanıtım akışını çizdiği sürümde, dönen kullanıcı ilk slaydı birkaç kare
görüp sonra uygulamaya kesiliyordu. Bunu yakalayan test kare kare ilerler;
`pumpAndSettle` bu hatayı göremez.

## Hareket kuralları

- Girişler kademeli, hepsi sonlu; hiçbiri döngüye girmez (§1.9).
- Yol ve ufuk yalnızca sayfa kaydıkça hareket eder; boşta kare üretilmez.
- "Hareketi azalt" açıkken tüm zincirler son karesine atlar.

## Kabul ölçütleri

1. Hiçbir slaytta harita fotoğrafı yok; görünen her parça ürünün kendi
   arayüzü.
2. Dört slayt yan yana konduğunda dört ayrı çizim görünür — paylaşılan
   kart yok.
3. Hiçbir çizgi üstteki veya alttaki maskeden taşmaz.
4. Alttaki nokta göstergesi iki temada da görünür; hiçbir metin siluetin
   üstünde okunamaz hâlde kalmaz.
5. Dönen kullanıcı akıştan tek kare bile görmez.
6. `flutter analyze` temiz, tüm testler geçer.
