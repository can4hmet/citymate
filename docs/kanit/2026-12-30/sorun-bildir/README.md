# Hata veya sorun bildir

**Ayarlar → Yardım ve destek → Hata veya sorun bildir**

Bir konu seçip sorunu 10–2.000 karakterle anlat. **Gönder** düğmesine
dokunduğunda kayıt onaylanana kadar form kilitlenir. Onaydan sonra
bildirim numarasına dokunarak kopyalayabilirsin. Destek ekibine yazarken
bu numarayı kullanabilirsin. Şifre, doğrulama kodu veya kişisel bilgi paylaşma.

## Form ve konu seçimi

Görüntülere dokunarak tam boy açabilirsin.

| Açık tema | Koyu tema |
| --- | --- |
| [![Yardım ve destek](acik-destek.png)](acik-destek.png) | [![Koyu temada yardım ve destek](koyu-destek.png)](koyu-destek.png) |
| [![Sorun bildir formu](acik-form.png)](acik-form.png) | [![Koyu temada sorun bildir](koyu-form.png)](koyu-form.png) |
| [![Konu seçimi](acik-konu.png)](acik-konu.png) | [![Koyu temada konu seçimi](koyu-konu.png)](koyu-konu.png) |

## Bağlantı hatası ve onay

İnternet kesilirse bu ekrandaki metin korunur. Bağlantı geri geldiğinde
**Tekrar dene** aynı işlemi sürdürür. İlk gönderim kaydedildiyse aynı numara
geri gelir. Konuyu veya metni değiştirip göndermek yeni bir bildirim oluşturur.

| Açık tema | Koyu tema |
| --- | --- |
| [![Bağlantı hatasında korunan açıklama](acik-hata.png)](acik-hata.png) | [![Koyu temada yeniden deneme](koyu-hata.png)](koyu-hata.png) |
| [![Kaydın onayı ve numarasını kopyalama](acik-sonuc.png)](acik-sonuc.png) | [![Koyu temada kayıt onayı](koyu-sonuc.png)](koyu-sonuc.png) |

## Dar ekran ve büyük yazı

| 320 × 640, %216 yazı, yüksek kontrast | Aynı sayfa kaydırıldıktan sonra |
| --- | --- |
| [![Yüksek kontrastlı form](dar-form.png)](dar-form.png) | [![Gizlilik uyarısı ve gönderme](dar-alt.png)](dar-alt.png) |

## Kontroller

Görüntüler gerçek Flutter bileşenleri ve uygulama yazı tipleriyle test
ortamında alındı. Hareket azaltma açık, standart boyut 390 × 844.
Örnek metinle oluşturulan yerel misafir kaydının numarası iki temada
yeniden gösterildi. Bağlantı hatası benzetildi. Deneme verileri silindi.
Fiziksel cihaz ve canlı ortam testi bekliyor.

- [Form testleri](../../../../app/test/features/settings/issue_report_page_test.dart)
  geri dönüşte taslağı, klavyeyi, aynı anda iki dokunmayı ve oturum değişimini kapsıyor.
- [Veritabanı testi](../../../../tools/cloud/check_support_reports.py) kayıt sınırlarını,
  eşzamanlı istekleri, yetkileri, dışa aktarmayı ve hesap silmeyi denetliyor.
- Tasarımda [Yardım ve destek](../ayarlar-gorunum/acik-09-destek.png),
  [şifre formu](../ayarlar-gorunum/acik-03-sifre.png) ve
  [dosya kayıt sonucu](../verilerimi-indir/koyu-04-sonuc.png) örnek alındı.
