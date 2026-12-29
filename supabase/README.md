# Supabase Backend

Kimlik doğrulama, profil ve onay kayıtları için veritabanı değişiklikleri
`migrations/` altında tarih sırasıyla uygulanır.

## E-posta değişikliği

Ayarlar iki posta kutusuna ayrı kod gönderir. Yetkiyi Supabase Auth denetler.
Bu güvence için **Secure email change** açık olmalı. Kapatılırsa sunucu
yalnızca yeni adresin onayını kabul edebilir. İstemci bunu telafi edemez.

Yayımdan önce her hedef projede aşağıdakileri doğrulayın. SQL göçleri bu
Auth ayarlarını ve posta şablonlarını dağıtmaz.

1. E-posta onayını ve **Secure email change** seçeneğini etkinleştirin.
   Yerel karşılıkları `auth.email.enable_confirmations` ve
   `auth.email.double_confirm_changes` değerleridir. Kod uzunluğu 6 hane
   olmalı. Süreyi, yeniden gönderim ve doğrulama deneme sınırlarını kontrol edin.
2. Auth → Email Templates → **Change email address** içeriğine
   [Türkçe şablonu](templates/email_change.html) uygulayın. Konu olarak
   “CityMate e-posta değişiklik kodunuz” kullanın. Gövde `{{ .Token }}`
   ve hedef adresi gösterir. Bağlantı eklemeyin. Kayıt ve kurtarma şablonları
   ayrı kalır. Kodları veya posta içeriklerini günlüğe yazmayın.
3. İki kontrollü posta kutusunda ayrı kodlar alın. Tek kodla eski adresle
   giriş sürmeli. İkinci koddan sonra yalnızca yeni adresle giriş yapılabilmeli.
   Yanlış kutu, kullanılmış kod, süre aşımı ve yeniden gönderimi sınayın.
   Özellikle mevcut adrese erişmeden değişikliğin tamamlanamadığını kontrol edin.

Yerelde `bash tools/cloud/start-local.sh` şablonu yalnızca yalıtılmış
`cm-local` projesine kopyalar ve Mailpit üzerinden gerçek kodlarla iki
sırayı da sınar. Çalışan eski bir yerel Auth örneği varsa yeni şablonu
okuması için yerel yığını yeniden başlatın. Bu deneme gerçek posta teslimini
veya canlı projenin yapılandırmasını doğrulamaz.

## Telefon ekleme ve değiştirme

[SQL göçü](migrations/20261229182300_verify_phone_changes.sql) ile
[phone-change](functions/phone-change/index.ts) birlikte kullanılır. İşlev
Auth ile kullanıcıyı doğrular. Yalnız sunucuya açık RPC, canlı oturumu ve
kayıt onaylarını denetler. Telefonlar Türkiye cep numarası olarak E.164
biçimindedir. İlk kayıt tek onay ister. Değişiklikte önce mevcut numara
doğrulanır, ardından yeni numaraya SMS gider. Her adımın ayrı bir istek
kimliği vardır. İstemci hedef numarayı onay sırasında değiştiremez.

Sağlayıcı kodu saklar. Özel şemada işlem süresi 10 dakika, adım başına
deneme sayısı 5, SMS bekleme süresi kullanıcı ve hedef başına 60 saniyedir.
Eski numara doğrulanınca yeni hedefe beklemeden geçilir. Son onay yalnız
eşleşen numara için 20 saniyelik tek kullanımlık Auth güncelleme izni verir.
Tetikleyici, işlemle birlikte bu izni tüketir. Doğrudan Auth telefon
değişikliği de bu kurala tabidir. Süresi geçen kayıtlar yeni isteklerde
partilerle temizlenir. Hesap silindiğinde ilişkili kayıtlar silinir.

Yayımdan önce ayrı bir Twilio Verify servisi, 6 haneli SMS, Türkiye gönderim
izni ve maliyet sınırları gerekir. İşlevin sunucu ortamında
`TWILIO_ACCOUNT_SID`, `TWILIO_AUTH_TOKEN`, `CITYMATE_PHONE_VERIFY_SID`
ile Supabase'in `SUPABASE_URL` ve `SUPABASE_SERVICE_ROLE_KEY` değerleri
kullanılır. Gizli değerleri mobil uygulamaya, günlüklere veya Git'e koymayın.
SMS sağlayıcısı ve işlev yapılandırılmadan gönderim kullanılamaz. SMS ile
girişin Auth yapılandırması ayrıdır. Kontrollü bir ortamda telefonla
giriş, değişiklik, mevcut cihazların oturumları ve silme adımlarını sınayın.

Yerel denetim için önce `bash tools/cloud/start-local.sh` çalıştırın.
Ardından `/workspace/cm-local` dizininde Node 24 ile
`python3 ../citymate/tools/cloud/check_phone.py` çalıştırın. Auth, SQL ve
işlevin istek işleyicisi gerçek yerel bileşenlerdir. Test, SMS sağlayıcısını
bellekte taklit eder ve yalnızca döngü adresine bağlanır.

## Şu an ne var

Temel şema `migrations/20260816171932_auth_foundation.sql` ile başlar.
Aşağıdaki özet tüm sürümler uygulandıktan sonraki davranışı açıklar.

| Nesne | Ne yapıyor |
|---|---|
| `public.profiles` | Her `auth.users` satırına bir profil. Ad, özel profil fotoğrafı ve hesap türü (`user` / `business`) burada tutulur. Profil, kullanıcının kimliğini paylaşır. |
| `public.user_consents` | **Eklemeli (append-only) rıza defteri.** Onay geri çekmek satırı silmez, `granted = false` olan yeni satır yazar. Güncel karar, kullanıcı ve tür için sunucunun en büyük `id` değerini verdiği satırdır. |
| `handle_new_user()` + `on_auth_user_created` | Hesap oluşturulduğunda profil açar ve pazarlamayı kapalı kaydeder. Kullanıcı metaverisi üzerinden hiçbir izin vermez. |
| `set_updated_at()` | `profiles.updated_at` tetikleyicisi. |
| RLS politikaları | Her iki tabloda `enable` + `force`. Kullanıcı yalnızca kendi kayıtlarını görür. Doğrudan ekleme pazarlama tercihiyle sınırlıdır. Profil değişikliği ve pazarlamayı açma için güncel belge kabulü gerekir. |
| Sütun yetkileri | `profiles` üzerinde yalnızca `display_name` ve `avatar_rgb` güncellenebilir. Kullanıcı kendi `account_type` değerini `business` yapamaz. `user_consents` için `UPDATE` ve `DELETE` yetkisi verilmez. |

Kayıtta zorunlu belgeler `terms`, `privacy` ve `kvkk_notice` olarak tutulur.
Uygulamada kullanıcının değiştirebildiği tek isteğe bağlı tercih `marketing`.
Şemada tanımlı `analytics` ve `location_personalisation` için henüz bir
izin ekranı veya doğrudan yazma yetkisi yok.

Pazarlama izni kayıt formunda sorulmaz. Ayarlar ekranındaki anahtardan
verilir ve geri alınır. Bekleyen hesaplarda belge ekranının “Hesap seçenekleri”
bölümü de geri çekmeye izin verir. Her karar deftere yeni satır olarak
yazılır (bkz. `app/lib/features/auth/presentation/widgets/marketing_consent_row.dart`).

`migrations/20260817104029_account_deletion.sql`

| Nesne | Ne yapıyor |
|---|---|
| `delete_own_account()` | Kullanıcının kendi hesabını silmesi. `security definer`, ama **parametre almaz**: silinecek kimliği `auth.uid()` ile kendi JWT'sinden okur, dolayısıyla adı verilebilecek bir kurban yoktur. `anon` ve `public` çağıramaz. Profil ve rıza defteri `on delete cascade` ile birlikte gider. |

İstemci bunu neden yapamıyor: `auth.users` üzerinde `service_role` altındaki
hiçbir role yetki yok, servis anahtarını istemciye gömmek de §1.8'in tam
olarak yasakladığı şey.

`migrations/20260817195025_email_lookup.sql`

| Nesne | Ne yapıyor |
|---|---|
| `email_registered(text)` | Bir adrese kayıtlı hesap var mı — yalnızca `true`/`false`. `anon` çağırabilir, çünkü sorunun sorulduğu an henüz oturum yoktur. |

⚠️ **Bu bilinçli bir istisna.** §1.11 kimlik formlarının bir adresin
kayıtlı olup olmadığını ele vermemesini ister; giriş ekranı hâlâ buna
uyuyor (yanlış şifre ile olmayan hesap ayırt edilemez). Ürün sahibinin
kararıyla **yalnızca şifre sıfırlama ekranı** bu kuralın dışında bırakıldı:
adresini yanlış yazan kişi aksi hâlde hiç gönderilmemiş bir postayı
bekliyordu.

Karşılığında kabul edilen risk: bu uç nokta, "şu adres CityMate kullanıyor
mu" sorusunu herkese cevaplar. Etki alanını daraltan iki şey var —
yalnızca `boolean` döner (ad, kimlik, tarih yok) ve yalnızca sıfırlama
ekranı çağırır. Toplu taramaya karşı duran şey Supabase API ağ geçidinin
hız sınırı; yetersiz kalırsa doğru çözüm fonksiyonu yumuşatmak değil,
kaldırmaktır.

### Pazarlama tercihi ve kayıt sırası

[`20261216130128_restrict_consent_writes.sql`](migrations/20261216130128_restrict_consent_writes.sql)
istemcinin yazabileceği alanları ve karar türünü sınırlar.

- Oturum açmış kullanıcı yalnızca kendi `marketing` kararını ekleyebilir. İstek
  `user_id`, `consent_type`, `granted` ve boş olmayan `document_version` içerir.
  Kayıt tetikleyicisinin yetkileri korunur. Diğer isteğe bağlı türler için
  istemciden yazma izni verilmeden önce ilgili onay akışı ayrıca doğrulanmalı.
- `recorded_at` için PostgreSQL’in `now()` varsayılanı kullanılır. `id` değerini
  sunucu üretir. İstemci bu iki değeri veremez ve numara dizisini değiştiremez.
- Uygulama kullanıcı ve türle filtreler, `ORDER BY id DESC LIMIT 1` ile okur.
  Ölçüt, sunucunun numara verme sırasıdır. Eşzamanlı işlemler farklı sırada
  tamamlanabilir. Aynı zaman damgası ve eskiden girilmiş ileri tarihler bu
  sıralamayı etkilemez. Önceki kayıtlar değiştirilmez.
- Eski uygulamalar için tarih indeksi korunur. Tarihe göre okuyan eski
  sürümler geçmişte ileri tarih atılmış bir kararı hâlâ güncel sayabilir.
  Düzeltmenin tamamı için hem migration hem güncel uygulama gerekir.

### Kayıt için zorunlu belgeler

[`20261216182912_require_explicit_registration_consent.sql`](migrations/20261216182912_require_explicit_registration_consent.sql)
ile e-posta, telefon ve Google için aynı kural geçerlidir. Oturum açıldıktan
sonra uygulama gösterdiği belgelerin sürümünü sunucuya iletir.

| Yöntem | Davranış |
|---|---|
| `registration_consent_status(p_version)` | Güncel sürümde üç açık kayıt varsa `accepted`, eksikse `required`, sürüm uyuşmuyorsa `outdated` döner. |
| `accept_registration_consents(p_version, p_accepted, p_expected_user_id)` | Yalnızca açık `true` kararı ve oturumla eşleşen kimlik kabul edilir. Eski sürümde yazmadan `outdated` döner. Başarıda üç kaydı tek işlemde tamamlar ve `accepted` döner. |

İki yöntemi de yalnız oturum açmış kullanıcı çağırabilir. Sunucu kayıt
sahibini `auth.uid()` ile belirler. Beklenen kimlik, istek sırasında hesap
değişikliğini yakalar. Yetkili yazıcı `citymate_private` şemasında kalır.
Bu şemayı API'ye açma. İstemci doğrudan `explicit_acceptance` yazamaz.
Kısmi benzersiz dizin aynı kullanıcı, sürüm ve belge için tekrarları önler.
Kayıt zamanı sunucunun kabulü kaydettiği andır.

Geçmiş satırlar değişmez ve yeni kanıt olarak sayılmaz. Eski hesaplar
ilk girişte güncel belgeleri bir kez onaylar. Beklerken kişi kendi
kayıtlarını okuyabilir, pazarlama iznini geri alabilir ve hesabını silebilir.
Pazarlama izni vermek için ayrıca güncel belge sürümü gerekir.

**Sürüm geçişi** — `citymate_private.registration_version()` ile
[`LegalDocuments.currentVersion`](../app/lib/features/legal/data/legal_documents.dart)
birlikte güncellenir. Şu anki `2026.08-draft` metinleri taslaktır.
Üretimden önce hukuk incelemesi, istemci güncellemesi ve şema geçişini
birlikte planla. Eski uygulamalar yeni onay kaydını oluşturamaz. Yeni uygulama
ise bu yöntemlere erişemezse onay durumunu doğrulayamaz. Uygulanmış bir
sürümü düzeltmek için kayıt geçmişini koruyan yeni bir migration ekle.

### Profil adı

[`20261221115134_validate_profile_display_name.sql`](migrations/20261221115134_validate_profile_display_name.sql)
ile sunucu yeni profil adlarının başındaki ve sonundaki boşlukları Dart
`trim()` ile aynı şekilde temizler. Ad tek satırda 2–60 Unicode kod noktası
içermelidir. Kontrol karakterleri, metin yönü denetimleri ve yalnızca
boşluk veya görünmez karakterlerden oluşan adlar kabul edilmez.
Geçersiz güncelleme `23514` döndürür ve önceki adı korur. Kayıt sırasında
ad yoksa mevcut e-posta veya “Kullanıcı” seçimi korunur. Geçersiz bir
başlangıç adı için “Kullanıcı” kullanılır. Eski kayıtlar topluca değişmez.

Uygulama `profiles` güncellemesini oturumdaki kullanıcının `id` değeriyle
sınırlar ve dönen satırdan kaydedilen adı okur. Başka bir hesaba yönelik
istekte RLS sıfır satır döndürebilir. HTTP başarı kodu tek başına yeterli değildir.

### Özel profil fotoğrafı

[`20261222003622_add_private_profile_avatar.sql`](migrations/20261222003622_add_private_profile_avatar.sql)
profil satırına isteğe bağlı `avatar_rgb` alanını ekler. Var olan hesaplar
fotoğrafsız başlar. Alan 168 × 168 pikselin satır sırasıyla kırmızı, yeşil ve
mavi kanallarını içerir. Her kanal 8 bittir. 84.672 baytın standart Base64
karşılığı tam 112.896 ASCII karakteridir. Sunucu uzunluğu ve karakter kümesini
denetler. Satır sonu, boşluk ve `=` kabul edilmez.

Bu alan yalnızca küçük ve özel bir önizleme içindir. Asıl dosya, EXIF bilgisi
veya herkese açık bağlantı gerektirmez. Hesap silinince profil ve fotoğraf
aynı işlemde silinir. Ayrı bir Storage nesnesini temizlemek gerekmez.
Bu yöntem işletme galerileri için uygun değildir.

Ad ve fotoğraf birlikte değişirse tek `PATCH` isteğinde kaydedilir. Değişmeyen
alanı isteğe ekleme. Fotoğrafı kaldırmak için `avatar_rgb` değerini `null`
gönder. Geçersiz veri `23514` döndürür ve iki alan da önceki değerini korur.
Eski istemciler ad değişikliği yapmaya devam edebilir. Yeni istemciden önce
şemayı güncelle.

### Yerel doğrulama

CityMate bulut ortamında depo kökünden `tools/cloud/start-local.sh` çalıştırılır.
Bu komut yalnızca `/workspace/cm-local` test ortamını kullanır. Eksik migration
dosyalarını ekler ve yerel kopyası değişmiş dosya varsa durur. İki örnek
hesapla sahte kayıt metaverisi, e-posta doğrulama, yanlış sürüm ve kimlik,
eşzamanlı kabul, ad ve fotoğraf doğrulama, fotoğrafı değiştirme ve kaldırma,
yeniden giriş, izin verme ve geri çekme, hesaplar arası veri ayrımı, yasak
yazma işlemleri ve fotoğraflı hesap silme sınanır. Test başında ve sonunda
kullanıcı, oturum, profil ve onay tablolarının boş olması beklenir.

## Şemayı güncellemek

Başlatılmış yerel test ortamında Supabase CLI 3.6.0 ile önce geçmişi
kontrol et. Yalnızca eksik sürümleri dosya sırasıyla uygula.

```bash
supabase migration list
supabase migration up
supabase db lint --schema public,citymate_private --fail-on warning
```

Eski dosyaları SQL Editor üzerinden tek başına tekrar çalıştırma.
Örneğin `20260816171932_auth_foundation.sql`, sonradan daraltılan
`INSERT` yetkisini ve eski satır politikasını geri getirir. Uygulanan
sürümlerle dosyalar uyuşmuyorsa önce farkı incele. Düzeltmeleri yeni
bir migration ile yap. Üretim değişiklikleri ayrı onay gerektirir.

## Bağlantı

Uygulama `SUPABASE_URL` ve `SUPABASE_PUBLISHABLE_KEY` değerlerini derleme
zamanında `--dart-define-from-file` ile alır (bkz. kök `README.md`).
Anahtarlar koda gömülmez (§1.8).

## Açık güvenlik uyarısı

Önceki Supabase denetiminde aşağıdaki uyarı kaydedildi. Yerel testler
üretimdeki güncel Auth ayarlarını doğrulamaz.

**Leaked Password Protection Disabled** — Supabase Auth, girilen şifreyi
HaveIBeenPwned veritabanına karşı kontrol edip sızmış şifrelerin
kullanılmasını engelleyebiliyor. §1.8'in "güçlü şifre
politikası" maddesi tam olarak bunu kapsıyor.

Açmak için: **Authentication → Sign In / Providers → Email → Prevent use
of leaked passwords**. Panelden yapılır, kodla açılamaz.

## Sırada ne var

- Şehir, işletme ve kategori tabloları + herkese açık okuma politikaları
  (misafir modu bunları okur)
- Yorum ve puanlar; hız sınırı ve moderasyon durumu
- Randevu tabloları ve müsaitlik kuralları
- Depolama kovaları (işletme görselleri) ve yükleme doğrulaması
