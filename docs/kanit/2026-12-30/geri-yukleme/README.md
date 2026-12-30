# Satın alımları geri yükle

**Ayarlar → Abonelik ve ödeme** altında Premium kartının hemen altındaki
satırı kullan. Satın alım sırasında kullandığın CityMate ve mağaza
hesaplarıyla giriş yap. İşlem yeni bir satın alma başlatmaz.

**Bu sürümde** mağaza ürünleri ve sunucu bağlantısı henüz üretime
alınmadı. Yapılandırılmamış mağazada bilgilendirme satırı görünür.
Kalan görsellerde yerel doğrulama için oluşturulan test üyeliği kullanıldı.

| Bağlantı kurulmamış | Mağaza hazır |
| --- | --- |
| [![Yapılandırılmamış mağaza](acik-01-yapilandirma.png)](acik-01-yapilandirma.png) | [![Geri yükleme satırı](acik-02-hazir.png)](acik-02-hazir.png) |

| Satın alım yok | Kontrol sürüyor |
| --- | --- |
| [![Satın alım bulunamadı](acik-03-bos.png)](acik-03-bos.png) | [![Kontrol ediliyor](acik-04-kontrol.png)](acik-04-kontrol.png) |

| Sunucu erişimi doğruladı | Yeni oturumda koyu tema |
| --- | --- |
| [![Premium etkin](acik-05-sonuc.png)](acik-05-sonuc.png) | [![Yeniden giriş](koyu-06-yeni-oturum.png)](koyu-06-yeni-oturum.png) |

### Doğrulama nasıl çalışır?

1. Ekran mağaza desteğini ve ürün listesini sunucudan alır. Mağaza hesabı yalnızca kullanıcı satıra dokunduğunda sorgulanır.
2. Google Play mevcut abonelikleri sorgular. iOS 15 ve üzeri App Store hesabını eşitler. Kullanıcıdan mağaza oturumu açması istenebilir.
3. Sunucu mağazadan işlem durumunu kontrol eder. Başka hesaba bağlı veya hesap bağı bulunmayan bir işlem yeni erişim vermez.
4. Yalnızca sunucu hesabı aktif olarak yeniden okuduğunda başarı gösterilir. Aynı işlemi tekrarlamak ek süre kazandırmaz.

### Denenen kapsam

Görüntüler Flutter ekranından 390 × 844 mantıksal pikselde alındı. Yerel
denemede mobil mağaza ve mağaza sunucusu yanıtları benzetildi. Flutter
istemcisi, doğrulama işlevi, Supabase oturumları ve veritabanı birlikte çalıştı.
Çıkış ve yeni girişten sonra Premium erişimi korundu. Diğer hesabın durumu
değişmedi. Google Play ve Apple test mağazaları, gerçek telefon, Xcode,
satın alma ve ödeme bu denemeye dahil değildi.

[Tasarımda kullanılan açık kart](../premium/acik-01-ucretsiz.png) · [Koyu kart](../premium/koyu-05-aktif.png) · [Hata durumu](../verilerimi-indir/acik-03-hata.png)

[Ekran testleri](../../../../app/test/features/settings/restore_purchases_section_test.dart) · [Mağaza bağlantısı](../../../../app/test/features/premium/purchase_restore_test.dart) · [Sunucu doğrulaması](../../../../tools/cloud/check_restore_edge.py) · [Veritabanı](../../../../tools/cloud/check_store_restore.py) · [Kurulum](../../../supabase-kurulum.md#3k-satın-alımları-geri-yükleme)
