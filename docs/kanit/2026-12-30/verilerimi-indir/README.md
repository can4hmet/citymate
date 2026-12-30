# Verilerimi indir

**Ayarlar → Gizlilik ve güvenlik → Verilerimi indir** ekranında **Dosyayı kaydet** düğmesine dokun. Android’de dosya adını ve konumunu, iOS’ta hedef klasörü seç. Hesap verilerini içeren JSON dosyasını güvenli bir konumda tut. Kayıt penceresini iptal edersen dosya aktarılmaz.

| Açık tema | Koyu tema |
| --- | --- |
| [![Kişisel veriler grubundaki yeni satır](acik-01-gizlilik.png)](acik-01-gizlilik.png) | [![Koyu temada kişisel veriler](koyu-01-gizlilik.png)](koyu-01-gizlilik.png) |
| [![Verilerimi indir](acik-02-indir.png)](acik-02-indir.png) | [![Koyu temada indirme](koyu-02-indir.png)](koyu-02-indir.png) |
| [![Kaydetme tamamlandı](acik-04-sonuc.png)](acik-04-sonuc.png) | [![Koyu temada başarı mesajı](koyu-04-sonuc.png)](koyu-04-sonuc.png) |

[Kaydetme başarısız olduğunda görünen ekran](acik-03-hata.png)

## Dosyada neler var?

UTF-8 kodlamalı JSON dosyasında sürüm bilgisi, oluşturma zamanı ve aşağıdaki bölümler bulunur.

| Bölüm | İçerik |
| --- | --- |
| `profile` | Görünen ad, hesap türü ve tarihleri, doğrulanmış iletişim bilgileri, bağlı sağlayıcı adları, iki adımlı doğrulama durumu ve konum tercihi. Fotoğraf varsa 168 × 168 piksel PNG, `avatar_png_base64` alanına Base64 olarak yazılır. |
| `notification_preferences` | [Bildirim türleri güncellemesiyle](../bildirimler/README.md) eklenen geçerli kanal tercihleri, kanal uygunluğu ve Premium durumu. [Sessiz saatler](../sessiz-saatler/README.md) göçüyle `quiet_hours` alanında açık/kapalı durumu, başlangıç ve bitiş dakikaları ile saat dilimi de gelir. Cihazın yerel izinlerini içermez. |
| `premium_status` | [Premium erişimi](../premium/README.md) göçüyle durum, kontrol zamanı ve varsa başlangıç, bitiş, geri alınma tarihleri. |
| `consents` | Onay türü, karar, belge sürümü, tarih ve açık kabul bilgisi |
| `sessions` | Bu cihaz olup olmadığı, başlangıç, yenileme ve biliniyorsa platform |
| `reviews` | Hesap sahibinin yorum metni, kullandığı yazar adı, yorum ve yer kimlikleri, varsa yayın tarihi |
| `blocks` | Kullanıcı veya işletme türü ve engelleme tarihi. Engellenen kişinin kimliği ve adı saklı kalır. |

Dosya parola, oturum belirteci, doğrulayıcı sırrı, IP adresi veya cihazın konumunu içermez. Telefona özgü tercihler kapsam dışındadır. [Ayarların nerede saklandığı](../../../ayar-verileri.md).

## Deneme kapsamı

Görüntüler Flutter test yüzeyinde geçici hesaplarla alındı. Uygulama yerel Supabase’e bağlandı. Telefonun dosya seçicisi test bağlantısıyla temsil edildi. İptal ve yazma hatası denendi. Tekrar deneme sonrasında gerçekten yazılan dosya yeniden açıldı. İki temada da hesap bilgileri, fotoğraf, onaylar, oturumlar, yorum ve iki sayfaya yayılan 21 engel kaydı kontrol edildi. Dosya ve geçici kayıtlar silindi. Gerçek Android ve iOS kayıt pencereleri ayrıca sınanacak.

[Sunucu testi](../../../../tools/cloud/check_account_export.py) · [Dosya aktarımı testleri](../../../../app/test/features/settings/account_export_test.dart) · [Ekran testleri](../../../../app/test/features/settings/account_export_page_test.dart)

## Görsel kararlar

[Gizlilik](../koyu-tema/sonra-02-gizlilik.png) sayfasındaki grup düzeni, [Konum tercihleri](../konum/acik-02-konum.png) sayfasındaki kısa açıklamalar ve [Şifre değiştirme](../koyu-tema/sonra-05-sifre.png) sayfasındaki tek ana düğme kullanıldı. Hata durumunda aynı düğme tekrar denemeyi sağlar.
