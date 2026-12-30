# 🏙️ CityMate — Şehir Rehberi

> Navigasyon değil, bilgi: seçtiğiniz şehirdeki işletmeleri ve ulaşım ağını tek haritada keşfedin.

| | |
|---|---|
| **Ürün** | CityMate (Şehir Rehberi) |
| **Platform** | Mobil uygulama (iOS + Android) |
| **Tip** | Çift taraflı platform (Kullanıcı + İşletme) |
| **Model** | Freemium (Ücretsiz + Premium abonelik) |
| **Kalite hedefi** | Piyasadaki en iyi uygulamalarla aynı seviye |

Bu doküman uygulamanın **içeriğini** ve **hangi kalite standardında yapılacağını** tanımlar.

---

## İçindekiler

1. [Kalite Standardı ve Yapım Kuralları](#1-kalite-standardı-ve-yapım-kuralları)
2. [Ürün Tanımı ve Konumlandırma](#2-ürün-tanımı-ve-konumlandırma)
3. [Hedef Kitle](#3-hedef-kitle)
4. [Kullanıcı Tarafında Neler Var](#4-kullanıcı-tarafında-neler-var)
5. [Toplu Taşıma Katmanı](#5-toplu-taşıma-katmanı)
6. [İşletme Tarafında Neler Var](#6-i̇şletme-tarafında-neler-var)
7. [Yönetim ve Moderasyon Paneli](#7-yönetim-ve-moderasyon-paneli)
8. [Freemium Modeli](#8-freemium-modeli)
9. [Çevrimdışı Kullanım](#9-çevrimdışı-kullanım)
10. [Tasarım Sistemi](#10-tasarım-sistemi)
11. [Gelir Modeli](#11-gelir-modeli)
12. [Hukuki Belgeler ve Sözleşmeler](#12-hukuki-belgeler-ve-sözleşmeler)
13. [Yayın ve Mağaza Hazırlığı](#13-yayın-ve-mağaza-hazırlığı)
14. [Sürüm Önceliklendirmesi](#14-sürüm-önceliklendirmesi)
15. [Başarı Kriterleri](#15-başarı-kriterleri)
16. [Riskler ve Önlemler](#16-riskler-ve-önlemler)

---

## 1. Kalite Standardı ve Yapım Kuralları

> Bu bölüm ürünün tamamı için **bağlayıcıdır**. Diğer bölümlerdeki her özellik bu standarda göre yapılır.

### 1.1 Temel İlke
CityMate, "yapay zekâya yaptırılmış" hissi veren bir uygulama olmayacaktır. Sonuç, **piyasada gerçek bir ürün ekibi tarafından tasarlanıp geliştirilmiş** bir uygulamadan ayırt edilemeyecek kalitede olmalıdır. Ölçüt şudur: uygulama App Store veya Google Play'de kendi kategorisindeki en iyi 10 uygulamanın yanına konduğunda göze batmamalı, hatta öne çıkmalıdır.

**Kural:** Bir ekran, bileşen veya etkileşim "çalışıyor ama sıradan" seviyesindeyse tamamlanmış sayılmaz.

### 1.2 Yasaklananlar — Şablon Görünümünün İşaretleri
Aşağıdakiler, üretilen işi anında "hazır şablon" gibi gösterir ve **kullanılmayacaktır**:

- Varsayılan tema renkleri, varsayılan mavi buton, varsayılan sistem gölgeleri
- Her yerde aynı köşe yarıçapı ve aynı kart yapısının tekrarı; ekranlar arasında görsel çeşitlilik olmaması
- Süslemesiz, hiyerarşisiz "her şey ortalanmış" düzenler
- Yalnızca ikon + başlık + açıklama üçlüsünden oluşan tekdüze listeler
- Emoji'nin ikon yerine kullanılması (emoji sadece bu dokümanda anlatım içindir; üründe **özel çizilmiş veya lisanslı ikon seti** kullanılacaktır)
- Animasyonsuz, anında değişen ekranlar; her geçişte aynı basit soldurma (fade) efekti
- Doldurma metni (lorem ipsum), "yakında" yazan boş sayfalar, tıklanınca hiçbir şey yapmayan butonlar
- Yükleniyor durumunda ekranın ortasında dönen sade bir halka
- Tek bir yazı tipi ağırlığıyla yazılmış, boşluk hiyerarşisi olmayan metinler

### 1.3 Tasarım Araştırması Zorunluluğu
Her ekran tasarlanmadan **önce**, o ekranın piyasadaki en iyi örnekleri incelenecektir. Tasarım hafızadan değil, **güncel referanslardan** üretilir.

İncelenecek kaynaklar:
- **Mobbin** — gerçek uygulamaların ekran akışları; harita, liste, profil, paywall gibi kalıpların piyasadaki hali
- **Dribbble** ve **Behance** — görsel yön, tipografi ve renk denemeleri
- **Awwwards**, **Godly**, **Layers** — modern arayüz ve hareket trendleri
- **Uygulamanın kendi rakipleri** — harita tabanlı uygulamalar, yerel keşif uygulamaları, toplu taşıma uygulamaları; ne yaptıkları ve nerede yetersiz kaldıkları

Her ekran için en az **üç farklı referans** incelenip, alınan kararın gerekçesi kısaca not edilecektir. Referans birebir kopyalanmaz; CityMate'in kendi tasarım diline uyarlanır.

### 1.4 Hazır Bileşen ve Kaynak Kullanımı
Sıfırdan zayıf bir bileşen yazmak yerine, **olgunlaşmış açık kaynak bileşenler** kullanılacaktır. Uygun kaynaklar:

- **pub.dev** ve **Flutter Gems** — kategori kategori taranmış, bakımı süren paketler
- **GitHub** — yıldız sayısı, son commit tarihi ve açık hata sayısı kontrol edilerek seçilen bileşen ve şablon depoları
- **Rive** — durum tabanlı, etkileşimli animasyonlar (yükleme, boş durum, başarı animasyonları)
- **Lottie / LottieFiles** — vektör animasyonlar
- **flutter_animate** — kod tarafında zincirlenebilir, okunabilir animasyonlar
- **flutter_staggered_animations** — liste ve ızgara girişlerinde kademeli hareket
- Özel ikon setleri (lisanslı veya özel çizim) — emoji ve varsayılan ikon yerine

Seçilen her paket için: lisansı uygun mu, aktif bakımı var mı, uygulama boyutuna etkisi ne — bu üç soru cevaplanmadan bağımlılık eklenmez.

**Dördüncü soru: paketin Android tarafı bizim toolchain'imizle uyuşuyor mu?** Bir Flutter eklentisi kendi `android/build.gradle` dosyasında `buildscript { classpath 'com.android.tools.build:gradle:X' }` bloğuyla kendi AGP ve Kotlin sürümünü dayatabilir. Böyle bir paket, o sürümler projeninkiyle uyuşmuyorsa derlemeyi tamamen durdurur — üstelik hata mesajı paketle ilgisiz görünür (çözülemeyen bir ağ kaynağı, tanınmayan bir Kotlin DSL çağrısı). En yeni sürümü almak her zaman doğru değildir: bir paket henüz Flutter'ın iskelelediğinden daha yeni bir AGP bekliyorsa, doğru seçim projeye uyan sürümü kullanmaktır. Modern eklentiler bu bloğu hiç içermez ve uygulamanın kendi sürümlerini kullanır; tercih her zaman onlardan yanadır.

### 1.5 Hareket ve Animasyon Standardı
Uygulama **dinamik hissettirmelidir**. Hareket süs değil, anlam taşır.

- Her ekran geçişi anlamlı olacak: haritadaki bir işletme pininden profil sayfasına geçerken öğe büyüyerek açılır (paylaşılan öğe geçişi), geri dönerken aynı yere büyüyerek kapanır
- **Şehir seçimi imza geçişi:** Türkiye haritasından bir şehir seçildiğinde ekran anında değişmez; kamera seçilen şehre doğru akıcı bir yakınlaşma hareketiyle kayar ve hareketin sonunda şehir ekranına dönüşür — ani bir kesme değil, tek bir sürekli hareket (bkz. [Kullanıcı Tarafında Neler Var → Şehir Seçimi](#4-kullanıcı-tarafında-neler-var))
- Listeler tek parça değil, **kademeli** olarak belirir
- Kategori filtresi değiştiğinde pinler anında yok olmaz; ölçeklenerek çıkar ve girer
- Alt paneller ve kartlar **fizik tabanlı** (yay/sürtünme) hareket eder, sabit süreli doğrusal geçişle değil
- Yükleme durumunda dönen halka yerine **iskelet (skeleton) yer tutucular** kullanılır — içerik geldiğinde yumuşak geçişle yerini alır
- Anlamlı aksiyonlarda (favoriye ekleme, randevu onayı, çevrimdışı indirme tamamlanması) **dokunsal geri bildirim (haptic)** ve küçük bir kutlama animasyonu verilir
- Boş durumlar (favori yok, yorum yok, arama sonucu yok) özel çizim veya animasyonla anlatılır; düz metinle değil
- Tüm animasyonlar 60 FPS altına düşmeyecek; cihaz destekliyorsa 120 FPS hedeflenir
- Sistemde "hareketi azalt" ayarı açıksa animasyonlar sadeleşir — erişilebilirlik zorunludur

### 1.6 Sayfa Tamamlama Kuralı (Bitti Tanımı)
**Bir ekran tamamen bitmeden bir sonrakine geçilmez.** Bir ekranın "bitti" sayılması için aşağıdakilerin tamamı sağlanmalıdır:

1. Ekrandaki **her buton, her bağlantı, her alan** gerçekten çalışıyor — hiçbiri boşa tıklanmıyor
2. Tüm durumlar tasarlanmış: yükleniyor, dolu, **boş**, **hata**, **çevrimdışı**, yetki reddedildi, devre dışı
3. Form alanlarında doğrulama, hata mesajı ve başarı geri bildirimi var
4. Hem **koyu hem açık** temada kontrol edilmiş
5. Küçük ve büyük ekranda, uzun metinlerde ve **Türkçe karakterlerle** taşma yapmıyor
6. Erişilebilirlik: yeterli renk kontrastı, dokunma alanı en az 44×44, ekran okuyucu etiketleri
7. Klavye açıldığında düzen bozulmuyor, alanlar klavyenin altında kalmıyor
8. Gerçek veriyle test edilmiş — sahte/doldurma içerik kalmamış
9. Animasyon ve geçişleri tanımlanmış
10. İnternet yokken ne olacağı belirlenmiş

Bu on maddeden biri eksikse ekran tamamlanmamıştır.

### 1.7 Backend Standardı
**Backend, frontend'den daha önceliklidir.** Görünen yüz sonra düzeltilebilir; veri ve güvenlik hatası düzeltilemez.

- Katmanlı ve okunabilir bir mimari; iş mantığı arayüz koduna karışmaz
- Tüm girdiler **sunucu tarafında** doğrulanır — istemciden gelen hiçbir veriye güvenilmez
- Yetkilendirme sunucu tarafında yapılır: bir kullanıcı yalnızca kendi verisini, bir işletme yalnızca kendi işletmesini değiştirebilir
- Listeler sayfalanır; tek seferde tüm veri çekilmez
- Aynı isteğin iki kez gitmesi (randevu, ödeme) çift kayıt oluşturmaz
- Kötüye kullanıma karşı hız sınırı: yorum, arama, randevu ve kayıt işlemlerinde
- Hata ve olay kayıtları tutulur; kişisel veri bu kayıtlara yazılmaz
- Düzenli yedekleme ve geri dönüş planı
- Kritik iş kuralları için otomatik test yazılır; her değişiklik testten geçmeden yayınlanmaz
- API sürümlenir; backend güncellenirken kullanıcıların elindeki eski uygulama sürümleri aniden kırılmaz
- Kritik bir güvenlik sorununda eski sürümleri zorunlu güncellemeye yönlendirme, planlı bakımda kullanıcıya bilgilendirici bir bakım ekranı gösterme yeteneği sunucu tarafında hazır bulunur

### 1.8 Güvenlik Standardı
Güvenlik "bir kere tamamlanıp kapatılan" bir madde değil, **sürekli yönetilen bir süreçtir** — hiçbir yazılım için "hiçbir açık yok" iddiası kanıtlanabilir değildir, doğru hedef bilinen açıkları hızla kapatan ve yenilerini erken yakalayan bir sistemdir. Uygulama, mobil güvenliğin sektör standardı olan **OWASP MASVS** çerçevesine göre doğrulanır; bu standart depolama, kriptografi, kimlik doğrulama, ağ, platform etkileşimi, kod kalitesi, dayanıklılık ve gizlilik başlıklarında test edilebilir gereksinimler tanımlar. Doğrulama için eşlik eden test rehberi **OWASP MASTG** kullanılır.

Asgari kurallar:

- **Sır yönetimi:** Hiçbir API anahtarı, gizli değer veya yönetici yetkisi istemci koduna gömülmez
- **Kimlik doğrulama:** Güçlü şifre politikası, telefon doğrulaması, oturum süresi ve güvenli çıkış; isteğe bağlı biyometrik kilit
- **Yetki:** En az yetki ilkesi; kullanıcı, işletme ve yönetici rolleri ayrı ve sunucuda zorlanır
- **Ağ:** Tüm trafik şifreli; sertifika doğrulaması yapılır, kritik uçlarda sertifika sabitleme değerlendirilir
- **Yerel depolama:** Oturum anahtarları ve kişisel veriler cihazın güvenli alanında saklanır; çevrimdışı paket içindeki veriler korunur
- **Girdi güvenliği:** Yorum, menü ve profil metinleri sunucuda temizlenir; enjeksiyon ve zararlı içerik engellenir
- **Dosya yükleme:** Fotoğraf boyutu ve türü doğrulanır, zararlı dosya engellenir
- **Bot ve suistimal:** Sahte hesap, sahte yorum ve randevu spam'ine karşı doğrulama ve hız sınırı; aynı cihazdan/ağdan kısa sürede çok sayıda hesap açılması veya çok sayıda yorum/puan girilmesi ayrı bir suistimal kalıbı olarak izlenir. Bir işletmenin rakibi tarafından toplu olumsuz yorum yağdırılması (sabotaj) ve bir işletmenin kendi profiline sahte olumlu yorum yazması aynı kontrolün iki yönüdür; ikisi de anormal yorum yoğunluğu ve hesap-işletme ilişkisi analiziyle işaretlenir
- **Ödeme:** Abonelik doğrulaması sunucu tarafında yapılır; istemcinin "premium'um" demesine güvenilmez
- **Gizlilik:** Sadece gerekli veri toplanır; konum izni amacı açıklanarak istenir; KVKK uyumu, açık rıza ve hesap silme hakkı sağlanır
- **Bağımlılıklar:** Kullanılan paketler güncel tutulur, bilinen açığı olan sürümler kullanılmaz
- **Sorumlu bildirim kanalı:** Dışarıdan biri bir güvenlik açığı bulduğunda bunu bildirebileceği açık bir iletişim kanalı (ör. security@ e-posta adresi) bulunur; bildirilen açık önceliklendirilerek kapatılır
- **Sürekli tarama:** Bağımlılıklardaki bilinen açıklar otomatik olarak düzenli taranır; kritik bir açık bulunduğunda yama süresi kısa tutulur
- **Yayın öncesi:** Güvenlik kontrol listesi her sürümden önce baştan sona geçilir; ölçek büyüdükçe ve gerçek kullanıcı verisi arttıkça bağımsız/profesyonel sızma testi devreye girer (bkz. [Ölçeğe Göre Kademelendirme](#113-ölçeğe-göre-kademelendirme))

### 1.9 Hız ve Kararlılık Standardı
Uygulama mobilde çalışacağı için hız ve kararlılık, görsel kaliteyle **eşit önemdedir**. Hedef: **düşük donanımlı telefonda bile takılmadan** çalışmak — yalnızca üst segment cihazlarda iyi görünen bir uygulama yeterli değildir.

- **Alt sınırın tanımı:** "En düşük donanım" belirsiz bırakılmaz; hedef cihaz aralığı, piyasadaki aktif kullanıcıların büyük çoğunluğunu kapsayacak şekilde somut olarak belirlenir (ör. son 4-5 yılın giriş seviyesi Android modelleri) ve düzenli olarak güncellenir.
- **Kademeli düşürme (graceful degradation):** Zengin hareket ve animasyon standardı ile geniş cihaz desteği hedefi, **cihaz gücüne göre otomatik olarak ayarlanan** bir deneyimle bir arada yürür — ikisi çelişmez. Düşük güçlü bir cihazda karmaşık geçişler otomatik olarak sadeleşir, harita üzerindeki eş zamanlı animasyon sayısı azalır, gerekiyorsa görsel detay seviyesi düşer; kullanıcı hâlâ akıcı ama daha sade bir deneyim yaşar. Bu, "hareketi azalt" erişilebilirlik ayarındaki mantığın donanıma göre de otomatik tetiklenen hâlidir.
- **Kare hızı:** Arayüz her zaman 60 FPS'in altına düşmeyecek şekilde yazılır; bir kare 16 milisaniyeden uzun sürmeyecektir. Yüksek yenileme hızlı ekranlarda (90/120 Hz) bu süre daha da kısalır, kod buna göre yazılır.
- **Düşük donanımda test:** Her önemli ekran, geliştirme sırasında **gerçek, belirlenen alt sınırdaki bir Android cihazda** ve profil modunda (debug modda değil) test edilir. Geliştirici bilgisayarında veya üst segment telefonda akıcı görünmek yeterli kanıt sayılmaz.
- **Gereksiz yeniden çizimi önleme:** Değişmeyen arayüz parçaları sabit (`const`) işaretlenir; durum değişikliği yalnızca gerçekten değişen küçük parçayı yeniden çizer, ekranın tamamını değil.
- **Ağır işler ana iş parçacığını kilitlemez:** Büyük veri işleme, dosya okuma/yazma ve sıkıştırma gibi işlemler arka planda (ayrı iş parçacığında) çalışır; arayüz bu sırada donmaz.
- **Uzun listeler:** İşletme listeleri ve yorumlar tek seferde değil, **tembel yükleme** ile parça parça yüklenir; ekranda görünmeyen öğe için bellek harcanmaz.
- **Görsellerin yönetimi:** Fotoğraflar cihaza ve ekrana uygun boyutta indirilir, önbelleğe alınır ve gereksiz yere tekrar indirilmez; sıkıştırılmış modern görsel formatları kullanılır.
- **Harita performansı:** Haritadaki pin ve hat sayısı arttıkça performans kaybı yaşanmaz; ekran dışındaki öğeler işlenmez, yoğun bölgelerde pinler gruplanır.
- **Açılış hızı:** Uygulama açılışında yalnızca ilk ekran için gereken veri yüklenir; gerisi arka planda hazırlanır. Kullanıcı boş beyaz/siyah ekranla karşılaşmaz.
- **Bellek ve pil:** Uygulama arka planda gereksiz konum takibi veya ağ isteği yapmaz; bellek sızıntısı yaratabilecek dinleyiciler ve kontrolcüler ekran kapanınca düzgünce temizlenir.
- **Çökme oranı:** Yayınlanan her sürüm, gerçek kullanımda ölçülen çökme ve donma oranı çok düşük kalacak şekilde test edilir; bilinen bir çökme kapatılmadan sürüm yayınlanmaz.
- **Doğru yöntem seçimi:** Performans sorunu ortaya çıktığında ilk çözüm "daha az özellik" değil, **daha doğru teknik yaklaşımdır** — profil aracıyla asıl darboğaz bulunur, kod ona göre düzeltilir.

### 1.10 Kapsam Tamlığı — Hedef Satır Sayısı Değildir
Bu, birkaç ekrandan ibaret basit bir uygulama olarak yazılmayacaktır; ama hedef **satır sayısını büyütmek değildir** — satır sayısı bir hedef olarak konursa gereksiz katman, aşırı soyutlama veya şişirilmiş, kopyala-yapıştır kod üretmeyi teşvik eder, ki bu doğrudan [Backend Standardı](#17-backend-standardı)'ndaki temiz ve okunabilir mimari ilkesiyle çelişir. Piyasadaki popüler uygulamaların büyük kod hacmi bir amaç değil, **eksiksiz kapsamın doğal sonucudur**; CityMate'te de aynı mantık işler:

- Kod, "en az satırla çalıştırma" mantığıyla değil, **her durumu, her hatayı, her uç noktayı ayrı ayrı ele alan** bir mantıkla yazılır.
- Kısayoldan kaçınılır: tek bir dev fonksiyona her şeyi sığdırmak yerine, her sorumluluk kendi bölümüne, kendi dosyasına ayrılır.
- Her ekranın kendi durumları (yükleniyor, boş, hata, çevrimdışı vb.), kendi doğrulamaları, kendi testleri vardır; bunların hiçbiri atlanmaz.
- Bunun doğal sonucu geniş bir kod tabanıdır — ama ölçüt her zaman **kapsamın eksiksizliği**dir, ulaşılan satır sayısı değil. Aynı işi daha az ve daha temiz kodla yapan bir çözüm, gereksiz yere uzatılmış bir çözümden her zaman üstündür.

### 1.11 Kimlik Doğrulama Akışının Eksiksizliği
Giriş ve kayıt akışı, uygulamanın **hiçbir eksiği olmayan** ilk bölümü olmalıdır; bu akış kısmi bırakılmaz.

Eksiksiz olması gereken uçlar:
- **Kayıt:** ad, e-posta/telefon, şifre; şifre güç kuralları anlık gösterilir; hesap türü seçimi (kullanıcı/işletme); kullanım koşulu ve KVKK onayı zorunlu.
- **Doğrulama:** telefonla kayıtta 6 haneli kod, otomatik algılama, süresi dolan kodun yenilenmesi, çok denemede geçici kilitleme.
- **Giriş:** e-posta/telefon + şifre, Google ile giriş, Apple ile giriş, hatalı bilgi girişinde açık ve güvenli hata mesajı (hangi alanın yanlış olduğunu ele vermeden).
- **Misafir modu:** Giriş yapmadan keşfedebilme; yorum, randevu veya favori gibi bir işlem denendiğinde girişe yönlendirme ve işlem sonrası kaldığı yere dönme.
- **Şifremi unuttum:** e-posta/telefon ile sıfırlama bağlantısı veya kodu, bağlantının süresinin dolması, yeni şifre belirleme, tüm cihazlardan çıkış yapma seçeneği.
- **Oturum yönetimi:** oturumun güvenli şekilde açık kalması, uzun süre kullanılmayınca yeniden giriş istenmesi, "çıkış yap" ve "hesabı sil" seçeneklerinin eksiksiz çalışması.
- **Hesap birleşme durumu:** aynı e-posta hem normal kayıtla hem Google/Apple ile varsa ne olacağının tanımlı olması.
- **Hesap kurtarma:** İki adımlı doğrulamanın etkin olduğu bir hesapta doğrulama aracına (telefon, e-posta) erişimini kaybeden kullanıcı için, kimliğini başka şekilde kanıtlayarak hesabına yeniden erişebileceği, şifremi unuttumdan ayrı bir kurtarma süreci.

Bu akışın herhangi bir ucu eksik, yarım veya "sonra tamamlanır" notuyla bırakılmış şekilde bir sonraki bölüme geçilmez.

### 1.12 Kalite Kapısı
Her sürüm yayınlanmadan önce şu sorulara **evet** cevabı verilmelidir:

- Uygulamayı bilmeyen bir kişiye açtırdığımızda "bunu gerçek bir şirket yapmış" der mi?
- Yayınlanacak her ekran en az bir kez uçtan uca test edildi mi; tıklanmayan veya boşa giden tek bir buton kalmadı mı?
- Tüm ekranlar koyu ve açık temada, uzun Türkçe metinlerle kontrol edildi mi?
- Uçak modunda uygulama anlamlı davranıyor mu?
- Zorunlu çekirdek güvenlik kontrol listesinde açık kalan madde var mı? (olmamalı — bkz. 1.13)
- Eski/düşük donanımlı, belirlenen alt sınırdaki bir cihazda test edildi mi, kare düşmesi veya takılma var mı? (olmamalı)
- Giriş, kayıt, doğrulama ve şifremi unuttum akışının her ucu eksiksiz mi?

### 1.13 Ölçeğe Göre Kademelendirme
Bu dokümandaki her gereksinim aynı anda, ilk günden itibaren tam kapasitede kurulmak zorunda değildir — aksi hâlde kapsamın ağırlığı projeyi başlamadan felç eder. Gereksinimler iki kademeye ayrılır:

**Zorunlu çekirdek (ilk gerçek yayından önce tamamlanır)**
- Bu dokümandaki temel güvenlik pratiklerinin tamamı (güvenli depolama, sunucu tarafı yetkilendirme, şifreleme, girdi doğrulama, sır yönetimi)
- Zorunlu hukuki belgelerin (Kullanım Koşulları, Gizlilik Politikası, KVKK Aydınlatma Metni, açık rıza metinleri, ödeme alınıyorsa mesafeli satış/abonelik sözleşmesi) **avukat onaylı bir şablondan** hazırlanmış, yürürlükte olan hâli
- Raporlanan içerik için çalışan, en azından manuel incelemeye izin veren temel bir yönetim paneli
- İşletme sahipliğinin en az bir yöntemle (ör. telefon teyidi) doğrulanabiliyor olması
- Kimlik doğrulama akışının eksiksizliği (bkz. 1.11)

**Ölçek büyüdükçe eklenecek**
- Bağımsız/profesyonel üçüncü taraf sızma testi
- Geniş yetkili, çok kişilik ve vardiyalı bir moderasyon ekibi — pilot aşamada bu işlevleri küçük bir ekip, hatta tek kişi manuel olarak yürütebilir; önemli olan işlevin var olması, ekibin büyüklüğü değildir
- Gelişmiş otomatik anomali tespiti (yorum/hesap suistimalinde makine öğrenmesi destekli tespit)
- Hukuki belgelerin özel bir hukuk bürosuyla tam ve kuruma özel revizyonu
- Kurumsal düzeyde uyumluluk sertifikaları

**Önemli uyarı:** Bir yapay zekânın ürettiği hukuki metin, tek başına yeterli değildir. Şablon olarak kullanılabilir ama gerçek kullanıcı verisi toplanmadan ve gerçek ödeme alınmadan önce mutlaka bir hukukçuya gösterilip onaylatılır.

### 1.14 Aşamalı Uygulama — Tek Seferde Değil
Bu projeyi hayata geçiren taraf — yapay zekâ ya da insan geliştirici fark etmez — **projenin tamamını tek bir denemede, tek seferde bitirmeye çalışmaz.** Bu şekilde çalışmak kaçınılmaz olarak yüzeysel, birbirine yarım bağlanmış ve gerçekte çalışmayan bir sonuç doğurur; bu da dokümanın en baştaki temel ilkesiyle (1.1) doğrudan çelişir.

Bunun yerine iş, her biri **kendi içinde tam çalışan** küçük adımlara bölünerek ilerletilir:

- Genel kapsam ve sıralama [Sürüm Önceliklendirmesi](#14-sürüm-önceliklendirmesi) bölümünde tanımlıdır — ama her sürümün kendisi de tek seferde değil, kendi içinde daha küçük adımlara bölünerek yapılır. Bir ekran, bir akış veya tek bir özellik, tek bir adımdır.
- Makul bir başlangıç sırası şöyledir: (1) proje iskeleti ve tasarım sistemi, (2) kimlik doğrulama akışı baştan sona, (3) şehir seçimi ve tek şehir haritası, (4) kategori/keşif katmanı, (5) işletme profili ve etkileşim (menü, yorum), (6) geri kalan özellikler Sürüm Önceliklendirmesi sırasına göre. Bu sıra katı bir kural değildir, "önce sağlam bir temel, sonra üzerine ekle" mantığını örnekler.
- Bir adım, [Sayfa Tamamlama Kuralı](#16-sayfa-tamamlama-kuralı-bitti-tanımı) bölümündeki "bitti tanımı"nı karşılamadan bir sonraki adıma geçilmez.
- Bir adımda zaman veya kapsam sıkışırsa çözüm o adımı yarım bırakıp ilerlemek değil, **kapsamı daraltıp o adımı tam bitirmektir.** Az sayıda eksiksiz özellik, çok sayıda yarım özellikten her zaman üstündür.
- Her adımın sonunda, önceki adımlarda tamamlanmış olan kısımların hâlâ çalıştığı doğrulanır — yeni eklenen bir parça, daha önce bitmiş bir parçayı bozmaz.

---

## 2. Ürün Tanımı ve Konumlandırma

### Ürün Nedir
CityMate, kullanıcının seçtiği şehirdeki tüm işletmeleri — eczane, restoran, market, hastane, berber, kafe — ve şehrin toplu taşıma ağını tek bir koyu harita üzerinde toplayan bir şehir asistanıdır. Kullanıcı bir işletmeye gitmeden önce ihtiyacı olan her şeyi bulur: menüyü, fiyatları, yorumları, çalışma saatlerini, randevu durumunu ve oraya hangi metro, tramvay veya otobüs hattıyla ulaşabileceğini.

### Ne *Değildir*
- Bir **navigasyon** uygulaması değildir. Adım adım yol tarifi vermez, rota çizmez.
- Genel bir **arama motoru** değildir. Tüm dünyayı değil, seçilen **tek bir şehri** gösterir.

> Toplu taşıma katmanı bu konumlandırmayla çelişmez: uygulama hat, durak ve kalkış-varış önerilerini yayınlanmış sefer tablosuna dayanan **bilgi olarak** gösterir; gerçek zamanlı araç takibi veya adım adım canlı yönlendirme yapmaz.

### İmza Özelliği: Tek Şehir Odağı
Kullanıcı bir şehir seçer ve uygulama **sadece o şehri** gösterir. Şehir gerçek il sınırlarıyla açılır; **sınırın dışında kalan alanlar karartılmaz, tamamen kaldırılır** — orada harita yoktur, uygulamanın kendi zemini görünür. Şehir, ekranda **tüm sınırları görünecek şekilde** açılır; kullanıcı bundan sonra istediği gibi yakınlaşıp uzaklaşabilir ve şehir içinde serbestçe gezinir, ancak şehrin dışına çıkamaz.

Aynı kural bir ölçek yukarıda da işler: il seçimi ekranında **yalnızca Türkiye görünür**, komşu ülkeler çizilmez. Ekranda ülke vardır, zemin vardır, başka bir şey yoktur.

Şehir, zeminin üzerinde tek başına duran bir ada gibi görünür. Zeminin rengi temaya bağlıdır (bkz. [Tasarım Sistemi → Harita Temaları](#10-tasarım-sistemi)); değişmeyen şey, zemin ile karanın birbirine karışmamasıdır. Bu hem görsel imza hem ürün felsefesidir.

### Rekabet Farkı

| | Google Maps | Yemek/rezervasyon app'leri | **CityMate** |
|---|---|---|---|
| Odak | Navigasyon | Tek dikey (yemek vb.) | Şehir keşfi |
| Kapsam | Tüm dünya | Tek kategori | Tek şehir, tüm kategoriler |
| Menü / fiyat | Sınırlı | Var | Var (dijital menü) |
| Randevu | Yok | Kısmen | Var (berber, kuaför vb.) |
| Toplu taşıma | Rota odaklı | Yok | **Hat/durak haritası, kalkış-varış önerisi, işletmeye en yakın durak** |
| Çevrimdışı kullanım | Sınırlı | Yok | **Var (Premium, tam offline)** |
| Görsel kimlik | Standart | Değişken | Koyu mod, kategori renkleri, premium temalar |

**Tek cümlelik konumlandırma:** *CityMate, bir şehrin işletme ve ulaşım bilgisini tek bir koyu haritada birleştiren, gitmeden önce karar vermeyi sağlayan; istenirse tamamen internetsiz çalışan bir şehir rehberidir.*

---

## 3. Hedef Kitle

### Yerli Kaşif (Birincil)
Genç, kendi şehrinde yeni mekânlar ve uygun fiyatlı restoranlar arar. Bir yere gitmeden menüyü ve fiyatı görmek ister. Randevu sistemini berber için kullanır. Premium'a reklamsız kullanım ve özel temalar için yönelir.

### Yeni Gelen (Birincil)
Yeni bir şehre taşınmış veya staja gelmiş kişi. Bölgeyi tanımıyor; en yakın eczane, market, hastane nerede ve şehirde toplu taşımanın nasıl işlediğini bilmek ister. Tek şehir odağı ve ulaşım katmanı tam bu kişi için. Premium'a çevrimdışı şehir paketi için yönelir.

### Gezgin / Turist (Premium adayı)
Başka bir şehre seyahat eden kişi. Şehirde nasıl dolaşacağını bilmez; metro ve tramvay hatlarını görmek ister. Veri çekiminin zayıf veya pahalı olabileceği yerlerde şehri önceden indirip internetsiz kullanmak ister. Çevrimdışı erişimin baş müşterisi.

### İşletme Sahibi (İkincil ama kritik)
Küçük ve orta ölçekli işletme sahibi. Dijital menüsünü, çalışma saatlerini ve randevu takvimini yönetmek, müşteri yorumlarına yanıt vermek ister. İşletme Premium gelirinin kaynağı.

---

## 4. Kullanıcı Tarafında Neler Var

### Şehir Seçimi
Kullanıcı Türkiye haritası üzerinden dokunarak veya arama yaparak şehrini seçer. Haritada 81 ilin tamamı gerçek sınırlarıyla görünür.

**Haritada iller birbirinden ayrılmaz.** Seksen bir ilin dolgusu, kenarı ve adı birebir aynıdır; hangi ilin açık olduğu haritada renkle söylenmez. Renk burada tek bir anlam taşır: **dokunulan il**. Bir ile dokunulduğunda o il marka rengine döner ve kartı açılır; şehrin açık mı yoksa "yakında" mı olduğunu kart ve liste yazıyla söyler — bir şehir seçme ekranının kullanıcı sormadan bir şehri işaret etmesi, cevabı soru sorulmadan vermektir.

**Bu kuralın tek istisnası bağlantısızlıktır (Sürüm 3).** Cihaz çevrimdışıyken
"hangi şehir çalışır" artık kullanıcının sormadığı bir soru değil, sorduğu tek
sorudur — o yüzden harita o anda, ve yalnızca o anda, cevabını verir:

- **İndirilmiş iller net kalır;** indirilmemiş iller sönükleşir. Kaldırılmaz,
  gizlenmez — ülke yine bütün görünür, sadece hangisinin elinde olduğu
  okunur.
- İndirilmiş ilin **adının yanında çevrimdışı simgesi** durur. Renk değil,
  rozet değil; ikon setinin kendi tek renkli işareti (§10).
- Çevrimiçi dönüldüğü anda harita eski hâline döner: sönüklük de simge de
  kalkar. Bağlantı varken indirme durumu haritanın söyleyeceği bir şey
  değildir; kart, liste ve Ayarlar söyler.
- **Hiçbir şehir indirilmemişken hiçbir il sönükleşmez.** Seksen bir ili birden
  soldurmak, haritayı bozuk gösterir; o durumda harita normal çizilir ve
  çevrimdışı çalışan bir şehir olmadığını yazıyla söyleyen tek bir satır
  görünür.

İl adları haritanın kendi katmanında, ilin sınırları içinde ve sınırdan taşmadan çizilir; harita kaydırıldığında adlar sınırlarla birlikte, aynı karede hareket eder. Yazı tipi uygulamanın kendi ailesidir ve uygulamayla birlikte paketlenir — hiçbir yazı ağdan indirilmez, ekran uçak modunda da eksiksiz çalışır.

Şehir seçildiği an ekran aniden değişmez: kamera Türkiye genelindeki görünümden seçilen şehre doğru **akıcı bir yakınlaşma (zoom) hareketiyle** kayar, harita şehrin sınırlarına ulaşana kadar büyümeye devam eder ve bu hareketin sonunda yumuşak bir geçişle şehir ekranına dönüşür. Bu, kullanıcının "Türkiye'den o şehre indiğini" hissettiren, uygulamanın açılış anındaki imza geçişidir — arama ile seçimde de haritadan dokunarak seçimde de aynı hareket kullanılır.

### Şehir Haritası
Seçilen şehir gerçek harita üzerinde açılır; yollar, sokaklar ve mahalleler görünür. **Şehrin dışında kalan alanlarda harita yoktur — o bölgeler uygulamanın kendi zeminiyle boş kalır; zemin temaya göre koyu ya da açıktır ve haritanın karasıyla asla aynı tonda olmaz.** Şehir, açıldığı anda **tüm sınırları ekrana sığacak şekilde** görünür; kullanıcı sonrasında istediği kadar yakınlaşabilir, uzaklaşabilir ve şehir içinde serbestçe gezinebilir.

İşletmeler kategori renkli pinlerle gösterilir; bir pine dokunulduğunda işletmenin kısa kartı açılır. Harita altlığında yabancı işletme etiketleri bulunmaz — haritadaki her nokta CityMate'in kendi verisidir.

### Harita Görünümü
Kullanıcı, haritanın üzerinde her zaman erişilebilen bir hızlı geçiş butonuyla **Sokak** (varsayılan koyu tema) ve **Uydu** görünümü arasında geçiş yapabilir. Uydu görünümünde gerçek uydu görüntüsü kullanılır, ama görüntü çıplak değildir — sokak, mahalle ve semt isimleri görüntünün üzerinde etiket olarak yer alır, tıpkı Sokak görünümündeki gibi okunabilir kalır. Renk temaları (Mürekkep Mavisi, Neon Mor vb.) yalnızca Sokak görünümüne uygulanır; şehir sınırı maskesi, kategori pinleri ve toplu taşıma hatları ise iki görünümde de aynen korunur — kullanıcı hangi görünümde olursa olsun aynı bilgiye erişir. Tercih edilen görünüm Ayarlar'da varsayılan olarak kaydedilebilir.

### Kategori Sistemi ve Filtreleme
Tüm işletmeler kategorilere ayrılır: eczane, restoran, market, hastane, berber/kuaför, kafe ve diğerleri. Kullanıcı kategori seçtiğinde haritada ve listede yalnızca o kategori görünür — örneğin sadece eczaneleri seçtiğinde harita yalnızca eczaneleri gösterir. Birden fazla kategori aynı anda seçilebilir. Toplu taşıma da açılıp kapatılabilen ayrı bir katmandır. Fiyat aralığı, minimum puan, "şu an açık", "menüsü olan" ve "randevu alınabilen" gibi gelişmiş filtre kombinasyonları Premium'a özeldir.

### Liste Görünümü ve Arama
Kullanıcı haritayı liste görünümüne çevirebilir. Listede her işletme; adı, kategorisi, puanı, mesafesi, açık/kapalı durumu ve varsa "menü var" etiketiyle görünür. Mesafeye, puana veya alfabetik sıraya göre sıralanabilir. Metin araması ile işletme adı veya kategori doğrudan aranabilir.

### İşletme Profili
Her işletmenin kendi sayfası vardır: kapak görseli ve fotoğraf galerisi, kategori, puan özeti, açık/kapalı durumu ve çalışma saatleri, adres ve telefon. Sayfa bölümlere ayrılır — bilgi, menü, yorumlar ve ulaşım. Kullanıcı işletmeyi favorilerine ekleyebilir, paylaşabilir, varsa randevu alabilir veya menüyü açabilir.

### Dijital Menü
Anlaşmalı restoran ve kafeler menülerini ve fiyatlarını uygulamaya yükler. Kullanıcı mekâna gitmeden menünün tamamını ve güncel fiyatları görür. Menü kategorilere ayrılır (başlangıçlar, ana yemekler, içecekler); her ürünün adı, açıklaması, fiyatı ve varsa fotoğrafı bulunur. Menünün en son ne zaman güncellendiği açıkça yazılır — bu bilgi kullanıcıya güven verir.

### Puanlama ve Yorum
Kullanıcılar işletmelere 5 yıldız üzerinden puan verir, yorum yazar ve fotoğraf ekler. İşletme sayfasında puan dağılımı grafikle gösterilir. Yorumlar en yeni, en yüksek veya en düşük puana göre sıralanabilir. İşletme sahibi yorumlara yanıt verebilir. Kötüye kullanıma karşı raporlama, içerik filtresi ve başlangıçta manuel onay bulunur.

### Dijital Randevu
Berber, kuaför, klinik gibi randevuyla çalışan işletmeler için uygulama içi randevu sistemi vardır. Kullanıcı hizmeti, tarihi ve saati seçer; dolu saatler seçilemez. İşletme randevuyu onaylar veya reddeder. Randevu öncesi hatırlatma gönderilir. Kullanıcı yaklaşan ve geçmiş randevularını görebilir, iptal edebilir.

### Favoriler ve Koleksiyonlar
Kullanıcı beğendiği işletmeleri favorilerine ekler ve kendi listelerini oluşturur — "denenecek restoranlar", "güvendiğim eczaneler", "tatilde gidilecekler" gibi. Ücretsiz sürümde tek liste ve sınırlı favori hakkı vardır; Premium'da sınırsızdır.

### Nöbetçi Eczane
Seçili şehirde o an açık ve nöbetçi olan eczaneler harita ve liste olarak gösterilir. Kullanıcı konumuna en yakın nöbetçi eczane için anlık bildirim kurabilir — bu, gece ve acil durumlarda hayati olabilecek bir bilgi olduğu için ücretsiz sürümde de tam çalışır. Türkiye pazarına özel, güçlü bir farklılaştırıcıdır.

### Bildirimler
Kullanıcı randevu hatırlatmaları, işletme duyuruları, yorumlarına gelen yanıtlar ve nöbetçi eczane uyarıları için bildirim alır. Premium kullanıcılar ek olarak favori işletmelerinin menü/fiyat değişikliği bildirimlerini alır.

### Hesap ve Ayarlar
Kullanıcı e-posta, telefon veya Google/Apple hesabıyla giriş yapar; misafir olarak da keşfedebilir, yalnızca yorum, randevu ve favori işlemleri giriş ister. Profilinde yorumları, favorileri ve randevuları toplanır.

Ayarlar, uygulamanın bel kemiğidir; tek bir düz liste değil, kendi içinde birden fazla ana başlığa ayrılmış geniş bir bölümdür. Yalnızca hesap, tema ve çıkış yapma gibi en temel maddelerle sınırlı kalmaz.

**Uygulamadaki tek giriş kapısı Ayarlar'dır; "Hesabım" onun bir alt başlığıdır.** Haritanın üzerindeki hesap düğmesi Ayarlar'ı açar, profil kartı onun en üstünde durur, hesapla ilgili her şey (profil, güvenlik, abonelik, çıkış, hesabı silme) o ağacın içindeki başlıklardan birine bağlanır. İki ayrı sayfa — biri "hesap", biri "ayarlar" — kullanıcıya aynı şeyin iki adı gibi görünür ve aradığı maddeyi hangisinde arayacağını bilemez.

Bir başlığın altındaki bazı maddeler, bağlı oldukları özellik henüz açılmadığı için beklemede olabilir; o zaman madde **görünür ama ne olduğu ve ne zaman geleceği yazılıdır** — §1.6 gereği hiçbir satır sessizce boşa tıklanmaz. Başlıkların kendisi ilk sürümden itibaren yerinde durur:

**Hesap**
Profil bilgilerini düzenleme (ad, avatar, e-posta, telefon), şifre değiştirme, bağlı hesaplar (Google, Apple) ekleme ve kaldırma, hesap türü bilgisi ve işletme hesabına geçiş başvurusu, oturum açık cihazların listesi ve uzaktan çıkış yapma, hesabı geçici olarak devre dışı bırakma, hesabı kalıcı olarak silme — silmenin verisine ne olacağının açıklamasıyla birlikte. Favoriler, yorumlar, randevular ve satın alınan Premium durumu hesaba bağlıdır; kullanıcı telefon değiştirse veya uygulamayı yeniden yüklese bile aynı hesapla giriş yaptığında hepsi olduğu gibi karşısına çıkar.

**Gizlilik ve Güvenlik**
İki adımlı doğrulamayı açma/kapama, biyometrik veya PIN ile uygulama kilidi, profilin yorumlarda nasıl görüneceğinin ayarı, konum paylaşım tercihleri ve konum geçmişini temizleme, engellenen kullanıcı ve işletmeler listesi, kişisel veri işleme tercihleri (zorunlu olmayan işlemler için verilen açık rızaların tek tek görülüp geri çekilebildiği bir liste), kendi verisini dışa aktarma, şüpheli giriş bildirimleri.

**Bildirimler**
Randevu hatırlatmaları, işletme duyuruları, yorum yanıtları ve nöbetçi eczane uyarıları ücretsiz sürümde de açık gelir. Fiyat/menü takibi bildirimleri (Premium) ayrıca açılıp kapatılabilir. Pazarlama ve kampanya bildirimleri bunlardan bağımsız, açık rızaya bağlı ayrı bir anahtardır. Her bildirim türü için kanal tercihi (anlık bildirim, e-posta, SMS) ve rahatsız edilmek istenmeyen sessiz saatler ayarlanabilir.

**Görünüm ve Kişiselleştirme**
Tema (koyu / açık / sistem), harita teması seçimi (Premium temalar dahil), varsayılan harita görünümü (Sokak / Uydu), yazı boyutu ve okunabilirlik ölçeği, uygulama açıldığında haritanın mı liste görünümünün mü karşılanacağı.

**Konum ve Harita**
Konum izninin durumu ve neden istendiğinin açıklaması, mesafe birimi (km/mil), varsayılan veya son kullanılan şehrin hatırlanması, toplu taşıma katmanının varsayılan açık/kapalı durumu.

**Veri ve Depolama**
Çevrimdışı şehir paketlerinin yönetimi, mobil veriyle otomatik indirme/güncelleme izni, önbelleği temizleme, kullanılan toplam depolamanın dökümü.

**Abonelik ve Ödeme**
Premium durumu ve yenilenme tarihi, plan değiştirme (aylık ↔ yıllık), aboneliği iptal etme ve iptalden sonra neyin ne zamana kadar devam edeceğinin açıklaması, satın alma geçmişi ve makbuz görüntüleme, ödeme yönteminin uygulama mağazası hesabı üzerinden yönetildiğinin belirtilmesi, satın alımları geri yükleme seçeneği (cihaz veya kurulum değişse de mağaza hesabına bağlı Premium durumunu yeniden etkinleştirme).

**Dil ve Bölge**
Uygulama dili, tarih/saat/para birimi biçimi.

**Erişilebilirlik**
Hareketi azaltma (animasyonları sadeleştirme), yüksek kontrast modu, ekran okuyucu uyumluluğu bilgisi. Harita görsel ağırlıklı bir arayüz olduğu için ekran okuyucu kullanan kişilere liste görünümü birincil ve tam donanımlı bir alternatif olarak sunulur — haritada yapılabilen her filtreleme ve keşif işlemi listede de yapılabilir.

**Yardım ve Destek**
Sık sorulan sorular, destek talebi oluşturma, hata veya sorun bildirme, uygulamayı mağazada değerlendirme yönlendirmesi, "işletmeni ekle" başvurusu.

**Hukuki ve Uygulama Hakkında**
Kullanım Koşulları, Gizlilik Politikası, KVKK Aydınlatma Metni, verilen açık rızaların yönetimi, abonelik/mesafeli satış sözleşmesi, kullanılan harita verisi ve açık kaynak kütüphanelerin atıfları, sürüm numarası ve sürüm notları. (Bu belgelerin tam listesi ve içeriği [Hukuki Belgeler ve Sözleşmeler](#12-hukuki-belgeler-ve-sözleşmeler) bölümünde tanımlıdır.)

Bu genişlik bilinçlidir: ayarlar, kullanıcının uygulamaya ne kadar güveneceğine karar verdiği yerdir.

---

## 5. Toplu Taşıma Katmanı

Şehri gerçekten tanımak, oraya nasıl gidileceğini bilmekle başlar. CityMate şehrin ulaşım ağını haritanın üzerinde ayrı bir katman olarak sunar. Bu katman kendi arama ve filtre girişine sahiptir; işletme aramasıyla **kasıtlı olarak birleştirilmez** — bir durak adıyla bir restoran adını aynı sonuç listesinde aramak kullanıcıyı karıştırır, üstelik katman kapalıyken durak sonuçlarının ortaya çıkması zaten anlamsız olurdu.

### Hatlar
Şehirdeki **metro, tramvay, otobüs, minibüs/dolmuş** ve varsa **deniz ulaşımı (vapur)** hatları harita üzerinde çizgi olarak gösterilir. Her ulaşım türünün kendi rengi vardır; hat güzergâhı baştan sona takip edilebilir. İşletmeler pin, hatlar çizgi olduğu için ikisi haritada birbirine karışmaz.

### Duraklar ve İstasyonlar
Hat üzerindeki duraklar ve istasyonlar harita üzerinde işaretlidir. Bir durağa dokunulduğunda o duraktan geçen tüm hatlar listelenir. Kullanıcı, işletme aramasından bağımsız kendi arama kutusuyla durak adı arayabilir.

### Hat Detayı
Bir hat seçildiğinde; hattın adı ve numarası, başlangıç ve bitiş noktaları, güzergâh üzerindeki tüm duraklar sırayla, ilk ve son sefer saatleri ile sefer sıklığı gösterilir. Hafta içi ve hafta sonu farklı çalışıyorsa bu ayrım belirtilir.

### Ulaşım Erişimi (Alttan Açılan Panel)
Haritadaki bir toplu taşıma butonuna dokunulduğunda, ekranın altından yukarı doğru kayan dinamik bir panel açılır. Panelde araç türü seçenekleri sunulur; kullanıcı istediği türü veya türleri seçtiğinde panel kapanır ve haritada yalnızca seçilen türlerin hatları belirir. Aynı panel, katmanı tamamen kapatma seçeneğini de içerir — kalabalık şehirlerde haritayı sade tutmak için.

**Şehre özgü tür gösterimi:** Panelde yalnızca **o şehirde gerçekten var olan** araç türleri görünür. Metrosu olmayan bir şehirde panelde metro seçeneği hiç çıkmaz; tramvayı olmayan bir şehirde tramvay seçeneği çıkmaz. Bu, sabit bir listeden değil, şehrin gerçek ulaşım verisinden otomatik belirlenir — var olmayan bir tür boş veya devre dışı gösterilmez, listeden tamamen çıkarılır. Bir şehre yeni bir ulaşım türü (örneğin yeni açılan bir tramvay hattı) eklendiğinde panel otomatik güncellenir.

### Yolculuk Bulma: Üç Yol
Kullanıcı toplu taşımada bir yere ulaşmak istediğinde üç ayrı yoldan birini kullanabilir — bunlar aynı ekranda değil, ayrı adımlarda sunulan farklı giriş noktalarıdır:

1. **Hat ile:** Hat adını veya numarasını doğrudan arar (örneğin "23"), o hattı bulup güzergâhını doğrudan haritada görür; hat detayına durak veya kalkış-varış aramadan ulaşmış olur.
2. **Durak ile:** Durak adını arar veya haritadan seçer, o duraktan geçen tüm hatları görür.
3. **Kalkış-Varış ile:** Bir kalkış noktası ve bir varış noktası seçer (adres, işletme veya durak olabilir). Kullanıcı önce kalkış noktasını arar veya seçer, ardından varış noktasını arar veya seçer; bu iki ayrı adımdır. Seçim tamamlanınca sonuç ekranında: kalkışa en yakın duraklar, oradan varışa ulaştıran hat veya hatlar, tahmini yolculuk süresi ve varsa aktarma sayısı listelenir.

**Önemli sınır:** Kalkış-varış sonucu, **yayınlanmış sefer tablosuna dayanan bir tahmindir** — gerçek zamanlı araç konumu izlenmez, adım adım canlı navigasyon yapılmaz, "inecek durağa yaklaştın" gibi anlık uyarılar verilmez. CityMate burada da bir rehber olarak kalır: hangi hatla, tahmini ne kadar sürede gidilebileceğini önceden bilmeni sağlar; yolculuğun kendisini yönetmez. Bu sınır, ürünün "navigasyon değil rehber" kimliğiyle tutarlıdır.

### İşletmeye Ulaşım
Her işletme sayfasında "ulaşım" bilgisi bulunur: o işletmeye **en yakın duraklar** ve o duraklardan geçen hatlar. Kullanıcı bir restorana gitmeden önce hangi otobüsle veya hangi metro durağıyla ulaşabileceğini görür; isterse doğrudan buradan kalkış-varış önerisini de başlatabilir. Bu bilgi adım adım yönlendirme değil, karar vermeyi kolaylaştıran bir referanstır.

### Yakınımdaki Duraklar
Kullanıcı konumuna en yakın durakları ve o duraklardan geçen hatları görebilir.

### Veri Güncelliği
Hat, durak ve sefer bilgileri belediyelerin açık ulaşım verilerinden beslenir. Bilginin en son ne zaman güncellendiği kullanıcıya gösterilir; hatalı bilgi için bildirim yapılabilir.

---

## 6. İşletme Tarafında Neler Var

İşletme hesabıyla giriş yapan kullanıcı kendi yönetim alanına girer.

### İşletme Doğrulama
Bir işletme profilini biri "sahibiyim" diyerek sahiplenmek istediğinde, bu talep doğrulanmadan onaylanmaz. Doğrulama; işletmenin kayıtlı telefon numarasına kod gönderme, işletme belgesi veya vergi levhası yükleme, ya da işletme adresine gönderilen bir kodu girme gibi yollardan biriyle yapılır. Doğrulama tamamlanana kadar profil "doğrulanmamış" olarak işaretlenir ve düzenleme yetkisi kısıtlı kalır. Doğrulama sonrası profil "doğrulanmış işletme" rozeti kazanır.

### İşletme Profili Yönetimi
İşletme sahibi; işletme adını, kategorisini, adresini, telefonunu, çalışma saatlerini, kapak görselini ve fotoğraf galerisini yönetir. Açık/kapalı durumunu günceller. Profilini sahiplendiğinde verisinin doğruluğu kendi sorumluluğuna geçer.

### Menü Yönetimi
İşletme menü kategorileri oluşturur, ürün ekler ve düzenler: ürün adı, açıklaması, fiyatı ve fotoğrafı. Ürünleri sıralayabilir, geçici olarak gizleyebilir. Her güncelleme kullanıcı tarafında "son güncelleme" bilgisiyle görünür.

### Randevu ve Müsaitlik Yönetimi
İşletme çalışma saatlerini ve molalarını tanımlar, kapalı günleri işaretler. Gelen randevu taleplerini takvim üzerinde görür, onaylar veya reddeder.

### Yorumlara Yanıt ve İtiraz
İşletme sahibi yorumlara yanıt verebilir. Haksız, gerçeği yansıtmayan veya kural ihlali içeren bir yorumla karşılaştığında bunu itiraz olarak bildirebilir; itiraz yönetim paneline düşer ve incelenene kadar yorum görünür kalır ama işaretlenir. İtiraz haklı bulunursa yorum kaldırılır, haksız bulunursa işletmeye gerekçesiyle bildirilir.

### Performans Özeti
İşletme; haftalık görüntülenme sayısını, gelen yeni yorumları, bekleyen randevuları ve ortalama puanını özet olarak takip eder. Yorumlara buradan yanıt verir.

---

## 7. Yönetim ve Moderasyon Paneli

CityMate ekibinin uygulamayı işletmek için kullandığı üçüncü bir taraf vardır: kullanıcı ve işletme arayüzlerinden ayrı, dışarıya kapalı bir **yönetim paneli**. Bu panel olmadan uygulama büyüdükçe içerik ve işletme kalitesi kontrolden çıkar. Panelin işlevleri en başından eksiksiz olmalıdır; ancak bunları kimin yürüttüğü ölçeğe göre değişir — pilot aşamada bu işlevler küçük bir ekip veya tek bir kişi tarafından manuel olarak yürütülebilir (bkz. [Ölçeğe Göre Kademelendirme](#113-ölçeğe-göre-kademelendirme)).

### İçerik Moderasyonu
Raporlanan yorumlar, fotoğraflar ve işletme profilleri tek bir kuyrukta toplanır. Yönetici; içeriği onaylar, kaldırır veya kullanıcıyı uyarır. Otomatik filtreden geçip yine de şüpheli görünen içerik (ani yorum patlaması, birbirine çok benzeyen metinler) ayrıca işaretlenir.

### İşletme Doğrulama Onayı
İşletme sahipliği talepleri ve yüklenen doğrulama belgeleri burada incelenir, onaylanır veya reddedilir.

### Yorum İtirazlarının İncelenmesi
İşletmelerin bildirdiği yorum itirazları burada değerlendirilir; karar ve gerekçesi kayıt altına alınır.

### Şehir ve Veri Yönetimi
Hangi şehirlerin açık olduğu, toplu taşıma verisinin hangi şehirde ne zaman güncellendiği, kategori listesinin düzenlenmesi buradan yönetilir. Bir şehirde hangi ulaşım türlerinin (metro, tramvay, otobüs vb.) kullanıcıya gösterileceği manuel olarak işaretlenmez; o şehir için yüklenen veride hangi türler varsa yalnızca onlar aktif olur.

### Kullanıcı ve Hesap Yönetimi
Şüpheli veya kural ihlali yapan hesapları geçici askıya alma ya da kalıcı kapatma, sahte hesap şüphesi taşıyan kayıtları inceleme.

### Destek Talepleri
Kullanıcı ve işletmelerden gelen yardım taleplerinin görüldüğü, yanıtlandığı ve takip edildiği alan.

### Uygulama Durumu Yönetimi
Planlı bakım sırasında kullanıcıya gösterilecek bakım ekranının açılıp kapatılması; kritik bir güvenlik sorununda eski sürümleri kullanan kullanıcılara zorunlu güncelleme uyarısı gösterme; sunucu tarafında hangi uygulama sürümlerinin hâlâ destekleneceğinin belirlenmesi.

### Görünürlük ve İstatistik
Aktif kullanıcı, işletme, yorum ve randevu sayıları; şehir bazlı kullanım; Premium dönüşüm oranı gibi özet göstergeler.

### Yetkilendirme
Yönetim paneline erişim ayrı ve kısıtlı bir yetki seviyesi gerektirir; her yöneticinin işlemi kayıt altına alınır (kim, ne zaman, hangi işlemi yaptı).

---

## 8. Freemium Modeli

CityMate'in **iki bağımsız gelir tarafı** vardır: son kullanıcıya yönelik **Kullanıcı Premium** ve işletmelere yönelik **İşletme Premium**.

### Felsefe
Ücretsiz sürüm **eksiksiz ve kullanışlıdır** — keşif, harita, filtreleme, işletme profilleri, toplu taşıma, yorum ve randevu hepsi çalışır. Premium, temel işlevleri kısıtlayarak değil **konfor ve süreklilik** katarak değer üretir.

### Ücretsiz vs Premium

| Özellik | Ücretsiz | **Premium** |
|---|---|---|
| Şehir keşfi, harita, kategori filtreleme | ✅ | ✅ |
| Toplu taşıma hatları, duraklar, sefer saatleri | ✅ | ✅ |
| İşletme profili, menü, yorum okuma | ✅ | ✅ |
| Yorum yazma, puanlama | ✅ | ✅ |
| Randevu oluşturma | ✅ | ✅ |
| **Pusula asistanı** | ❌ | ✅ **Uygulama verisinden cevap veren şehir asistanı** |
| **Çevrimdışı erişim** | ❌ | ✅ **İndirilebilir şehir paketleri — internetsiz tam kullanım** |
| **Reklamsız kullanım** | Reklamlı | ✅ **Tamamen reklamsız** |
| **Harita temaları** | 1 tema (varsayılan koyu) | ✅ **Tüm temalar** |
| **Koleksiyon & favori** | 1 liste, 25 favori | ✅ **Sınırsız** |
| **Akıllı filtreler** | Temel (kategori) | ✅ **Fiyat, puan, "şu an açık", çoklu kombinasyon** |
| Nöbetçi eczane bildirimi | ✅ Konum bazlı anlık bildirim | ✅ |
| **Fiyat & menü takibi** | ❌ | ✅ **Favori işletmenin fiyatı değişince bildirim** |
| **Erken erişim** | ❌ | ✅ **Yeni şehirler ve özellikler önce Premium'da** |
| **Premium rozet** | ❌ | ✅ **Profilde ve yorumlarda rozet** |

### Premium Özelliklerin Tanımı

**⓪ Pusula — şehri bilen asistan**

Kullanıcının kendi diliyle soru sorup cevabını uygulamanın içinden aldığı
bir asistan. "Bu civarda en iyi kahvaltı nerede", "Kadıköy'den havalimanına
nasıl giderim", "şu an açık olan eczaneler" gibi soruları yanıtlar; cevabı
metin olarak vermekle kalmaz, kullanıcıyı uygulamanın ilgili yerine
götürür — bulduğu işletmenin profiline, filtrelenmiş harita görünümüne ya
da hat detayına.

**Kapsamı bilinçli olarak dardır ve bu bir kısıt değil, ürün kararıdır:**

- Yalnızca **uygulamanın kendi verisinden** cevap verir: işletmeler,
  menüler, çalışma saatleri, yorum özetleri, ulaşım hatları ve sefer
  saatleri, nöbetçi eczane bilgisi.
- Uygulama dışı hiçbir konuda konuşmaz. Genel sohbet, güncel haber, kod
  yazma, kişisel tavsiye gibi istekler kibarca reddedilir ve asistanın ne
  yapabileceği hatırlatılır. Bir şehir rehberinin içindeki asistanın genel
  bir sohbet botuna dönüşmesi, hem ürünün konumlandırmasını (bkz.
  [Ürün Tanımı](#2-ürün-tanımı-ve-konumlandırma)) hem de doğruluk
  garantisini bozar.
- Bilmediği şeyi uydurmaz: veri yoksa "bu bilgi yok" der. Bir rehberin en
  kolay kaybedeceği şey güvendir.
- Navigasyon yapmaz. Ulaşım sorularında yayınlanmış sefer tablosuna
  dayanan öneriyi verir; adım adım canlı yönlendirme yine yoktur
  (bkz. [Toplu Taşıma Katmanı](#5-toplu-taşıma-katmanı)).
- Sorgular ve cevaplar sunucu tarafında üretilir; model anahtarı istemciye
  gömülmez, hız sınırı ve kötüye kullanım koruması uygulanır (§1.8).
- Konuşma geçmişi kullanıcıya aittir; silinebilir ve hesap silindiğinde
  birlikte silinir.

> Detaylı planlaması (mimari, veri erişim katmanı, maliyet ve hız sınırı
> modeli, hangi sürümde açılacağı) ayrıca yapılacaktır. Bu bölüm özelliğin
> **ne olduğunu ve sınırlarını** tanımlar.

**① Çevrimdışı Şehir Paketleri — ana premium özelliği**
Kullanıcı bir şehri indirir; internet olmadan haritayı gezebilir, işletme profillerini ve menüleri açabilir, toplu taşıma hatlarını ve sefer saatlerini görebilir, favorilerini görüntüleyebilir.

**② Reklamsız Kullanım**
Ücretsiz sürümde reklamlar az ve rahatsız etmeyen noktalarda gösterilir. Premium tüm reklamları kaldırır.

**③ Premium Harita Temaları**
Varsayılan koyu tema herkese açıktır. Premium; Mürekkep Mavisi, Neon Mor, Petrol Yeşili gibi alternatif harita temalarını ve gelişmiş açık modu açar.

**④ Sınırsız Koleksiyon ve Favori**
Ücretsizde tek liste ve sınırlı favori hakkı vardır; Premium'da sınırsızdır.

**⑤ Akıllı Filtreler**
Fiyat aralığı, minimum puan, "şu an açık", "menüsü olan" ve "randevu alınabilen" filtrelerinin bir arada kullanımı.

**⑥ Fiyat ve Menü Takibi**
Favori bir işletmenin menüsü veya fiyatı güncellenince bildirim gider.

> Not: Nöbetçi eczane bildirimi, hayati önem taşıyabilecek bir bilgi olduğu için Premium kısıtı dışında tutulur ve ücretsiz sürümde de tam çalışır; bkz. [Kullanıcı Tarafında Neler Var](#4-kullanıcı-tarafında-neler-var).

### Fiyatlandırma
- Aylık abonelik ve indirimli yıllık abonelik (yıllıkta yaklaşık iki ay bedava mantığı).
- 7 gün ücretsiz deneme.
- Ödeme uygulama mağazası üzerinden.
- Telefon değiştiren, uygulamayı silip yeniden yükleyen veya farklı bir cihazdan giriş yapan kullanıcı, "satın alımları geri yükle" ile önceden aldığı Premium aboneliğini yeniden etkinleştirebilir; bu adım mağaza hesabına bağlı olarak çalışır ve tekrar ödeme istemez.

---

## 9. Çevrimdışı Kullanım

### Kullanıcı Ne Yapar
- **İndirir:** Bir şehir seçer. İndirmeden önce paketin tahmini boyutunu görür, isterse yalnızca Wi-Fi'da indirmeyi tercih eder. İndirmeyi duraklatıp sürdürebilir.
- **İnternetsiz kullanır:** Haritayı gezer, işletmeleri ve kategorileri görür, filtreler, işletme profillerini ve menüleri açar, toplu taşıma hatlarını, duraklarını ve kalkış-varış önerilerini inceler (bunlar sefer tablosuna dayandığı için internetsiz de çalışır), favorilerine bakar.
- **Yazdıkları bekler:** İnternetsizken yazdığı yorum veya oluşturduğu randevu talebi sıraya alınır ve bağlantı geldiğinde gönderilir; kullanıcı bu durumu açıkça görür.
- **Tazelenir:** İnternet geldiğinde indirilmiş şehrin verileri kendiliğinden güncellenir. Kullanıcı verinin ne kadar güncel olduğunu görür.
- **Yönetir:** Kullanılan toplam depolamayı görür, istediği şehir paketini siler.

### İndirilen Paket Neleri Kapsar
Harita görüntüsü, o şehirdeki tüm işletmeler ve bilgileri, çalışma saatleri, dijital menüler, işletme başına yorum özetleri, toplu taşıma hatları, duraklar ve sefer saatleri, şehir sınırı.

### İndirme Nereden Başlar, Durum Nerede Görünür

İndirme **şehir kartından** başlar — baktığın şehri indirirsin — ve
**Ayarlar → Veri ve Depolama**'dan yönetilir: liste, boyut, son güncelleme,
silme. İki ayrı yer değil, bir eylem ve bir defter.

Ücretsiz kullanıcı satırı **görür**, yanında altın kilitle (§10); dokununca
paywall açılır. §1.6 zaten beklemedeki bir maddenin görünür olmasını ve ne
olduğunu yazmasını şart koşuyor, ve §8'e göre çevrimdışı erişim Premium'un
en güçlü özelliği — saklanan bir özellik satılmaz.

### Bir Paketin Durumları

Her biri §1.6 gereği ayrı tasarlanır ve üç yerde de (kart, liste satırı,
Ayarlar) kendi cümlesiyle görünür:

| Durum | Kullanıcıya ne der |
|---|---|
| **Yok** | İndirilebilir; tahmini boyut yazılıdır |
| **Sırada** | Bekliyor; sıradaki yerini ve iptal seçeneğini gösterir |
| **İniyor** | Yüzde, kalan boyut, duraklat |
| **Duraklatıldı** | Neden durduğu (kullanıcı / Wi-Fi bekleniyor) ve sürdür |
| **Hazır** | Boyut ve **son güncelleme tarihi** |
| **Eskimiş** | Hazır ama veri eski; tazele |
| **Başarısız** | Ne olduğu ve yeniden dene |
| **Parçalı** | Büyük şehirde hangi bölgeler inmiş, hangileri inmemiş |

İşaretin söylediği şey "indirildi" değil, **tazeliktir**: kullanıcının sorusu
"indirdim mi" değil, "uçakta açılır mı ve içindeki bilgi eski mi"dir.

Listede indirilmiş şehirler en üstte kendi başlığı altında toplanır.
İndirme yalnızca açık şehirlerde mümkündür; "yakında" bir şehrin indirilecek
paketi yoktur.

### Sınırlar
Paket boyutunu makul tutmak için harita detay seviyesi sınırlıdır. Çok büyük şehirlerde paket bölge bazlı parçalı indirilebilir.

---

## 10. Tasarım Sistemi

### Genel İlke
Uygulama **hem açık hem koyu temayı** eksiksiz destekler. Zemin, yüzey, ince çizgi ve metin rolleri temalar arasında **tersine döner**: açık temada soluk mavi-gri zemin, beyaz kartlar, koyu metin; koyu temada koyu zemin, yükseltilmiş koyu kartlar, açık metin.

**Ana tema açıktır.** Ürün açık temada tasarlanır, koyu tema onun tersidir — tersi değil. Bu, koyu temanın ikinci sınıf olduğu anlamına gelmez (§1.6'daki "bitti tanımı" her ekranın iki temada da kontrol edilmesini şart koşar); hangi temada tasarım kararı verildiğini belirler. Önceki sıralama koyu temayı önce koyuyordu ve sonuç, yalnızca koyu zeminde gerçekten çalışan bir tipografi ve kontrast düzeniydi.

Kullanıcı temayı **ilk açılış akışında kendisi seçer** (açık / koyu / sistem) ve bu tercih Ayarlar → Görünüm'den her zaman değiştirilebilir. Seçim üç soyut etiketle değil, her seçeneğin gerçek paletiyle çizilmiş küçük birer uygulama önizlemesiyle sunulur.

**Seçim yapılana kadar cihaz karar verir.** Uygulama ilk açıldığında `ThemeMode.system` ile başlar; telefonunu koyu modda kullanan biri bu soruyu zaten yanıtlamıştır ve yeni bir uygulamanın beyaz ekranla açılması, verilmiş bir ayarın görmezden gelinmesidir. Bu, "ürün açık temada tasarlanır" ilkesiyle çelişmez: biri tasarım kararlarının hangi zemine göre verildiğini, diğeri belirli bir telefonun hangi temayla açılacağını belirler. İlk açılış akışındaki tema adımı da bu yüzden "sistem" seçili başlar.

**Açılış (splash) ekranı bu seçimin dışındadır ve her zaman açıktır.** İşaretin pini çizilmiş değil, "C" harfinin içindeki **negatif alandır**; koyu veya renkli bir zeminde bu boşluk zeminle dolar ve pin kaybolur. Bu yüzden markanın tam renkli hâli yalnızca açık zeminde kullanılır. Renkli/koyu bir yüzeyin üstünde (ör. marka bandı, ana ekranın hero'su) işaretin **tek renk siluet** hâli kullanılır ve yüzeyin kendi metin rengiyle boyanır — böylece boşluk geri gelir.

**Marka bu tersinmenin dışındadır.** Uygulamanın gerçek işaretinden (`city mate icon.jpeg` — açık camgöbeğinden koyu laciverte inen gradyanlı bir konum pini) okunan canlı bir mavi gradyan; iki temada da **aynı** kalır, çünkü işaretin kendisi sistem temasıyla değişmez. Bu gradyan birincil butonlarda, giriş/kayıt ekranlarının üst bandında ve açılış ekranında görünür — nerede görünürse görünsün aynı üç durak: açık camgöbeği → canlı mavi → koyu lacivert-mavi (`AppGradients.vertical`, bkz. `app_colors.dart` içindeki `gradientTop/Mid/Bottom`).

Okunan yüzeyler — form alanları, listeler, ayarlar, metin blokları — hâlâ tek bir sessiz tondan (OKLCH ~230°) kurulur ve bir şeyin öne çıkması gerektiğinde bunu renkle değil **ağırlık, kontrast ve boşlukla** yapar. Marka gradyanı bu sessizliğin **istisnasıdır**, kuralın kendisi değil — ekranın geri kalanı hâlâ sakin kalır ki gradyan gerçekten öne çıksın.

**Renk veridir, süs değildir — ama veri az değildir.** Renk anlam taşıdığı yerde belirir ve orada çekingen davranmaz: haritadaki kategori pinleri, ulaşım hatları, ve üç işlevsel durum (premium / hata / başarı). Bunların kroması bu revizyonda yükseltildi — artık sessiz bir arayüzün değil, canlı bir gradyanın yanında duruyorlar ve eskisi kadar sakin kalırlarsa görünmez olurlardı.

**Marka blokları ürünün kendi görsel diliyle canlanır.** Marka gradyanının üzerinde ulaşım hatlarının akan bandı, ince bir tane (grain) dokusu ve — arka planı bulanıklaştıracak gerçek içerik olduğunda — cam yüzeyler durur (bkz. Bileşen Kuralları). Bunlar süsleme değildir: bandın çizdiği şey ürünün gerçekten çizdiği şeydir.

> **Şehir-ada metaforu buraya dahil değildir.** "Şehir, koyu zemin üzerinde tek başına duran bir ada gibi görünür" ifadesi yalnızca **şehir haritası ekranına** aittir; orada sınırın anlamı vardır. Aynı silueti her formun arkasına koymak hem metaforu tüketir hem haritayla ilgisi olmayan ekranlarda yanlış şey söyler.

Tüm değerler algısal olarak tekdüze bir uzayda (OKLCH) hesaplanır; türetme `tools/palette/oklch.py` içindedir, marka gradyanının işaretten okunuşu `tools/icons/process_logo.py` içindedir, kurallar `palette_system_test.dart` ile doğrulanır.

### Renk Paleti — Açık Tema

| Rol | Hex |
|---|---|
| Zemin — şehir dışı boş alan | `#E3E8EF` |
| Sayfa zemini | `#F0F4F9` |
| Kart / yüzey | `#FFFFFF` |
| Sessiz dolgu (ikon butonu, çip) | `#E0E8F4` |
| İnce çizgi | `#D8DEE7` |
| Kenarlık | `#C7CEDA` |
| Üçüncül metin | `#7C8797` |
| İkincil metin | `#586679` |
| Ana metin | `#122136` |

### Renk Paleti — Koyu Tema (açık temanın tersi)

| Rol | Hex |
|---|---|
| Zemin — şehir dışı boş alan | `#101C30` |
| Sayfa zemini | `#18263B` |
| Kart / yüzey | `#253851` |
| Sessiz dolgu | `#314762` |
| İnce çizgi | `#3B506B` |
| Kenarlık | `#7F9BB9` |
| Üçüncül metin | `#ABBDD6` |
| İkincil metin | `#C2D1E6` |
| Ana metin | `#F2F5FB` |

[30 Aralık 2026 koyu tema karşılaştırması](kanit/2026-12-30/koyu-tema/README.md)
uyarınca koyu yüzeylerde bağlantılar, odak ve seçili simgeler için
`#88C7FF` kullanılır. Açık temanın renkleri ve iki temadaki ana düğme
gradyanı korunur.

### Marka Gradyanı — her iki temada aynı

| Durak | Hex | OKLCH |
|---|---|---|
| Üst (açık camgöbeği) | `#54ACF4` | L 0.72 C 0.135 H 246 |
| Orta | `#1C7DEE` | L 0.60 C 0.190 H 256 |
| Alt (koyu lacivert-mavi) | `#2043CD` | L 0.46 C 0.215 H 266 |

Düz dolgulu birincil eylemlerde `#0074E8` üzerinde beyaz metin kullanılır. Koyu zeminde metin veya simge olarak kullanılan mavi vurgu `#88C7FF` olur. Marka gradyanı ekranda tek bir ana eyleme dikkat çeker.

### İşlevsel Renkler — her birinin tek bir görevi var

| Rol | Açık tema | Koyu tema |
|---|---|---|
| Premium işareti (kilit) | `#97750D` | `#D6B35A` |
| Hata | `#AF3C3A` | `#FFAAA4` |
| Başarı | `#397949` | `#80D9A6` |

Bu üçü asla vurgu veya süs amacıyla kullanılmaz.

### Harita Temaları

**Varsayılan tema haritayı uygulamanın temasıyla birlikte çevirir:** açık temada açık harita, koyu temada koyu harita. Ayrı bir "harita teması" ayarı yapmadan bunu istemek zorunda kalmak, kullanıcının zaten verdiği bir kararı ikinci kez sormaktır — ve gece koyu bir uygulamanın ortasında beyaz bir haritanın açılması, §10'un başındaki tersinme kuralının haritada uygulanmaması demektir. Premium temalar bu tersinmenin dışındadır: onlar bir açık/koyu tercihi değil, **seçilmiş bir kimliktir**; "Neon Mor"u seçen kişi neon moru istemiştir.

**Bu kural iki harita ekranının ikisinde de geçerlidir** — il seçimi ve şehir haritası. İl seçiminde tema iki şeyi birden çevirir: illerin karası ve onların üzerinde durduğu zemin. Değişmeyen tek şart, **zemin ile karanın birbirine karışmaması**dır: koyu temada koyu zemin üzerinde bir kademe aydınlık kara, açık temada açık zemin üzerinde ondan ayrılan bir kara. Ülke, iki temada da ekranda tek başına duran bir ada olarak okunur.

| İl seçimi | Zemin (ülke dışı) | Kara (iller) |
|---|---|---|
| Koyu | koyu — sayfa zemininden bir kademe derin | zeminden belirgin şekilde aydınlık |
| Açık | açık — sayfa zemininden bir kademe derin | zeminden belirgin şekilde açık, kenarları kendi çizgisiyle ayrılan |

| Tema | Kara | Su | Anayol | Erişim |
|---|---|---|---|---|
| Varsayılan — açık | `#ECF0F7` | `#B8D5EF` | `#FFFFFF` | Herkes |
| Varsayılan — koyu | `#202F44` | `#244B68` | `#637F9E` | Herkes |
| Mürekkep Mavisi | `#0A1426` | `#13406B` | `#3B66A8` | Premium |
| Neon Mor | `#120B22` | `#2E1C5E` | `#6A4ACF` | Premium |
| Petrol Yeşili | `#0A1511` | `#0F4038` | `#2F6A55` | Premium |

Üç değer üç **rol**dür, üç düz dolgu değil:

- **Kara**, şehrin üstünde durduğu zemindir ve her zaman kendi temasının *boşluk* renginden bir adım **daha aydınlıktır** — böylece şehir, iki temada da ekrandaki tek "yanan" şeydir. §2'nin ada metaforu rengin kendisinden değil bu farktan doğar.
- **Anayol**, yolun *yüzeyidir* ve iki temada da karadan daha aydınlıktır: yol ağı şehrin ışığıdır.
- Geri kalan her katman (ikincil yol, yapı, demiryolu, sınır, etiket ve yolun kontur çizgisi) yalnızca **kara ile anayol arasındaki mesafeden** hesaplanır; stil dosyasında elle yazılmış tek bir renk yoktur. Kontur çizgisi bu yüzden koşulludur: koyu haritada yol zaten zeminden yeterince ayrıldığı için ayrı bir kontur çizilmez, açık haritada yol ile zemin birbirine yakın olduğundan yolun şeklini çizen daha koyu bir çizgi belirir.

> Bu tablo yalnızca **Sokak görünümünün** renk temalarıdır. **Uydu** ayrı ve bağımsız bir görünüm eksenidir, renk teması almaz.

### Kategori Renkleri — İşletmeler (Pin)

Altısı da tek bir açıklık ve tek bir doygunlukta türetilmiştir; yalnızca ton değişir. Böylece hiçbir kategori diğerinden fazla bağırmaz. Tonlar birbirinden en az 30°, marka gradyanının kapladığı H 246–266 bandından en az 29° uzaktır. Yalnızca harita pinlerinde ve filtre çiplerinde görünürler.

| Kategori | Koyu tema | Açık tema |
|---|---|---|
| Eczane | `#E37FB0` | `#A04374` |
| Kafe | `#E48C4A` | `#9F5000` |
| Restoran | `#A2AE3F` | `#677000` |
| Market | `#5FBC76` | `#157E3C` |
| Hastane | `#00B9D2` | `#007687` |
| Berber / Kuaför | `#B290EC` | `#7653AA` |

### Ulaşım Renkleri — Hatlar (Çizgi)

Pinlerden bir kademe daha sakin: bir hat, bir pinden çok daha geniş alan kaplar.

| Ulaşım Türü | Koyu tema | Açık tema |
|---|---|---|
| Metro | `#4FAAD3` | `#006789` |
| Tramvay | `#BC89C7` | `#774882` |
| Otobüs | `#B89B4B` | `#735A00` |
| Minibüs / Dolmuş | `#D88577` | `#8F4439` |
| Deniz ulaşımı | `#49B49B` | `#006E5B` |

**Kural:** İşletmeler **pin**, ulaşım hatları **çizgi** biçimindedir; şekil farkı ikisini haritada ayırır. Kategori ve hat rengi haritada, filtre çipinde ve kartlarda **her yerde aynıdır** — kullanıcı renkten türü tanır.

### İkonlar
Emoji kullanılmaz. Kategoriler ve ulaşım türleri için **tutarlı bir ikon seti** kullanılır; hepsi aynı çizgi kalınlığı, aynı köşe yumuşaklığı ve aynı optik boyutta olur. İkonlar tek renklidir — arayüzdeki her ikon metin rengindedir, rozetlenmez.

### Tipografi
- **Baloo 2** (700/800) — başlıklar ve marka.
- **Manrope** (400–800) — gövde metni, etiket, buton. Harita üzerindeki il ve yer adları da bu ailededir; harita yazıları uygulamayla birlikte paketlenir, ağdan çekilmez.
- **Caveat** (600) — yalnızca **el yazısı ara söz**: uygulamanın kendi sesiyle söylediği kısa, insani bir not. Başlıkta, etikette veya bir başlığın içindeki tek kelimede asla kullanılmaz; bir ürünü tebrik kartına çeviren hareket budur.
- Üçü de Türkçe karakterleri tam destekler ve uygulamaya gömülüdür (çevrimdışı çalışması için ağdan indirilmez).
- İkisi de **değişken (variable) font**tur. Ağırlık `fontWeight` ile değil, **`fontVariations` ile `wght` ekseni** üzerinden verilir; `fontWeight` tek başına yalnızca hangi yüzün yükleneceğini seçer ve tek yüzlü bir değişken fontta hiçbir şeyi değiştirmez — metin fontun varsayılan ekseninde (Baloo 2'de 400, Manrope'ta **200**) çizilir. Bu, §1.2'nin yasakladığı "tek ağırlıkla yazılmış, hiyerarşisiz metin"in kazara ortaya çıkma yoludur. `typography_weight_test.dart` bunu doğrular.

| Stil | Font / Ağırlık | Boyut |
|---|---|---|
| Display | Baloo 2 / 800 | 36–42 |
| Başlık | Baloo 2 / 700 | 22–24 |
| Gövde | Manrope / 500 | 14–16 |
| Etiket | Manrope / 800 (büyük harf) | 11–12 |
| El yazısı ara söz | Caveat / 600 | 19 |

**İri sayı kalıbı:** Bir ölçüm (puan, mesafe, süre, ücret) küçük ve sessiz bir üst etiket, altında iri bir sayı, yanında birimi olarak yazılır. Sayıyı önemli kılan şey renk değil, etrafındaki sessizliktir.

### Bileşen Kuralları
- Köşe yarıçapı öğenin boyutuyla ölçeklenir: küçük yüzeyler 12, buton ve girdiler 16, kartlar 24, hero kartlar 28, alt paneller 32, çipler tam yuvarlak.
- Kartlar açık temada neredeyse görünmeyen yumuşak bir gölgeyle, koyu temada ince bir çizgiyle ayrılır.
- Pin: damla biçimli, kategori renkli, ince beyaz kenarlık.
- Hat çizgisi: ulaşım türü renginde, duraklar hat üzerinde küçük noktalarla işaretli.
- Premium kilidi: kilitli özelliğin yanında küçük altın kilit ikonu.
- Boşluk düzeni: 8'in katları (ikon-etiket mikro aralığı için tek istisna 4). Kart içi 24, bölümler arası 32.
- **Hareket, kimliğin parçasıdır.** Auth ve karşılama ekranlarında: marka bandındaki hatlar kendini çizer ve bir süre akar sonra durur (sonsuz döngü değil — §1.9 boşta kare üretmeyi saymaz), form satırları kademeli belirir, şifre kuralları dolarken çubuk altından yeşile döner. "Hareketi azalt" açıkken hepsi son karesine atlar.
- **Cam yüzeyler** yalnızca gerçekten bir şeyin üstünde yüzen panel ve kontrollerde kullanılır — haritanın üstünde, marka gradyanının/ulaşım bandının üstünde yüzen bir geri düğmesinde, ya da bir görselin üstündeki bir kartta. Arkasında bulanıklaştırılacak içerik yoksa cam bedava değildir, sadece GPU harcar; tek bir panel ~1.2ms GPU süresine mal olur, iki katman üst üste bu maliyeti ikiye katlar ve görsel fark neredeyse hiç yoktur — bu yüzden bir cam yüzey asla başka bir cam yüzeyin içine yerleştirilmez. Bulanıklık sabit (28px) tutulur, canlandırılmaz; düşük donanım için buzlanma kapatılabilir.
- Harita altlığında yabancı işletme etiketi bulunmaz; her işletme CityMate'in kendi pinidir.
- Şehir sınırı ince bir çizgiyle belirtilir; sınırın dışı boştur.

---

## 11. Gelir Modeli

### A) Kullanıcı Premium (B2C)
Aylık ve indirimli yıllık abonelik, 7 gün ücretsiz deneme. Değer: çevrimdışı erişim, reklamsız kullanım, premium harita temaları, sınırsız koleksiyon, akıllı filtreler, özel bildirimler, erken erişim.

### B) İşletme Premium (B2B)
Aylık abonelik: dijital menü, randevu sistemi, duyuru gönderimi ve öne çıkan rozet. **Öne Çıkan İşletme:** kategori sonuçlarında üst sıra; reklam olduğu açıkça belirtilir.

### C) Reklam
Yalnızca ücretsiz kullanıcıya gösterilir; Premium reklamları tamamen kaldırır. Yerleşim, uygulamanın "modern ve özenli" kimliğini bozmayacak şekilde sınırlıdır: reklam yalnızca liste görünümü ve arama sonuçlarında, satırlar arasına serpiştirilmiş şekilde bulunur. **Şehir haritasının kendisinin üzerine, harita ekranına veya bir işletme/randevu/menü akışının ortasına asla reklam yerleştirilmez** — ana deneyim hiçbir zaman kesintiye uğratılmaz.

### D) İleride
Şehir bazlı sponsorlu koleksiyonlar, turizm ve yerel iş birlikleri.

---

## 12. Hukuki Belgeler ve Sözleşmeler

Uygulama, gerçek ve yayına hazır bir ürün olarak eksiksiz bir hukuki çerçeveyle yayınlanır. Aşağıdaki belgeler kayıt sırasında onaylatılır, ayarlarda her zaman erişilebilir olur ve güncellendiğinde kullanıcıya bildirilir. Bu belgelerin tamamı zorunlu çekirdeğin parçasıdır ve avukat onaylı şablonlardan hazırlanır (bkz. [Ölçeğe Göre Kademelendirme](#113-ölçeğe-göre-kademelendirme)).

### Kullanıcıya Yönelik Belgeler

**Kullanım Koşulları / Kullanıcı Sözleşmesi**
Uygulamayı kullanma hakkı ve sınırları, yasak davranışlar, hesabın askıya alınma veya kapatılma koşulları, sorumluluk sınırlamaları, uygulanacak hukuk ve uyuşmazlık çözüm yeri.

**Gizlilik Politikası**
Hangi verinin toplandığı, ne amaçla kullanıldığı, ne kadar saklandığı, kimlerle paylaşıldığı (harita/altyapı sağlayıcıları, bildirim servisi, ödeme sağlayıcısı gibi), kullanıcının verisi üzerindeki hakları ve bunları nasıl kullanacağı.

**KVKK Aydınlatma Metni**
6698 sayılı Kişisel Verilerin Korunması Kanunu kapsamında; veri sorumlusunun kimliği, işlenen kişisel veri kategorileri (kimlik, iletişim, konum, işlem güvenliği verisi vb.), işleme amaçları, hukuki sebepleri, aktarıldığı taraflar ve veri sahibinin kanundan doğan hakları (bilgi talep etme, düzeltme, silme, itiraz).

**Açık Rıza Metinleri**
Kanunen zorunlu olmayan işleme faaliyetleri için ayrı ve özgür iradeye dayalı onay metinleri: konum verisinin kişiselleştirme amaçlı işlenmesi, pazarlama/kampanya bildirimleri, kullanım analitiği. Her biri diğerinden bağımsız olarak açılıp kapatılabilir; birini reddetmek uygulamanın temel işlevini engellemez.

**Veri Sahibi Başvuru Formu**
Kullanıcının KVKK kapsamındaki haklarını kullanmak için başvuru yapabileceği, kimlik doğrulaması içeren form ve süreç açıklaması.

**Mesafeli Satış / Abonelik Sözleşmesi**
Premium abonelik satın alındığında kurulan sözleşme: tarafların bilgileri, hizmetin tanımı, ücret ve faturalandırma dönemi, otomatik yenileme koşulu, cayma hakkının dijital hizmetlerde ne zaman ve nasıl kullanılabileceği (veya hizmetin anında ifasına açık rıza verildiğinde cayma hakkının düştüğünün açık bildirimi), iptal ve iade koşulları.

**Uygulama İçi Satın Alma Şartları**
Ödemenin uygulama mağazası (App Store / Google Play) üzerinden yönetildiği, iptal ve iade taleplerinin mağaza politikalarına tabi olduğu, otomatik yenilemenin nasıl durdurulacağı.

**Kullanıcı İçeriği ve Topluluk Kuralları**
Yorum, puan ve fotoğraf paylaşırken uyulması gereken kurallar; yasaklı içerik türleri (hakaret, yanıltıcı bilgi, telif ihlali); ihlal durumunda içeriğin kaldırılması ve hesap yaptırımları; paylaşılan içerik üzerindeki hakların uygulamaya nasıl bir kullanım lisansı verdiği.

**Konum Verisi Kullanımı Açıklaması**
Konumun hangi özellikler için, hangi hassasiyette ve ne kadar süreyle kullanıldığının izin ekranında ve ayarlarda ayrı ayrı açıklanması.

**Çocukların Gizliliği ve Yaş Sınırı**
Uygulamanın hedef yaş grubu ve küçüklerin verisinin bilerek toplanmadığına dair beyan; yaş sınırının altında olduğu tespit edilen hesaplar için işleyiş.

**Sorumluluk Reddi**
İşletme bilgilerinin (çalışma saati, menü, fiyat) ilgili işletme tarafından girildiği, uygulamanın doğruluğu garanti etmediği ancak "kapandı/yanlış bildir" mekanizmasıyla güncelliği desteklediği; toplu taşıma sefer bilgilerinin resmî kaynaklardan alındığı ve değişebileceği.

**Fikri Mülkiyet ve Telif Bildirimi**
Uygulamanın kendi tasarım ve yazılımının telif durumu; kullanılan harita verisinin kaynağının (ör. OpenStreetMap ve katkıda bulunanlar) gerektiği şekilde atıflandırılması; kullanıcı tarafından yüklenen görsellerde telif ihlali bildirimi süreci.

**Çerez Politikası**
Uygulamanın web tarafı veya işletme paneli web üzerinden erişiliyorsa, kullanılan çerezlerin türü, amacı ve yönetim arayüzü.

### İşletmeye Yönelik Belgeler

**İşletme Kullanıcı Sözleşmesi**
İşletme hesabı açan tarafın hakları ve yükümlülükleri; girdiği bilgilerin (fiyat, menü, çalışma saati) doğruluğundan sorumlu olduğu; öne çıkarma ve premium hizmetlerin şartları; hesabın askıya alınma koşulları.

**İşletme Verisi ve Fatura Bilgilendirmesi**
İşletme Premium ödemeleri için fatura süreci, vergi bilgisi talebi ve iptal/iade koşulları.

### Uygulanma Kuralları
- Tüm belgeler kayıt sırasında **okunabilir şekilde** sunulur; onay kutucuğu önceden işaretli gelmez.
- Zorunlu olan (Kullanım Koşulları, Gizlilik Politikası, KVKK Aydınlatma Metni) ile isteğe bağlı olan (pazarlama rızası gibi) onaylar **ayrı** toplanır; biri diğerine bağlanmaz.
- Her belgenin yürürlük tarihi ve sürüm geçmişi tutulur; önemli bir değişiklikte kullanıcıya bildirim yapılır ve gerekiyorsa yeniden onay istenir.
- Belgelerin tamamı Ayarlar → Hukuki ve Uygulama Hakkında bölümünden her an okunabilir.

---

## 13. Yayın ve Mağaza Hazırlığı

Uygulama kod olarak tamamlanmış olsa bile, mağazada yayınlanabilmesi için ayrıca hazırlanması gereken bir içerik ve süreç bütünü vardır.

### Mağaza Listeleme İçeriği
Uygulama ikonu, ekran görüntüleri (koyu ve varsa açık temada), tanıtım videosu, kısa ve uzun açıklama metni, arama için anahtar kelimeler, kategori seçimi, iletişim bilgileri ve destek adresi.

### Yaş Derecelendirmesi ve İçerik Beyanı
Uygulama mağazalarının istediği içerik derecelendirme anketinin doldurulması; kullanıcı üretimi içerik (yorum, fotoğraf) barındırdığının beyan edilmesi.

### Gizlilik Beyanı (Mağaza Düzeyinde)
Mağazaların kendi "veri güvenliği/gizlilik etiketleri" formlarının, uygulamanın gerçekte topladığı verilerle birebir uyumlu doldurulması.

### Test ve İnceleme Hazırlığı
Mağaza incelemesi için test hesabı sağlanması, incelemecinin karşılaşabileceği tüm akışların (misafir modu, Premium, işletme girişi) çalışır durumda olması.

### Sürüm Notları
Her yayında kullanıcıya gösterilecek, o sürümde neyin değiştiğini anlatan kısa ve anlaşılır notlar.

### Marka Varlıkları
Uygulama ikonunun farklı boyutlardaki karşılıkları, açılış ekranı görseli, sosyal medya ve web için tanıtım görselleri.

Kaynak işaret depo kökünde `city mate icon.jpeg` olarak durur: açık camgöbeğinden koyu lacivert-maviye inen gradyanlı bir konum pini, altında iki tonlu "CityMate" kelime markası. `tools/icons/process_logo.py` bu görüntüden markayı kırpıp arka planını şeffaflaştırarak Android launcher ikonu setini (`app/android/app/src/main/res/mipmap-*`) ve uygulama içi kullanılan `app/assets/brand/mark.png` dosyasını üretir; marka gradyanının uçlarını (`app_colors.dart`'taki `gradientTop/Mid/Bottom`) de bu görüntüden ölçerek verir. Kaynak görüntü değişirse betik yeniden çalıştırılır, hiçbir ikon dosyası elle düzenlenmez.

---

## 14. Sürüm Önceliklendirmesi

Her sürüm, [Kalite Standardı](#1-kalite-standardı-ve-yapım-kuralları) bölümündeki "bitti tanımı" sağlanmadan yayınlanmaz. Kapsam daraltılabilir, kalite düşürülemez.

### Sürüm 1 — Temel Keşif (Tek Pilot Şehir)

Sırası, [Aşamalı Uygulama](#114-aşamalı-uygulama--tek-seferde-değil) ilkesine göre şöyledir; her adım kendi içinde bitirilmeden bir sonrakine geçilmez.

1. **Proje iskeleti ve tasarım sistemi** — palet, tipografi, bileşenler, hareket kuralları. *(tamamlandı)*
2. **İlk açılış (tanıtım) akışı** — tanıtım slaytları, tema seçimi, izin hazırlığı, misafir/giriş çatalı. Dokümanın önceki hâli bunu son sürüme koyuyordu; yanlıştı — bir kullanıcının gördüğü ilk ekran, en son yapılacak iş olamaz. *(tamamlandı)*
3. **Kimlik doğrulama akışı** — kayıt, giriş, telefon doğrulama, şifremi unuttum, oturum yönetimi, hesabı silme. *(tamamlandı; Apple ile giriş ve iki adımlı doğrulama/hesap kurtarma beklemede)*
4. **Şehir seçimi ekranı** — 81 il, arama, liste alternatifi, seçim kartı ve şehre giriş. *(tamamlandı)*
5. **Ayarlar** — bölüm ağacının tamamı, tema değişimi dahil.
6. **Şehir haritası ve imza geçişi** — seçimden sonra kameranın şehre inmesi ve şehir dışının kaybolması.
7. **Kategori filtreleme, liste görünümü, işletme profilleri, puanlama ve yorum.**
8. **Backend tamamlama** — sürüm uyumluluğu/bakım modu, API sürümleme, güvenlik kontrol listesi.
9. **Ücretsiz sürümde reklam**, raporlanan içerik için temel yönetim paneli, mağaza listeleme içeriği ve zorunlu hukuki belgeler.

### Sürüm 2 — İşletme Tarafı ve Premium
İşletme profil ve menü yönetimi, dijital menü, işletme kayıt ve doğrulama akışı (yönetim panelinden onay ile), yorum itirazı mekanizması. Kullanıcı Premium aboneliği, satın alımları geri yükleme ve reklamsız geçiş.

### Sürüm 3 — Ulaşım ve Çevrimdışı
Toplu taşıma katmanı: hatlar, duraklar, hat detayı, işletmeye en yakın durak. Çevrimdışı şehir indirme, premium harita temaları, akıllı filtreler, randevu sistemi, favoriler, bildirimler, nöbetçi eczane. Yönetim panelinde destek talepleri ve istatistik görünürlüğü genişler. Yeni illerin açılması.

### Sürüm 4 — Olgunlaşma
Sınırsız koleksiyonlar, fiyat ve menü takibi bildirimleri, yakınımdaki duraklar, yardım ve destek içeriği, İngilizce dil desteği, büyük şehirlerde parçalı çevrimdışı indirme.

**Pusula asistanı** bu sürümde açılır. Bilerek en sona bırakıldı: asistan
ancak arkasındaki veri tamamsa işe yarar — işletme profilleri, menüler,
yorumlar ve ulaşım verisi yerine oturmadan sorulan her sorunun cevabı "bu
bilgi yok" olur, ki bu bir asistanı tanıtmanın en kötü yoludur. Özelliğin
tanımı ve sınırları için bkz. [Freemium Modeli](#8-freemium-modeli).

---

## 15. Başarı Kriterleri

| Metrik | Hedef |
|---|---|
| Aktif şehir sayısı | 1 → 5 |
| Listelenen işletme (pilot şehir) | 1.000+ |
| Aylık aktif kullanıcı | Büyüme odaklı |
| **Uygulama mağazası puanı** | 4.5+ |
| **Çökme oranı** | %0,5 altı |
| **Kullanıcı Premium dönüşümü** | %3–5 |
| **Deneme → ücretli dönüşüm** | %30+ |
| **Premium içinde çevrimdışı indiren oranı** | %50+ |
| Ulaşım katmanını kullanan kullanıcı oranı | %40+ |
| İşletme profili sahiplenme | %10+ |
| İşletme Premium dönüşümü | %5+ |
| Randevu tamamlanma oranı | %80+ |

---

## 16. Riskler ve Önlemler

| Risk | Önlem |
|---|---|
| Uygulama şablon/yapay görünür | Her ekran için üç referans incelenir, hazır ve olgun bileşenler kullanılır, hareket standardı uygulanır |
| Kalite yerine hız tercih edilir | "Bitti tanımı" sağlanmadan sonraki ekrana geçilmez; kapsam daraltılır, kalite düşürülmez |
| Güvenlik açığı kalır | OWASP MASVS kontrol listesi baştan sona geçilir, bağımlılıklar güncel tutulur, yayın öncesi sızma testi yapılır |
| Düşük donanımlı telefonlarda uygulama kasar | Her önemli ekran gerçek eski cihazda profil modunda test edilir; darboğaz profil aracıyla bulunup doğru teknikle çözülür, özellik kısılarak değil |
| Kalabalık haritada (çok pin/hat) performans düşer | Ekran dışı öğeler işlenmez, yoğun bölgelerde pinler gruplanır |
| Tavuk-yumurta: işletme yoksa kullanıcı gelmez | Haritayı açık kaynak veriyle dolu başlat; pilot şehirde işletmeleri tek tek kazan |
| Premium'un değeri az algılanır | Çevrimdışı + reklamsız + temaları güçlü tek paket olarak sun; 7 gün ücretsiz deneme |
| Çevrimdışı paket boyutu büyür | Harita detay seviyesini sınırla, Wi-Fi indirme tercihi sun, büyük şehirlerde parçalı indirme |
| Çevrimdışı veri eskir | Verinin ne kadar güncel olduğunu göster, internete bağlanınca otomatik tazele |
| Ulaşım verisi her şehirde aynı kalitede değil | Şehirde hangi ulaşım türü için veri varsa yalnızca o türler gösterilir; verisi olmayan tür panelde hiç görünmez, veri hiç olmayan şehirde katmanın tamamı gizlenir |
| Sefer saatleri değişir, veri eskir | Açık veriyi düzenli tazele, son güncelleme tarihini göster, hatalı bilgi bildirimi al |
| Harita ulaşım hatlarıyla kalabalıklaşır | Ulaşım katmanı açılıp kapatılabilir; tür bazlı filtre sunulur |
| İşletme verisi güncelliğini yitirir | "Kapandı bildir" butonu, menüde son güncelleme tarihi, profil sahiplenince sorumluluğun işletmeye geçmesi |
| Biri olmayan bir işletmeyi sahiplenir | İşletme sahipliği telefon, belge veya adres koduyla doğrulanmadan onaylanmaz; doğrulama tamamlanana kadar profil düzenleme yetkisi kısıtlı kalır |
| Yönetim paneli yetkisi kötüye kullanılır | Erişim ayrı ve kısıtlı yetki seviyesi gerektirir; her yönetici işlemi kim/ne zaman/ne yaptı bilgisiyle kayıt altına alınır |
| Uygulama mağazası incelemesinde reddedilir | Test hesabı, eksiksiz gizlilik beyanı ve tüm akışların (misafir, Premium, işletme) çalışır durumda olması önceden sağlanır |
| Yorum kötüye kullanımı | Raporlama, başlangıçta manuel onay, içerik filtresi, hız sınırı |
| Reklam deneyimi bozar | Reklam yalnızca liste ve arama sonuçlarında, satırlar arasına serpiştirilir; haritanın kendisine asla konulmaz; Premium ile tamamen kaldırma |
| Tek şehir kısıtı sınırlayıcı algılanır | Şehir değiştirme tek dokunuş; tanıtımda tek şehir odağı bir değer olarak anlatılır |
| Kişisel veri / KVKK | Açık rıza akışı, veri minimizasyonu, hesap silme hakkı |
| Hukuki belgeler eksik veya güncel değil | Zorunlu ve isteğe bağlı onaylar ayrı toplanır; belge değişikliğinde sürüm takibi ve yeniden onay; abonelik sözleşmesi her satın almadan önce güncel haliyle sunulur |

---

*CityMate © 2026 — Can Ahmet Anıl*

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

Rules:
- For codebase questions, first run `graphify query "<question>"` when graphify-out/graph.json exists. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
