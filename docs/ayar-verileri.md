# CityMate ayarları nerede saklanıyor?

30 Aralık 2026 · [Önceki uygulama sürümü](https://github.com/can4hmet/citymate/tree/90d950ce9380605bfa1ef9acf6c7b4636f50589f/app) · [Çalışma durumu](calisma-durumu.md)

Hesapla ilgili işlemler için uygulama Supabase kullanır. Aşağıdaki sunucu denetimleri yerel Supabase yığınında, geçici hesaplarla yapıldı. Bu kayıt canlı projeye yeni göçlerin uygulandığı veya tüm dış sağlayıcıların hazır olduğu anlamına gelmez.

## Hesabınla gelen bilgiler

| İşlem | Kalıcı kayıt | Kontrol |
| --- | --- | --- |
| Ad, hesap türü ve profil fotoğrafı | PostgreSQL `public.profiles`. Küçültülmüş fotoğraf `avatar_rgb` alanında. Hesap türünü uygulamadan değiştirme yetkisi yok. | [Profil ve fotoğraf denetimleri](../tools/cloud/check_local.py) |
| E-posta ve parola | Supabase Auth yönetir. Uygulama parolayı profil tablosuna yazmaz. | [E-posta kodları ve parola testi](../tools/cloud/check_local.py) |
| Telefon | Kod doğrulaması sona erince Supabase Auth güncellenir. | [Yerel denetim](../tools/cloud/check_phone.py) · [SMS sağlayıcısı ve yayım](../supabase/README.md#telefon-ekleme-ve-değiştirme) |
| Kayıt onayları ve pazarlama izni | PostgreSQL `public.user_consents`. Pazarlama tercihi değiştiğinde yeni karar kaydedilir. | [Onay geçmişi ve hesap yalıtımı](../tools/cloud/check_local.py) |
| Bağlı hesaplar | Supabase Auth kimlikleri. Google ve Apple için sağlayıcının bağlantıyı tamamlaması gerekir. | [Ekranlar ve sınırlar](kanit/2026-12-30/bagli-hesaplar/README.md) |
| Oturum açık cihazlar | Supabase Auth oturumları. Uygulama yalnızca kendi oturumlarını listeler, diğer oturumları topluca kapatabilir. | [Oturumlar](kanit/2026-12-30/oturumlar/README.md) |
| İki adımlı doğrulama | Ana ve varsa yedek doğrulayıcıyı Supabase Auth yönetir. Oturum ve ikinci adım durumu sunucuda da denetlenir. | [Yedekle giriş](kanit/2026-12-30/iki-adim/README.md) · [Yetki testi](../tools/cloud/check_second_factor.py) |
| Haritada konumumu göster | PostgreSQL `citymate_private.map_preferences`. Hesap kimliği ve tek bir açık/kapalı değeri var. Kayıt yoksa kapalıdır. | [Yeni oturumda okuma ve kapatma](kanit/2026-12-30/konum/README.md) |
| Engellenenler | PostgreSQL `citymate_private.account_blocks`. İşletme veya yazar engeli oturum kapandığında korunur. Hedef yazar, yayımlanmış yorumdan belirlenir. | [Yeni oturum ve engeli kaldırma](kanit/2026-12-30/engellenenler/README.md) · [Sunucu denetimi](../tools/cloud/check_blocks.py) |

## Bildirim izinleri ve türleri

| Karar | Nerede tutulur? |
| --- | --- |
| Test bildirimi | Kullanıcı düğmeye dokununca işletim sistemine tek bir yerel istek gider. Ağ, giriş veya yeni veritabanı göçü gerekmez. Sunucuya test kaydı veya cihaz anahtarı yazılmaz. |
| Bildirim izni ve test kanalının sesi | Telefon yönetir. Hesaptaki anlık bildirim tercihi cihaz iznini değiştirmez. |
| Tür ve kanal tercihi | `citymate_private.notification_preferences` her hesap, tür ve kanal için ayrı değer tutar. Varsayılanlar kayda gerek duymadan sunucuda hesaplanır. |
| [Sessiz saatler](kanit/2026-12-30/sessiz-saatler/README.md) | `citymate_private.quiet_hours` her hesap için açık/kapalı durumunu, başlangıç ve bitiş dakikasını ve seçilen saat dilimini saklar. Kapatınca saatler korunur. Hesap silinince kayıt da silinir. Konum izni gerekmez. |
| Fiyat ve menü takibi | Sunucu hesap ve mağaza kayıtları arasında başlamış, bitmemiş ve geri alınmamış hak arar. Uygulama kendisine hak tanımlayamaz. |
| Kampanya ve duyurular | Pazarlama izni ayrı bir açık rıza kaydıdır. Yerel deneme ve hizmet bildirimleri bu kararı değiştirmez. |

[Deneme adımları](kanit/2026-12-30/bildirimler/README.md) · [Sunucu testi](../tools/cloud/check_notification_preferences.py)

## Abonelik ve ödeme

[CityMate Premium](kanit/2026-12-30/premium/README.md) yalnız oturum
sahibinin durumunu okur. `citymate_private.premium_entitlements` mağaza dışı hakların başlangıç,
bitiş ve varsa geri alınma zamanını saklar. Kontrol zamanı sunucuda
hesaplanır. Kayıt yoksa ücretsiz plan görünür. Okuma hatası ayrı gösterilir.
Uygulama bu tabloya yazamaz. Durum cihaza kalıcı kaydedilmez. Hesap
silinince ilgili hak kaydı silinir. Mağaza ödemesi ya da otomatik yenileme
hakkında bu tablodan çıkarım yapılmaz.

[Satın alımları geri yükle](kanit/2026-12-30/geri-yukleme/README.md)
için özel şemadaki `premium_restore_accounts` mağaza hesap eşleştirme
kimliğini ve son denemenin oturumunu, zamanını ve sonucunu saklar.
`premium_store_purchases` mağazayı, işlem kimliğinin SHA-256 özetini ve
son doğrulanan dönemi tutar. Google Play plan değişimlerinde yerini başka bir satın alıma bırakan eski işlem de işaretlenir. Mağaza kayıtları ile bağımsız haklar arasından en uzun geçerli erişim seçilir. Ham Google satın alma belirteci ve Apple işlem
kimliği kalıcı olarak yazılmaz. İç eşleştirme kimlikleri ve işlem özetleri
hesap dosyasına girmez. Premium durumu ve tarihleri dosyada bulunur.
Hesap silinince ilgili kayıtlar da silinir.

## Sorun bildirimleri

[Ayarlar → Yardım ve destek → Hata veya sorun bildir](kanit/2026-12-30/sorun-bildir/README.md)
ekranı hem misafir hem üye için çalışır. Yazdığın konu ve açıklama,
[özel destek tablosuna](supabase-kurulum.md#3l-sorun-bildirimleri) istek kimliği,
kayıt numarası, durum ve oluşturulma tarihiyle kaydedilir. Üye olarak
gönderdiğinde kayıt hesabına bağlanır. Hesabını silersen bu kayıtlar
da silinir. Misafir bildirimi sonradan açtığın hesaba taşınmaz.

Telefon numarası, e-posta, konum, ekran görüntüsü veya cihaz günlüğü
otomatik eklenmez. Açıklamaya yazdıkların sunucuya iletilir. Şifre,
doğrulama kodu ve kişisel bilgi paylaşma. Gönderilmeyen metin formda
kalır. Taslağı silersen, uygulama kapanırsa veya oturum değişirse
geri gelmez. Otomatik gönderim yapılmaz.

## Hesabın bir kopyasını indirme

[Verilerimi indir](kanit/2026-12-30/verilerimi-indir/README.md) sunucudaki
profil, iletişim ve hesap tercihlerini, onay geçmişini, açık oturumların
sınırlı özetini, bildirim kanallarını, sessiz saatleri, Premium erişim durumunu, kendi yorumlarını ve hedefi anonimleştirilmiş engelleri alır.
Ayrıca hesabından gönderdiğin sorun bildirimlerinin numarasını, konusunu,
açıklamasını, tarihini ve durumunu içerir. Misafir kayıtları ve sunucudaki
tekrar deneme anahtarları dosyaya girmez.
Dosya seçtiğin konuma kaydedilir. Sunucuda kalıcı bir arşiv veya
indirme bağlantısı üretilmez. Seçtiğin konum bulutla eşitleniyorsa dosyaya o
sağlayıcının kuralları uygulanır. Hesabını silmen daha önce indirdiğin
kopyaları silmez. Dosya şifrelenmemiş JSON biçimindedir.

## Mağaza değerlendirmesi

[Uygulamayı değerlendir](kanit/2026-12-30/magaza/README.md) yalnız mağaza
bağlantısını açar. Kullanıcı kimliği, e-posta, konum ve takip parametresi
eklenmez. Puan ve yorum mağazada verilir. CityMate değerlendirme sonucunu,
bağlantıya tıklamayı veya geri dönüşü telefona ya da Supabase'e kaydetmez.
Doğrulama derleme öncesinde yapılır.

## Telefona özgü ayarlar

| Ayar | Nerede saklanıyor? |
| --- | --- |
| [Uygulama kilidi](kanit/2026-12-30/uygulama-kilidi/README.md) | Açık/kapalı bilgisi Android güvenli deposunda veya iOS Anahtar Zinciri’nde kalır. Telefonun ekran kilidini, Face ID’yi ve parmak izini işletim sistemi doğrular. |
| [Oturumu hatırlama](../app/lib/core/auth/secure_session_storage.dart) | Sunucudaki oturumun bu cihazda sürdürülebilmesi için gerekli oturum bilgileri cihazın güvenli deposunda saklanır. |
| [Tema](../app/lib/core/theme/theme_mode_controller.dart), [seçilen şehir](../app/lib/features/city/application/selected_city_controller.dart) ve [misafir konum tercihi](../app/lib/features/settings/data/location_repository.dart) | Cihazın uygulama tercihleri. Misafirin konum tercihi giriş yaptığı hesaba kopyalanmaz. |
| [Yazı boyutu](../app/lib/core/theme/text_size_controller.dart) | Bu cihazın SharedPreferences kaydında `text_size` anahtarı `system`, `large` veya `larger` değerini taşır. Eksik veya tanınmayan değerde Sistem kullanılır. [Ek büyütme](kanit/2026-12-30/yazi-boyutu/README.md) telefonun kendi ayarını değiştirmez. |
| [Yüksek kontrast](kanit/2026-12-30/yuksek-kontrast/README.md) | [Cihaz tercihi](../app/lib/core/theme/contrast_controller.dart) SharedPreferences içinde `contrast_mode` anahtarında saklanır. `system` telefonun bildirdiği ayarı izler. `enhanced` yüksek kontrastı açar. Eksik veya geçersiz değer `system` kabul edilir. Telefonun yüksek kontrast isteği kayıtlı seçimi değiştirmeden öncelik alır. Hesaba veya sunucuya gönderilmez. |
| [Varsayılan harita görünümü](../app/lib/features/map/application/map_view_mode.dart) | Bu cihazın SharedPreferences kaydında `map_view` değeri `street` veya `satellite` olur. Kayıt yoksa Sokak açılır. [Haritadaki geçici seçim ve hata halinde dönüş](kanit/2026-12-30/uydu/README.md) bu değeri değiştirmez. |
| [Mesafe birimi](../app/lib/features/map/application/distance_unit.dart) | Bu cihazda SharedPreferences içindeki `distance_unit` değeri `km` veya `mi` olur. Eksik veya geçersiz değerde kilometre kullanılır. [Harita ölçeği](kanit/2026-12-30/mesafe-birimi/README.md) yalnızca kameranın enlemini ve yakınlaştırmasını kullanır. Konum izni ve hesap gerekmez. |
| [Önbelleği temizle](kanit/2026-12-30/onbellek/README.md) | Bu cihazda yalnızca MapLibre'ın bir çevrimdışı bölgeye bağlı olmayan geçici harita kayıtları silinir. İndirilen bölgeler, uygulamayla gelen il sınırları ve uydu görüntüleri, oturum ve tercihler korunur. Sunucuya kayıt yazılmaz. |
| Konum ve bildirim izinleri, hareketi azaltma | Telefonun işletim sistemi yönetir. Haritada gösterim tercihi cihaz iznini değiştirmez. Konum geçmişi tutulmaz. |

## Yerel veritabanında ne kontrol edildi?

30 Aralık 2026 denetiminde `profiles`, `user_consents` ve
`map_preferences` tablolarının üçünde de satır düzeyi güvenlik (RLS) açıktı.
Konum tercihinin sütunları `user_id` ve `location_enabled` olarak doğrulandı.
Bir hesabın tercihindeki değişiklik diğer hesabın değerini etkilemedi.
Yeni girişte tercih korundu. İkinci adımı etkin hesapta kod tamamlanmadan
veri okuma ve yazma istekleri reddedildi.

Test hesapları silindikten sonra aynı yerel ortamda kullanıcı, oturum,
ikinci doğrulayıcı ve konum tercihi kayıt sayıları ayrı ayrı sıfırdı.

Engeller için iki ayrı hesapla liste ve arama görünürlüğü, başka hesabın
engelini kaldıramama, yeni oturum, ikinci adım ve hesap silme denetlendi.
Yayından çekilen yorumun yazar adı gizlendi. Testin sonunda yerel yayın,
yorum ve engel sayıları sıfırdı.

## Yayım öncesi

1. [Supabase kurulumunda](supabase-kurulum.md#3c-oturum-açık-cihazlar) oturum, ikinci adım ve konum göçlerini sırasıyla kontrol et. TOTP ve telefon işlevinin gereksinimlerini birlikte uygula. Canlı işlem için ayrıca onay gerekir.
2. Aynı hesapla iki telefonda giriş yap. Haritada gösterim tercihini bir telefonda değiştirip diğer telefonda yenile. Uygulama kilidi ve telefon izinleri her cihazda ayrı kalmalı.
3. [Teknik plandaki](teknik-plan.md#ayarlardaki-yakında-seçenekleri) bekleyen işlemler bu tablolarda tamamlanmış sayılmaz.
