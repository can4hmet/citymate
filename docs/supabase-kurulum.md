# Supabase Panel Kurulumu

> Bu dosyadaki her adım **panelden** yapılır; koddan yapılamaz. Sağlayıcı
> ayarları, e-posta şablonları ve SMTP sunucu tarafındadır — uygulama
> yalnızca sonucu kullanır.
>
> Panel: <https://supabase.com/dashboard> → projeniz.

## 0. Hesap doğrulaması ve şifre değişikliği

Yayından önce **Authentication → Sign In / Providers → Email** altında
**Confirm email**, **Secure email change** ve **Require current password
when changing password** ayarlarını açın. E-posta kodlarını ve kayıt,
kurtarma ve adres değişikliği şablonlarını hedef projede ayrı ayrı doğrulayın.
Uygulama, oturumu açık hesapla şifre değiştirirken önce mevcut şifreyi
doğruluyor ve Auth güncellemesinde `current_password` gönderiyor. Bu alan
tek başına sunucu denetimini etkinleştirmez.

Yerel CLI 3.6 projesinde `auth.email.require_current_password` açık.
`bash tools/cloud/start-local.sh` yanlış ve eksik mevcut şifrenin
reddedildiğini, doğru şifreyle değişikliği, eski şifrenin geçersizliğini
ve kurtarma koduyla sıfırlamayı sınar. Çalışan eski bir yerel yığın ayarı
okumadıysa `/workspace/cm-local` içinde `supabase stop` ile veriyi koruyarak
durdurun, ardından proje kökünden yerel denetimi yeniden çalıştırın.

**Prevent use of leaked passwords** ayarını ve parola politikasını da
hedef projenin yayım kontrolüne ekleyin. Üretim ayarları yerel denetimle
değişmez.

## 1. E-postalardan "Supabase" ismini kaldırmak

Şu an gelen posta **Supabase Auth <noreply@mail.app.supabase.io>**
adresinden geliyor ve içinde 6 haneli kod yok, yalnızca bağlantı var. İki
ayrı ayar bunu düzeltir.

### 1a. Gönderen adı ve adresi — kendi SMTP'niz

Supabase'in kendi gönderim sunucusu kullanıldığı sürece gönderen adı
**değiştirilemez**. Kendi alan adınızdan göndermek zorunlu.

**Authentication → Emails → SMTP Settings → Enable Custom SMTP**

| Alan | Ne yazılacak |
|---|---|
| Sender email | `merhaba@citymate.app` (kendi alan adınız) |
| Sender name | `CityMate` |
| Host / Port / User / Pass | Sağlayıcınızın verdiği değerler |

Ücretsiz başlangıç için uygun sağlayıcılar: **Resend** (ayda 3.000 posta
ücretsiz, kurulumu en kolayı), Brevo, Mailgun, Amazon SES. Alan adınızın
DNS'ine sağlayıcının verdiği **SPF ve DKIM** kayıtlarını eklemeyi
atlamayın; eklenmezse postalar spam'e düşer.

> Supabase'in kendi sunucusunun saatte 3-4 postalık bir sınırı da vardır;
> gerçek kullanıcıya çıkmadan önce custom SMTP zaten zorunlu.

### 1b. 6 haneli kod — e-posta şablonu

**Authentication → Emails → Templates → Confirm signup**

Konu (Subject):

```
CityMate doğrulama kodunuz
```

Gövde (Message body) — bunu olduğu gibi yapıştırın:

```html
<h2 style="font-family:system-ui,sans-serif;color:#122136;margin:0 0 8px">
  CityMate'e hoş geldiniz
</h2>
<p style="font-family:system-ui,sans-serif;color:#586679;margin:0 0 24px">
  Hesabınızı etkinleştirmek için uygulamadaki ekrana bu kodu girin:
</p>
<p style="font-family:system-ui,sans-serif;font-size:32px;font-weight:800;
          letter-spacing:8px;color:#122136;margin:0 0 24px">
  {{ .Token }}
</p>
<p style="font-family:system-ui,sans-serif;color:#7C8797;font-size:13px;
          margin:0 0 24px">
  Kod 1 saat geçerlidir. Bu isteği siz yapmadıysanız bu postayı yok
  sayabilirsiniz.
</p>
<p style="font-family:system-ui,sans-serif;color:#7C8797;font-size:13px;
          margin:0">
  Dilerseniz bu bağlantıya da tıklayabilirsiniz:
  <a href="{{ .ConfirmationURL }}" style="color:#0074E8">E-postamı doğrula</a>
</p>
```

**Kilit nokta `{{ .Token }}`.** Varsayılan şablonda yalnızca
`{{ .ConfirmationURL }}` vardır; kod bu yüzden gelmiyor.

Aynı işlemi şu şablonlar için de yapın (hepsinde `{{ .Token }}` kullanın):

| Şablon | Konu önerisi |
|---|---|
| Confirm signup | `CityMate doğrulama kodunuz` |
| Magic Link | `CityMate giriş kodunuz` |
| Change Email Address | `CityMate e-posta değişikliği kodunuz` |
| Reset Password | `CityMate şifre sıfırlama kodunuz` |

> **Reset Password şablonu artık isteğe bağlı değil.** Şifre sıfırlama akışı
> uygulamada koda dayanıyor: "Şifremi unuttum" kodu gönderiyor, kullanıcı
> kodu giriyor, ardından yeni şifresini belirliyor. Şablonda `{{ .Token }}`
> yoksa posta yalnızca bağlantı taşır ve girilecek kod olmaz.

Uygulama e-posta kodunu `type: signup` ile doğrular; şablonu değiştirmek
bu davranışı bozmaz, yalnızca kodu görünür kılar.

---

## 2. Google ile giriş

İki tarafta iş var: Google Cloud ve Supabase.

### 2a. Google Cloud Console

> Konsol arayüzü değişti: eski "APIs & Services → OAuth consent screen"
> artık **Google Auth Platform** altında. Aşağıdaki bağlantılar doğrudan
> oraya gider.

1. **Ayrı bir proje aç.** Sol üstteki proje seçici → *New project* → ad:
   `CityMate`. Gemini API projesinin içine kurma; orası başka bir iş için
   ve izin ekranı proje başına ayarlanır.

2. <https://console.cloud.google.com/auth/overview> → **Get started**
   - App name: `CityMate`
   - User support email: kendi adresin
   - Audience: **External**
   - Contact information: kendi adresin → kabul et → **Create**

3. <https://console.cloud.google.com/auth/clients> → **Create client**
   - Application type: **Web application** (Android değil — akış
     tarayıcıdan Supabase'e döner, uygulamaya değil)
   - Name: `CityMate Supabase`
   - **Authorized redirect URIs** → ADD URI → tam olarak şunu yapıştır:
     ```
     https://gvfbfkzlzkyveoxiqsgu.supabase.co/auth/v1/callback
     ```
   - **Create** → çıkan **Client ID** ve **Client secret**'ı kopyala.

4. <https://console.cloud.google.com/auth/audience> → Publishing status
   **Testing** ise, aşağıdaki **Test users** listesine kendi Gmail
   adresini ekle.

   > Bu adım atlanırsa Google giriş ekranı "Access blocked: CityMate has
   > not completed the Google verification process" der ve hiçbir şey
   > çalışmaz. Testing modunda yalnızca listedeki adresler girebilir.
   > Herkese açmak için ileride *Publish app* gerekir; şimdilik gerek yok.

### 2b. Supabase paneli

**Authentication → Sign In / Providers → Google**

- Enable Sign in with Google: **açık**
- Client ID / Client Secret: 3. adımdakiler
- Kaydet.

**Authentication → URL Configuration → Redirect URLs** listesine ekle:

```
io.citymate.app://login-callback/
```

Bu şema uygulamanın `AndroidManifest.xml`'inde kayıtlı ve
`SupabaseAuthRepository._oauthRedirect` ile birebir aynı olmalı.

> Açılana kadar uygulama Google butonuna dokunulduğunda tarayıcı bile
> açmaz; sağlayıcının kapalı olduğunu önceden sorup uygulama içinde
> söyler.

---

### 2c. Bağlı hesaplar

CityMate tarayıcı üzerinden Google ve Apple ile giriş ve mevcut hesaba
bağlama akışlarını kullanır. Yayımdan önce sağlayıcı ayarlarını ve
[Supabase kimlik bağlama ayarını](https://supabase.com/docs/guides/auth/auth-identity-linking)
hedef projede kontrol edin.

1. Kullanılacak sağlayıcıları Supabase Auth'ta etkinleştirin. Apple için
   [web OAuth yapılandırmasında](https://supabase.com/docs/guides/auth/social-login/auth-apple)
   Services ID, dönüş alan adı ve istemci gizli anahtarı gerekir. Sağlayıcının
   kabul edeceği HTTPS dönüş adresi Supabase panelinde gösterilir. Gizli
   anahtarları uygulamaya veya Git'e koymayın.
2. **Allow manual linking** seçeneğini kontrol edin. Yerel CLI karşılığı
   `auth.enable_manual_linking`. Sağlayıcı açık olsa da bu seçenek
   kapalıyken kullanıcı kendi hesabına yeni bağlantı ekleyemez.
3. **Redirect URLs** listesinde `io.citymate.app://login-callback/` ve
   `io.citymate.app://login-callback/linked` ayrı ayrı bulunmalı.
   İlk adres giriş ve kurtarmaya aittir. İkinci adres yalnızca uygulamaya
   döndürür. Başarı, aynı oturumun güncel Auth kimlik listesiyle doğrulanır.
4. Deneme hesabıyla tarayıcıyı iptal etmeyi, bağlamayı, uygulamaya dönmeyi,
   bağlı yöntemle tekrar girişi, son yöntemi korumayı ve başka bir giriş
   yöntemi varken kaldırmayı iOS ve Android'de kontrol edin.

Bu sürümde yerel sağlayıcıların kapalı durumu ve denetimli HTTP yanıtları
sınandı. Üretim yapılandırması değiştirilmedi.

## 3. Telefon (SMS) ile giriş

**Authentication → Sign In / Providers → Phone**

- Enable Phone provider: **açık**
- SMS provider: Twilio, Twilio Verify, MessageBird, Vonage veya Textlocal
- Sağlayıcının Account SID / Auth Token / gönderen numarasını girin.

Bu **ücretli** bir servistir; Supabase SMS göndermez, yalnızca sizin
hesabınızı kullanır. Türkiye'ye SMS için sağlayıcının Türkiye
gönderimine izin verdiğinden ve gönderen adı (sender ID) kaydınızın
olduğundan emin olun — Türkiye'de kayıtsız alfanumerik gönderen adları
operatörler tarafından engellenir.

**Message template** alanına:

```
CityMate doğrulama kodunuz: {{ .Code }}
```

Sağlayıcı bağlanana kadar uygulama "SMS ile giriş şu anda kullanılamıyor"
der ve e-postaya yönlendirir.

---

## 3b. Oturum süresi (§1.11)

"Uzun süre kullanılmayınca yeniden giriş istensin" kuralı da panelde
tanımlanır, kodda değil:

**Authentication → Sessions**

- **Inactivity timeout** — bu süre boyunca kullanılmayan oturum düşer.
- **Time-box user sessions** — oturum, ne kadar aktif olursa olsun bu
  sürenin sonunda biter.

Uygulama tarafı zaten hazır: oturum sunucuda geçersizleştiğinde istemci
misafir durumuna düşüyor ve korumalı bir ekrandaysa giriş ekranına
yönlendiriliyor. Süreyi seçmek bir ürün kararı — çok kısası, uygulamayı
haftada bir açan birine her seferinde şifre sordurur.

## 3c. Oturum açık cihazlar

[Oturum listesini ekleyen göçü](../supabase/migrations/20261230131500_list_own_sessions.sql)
önceki göçlerden sonra uygula. Yeni bir cihaz tablosu veya mobil uygulama
için yönetici anahtarı gerekmiyor. Oturumları Supabase Auth tutuyor.
`list_own_sessions` yalnız isteği yapan hesabın etkin uygulama oturumlarını
döndürür. Kaydın güncel oturumla eşleşmesi ve zorunlu onaylar denetlenir.
Uygulama 20 kayıttan sonra yeni sayfa ister. Platform, cihaz beyanıdır.
IP adresi, oturum kimliği ve ham tarayıcı bilgisi istemciye verilmez.

Yayım öncesinde iki test cihazıyla giriş yap. Diğer oturumlardan çıkış
sonrasında sadece mevcut oturumun listelendiğini ve diğer cihazın oturumu
yenileyemediğini doğrula. Auth bu işlemde mevcut erişim belirteçlerini
hemen geçersiz kılmaz. Hedef projedeki erişim süresini ayrıca kontrol et.
Liste kaydı iptal edilmiş bir oturumdan okunamaz.

## 3d. İki adımlı doğrulama

Yayım sırası önemlidir. Önce hedef projenin bir test kopyasında geçişi
doğrula. İkinci kodu desteklemeyen eski sürümler, etkinleştirilmiş bir
hesaba giriş yapamayacağı için uygulama güncellemesini planla.

1. [Oturum göçünün](../supabase/migrations/20261230131500_list_own_sessions.sql)
   ardından [ikinci faktör göçünü](../supabase/migrations/20261230132500_second_factor.sql)
   uygula. Göç profil ve onay tablolarının erişim kurallarını, onay işlemlerini,
   hesap silmeyi, oturum listelemeyi ve telefon değişikliğini korur.
2. Güncel `phone-change` işlevini ve ikinci adımı destekleyen uygulamayı
   yayıma hazırla. Yönetici anahtarını telefona ekleme.
3. Supabase Authentication ayarlarında TOTP kaydı ve doğrulamayı birlikte aç.
   Kullanıcı başına en az iki doğrulayıcıya izin ver. Yeni kayıtları kapatman
   gerekirse mevcut hesapların doğrulamasını açık tut.
4. İki bağımsız doğrulama uygulamasıyla kayıt yap. Ana cihaza erişmeden
   yedekle giriş, kayıp cihazı kaldırma, son cihazı kaldırma uyarısı,
   yeni giriş, uygulamayı yeniden açma ve şifre sıfırlamayı sına.

İkinci adım için Supabase Auth faktörleri esas alınır. Doğrulanmış faktör
varsa hem imzalı erişim belirtecinin hem de güncel oturumun `aal2` düzeyinde
olması gerekir. Etkin oturumu olmayan hesaplar ve henüz ikinci adımı
geçmemiş kullanıcılar korumalı uygulama verilerini okuyamaz. Profil ve onay
tabloları için yeni kısıtlayıcı kurallar mevcut sahiplik denetimlerine eklenir.

Yedek için ikinci bir cihazda ayrı bir kurulum gerekir. Birincinin karekodunu
kopyalamak bağımsız bir yedek oluşturmaz. İki doğrulayıcısına da erişemeyen
kullanıcıya yalnızca e-posta veya şifre ile ikinci adımı geçme imkânı verilmez.

Yerel denetim için `bash tools/cloud/start-local.sh` çalıştır. Önceden açık
olan yerel Auth hizmeti TOTP ayarını almamışsa yalnızca `/workspace/cm-local`
içinde `supabase stop` ile hizmeti durdurup aynı betikle tekrar başlat.
Test ortamında `pyotp==2.9.0` kurulu olmalı. Boş yerel yığında,
`/workspace/cm-local` içinden `python3 ../citymate/tools/cloud/check_second_factor.py`
çalıştır. Betik iki bağımsız doğrulayıcıyı kaydeder, yanlış kodu, veri erişim
sınırlarını, yedek cihazla girişi ve kaldırmayı sınar. Karekod veya kodları
günlüklere ekleme.

## 3e. Konum tercihleri

[Konum tercihi göçü](../supabase/migrations/20261230134800_location_preference.sql)
önceki oturum ve iki adımlı doğrulama göçlerinden sonra uygulanır. Üretim
için ayrıca onay gerekir. Özel şemayı API’ye açma.

`get_map_location_enabled()` kayıt yokken kapalı döner.
`set_map_location_enabled(p_enabled boolean)` çağıranın tek tercihini yazar.
İki işlev de çağıranın yetkisiyle çalışır. RLS etkin oturum, güncel belge
kabulü, varsa ikinci adım ve kullanıcı kimliğini zorunlu tutar. Hesap silinince
kayıt da silinir. Bu tabloda yalnızca hesap kimliği ve açık/kapalı bilgisi var.

Yerel testlerde `tools/cloud/check_local.py` ile hesap ayrımını, kalıcılığı ve
silinmeyi, `tools/cloud/check_second_factor.py` ile ikinci adım kontrollerini
doğrula. Yayımda eski istemciye dönmek gerekirse göç veriyi koruyarak kalabilir.

## 3f. Engellenenler

[Göç](../supabase/migrations/20261230142300_publications_and_blocks.sql)
önceki oturum ve ikinci adım denetimlerini kullanır. Uygulama sürümünden
önce onaylı hedefe uygulanmalı. Bu aşamada yalnız yerel yığında çalıştırıldı.
`citymate_private` şemasını API’ye açma. `places`, `place_reviews` ve
`account_blocks` tablolarında RLS açık ve doğrudan istemci erişimi kapalıdır.

| İşlev | Erişim |
| --- | --- |
| `list_city_places`, `list_place_reviews` | Misafirler yayındaki içerikleri görür. Oturum açan hesap için engeller sunucuda uygulanır. Sıralama sabit, sayfa boyutu 20 kayıt. |
| `list_own_blocks`, `remove_own_block` | Yalnızca çağıranın engellerine erişir. Yayından çekilmiş adlar gösterilmez. |
| `block_place`, `block_review_author` | Sunucu işletmeyi veya yorumun yazarını çağırana görünür kayıttan belirler. Kullanıcı kendi yorumunu engelleyemez. |

İlk gerçek yayından önce Mersin’deki hastanenin kaynağını, koordinatını,
il sınırı içinde olduğunu ve lisansını kontrol et. `source_reference`,
`source_updated_at`, `verified_at`, `coordinates_verified_at`,
`publication_rights`, `published_at` ve `valid_until` alanlarını belgeye
dayanarak doldur. Göç işletme veya yorum eklemez. Yayımlanmış kayıt
yokken haritada kategori gösterilmez. Gerçek içerik için yayın ve veri
kaynağı onayı ayrıca gerekir.

İkinci adım testindeki gibi `pyotp==2.9.0` kurulu olmalı. Boş ve harici
projeye bağlanmamış yerel yığında `/workspace/cm-local` dizininden
`python3 ../citymate/tools/cloud/check_blocks.py` çalıştır.
[Denetim](../tools/cloud/check_blocks.py) geçici hesapları ve içerikleri
işlem sonunda kaldırır. Uygulamayı önceki sürüme döndürürken mevcut
engelleri silme. [Ekranlar](kanit/2026-12-30/engellenenler/README.md).

## 3g. Verilerimi indir

[Hesap verileri göçü](../supabase/migrations/20261230144600_account_export.sql)
Engellenenler göçünden sonra uygulanır. Yalnız yerel yığında denendi.
Canlı uygulamadan önce hedef projede ayrıca onaylı kurulum gerekir.

`export_own_data(p_offset integer)` yalnızca `authenticated` rolüne açıktır.
Hesap sahibi `auth.uid()` ile belirlenir. Dışarıya açık işlev çağıranın
yetkisiyle çalışır. Özel şemadaki işlev her sayfada etkin oturumu,
güncel kayıt onaylarını ve gerekiyorsa ikinci doğrulamayı denetler.
Şemayı istemci erişimine açma. İstemciden kullanıcı kimliği alınmaz.

- İlk sayfa profil, doğrulanmış iletişim, sağlayıcı adları ve hesap ayarlarını içerir. Onaylar, oturumlar, yorumlar, engeller ve 3l ile eklenen sorun bildirimleri ayrı dizilerde, her biri en fazla 20 satır olarak gelir. Başlangıç sıfırdır. Sonraki sayfalar 20’şer ilerler.
- Flutter her sayfada sahibi, toplamları ve satır sayısını doğrular. Toplam değişirse kısmi dosya yazılmaz. Her sorgu kendi PostgreSQL anlık görüntüsünü okur. Sayfalar arasında toplamı değiştirmeyen eşzamanlı güncellemeler saptanamayabilir.
- Sistem dosya yazmaya hazır olduğunda Flutter açık ekranı, uygulama kilidini ve oturumu yeniden kontrol eder. İzin verilen alanlar tek kullanımlık istekle yazıcıya teslim edilir. Teslimden sonra işletim sistemindeki yazım geri alınamaz.
- [Yerel test](../tools/cloud/check_account_export.py) için `pyotp==2.9.0` kurulu, projeye bağlanmamış boş yığında `/workspace/cm-local` içinden `python3 ../citymate/tools/cloud/check_account_export.py` çalıştır. Betik geçici kullanıcıları ve test içeriğini temizler.
- Yayım öncesi Android’de belge oluşturmayı, iOS’ta klasör seçimini, yazma hatasını, iptali, uygulama kilidini, yavaş sağlayıcıyı ve yeni oturumu gerçek cihazda doğrula. Geri dönüşte önceki uygulama sürümünü kullan. Yeni tablo veya arşiv yok.

[Dosya biçimi ve ekranlar](kanit/2026-12-30/verilerimi-indir/README.md)

## 3h. Bildirim türleri

[Göç](../supabase/migrations/20261230150600_notification_preferences.sql)
önceki kayıt onayı ve oturum denetimlerine dayanır. Hesap tercihlerini ve
güncel JSON dışa aktarımını kullanmadan önce onaylı hedefe uygulanmalı.
**Test bildirimi gönder** bu göçe veya oturum açmaya bağlı değildir.

- `get_notification_preferences()` oturum sahibinin geçerli tercihlerini, doğrulanmış e-posta ve telefon uygunluğunu, Premium durumunu döndürür. Adres, telefon numarası veya cihaz anahtarı döndürmez.
- `set_notification_preference(p_topic, p_channel, p_enabled)` bir anahtarı yazar. Randevu, işletme, yorum ve nöbetçi eczane için anlık bildirim varsayılanı açık, diğer kanallar kapalıdır. Fiyat ve menü takibinde bütün kanallar kapalı başlar.
- `notification_delivery_allowed(p_topic, p_channel)` çağıran hesabın sunucudaki izin kararını tekrar hesaplar. Sessiz saatler bir sonraki göçle bu karara eklenir. Fiziksel cihaz izni, mağaza doğrulaması ve uzaktan iletim ayrı işlemlerdir. Bu işlev tek başına mesaj göndermez.
- Hesap kapsamı `auth.uid()` ile belirlenir. Özel şemadaki iki tabloda RLS açıktır. Hak tablosunu istemciye açma. Gerçek Premium hakkının mağazadan doğrulanması abonelik aşamasında ele alınacak.
- Yerel yığın boş ve harici projeye bağlanmamışken `pyotp==2.9.0` kurulu ortamda `/workspace/cm-local` içinden `python3 ../citymate/tools/cloud/check_notification_preferences.py` çalıştır. [Test](../tools/cloud/check_notification_preferences.py) gerçek SMS, e-posta veya uzaktan bildirim göndermez.

Geri dönüşte önceki istemci çalışabilir. Mevcut tercihleri silme. Canlı
göç ve gönderim sağlayıcısı yapılandırması bu geliştirmeye dahil değildir.

## 3i. Sessiz saatler

[Sessiz saatler göçünü](../supabase/migrations/20261230161300_quiet_hours.sql)
3h sonrasında yalnızca onaylanmış hedefe uygula. Önceki istemci ek alanı
yok sayabilir. Eski sunucuda saat ayarı kullanılamaz. Kanal seçimleri ve
cihaz testi çalışmaya devam eder.

- `get_notification_preferences()` ve iki yazma işlemi yanıtta `quiet_hours` döndürür. Kayıt yoksa ayar kapalıdır. Öneri 22:00–08:00 ve `Europe/Istanbul` olur.
- `set_quiet_hours(p_enabled, p_start_minute, p_end_minute, p_time_zone)` oturum sahibinin seçimini yazar. Dakikalar 0–1439 arasında ve birbirinden farklı olmalıdır. Saat dilimi sunucu kataloğundaki bölge adlarından biri veya `UTC` olabilir. Özel tablonun satır güvenliği açıktır. İstemci tabloya doğrudan yazamaz.
- `notification_delivery_allowed(p_topic, p_channel)` tür ve kanal uygunluğunu doğrular. Sessiz saatler açıksa sunucu zamanını seçilen saat dilimine çevirir. Başlangıçtan itibaren gönderime izin vermez. Bitiş dakikasında normal tercihler geçerlidir. Bu karar kuyruk oluşturmaz. Pazarlama rızası ve elle başlatılan yerel test değişmez.
- Boş ve uzak projeye bağlı olmayan yerel yığında 3h ile aynı ortamdan `python3 ../citymate/tools/cloud/check_quiet_hours.py` çalıştır. [Test](../tools/cloud/check_quiet_hours.py) iki hesapla erişimi, geçersiz ayarları, yeniden girişi, hesap silmeyi ve yaz saati geçişlerini kontrol eder.

Geri dönüşte hesap kayıtlarını koru. Önceki uygulamaya dönmek sunucudaki
sessiz saat kararını kapatmaz.

## 3j. Premium erişimi

[Göç](../supabase/migrations/20261230165231_premium_status.sql) önceki
göçlerden sonra onaylı hedefe uygulanır. Ödeme almaz ve hak tanımlamaz.
Uygulanmamış bir sunucuda Premium kartı doğrulama hatası gösterir.

- `get_premium_status()` parametre almaz. Kayıt kabulü, geçerli oturum ve gerekiyorsa ikinci faktör aranır. Özel şemadaki hak tablosunun RLS koruması ve doğrudan erişim kısıtları değişmez.
- `status` alanı kayıt yoksa `free`, başlangıç öncesinde `scheduled`, başlangıç dahil bitiş hariç aralıkta `active`, bitişten itibaren `expired` olur. `revoked_at` doluysa diğer koşullardan önce `revoked` döner. Zamanlar UTC olarak gelir.
- `export_own_data(0)` ilk sayfada `premium_status` ve `notification_preferences` değerlerini aynı sunucu anına göre döndürür. `premium_status` içinde durum, kontrol, başlangıç, bitiş ve geri alınma zamanları bulunur. Makbuz veya ödeme aracı yoktur.
- 3h ile aynı yalıtılmış ortamda [Premium testi](../tools/cloud/check_premium_status.py) için `python3 ../citymate/tools/cloud/check_premium_status.py`, [dışa aktarım testi](../tools/cloud/check_account_export.py) için `python3 ../citymate/tools/cloud/check_account_export.py` çalıştır. Her test boş yerel yığın gerektirir. Sadece geçici hesaplara test verisi yazılır.

Önceki uygulamaya dönmek sunucu haklarını değiştirmez. Mağaza ürünleri,
satın alma kanıtını doğrulayan sunucu ve test mağazası işlemleri ayrıca gerekir.

## 3k. Satın alımları geri yükleme

[Göç](../supabase/migrations/20261230171513_premium_restore.sql) 3j
sonrasında uygulanır. [Edge işlevi](../supabase/functions/restore-purchases/index.ts)
`restore-purchases` adıyla ve kullanıcı JWT denetimi açık olarak çalışır.
Bu kayıt üretime dağıtım yetkisi vermez.

### Mağazaya bağlama

- Uygulama kimliği Android ve iOS için `com.citymate.citymate`. Mağaza panelindeki gerçek kimlikleri derleme yapılandırmasıyla karşılaştır. Sunucu istemciden uygulama kimliği, fiyat veya yetki kabul etmez.
- Test ve üretim için ayrı Supabase projeleri kullan. `CITYMATE_STORE_ENV` test projesinde `sandbox`, üretimde `production` olmalı. Test hakları üretim hesaplarına yazılmamalı. Varsayılan olarak her iki mağaza da kapalı.
- Mağaza başına virgülle ayrılmış doğrulanmış Premium abonelik ürünlerini `CITYMATE_GOOGLE_PRODUCTS` ve `CITYMATE_APPLE_PRODUCTS` ile tanımla. Tek seferde en fazla beş ürün desteklenir. Tanıtım ekranı metinlerinden ürün kimliği türetme.
- Google Play Developer API için yalnız ilgili uygulamanın abonelik bilgilerini okumaya yetkili hizmet hesabını bağla. `CITYMATE_GOOGLE_SERVICE_ACCOUNT` sunucudaki JSON gizlisidir. [Abonelik durumları](https://developers.google.com/android-publisher/api-ref/rest/v3/purchases.subscriptionsv2/get) paket adına ve ürün listesine göre değerlendirilir.
- [App Store Server API](https://developer.apple.com/documentation/appstoreserverapi/get-all-subscription-statuses) için `CITYMATE_APPLE_SIGNING_KEY` (PEM), `CITYMATE_APPLE_ISSUER_ID`, `CITYMATE_APPLE_KEY_ID` ve sayısal `CITYMATE_APPLE_APP_ID` gerekir. `CITYMATE_APPLE_ROOTS_BASE64` yalnız [Apple kök sertifikalarının](https://www.apple.com/certificateauthority/) DER içeriklerinin Base64 listesidir. Değerler virgülle ayrılır. Sertifika doğrulaması ve çevrimiçi kontroller açık kalır.
- Kimlik bilgileri yalnız sunucu gizli değerlerinde tutulur. Depoya, mobil derlemeye, destek görüşmesine veya günlüğe yazma. Supabase'in sağladığı `SUPABASE_URL`, `SUPABASE_ANON_KEY` ve `SUPABASE_SERVICE_ROLE_KEY` işlevde kullanılır.

### Satın alım ve hesap bağı

İleride ilk satın alma eklenirken kimliği doğrulanmış kullanıcının
`begin_premium_restore()` sonucundaki kalıcı `account_token` UUID değeri
Google Play'de `obfuscatedAccountId`, Apple'da `appAccountToken` olarak
mağazaya iletilmeli. Google satın alımının ilk onayı satış akışının görevidir.
Bu bilgi olmadan eski bir satın alımın hangi CityMate hesabına ait olduğu
varsayılmaz. Bu sürümde yeni satın alma akışı yoktur.

- İstemci mağaza adını göndererek kullanılabilirliği denetler. Kullanıcının komutuyla alınan mağaza kanıtları yalnız doğrulama isteğinde iletilir. Sunucu oturumu ve kayıt kabulünü kontrol eder.
- Doğrulamaya başlarken hesap başına on saniyede bir yeni girişim açılır. Yalnız son girişim on dakika içinde ve başlatan oturum geçerliyken sonuçlanabilir. Süresi geçen istek tekrar sınanır.
- Apple için imzalanmış bireysel otomatik yenilenen abonelik, Google için onaylanmış abonelik değerlendirilir. Google plan değişimlerinde önceki hesap bağı da kontrol edilir. Bağlantılı kayıt eksikse veya beş kayıt sınırı aşılırsa erişim verilmez.
- Yalnız hizmet rolü `apply_premium_restore` çağırabilir. Aynı hesap ve işlem için yinelenen yanıt ek hak oluşturmaz. Aynı hesap için doğrulanmış dönemler, iadeler ve değiştirilen işlem referansları birlikte işlenir. Bağımsız haklar ayrı tutulur. Bildirimler ve Premium kartı aynı geçerli dönemi kullanır.
- Mağaza sorgusu boşsa mevcut erişim buna dayanarak iptal edilmez. Uygulama kapalıyken yenileme, iade veya iptalleri sürekli işlemek için Google RTDN ve App Store Server Notifications ile sunucu uzlaştırması ayrıca gereklidir.

### Kontrol ve geri dönüş

1. 3h'deki boş yerel ortamda sırayla `python3 ../citymate/tools/cloud/check_store_restore.py` ve `python3 ../citymate/tools/cloud/check_restore_edge.py` çalıştır. İkinci deneme Node 24 ile yerel Supabase ve benzetilmiş mağaza yanıtlarını kullanır.
2. Depo kökünde `node --test tools/cloud/check_restore_receipts.mjs` çalıştır. İşlev dizininde Deno ile `deno check --lock=deno.lock --frozen index.ts` ve `deno lint` çalıştır.
3. Test mağazalarında uygulamayı silip yeniden kurma, başka cihaz, iptal, iade, süre sonu, yanlış CityMate hesabı ve yinelemeyi doğrula. İkinci ödeme ekranı açılmamalı. Üretimde bu adımlar doğrulanana kadar mağaza erişimini açma.
4. Geri dönüşte mağaza ortam seçimini kapat ve önceki istemciyi kullan. Mevcut hakları ve işlem kayıtlarını silme.

## 3l. Sorun bildirimleri

[Destek göçü](../supabase/migrations/20261230214600_support_reports.sql)
3k sonrasında uygulanır. [Flutter akışı ve görüntüler](kanit/2026-12-30/sorun-bildir/README.md)
ile [ayarların saklandığı yerler](ayar-verileri.md#sorun-bildirimleri) ayrı kayıtlarda.
Yerel doğrulama canlı dağıtım yapmaz. Uygulama, göçü bulunmayan bir
sunucudan onay alamazsa kullanıcıya başarı göstermez.

### Gönderim ve erişim

- `submit_issue_report(p_request_id, p_topic, p_description, p_expected_user_id)`
  misafir ve üyeye açık tek yazma işlemi. Oturumu sunucu belirler. İstemcinin
  beklediği hesap yalnızca karşılaştırma içindir. Misafirde değer boş
  (`null`) olmalıdır. Üyede güncel belge onayı, geçerli oturum ve
  gerektiğinde ikinci doğrulama aranır.
- Konu `map`, `account`, `notifications`, `payment` veya `other` olur.
  Satır sonları birleştirilir, baş ve sondaki boşluk ve görünmez dolgu
  temizlenir. Açıklama 10–2.000 Unicode kod noktası içermelidir.
- Aynı istek anahtarı ve aynı içerik tekrarlandığında aynı kayıt numarası
  döner. Anahtarın sahibi, konusu veya açıklaması uyuşmazsa `23505` döner.
  İstemci yeni bir gönderim için yeni UUID v4 üretir. Eşzamanlı kayıtlar
  veritabanı işlemi boyunca aynı hesapta sırayla değerlendirilir.
- Son bir saat içinde üye başına 10, **tüm misafirler için ortak** 120 yeni
  kayıt sınırı vardır. Bu sayılar ilk teknik ayarlardır. Cihaz parmak izi
  veya IP kaydı tutulmadan ortak bir üst sınır kondu. Kota dolarsa
  `PT429` döner. Mevcut kaydın tekrarı kotayı tüketmez. Uygulama destek
  e-posta adresini gösterir. Hatalı metin `22023`, yetki sorunu `42501` döner.
- `citymate_private.support_tickets` içinde RLS açıktır. Doğrudan tablo
  yetkisi verilmez. Kayıt numarası verileri okumaya veya değiştirmeye
  izin vermez. Durumlar `open`, `in_progress`, `resolved`, `closed`.
  Yetkili veritabanı yöneticisi kayıt numarasıyla ilgili satırı bulabilir.
  Açıklama ve numaraları uygulama günlüklerine kopyalama. Yönetim
  panelinden yanıtlama ve e-posta gönderimi ayrı işlerdir.
- `export_own_data` aynı hesap için `totals.reports` ve en çok 20 satırlık
  `reports` dizisi döndürür. Üye silindiğinde bağlı kayıtları da silinir.

### Yerel doğrulama ve yayım

Tüm göçlerin açık olduğu boş ve uzak projeye bağlanmamış yerel Supabase
ortamında, 3h ile aynı Python ortamını kullan. `/workspace/cm-local` içinde
sırayla çalıştır.

```sh
python3 ../citymate/tools/cloud/check_support_reports.py
python3 ../citymate/tools/cloud/check_account_export.py
```

[Gönderim testi](../tools/cloud/check_support_reports.py) geçici kullanıcı,
misafir, oturum, MFA, eşzamanlı tekrar, kotalar, dışa aktarma ve silmeyi
denetler. [Dışa aktarma testi](../tools/cloud/check_account_export.py)
eski alanlarla yeni alanların birlikte çalıştığını kontrol eder.

**Üretim öncesi** — Misafir bildirimi bir hesap silme işlemine bağlı
olmadığından saklama süresi, süre sonunda silme ve yedeklerdeki işlem
ürün ve hukuk onayıyla belirlenip uygulanmalıdır. Bu göç zamanlanmış silme
kurmaz. Gizlilik ve KVKK metinlerinde amaç, içerik, erişim ve saklama
bilgilerini yeni sürümle yayımla. Eski onay kayıtlarının metnini değiştirme.
Bildirimleri takip edecek yetkili ekibi ve ortak kotayı doğrula.

**Geri dönüş** — Önceki mobil istemci yeni diziyi yok sayabilir. Yeni
yazmayı durdurmak gerekirse iki gönderim işlevinin çalıştırma yetkisini
birlikte geri al. Dışa aktarma ve mevcut kayıtları koru.

## 4. Kontrol listesi

Emülatörde uçtan uca doğrulananlar (16.08.2026):

- [x] E-posta ile kayıt → doğrudan ana ekran, kod ekranı yok
- [x] Çıkış → aynı bilgilerle tekrar giriş
- [x] Profil ve rıza satırları sunucuda oluşuyor (belge sürümüyle)
- [x] Kampanya anahtarı deftere yeni satır yazıyor, silmiyor
- [x] Google butonu → tarayıcı → hesap seçimi → uygulamaya dönüş, oturum
      açık. Aynı adrese sahip mevcut hesaba **bağlandı**, ikinci hesap
      açmadı (`providers: [email, google]`)

Panelde SMTP/SMS yapıldıktan sonra kalanlar:

- [ ] Gelen postanın **gönderen adı CityMate**
- [ ] Postada **6 haneli kod** var, girilince ana ekrana düşüyor
- [ ] Telefon numarasına SMS geliyor, kod girilince ana ekrana düşüyor

Hiçbiri uygulama kodunda değişiklik gerektirmez.

---

## 5. Hedef projede doğrulanacak akışlar

| Akış | İstemci | Sunucu | Sonuç |
|---|---|---|---|
| E-posta ile kayıt | ✅ | ⏳ doğrulama | Kayıt, e-posta onayı, belge onayları |
| E-posta kodu doğrulama | ✅ | ⏳ şablon | Confirm email ve 6 haneli kod |
| E-posta ile giriş | ✅ | ✅ | **Çalışıyor** |
| Şifremi unuttum → kod → yeni şifre | ✅ | ⏳ şablon | Reset Password şablonuna `{{ .Token }}` eklenince |
| Tüm cihazlardan çıkış | ✅ | ✅ | **Çalışıyor** |
| Hesabı silme | ✅ | ✅ | **Çalışıyor** — profil ve rıza defteri birlikte siliniyor |
| Hesabım → Şifre değiştir | ✅ | ⏳ mevcut şifre zorunluluğu | Hatalı şifreyle değişiklik reddedilmeli |
| Hesabım → Oturum açık cihazlar | ✅ | ⏳ [göç](#3c-oturum-açık-cihazlar) | İki ayrı cihaz ve diğer oturumlardan çıkış |
| İki adımlı doğrulama | ✅ | ⏳ [göç, Auth ve işlev](#3d-iki-adımlı-doğrulama) | Ana ve yedek doğrulayıcı, yeni giriş ve kurtarma |
| Konum tercihleri | ✅ | ⏳ [göç](#3e-konum-tercihleri) | Aynı hesapla iki telefonda tercih, ayrı izin ve MapLibre noktası |
| Hesabım → Telefon | ✅ | ⏳ [işlev ve sağlayıcı](../supabase/README.md#telefon-ekleme-ve-değiştirme) | İlk eklemede bir, değişiklikte iki SMS |
| Telefon + SMS kodu | ✅ | ❌ sağlayıcı | Sağlayıcı bağlanınca |
| Google | ✅ | ✅ | **Çalışıyor** — aynı e-postalı hesaba bağlanıyor |
| Apple | ✅ | ⏳ yapılandırma | Tarayıcıdan giriş için Apple Developer ve Supabase ayarları gerekir |
| Bağlı hesaplar | ✅ | ⏳ elle bağlama | Google ve Apple için ayrı dönüş adresini ve bağlantı kaldırmayı kontrol edin |
