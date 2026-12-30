# İki adımlı doğrulama

Ayarlar → Gizlilik ve güvenlik → İki adımlı doğrulama bölümünde doğrulayıcını ekleyebilirsin. Cihazını kaybetmeden önce ikinci bir cihazda ayrı bir yedek doğrulayıcı kur. Yeni cihazın kodunu doğrulamadan kurulum tamamlanmaz.

| Açık tema | Koyu tema |
| --- | --- |
| [![Doğrulayıcı ekleme](acik-01-baslangic.png)](acik-01-baslangic.png) | [![Koyu temada doğrulayıcı ekleme](koyu-01-baslangic.png)](koyu-01-baslangic.png) |
| [![Ana ve yedek doğrulayıcılar](acik-02-etkin.png)](acik-02-etkin.png) | [![Koyu temada iki doğrulayıcı](koyu-02-etkin.png)](koyu-02-etkin.png) |
| [![Girişte ikinci adım](acik-03-giris.png)](acik-03-giris.png) | [![Koyu temada giriş](koyu-03-giris.png)](koyu-03-giris.png) |
| [![Yedek doğrulayıcıyla giriş](acik-04-kurtarma.png)](acik-04-kurtarma.png) | [![Koyu temada yedekle giriş](koyu-04-kurtarma.png)](koyu-04-kurtarma.png) |

## Cihaz kaybı

Girişte **Cihazıma erişemiyorum** seçeneğiyle daha önce doğruladığın yedek cihaza geç. Yedek cihazın altı haneli kodunu gir ve **Kontrol et** düğmesine dokun. Erişim sağladıktan sonra kayıp doğrulayıcıyı kaldır ve yeni bir yedek ekle. Doğrulanmış ikinci cihazın yoksa doğrulama uygulamanın kendi yedeğini geri yüklemen gerekir. Şifre sıfırlama, ikinci adımı kaldırmaz.

## Yerel doğrulama

Flutter widget testi, yerel Supabase Auth ile iki ayrı doğrulayıcı kaydetti, oturumu kapatıp yeni bir giriş başlattı ve yedek koduyla erişimi doğruladı. Ardından iki doğrulayıcıyı sırayla kaldırdı. Fiziksel cihaz kullanılmadı. Kurulum karekodu, kurulum anahtarı ve tek kullanımlık kodlar görüntülere alınmadı.
