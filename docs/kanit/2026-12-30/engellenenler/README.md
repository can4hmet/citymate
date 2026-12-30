# Engellenenler

**Ayarlar → Gizlilik ve güvenlik → Engellenenler** hesabındaki engelleri gösterir. Bir engeli kaldırmak için ilgili satıra dokunup **Kaldır** seçeneğini onayla.

Ekranlarda görünen hastaneler, yorumlar ve adlar yalnızca yerel test için oluşturuldu. Test bitince silindiler. Uygulama ve veritabanı göçü örnek kayıt içermez. Henüz gerçek bir hastane yayımlanmadı.

| Hastane araması | Yorumdaki üç noktaya dokununca |
| --- | --- |
| [![Hastane listesi ve arama](acik-01-liste.png)](acik-01-liste.png) | [![Yazarın tüm yorumlarını gizleme onayı](acik-03-yazar.png)](acik-03-yazar.png) |

| İşletme kartı | Engeller kaldırıldıktan sonra aynı kart |
| --- | --- |
| [![İşletme ve yorumları](acik-02-kart.png)](acik-02-kart.png) | [![Aynı kartın koyu teması](koyu-02-kart.png)](koyu-02-kart.png) |

| İki engel kaydedildikten sonra | Çıkış yapıp tekrar giriş yapınca |
| --- | --- |
| [![İşletme ve kullanıcı](acik-04-engeller.png)](acik-04-engeller.png) | [![Yeni oturumdaki iki kayıt](koyu-04-engeller.png)](koyu-04-engeller.png) |

| İşletmenin engelini kaldırma | İki engel de kaldırıldığında |
| --- | --- |
| [![Engeli kaldır onayı](koyu-05-kaldir.png)](koyu-05-kaldir.png) | [![Boş liste](koyu-06-bos.png)](koyu-06-bos.png) |

## Nasıl doğrulandı?

Flutter test yüzeyi yerel Supabase’e bağlandı. Diğer yazar engellendiğinde oturum sahibinin kendi yorumu görünür kaldı. İşletmeyi engelleyince arama sonucu ve haritaya iletilen işaret kalktı. Yeni oturumda iki engel de görünüyordu. İki engeli kaldırdıktan sonra aynı işaretten açılan kartta yorumlar yeniden göründü. Harita katmanı bir test yüzeyinde denetlendi. Telefondaki MapLibre çizimi açık bir kontrol.

[Sunucu testi](../../../../tools/cloud/check_blocks.py) ayrıca ikinci bir hesabın etkilenmediğini, kendi yorumunu engelleyemediğini, süresi dolan içeriklerin görünmediğini ve hesap silinince ilgili kayıtların temizlendiğini denetler. [Kurulum ve yayım koşulları](../../../supabase-kurulum.md#3f-engellenenler).

## Tasarım

[Şehir aramasından](../../2026-12-14/mersin-arama.png) tek arama alanını, [Gizlilik ekranından](../koyu-tema/sonra-02-gizlilik.png) gruplanmış satırları, [Bağlı hesaplardan](../bagli-hesaplar/link-5.png) işlem öncesi onayı aldık. Yazar eylemi bir kez dokunulduğunda onay açan, ekran okuyucuya yazarın adını söyleyen 44 × 44 boyutunda bir düğme.
