# Oturum açık cihazlar

Ayarlar → Hesabım → Oturum açık cihazlar üzerinden kendi oturumlarını görebilirsin. Çıkışı onayladığında bu cihaz açık kalır. Diğer oturumlar yenilenemez. Önceden verilmiş erişim belirteçleri süreleri dolana kadar geçerli olabilir.

| Açık tema | Koyu tema |
| --- | --- |
| [![Mevcut cihaz ve diğer oturumlar](acik-02-cihazlar.png)](acik-02-cihazlar.png) | [![Koyu temada oturumlar](koyu-02-cihazlar.png)](koyu-02-cihazlar.png) |
| [![Çıkış onayı](acik-03-onay.png)](acik-03-onay.png) | [![Koyu temada onay](koyu-03-onay.png)](koyu-03-onay.png) |
| [![Çıkış sonrası liste](acik-04-sonuc.png)](acik-04-sonuc.png) | [![Koyu temada çıkış sonrası liste](koyu-04-sonuc.png)](koyu-04-sonuc.png) |

Hesabım ekranını [açık](acik-01-hesap.png) veya [koyu](koyu-01-hesap.png) temada açabilirsin.

## Nasıl sınandı?

Flutter ekranları yerel Supabase Auth ve REST hizmetleriyle, geçici bir hesap ve [örnek fotoğrafla](../../../tasarim/ayarlar/Lisanslar/Ornek-profil.txt) kaydedildi. Android ve iOS yazıları bu testte istemcinin bildirdiği platformları gösterir. Fiziksel cihaz kullanılmadı. Önceki sürümden kalan veya platformu bilinmeyen girişler için cihaz modeli ve konum tahmin edilmez.

Her iki temada da liste okundu, çıkış onaylandı ve güncel liste sunucudan yeniden alındı. Ayrı bir [yerel sunucu testi](../../../../tools/cloud/check_local.py) iki hesaptan birindeki diğer oturumun yenilenemediğini, etkin oturum ve ikinci hesabın korunmasını denetler. Test hesapları işlem sonunda silinir.
