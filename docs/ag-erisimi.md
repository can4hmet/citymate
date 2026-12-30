# CityMate bulut ortamı için ağ erişimi

30 Aralık 2026 · Bu liste geliştirme ortamının dışarıya yaptığı HTTPS istekleri içindir.
Telefondaki uygulama, Codemagic makineleri ve Supabase sunucuları kendi ağ ayarlarını kullanır.

**Son kontrol** — Bu oturumda aşağıdaki dokuz adres ve paket yöneticileri
önayarı etkin. İki harita adresi de doğrulandı.
[Mersin haritasının canlı çizimini incele.](kanit/2026-12-30/canli-harita/README.md)

## Harita için iki adres

Ortamın ağ ayarlarında kısıtlı erişimi ve paket yöneticileri önayarını
(`package_managers`) koru. Mevcut listeye ekleme yapabiliyorsan şu iki alan
adını ayrı ayrı gir. Adların başına `https://` veya sonuna yol ekleme.

```text
openfreemap.org
tiles.openfreemap.org
```

İlki kullanım koşulları ve resmî belgeler için. İkincisi CityMate'in
[harita stilinde](../app/assets/map/openfreemap_base.json) kullandığı
karo, yazı ve simge kaynağı. `/planet` aynı sunucudaki bir yol.
Bu akış için ayrı bir `planet.openfreemap.org` izni gerekmiyor.

## Tek seferde girilecek liste

Arayüz tüm alanı değiştiriyorsa aşağıdaki listeyi kullan. Mevcut yedi izni
ve iki harita adresini içerir. Sonradan eklediğin başka izinleri de koru.
Değişikliği etkin sohbete uygula. Sonraki oturumlarda da geçerli olması
için ortam ayarlarına kaydetme seçeneği sunuluyorsa onu da seç.

```text
acikveri.mersin.bel.tr
api.codemagic.io
codemagic.io
openfreemap.org
storage.googleapis.com
supabase.com
tiles.openfreemap.org
ulasim.mersin.bel.tr
www.mersin.bel.tr
```

- Mersin alan adları belediyenin açık veri, ulaşım ve duyuru sayfaları içindir.
- `storage.googleapis.com` Flutter SDK ile Sentinel uydu kaynağını,
  Codemagic adresleri şema ve API erişimini kapsar.
- `supabase.com` genel siteyi kapsar. Gerçek proje bağlantısı gerektiğinde
  projenin `SUPABASE_URL` değerindeki tam sunucu adını ayrıca ekle.
  Anahtar, erişim belirteci veya kullanıcı bilgisi ekleme.
- Açık olan paket yöneticileri önayarı kapsamında GitHub, Flutter paketleri,
  Gradle, Maven Central, Android SDK, CocoaPods CDN, npm ve PyPI adresleri
  zaten var. Bu önayarı kapatırsan yukarıdaki dokuz alan adı tek başına yetmez.

## Yalnızca ilgili çalışma gerektiğinde

| İş | Ek alan adları |
| --- | --- |
| [Mağaza kaydı kontrolü](kanit/2026-12-30/magaza/README.md) | Android için `play.google.com`, iOS paket sorgusu için `itunes.apple.com`. 30 Aralık 2026'da iki sorgu da ağ kuralında durdu. Telefonda açılan App Store bağlantısı `apps.apple.com` kullanır. |
| Harita atıfları, lisans ve sınır kaynağı | `www.openstreetmap.org`, `www.openmaptiles.org`, `opendatacommons.org`, `data.humdata.org` |
| Geliştirici belgeleri | `maplibre.org`, `docs.codemagic.io`, `developer.android.com`, `maven.google.com`, `cocoapods.org` |
| [Telefon doğrulama](../supabase/functions/phone-change/handler.ts) için yerel sağlayıcı testi | `verify.twilio.com` |
| [Satın alma doğrulaması](../supabase/functions/restore-purchases/stores.ts) için yerel test | `oauth2.googleapis.com`, `androidpublisher.googleapis.com`, `api.storekit-sandbox.apple.com` |

Bu ek servisler önbelleği temizlemek için gerekli değil. Ağ izni sağlayıcı
hesabı veya veri dağıtım hakkı vermez. [Çevrimdışı kullanım koşulları](veri-kaynaklari.md#mersin-çevrimdışı-harita-kapsamı)
ve ticari kullanım ayrıca incelenir. Yeni bir ortamda önce koşullar sayfası
ve TileJSON yanıtı doğrulanır. Karo toplama veya yeniden dağıtım başlatılmaz.
