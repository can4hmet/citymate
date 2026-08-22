# Supabase Backend

Kimlik doğrulama akışının sunucu tarafı burada. Şu an tek bir migration
var ve auth için gereken her şeyi kuruyor; şehir, işletme, yorum ve
randevu tabloları kendi artımlarında gelecek.

## Şu an ne var

`migrations/20260816171932_auth_foundation.sql`

| Nesne | Ne yapıyor |
|---|---|
| `public.profiles` | Her `auth.users` satırına bir profil. Ad ve hesap türü (`user` / `business`) burada; kimlik `auth.users`'ı referans alır, kendi anahtarını üretmez. |
| `public.user_consents` | **Eklemeli (append-only) rıza defteri.** Onay geri çekmek satırı silmez, `granted = false` olan yeni satır yazar. Güncel durum = (kullanıcı, tür) başına en yeni satır. |
| `handle_new_user()` + `on_auth_user_created` | Kayıt anında profili ve zorunlu rızaları (`terms`, `privacy`, `kvkk_notice`) yazar. İstemci yazamaz: adres onaylanmadan oturum yoktur. |
| `set_updated_at()` | `profiles.updated_at` tetikleyicisi. |
| RLS politikaları | Her iki tabloda `enable` + `force`. Kullanıcı yalnızca kendi satırını görür ve yalnızca kendi rızasını ekleyebilir. |
| Grant'ler | `profiles` üzerinde yalnızca `display_name` güncellenebilir — RLS tek başına kullanıcının kendi `account_type`'ını `business` yapıp §6'daki doğrulamayı atlamasına izin verirdi. `user_consents` üzerinde `update`/`delete` hiç verilmez; defteri eklemeli yapan budur. |

Rıza türleri: `terms`, `privacy`, `kvkk_notice` (zorunlu), `marketing`,
`analytics`, `location_personalisation` (isteğe bağlı, her biri ayrı ayrı
geri çekilebilir — §12).

`marketing` rızası kayıt formunda **sorulmaz**; Hesabım ekranındaki
anahtardan verilir ve geri alınır, her karar deftere yeni satır olarak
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

## Migration'ı uygulamak

Supabase CLI ile:

```bash
supabase link --project-ref <proje-ref>
supabase db push
```

CLI kurulu değilse dosyanın içeriği Supabase Studio → SQL Editor'e
yapıştırılıp çalıştırılabilir. Migration baştan sona **idempotent**:
ikinci kez çalıştırmak hata vermez, bir şeyi bozmaz.

> Bu idempotentlik bir kez işe yaradı: şema ilk kez SQL Editor'den elle
> çalıştırılmıştı, dolayısıyla Supabase'in migration defteri boştu ve
> ileride `db push` dosyayı yeniden çalıştıracaktı. Aynı dosya deftere
> kaydedilerek yeniden uygulandı; hiçbir şey bozulmadı çünkü her ifade
> `if not exists` / `create or replace` ile yazılmıştı. Yerel dosya adı da
> kaydedilen sürümle (`20260816171932`) hizalandı.

`config.toml` bilinçli olarak yok. `supabase init` gerçek CLI ile
çalıştırıldığında üretilecek; elle yazılmış bir kopya CLI sürümüyle
uyuşmama riski taşır.

## Bağlantı

Uygulama `SUPABASE_URL` ve `SUPABASE_PUBLISHABLE_KEY` değerlerini derleme
zamanında `--dart-define-from-file` ile alır (bkz. kök `README.md`).
Anahtarlar koda gömülmez (§1.8).

## Açık güvenlik uyarısı

Supabase'in kendi güvenlik denetimi (`get_advisors`) tek bir uyarı
veriyor:

**Leaked Password Protection Disabled** — Supabase Auth, girilen şifreyi
HaveIBeenPwned veritabanına karşı kontrol edip sızmış şifrelerin
kullanılmasını engelleyebiliyor; şu an kapalı. §1.8'in "güçlü şifre
politikası" maddesi tam olarak bunu kapsıyor.

Açmak için: **Authentication → Sign In / Providers → Email → Prevent use
of leaked passwords**. Panelden yapılır, kodla açılamaz.

Performans denetimi temiz.

## Sırada ne var

- Şehir, işletme ve kategori tabloları + herkese açık okuma politikaları
  (misafir modu bunları okur)
- Yorum ve puanlar; hız sınırı ve moderasyon durumu
- Randevu tabloları ve müsaitlik kuralları
- Depolama kovaları (işletme görselleri) ve yükleme doğrulaması
