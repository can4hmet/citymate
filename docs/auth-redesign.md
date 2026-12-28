# Giriş ve kayıt ekranlarının yeniden tasarımı

CLAUDE.md §1.3 her ekran için en az üç referansın incelenmesini ve alınan
kararın gerekçesinin not edilmesini şart koşuyor. Bu dosya o kaydı tutar.

## Neyin yerine geçti

Önceki tasarım: ekranın tamamını kaplayan, sürekli hareket eden beş renkli
leke (`AuroraMesh`) ve ortasında yüzen tek bir cam panel. Dört ayrı kuralı
aynı anda çiğniyordu:

| Sorun | Kural |
|---|---|
| Renk tamamen süs olarak kullanılmış | §10 — "Renk veridir, süs değildir" |
| Arkasında bulanıklaştıracak içerik olmayan cam; üstelik cam içinde cam (geri düğmesi + marka diski) | §10 — cam yalnızca gerçekten bir şeyin üstünde yüzen panellerde |
| Marka, başlık, alt başlık, form, altbilgi — hepsi ortalanmış | §1.2 — "her şey ortalanmış düzenler" yasak |
| Form sayfa boyu kaydırma içinde | Kullanıcı isteği: tek sayfaya sığsın |

Ayrıca ürünün kendi kimliğiyle ilgisi yoktu: gradyanlı mavi bir konum pini
olan marka ile pastel bir duvar kâğıdı yan yana duruyordu.

## Referanslar

**1. Authgear — Login & Signup UX Guide (2025/26).**
Alınanlar: en baştan yalnızca zorunlu alanı iste (kayıtta ad + e-posta +
şifre, profil detayları sonraya); "şifreyi tekrar girin" alanı yerine
göster/gizle düğmesi; hata mesajı sorunlu alanın yanında, formun tepesinde
değil; 2–3 giriş yöntemi yeter, fazlası gürültü; klavye açıkken alanlar
görünür kalmalı.
Bu yüzden: giriş ekranında boş alan hatası artık alanın kendi altında
yazıyor, üstte bir uyarı bloğu olarak değil. Yöntem sayısı üçten ikiye indi
(Apple yalnız Apple platformlarında).

**2. Muzli "60+ Login screen" derlemesi ve Eleken'in SaaS login sayfası
derlemesi.** Güncel işlerde tekrar eden kompozisyon: üstte ürünün kendi
görsel diliyle dolu markalı bir blok, altında açık renkli bir form yaprağı,
başlık sola yaslı.
Bu yüzden: gradyan bant + üstüne binen yaprak yapısı. Birebir kopya değil —
banttaki görsel dil ürünün kendi ulaşım hatları.

**3. Telerik — Best Practices for Designing the Mobile App Login Screen.**
Klavyenin ekranın yarısını kaplayıp alanları örtmesi en sık yapılan hata;
ağır arka plan görselleri açılışı yavaşlatır.
Bu yüzden: klavye açıldığında bant 60px'lik bir raya katlanıyor ve
kazanılan ~190px forma gidiyor. Arka plan bir görsel değil, iki gradyan ve
üç bezier eğrisi — açılışta indirilecek hiçbir şey yok.

**4. (İç referans) CLAUDE.md §10 ve uygulamanın kendi onboarding çizimleri.**
§10 zaten bu ekranı tarif ediyor: *"Bu gradyan birincil butonlarda,
**giriş/kayıt ekranlarının üst bandında** ve açılış ekranında görünür"* ve
*"Marka gradyanının üzerinde ulaşım hatlarının akan bandı"*. Yeni tasarım
bir buluş değil, dokümanın kendi tarifine dönüş.

## Belge kabulü · 17 Aralık 2026

Eksik kabul adımı giriş ekranının mevcut tasarımını kullanır. Yukarıdaki
referanslardan Authgear’ın alan yanında hata gösterimini, Muzli ve Eleken’in
sola hizalı tek panelini ve Telerik’in dar ekranda kaydırılabilen form
yaklaşımını sürdürür. Yeni bir görsel veya yazı ölçeği eklenmez.

Bu adımda önce üç belge ayrı ayrı okunabilir. Ardından boş bir onay kutusu
ve tek bir onay düğmesi gelir. Belgeyi açıp kapatmak kabul sayılmaz.
Kullanıcı çıkış yapabilir. Pazarlama izni vermek yalnız Ayarlar’da mümkündür.
Mevcut izni geri almak veya hesabı silmek için belgeleri kabul etmek gerekmez.
Bu işlemler “Hesap seçenekleri” altında yer alır. Hesap silme için Ayarlar’la
aynı uyarı ve iptal seçeneği gösterilir. Doğrulanan kabul sunucuda kayıtlıysa
soru tekrarlanmaz.

## Kararlar

**Bant — imza.** Marka gradyanı + tane dokusu + kendini bir kez çizen ulaşım
hatları. Hatlar her ekranda farklı bir "sahne" çiziyor (`AuthBandScene`):
giriş = tek pinde buluşan üç varış hattı, kayıt = iki yerleşik hattın yanına
döşenen yeni bir hat, ara adımlar = iki sakin paralel. Bu, aynı tasarımın
üçüncü sürümünün ("her ekranda aynı mavi blok") başarısız olma sebebine
verilen cevap.

**Katlanma — riskin alındığı yer.** Bir alana odaklanıldığında bant
katlanıyor, çözüldüğünde geri açılıyor. Hem §4'ün imza kamera hareketinin
form üzerindeki karşılığı, hem de "klavye açıkken tek sayfa" sözünü
tutmanın tek yolu. "Hareketi azalt" açıkken anında geçiyor.

**Kaydırma yok — nasıl garanti ediliyor.** Yaprak tek bir kaydırma görünümü;
içindeki sütun `spaceBetween` ile en az viewport yüksekliğinde. Yer varsa
form üstte, altbilgi dipte, hareket yok. Yer yoksa (320px ekran, 1.3×
yazı) taşma yerine kaydırma devreye giriyor — kırpmak seçenek değil.
`IntrinsicHeight` + `Spacer` alternatifi kasıtlı olarak kullanılmadı: kod
ekranındaki OTP kutuları `LayoutBuilder` kullanıyor ve `LayoutBuilder`
bir `IntrinsicHeight` içinde doğrudan hata fırlatıyor.

**Kısa ekranda kademeli düşürme.** Viewport 600px'in altındaysa bant zaten
katlanmış açılıyor (§1.9). 210px'lik resim 568px'lik bir ekranda forma
üçte bir yer bırakıyordu.

**Neler çıkarıldı.** `AuroraMesh` (bu akıştan; onboarding hâlâ kullanıyor),
cam paneller, 66px'lik marka diski, banttaki "CityMate" kelime markası
(ulaşım hatları harflerin üstünden geçiyordu ve isim zaten launcher
ikonunda, splash'te ve gelinen ekranda yazıyor), giriş ekranındaki tam
genişlikte "Misafir olarak devam et" butonu (banttaki sağ üst köşeye
taşındı), giriş ekranındaki güvenlik notu (yalnız kayıtta kaldı — verinin
ilk kez teslim edildiği yer orası), "Şifremi unuttum" için ayrılmış tam
satır (şifre alanının etiket satırına taşındı).

**Renk.** Yeni bir palet yok. Bant üç marka durağı, hatlar haritanın kendi
ulaşım renkleri. Otobüs hakisi ve minibüs kiremiti bant üzerinde çamura
dönüştüğü için bu ekranda kullanılmıyor; metro camgöbeği, tramvay moru ve
deniz yeşili kalıyor. Beyaz metnin kontrastı, gradyanın alt yarısı ve
alttan yukarı doğru koyulaşan ince bir örtü ile ≥4.5:1 tutuluyor.

## Doğrulama

- `flutter analyze`: temiz.
- `flutter test`: 247 test geçiyor. `auth_layout_test.dart` altı auth
  ekranını 320×568 ve 412×915'te, iki temada, 1.0× ve 1.3× yazı ölçeğinde
  taşma açısından denetliyor.
- Emülatörde (1080×2424) elle: giriş ve kayıt, açık ve koyu tema, klavye
  açık ve kapalı.

## Ayarlar’da görünen ad · 22 Aralık 2026

Profil düzenleme, Ayarlar’ın Hesap grubundaki “Profil bilgileri” satırından açılır. Adı değiştirmek için yeni bir sayfa gerekmez. Mevcut alt panelde tek bir alan ile Kaydet ve Vazgeç düğmeleri yer alır. Bu formda aşağı sürükleme kapalıdır. Kayıt sürerken dışarı dokunmak veya geri gitmek taslağı silmez. Hata durumunda kullanıcı aynı adı tekrar gönderebilir, düzenleyebilir ya da vazgeçebilir.

- Authgear’ın [yukarıda incelenen](#referanslar) alan yanında hata gösterimi, kullanıcının hatayı gördüğü yerde düzeltebilmesini sağlar. Ağ hatası yazılan adı silmez.
- Muzli ve Eleken örneklerindeki sola hizalı başlık ve tek form, Ayarlar’daki mevcut panel ve metin stilleriyle korunur. Ana ekrandaki marka bandını panelde tekrar etmeye gerek yoktur.
- Telerik’in klavye önerisi doğrultusunda panelin kullanılabilen yüksekliği klavyeye göre daralır. Küçük ekranda veya büyük yazıda içeriğe kaydırarak ulaşılır.

Kayıtta yazılan ad sonradan değişebilir. Bu nedenle Ayarlar’daki ad, baş harf ve hesap türü oturum sahibinin profilinden okunur. Görünen adı değiştirmek e-posta adresini, hesap türünü veya belge kararlarını değiştirmez.

## Ayarlar’da e-posta adresi · 28 Aralık 2026

Hesap grubundaki “E-posta adresi” satırı, doğrulanmış adresi olan üyeye ayrı bir alt panel açar. Profil bilgilerini kaydetmek hemen sonuç verir. E-posta değişikliğinde ise kişinin iki posta kutusuna da erişmesi gerekir. Bu yüzden gönderimden önce mevcut adresi gösteririz ve iki ayrı altı haneli kod gerekeceğini açıklarız.

[Mevcut tasarım incelemesinden](#referanslar) Authgear’ın alan yanında doğrulama yaklaşımını, Muzli ve Eleken’in tek form düzenini ve Telerik’in klavye açıldığında kaydırılabilen panel önerisini koruyoruz. Kullanıcı, elindeki kodun geldiği adresi seçer. Altıncı hanede kod denetlenir. İlk onaydan sonra alan temizlenir ve diğer adres seçilir. Ayarlar başlığı iki kod da kabul edilene kadar eski adresi gösterir.

Adres düzeltildiğinde veya kodlar yeniden istendiğinde iki yeni kod gerekir. Paneli kapatmak isteği iptal etmez. Tekrar açıldığında Auth bekleyen adresi bildirir. Hangi kodun kullanıldığını bildirmediğinden kullanıcıya adres seçimi yeniden sunulur. Kodlar kalıcı olarak saklanmaz.
