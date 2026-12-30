# Çalışma durumu

## 30 Aralık 2026 UTC · Uygulamayı değerlendir

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/1a3bc9d44dc14666bd601bfff1ec968d085fff10) · [7 görüntü ve mağaza doğrulaması](kanit/2026-12-30/magaza/README.md) · [Ağ listesi](ag-erisimi.md)

**Durum** — Ayarlar → Yardım ve destek. Yönlendirme ve derleme öncesi
kimlik kontrolü hazır. Gerçek mağaza doğrulaması bekliyor. Her iki platformda da
paket kimliği `com.citymate.citymate`. Depoda sayısal App Store kimliği
bulunamadı. Bulut ağı `play.google.com` ve `itunes.apple.com` sorgularını
403 ile engelledi. İzin değişikliği onaylanmadı. Bu sonuç yayın durumunu
göstermez. Doğrulanmamış sürümde “Yakında” korunuyor.

**Etkinleşme** — İlgili yayıncı değişkeni tanımlandığında Codemagic
resmî Türkiye mağazasıyla paket ve yayıncıyı karşılaştırır. Eşleşme varsa
ilgili platformda tek dokunuşla mağaza açılır. Mağaza uygulaması yoksa
aynı HTTPS adresi tarayıcıya iletilir. Puan veya tıklama kaydı tutulmaz.
Kontrol başarısız olursa bağlantı devre dışı kalır. Önizleme iş akışları,
veritabanı ve ağ izinleri değişmedi.

**Kontroller** — Flutter uygulama ağacı `5654ebe3847d19774e52f7fe6055366d4f2042b6`.
Bağımlılık kilidi, biçim ve analiz temiz. 943/943 Flutter testi ve altı
çevrimdışı mağaza kontrolü geçti. Codemagic şeması, yedi manuel iş akışı,
37 Bash adımı ve dokuz benzetilmiş yapılandırma sınandı. Harici mağaza
açılmadı. Fiziksel Android ve iPhone denemesi bekliyor. APK derlenmedi.

**Sıradaki iş** — Üç “Yakında” satırı dış bağımlılık bekliyor. Toplu taşıma
için belediye yanıtı, çevrimdışı şehirler için kaynak ve indirme boyutu,
değerlendirme için mağaza kaydı gerekli. Bağımsız olarak
[Mersin ilk kadrajı ve Tarsus etiketi](teknik-plan.md#yardım-ve-destek)
ile devam et. Mevcut Linux görüntüsünü iki temayla karşılaştır.

## 30 Aralık 2026 UTC · Hata veya sorun bildir

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/528e1c3e4a104577f043e4d4d070da304fb13c45) · [12 ekran görüntüsü](kanit/2026-12-30/sorun-bildir/README.md) · [Veritabanı ve yayım](supabase-kurulum.md#3l-sorun-bildirimleri)

**Kullanım** — Ayarlar → Yardım ve destek → Hata veya sorun bildir.
Misafir ve üye beş konudan birini seçip açıklama gönderebilir. Sunucu
kaydı onaylayınca kopyalanabilir numara gösterilir. Formdaki metin bağlantı
hatasında korunur. Tekrar deneme aynı isteği kullanır. Çıkarken taslak için
onay istenir. Oturum değişince önceki metin ve numara temizlenir.

**Kayıt** — `citymate_private.support_tickets` için özel erişim, RLS,
sunucu doğrulaması, tekil istek kimliği ve saatlik kota eklendi. Üyenin
kayıtları [Verilerimi indir](ayar-verileri.md#hesabın-bir-kopyasını-indirme)
dosyasına girer ve hesapla birlikte silinir. Misafir kaydında hesap bağı
yoktur. Daha önce dolaylı kullanılan `uuid` aynı 4.6.0 sürümünde kaldı.

**Kontroller** — Flutter 3.38.4 uygulama ağacı `2a308d43b7f6a14b0c36cb7586b98a4b3b9dabbd`.
Kilit dosyası, biçim ve analiz temiz. 929/929 Flutter testi geçti.
Açık ve koyu tema, %216 yazı, yüksek kontrast, klavye, gecikme, çakışma,
çok büyük yapıştırma ve hesap değişimi sınandı. Yerel Supabase’de iki
bağımsız turda bildirim ve dışa aktarma testleri geçti. Altı eşzamanlı
tekrarda tek kayıt, hesap ayrımı, ikinci doğrulama, kota ve silme denetlendi.
Flutter istemcisiyle gerçek yerel gönderim ve dışa aktarma da doğrulandı.
Denemelerden sonra kullanıcı, oturum ve bildirim sayıları sıfır.

**Yayım** — Canlı veritabanı değişmedi. Mevcut izole yerel yığına yalnızca
yeni SQL, göç defteri değiştirilmeden uygulandı. Aynı tabloya tekrar uygulama.
Yeni kurulumda depodaki göçlerin tamamını sırayla kullan. Üretim öncesi
misafir kayıtlarının saklama ve silme kuralını, yeni hukuki metinleri ve
yetkili ekip erişimini tamamla. Fiziksel Android ve iOS denemesi bekliyor.
APK derlenmedi.

**Sıradaki iş** — Üç “Yakında” satırı kaldı.
[Yardım ve destek → Uygulamayı değerlendir](teknik-plan.md#yardım-ve-destek)
için mağaza kimlikleri ve yayın durumunu kontrol et. Toplu taşıma katmanı
belediye yanıtını, çevrimdışı şehirler de kaynak izinleri ve boyut
doğrulamasını bekliyor.

## 30 Aralık 2026 UTC · Yüksek kontrast

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/a73ee5e497b9cda60d87f1d81cf0137634747a34) · [12 ekran görüntüsü ve ölçümler](kanit/2026-12-30/yuksek-kontrast/README.md) · [Cihaz tercihleri](ayar-verileri.md#telefona-özgü-ayarlar)

**Kullanım** — Ayarlar → Erişilebilirlik → Yüksek kontrast. Küçük gri yazının
açık temadaki ana zemine karşı kontrastı, anahtar kapalıyken bile 3,30:1'den
5,13:1'e yükseldi. Yüksek kontrastta ölçülen metin ve durum renklerinin
üç temel zemindeki en düşük oranı açık temada 7,45:1, koyu temada 8,89:1.
Harita ve kategori renkleri değişmedi.

**Tercih** — Telefonun yüksek kontrast sinyali önceliklidir. Sinyal
kalkınca bu cihazda kaydedilen seçime dönülür. Flutter 3.38.4 Android'de
bu bilgiyi iletmediği için elle seçim de var. Supabase değişmedi.

**Doğrulama** — Flutter 3.38.4, uygulama ağacı `8193083d7a11f5cf8ff6ad7c85ae80268f0e4af4`.
Bağımlılık kilidi, biçim ve analiz temiz. 914/914 test geçti.
Kayıt hatası, yeniden deneme, çift dokunma, yeniden açma ve sistem
ayarının değişmesi sınandı. Geçiş sırasında açık formun metnini kaybetmesi
ve 320 × 640 ekranda %216 yazıyla başlığın bölünmesi giderildi.
Sistem sinyali Flutter testinde benzetildi. Fiziksel Android ve iOS'ta
ekran okuyucularla deneme bekliyor. APK derlenmedi.

**Sıradaki iş** — Üç kategoride dört “Yakında” satırı var.
[Yardım ve destek → Hata veya sorun bildir](teknik-plan.md#yardım-ve-destek)
ile devam et. Sonraki satır Uygulamayı değerlendir. Toplu taşıma katmanı
için belediye yanıtı, çevrimdışı şehirler için kaynak izinleri ve indirme
boyutunun doğrulanması bekleniyor.

## 30 Aralık 2026 UTC · Harita önbelleği ve ağ erişimi

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/f28edd95c13344868baff7bacc214f365814489c) · [8 ekran görüntüsü](kanit/2026-12-30/onbellek/README.md) · [Ağ listesi](ag-erisimi.md) · [Canlı harita denemesi](kanit/2026-12-30/canli-harita/README.md)

**Kullanım** — Ayarlar → Veri ve depolama → Önbelleği temizle. Misafir ve oturum açmış kullanıcı aynı yerel işlemi onay panelinden başlatabilir. Yalnızca geçici harita kayıtları silinir. Uygulamayla gelen dosyalar, indirilen bölgeler, oturum ve tercihler korunur. İşlem sırasında sayfadan çıkılabilir. Platform yanıtı beklenirken ikinci işlem açılmaz. Hata sonrası aynı satırdan yeniden denenebilir. Supabase değişmedi.

**Kanıt** — Flutter 3.38.4 ile uygulama ağacı `7a0fac3e30d416e2ccd28746edfa4e3fa07129f5`. Bağımlılık kilidi, biçim ve analiz temiz. 898/898 test geçti. Arama, iptal, geri, çift dokunma, ekranı yeniden açma, gecikme ve hata yanıtları sınandı. İlk iletişim kutusu büyük metinde kelimeleri böldüğü için kaydırılabilen alt panele geçildi. İki tema ve 320 × 640 ekranda %216 yazı kontrol edildi. İncelemede engel kalmadı. Android 13.5.0 ve iOS 6.28.0 kaynaklarındaki MapLibre sorguları geçici SQLite veritabanlarında bağlı ve paylaşılan kayıtları korudu. Telefonda, TalkBack ve VoiceOver ile kontrol bekliyor. APK derlenmedi.

**Ağ** — İki OpenFreeMap adresi ve önceki yedi izin bu oturumda etkin. Koşullar ve TileJSON yanıtları HTTP 200 verdi. CityMate’in kullandığı 11 katmanın tamamı, sunucunun sunduğu 16 katman içinde yer alıyor. Linux MapLibre Native ile canlı kaynaklar ve Mersin'in uydu görüntüsü çizildi. İlk kadrajda Mersin adı görünmedi, Tarsus etiketi kesildi. Bu görsel sorun açık. Çevrimdışı şehirler için 3.000 karo ve 50 MB sınırları, uygulama kimliğini taşıyan User-Agent ve aktarım koşulları [kaynak kaydına](veri-kaynaklari.md#mersin-çevrimdışı-harita-kapsamı) eklendi. Gerçek paket boyutu ve belediye izni bekleniyor.

**Sıradaki iş** — Dört kategoride beş “Yakında” satırı kaldı. [Erişilebilirlik → Yüksek kontrast](teknik-plan.md#veri-ve-depolama) sıradaki bağımsız geliştirme.

## 30 Aralık 2026 · Mersin çevrimdışı harita kapsamı

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/b91d9937a9dc5de799fede05e40033562b403029) · [Kapsam ve ölçüm](cevrimdisi-harita.md) · [Kaynaklar](veri-kaynaklari.md#mersin-çevrimdışı-harita-kapsamı)

**Tamamlanan iş** — Mersin'in gerçek il sınırından ve sabit stilinden çevrimdışı harita gereksinimlerini çıkaran yerel denetleyici eklendi. MapLibre bölgesi 6–12 düzeylerinde 871 karo, 97 yazı aralığı, 4 simge dosyası, stil ve TileJSON ile toplam 974 kaynak bekliyor. Uygulamayla gelen 803.451 bayt yeniden sayılmıyor. Araç yalnızca Mersin'e ayrılmış bir kopyada aktarım ve dosya boyutlarını ayrı ölçüyor. Genel önbelleği, eksik bölgeyi ve bozuk kaynakları reddediyor.

**Kanıt** — Python 3.12.14 ile `tools/map` ağacı `c471358ee03c5134be7bf238bbc067cba4cd3e78` üzerinde 29/29 test geçti. 81 ilin geometrisi denetlendi. Bağımsız incelemede karo sayıları ve baytlar eşleşti. Eksik glif ölçüleri ve değişmiş stil bağlantıları için bulunan iki hata giderildi ve tekrar sınandı. MapLibre Native v6 şemasında sentetik kayıtlarla ayrı bir salt okunur deneme yapıldı. İki yerel Noto Sans aralığındaki 445 glif ve Türkçe harfler doğrulandı. Deneme arşivi depoya eklenmedi.

**Sınırlar** — OpenFreeMap ağ erişimi onaylanmadı. Ayarlar değişmedi. Dağıtıma uygun gerçek Mersin arşivi bulunmadığından indirme boyutu bilinmiyor. Belediye ulaşım verisi kullanılmadı. Çevrimdışı şehirler etkinleştirilmedi. Altı “Yakında” satırı duruyor. Flutter ve Supabase değişmedi. Mobil cihaz, gerçek aktarım ve çevrimdışı çizim sınanmadı. APK derlenmedi.

**Sıradaki bağımsız iş** — [Veri ve depolama → Önbelleği temizle](teknik-plan.md#veri-ve-depolama). İndirilmiş bölgeler, oturum ve tercihler korunacak.

## 30 Aralık 2026 · Mesafe birimi ve harita ölçeği

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/a32ea34b3a2571d18bd67f08e73578495e4ab5c6) · [7 ekran görüntüsü](kanit/2026-12-30/mesafe-birimi/README.md) · [Cihaz tercihleri](ayar-verileri.md#telefona-özgü-ayarlar)

**Kullanım** — Ayarlar → Konum ve harita → Mesafe birimi altında Kilometre veya Mil seçilir. Varsayılan kilometre. Şehir haritasının sol altındaki ölçek Sokak ve Uydu görünümlerinde seçilen birimi kullanır. Yakınlaştırıldığında metre veya fit gösterir. Harita merkezinin enlemi ve yakınlaştırması yeterlidir. Ölçek için telefonun konumu okunmaz.

**Kayıt** — Diğer görünüm ayarlarıyla aynı yöntem kullanılır. `distance_unit` bu cihazda `km` veya `mi` olarak saklanır. Başarısız yazmada önceki seçim korunur. Oturum ve ağ gerekmez. Supabase değişmedi. Önceki uygulama sürümü yeni anahtarı yok sayar.

**Yerleşim ve kontroller** — [Konum grubu](kanit/2026-12-30/konum/acik-02-konum.png), [uydu yüzeyi](kanit/2026-12-30/uydu/koyu-02-uydu.png) ve [büyük metin örneği](kanit/2026-12-30/yazi-boyutu/dar-02-onizleme.png) esas alındı. İki tema, 320 × 640 ekranda %216 yazı, yeniden açma, kayıt hatası, tekrar deneme ve çift dokunma sınandı. Ölçek harita hareketlerini engellemez. Hastane düğmesi ve hata durumunda yeniden yükleme için alan ayrıldı. Kamera hareketinde ölçek güncellenirken harita yüzeyinin yeniden kurulmadığı doğrulandı.

**Testler** — Flutter 3.38.4 ile uygulama ağacı `b524cd8975e93a19d2b630760cf5fbf60e1939fd`. Bağımlılık kilidi, biçim ve analiz temiz. İlk tam çalıştırmada konum sayfasının test ortamında cihaz deposu eksikti. Teste depoyu ekledim ve birim değişiminin konum istemediğini doğruladım. Konum testlerinin sekizi geçti. 890/890 Flutter testi ve 14/14 harita aracı testi geçti (çıkış 0). Bağımsız incelemede 81 ilde 8.748 hesap eşleşti. Linux MapLibre Native ile yedi yatay ölçümde en büyük fark 0,05 mantıksal pikselin altındaydı. Canlı karo servisi, fiziksel Android ve iOS, TalkBack, VoiceOver ve cihaz performansı doğrulanmadı. APK derlenmedi.

**Sıradaki iş** — Dört kategoride altı “Yakında” satırı kaldı. [Belediyeye gönderilen başvuru](mersin-ulasim-veri-talebi.md) için yanıt bekleniyor. Toplu taşıma katmanı kapalı. Kullanıcının önceliği uyarınca [Veri ve depolama → Çevrimdışı şehirler](teknik-plan.md#veri-ve-depolama) için 81 ilin yerel dosyaları ile Mersin karo kapsamı incelendi. Sırada Mersin paketinin indirilecek içeriğini ve boyutunu doğrulamak var.

## 30 Aralık 2026 · Mersin ulaşım izni için başvuru gönderildi

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/b70e926d28bffb2d28cdd6d91ae96b8eb2cc395f) · [Gönderilen metin](mersin-ulasim-veri-talebi.md) · [Veri kaynağı](veri-kaynaklari.md#mersin-belediye-otobüsleri--30-aralık-2026)

**Yanıt bekleniyor.** Mersin Büyükşehir Belediyesi Ulaşım Dairesi Başkanlığına saat 23.17'de (TSİ) tek e-posta gönderildi. Gmail'in Gönderilmiş klasöründe alıcı, konu ve metin doğrulandı. Teslim teyidi ve yazılı kullanım izni henüz yok. Toplu taşıma katmanı kapalı kaldı.

**Sıradaki iş** — Mevcut yazışmada belediyenin yanıtını kontrol et. Kullanım hakkı, veri erişimi, güncellik ve atıf koşullarını [teknik plana](teknik-plan.md#konum-ve-harita) göre değerlendir. Başvuruyu yeniden gönderme.

**Kontroller** — Bu adımda yalnızca belgeler güncellendi. E-posta metninin önceki sürümle aynı kaldığı, yerel bağlantılar ve dosya farkları kontrol edildi. Uygulama ve veritabanı değişmedi. APK derlenmedi.

## 30 Aralık 2026 · Tarife günleri ve başvuru hazırlığı

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/aee2f331cdc1918b80068478bd012a58b6bbfdbd) · [Tarife kontrolü](../tools/transit/README.md)

**Tarife kontrolü** — Tek komutta 1–14 hizmet günü karşılaştırılabiliyor. Arşivdeki tablolar birer kez okunuyor. Hat ve yön bazında farklı durak sayısı, sefer sayısı ve ilk/son kalkışlar hesaplanıyor. Eksik yön ayrı tutuluyor. Bozuk veri, sefer olmayan gün ve dönem dışındaki gün ayrı raporlanıyor. [GTFS yayın tarihleri kuralı](https://github.com/google/transit/blob/68a4380eff479acf29f8feaa48eb002706f1868c/gtfs/spec/en/reference.md#L953) gereği yayın aralığı takvimden genişse ek günler sefersiz sayılıyor.

**Kontroller** — Test edilen `tools/transit` ağacı `3875f60e2b8520ef317212586d2daed18fc32529`. Python 3.12.14 ve Shapely 2.2.0 ile derleme kontrolü ve 26/26 ulaşım testi geçti (çıkış 0). Yerel sentetik arşivde 100 hat, 200 yön grubu, 4.000 durak, 6.400 sefer ve 256.000 durak zamanı satırıyla 14 gün sınandı. Seçilen iki günde önceki sürümün JSON alanları ve çıkış kodları karşılaştırıldı. Bağımsız incelemede 490 tarih karşılaştırması geçti. Tek yayın tarihi ile takvim çeliştiğinde uygulanan ek kontrol araç belgesinde açıklandı. Engelleyici bulgu yok. Flutter ve cihaz testleri koşulmadı. APK derlenmedi.

## 30 Aralık 2026 · Mersin toplu taşıma verisi

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/6ffec7370e16b19449aec6eb5268374a0bdfaf70) · [Kaynak incelemesi](veri-kaynaklari.md#mersin-belediye-otobüsleri--30-aralık-2026) · [Teknik kontrolü çalıştırma](../tools/transit/README.md)

**Karar** — Toplu taşıma ayarı kapalı kaldı. Mersin'in resmî ulaşım portalına erişildi. İncelenen sayfalarda güncel bir GTFS paketi, tarife geçerlilik aralığı veya ticari kullanımı ve yeniden dağıtımı kapsayan izin doğrulanamadı. Belediye verisi uygulamaya ya da Supabase'e yüklenmedi. Dört kategoride yedi “Yakında” satırı kaldı.

**Gerçek kaynak** — Hat seçicisinde 130 hat numarası ve 257 hat-yön çifti görüldü. Yalnızca 10M'nin gidiş ve dönüşü örneklendi. İki yöndeki 81 ve 83 durak kaydı, kaynak sırasıyla kendi güzergâhlarına 100 m içinde eşleşti. İki çizgi de ters yönde reddedildi. Bu kontrol sahadaki durak yerini, seferlerin güncelliğini veya diğer hatları doğrulamıyor.

**Yerel araç** — `tools/transit` sabit saatli otobüsler için yerel GTFS arşivini denetler. Hatalı kaydın dosya ve satırını, seçilen hizmet gününün etkin seferlerini ve gece yarısını aşan kalkışları raporlar. Uygulamayla aynı Mersin sınırını kullanır. Rapor, veriyi içe aktarma veya yayın izni vermez.

**Kontroller** — Test edilen `tools/transit` ağacı `f766e094b01b8fb5ce71195f095cdedf811121fe`. Python 3.12.14 ve Shapely 2.2.0 ile derleme kontrolü, 17/17 ulaşım testi ve 1/1 coğrafya testi geçti (çıkış 0). Ayrı geçici ZIP denemesinde 100 hat, 200 güzergâh, 4.000 durak, 6.400 sefer ve 256.000 durak zamanı satırı üretildi. İki hizmet gününde beklenen 6.000 ve 400 sefer, ilk ve son kalkışlar ile dosya özeti doğrulandı. Tolerans hesabı 3.000 ayrı doğru parçasında GEOS mesafe kontrolüyle aynı sonucu verdi. Flutter, cihaz ve veritabanı testleri bu araç değişikliğinde çalıştırılmadı. APK derlenmedi.

**Bağımsız inceleme** — Engelleyici bulgu yok. Katalog ve 10M gözlemleri tekrar doğrulandı. Ayrıca 400 geometri örneği, 8 hizmet günü ve 13 eksik veya bozuk veri denemesi kontrol edildi.

**Sıradaki iş** — [Kullanım ve güncelleme koşullarını](mersin-ulasim-veri-talebi.md) belediyeden veya yayımladığı lisanslı kaynaktan doğrula. Yazışma taslağı gönderilmedi. [Teknik plandaki](teknik-plan.md#konum-ve-harita) harita entegrasyonu ve tercih kaydı bu doğrulamayı bekliyor.

## 30 Aralık 2026 · Yazı boyutu

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/1413c149c42d382ff972a8a510f368af6cd5f02b) · [12 ekran görüntüsü](kanit/2026-12-30/yazi-boyutu/README.md) · [Cihaz tercihleri](ayar-verileri.md#telefona-özgü-ayarlar)

**Kullanım** — Ayarlar → Görünüm → Yazı boyutu grubunda önizleme ve üç seçim var. Varsayılan Sistem telefonun yazı ayarını kullanır. Büyük ve Daha büyük işletim sisteminin her yazı için hesapladığı boyutu sırasıyla %10 ve %20 büyütür. Ayar hemen uygulanır ve bu cihazda `text_size` olarak saklanır. Ağ veya hesap gerekmez. Yazma başarısız olursa önceki seçim korunur ve aynı satırdan tekrar denenebilir.

**Uygulama** — `CityMateApp` metin ölçeğini uygulama kilidinin ve yönlendiricinin üzerinde bir kez uygular. Seçim değiştiğinde açık form, yazılan metin ve iletişim kutusu korunur. Harita görünümü ve yazı boyutu ayrı anahtarlarla aynı yerel kayıt yordamını kullanır. MapLibre’ın dokuz metin katmanı özgün stil değerlerinden ölçeklenir. Supabase veya mağaza değişikliği yok. Önceki sürüm ek kayıt anahtarını yok sayar.

**Yerleşim** — Mevcut gruplu ayarlar, tema seçimi ve bildirim satırları örnek alındı. 320 × 640 ekranda %180 sistem ve %20 ek büyütme birlikte denendi. Gerçek yazı tipleriyle yapılan kontrolde doğrulama adresi sıkıştı, il adları ve geri sayım kesildi. Adres ile Değiştir bağlantısı gerektiğinde alt alta gelir. Düğmeler, liste satırları ve arama alanı metne yer açar. Harf dizini kaydırılabilir. Standart incelemede engelleyici bulgu yoktu. Değişken satır yüksekliğinin son harfe atlamayı etkileme olasılığı için Zonguldak ve ardından M bölümüne geçiş hem widget testinde hem uygulama yazı tipleriyle doğrulandı.

**Kontroller** — Test edilen uygulama ağacı `9067eaf63d04a668fd20744da59ca1b841455d9a`. Flutter 3.38.4 ile bağımlılık kilidi, biçim ve analiz temiz. Tam pakette 882/882 Flutter testi, ayrıca 14/14 harita aracı testi geçti (çıkış 0). Yeniden açılış, geçersiz kayıt, çift dokunma, hatalı kayıt, işletim sistemi ölçeğindeki değişiklik, doğrusal olmayan ölçekleme, seçim semantiği, iki tema ve klavyeyle kod girişi sınandı. Geçici gezinme denemesinde on ayar kategorisi açıldı.

**Kanıt sınırı** — Mersin için üç stil dosyası MapLibre doğrulamasını geçti. Linux MapLibre Native 6.4.1 ile yerel örnek vektör karosunda Türkçe mahalle ve sokak adlarının büyüdüğü görüldü. Canlı OpenFreeMap, fiziksel Android ve iOS, TalkBack, VoiceOver ve cihaz performansı doğrulanmadı. APK derlenmedi.

**Sıradaki iş** — Görünüm kategorisinde “Yakında” kalmadı. Dört kategoride yedi satır kaldı. [Konum ve harita → Toplu taşıma katmanı](teknik-plan.md#konum-ve-harita) için önce Mersin’de kullanılabilecek güncel hat, durak, güzergâh ve sefer verisinin kaynağını ve kullanım hakkını doğrula.

## 30 Aralık 2026 · Varsayılan harita görünümü

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/1d463aacfedf624dcea59a6e63c7bf5356286325) · [Ayarlar ve Mersin önizlemeleri](kanit/2026-12-30/uydu/README.md) · [Kaynaklar, lisans ve üretim](veri-kaynaklari.md#uydu-görünümü--copernicus-sentinel-2)

**Kullanım** — Ayarlar → Görünüm altında Sokak veya Uydu seçilir. Varsayılan Sokak. Seçim bu cihazda `map_view` anahtarıyla saklanır. Kayıt hatasında önceki tercih korunur. Şehir haritasındaki tek düğme yalnız açık görünümü değiştirir. İki görünüm aynı harita yüzeyini, kamera sınırını, il maskesini ve yer işaretlerini kullanır. Açık ve koyu renkler uygulamayı izlemeye devam eder. Yeni hesap alanı veya Supabase değişikliği yok.

**Veri** — 81 il için Temmuz–Ağustos 2025 tarihli gerçek Sentinel-2 görüntüleri eklendi. Kaynak görüntülerin uygulama içindeki JPEG karşılıkları toplam 28.829.335 bayt (27,49 MiB). İl ölçeğine uygun. Çok yakın planda bina ayrıntısı sınırlı, bazı kıyılarda çekimler arası ton farkları görülebilir. Yollar ve yer adları için internet gerekir. Tam çevrimdışı şehir paketi ayrı iş.

**İnceleme** — Bağımsız denetimde 624 kaynak özeti doğrulandı. 81 il görüntüsü yerel kaynaklardan yeniden üretildi, tüm dosyalar ve coğrafi ölçüler eşleşti. İnceleme ilk bağlantı kontrolü ile vektör çizimi arasındaki kesinti riskini belirledi. İlk çizimde tam il görünüyorsa artık yer adları da sorgulanıyor. Yakın planda boş alan hata sayılmıyor. TileJSON denetimi 6 saniye, katman, çizim bildirimi ve etiket sorgusu birlikte 12 saniye ile sınırlı. Başlangıç hatası Sokak’a döndürür, kayıtlı tercihi silmez. Bağlantı yoksa Sokak da yeni karolar indiremez.

**Testler** — Uygulama ağacı `d8a7171edb8bc4c38e09bbf244837910aed1ad75`. Flutter 3.38.4 ile paket kilidi, biçim ve analiz temiz. 12 uydu ve şehir geçiş testi, 12 ayar gezinme testi ve tam Flutter paketinde 871/871 test geçti (çıkış 0). Tam koşu başlarken uygulama ağacı `ba5da14d481921a35ef2c1644685f3d828a39c9f` idi. Koşu sırasında analiz uyarısı için kamera sorgusundan önceki `mounted` denetimi eşdeğer biçimde açık yazıldı. Son ağaçta analiz, biçim, 12 ilgili test ve aşağıdaki 8 eklenti senaryosu ayrıca geçti. Flutter 81 JPEG’i açtı. İki tema, 320 × 640 ekran, %180 yazı, azaltılmış hareket, kalıcılık, kayıt hatası, geçici seçim, kamera ayarları, ağ hatası, yeniden deneme ve eski yanıt denetlendi. Harita araçları 14/14, ayrıntılı il sınırları 1/1 geçti. Coğrafya testi için hazır sanal ortam bulunmadığından Shapely ve TopoJSON geçici klasörde çalıştırıldı.

**Görsel ve platform kontrolü** — Mersin’de iki tam stil de 43 katmanla MapLibre stil doğrulamasını geçti. Linux MapLibre Native 6.4.1 ile gerçek görüntü ve il maskesi çizildi. Ayrı bir yerel vektör karosunda Türkçe mahalle ve sokak adları doğrulandı. Geçici Flutter denemesinde MapLibre eklentisinin platform benzetimiyle normal açılış, eksik etiketler, yanıt gelmemesi, yanlış katman sırası, görüntü açma hatası, sorgu hatası, gecikme ve kapatma geçti (8/8).

**Yayım öncesi** — Bulut ortamında OpenFreeMap erişimi engelli. Canlı etiketler, gerçek mobil kamera ve konum katmanı, zayıf ağ ve fiziksel cihaz performansı Android ve iOS üzerinde denenmedi. APK derlenmedi. Geri dönüş için önceki uygulama sürümü yeterli.

**Sıradaki iş** — Beş kategoride sekiz “Yakında” satırı kaldı. [Görünüm → Yazı boyutu](teknik-plan.md#görünüm) ile devam et. Mağaza yapılandırması ve cihaz kontrolleri ayrıca bekliyor.

## 30 Aralık 2026 · Açık ve koyu harita renkleri

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/5dafc43b87cb0124a24b92075e425bed172a9b6c) · [Görünüm ve il seçimi](kanit/2026-12-30/harita-renkleri/README.md) · [Ürün kararı](urun-gereksinimleri.md#harita-renkleri)

**Karar** — Kullanıcının son isteğiyle bağımsız harita temaları kapsamdan çıkarıldı. Açık ve koyu harita renkleri aynen korundu. Sistem, uygulamanın telefon görünümünü izlemesini sağlar. Ayarlar → Görünüm içindeki ilgili “Yakında” satırı ve ilk açılıştaki Premium vaadi kaldırıldı. Önceden tanımlanmış üç özel palet ve harita bileşeninin ayrı renk parametresi kaldırıldı. İl seçimi, kategori renkleri ve il maskesi değişmedi.

**Veri** — Uygulama görünümü cihazda `theme_mode` anahtarında tutulur. Özel tema denemesi GitHub’a gönderilmeden kaldırıldı. İzole yerel göç geri alındı. Önceki Premium işlevi, göç geçmişi ve boş test veritabanı doğrulandı. Premium sunucu testi geçti. Bu değişiklik için uzak göç veya işlev dağıtımı gerekmiyor.

**Kontroller** — Uygulama ağacı `afeb7ddbc84ac156bf9765a4027906395eaa4a40`. Flutter 3.38.4 ile paket kilidi, biçim ve analiz temiz. 64 odak testi ve 11 harita stili testi geçti. Tam pakette 855/855 Flutter testi geçti (çıkış 0). Önceki 881 testle fark, çıkarılan üç paletin stil ve maske senaryolarından ve üç seçim testinin tek testte birleştirilmesinden kaynaklanıyor. Standart kod incelemesinde engel bulunmadı.

**Görsel kontrol** — Görünüm ve il seçimi sayfalarının açık ve koyu ekran görüntüleri alındı. Sistem ayarında telefonun teması değiştiğinde Flutter aynı harita yüzeyini ve başlangıç kamerasını korudu. Mersin için her iki stil belgesi de 42 katmanla `@maplibre/maplibre-gl-style-spec` 27.7.0 doğrulamasını geçti. Fiziksel cihazda MapLibre çizimi ve performans ölçülmedi. APK derlenmedi. Geri dönüş için önceki uygulama sürümü yeterli.

**Sıradaki iş** — Beş kategoride dokuz “Yakında” satırı kaldı. [Varsayılan harita görünümü](teknik-plan.md#görünüm) Sokak ve Uydu seçimini kapsıyor. Önce gerçek uydu kaynağının lisansını ve erişimini doğrula. Önceki mağaza kurulumu ve cihaz denemeleri ayrıca bekliyor.

## 30 Aralık 2026 · Satın alımları geri yükle

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/a93a902d3ee3adbe7de03b57e2832b04d18da3d2) · [Altı ekran ve deneme](kanit/2026-12-30/geri-yukleme/README.md) · [Veri envanteri](ayar-verileri.md) · [Kurulum ve eksikler](supabase-kurulum.md#3k-satın-alımları-geri-yükleme)

**Kapsam** — Ayarlar → Abonelik ve ödeme. Premium kartının altında tek satır var. Mağaza ürünleri tanımlıysa kullanıcı dokunduğunda Android'de Google Play Billing 8.3.0, iOS 15 ve üzerinde StoreKit 2 mevcut abonelikleri sorgular. Satın alma başlatılmaz. Hazır olmayan mağaza için açık bilgi gösterilir. Hesap değişimi, iptal, bekleyen işlem, boş sonuç ve doğrulama hatasında başarı bildirilmez.

**Hesap bağı** — `purchase_restore.dart` işlemi açan oturumu korur. `restore-purchases` sunucuda Google Play Developer API veya App Store Server API yanıtını denetler. [Göç](../supabase/migrations/20261230171513_premium_restore.sql) hesap kimliğini, girişim süresini ve son oturumu denetler. İşlem kimliklerinin özeti tutulur. Ham mağaza kanıtları veritabanına veya dışa aktarıma girmez. İstemci hak yazamaz. Kart doğrulanmış aktif erişimi tekrar okuyunca işlem başarılı görünür.

**Yerel kanıt** — Flutter, Edge istemcisi, HTTP işlevi, oturum ve veritabanı birlikte çalıştırıldı. Gerçek mağaza yerine denetimli test yanıtları kullanıldı. Boş sonuç üyelik vermedi. Eşleşen satın alım sonrası erişim yenilendi ve yeni oturumda korundu. İkinci hesap ücretsiz kaldı. Aynı işlem, başka hesap, iki eşzamanlı istek, yetkisiz yazma, geciken yanıt, ikinci faktör ve silme sınandı.

**Uygulama** — Test edilen uygulama ağacı `aa427be0c406bbaf294ec5983d617c7fa76609c0` tam pakette 881/881 Flutter testini geçti (çıkış 0). Biçim, bağımlılık kilidi ve Flutter analizi temiz. Kotlin kaynakları gerçek Billing 8.3.0 kitaplığı ve geçici Android kaynak tanımıyla bağımsız derlendi. Swift sözdizimi kontrol edildi.

**İnceleme** — İlk bağımsız denetim erken sona eren Play dönemini, bir arada gelen iade ve plan değişikliklerini ve bağımsız hakların mağaza erişimini gölgelemesini işaretledi. Son sürüm doğrulanmış işlemleri tek işlemde uzlaştırır. Geçersizleşen eski referanslar yeniden erişim vermez. `effective_premium` görünümü etkin bağımsız haklar ile mağaza dönemlerini birlikte değerlendirir. Premium kartı ve bildirim kanalları aynı kaynağı okur. İkinci bağımsız incelemede üç düzeltme de doğrulandı.

**Sunucu** — Son göçle yerel geri yükleme, Premium, bildirim ve sessiz saat testleri geçti. Edge ve dört mağaza yanıtı testi başarılı. Değişiklikten sonra Flutter ile yerel sunucu denemesi tekrarlandı. Deno 2.9.10 ile kilitli bağımlılıklarda tür denetimi, biçim kontrolü ve lint temiz. Yerel SQL denetimleri geçti. Geçici hesap, oturum, geri yükleme girişimi ve satın alım kayıtları temizlendi.

**Açık koşullar** — Canlı göç veya işlev dağıtımı, gerçek ödeme ve APK derlemesi yapılmadı. Üretim mağaza ürünleri, yetkileri, ilk satışta hesap bağlama, yenileme ve iadeler için sürekli mağaza bildirimleri bağlı değil. Gerçek Play test kanalı, App Store test ortamı, Xcode ve fiziksel cihaz doğrulaması bekliyor. Kurulum tamamlanmadan gerçek satın alım geri yüklenemez. Geri dönüşte mağaza erişimini sunucuda kapat, kayıtlı hakları koru.

**Sıradaki iş** — [Harita teması](teknik-plan.md#görünüm). Beş kategoride 10 “Yakında” satırı kaldı. Mağaza doğrulaması için bekleyen dış koşullar yukarıda ayrı izlendi.

## 30 Aralık 2026 · CityMate Premium erişimi

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/22000de159c45cfbd8d2eb4d74706c82bd84a448) · [Sekiz ekran ve deneme](kanit/2026-12-30/premium/README.md) · [Veri envanteri](ayar-verileri.md) · [Kurulum](supabase-kurulum.md#3j-premium-erişimi)

**Kapsam** — Ayarlar → Abonelik ve ödeme. `premium_section.dart` içindeki kıyı görselli kart sabit “Ücretsiz” yazısının yerini aldı. Sunucu ücretsiz, planlanmış, aktif, süresi dolmuş ve geri alınmış erişimi ayırır. Ekran ilgili tarihleri cihazın saat diliminde gösterir. Aktif hesaplar doğrudan fiyat ve menü bildirimi tercihlerine geçebilir. Misafirde giriş, okuma hatasında tekrar deneme sunulur.

**Veri** — [Göç](../supabase/migrations/20261230165231_premium_status.sql) oturum sahibinin var olan hakkını okur. Erişim başlangıçta açılır, bitiş anında kapanır. Geri alma önceliklidir. Flutter tarafında `premium_repository.dart`, `premium_access.dart` ve `premium_access_provider.dart` oturumu, sunucu saatini ve uygulamaya dönüşü denetler. `account_export.dart` aynı sunucu anına ait üyelik ve bildirim tercihlerini alır. Eski sunucular için önceki veri aktarım yolu korunur.

**Doğrulama** — İki geçici hesapla yerel Supabase’de beş durum, zaman sınırları, yetkiler, kayıt onayı, iki adımlı doğrulama, yeniden giriş ve hesap silme sınandı. Flutter ekranında fiyat ve menü takibine anlık bildirim seçildi, yeni oturumda korundu. İkinci hesap ücretsiz kaldı. Erişim geri alındığında sunucu gönderimi engelledi. Gecikmiş yanıtın eski hesap için süre takibi başlatabildiğini bir ekran testi saptadı. Oturumu yanıttan sonra da kontrol edip zamanlayıcıyı kapatan düzeltmeyle test geçti.

**İnceleme** — Bağımsız denetimde, fiyat takibi sayfası açıkken üyeliğin süresi dolduğunda anahtarların etkin kalabildiği görüldü. Hata testte tekrarlandı. Sayfa artık süre değişiminde ve ön plana dönüşte kanal durumunu yeniden alıyor. İlgili 20 ekran testi geçti ve ikinci inceleme bulguyu kapattı. Son yerel denemede beş durumun her biri için JSON dosyası kaydedildi. Üyelik ve bildirim alanları aynı sonucu verdi. Sistem dosya seçicisi testte taklit edildi.

**Son kontrol** — Uygulama ağacı `0aee1b7bfaeadfa32154768053ffb3df02f7462f` tam pakette 860/860 Flutter testini geçti (çıkış 0). Biçim kontrolü, analiz ve bağımlılık kilidi temiz. Yerel Supabase’de Premium ve veri aktarım testleri, SQL denetimi ve bağımsız Premium kontrolü geçti. Yerel yığında geçici hesap, oturum ve Premium hakkı kalmadı. RLS açık.

**Yayım sınırları** — Mağaza satın alma SDK’sı, doğrulanmış ürün kimlikleri ve işlem doğrulayıcısı bu projeye henüz bağlanmamış. Tanıtımdaki fiyatlar mağaza fiyatı olarak kullanılmadı. Mağaza satın alma, deneme başlatma ve geri yükleme açık değil. Fiziksel cihaz, gerçek ödeme veya gerçek bildirim iletimi denenmedi. APK derlenmedi. Canlı Supabase değiştirilmedi. Göç uygulanmayan sunucuda Premium durumu doğrulanamaz. Önceki uygulamaya dönmek hak kayıtlarını değiştirmez.

**Sıradaki iş** — [Satın alımları geri yükle](teknik-plan.md#abonelik-ve-ödeme). Altı kategoride 11 “Yakında” satırı kaldı. Mağaza ve sunucu doğrulama gereksinimleri teknik planda. Gerçek satın alma, üretim değişikliği ve mağazaya gönderim ayrı onay gerektirir.

## 30 Aralık 2026 · Sessiz saatler

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/959843363ffde60442c1555cef0a0d36ce235027) · [Yedi ekran ve deneme adımları](kanit/2026-12-30/sessiz-saatler/README.md) · [Veri envanteri](ayar-verileri.md) · [Kurulum](supabase-kurulum.md#3i-sessiz-saatler)

**Kapsam** — Ayarlar → Bildirimler → Sessiz saatler. Bildirimler içinde “Yakında” kalmadı. Tek anahtar ve Kaydet düğmesi, 24 saatlik seçici, açık ve koyu temada ay ve güneş simgeleri. Saatler hesapta kapalı başlar. Öneri Türkiye saatiyle 22:00–08:00. Cihazın dilimi farklıysa kullanıcı seçebilir. Seyahat, kayıtlı saat dilimini değiştirmez. Uygulama konum izni istemez.

**Veri** — `quiet_hours_page.dart`, `quiet_hours.dart`, bildirim denetleyicisi ve deposu, Android ve iOS saat dilimi bağlantısı ile [veritabanı göçü](../supabase/migrations/20261230161300_quiet_hours.sql) eklendi veya güncellendi. Saat aralığı sunucuda başlangıç dahil, bitiş hariç uygulanır. Kapatma saatleri silmez. Kanal tercihleri, pazarlama rızası ve elle başlatılan test bağımsızdır. Yazma yanıtı kaybolursa uygulama hesabı tekrar okur. Doğrulama yapılamazsa taslak ekranda kalır.

**Yerel kanıt** — Gerçek Flutter ekranından yerel Supabase’e 22:45–08:00 ve Berlin kaydedildi. Yeni oturum ve JSON aktarımı aynı değerleri verdi. Diğer hesap etkilenmedi. Testte cihaz saat dilimi benzetildi. Sunucuda gece yarısı, gündüz aralığı, yaz saati geçişleri, iki adımlı doğrulama, geçersiz girdiler ve kayıt silme kontrol edildi. Dar ekran ve büyük yazı, eşit saatler, değişen oturum ve bağlantı hatası ekran testlerinden geçti.

**İnceleme** — Bağımsız incelemede, yazma yanıtıyla birlikte doğrulama okuması da kaybolduğunda eski ayarın kesin görünmesi saptandı. Durum artık “Doğrulanamadı” olarak gösteriliyor. Kullanıcı sayfayı yeniden açtığında bile önceki değer sunucuya tekrar yazılabiliyor. Hata düzeltmeden önce testte üretildi. Düzeltmeden sonra 19 hedefli test geçti, ikinci incelemede bulgu kapandı. Yerel yığında geçici hesap, oturum ve saat kaydı kalmadı. RLS açık.

**Son kontrol** — Uygulama ağacı `65ec4120431a28cefa7a8a6cfc49aaf4e925d50e` için 842/842 Flutter testi geçti (çıkış 0). Bağımlılık kilidi değişmedi. Biçim kontrolü ve Flutter analizi temiz. İlk tam tur bağlantı hatasının düzeltmesi için durduruldu ve son kodla baştan çalıştırıldı. Yerel Supabase’de hem kanal hem sessiz saat testleri geçti.

**Sınırlar** — Kotlin kaynakları geçici kaynak tanımıyla bağımsız derlendi. Swift sözdizimi incelendi. Fiziksel Android ve iPhone, Xcode ve gerçek uzaktan bildirim, e-posta ve SMS gönderimi sınanmadı. APK derlenmedi. Uzak Supabase’e göç uygulanmadı. Önceki sunucuda sessiz saatler kaydedilemez. İstemci geri alınırsa sunucudaki ayar ve karar korunur.

**Sıradaki iş** — [CityMate Premium](teknik-plan.md#abonelik-ve-ödeme). Altı kategoride 12 “Yakında” satırı kaldı. Önce sunucudaki Premium hakkını ve mağaza yapılandırmasını kontrol et. Gerçek ödeme, mağazaya gönderim ve üretim değişikliği ayrı onay gerektirir.

## 30 Aralık 2026 · Bildirim türleri ve yerel test

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/7fb7bef72d8451c616fcd8f2f1df0a120bde031c) · [APK’da deneme ve yedi ekran](kanit/2026-12-30/bildirimler/README.md) · [Veri envanteri](ayar-verileri.md) · [Kurulum](supabase-kurulum.md#3h-bildirim-türleri)

**Cihaz testi** — Ayarlar → Bildirimler → Test bildirimi gönder. Kullanıcı dokunduğunda izin denetlenir. Android’de Test bildirimleri kanalı, iOS’ta yerel bildirim isteği kullanılır. Giriş, yeni göç veya uzak bildirim sağlayıcısı gerekmez. İzin ya da kanal kapalıysa sistem ayarlarına geçilebilir. İşletim sisteminin isteği kabul etmesi bildirimin görüldüğünü kanıtlamaz.

**Hesap tercihleri** — Randevu, işletme duyurusu, yorum yanıtı, nöbetçi eczane ve Premium fiyat/menü takibi için anlık bildirim, e-posta ve SMS seçimleri sunucuda. Doğrulanmış hedefler ve Premium hakkı hem kaydetme hem gönderim kararı sırasında denetlenir. Pazarlama rızası ve cihaz izni ayrı kalır. Geçerli tercihler hesap kopyasında da yer alır.

**Kontrol** — Flutter yerel Supabase’e bağlandı. Yorum yanıtlarında anlık bildirim kapatılıp e-posta açıldı. Yeni oturumda değerler, sunucunun kararı ve dışa aktarım aynıydı. İkinci hesabın seçimleri değişmedi. Bağımsız incelemede 19 bildirim testi ve yerel SQL denetimi geçti. İki tabloda RLS açık. Test sonunda kullanıcı, oturum, doğrulayıcı, onay, tercih ve Premium hakkı sayıları ayrı ayrı sıfırdı.

**Son kontrol** — Uygulama ağacı `81b735f8ebcc42b909c49901123e1ec96c5b9343` tam pakette 828/828 Flutter testini geçti (çıkış 0). İncelemede sunucudan yanıt alınamadığında kaydın başarısız olduğu varsayımı saptandı. Yeni test bu hatayı üretti. Yalnız bu metin ve testi güncellendikten sonra `40dfc8bc0d34f97711c30d72b8ce607d18c577b4` ağacında bildirim ve ayarlar gezintisi için 27/27 test geçti (çıkış 0). Flutter analizi, biçim ve çevrimdışı bağımlılık kilidi kontrolü temiz. Paket kilidi değişmedi.

**Sınırlar** — Android Kotlin 2.4.0 kaynakları ayrı derlendi. Simge AAPT2 ile denetlendi, bağımsız Kotlin derlemesinde kaynak kimliği için geçici bir tanım kullanıldı. Swift sözdizimi denetlendi. Flutter testinde telefonun yanıtı benzetildi. Gerçek Android ve iPhone bildirimi, iOS derlemesi ve kanal ayarlarına dönüş cihazda doğrulanacak. Canlı Supabase göçü, uzak gönderim, SMS, e-posta ve gerçek mağaza hak doğrulaması yapılmadı. APK derlenmedi. Geri dönüşte önceki uygulama sürümüne dön, sunucudaki seçimleri koru.

**Sıradaki iş** — [Sessiz saatler](teknik-plan.md#bildirimler). Yedi kategoride 13 ayar bekliyor. Saat dilimini, gece yarısını geçen aralıkları ve sunucunun gönderim kararını test et. Kullanıcının elle başlattığı testi ayrı tut.

## 30 Aralık 2026 · Verilerimi indir

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/c8b6a384e3d4050b79caeeff2c396456b94ddbf9) · [Yedi ekran ve dosya kapsamı](kanit/2026-12-30/verilerimi-indir/README.md) · [Veri envanteri](ayar-verileri.md) · [Kurulum ve cihaz kontrolü](supabase-kurulum.md#3g-verilerimi-indir)

**Teslim** — Gizlilik ve güvenlik → Verilerimi indir ekranından hesap sahibi kendi verilerini UTF-8 JSON dosyası olarak kaydedebilir. Tek düğme, Android’de belge oluşturmayı ve iOS’ta klasör seçimini başlatır. KVKK iletişim adresi korundu. Konum geçmişi, parola, oturum belirteci, doğrulayıcı sırrı ve başka hesapların kimlikleri dışarıda kaldı. Fotoğraf varsa PNG olarak dosyaya gömülür. Sunucuda arşiv tutulmaz. Kullanıcının seçtiği hedefte dosya şifrelenmemiştir.

**Veri ve oturum** — Yerel Supabase’de iki ayrı hesap, kayıt onayları, ikinci doğrulama, kapatılmış oturum, alan sınırları ve 10.021 onayın son sayfası doğrulandı. Açık ve koyu temada gerçek RPC’lerle alınan veriler test dosyasına yazıldı. Dosya yeniden açılıp fotoğraf, oturumlar, onaylar, yorum, konum tercihi ve 21 engel kontrol edildi. İptal, yazma hatası ve tekrar deneme de geçti. Son ölçümde test hesapları, oturumlar, doğrulayıcılar, onaylar, konum tercihleri, işletmeler, yorumlar ve engeller sıfırdı.

**İnceleme** — Bağımsız kontrolde yavaş dosya sağlayıcısına bekleme öncesinde veri verildiği saptandı. Yeni testle önce hata üretildi. Artık yazıcı hazır olduğunda tek kullanımlık istekle içeriği alıyor. Uygulama açık ekranı, kilidi ve sunucu oturumunu teslimden hemen önce doğruluyor. İlgili test bağımsız olarak da geçti. İşletim sistemine teslimden sonraki yazım geri alınamaz.

**Son kontrol** — Uygulama ağacı `82acabdf5f84b4728aec33bc6a70dd7c619c57f5`. 11 veri aktarımı ve 6 ekran testi dahil 809/809 Flutter testi geçti (çıkış 0). Flutter analizi, biçim kontrolü, bağımlılık kilidinin çevrimdışı doğrulaması ve yerel SQL denetimi temiz. Paket kilidi değişmedi.

**Sınırlar** — Telefon seçicileri Flutter testlerinde benzetildi. Android kaynakları Kotlin 2.4.0 ile derlendi. Swift için yalnız sözdizimi kontrol edildi. Fiziksel Android, iPhone ve iCloud akışı bekliyor. Sayfalar arasında toplamları değiştirmeyen eşzamanlı güncellemeler saptanamayabilir. Hedef Supabase projesine göç uygulanmadı. APK derlenmedi. Geri dönüşte önceki uygulama sürümüne dönülebilir. Veri tablosu değişmedi.

**Sıradaki iş** — [Bildirim türleri](teknik-plan.md#ayarlardaki-yakında-seçenekleri). Gizlilik ve güvenlikte bekleyen satır kalmadı. Diğer yedi kategoride 14 satır var. Pazarlama rızasını hizmet bildirimlerinden ayrı tut. Tercihlerin sunucuda kaydedildiğini ve gönderim kararına yansıdığını iki hesapla doğrula. Gerçek gönderim başlatma.

## 30 Aralık 2026 · Engellenenler

[Önceki kayıt ve koyu tema](https://github.com/can4hmet/citymate/commit/c94b49a821d39784eb6ec478d7ef848ea11b587c) · [Sekiz ekran](kanit/2026-12-30/engellenenler/README.md) · [Veri envanteri](ayar-verileri.md) · [Kurulum](supabase-kurulum.md#3f-engellenenler)

**Teslim** — Gizlilik ve güvenlik → Engellenenler hesabın engellerini listeler ve kaldırır. Engel, yayındaki işletme kartından veya yorumun üç nokta düğmesinden başlatılır. İşletme engeli aramayı, listeyi, harita işaretini ve o işletmenin yorumlarını etkiler. Yazar engeli aynı kişinin tüm işletmelerdeki yorumlarını gizler. Özel hesap bilgileri aramaya açılmadı. Arama ilk sayfanın ötesindeki kayıtları da bulur. Harita yüklenmiş sayfaları gösterir.

**Denetim** — Yerel Supabase ve Flutter test yüzeyinde arama, iki engel, uygulamadan çıkış, yeni oturumda okuma, iki engeli kaldırma ve işletmeyi yeniden açma geçti. İlk denemede kapalı rotanın harita işaretinin güncellenmesi beklendi. Görünür liste ve haritaya dönerek sonuçlar ayrı ayrı doğrulandı. Bağımsız incelemede 23 Flutter testi ve iki hesaplı sunucu kontrolü geçti. İncelemede bulunan Türkçe arama ve diğer cihazda engellenmiş işletmenin açık kartı için hatalar önce testle üretildi. Düzeltmelerden sonra aramada Türkçe karakter ve fazla boşluk kontrolleri, kartta başarı, eskimiş kayıt ve bağlantı hatası senaryoları geçti.

**Son kontrol** — Uygulama ağacı `583948001e270a9942184660888b7716f652490d`. Son düzeltmelerle tam pakette 792/792 Flutter testi geçti (çıkış 0). 11 harita stili testi geçti. Flutter analizi, değişen Dart dosyalarının biçim kontrolü ve bağımlılık kilidinin çevrimdışı doğrulaması temiz. Paket kilidi değişmedi.

**Kayıtlar** — Yerel veritabanı denetimi ikinci adım, iptal edilmiş oturum, hesap yalıtımı, sayfalama, yayından çekme ve hesap silmeyi kapsıyor. Üç yeni tabloda RLS açık, şema denetimi temiz. Son ölçümde kullanıcı, oturum, ikinci doğrulayıcı, işletme, yorum ve engel sayıları ayrı ayrı sıfırdı.

**Sınırlar** — Mersin hastaneleri için kaynaklara erişim sınırlı kaldı. Lisans ve koordinat doğrulanamadığından gerçek içerik eklenmedi. Testler geçici kayıtlarla yapıldı. Veri olmadan hastane düğmesi ve işaretler görünmez. Canlı Supabase’e göç uygulanmadı. Yayım öncesinde göç, doğrulanmış ilk yayın ve fiziksel telefonda MapLibre çizimi gerekiyor. APK derlenmedi. Geri dönüşte uygulamayı önceki sürüme al, kullanıcı engellerini koru.

**Sıradaki iş** — [Verilerimi indir](teknik-plan.md#ayarlardaki-yakında-seçenekleri). Bekleyen 15 ayar var. Sunucuda yalnızca oturum sahibinin verilerini kapsayan dışa aktarımı hazırla. Başka bir hesabın özel bilgilerini, erişim anahtarlarını ve ikinci adım sırlarını dışarıda tut. İlk gerçek hastane yayımı [kaynak ve izin doğrulamasını](teknik-plan.md#engellenenler-için-ilk-gerçek-hedef) bekliyor.

## 30 Aralık 2026 · Daha aydınlık koyu tema

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/f79812a51da921eb1135850a14452b6ef7880256) · [Sekiz ekranın önceki ve yeni görünümü](kanit/2026-12-30/koyu-tema/README.md) · [Palet](urun-gereksinimleri.md#renk-paleti--koyu-tema-açık-temanın-tersi)

**Teslim** — Koyu tema mavi-gri bir sayfa zemini, ayrı kart ve form yüzeyleri, daha açık metinler ve bağlantılar kullanıyor. Giriş ve Ayarlar aynı yumuşak mavi ışığı paylaşıyor. Profilin mavi çerçevesi, ana düğmeler ve kategori renkleri korundu. Şehir seçimi ve varsayılan koyu harita da aydınlatıldı. Açık temanın sekiz karşılaştırma görüntüsü, önceki sürümden alınan görüntülerle bayt düzeyinde aynı.

**Denetim** — Son uygulama ağacı `dc2226155a34d6946d711f8b8210531146e87acc`. 134 hedefli test ve son inceleme sonrasında 22 ilk açılış testi geçti. İlk tam koşu sırasında güncellenen plan işareti testi eski renkle 2,47:1 ölçtü. Düzeltilmiş işaret 6,17:1. Son uygulamada Flutter analizi ve biçim temiz. Güncel kodla baştan çalıştırılan tam pakette 768/768 Flutter testi geçti. Örnek profil yerel Supabase’den okundu, ardından test hesabı silindi.

**Sınırlar** — Görseller Flutter test yüzeyinden alındı. Fiziksel telefondaki parlaklık ve gerçek MapLibre sokak görüntüsü ayrıca doğrulanacak. APK derlenmedi. Geri dönüşte bu tema değişikliğini geri al. Veritabanı değişikliği yok.

**Sıradaki iş** — [Engellenenler](teknik-plan.md#engellenenler-için-ilk-gerçek-hedef). Gerçek hastane kaydının kaynak ve lisans kontrolü için gereken alan adlarına ağ izni verilmedi. Yalnızca yerel testlerde geçici kayıt kullan. Yayım verisi ekleme.

## 30 Aralık 2026 · Ayar verileri ve son test

[Doğrulanan uygulama sürümü](https://github.com/can4hmet/citymate/commit/90d950ce9380605bfa1ef9acf6c7b4636f50589f) · [Hangi veri nerede saklanıyor?](ayar-verileri.md) · [Ayarlar sırası](teknik-plan.md#ayarlardaki-yakında-seçenekleri)

**Sonuç** — Oturum açık cihazlar, iki adımlı doğrulama, uygulama kilidi ve konum tercihleri geliştirme dalında. Son uygulama ağacında 758/758 Flutter testi geçti. Kilitli bağımlılıklar çevrimdışı doğrulandı. Paket kilidi değişmedi. Flutter analizi temiz. Yerel veritabanında her üç ayar tablosunda RLS açık. Konum tablosunda yalnız hesap kimliği ve gösterim tercihi var. Son ölçümde test kullanıcısı, oturum, ikinci doğrulayıcı veya tercih kaydı kalmadı.

**Sınırlar** — Hedef Supabase projesine göç, TOTP ayarı veya telefon işlevi yayımlanmadı. Fiziksel cihaz, gerçek SMS ve dış sağlayıcı testleri açık. APK derlenmedi. Bu kayıt yalnız çalışma belgelerini günceller.

**Sıradaki iş** — 16 satır bekliyor. [Engellenenler için ilk gerçek hedef](teknik-plan.md#engellenenler-için-ilk-gerçek-hedef) üzerinde devam et. Depoda kullanılabilir bir işletme kataloğu veya yayımlanmış yorum yok. Mersin pilotunda kullanım hakkı ve güncelliği doğrulanmış bir işletme kaydıyla başla. Özel hesapları aranabilir hale getirme. Engelleme ve kaldırma gerçekten çalışana kadar bu satırı açık tut.

## 30 Aralık 2026 · Konum tercihleri

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/5fc8a5b7d694cd4dd58d893a3f7f1cc7cd9cea1c) · [Dört Flutter görüntüsü](kanit/2026-12-30/konum/README.md) · [Veritabanı ve yayım](supabase-kurulum.md#3e-konum-tercihleri)

**Teslim** — Gizlilik ve güvenlik → Konum tercihleri ile Konum ve harita → Konum izni aynı sayfaya açılır. Hesap tercihi yerel Supabase’e, misafir tercihi telefona yazılır. MapLibre yalnız tercih açık, cihaz izni ve servisi uygun, harita görünür ve uygulama kilitsizken konum noktasını gösterir. Başlangıçta kapalıdır. Konum geçmişi, koordinat ve izin durumu sunucuda tutulmaz.

**Denetim** — Flutter üzerinden geçici hesap açıldı, tercih kaydedildi, yeni oturumda okundu ve kapatıldı. Sunucu değeri ayrıca okundu. İki hesap, yetkisiz ve iptal edilmiş oturum, AAL1/AAL2 ve silme denetimleri bağımsız olarak tekrarlandı. Deneme verileri temizlendi. İncelemeden sonra Android yaklaşık konum izni, kayıt sırasında sayfadan çıkış ve misafir yazma hatası düzeltildi. Uygulama ağacı `396377d0527c9c08f46a6c870340c52abb2017e2`. Flutter analizi, biçim, Android ve iOS yapılandırma denetimleri ile MainActivity Kotlin derlemesi geçti. Son ağaçta 136/136 hedefli Flutter testi ve bağımsız 7/7 konum testi geçti.

**Yayım** — Göç yalnızca yerel Supabase’e uygulandı. Telefonun izin yanıtları testte benzetildi. Android ve iPhone üzerinde yaklaşık ve hassas izinler, ayarlardan dönüş ve gerçek harita noktası sınanacak. Geri dönüş için istemci değişikliğini geri al, hesap tercihlerini koru. APK derlenmedi.

**Sıradaki iş** — [Ayarlar sırasına](teknik-plan.md#ayarlardaki-yakında-seçenekleri) göre Engellenenler. Kullanıcı ve işletme engellerini hesapta sakla, erişimi sunucuda uygula ve engeli kaldırmayı sına. Bekleyen 16 satır var.

## 30 Aralık 2026 · Uygulama kilidi

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/734b8fda213a0ec3b9bb7529cbaccf1183da2dd0) · [Dört Flutter görüntüsü ve telefon denetimleri](kanit/2026-12-30/uygulama-kilidi/README.md)

**Teslim** — Gizlilik ve güvenlik → Hesap güvenliği altında tek anahtar var. Açma ve kapama cihaz doğrulaması ister. Soğuk açılışta, uygulama odağı kaybolduğunda ve güvenli depo okunamadığında tüm rotalar kapanır. Başarılı doğrulama aynı sayfaya döner. Cihazın kilit tercihi Android güvenli deposunda veya iOS Anahtar Zinciri’nde saklanır. Sunucuya PIN, biyometrik bilgi veya cihaz kilidi ayarı gitmez.

**Denetim** — Uygulama ağacı `69f50bc0d901a264683760c9e5b73fda81bfceab`. Flutter analizi ve biçim denetimi temiz. 11 mantık ve 6 ekran testi dahil 744/744 Flutter testi geçti. Bağımsız incelemede açılışla birlikte 21 Flutter ve 2 platform yapılandırma testi geçti. Kilitliyken geri hareketi, erişilebilirlik, odak, uygulama değişimi, gecikmiş yanıtlar ve hatalı kayıt sınandı.

**Yayım** — Platform doğrulaması testlerde benzetildi. Android ve iPhone üzerinde gerçek biyometri, PIN, arka plan önizlemesi ve özellikle Android 7–9’da PIN penceresinin ayrı etkinlik açtığı durumlar bekliyor. Geri dönüş için bu değişikliği geri al. Sunucu şeması değişmedi. APK derlenmedi.

**Sıradaki iş** — [Ayarlar sırasına](teknik-plan.md#ayarlardaki-yakında-seçenekleri) göre Konum tercihleri. Haritada gösterim tercihini kaydet, cihaz iznini ayrıca denetle. Bekleyen 17 satır var.

## 30 Aralık 2026 · İki adımlı doğrulama ve yedek cihaz

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/f278a2d0cde86d41355929a3fbee88fb4fbcffcf) · [Sekiz Flutter görüntüsü](kanit/2026-12-30/iki-adim/README.md) · [Yayım ve sunucu denetimi](supabase-kurulum.md#3d-iki-adımlı-doğrulama)

**Teslim** — Gizlilik ve güvenlik → İki adımlı doğrulama. TOTP kaydı ve doğrulaması Supabase Auth üzerinden yapılır. İkinci doğrulayıcı ayrı bir anahtarla kurulur. Yeni giriş, kayıtlı oturum ve şifre sıfırlamada ikinci adım önceliklidir. Kayıp cihazın yerine önceden doğrulanmış yedekle girilebilir. Profil ve onay verileri, hesap silme, telefon değişikliği ve oturum listesi sunucuda da korunur. İkinci doğrulayıcı isteğe bağlıdır. Yedeksiz cihaz kaybında kod olmadan hesap açılmaz.

**Denetim** — İlk uygulama ağacında (`529106a41576e64e0111222c5d66feab27cc8631`) tam Flutter paketinde 726/726 test geçti. Bağımsız incelemede doğrulayıcı kaldırma onayı açıkken listenin değişebildiği görüldü. Son ağaçta (`99893662934f5e380a48de331ef9699956427757`) kayıtlar farklıysa yeni onay gerekir. 54/54 hedefli test, Dart biçimi, Flutter analizi ve telefon işlevinin TypeScript denetimi geçti. Yerel Auth ve Flutter ile ana ve yedek doğrulayıcı kurulumu, yeniden giriş, yedek kullanımı, eski listeyle kaldırmanın reddi ve devre dışı bırakma sınandı. Sunucu denetimi bağımsız çalıştırıldı. Test hesapları temizlendi.

**Yayım** — Yalnız yerel Supabase değişti. Hedef projede göç, telefon işlevi ve TOTP ayarları gerekiyor. Gerçek cihazda karekod taraması ve platforma özgü girişler ayrıca doğrulanacak. Gizli kurulum verileri veya kodlar galeriye konmadı. Dal `dev/cloud-readiness`. Kullanıcı istemeden APK derleme.

**Sıradaki iş** — [Ayarlar sırasına](teknik-plan.md#ayarlardaki-yakında-seçenekleri) göre Uygulama kilidi. Cihazın biyometrisini veya sistem PIN/parolasını kullan, parola oluşturma ya da sunucuya gönderme. Başlangıçta ve arka planda tüm rotaları koru. Bekleyen 18 satır var.

## 30 Aralık 2026 · Oturum açık cihazlar

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/24f1e516e9f2cb6602fc006ae7d8864ddb28de4e) · [Sekiz Flutter görüntüsü](kanit/2026-12-30/oturumlar/README.md) · [Sunucu kurulumu](supabase-kurulum.md#3c-oturum-açık-cihazlar)

**Teslim** — Hesabım’daki son bekleyen satır açıldı. Liste, Supabase Auth oturumlarını kullanıcı ve güncel oturum kontrolüyle sayfalar. Başlangıç ve varsa yenilenme saati yerel saatle gösterilir. Platform yalnız Android veya iOS olarak bildirilmişse görünür. Onaylı çıkış diğer tüm oturumları birlikte kapatır. Uygulama başarıyı sunucudan tekrar kontrol eder. Oturumlar için cihazda ikinci bir liste saklanmaz.

**Denetim** — Test edilen uygulama ağacı `4d2ad7dd0e013f946f0084304e6ed5e3c21a093c`. Dart biçimi ve statik analiz temiz. Tam Flutter paketinde 711/711 test geçti. Yerel sunucu ve bağımsız inceleme iki hesap ve üç oturumla hesap ayrımını, ikinci oturumun yenilenememesini ve mevcut oturumun korunmasını doğruladı. Flutter’dan iki temada da liste, çıkış, yenileme ve geri dönüş yerel Auth ile sınandı. Test hesapları temizlendi.

**Yayım** — Göç yalnız yerel Supabase’e uygulandı. Hedef projede göç ve iki gerçek cihazda test bekliyor. Mevcut erişim belirteçleri süre sonuna kadar geçerli olabilir. Dal `dev/cloud-readiness`. Kullanıcı istemeden APK derleme.

**Sıradaki iş** — 20 bekleyen satırdan 19’u kaldı. [Sırayı koru](teknik-plan.md#ayarlardaki-yakında-seçenekleri). İlk iş Gizlilik ve güvenlik → İki adımlı doğrulama ve şifre sıfırlamadan bağımsız kurtarma. Hesaba bağlı işlemleri sunucuda denetle. Etiketi ancak işlem uçtan uca çalıştığında kaldır.

## 30 Aralık 2026 · Ayarlar profil kartında kayan ışık

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/cec9ef44e193a787c6a0c9f1d81635c691ec21e3) · [İki hareketli önizleme ve tam sayfa görüntüleri](kanit/2026-12-30/ayarlar-profil-karti/README.md)

**Tasarım** — Kullanıcının son tercihine göre Ayarlar ana sayfasındaki profil kartından mavi dolgu, şehir çizgisi ve mavi ok zemini kaldırıldı. İç yüzey diğer kartlarla aynı renkte. Giriş ve kayıt kontrollerindeki `BrandRing` kenarlığına bu kartta yumuşak ışık eklendi. Hesabım alt sayfası ve doğrulama akışı korunuyor.

**Hareket** — Bir tur 4,2 saniye. Kart görünümden çıktığında animasyon duruyor, geri geldiğinde devam ediyor. Hareketi azaltma açıkken çerçeve sabit. İlk denemede hareket tercihi değişince fotoğraf yeniden yükleniyordu. Işık katmanı ayrıldı ve fotoğrafın ekranda kalması teste eklendi.

**Denetim** — Uygulama ağacı `df6616bb2287fae7fe9723c85ca55474b8d724ae`. Dart biçimi ve statik analiz temiz. Tam Flutter paketinde 697/697 test geçti. Yerel Supabase hesabıyla iki temada da 105 kare karşılaştırıldı. Fotoğraf, metin ve ok sabit kaldı. Hesabım’a gidip dönüş, kaydırmada durup yeniden başlama ve hareketi azaltma sınandı. Bağımsız incelemedeki görünürlük önerisi uygulandı. Test hesabı temizlendi.

**Sınırlar** — Görseller Flutter widget testinden alındı. Fiziksel cihazda akıcılık ve pil tüketimi ölçülmedi. Üretim değiştirilmedi. Kod `dev/cloud-readiness` dalında. Kullanıcı açıkça istemedikçe APK derleme.

**Sıradaki iş** — [Ayarlar sırasına](teknik-plan.md#ayarlardaki-yakında-seçenekleri) göre Hesabım → Oturum açık cihazlar. Yerel Auth üzerinde iki hesap ve birden fazla oturumla yalnız kendi oturumlarını görme ve diğer cihazdan çıkış davranışını doğrula. Güvenilir veri olmadan cihaz adı veya konum tahmin etme.

## 30 Aralık 2026 · Ayarlar’da renk ve hareket

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/45e88b0411d0f10afb0e4f3a8a7c5beb2598e6d3) · [Önce ve sonra, açık ve koyu temada 18 yeni görüntü](kanit/2026-12-30/ayarlar-gorunum/README.md)

**Tasarım** — Onaylı gruplu liste ve kod ekranındaki tek “Kontrol et” eylemi korundu. Ayarlar giriş ve kayıttaki mavi zemini paylaşıyor. Profil kartında şehir çizgisi, Hesabım’da fotoğraf çevresinde mavi halka var. On kategorinin simge ve rengi açılan sayfanın başlığına taşındı. Dar ekranda ve büyük yazıda başlığa öncelik veriliyor. Bu yaklaşım yeni sayfalar için [teknik plana](teknik-plan.md#inceleme-ve-kanıt) eklendi.

**Hareket** — Flutter’ın yerleşik araçlarıyla içerik ilk açılışta bir kez 6 piksel yükselip 240 ms içinde netleşiyor. Klavye ve tema değişimi hareketi tekrarlatmıyor. Sistem hareketi azaltıyorsa geçiş atlanıyor. Yeni bağımlılık eklenmedi.

**Denetim** — Test edilen uygulama ağacı `f80351a7ebe4c1b89aed798b8a4dcb285040aa8a`. Dart biçimi ve statik analiz temiz. Tam Flutter paketinde 695/695 test geçti. Kapsamda 320 × 640 ekranda %180 yazı, kategori simgelerinin kontrastı, klavye odağı ve hareketi azaltma var. Bağımsız kod incelemesinde engel çıkmadı. Yerel Auth ve profil verileriyle dokuz sayfa iki temada açıldı. Örnek hesap temizlendi. Galeri bağlantıları ve PNG dosyaları doğrulandı.

**Sınırlar** — Görüntüler Flutter widget testinden alındı. Android ve iPhone üzerinde ekran okuyucu, klavye ve kare süreleri henüz doğrulanmadı. Üretim ve Google/Apple sağlayıcı ayarları değişmedi. Dal `dev/cloud-readiness`. Kullanıcı açıkça istemedikçe APK derleme.

**Sıradaki iş** — [Ayarlar sırasına](teknik-plan.md#ayarlardaki-yakında-seçenekleri) göre Hesabım → Oturum açık cihazlar. Önce yerel Auth üzerinde iki hesap ve birden fazla oturumla yalnız kendi oturumlarını görme ve diğer cihazdan çıkış davranışını doğrula. Cihaz adını veya konumunu güvenilir veri olmadan tahmin etme.

## 30 Aralık 2026 · Bağlı hesaplar

[Önceki kayıt](https://github.com/can4hmet/citymate/commit/0af947f58598291cda6cc7e9782d39575c162235) · [Altı Flutter görüntüsü](kanit/2026-12-30/bagli-hesaplar/README.md) · [Yayım ayarları](supabase-kurulum.md#2c-bağlı-hesaplar)

**Uygulama** — Ayarlar → Hesabım → Bağlı hesaplar içinde Google ve Apple durumları Auth üzerinden okunuyor. E-postalar maskeleniyor. Apple giriş düğmesi de sağlayıcı açıksa tarayıcıyı açıyor. Bağlama dönüşü giriş ve şifre kurtarma dönüşlerinden ayrı. Başarı yalnız aynı oturumdaki güncel kimlik listesiyle gösteriliyor. Kaldırma onayından sonra seçilen kimlik ve diğer kullanılabilir giriş yöntemleri yeniden kontrol ediliyor.

**Denetim** — Uygulama ağacı `69a25efafcc15af7435042743d3fc2f9d5077d6f`. Yerel Supabase ile giriş, sağlayıcı durumu ve yenileme sınandı. Denetimli HTTP ve widget testleri iptali, sağlayıcı hatalarını, gecikmiş dönüşü, aynı kullanıcıyla yeni oturumu, başka hesabı, bağlantı çakışmasını ve son giriş yönteminin korunmasını kapsıyor. Kilitli bağımlılıklar, Dart biçimi ve statik analiz temiz. Tam Flutter paketinde 691/691, bağımsız incelemede 15/15 test geçti. Test hesabı temizlendi.

**Sınırlar** — Yerel ortamda Google ve Apple kapalı. Üretim değiştirilmedi. Hedef projede sağlayıcıları, elle bağlama ayarını ve `io.citymate.app://login-callback/linked` dönüş adresini doğrula. Gerçek OAuth ve fiziksel cihaz denemeleri bekliyor. Kod `dev/cloud-readiness` dalında. Codemagic’te bu dal seçilmeli. Kullanıcı açıkça istemedikçe APK derleme.

**Sıradaki iş** — [Ayarlar sırasına](teknik-plan.md#ayarlardaki-yakında-seçenekleri) göre Hesabım → Oturum açık cihazlar. Önce yerel Auth üzerinde iki hesap ve birden fazla oturumla yalnız kendi oturumlarını görme ve diğer cihazdan çıkış davranışını doğrula. Cihaz adını veya konumunu güvenilir veri olmadan tahmin etme.

## 29 Aralık 2026 · Oturum açıkken şifre değiştirme

[Telefon kaydının](https://github.com/can4hmet/citymate/commit/7a0503ca8e02a39e1e0ad0ef8c6bf270a9163707) ardından ilk “Yakında” işlemi açıldı. [Şifre ekranları](kanit/2026-12-29/sifre/README.md) · [Kalan iş sırası](teknik-plan.md#ayarlardaki-yakında-seçenekleri)

**Sonuç** — Hesabım → Şifre değiştir ekranında mevcut ve yeni şifre, canlı kurallar ve tek kaydetme düğmesi var. Uygulama arka plana geçtiğinde iki alan yeniden maskeleniyor. Oturum kimliği korunuyor. Ayrı bir doğrulama istemcisi mevcut şifreyi kontrol ediyor. Ana oturum değişmeden Auth’a iki alan iletiliyor. Kurtarma ekranı ayrı kaldı.

**Kanıt** — Yerel Auth varsayılan ayarda hatalı mevcut şifreyi kabul etti. `auth.email.require_current_password` açılınca eksik ve yanlış şifre reddedildi. Yeni şifreyle giriş, eski şifrenin geçersizliği, Mailpit üzerinden kurtarma ve Flutter ile yanlış şifreden sonra başarılı kayıt ve yeniden giriş geçti. Test hesapları silindi. Üretimde bu ayarın ve şablonların ayrıca doğrulanması gerekiyor.

**Kontroller** — İlk tam Flutter paketi 674/674, bağımsız testler 11/11 geçti. İncelemede belirlenen gecikmiş yanıt için çıkış işlemi asıl doğrulama isteğinin tamamlanmasına bağlandı. Zaman aşımından sonra başarılı yanıt geçici oturumu kapatıyor, şifreyi değiştirmiyor. Son uygulama ağacı `c502c30b9db32ae83789eda82d397b6e71228378`. Yeni gecikme testiyle 12/12 hedefli test, biçim ve statik analiz temiz. Fiziksel cihazda sınanmadı. APK derlenmedi.

**Sıradaki iş** — Hesabım → Bağlı hesaplar. Google ve Apple için bağlantı durumunu sunucudan oku. Son giriş yönteminin korunmasını ve geç dönüşlerde oturumun değişmemesini sına.

## 29 Aralık 2026 · Telefon ekleme ve iki kodla numara değişikliği

[Flutter ekranları](kanit/2026-12-29/telefon/README.md) · [Sunucu sözleşmesi](../supabase/README.md#telefon-ekleme-ve-değiştirme)

**Sonuç** — Hesabım → Telefon açıldığında Auth verisi okunuyor. Türkiye cep numarası eklerken tek kod, değiştirirken önce mevcut ve sonra yeni numaranın kodu gerekiyor. Her adımda yalnız “Kontrol et” kodu gönderiyor. Kodlar uygulama depolamasına veya SQL'e yazılmıyor. Onaylar hesap, oturum ve hedefe bağlı. Son izin işlem içinde bir kez tüketiliyor.

**Denetim** — Uygulama ağacı `5549f14b2ba2d18d97a180e5ea51e1c91fb4d654`. Auth ve Ayarlar paketinde 245/245, bağımsız incelemede 6/6 test geçti. Biçim, Flutter analizi, TypeScript işleyicisi ve veritabanı denetimi temiz. Yerelde yetkisiz doğrudan güncelleme, başka hesap ve oturum, eşzamanlı gönderim, yanlış ve kullanılmış kod, deneme sınırı, hedef değişimi sınandı. İlk onay numarayı değiştirmedi. Flutter üzerinden ilk ekleme ve iki onay sonrası Auth verisi yeniden okundu. Test kayıtları silindi.

**Yayım sınırı** — SMS sağlayıcısı taklit edildi. Üretimde göç, Edge Function dağıtımı, Twilio Verify ayarları ve gerçek cihaz doğrulaması bekliyor. Gerçek SMS gönderilmedi. Üretim değiştirilmedi. Kullanıcı açıkça istemedikçe APK derleme.

**Sonraki adım** — “Yakında” seçeneklerini sırayla işle. Önce Hesabım → Şifre değiştir. Yerel Auth başlangıç ayarı yanlış mevcut şifreyi kabul etti. `auth.email.require_current_password` açılınca yanlış şifre reddedildi, doğru şifre kabul edildi. Bunu kalıcı teste dönüştür ve parola kurtarmayı ayrı tut.

## 29 Aralık 2026 · Gruplu Ayarlar ve iki adımlı e-posta ekranı

[Seçilen tasarım](https://github.com/can4hmet/citymate/commit/3210329921cc717e8e047220aa786277b31b987c) uygulandı. [20 Flutter görüntüsü](kanit/2026-12-29/ayarlar/README.md) içinde açık ve koyu tema, arama, hesap ve kategori sayfaları var.

**Ayarlar** — A düzeninde profil kartı, Türkçe arama ve on kategori ayrı sayfalara açılıyor. Hesabım altında ad ve fotoğraf aynı işlemde kaydediliyor. Misafir tema ve yasal belgelere erişebiliyor. İletişim izni Bildirimler altında. Önceki sürümde altyapısı bulunmayan seçenekler “Yakında” bilgisiyle ayrıldı.

**E-posta** — B düzeninde önce mevcut, sonra yeni adresin kodu giriliyor. Altı rakam yazmak veya yapıştırmak istek göndermiyor. Tek eylem “Kontrol et”. Geri dönünce adres değiştirilebilir. Bekleyen işlemin seçenekleri adres sayfasında. Kodlar saklanmıyor ve adım bilgisi oturumlar arasında taşınmıyor.

**Yerel doğrulama** — Flutter, yerel Supabase Auth ve Mailpit ile ilk koddan sonra eski adresin korunduğu, yeniden girişte bekleyen isteğe dönülebildiği, ikinci onaydan sonra yeni adresle giriş yapılabildiği sınandı. Arama ve on kategori açıldı. Sunucu denetiminde iki sıra da geçti, yanlış kutunun kodu ve kullanılmış kod reddedildi. Test hesapları temizlendi, sayımlar 0/0/0/0.

**Kontroller** — Uygulama ağacı `f4c4419e76634d808736f8eaa988c2fb863d1f56`. Kilitli bağımlılıklar, Dart biçim denetimi ve statik analiz temiz. Tam Flutter paketinde 656/656 test geçti. Küçük ekranda %180 yazı, açık klavye, azaltılmış hareket, imleç ve oturum değişimi senaryoları dahil. Ayrı inceleme ajanı kullanım sınırına takıldığı için oturum, kod gönderimi ve ayar yönlendirmeleri ana oturumda incelendi. PNG boyutları ve galeri bağlantıları doğrulandı.

**Sınırlar** — Üretim ayarları değiştirilmedi. Hedef projede [iki onay ve kod şablonu](../supabase/README.md#e-posta-değişikliği) yayından önce doğrulanmalı. Gerçek e-posta teslimi ve fiziksel cihazlar sınanmadı. APK derlenmedi. Kullanıcı açıkça istemedikçe APK derleme.

**Sıradaki iş** — Ayarlar → Hesabım → Telefon. Önce mevcut ve yeni numara için yerel doğrulama davranışını test SMS kodlarıyla incele. Gerçek SMS gönderme. İki onaydan önce numaranın değişmediğini ve oturum yalıtımını doğrula.

## 29 Aralık 2026 · Ayarlar tasarım seçimi

**Karar** — [Galerideki](tasarim/ayarlar/README.md) A gruplu liste ve B e-posta doğrulama ekranı seçildi. Ana görünümde profil kartı ve kategoriler, ayrıntılarda alt sayfalar kullanılacak. Doğrulamada önce mevcut, sonra yeni adresin kodunu tek “Kontrol et” düğmesiyle denetle. İki adresin onayını koru.

**Kayıt** — 20 ekran, üç tasarım panosu ve karşılaştırma görseli PNG olarak doğrulandı. Galeri bağlantıları denetlendi. Henüz uygulama değişikliği yok. Öncelik Ayarlar ve alt sayfalarının yenilenmesi. Telefon işlemleri bu çalışmanın ardından gelecek. Kullanıcı açıkça istemedikçe APK derleme.

## 28 Aralık 2026 · Ayarlar’da iki kodla e-posta değişikliği

**Çalışma kuralı** — Kullanıcı açıkça istemedikçe APK derleme. “Devam et” talebinde de bu geçerli. Testleri ve GitHub kaydını sürdür.

**Hedef** — [f73995d](https://github.com/can4hmet/citymate/commit/f73995d4b5205e9629593f28314e73c3fa94ac8e) üzerinde Ayarlar → Hesap bölümünde mevcut adresi güvenle değiştirmek. Kullanıcının güvenlik talebiyle eski ve yeni adres için ayrı ayrı altı haneli kod istiyoruz. Geri dönüşte istemci değişikliği geri alınabilir. Sunucuda onaylanmış adres eski hâline dönmez.

**Uygulama** — [Adres seçimi](kanit/2026-12-28/eposta-form.png) ve [ikinci kod ile sonuç](kanit/2026-12-28/eposta-onay.png). Kodlar iki sırada da girilebilir. İlk koddan sonra giriş adresi aynı kalır. Düzeltme ve yeniden gönderme iki kodu da yeniler. Yeni adres doğrulandıktan sonra yalnızca asıl oturum yenilenir. Doğrulama istemcisinin geçici oturumu kapatılır.

**Yerel kanıt** — Supabase Auth, Mailpit ve REST ile iki hesapta her iki sıra geçti. Yanlış kutunun kodu ve kullanılmış kod reddedildi. Profil ve izin geçmişi korundu. İlk koddan sonra adres düzeltme ve aynı adrese yeniden gönderme denemelerinde eski kod reddedildi ve iki yeni kod gerekti. Flutter üzerinden yeniden gönderme, yeni adres kodu, eski adresle tekrar giriş, bekleyen isteği açma, mevcut adres kodu, güncellenen başlık ve yeni adresle giriş doğrulandı. Test hesapları silindi, sayımlar 0/0/0/0.

**Kontroller** — Uygulama ağacı `793143fbd800313cd7738d6ccbcc4e0da99de887`. Kilitli bağımlılıklar, Dart biçim denetimi, `flutter analyze --no-pub` ve yerel veritabanı denetimi temiz. Tam Flutter paketinde 647/647 test, bağımsız kimlik incelemesinde 27/27 test geçti. Kod geçersiz olduğunda uyarı yeni girişte siliniyor. Panel kapandıktan sonra ulaşan olaylar sonraki hesaba taşınmıyor. Geçici oturumun kapatılması sırasında bağlantı kesilirse sunucuda tamamlanan işlem kullanıcıya başarısız gösterilmiyor.

**Dağıtım sınırı** — [Secure email change ve kod şablonu](../supabase/README.md#e-posta-değişikliği) hedef projede doğrulanmadan yayımlama. Üretim ayarları değiştirilmedi. Gerçek e-posta teslimi ile Android ve iOS cihazları sınanmadı. APK derlenmedi.

**Sıradaki iş** — Ürün gereksinimleri §4 sırasıyla Ayarlar → Hesap → Telefon. Önce yerel Supabase Auth ile mevcut numara ve yeni numara doğrulamasını test SMS kodlarıyla sına. Gerçek SMS gönderme. Onay tamamlanmadan kayıtlı numaranın değişmediğini ve hesaplar arasında bilgi sızmadığını doğrula.

## 27 Aralık 2026 · Android test APK’sı doğrulandı

**Derleme** — [32f522f](https://github.com/can4hmet/citymate/commit/32f522fc1876322a64f61172ca95aa0f00e6bcd5) üzerinde, 632 testin geçtiği uygulama ağacı korunuyor. NDK ARM64 sistem kütüphaneleri ve C++ derleyicisi tamamlandı. Gradle önbelleğinin bir kısmı geçici olarak belleğe taşındı. `android.injected.build.abi=arm64-v8a` ile `flutter build apk --no-pub --debug --split-per-abi --target-platform android-arm64` çalıştırıldı. Bağlantı ayarları Git dışındaki yerel test dosyasından `--dart-define-from-file` ile verildi.

**Çıktı** — `CityMate-32f522f-arm64-debug.apk`, sürüm 0.1.0, minimum Android API 24, yalnız ARM64. SHA-256 `0c5ede5dbafd36749f6152609989c7c2cdc97e4aaa6dcc50c8488482dbe2bb94`. APK v2 imzası ve ZIP bütünlüğü doğrulandı. Paket bildiriminde kamera, genel depolama veya medya okuma izni yok. [Profil paneli](kanit/2026-12-26/fotograf-panel.png) ve [Ayarlar başlığı](kanit/2026-12-26/fotograf-baslik.png) Flutter test görüntüleridir.

**Sınır** — Bu hata ayıklama paketi üretime bağlı değil. Hesap işlemleri için aynı izole Supabase’e cihazın `127.0.0.1:30105` adresinden erişim gerekir. Test sunucusu ve cihaz aynı geliştirme bilgisayarında bağlıysa `adb reverse tcp:30105 tcp:30105` kullanılabilir. Paket telefonda denenmedi. Ücretli derleme, canlı şema değişikliği veya mağaza yayını yapılmadı.

**Sıradaki iş** — Aşağıdaki çift onay testini temel alarak Ayarlar’da e-posta değişikliği akışını Flutter’a ekle. Android ve iOS cihazlarında gerçek galeri ve izin denetimi açık.


## 27 Aralık 2026 · E-posta değişikliğinde iki adresin onayı

**Hedef** — [Profil fotoğrafı commit’i](https://github.com/can4hmet/citymate/commit/3df62fae16651e5786a7c5f3b10abd928378668e) üzerine [yalıtılmış yerel kontrole](../tools/cloud/check_local.py) e-posta değişikliği testi eklendi. Bu adım Flutter arayüzünü veya sunucu ayarlarını değiştirmiyor. Geri almak için yalnız test commit’ini geri çevir.

**Bulgular** — Yerel Auth’ta çift onay açık. Mailpit’te alıcı ve işlem türünü birlikte denetledik. Bir hesapta önce mevcut adres, diğerinde önce yeni adres onaylandı. İlk onayda oturum üretilmedi ve eski adresle giriş çalıştı. İkinci onay aynı kullanıcıya ait oturum verdi. Artık yalnızca yeni adresle giriş yapılabildi. Başlangıçtaki oturum geçerliliğini korudu ve güncel adresi gördü. Kimlik, profil adı, fotoğraf alanı ve onay geçmişi değişmedi.

**Kontroller** — Python sözdizimi ve iki bağımsız yerel çalıştırma geçti. Ek oturumlar kapatıldı. Kullanıcı, oturum, profil ve onay sayıları iki değişiklikten sonra 2/2/2/9, pazarlama denemesinden sonra 2/2/2/11, silme sonrası 0/0/0/0. Gerçek e-posta teslimi ve mobil bağlantı yönlendirmesi sınanmadı. Canlı projede işlem yapılmadı.

**Sıradaki iş** — Ayarlar → Hesap altında e-posta değişikliğini ayrı bir Auth işlemi olarak uygula. İlk onaydan sonra bekleyen adresi göster. İkinci onaydan sonra oturumun e-posta bilgisini yeniden oku. Profil fotoğrafı isteğine e-posta ekleme.


## 27 Aralık 2026 · Flutter’da özel profil fotoğrafı

**Hedef** — [a4000b8](https://github.com/can4hmet/citymate/commit/a4000b8f60b542c47960369ddf4696a2f72fedb9) tabanında mevcut Profil bilgileri panelini ve Ayarlar başlığını aynı fotoğrafla güncelle. Seçim ve kaldırma Kaydet’e kadar taslakta kalmalı. Yalnız değişen ad ve fotoğraf tek istekte kaydedilmeli. Yeni oturumda sunucudan doğrula. Geri dönüşte istemci commit’ini geri almak yeterli, fotoğraf verisi korunur.

**Ortam** — Yeni görevde Flutter, Graphify ve Android SDK hazır gelmedi. Yalıtılmış yerel Supabase’te iki hesapla [Auth, RLS, profil ve silme kontrolü](../tools/cloud/check_local.py) geçti. Kalan kullanıcı, oturum, profil ve onay sayıları 0/0/0/0.

**İstemci** — Değişiklikten önce panel testinde “Fotoğraf seç” bulunamadı. [Mevcut form tasarımını](auth-redesign.md) koruduk. `image_picker 1.2.3` (Flutter ekibi, BSD-3-Clause) ile yalnızca galeriden seçim yapılır. Kamera veya genel dosya izni eklenmedi. iOS kullanım açıklaması eklendi. Uygulama 12 MiB, 10.000 piksel kenar ve 50 milyon piksel sınırlarını uygular. Tek kareyi ortadan kırpar, saydam bölgeleri beyazla birleştirir. Özgün dosya ve konum verisi gönderilmez. Başlık ve önizleme aynı dairesel bileşeni kullanır. Android seçim sırasında süreci sonlandırırsa kaydedilmemiş seçim sonraki oturumda açılmaz.

**Davranış** — Panelde değişiklik Kaydet’e kadar yereldir. Vazgeç tüm taslağı atar. Galeriyi seçim yapmadan kapatmak taslağı korur. Yalnız fotoğrafı kaldırmak için açıkça `avatar_rgb: null` yazılır. Değişmeyen alanlar gönderilmez. Oturum değişince sonuçlar atılır. Ağ hatasından sonra aynı taslak tekrar gönderilebilir.

**Yerel kanıt** — [Açık ve koyu panel](kanit/2026-12-26/fotograf-panel.png) ve [kayıttan sonra Ayarlar başlığı](kanit/2026-12-26/fotograf-baslik.png) 390 × 844 boyutunda Flutter ekranlarından alındı. Gerçek yerel Auth, Mailpit ve REST ile bir deneme hesabı ve dört yeni Flutter oturumu kullanıldı. İlkinde ad ve fotoğraf birlikte kaydedildi. İkincide ilk fotoğraf tekrar okunup değiştirildi. Üçüncüde yeni görsel doğrulanıp kaldırıldı. Son girişte güncel ad ve “İ” baş harfi döndü. Galeri yerine paket içindeki iki farklı görsel kullanıldı. Hesap silindikten sonra sayılar 0/0/0/0 oldu.

**İnceleme** — Bağımsız incelemede 23 test geçti. Açık temada Kaldır yazısının kontrastı 3,75:1’den ekran ölçümünde 10,14:1’e yükseldi. Sistem seçicisinin uygulamaya bıraktığı geçici dosya, küçük kopya oluşturulduktan veya işlem hata verdikten sonra temizlenir. Yalnız bilinen dizin ve dosya kalıpları kullanılır. Sembolik bağlantılar, farklı yollar ve asıl fotoğraf korunur. Uygulama zorla kapanırsa veya dosya yolu tanınmazsa kopya sistem temizliğine kalabilir. Android önbellek dizini için kilitteki `path_provider 2.1.6` doğrudan bağımlılık oldu.

**Android** — SDK 37.0 platform arşivinin tek başına açılması yetmedi. Projedeki SDK Manager adımıyla kurulumdan sonra `verifyCitymateSdk` hem uygulama hem de `flutter_secure_storage` için `android-37.0/android.jar` dosyasını çözdü. NDK 28.2.13676358 için Clang, llvm-ar ve ld.lld kuruldu. AGP’nin 37.0 uyumluluk ve Kotlin’in ileri sürümler için Gradle 8.14.4 uyarısı sürüyor.

**Sonuç** — Uygulama ağacı `79b01cf57f9cfa337c774c0e7b59b2a01bc6a0cc`. Kilitli paket kurulumu, 13 Dart dosyasında biçim, tam analiz ve 632 test geçti (çıkış 0). Son dosya kontrolü düzenlemesinin ardından 5 seçici testi ayrıca geçti. İkinci incelemede engelleyici bulgu kalmadı. Android derlemesinde ilk CMake denemesi eksik ARM64 sistem kütüphanelerinde durdu. Cihazda izinler, geçici dizin ve iPhone testi açık. Canlı Supabase’e migration uygulanmadı. Bu sürüm için fotoğraf sütunu olan bir test sunucusu gerekir.

**Sıradaki iş** — Android derlemesini tamamla ve Ayarlar için e-posta değişikliğinde iki adresin onayını yerel Auth ile doğrula.

## 22 Aralık 2026 · Profil fotoğrafı için sunucu desteği ve Flutter devri

**Durum** — [9fd56a4](https://github.com/can4hmet/citymate/commit/9fd56a46583410436c4dd11666f19e9d61d8594c) üzerindeki görünen ad düzenleme çalışıyor. Bu adımda [veritabanı değişikliği](../supabase/migrations/20261222003622_add_private_profile_avatar.sql), [sunucu sözleşmesi](../supabase/README.md#özel-profil-fotoğrafı) ve [yerel testler](../tools/cloud/check_local.py) depoya eklendi. Önceki devir dosyasındaki üç değişiklik burada mevcut. Yamayı yeniden uygulama. Flutter panelinde henüz fotoğraf seçilemiyor.

**Karar** — Özel profil fotoğrafı için `profiles.avatar_rgb` kullanılır. Görsel 168 × 168 RGB8 pikselden oluşur. Satır sırasındaki 84.672 bayt standart Base64 ile 112.896 karaktere dönüşür. Fotoğrafı kaldırmak için `null` gönderilir. Yerel kurulumda Storage kapalı. Küçük kopyanın profil satırında olması, hesap silindiğinde fotoğrafın da aynı işlemde silinmesini sağlıyor. Orijinal dosyayı, EXIF verisini veya konumu sunucuya gönderme.

**Doğrulama** — Değişiklikten önce yeni alanı isteyen yerel REST testi HTTP 400 ile durdu. Ardından iki hesapla ilk kayıt, değiştirme, kaldırma, yeni oturum, eksik belge kabulü, yetkisiz erişim ve fotoğraflı hesap silme sınandı. Geçersiz fotoğrafla birlikte gönderilen ad da değişmedi. Her iki hesap diğerinin fotoğrafını okuyamadı, değiştiremedi ve kaldıramadı. Son kullanıcı, oturum, profil ve onay sayıları sıfırdı. Test edilen `supabase/` ağacı `0d05947896b259d88c081e16612bb334e77fc742`, test dosyası `4e929d59be1d7b44e12923b1880ce77ffeb2bbf7`.

**Bağımsız inceleme** — Yerel şema denetimi, Python sözdizimi ve Flutter analizi geçti. Satır güvenliği ve yalnızca ad ile fotoğraf sütunlarını güncelleme yetkisi doğrulandı. Tüm Base64 alfabesini içeren örnek kayıpsız okundu. Geçersiz adla birlikte fotoğrafı kaldırma isteği iki alanı da korudu. Hesap silindikten sonra eski oturum profili göremedi. Kritik, yüksek veya orta önemde bulgu kalmadı. Yerel Supabase yalnızca önceki iki onay dizini için kullanım bilgisi verdi.

**Sınırlar** — Flutter uygulamasında değişiklik yok. Önceki 622 test görünen ad sürümüne ait. Yerel uygulama denemesinde panel açıldı ve “Fotoğraf seç” eylemi bulunamadı. `image_picker 1.2.3` bağımlılıkları ayrı bir denemede çözüldü. Android derleme kontrolü NDK yapılandırması eksik olduğu için durdu. Paket projeye eklenmedi. Android ve iOS cihaz testleri yapılmadı. Canlı Supabase’e değişiklik gönderilmedi. Eski istemci yeni alanı kullanmadan çalışır. Geri dönüşte fotoğraf verisini silmeden sütuna yazma yetkisi ayrı bir migration ile geri alınabilir.

**Sıradaki tek iş** — Ayarlar → Hesap → Profil bilgileri paneline galeriden fotoğraf seçme, dairesel önizleme, değiştirme ve kaldırma ekle. Değişen alanları Kaydet ile tek istekte gönder. Vazgeç taslağı silsin. Oturum değişikliğini, izin reddini, geçersiz ve büyük görselleri, ağ hatasında tekrar denemeyi, iki temayı ve büyük yazıda klavyeyi doğrula. Yeni oturumda fotoğrafın göründüğünü ve kaldırıldığında baş harfin döndüğünü yerel sunucuyla test et.

## 22 Aralık 2026 · Ayarlar’dan görünen adı düzenleme

**Başlangıç** — [4b944a1](https://github.com/can4hmet/citymate/commit/4b944a16ed63391a26ee4aeaf8292c627e76ba1d) ile yerel Supabase’e bağlanan Flutter uygulamasında “Profil bilgileri” yalnızca açıklama açtı. Profil tablosuna farklı bir ad yazdığımızda başlık hâlâ kayıt sırasındaki adı gösterdi. Sunucu iki sekme karakterinden veya görünmez karakterlerden oluşan adları ve satır sonu içeren metinleri de kabul ediyordu.

**Karar** — Ayarlar → Hesap → Profil bilgileri altında görünen ad düzenlenir. [Mevcut tasarım ve referanslar](auth-redesign.md) korundu. Oturum açılışı ayrı bir profil isteğini beklemez. Ayarlar, ad ve hesap türü için oturum sahibinin `profiles` satırını okur. İstemci yalnız `display_name` gönderir. Başarı için aynı hesaba ait bir satır dönmesi gerekir. Ad değişikliği yeni bir kimlik doğrulama olayı üretmez.

**Veritabanı** — [Yeni migration](../supabase/migrations/20261221115134_validate_profile_display_name.sql) yalnız yeni kayıtları ve ad değişikliklerini denetler. Önceki satırlar, kullanıcıya ait satırlarla sınırlı erişim, yalnızca ad sütununu değiştirme yetkisi ve belge kabulü koşulu korunur. Geçersiz güncelleme önceki adı değiştirmez. İlk profil oluşturulurken sağlayıcıdan kullanılamaz bir ad gelirse “Kullanıcı” kullanılır.

**Yerel kanıt** — Kayıt, posta doğrulama, iki hesap arasında okuma ve yazma ayrımı, yetkisiz sütunlar, geçersiz adlar, farklı bir oturumdan tekrar okuma ve hesap silme [yerel kontrole](../tools/cloud/check_local.py) eklendi veya tekrar doğrulandı. Flutter doğrulayıcısı ve yerel REST yazımını 133 örnekte karşılaştırdık. Türkçe karakterler, birleşik emojiler, farklı alfabeler, uzunluk sınırları, denetim karakterleri ve farklı boşluklarda sonuçlar aynıydı. Her iki şemanın denetimi geçti. Son yerel Supabase denetiminde güvenlik bulgusu yoktu. Yalnızca bu küçük denemede kullanılmayan `user_consents_lookup_idx` ve `user_consents_latest_idx` için bilgi iletisi çıktı. 17 Aralık’taki geniş veri denemesinde kullanılan iki dizin de korundu.

**Ekran ve oturum** — [Düzenleyici](kanit/2026-12-22/profil-adi.webp) ve [kayıt sonrası Ayarlar](kanit/2026-12-22/profil-kayit.webp) iki temada yerel Auth, Mailpit ve REST kullanan Flutter testinden alındı. Her normal kayıtta bir profil okuması ve bir güncelleme görüldü. Yeni oturumun kayıt bilgisi hâlâ eski adı taşımasına rağmen ekranda sunucudaki yeni ad göründü. [320 × 640 ve %180 yazı](kanit/2026-12-22/profil-dar-ekran.webp) denemesinde klavye için ayrılan alan 266 mantıksal pikseldi. 430 × 932 denemesinde kayıt isteği sırasında bağlantı kesintisi taklit edildi. Taslak kaldı, yeniden gönderim ve sunucudan okuma geçti. Görsellerdeki hesaplar sentetiktir.

**İnceleme ve düzeltmeler** — Geciken kayıt sonucu başka bir hesabın başlığını değiştirebiliyordu. Başarılı ve başarısız yanıtlar artık yalnızca isteğin başladığı oturumda işlenir. Hesap değişikliği ile aynı kimliğin çıkıştan sonra yeniden girişini kapsayan üç test önce hatayı gösterdi, düzeltmeyle geçti. Bağımsız incelemede istek sürerken panelin kapanıp taslağı kaybetmesi de saptandı. Profil panelinde aşağı sürükleme kapatıldı. Sistem geri hareketi ve panel dışına dokunma yalnızca kayıt sürerken engellenir. Hata sonrasında tekrar denemek ve vazgeçmek mümkündür. Kapatma denetimi için eklenen test düzeltmeden önce başarısız oldu. Son incelemede açık bulgu kalmadı.

**Kontroller** — Uygulama ağacı `d964b0b170bceb711271577a1d13e7d7744e0e12`. Kilitli paket kurulumu, 11 Dart dosyasının biçim denetimi, Flutter analizi ve 622 test geçti. Bağımsız incelemede 13 profil testi, panel düzeltmesinden sonra 10 ilgili test geçti. İki hesaplı yerel kontrolün sonunda kullanıcı, oturum, profil ve onay tablolarında deneme kaydı kalmadı. Yerel Graphify dizini güncellendi.

**Sınırlar ve geri dönüş** — Canlı Supabase’e değişiklik gönderilmedi. Android veya iOS cihazında klavye ve sistem geri hareketi denenmedi. Güncel sunucu doğrulaması için yeni migration gerekir. Uygulamada bu adımın geri alınması kayıtlı adları silmez. Sunucu kuralı değiştirilecekse eski kayıtları koruyan yeni bir migration kullanın.

**Sıradaki tek iş** — Ayarlar’daki avatar değişikliğini ele al. Önce mevcut profil alanlarını ve Supabase Storage erişim kurallarını kontrol et. Yalnızca hesap sahibinin kendi görselini ekleyip kaldırabileceğini yerel ortamda doğrula.

## 17 Aralık 2026 · Kayıt sırasında zorunlu belgelerin açık kabulü

**Hedef ve hata** — [d4faf29](https://github.com/can4hmet/citymate/commit/d4faf292cc6eb520f008ad17b4b3dc9938e743a2) üzerinde e-posta kaydında hiçbir karar göndermeden üç zorunlu belge kabul edilmiş görünüyordu. Yalnız sürüm iletildiğinde de sonuç aynıydı. Telefon ve Google sağlayıcılarını temsil eden iki yerel `auth.users` kaydı da tetikleyiciyle üçer kabul üretti. Flutter testinde telefon kararı kayboluyor, Google belge adımını atlıyordu.

**Sunucu** — [Yeni migration](../supabase/migrations/20261216182912_require_explicit_registration_consent.sql) kayıt anında yalnız profil ve kapalı pazarlama tercihi oluşturur. `registration_consent_status` güncel sürüm için üç ayrı açık kayıt arar. `accept_registration_consents` yalnız oturum sahibi, eşleşen hesap, güncel sürüm ve olumlu kararla çalışır. Üç satırı aynı işlemde sunucu zamanıyla kaydeder. Önceki satırlar korunur ve açık kabul sayılmaz. Kabul tamamlanmadan profil değişikliği ve pazarlamayı açma reddedilir. Sunucu kayıt okumayı, pazarlama iznini geri çekmeyi ve hesap silmeyi engellemez.

**Uygulama** — E-posta ve telefon formundaki işaretli kutu yalnız aynı doğrulama girişiminde bellekte taşınır. Oturum ve doğrulanan adres veya numara eşleşince karar kaydedilir. Bağlantı, eski hesap veya Google ile girişte sunucu eksik kabul bildirirse `RequiredConsentScreen` açılır. Belgeler okunabilir, kutu boş başlar. Bağlantı hatasında yeniden deneme, eski sürümde güncelleme mesajı vardır. Şifre kurtarma önceliğini korur. Misafir keşfi değişmedi.

**Yerel kanıt** — Önceki dört satırı koruyarak yükseltme yapıldı. Eski sürüm alanı güncel olsa dahi açık kayıt istendi. İki kez kabulde üç yeni satır oluştu. `tools/cloud/start-local.sh` ile iki hesap, yanlış kimlik, sahte metaveri, boş veya eski sürüm, eşzamanlı dört istek, satır ayrımı ve silme sınandı. İzinli ve yasak yazımlar beklendiği gibi sonuçlandı. Yeni ve eski pazarlama sorguları 1.544 ek karar içeren denemede kendi dizinlerini ek sıralama yapmadan kullandı. İki şemada lint ve son yerel Supabase denetimi temiz.

**Ekran ve yönlendirme** — Gerçek Flutter uygulamasını yerel Auth, REST ve Mailpit ile çalıştıran testte, doğrulama sürerken yönlendirme alttaki şehir ekranını hedefliyordu. Üstteki formun güvenli hedefi korununca e-posta kodu, doğrudan oturum açan kayıt ve test kodlu SMS ile Ayarlar’a dönüş geçti. Üçünde de üç kabul ve kapalı pazarlama kaydı görüldü. Onaylı hesap tekrar sorulmadan açıldı. İptal kabul üretmedi. [Açık ve koyu tema](kanit/2026-12-17/belge-onayi.webp) ve [320 × 640, %180 yazı ölçeği](kanit/2026-12-17/belge-onayi-buyuk-yazi.webp). Dar ekranda kesilen çıkış etiketi ve ekran kapanınca geciken çıkış hatası düzeltildi.

**Hesap hakları** — İlk bağımsız incelemede eksik kabulün eski hesapların pazarlama iznini geri çekmesini ve hesap silmesini zorlaştırdığı görüldü. [Hesap seçenekleri](kanit/2026-12-17/hesap-secenekleri.webp) ile bu iki işlem hata ve eski sürüm durumunda da erişilebilir. Eski sürüm başlığı güncelleme ihtiyacını açıklıyor. Silme penceresi açıldıktan sonra hesap değişirse işlem durur. Yerel sunucuyla yapılan uygulama testinde kutu boşken izin geri çekildi, silmeden vazgeçildi ve ardından silme onaylandı. Karar geçmişi doğrulandı, açık kabul oluşmadı, son kontrolde dört tabloda da deneme kaydı kalmadı.

**Kontroller** — Uygulama ağacı `94f29fd76298b2ec7ed48c3c9bdcc93660a7d994`. Kilitli bağımlılık kurulumu, değişen 24 Dart dosyasında biçim denetimi, analiz ve 608 Flutter testi geçti. İlk bağımsız incelemede 44 test, hesap seçenekleri düzeltmesinin ardından 21 odak testi ve bağımsız incelemede 28 test geçti. Kritik veya yüksek riskli bulgu kalmadı. Yerel Graphify dizini güncellendi.

**Sınırlar ve geri dönüş** — `2026.08-draft` taslak sürümdür. Hukuk onayı, gerçek Google OAuth, operatörden SMS, canlı posta ve fiziksel Android/iOS denemeleri yapılmadı. Google dönüşü Flutter testinde taklit edildi. Üretime değişiklik uygulanmadı. Eski hesaplar bir kez açık kabul vermeli. Eski istemci yeni kaydı oluşturamaz, yeni istemci de yeni RPC’ler olmadan oturumu tamamlayamaz. Şema ve uygulama dağıtımını birlikte planla. Geri dönüşte onay geçmişini koruyan ileri düzeltme uygula. Eski otomatik kabul tetikleyicisini yeniden etkinleştirme.

**Sıradaki tek iş** — Ayarlar’daki profil düzenlemeyi mevcut profil tablosu ve erişim kurallarıyla karşılaştır. Görünen adın yalnız hesap sahibince değiştirildiğini ve sonraki oturumda doğru yüklendiğini doğrula.

## 16 Aralık 2026 · Pazarlama izninde güncel karar ve sunucu zamanı

**Hedef ve hata** — [5e7ccec](https://github.com/can4hmet/citymate/commit/5e7cceca5d8c18989c6d854ff4e26748c93b860f) üzerinde yalıtılmış Supabase’de normal kullanıcı kendi onayına 2099 tarihini verebildi. Ardından izni geri çektiğinde Flutter hâlâ açık gösterdi. İkinci hesapta eşit zaman damgalarıyla aynı hata görüldü. Ayrıca hızlı dokunuşları iki hesapta 8 ve 9 istekle tekrarlayınca her ikisinde sunucuya ulaşma sırası bozuldu.

**Sunucu** — [Yeni migration](../supabase/migrations/20261216130128_restrict_consent_writes.sql) doğrudan yazmayı kullanıcının kendi pazarlama tercihiyle sınırlar. İstemci yalnızca kullanıcı, tür, karar ve boş olmayan belge sürümünü gönderebilir. Sunucu zamanı ve sıra numarasını belirler. Eski kayıtlar ve kayıt tetikleyicisi korunur. `tools/cloud/start-local.sh` eksik sürümleri yerel ortama sırayla uygular. Eski temel SQL dosyasını tekrar çalıştırmak genel yazma iznini geri açar. [Kurulum talimatı](../supabase/README.md#şemayı-güncellemek) düzeltildi.

**Uygulama** — `SupabaseAuthRepository` güncel kararı kullanıcı ve tür için en büyük `id` ile okur. Yazımlar dokunma sırasıyla gönderilir. Yeni okuma önceki yazımları bekler. Hesap değişirse Ayarlar yeni tercihi yükler, önceki hesabın bekleyen kararı yeni hesaba yazılamaz. `MarketingConsentRow` beklerken de kullanılabilir. İlk hatanın son tercihi geçersiz kılması önlendi. Son yazım başarısız olursa anahtar son doğrulanmış duruma döner ve hata gösterir. Ekran okuyucuyla değiştirme ve yeniden deneme eylemleri bağlandı.

**Yerel kanıt** — İki geçmişi de değiştirmeden yükseltme yapıldı. Flutter önceki iki geri çekmeyi doğru okudu, yeni izin verme ve geri çekme geçti. Tek işlemde aynı zaman damgasını alan 1.024 kararda son geri çekme doğru okundu. Seçici sorgu yeni dizini ek sıralama olmadan kullandı. Hızlı dokunma denemesinde iki hesabın 17 kararı doğru sırada kaydedildi. Kaydetme biter bitmez hem Flutter hem REST son tercihi doğru okudu.

**Yetki kontrolleri** — `tools/cloud/check_local.py` iki hesapla kayıt, Mailpit e-posta doğrulaması, giriş, satır ayrımı, izin geçmişi ve silmeyi sınadı. Anonim yazma, başka hesaba yazma, tarih veya numara verme, boş sürüm, diğer beş tür, güncelleme ve silme reddedildi. Yerel şema denetimi ve Supabase advisors temiz. Son kullanıcı, oturum, profil ve onay sayıları 0/0/0/0. Her iki yerel ortam durduruldu.

**Doğrulama** — Uygulama ağacı `e042e9c814fce6b36a90bf109519fa9ff5d47533`. Kilitli kurulum, altı Dart dosyasının biçim kontrolü, analiz, 56 odak testi ve 592 testlik Flutter paketi geçti (çıkış 0). Paket kilidi değişmedi. Ek widget denemesinde ağ hatası ve ekran okuyucuyla tekrar deneme 320 × 640 boyutunda, %180 yazı ölçeği ve azaltılmış hareketle iki temada da geçti. Bağımsız inceleme zorunlu satır güvenliğini, sütun ve dizi yetkilerini, kayıt tetikleyicisini doğruladı. İstek sırası ve eski SQL talimatı bulguları düzeltildi. Son bağımsız analiz temiz, 13 odak testi geçti. Kritik veya yüksek bulgu kalmadı. Yerel Graphify dizini güncellendi.

**Sınırlar** — Bekleyen yazımlar bellekte. Uygulama kapanırsa veya hesap değişirse henüz gönderilmemiş bir geri çekme kaybolabilir. Birden çok cihazda ölçüt sunucunun numara verme sırasıdır. Fiziksel cihaz ve canlı servisler denenmedi. Belge sürümünün güncelliği henüz sunucuda doğrulanmıyor. Tetikleyicinin otomatik yazdığı zorunlu kayıtlar tek başına kabul kanıtı sağlamıyor.

**Dağıtım ve geri dönüş** — Üretim değişmedi. Hem veritabanı güncellemesi hem yeni uygulama gerekir. Eski uygulama geçmişteki ileri tarihli bir satırı hâlâ güncel sayabilir. Geri dönüşte istemci değişikliğini geri al. Uygulanmış şema için geçmişi silmeden ve geniş yetkileri açmadan yeni düzeltme migration’ı hazırla.

**Sıradaki tek iş** — [Kayıt onayı kanıtı](proje-incelemesi.md#p1--kayıt-onayı-kanıtı-kayıt-yolları-arasında-tutarlı-değil) bulgusunu e-posta, telefon ve Google yollarında yeniden üret. Açık kabul ve güncel belge sürümü olmadan zorunlu belgelerin kabul edilmiş sayılmasını önle.

## 16 Aralık 2026 · Şifre kurtarmada yeni şifre ekranı

**Hedef ve hata** — [959543b](https://github.com/can4hmet/citymate/commit/959543b33a347fef1410423a800c66d1566c9b57) üzerinde, Ayarlar’a dönüş hedefi taşıyan kök giriş akışında doğru sıfırlama kodu girilince uygulama Ayarlar’ı açıyordu. Hem widget testi hem yerel Supabase ile yeniden üretildi. Ayrıca istek mobil dönüş adresini belirtmediğinden yerel e-postadaki bağlantı uygulamaya dönmedi.

**Karar** — `SupabaseAuthRepository` doğrulanmış kurtarma olayını `AuthState` içinde ayrı tutuyor. `auth_redirect.dart` açılış tamamlanınca kod ve bağlantı için aynı yeni şifre ekranını açıyor. Önceki hedef yönlendirmeyi geçersiz kılamıyor. Kod ekranındaki ikinci yönlendirme ve 520 ms bekleme yalnızca kurtarma için kaldırıldı. Şifre kaydı başarısız olursa form açık kalıyor. Geri düğmesi bu cihazdaki kurtarmayı iptal ediyor. Diğer cihazlardan çıkış seçeneği artık 44 × 44 boyutunda bir dokunma alanına sahip ve ekran okuyucuyla değiştirilebiliyor. Sunucudan geç gelen çıkış hatası giriş ekranında bildiriliyor.

**Oturum ve bağlantı** — Kurtarma oturumu, şifre kaydedilene kadar yalnızca bellekte tutuluyor. Uygulama bu sırada kapanırsa kullanıcı yeniden kurtarma başlatmalı. Normal oturum ile PKCE doğrulama anahtarı güvenli depoda ayrı saklanıyor. `app_links` 7.0.0 doğrudan bağımlılık oldu. Paket kilidindeki tek fark bu sınıflandırma. Android ve iOS’ta Flutter’ın ikinci bağlantı işleyicisi kapalı. Yalnızca `io.citymate.app://login-callback/` üzerindeki tek kod Supabase’e iletiliyor. Şifre kaydedilirken başka bir giriş, kod veya bağlantı oturumu değiştiremiyor. Kurtarma amacı URL’den alınmıyor. Uygulama kurtarma sırasında diğer ekranlara geçişi engelliyor. Sunucudaki yetki ve oturum kuralları değişmedi.

**Yerel kanıt** — [Yeni şifre ekranı, açık ve koyu tema](kanit/2026-12-16/sifre-kurtarma.webp). 390 × 844 boyutunda gerçek uygulama ekranları, yalıtılmış Supabase ve yerel Mailpit kullanıldı. Kodla şifre değiştirme ve çıkış, bağlantıyla şifre değiştirme ve oturumu açık tutma, iptal ve eski şifreyle giriş geçti. İstemci yeniden başlatıldığında normal oturum geri geldi, yarım kalan kurtarma geri gelmedi. Bağlantının işletim sisteminden gelişini ve cihazın güvenli deposunu test ortamı taklit etti. E-posta, kod doğrulaması ve PKCE değişimi yerel sunucuda gerçekleşti. Örnek hesaplar silindi. Son kullanıcı, oturum, profil ve rıza sayıları 0/0/0/0.

**Kontroller** — Uygulama ağacı `56ce680aa4b40a0957ec78358c357163c0704735`. Kilitli kurulum, 16 Dart dosyasında biçim denetimi, analiz, 583 Flutter testi ve üç mobil yapılandırma testi geçti (çıkış 0). Bağımsız incelemede bağlantı doğrulaması, eşzamanlı oturum değişimi, anahtar temizleme ve gecikmiş çıkış ele alındı. Önce başarısız olan iki çıkış testi düzeltmeyle geçti. Son bağımsız analiz temiz. Supabase oturum katmanında 10 test ve GoTrue istemcisinde ağ bağlantısı gerektirmeyen 10 kontrol geçti. Kritik veya yüksek bulgu kalmadı. Yerel Graphify dizini güncellendi.

**Sınırlar** — Android’de `app_links` bağlantıyı hata ayıklama günlüğüne yazıyor. Optimize edilmiş sürümde bunu kaldırmak için R8 kuralı eklendi. Derlenmiş APK’da günlük denetimi, gerçek Android ve iOS bağlantı teslimi, cihaz anahtar deposu, canlı posta, Google ve üretim dönüş adresi izin listesi ayrıca doğrulanmalı. Güncelleme öncesinde istenmiş bağlantıların yeniden istenmesi gerekebilir. Üretimde işlem yapılmadı. Geri almak için bu kurtarma commit’ini geri çevir.

**Sıradaki tek iş** — [Onay zamanını istemcinin belirleyebilmesi](proje-incelemesi.md#p1--onay-kaydının-zamanını-istemci-belirleyebiliyor) bulgusunu yalıtılmış Supabase üzerinde yeniden üret. Kayıt zamanını sunucunun belirlediğini ve en son gerçek tercihin geçerli kaldığını test et.
## 16 Aralık 2026 · Misafirin kayıt sonrası başladığı ekrana dönmesi

**Hedef ve hata** — [309863b](https://github.com/can4hmet/citymate/commit/309863b7a15ccd7d2ad94acac43f0bc28c6cf8dc) üzerinde Ayarlar’dan girişe, oradan kayda geçen misafir hem doğrudan kayıtta hem de e-posta kodunu girdikten sonra şehir seçimine gidiyordu. İki yol için de önce hatayı gösteren testler yazıldı. Kabul ölçütü, oturum açıldığında Ayarlar’da hesap adını görmek ve geri tuşuyla doldurulmuş forma dönmemekti.

**Karar** — `app_routes.dart` ile `app_router.dart` dönüş adresini sorgusu ve sayfa içi bağlantısıyla birlikte taşıyor. Giriş, kayıt, şifremi unuttum ekranındaki kayıt önerisi, telefon ve kod ekranları aynı adresi kullanıyor. Uygulama dışı adresler, tekrar girişe yönlendiren adresler ve eksik hedefler mevcut `safeReturnTarget` kontrolüyle ana akışa dönüyor. Parola sıfırlama kodunun hedefi değişmedi. Doğrulamada isteğin gönderildiği e-posta kullanılıyor. Google ile girişte yönlendirme, oturumun açıldığı bilgisi geldiğinde yapılıyor. Yönlendirmeyi yalnızca ekranda kalan form yapıyor. Oturum kuralları, rızalar ve sunucu yapılandırması değişmedi. Uygulama kullanıcının kaldığı ekranı açıyor. Yorum gönderme veya rezervasyon yapma gibi işlemleri otomatik başlatmıyor.

**Yerel doğrulama** — İki ayrı widget denemesinde (390 × 844) uygulamanın yönlendiricisi ve Supabase istemcisi yalıtılmış yerel sunucuyla çalıştı. [Açık temada](kanit/2026-12-16/kayit-kod.webp) yerel posta kutusundaki altı haneli kod forma girildi. [Koyu temada](kanit/2026-12-16/kayit-dogrudan.webp) e-posta onayı kapalıydı. İkisinde de Ayarlar açıldı ve geride form kalmadı. Her iki denemede de dört rıza kaydı gözlendi. Örnek hesaplar silindi. Kullanıcı, oturum, profil ve rıza tabloları başlangıçta ve sonda boştu.

**Kontroller** — Uygulama ağacı `a189fae014de9798174fed2d909c9df2540bf99d`. `app/test/features/auth/auth_flow_test.dart` içinde geç gelen kayıt yanıtı, adres değişikliği, telefon, gecikmeli Google oturumu ve geçersiz hedefler de kapsandı. Bağımsız incelemede geri geçiş animasyonu sürerken geç gelen yanıtın tekrar kod ekranı açabildiği görüldü. Yeni test önce başarısız oldu, görünür rota kontrolüyle geçti. İlk bağımsız turda 61 test ve düzeltmeden sonra seçilen 19 test geçti. İki analiz uyarısı giderildi. İncelemede kayda engel bulgu kalmadı. Kilitli paket kurulumu, dokuz Dart dosyasında biçim kontrolü, son analiz ve tam paketteki 555 Flutter testi geçti (çıkış 0). Paket kilidi değişmedi. Yerel Graphify dizini yenilendi.

**Sınırlar** — Google ve SMS akışları test sağlayıcısıyla sınandı. Dış posta teslimi, gerçek Google hesabı, operatör ve fiziksel cihaz sınanmadı. Üretimde işlem yapılmadı. Geri almak için bu değişikliğin commit’ini geri çevir.

**Sıradaki tek iş** — [Şifre kurtarmada yönlendirme yarışını](proje-incelemesi.md#p2--şifre-kurtarmada-yönlendirme-yarışı-ihtimali) kök giriş rotası ile kurtarma bağlantısından başlatarak araştır. Kod kabulünden sonra yeni şifre ekranının atlanmadığını doğrula.

## 15 Aralık 2026 · Doğrulama e-postası yeniden gönderilemediğinde giriş

**Başlangıç** — [da4f049](https://github.com/can4hmet/citymate/commit/da4f0491437b8bb5ccff5c02e537d8791a26268a) üzerinde onaysız hesapla girişte ikinci isteğin ağ ve istek sınırı hataları yakalanmadı. İki testte de beklenen uyarı yoktu. Başka bir testte gönderim beklerken e-posta alanı değiştiğinde kod ekranı yeni adresi gösterdi.

**Düzeltme** — `sign_in_screen.dart` giriş ve yeniden gönderim için aynı hata yönetimini kullanıyor. Kod ekranı yalnızca başarılı gönderimden sonra açılıyor. Gönderim ve kod ekranı, girişe basıldığı andaki e-posta adresini kullanıyor. Önceki dönüş hedefi korunuyor. Ağ hatasında bağlantı, çok sık istek yapıldığında bekleme uyarısı var. Form korunuyor. “Giriş yapın” ile yeniden denemeyi kullanıcı başlatıyor. İstekler üst üste binmiyor. Oturum ve sunucu sınırları değişmedi.

**Küçük ekran** — 320 × 568 ve %130 yazıda klavye kapanırken uyarının üstü ekranın 111 piksel dışında kalıyordu. Ekran artık gerektiğinde hata mesajını görünür alana kaydırıyor. Hareket azaltıldığında bu geçiş anlık. Ekran görüntüleri örnek hesapla alındı. [Bağlantı hatası](kanit/2026-12-15/dogrulama-ag.webp) · [İstek sınırı](kanit/2026-12-15/dogrulama-sinir.webp) · [320 × 568 ve %130 yazı](kanit/2026-12-15/dogrulama-dar.webp)

**Doğrulama** — Uygulama ağacı `f45f9d9cac3ba31e56f65c57704a37b7da5fa38b`. Kalıcı regresyonlar `app/test/features/auth/auth_flow_test.dart` içinde. Ağ kesintisi, istek sınırı, yeniden deneme, çift dokunma, işlem sırasında adres düzenleme ve ekrandan ayrılma kontrol ediliyor. Kilitli paket kurulumu, biçim kontrolü, 30 giriş testi ve tam paketteki 545 test geçti (çıkış 0). Analizdeki eksik tür bildirimi düzeltildi. Son analiz temiz. Bağımsız incelemede analiz ve giriş ile hata eşlemeye yönelik 46 test geçti (çıkış 0). Kritik veya yüksek öncelikli bulgu yok. Paket kilidi aynı kaldı. Graphify yerel dizini yenilendi.

**Sınırlar** — Ayrı bir widget denemesinde gerçek Supabase istemcisi ve uygulama yönlendiricisi kullanıldı. HTTP yanıtları bellekte üretildi. Ağ kesintisi ve HTTP 429 sonrası tekrar deneme, kod sayfası, dönüş hedefi ve kapalı oturum için sekiz senaryo geçti. 320 × 568, 360 × 740 ve 390 × 844 ölçülerinde klavye, iki tema ve iki hareket ayarı kapsandı. Gerçek posta teslimi, canlı sunucuda bekleme süresi ve fiziksel cihaz sınanmadı. Geri almak için bu giriş düzeltmesinin commit’ini geri çevir.

**Sıradaki tek iş** — Misafir oturumunda başlatılan bir işlem için girişten kayda geçildiğinde dönüş hedefinin kaybolmasını yeniden üret. Kayıt ve e-posta doğrulaması sonrası yalnızca güvenli uygulama içi hedeflere dönüldüğünü test et.

## 15 Aralık 2026 · Premium başlığında minyatür kıyı kenti

**Değişiklik** — [7acc466](https://github.com/can4hmet/citymate/commit/7acc46611bb36866323a54cb53871857de6b07f6) üzerindeki katlı haritanın ve büyük konum işaretinin yerine Mersin sahilinden esinlenen [minyatür kent](onboarding-redesign.md#aynı-ölçekte-iki-tema) yerleştirildi. Saydam WebP uygulamayla birlikte geliyor (640 × 548, 84.502 bayt). Görsel yüklenirken başlığa ayrılan alan değişmiyor. Ücretler, satın alma ve ilk açılış davranışı korunuyor.

**Kanıt** — Uygulama ağacı `bddcc0f8981a8eb0424bf617e5d771f243e47d28`. Yeni test eski uygulamada marka siluetini bulunca başarısız oldu. Yerel görsel, sığdırma ve 168 × 144 boyutu artık doğrulanıyor. Kilitli paket kurulumu, analiz, iki Dart dosyasının biçim kontrolü ve 541 Flutter testi geçti (çıkış 0). Paket kilidi değişmedi. Gerçek uygulama fontlarıyla 10 ayrı widget senaryosu geçti. %100 ile %200 arasında iki temada 46 görünümün metin ölçüleri önceki sürümle aynı kaldı. Standart incelemede engel yok. Fiziksel cihazda görünüm ve bellek ölçülmedi. Geri almak için bu görsel değişikliğinin commit’ini geri çevir.

**Sıradaki tek iş** — Doğrulama e-postası yeniden gönderilirken ağ hatası ve istek sınırını yeniden üret. Giriş ekranında hata ve yeniden deneme davranışını doğrula.

## 14 Aralık 2026 · Android’de yaklaşık konum

**Kapsam** — [Premium ve tema düzeltmesinin](https://github.com/can4hmet/citymate/commit/0b314af0aa0045b20baa480553d118ab1632bee7) ardından ilk kullanıcı yolculuğundaki Android 12+ konum izni ele alındı. Kaynak manifestte yalnızca hassas konum vardı. Mevcut konum açıklamasından sonra aynı istekte yaklaşık ve hassas konumun sunulabilmesi için `ACCESS_COARSE_LOCATION` eklendi. Arka plan konumu istenmiyor. Zamanlama, ret sonrası devam etme ve iOS akışı değişmedi.

**Doğrulama** — Uygulama ağacı `157c34dc984abe92e81adf8e9e3764d40eb45981`. Depo kökünde `python3 -B -m unittest discover -s tools/android` eski manifestte eksik yaklaşık konum nedeniyle başarısız oldu. Yeni manifestte iki ön plan iznini ve arka plan izninin yokluğunu denetleyen test geçti (1/1, çıkış 0). Bağımsız incelemede XML farkı ve kilitli `permission_handler_android` 13.0.1 kaynakları kontrol edildi. `PermissionUtils` mevcut iki izni aynı isteğe ekliyor. Flutter testindeki izin yanıtları taklit edildi. Ortak kontrol turunda kilitli kurulum, analiz ve 540 Flutter testi geçti (çıkış 0). Graphify yerel dizini yenilendi.

**Cihazda açık** — Birleştirilmiş manifest ve Android 12+ sistem penceresi burada sınanmadı. Temiz kurulumda yaklaşık, hassas ve ret seçenekleriyle akış ayrı ayrı kontrol edilmeli. Eklenti izin grubunun sonucunu son izinle güncelleyebiliyor. İlk açılış sonucu kullanmıyor. Konuma dayalı işlevlerde yalnızca grup yanıtına bakarak yaklaşık erişimi reddedilmiş sayma. Geri almak için bu Android commit’ini geri çevir.

**Sıradaki tek iş** — [Girişte doğrulama e-postasını yeniden gönderme hatasını](proje-incelemesi.md#p2--doğrulama-e-postası-yeniden-gönderilemezse-hata-ekrana-yansımıyor) ağ kesintisi ve istek sınırı için yeniden üret. Kullanıcıya hata ve yeniden deneme olanağı sunulduğunu test et.

## 14 Aralık 2026 · Premium ve temalarda yazı boyutu

**Başlangıç** — [9bfe8f9](https://github.com/can4hmet/citymate/commit/9bfe8f9dd0b11140ddddd26e29bc7f62d9889537) üzerinde karşılaştırma tablosu dar alana sığarken yazıları küçültüyordu. 320 × 568 ekranda %200 yazıyla sabit alt alan 118 piksel, önceki Pusula tanıtımı 204 piksel taştı. İlk açılış tamamlanmadan Koşullar belgesi açılmıyordu.

**Karar** — [Yeni Premium ekranı ve örnekler](onboarding-redesign.md#aynı-ölçekte-iki-tema) üç yararı öne çıkarıyor. Karşılaştırma isteğe bağlı açılıyor. Dönem seçimi, fiyat ve yasal bağlantılar birlikte kayıyor. Ücretsiz devam düğmesi görünür kalıyor. Koşullar ile Gizlilik uygulamaya gömülü belgeleri açıyor ve dönüşte seçim korunuyor. Pusula’daki soru ve yanıtlar dar alanda kaydırılabiliyor. Mağaza entegrasyonu ileride yapılacak. Seçim deneme veya ödeme başlatmıyor.

**Yazı ölçümü** — Uygulamanın iki teması zaten ortak yazı stillerini kullanıyordu. Önceki kanıtlar farklı ekran ve sistem yazı ölçeklerindeydi. Aynı ayarlarda bildirim izni, Premium, hesap seçimi ve girişte yazı boyutları eşleşti. Ortak stiller için 24 rolü, Premium yerleşimi için %100, %150 ve %200 ölçeği doğrulayan testler eklendi. Dar ekranda “Premium” başlığının son harfinin alt satıra düşmesi de gerçek fontla yeniden üretilip düzeltildi.

**Erişilebilirlik** — Yeni kontrast testleri önce Premium açıklamasında 3,83 ve ortak ana düğmenin en açık dokulu noktasında 2,35 oranıyla başarısız oldu. Premium açıklamalarının zeminle kontrastı artırıldı. Ortak birincil düğmelerin etkin durumunda gradyanın ilk iki tonu koyulaştırıldı. Yeni testlerde iki oran da 4,5 eşiğini geçiyor. Ortak `AppButton` artık etiketini ekran okuyucuya bir kez veriyor. Yükleme sırasında etiket kalıyor ve dokunma eylemi kaldırılıyor. 390 × 844 ölçümünde her iki temada yedi kontrolün tamamı tek etiketli ve en az 48 piksel yüksekliğinde.

**Doğrulama** — Uygulama ağacı `cb8daf9f9900ae93c064ce84a2a5f97651185105`. Flutter 3.38.4 ile kilitli kurulum, analiz, 35 hedefli test, tam pakette 540 test ve dokuz Dart dosyası için biçim denetimi geçti (çıkış 0). Paket kilidi değişmedi. Ayrı widget kontrolünde hareket azaltma ve iki izin reddiyle 10 senaryo geçti. 23 açık-koyu görünüm çiftinin görünen metinleri, yazı tipleri, ağırlıkları, boyutları ve yerleşim ölçüleri eşleşti. Bağımsız incelemede kritik veya yüksek öncelikli bulgu yok.

**Kalan kontroller** — Fiziksel cihazda ekran okuyucu, sistem izinleri ve kare süreleri ölçülmedi. Satış ve geri yükleme mağazada sınanmadı. Geri dönüş için Premium commit’ini geri çevir.

**Sıradaki tek iş** — Android 12 ve üstünde ilk açılıştaki konum isteğine yaklaşık konum seçeneğini ekle.

## 14 Aralık 2026 · Hareket azaltıldığında açılış ve şehir araması

**Gözlem** — Sistem animasyonları kapalıyken iki hata yeniden üretildi. İlkinde `SplashScreen.didChangeDependencies` ekran kurulurken Riverpod durumunu değiştirdi. İkincisinde şehir arama sonucu açılıp kapanırken sıfır süreli `AnimatedSize` yerleşim sırasında yeniden yerleşim istedi.

**Düzeltme** — `splash_screen.dart` geçişi ilk karenin sonunda bildiriyor. `city_dock.dart` hareket azaltıldığında sonuçları animasyon sarmalayıcısı olmadan gösteriyor. Normal animasyon süresi korunuyor. `splash_screen_test.dart` tanıtıma beklemeden geçildiğini ve ikinci sayfaya kaydırılabildiğini, `city_canvas_screen_test.dart` Mersin sonucunu açıp temizlemeyi denetliyor.

**Kimlik açıkları** — [Ürün gereksinimleri §1.11](urun-gereksinimleri.md) için üç ayrı eksik doğrulandı.

- Apple ile giriş düğmesi bilgilendirme gösteriyor. Uygulamada Apple oturumu açılmıyor.
- İki adımlı doğrulama için Ayarlar’da açıklama var. İkinci faktörü kaydetme ve girişte doğrulama akışı yok.
- İkinci faktörünü kaybeden kullanıcı için bağımsız hesap kurtarma akışı yok. Mevcut e-posta ile parola yenileme bu ihtiyacı karşılamıyor.

**Kanıt ve sınır** — Gerçek uygulama, yerel fontlar, 360 × 740 ekran, %130 yazı, hareket azaltma, açık tema ve iki izin reddiyle geçici widget denemesi geçti (çıkış 0). [Misafir araması](kanit/2026-12-14/misafir-arama.png) Mersin’i gösteriyor. [Premium karşılaştırmasında](kanit/2026-12-14/karsilastirma-buyuk-yazi.png) başlık taşmıyor, ancak mevcut tablo kalan yüksekliğe küçüldüğü için metinler çok küçük. Okunabilirlik kabulü açık. Android/iOS izinleri, ekran okuyucu ve gerçek cihaz performansı, güvenli oturum saklama ve yerel MapLibre yüzeyi bu kanıtın dışında.

**Sonuç** — [İlk açılış düzeltmesi](https://github.com/can4hmet/citymate/commit/79266006964f324d4dcda3cd7167fc2d3b54c53d) ve bu değişiklik birlikte test edildi. Uygulama ağacı `0cf52e85b57db75f6bd063d3909f9c1abc6cb3d2`. Kilitli kurulum, analiz ve 533 Flutter testi geçti (çıkış 0). Paket kilidi değişmedi. Sekiz Dart dosyası biçim kontrolünden geçti. Bağımsız incelemede analiz ve 57 hedefli test tekrar geçti, kritik veya yüksek öncelikli bulgu yok. Graphify yerel dizini yenilendi. Yerel Supabase durduruldu. Bu düzeltmeyi geri almak için hareket azaltma commit’ini geri çevir.

**Sıradaki tek iş** — İlk açılıştaki Premium karşılaştırmasının küçük ekranda büyütülmüş yazıyı korumasını sağla. Fiyatlara ve ücretsiz devam seçeneğine erişimi hem açık hem koyu temada doğrula. Ayarlar aşamasına henüz geçilmedi.

## 14 Aralık 2026 · İlk açılıştan şehir seçimine

**Hata ve karar** — `41eca73` üzerinde `onboarding_completed` yazımını geciktiren iki test, hem “Zaten hesabım var” hem “Hesap oluşturun” seçiminde form yerine şehir seçiminin açıldığını gösterdi. Yönlendirici bayrak değiştiğinde tanıtımı kapatıyor, diski bekleyen ekran artık kullanıcının seçtiği rotaya gidemiyordu. `onboarding_controller.dart` ve `first_run_flow_screen.dart` artık bayrağı değiştirip aynı turda ilk seçimi açıyor. Yazma başarısızsa kullanıcı devam edebiliyor ve tanıtımın tekrarlanabileceği bildiriliyor. Kimlik doğrulama ve rota yetkileri değişmedi.

**Küçük ekran** — 320 × 568 misafir testinde logo yüklenince Premium başlığı yatayda 38 piksel taştı. 272 piksel içerik alanı ve %150 yazı ölçeğiyle ayrı testte 99 piksel taşma tekrarlandı. `premium_offer.dart` başlığı kalan genişliğe sığdırıp satıra bölebiliyor. Bant gerekirse 116 pikselin üzerine büyüyor.

**Kanıt** — `app/test/features/onboarding/first_run_flow_test.dart` ile gerçek uygulama, yönlendirici ve paketli il verileri sınandı. İzin kanalında sırasıyla bildirim ve konum için ret yanıtı verildi. Misafir açık temada, kayıtlı kullanıcı koyu temada şehir seçiminden “mersin” aramasına ulaştı. Hatalı parola ve yeniden deneme, geciken yazma, çift dokunma, tercih yazımının başarısız olması ve tekrar açılış da sınandı. Kalıcı testlerde kimlik sağlayıcısı bellekte. İlk açılış dosyasındaki 16 test, hareket azaltma düzeltmeleriyle birlikte çalıştırılan 57 hedefli testin içinde geçti (çıkış 0).

Ayrı bir geçici widget kontrolünde `SupabaseAuthRepository` yalnız yerel Supabase’e bağlandı. Mailpit üzerinden doğrulanan geçici hesabın e-posta ve parolasıyla formdan giriş yapıldı. Tercih yazımı giriş ekranı açılana kadar bekletildi. Oturumdaki kullanıcı kimliği, e-posta onayı ve Mersin sonucu doğrulandı (çıkış 0). Hesap silindi, son sayılar 0/0/0/0. 390 × 844 mantıksal pikselde giriş öncesi ve arama sonrası kareler aşağıda.

| Hesap seçimi | Giriş | Şehir seçimi | Arama |
|---|---|---|---|
| [Seçim](kanit/2026-12-14/hesap-secimi.png) | [Form](kanit/2026-12-14/giris.png) | [İller](kanit/2026-12-14/sehir-secimi.png) | [Mersin](kanit/2026-12-14/mersin-arama.png) |

**Sınırlar** — İşletim sistemi izin pencereleri, Android yaklaşık konum, güvenli oturum saklama, Apple ve Google servisleri, SMS ve fiziksel cihazlar doğrulanmadı. Geri dönüş için bu değişikliğin commit’ini geri çevir. Sıradaki iş hareket azaltma açıkken ilk açılışı düzeltmek.

## 14 Aralık 2026 · İlk geliştirme dönemi, ortam ve başlangıç ölçümü

[Planın 0. adımı](teknik-plan.md) için `dev/cloud-readiness` dalındaki [41eca73](https://github.com/can4hmet/citymate/commit/41eca73ae3972e62c2c9414b6ff0e463e15d5a76) temiz kurulumda sınandı. Yeni görev `master` tabanlı `a622cc0` ile açıldı. Yayımlanmış ortam yapılandırması etkin, ancak `/workspace/cm-tools` ve Flutter otomatik gelmedi. Yeni görevde önce geliştirme dalını getir, ardından aşağıdaki [kurulum adımlarını](#tekrar-çalıştırma) çalıştır.

- `bash tools/cloud/bootstrap.sh` resmî arşiv özetini, Flutter 3.38.4 ve Dart 3.10.3 sürümlerini doğruladı. Graphify yerel AST sorgusu, harita stilinde 11 ve il sınırlarında 1 test geçti. Kilitli paket kurulumu, analiz ve 526 Flutter testi geçti (çıkış 0). `pubspec.lock` değişmedi.
- [#3](https://github.com/can4hmet/citymate/pull/3) başı `59cf735` ile aynı Flutter arşivi kullanılıyor. #3 özeti manifestten okuyor ve Linux masaüstü önbelleğini indiriyor. Bu dal özeti sabitliyor, Git revizyonunu ve Dart sürümünü denetliyor, yerel doğrulama araçlarını da kuruyor. Aynı yoldaki iki betiği birleştirmeden önce tek sürüm seçilmeli. #3 bu görevde yeniden çalıştırılmadı.
- İzole Supabase CLI 3.6.0 ile üç migration uygulandı. Şema kontrolü, iki hesapla Mailpit onayı, giriş, yalnız kişiye ait profil ve dört rıza satırına erişim, hesap silme geçti (çıkış 0). Son kullanıcı, oturum, profil ve rıza sayıları 0/0/0/0. Bu kontrol tüm yetki kurallarını kapsamaz.
- Codemagic şeması ve 37 Bash adımı geçti. Salt okunur uygulama sorgusunda proje erişilebilir, yedi manuel akış için dönen dosya iş akışı kimliği sayısı sıfır. Ücret ve uzak derleme doğrulanmadı. Üretim ortamına dokunulmadı. Mobil derleme veya ortam yayını başlatılmadı.

**Sıradaki iş** — İlk açılışta kayıt veya giriş seçiminin yavaş tercih yazımı sırasında kaybolmasını gider. Bu kayıt yalnızca devir notudur. Geri almak için belge commit’ini geri çevir.

## 14 Aralık 2026 · Geliştirme planı

Ortam araçları `dev/cloud-readiness` dalında `3f11e55` ile kaydedildi. Önceki yerel çalışma notları bu kayıttan öncedir. [İlk geliştirme dönemi](teknik-plan.md) ve büyük adımlarda GitHub kayıt kuralı eklendi. Ürün kodu değişmedi. Sıradaki iş yeni görevde bu dalı getirip kurulumun kalıcılığını kontrol etmek. Ürün geliştirmesine başlama kararı sonrasında ilk hedef mevcut açılış ve giriş akışını doğrulamak.

## 14 Aralık 2026 · Yayımlanan ortamda yeni görev

Devir dalı `0069010d5ecd334c3f19de3f63e4da9168af8d0b`, ana dal `a622cc0`, #3 `59cf735`. Uygulama ağacı üçünde aynı. Amaç, temiz görevde geliştirme araçlarını geri kurup kilitli testleri ve yerel hesap akışını doğrulamak. Ürün kodu, uzak Supabase, Codemagic ayarları ve mağazalar değişmedi.

- **Bulut** — Çalışan ve yayımlanan yapılandırma aynı. Ağ kısıtlı. Dört özel alan adı etkin. Codemagic uygulama listesi, canlı YAML şeması, Flutter Linux sürüm listesi ve Supabase belgeleri HTTP 200 verdi. Önceki `/workspace/cm-tools` dizini bu görevde gelmedi. Kurulumu yeniden yaptık. Çalışan makinedeki araçlar yeni bir ortam yayınına dahil edilmedi.
- **Flutter** — #3 betiği ayrı temiz çalışma dizininde resmî Linux arşivini indirip SHA-256 ile doğruladı. Flutter stable 3.38.4 (`66dd93f9a27f`), Dart 3.10.3, DevTools 2.51.1, Java 21. #3 ve devir dalında ayrı ayrı kilitli kurulum ve analiz temiz, 526 test geçti, hata ve atlama yok (çıkış 0). Devir dalındaki betik mevcut resmî SDK ile denendi. Çevrimdışı kilitli kurulum da geçti. Paket kilidi değişmedi.
- **Araçlar** — Graphify 0.9.130 yerel AST ve `CityScreen MapSurfaceSpec` sorgusu geçti. SQL ayrıştırıcısı eklenince üç migration için 12 düğüm bulundu. Desteklenmeyen türler ve `tools/android/verify_sdk.gradle` uyarısı sürüyor. Harita stilinde 11 test ve 81 ili kapsayan 1 sınır testi geçti. Codemagic CLI 0.73.2 çalıştı.
- **Sınırlar** — `flutter doctor` Android SDK, Chrome ve Linux masaüstü araçlarını bulamadı. KVM yok. `maven.google.com` ve `cocoapods.org` bağlantıları proxy üzerinden 403 aldı. `dl.google.com` Android Maven meta verisi ve `pub.dev` erişilebilir. Bu Linux görevinde Android/iOS derlemesi, emülatör veya telefon testi yok.
- **Codemagic** — API yalnızca `GET /apps`. Etkin CityMate kaydı GitHub deposuyla eşleşiyor, ekip atanmış, yapılandırma kaynağı dosya. Yanıtın `fileWorkflowIds` dizisi boş. Yedi elle başlatılan akış canlı şemadan, 37 adım Bash sözdizimi kontrolünden geçti. Gradle wrapper izni `100755`. Uzak tarama sonucu, ekip tarifesi, ücret, derleme, çıktı ve Quick Launch doğrulanmadı.
- **Yerel Supabase** — Docker 29.9.2 çalışıyor, fakat `vfs` katmanları PostgreSQL indirilirken diski doldurdu. CLI 3.6.0 deneysel native modunda PostgreSQL 17.12, REST, Auth ve Mailpit sağlıklı. CLI indirme istemcisi DNS hatası verdiği için dört sabit GitHub sürümü geçici loopback sunucusu ve ortamın HTTPS vekiliyle sağlanıyor. CLI dosyaları yerel kilide göre denetliyor. Boş önbellekle ikinci kurulum geçti. Üç migration, public şema denetimi, iki hesapla Mailpit e-posta onayı, çıkış, parolayla giriş, hesaba özgü tek profil ve dört rıza satırı, kendi hesabını silme RPC'si geçti. Kullanıcı, oturum, profil, rıza sayıları sonda 0/0/0/0. Tüm yetki politikalarını veya gerçek posta teslimini kapsamaz.
- **İnceleme** — Uygulama kodu değişmeden `city-inspect --check` 15 kare üretti. İlk testte simge fontları eksikti. Test aracı artık `FontManifest.json` içindeki fontları yüklüyor. Açık ve koyu tema ile bildirim kareleri önceki üç PNG ile birebir eşleşti. Tanıtımda aynı kafe seçiliyken fark alt ok simgesinin 11 × 18 piksellik alanıyla sınırlı. Etkileşimli bekleme, kaydırma ve durdurma denendi. Bu bir widget testidir.

### Tekrar çalıştırma

Depo kökünde aşağıdaki komutları kullan. Kurulum betiği #3 taslağından türetildi. Yerel sürüm `/workspace/cm-tools` kullanır. #3 ile aynı arşiv özetini sabitler, önbellekteki Git ve Dart sürümlerini de kontrol eder. Masaüstü için ayrı önbellek indirmez. İki dalda aynı betik yolu olduğu için birleştirme sırasında tek sürümü koru. API anahtarını yalnız bulutun HTTP gizli değeri olarak sağla. Servis durumunu veya anahtarları yazdırma.

```bash
cd /workspace/citymate
bash tools/cloud/bootstrap.sh
source /workspace/cm-tools/activate
/workspace/cm-tools/ci/bin/python tools/cloud/check_ci.py
/workspace/cm-tools/start-local.sh
(cd app && city-inspect --check)
```

Yerel kontrol yalnız `/workspace/cm-local` altında çalışır. Migration kopyası değişmişse veya veritabanında hesap varsa durur. Durdurmak için `(cd /workspace/cm-local && supabase stop)` kullan. Geri almak için yerel araç değişikliklerini ve bu kaydı ayır, önceki devir dalına dön. Ana dalda veya uzak hizmetlerde geri alma gerekmiyor.

**Sıradaki tek iş** — Yerel kurulum betiklerinin kalıcı bulut yapılandırmasına alınmasını ve yeni bir görevde otomatik çalışmasını doğrula. Bu oturumda commit, push veya ortam yayını yapılmadı. Ücret ve yetki netleşmeden derleme, Quick Launch veya yayın başlatma.

## 14 Aralık 2026 · Ortam yayımlandı, yeni görevde doğrulama bekliyor

CityMate için yeni bir yapılandırma sürümü yayımlandı. Kurulum sohbetinin kaynak sürümü son yayımlanan sürümden farklı. Eski oturumda dört alan adı HTTP 403 verdi ve Codemagic anahtarı sürece aktarılmadı. Bu sonuç yeni sürümde anahtarın geçerliliğini göstermez.

**Sıradaki iş** — Yeni bir Codex Cloud sohbetinde `citymate` ortamını seç. Önce çalışan sürümü yayımlanan sürümle karşılaştır. Ayarları yeniden girmeden dört alan adını ve HTTP gizli anahtarının hazır olduğunu kontrol et. Anahtar değerini göstermeden yalnızca Codemagic uygulama listesinden CityMate erişimini doğrula. Flutter sürüm manifestini ve kurulu araçları denetle. Sonra aşağıdaki kurulum kontrollerine devam et. Yeni özellik, ücretli işlem, derleme başlatma veya üretim değişikliği yok.

## 14 Aralık 2026 · Bulut ortamı ve teknik devir

**Yayın öncesi not** — Ortam taslağının çalışan makineye uygulanıp uygulanmadığını kontrol et. Resmî Flutter arşivi ve Codemagic erişimini tekrar dene. Ücret ve yetki doğrulanmadan derleme veya Quick Launch başlatma. Yeni özellik çalışmasına geçme. [Çalışma sistemi ve yaklaşık bir yıllık plan](teknik-plan.md) bu oturumda oluşturuldu.

Ana dal `a622cc090a5ceebf7d09d9ec3aacd3f314fa820f`. Flutter analizi ve tam test paketi #3 başında (`59cf735`) çalıştı. Ana dal ile üç PR'ın `app/` Git ağacı aynı (`51132e8be911e5370fbbb4dd5d703b6d97001558`). Etkileşim kontrolü ana dal tabanlı `docs/engineering-handover` üzerinde yapıldı. Bu devir yalnız dokümantasyon ve test görüntüleri içerir.

### Doğrulama

| Alan | Gözlenen sonuç |
|---|---|
| Araçlar | Linux x86_64, Java 21, Flutter 3.38.4 (`66dd93f9a27f`), Dart 3.10.3, DevTools 2.51.1. Flutter kaynağı GitHub etiketiyle eşleşti. Sabit sürüm nedeniyle doctor kanal/upstream uyarısı veriyor. |
| Flutter | `flutter pub get --enforce-lockfile` geçti. Kilit dosyası değişmedi. `flutter analyze --no-pub` temiz. `flutter test --no-pub --concurrency=3 --reporter expanded` 526 geçti, 0 hata, 0 atlama. |
| Harita araçları | 11 stil testi ve 81 ili denetleyen 1 sınır testi geçti. İzole Python ortamında Shapely 2.2.0, TopoJSON 2.2. |
| Ajan ve beceriler | Altı TOML ile yönlendirme becerisi geçici dizinde yeniden üretildi ve kaynaklarla eşleşti. 39 Codex ve 33 Claude beceri dosyası envantere alındı. Bu dokümantasyon işinde altı ajan ayrı görevlerde çalıştırılmadı. `CLAUDE.md` ve ürün gereksinimleri aynı. |
| Graphify | İzole 0.9.130, yerel AST ve `CityScreen MapSurfaceSpec` sorgusu geçti. Desteklenmeyen dosya türleri ve `tools/android/verify_sdk.gradle` ayrıştırma uyarısı var. İlgili satırları kaynaktan doğrula. |
| Supabase | CLI 3.6.0 ve yalnız yerel Docker. PostgreSQL 17.12, Auth, REST, Kong, Mailpit. Üç migration uygulandı. Şema denetimi temiz. İki ayrı test hesabı oluşturuldu, her hesap yalnız kendi profilini ve dört rıza satırını okudu. İki hesap da kendi silme RPC'siyle silindi. Son kullanıcı, profil ve rıza sayıları sıfır. Bu deneme tüm yetki kurallarını, e-posta doğrulamasını veya uzak projeyi kapsamaz. |
| Codemagic | CLI 0.73.2 çalıştı. YAML ve Bash kontrolleri geçti. API ile şema adresleri ağda HTTP 403 aldı. Hesap, son derleme, artifact ve Quick Launch doğrulanmadı. |

### Etkileşimli ekran kontrolü

Gerçek `CityMateApp`, Türkçe yerelleştirme, depodaki fontlar, yönlendirici ve yerel Supabase istemcisi kullanıldı. Tercihler test belleğinde. Koordinatlar 390 × 844 mantıksal piksel. Dört tanıtım sayfası kaydırıldı, başlama düğmesine basıldı, koyu tema seçildi ve bildirim hazırlığına geçildi. İlk sürümde test aracının kapanışı takıldı. İstemci ve abonelik yaşam döngüsünü gerçek asenkron bağlama alıp tekrar çalıştırınca ek kontrol geçti. Dört kare iki çalıştırmada bayt düzeyinde aynıydı.

| Tanıtım | Tema seçimi | Koyu tema | Bildirim hazırlığı |
|---|---|---|---|
| [Ekran](kanit/2026-12-14/tanitim.png) | [Ekran](kanit/2026-12-14/tema-acik.png) | [Ekran](kanit/2026-12-14/tema-koyu.png) | [Ekran](kanit/2026-12-14/bildirim.png) |

Bu Flutter widget oturumunda işletim sistemi izinleri, güvenli depolama, uygulama içi canlı giriş, yerel MapLibre yüzeyi ve cihaz performansı doğrulanmadı. Android SDK ve KVM yok. iOS için macOS gerekir. Web ve Linux hedefleri depoda tanımlı değil. Önceki Mersin/Tarsus bulgusu açık.

### Yeniden çalıştırma

1. Her yeni kabukta `cd /workspace/citymate && source /workspace/cm-tools/activate`. Klasör yoksa kayıtlı ortam kurulum betiğini çalıştır. Bulut taslağında kurulum ve başlangıç yönergeleri mevcut. Yeni yayımlanmış bir görevden geri yükleme henüz denenmedi.
2. `/workspace/cm-tools/start-local.sh` izole `/workspace/cm-local` kopyasında Supabase'i başlatır ve iki geçici hesapla yerel kontrol yapar. Uygulama migration'larıyla kopya farklıysa durur. Gizli değer içerebilen CLI durum çıktısını paylaşma. Yerel veri dışında işlem yapma.
3. `cd /workspace/citymate/app && city-inspect --check` 15 kare üretip metinleri denetler. Elle inceleme için `city-inspect` çalıştır. İkinci kabukta `cd /workspace/cm-tools/view` ardından en yeni `frame-N.png` dosyasına bak. İlk geçişi tamamlamak için `printf '%s\n' wait >send && mv send next` kullan. Aynı yolla `'drag 355 420 -335 0'`, `'tap 199 798'` veya `stop` gönder. Her komuttan sonra yeni kareyi bekle. Görüntüler iki kat ölçekte. Kişisel veriyle kayıt yapma.
4. Resmî arşiv alan adı engelliyken test SDK'sı için Flutter GitHub etiketi ve Cirrus Labs'ın GHCR Linux amd64 imajındaki test önbelleği kullanıldı. OCI manifest özeti `sha256:987f5af471faccea4d8340a3ea01a7f0c8a44824452702e1997575c54d85e59c`, katman özeti `sha256:9cbe18f5667c067a537b3caa804fcddd85d24882b1134ba5d4ccd7d7e713db8e`. İkinci SDK dizininde SHA-256 ve paket kurulumu tekrar geçti. Resmî arşivle birebir karşılaştırma yapılmadı. Bu yolun kapsamı Linux analizi ve widget testleri.

### Pull request incelemesi

Üçü de bu incelemede açık taslak. GitHub başlık SHA'ları Git referanslarıyla eşleşti. Her birinde check-run ve commit status sayısı sıfırdı. Birleştirme yapılmadı.

- [#1](https://github.com/can4hmet/citymate/pull/1) · `b03bebf` · Dört iOS iş akışında paket kilidi zorlanıyor. Var olan analiz, test ve derleme adımlarında `--no-pub` var. Üç Android tanımı aynı, otomatik tetikleyici yok. Önizleme ve TestFlight kendi başına tam test paketi çalıştırmıyor. Aynı SHA için test kanıtı ve macOS derlemesi bekleniyor.
- [#2](https://github.com/can4hmet/citymate/pull/2) · `0fdcec0` · Önceki AGENTS metni korunmuş. Kalite kuralları uygun. Ortam erişimiyle ilgili ilk gözlemleri bu kayıtla güncelle. Yayımlama sırasını #3 ile tutarlı hale getir. Önce doğrula, sonra ürün sahibine sun.
- [#3](https://github.com/can4hmet/citymate/pull/3) · `59cf735` · `bash -n`, eksik checkout ve yarım SDK dizini hata kontrolleri geçti. Resmî manifest isteği HTTP 403 aldığı için bu betiğin uçtan uca kabulü açık. Mevcut önbellekte ayrıca Dart sürümünü ve SDK kaynağını denetle. Linux masaüstü önbelleği ile başsız test ihtiyaçlarını ayrı değerlendir.

Ücretli işlem, üretim değişikliği, otomatik derleme, ana dala gönderim veya yayın yapılmadı.

## Önceki devir

14 Ekim 2026. Önce `git status --short` ve son commit'leri kontrol et;
bu dosya bir devir notudur, test kanıtı değildir.

## Son iş — Android Codemagic APK akışları (Codex)

- Kullanıcı mevcut iOS YAML akışlarının Android APK karşılıklarını istedi.
  `android-apk`, `android-onboarding-test`, `android-preview` eklendi.
  Dört iOS akışı aynı kaldı; yedi akışın tamamı elle başlatılıyor.
- Ortak ortam: Flutter 3.38.4, Java 21, mevcut `supabase` grubu. SDK 37.0
  kurulumu var; SDK 37 modülleri Gradle'da açıkça 37.0 hedefini seçiyor.
  Paket kilidi korunur; normal/onboarding akışları analiz ve test çalıştırır.
- Öz denetim: Codemagic'in canlı JSON şeması, YAML mirası, tüm yeni Bash
  adımlarının sözdizimi ve eski iOS tanımlarının birebir eşitliği doğrulandı.
  İlk SDK kontrolü yalnız dosya varlığını deniyordu; kullanıcı CI'da
  `Failed to find target with hash string 'android-37'` hatası aldı.
  Dizin bağlantısı kaldırıldı; `compileSdkMinor = 0` uygulama ve eklentilere
  ortak uygulanıyor. Üç Android akışında gerçek AGP hedefi/boot classpath
  kontrolü (`tools/android/verify_sdk.gradle`) var. SDK Manager ve Flutter
  aynı SDK kökünü kullanıyor.
- Düzeltme doğrulaması: AGP kontrolü `:app` ve `:flutter_secure_storage`
  için `android-37.0` ve gerçek `android.jar` yolunu doğruladı.
  `flutter build apk --release --no-pub` + `ALWAYS_ONBOARDING=true` ile
  onboarding APK'sı yerelde başarıyla derlendi (89,5 MB). YAML şeması,
  üç Android akışının SDK kontrolü ve Bash sözdizimi geçti; iOS akışları aynı.
  Bu sonuç Codemagic makinesinde yeni bir derleme yapıldığı anlamına gelmez.
- Kullanıcının yeni logu: `Verify Gradle SDK targets` adımında
  `./gradlew: Permission denied`. `app/android/gradlew` Git izni `100644` idi.
  Yeni SDK kontrolü
  wrapper'ı Flutter build'den önce doğrudan çağırdığından temiz macOS/Linux
  checkout'unda çalıştırma izni gerekir. Git izni `100755` yapıldı; dosyanın
  içeriği değişmedi. İzin kontrolü önce başarısız, düzeltme sonrası başarılı;
  Bash sözdizimi de doğrulandı. Güncel commit ile yeni Codemagic derlemesi
  bekleniyor; bulutta başarılı APK henüz doğrulanmadı.
- Yerelde `flutter build apk --release --no-pub` ve `--debug --no-pub`,
  mevcut git dışı dart-define dosyasıyla başarılı: release 89,5 MB, debug
  yaklaşık 220 MB. Release derlemesinde CupertinoIcons fontu ve eski Android
  API kullanımı uyarıları var; derlemeyi durdurmadı. Onboarding varyantı ve
  geçici macOS SDK kurulumu bulutta ayrıca çalıştırılmadı.
- İmza mevcut debug anahtarı; bunlar test APK'ları, Play Store yayını değil.
  Keystore, backend ve cihaz kurulumları değiştirilmedi.
  Codemagic bulut derlemesi yapılmadı. Ayrıntılar `docs/gelistirme-ortami.md`.
- Sırada: Codemagic'te YAML'ı yeniden tara, istenen Android akışını elle
  çalıştır, APK'yı gerçek cihazda dene.
  Aşağıdaki harita/veri işleri önceki oturumdan devam ediyor.

## Önceki tamamlanan iş (18 Eylül 2026, Claude)

- `ae2f3ac`: 81 ilin ayrı ayrıntılı sınırları (A4).
- `48f7068`: kamera zoom sınırları (B1) + zoom kademeli stil ayarları (B2:
  mahalle/semt etiketleri artık sokak seviyesinde kaybolmuyor, bina belirmesi
  rampalı, z11 anayol geçişi çapraz-soluklu, uzun Türkçe adlarda etiket
  boşluğu, `boundary_state` şehir ekranında filtrelendi).
- `4c8e56e`: ajan pipeline'ı geri getirildi (Codex tek-ajana geçmişti),
  maliyet/risk kademeli inceleme kuralı eklendi, her ajan graphify-first
  yönelmeye zorlandı (planner/ui-agent'a Bash eklendi ki çağırabilsinler).
- `9180fd4`: Ponytail skill'i `.agents/skills/` altına kuruldu (altı dosya).
- `3b6acee`: ajan tanımları projeye özel bilgiyle donatıldı, yeni **data-agent**
  eklendi, Codex kopyaları artık üretiliyor.

## Ajan/araç düzeni — değişti, okumadan dokunma

**Altı ajan var**, dördü ana zincir (planner → ui-agent → builder → reviewer),
ikisi dışarıda: **supabase-agent** (şema, RLS, migration) ve yeni **data-agent**
(işletme/ulaşım verisi kaynak bulma, lisans kapısı, temizleme, `tools/` altındaki
Python hatları ve `docs/veri-kaynaklari.md` köken defteri). İşletme verisi işi
başladığında builder'a değil data-agent'a gider.

**`.codex/agents/*.toml` artık üretilen dosyalardır** — elle düzenleme.
Kaynak `.claude/agents/*.md`; düzenledikten sonra
`python tools/agents/sync_codex_agents.py` çalıştır. Aynı script
`dispatching-citymate-agents` skill'inin `.agents/` kopyasını da üretir.
(Sebep: ikisi bir kere zaten birbirinden ayrı düşmüştü.)

**İnceleme derinliği risk ile ölçeklenir**, alışkanlıkla değil — üç kademe
`dispatching-citymate-agents/SKILL.md` içinde: doküman/tek dosya mekanik iş =
kendi diff'ini oku, dispatch yok; gerçek özellik/UI = normal inceleme; üreteç
script'i, varlık hattı, RLS/auth/ödeme = bağımsız yeniden doğrulama. Aşağı
yuvarlama, yukarı yuvarla — ama her şeyi en üst kademede inceletme, bu oturumda
iki aracın da kotasını bitiren alışkanlık tam olarak buydu.

**`docs/kod-haritasi.md` içinde iki yeni bölüm var ve kod yazmadan önce
okunmalıdır:** "Tekrar eden tuzaklar" (hepsi bu depoda gerçekten çıkmış hata:
`build()` içinde `CurvedAnimation`, tek controller'ı paylaşan iki widget, drag
callback'e bağlanmış fling iptali, yazı ölçeğini yutan `FittedBox`,
`autoDispose`'suz family provider, `pumpAndSettle`'ı asan Riverpod retry) ve
"Test konvansiyonları" (gerçek `MapLibreMap` pump edilmez, `FakeMapSurface` /
`geo_fixtures` / `AmbientMotion.debugStill` nasıl kullanılır).

## Açık iş — sonraki tur bundan başlasın

**Etiket/ilk-kadraj bug'ı (Codex'in önceki notundan, henüz doğrulanmadı/düzeltilmedi):**
İlk kadrajda sağdaki Tarsus etiketi il maskesinde kesiliyor; harita üzerinde
Mersin adı görünmüyor. §2'nin "yalnızca şehir ismi + kademeli detay" hedefi
bu haliyle tamamlanmamış. Önce gerçek cihaz/emülatörde tekrar doğrula (B1/B2
commit'i bu bug'dan önce mi sonra mı çekildi belli değil), sonra kök nedeni
bul — muhtemelen `city_mask.dart`'ın maske/kenar katmanlarının kesişimi veya
`place_city_large`/`place_town` filtre mantığı.

**B3 (planın son fazı, hiç başlanmadı):** düşük donanımlı cihazda (Pixel 9,
profil modu) zoom taraması, bina katmanının z12'de açılırken kare düşürüp
düşürmediği, çevrimdışı davranışın (glyph sunucusu ağdan — §4'ün "hiçbir yazı
ağdan inmez" sözü şehir ekranında hâlâ kırık, bilinen ve kayıtlı) yazıya
dökülmesi.

**İşletme verisi (ayrı, büyük iş, hiç başlanmadı):** Foursquare Open Source
Places önerildi (ücretsiz, Apache 2.0 — Google Places ToS kalıcı depolamayı
yasaklıyor, bu yüzden elendi), konum doğruluğu + çalışma saatleri öncelik,
Mersin'den başlayıp tek tek genişleme. Bkz. `docs/harita-devralma.md`.

## Bilinen riskler

- `app/assets/map/openfreemap_base.json` **üretilen** dosya — asla elle
  düzenlenmez, `tools/map/pin_basemap_style.py` yeniden çalıştırılarak
  üretilir (canlı OpenFreeMap donor'unu çeker; donor kayması varsa
  beklenmeyen katman farkları çıkabilir, ayrı bir iş olarak ele alınmalı).
- Bu repo hem Claude hem Codex tarafından aynı anda düzenlenebiliyor —
  commit atmadan önce `git status`/`git diff` ile üstüne yazmadığından emin ol.

Kaynaklar: [Ponytail](https://github.com/DietrichGebert/ponytail),
[Codex yapılandırması](https://developers.openai.com/codex/config-reference/),
[AGENTS.md yüklemesi](https://developers.openai.com/codex/guides/agents-md/).
