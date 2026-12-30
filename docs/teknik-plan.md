# CityMate teknik çalışma planı

14 Aralık 2026 · Yaklaşık bir yıllık planlama ufku. Takvim sıralama içindir. Her aşamanın çıkış ölçütleri doğrulanmadan sonraki aşamayı açma. Bu plan ürün geliştirmesini kendiliğinden başlatmaz.

## Yeni oturumda başlangıç

1. `git status -sb`, `git log -3 --oneline` ve `git ls-remote origin refs/heads/master refs/heads/docs/engineering-handover` ile sürümleri kontrol et. Yerel değişiklikleri koru. Devir dalı birleşmediyse önce uzak dalı getir ve `git show origin/docs/engineering-handover:docs/calisma-durumu.md` ile son kaydı oku.
2. [AGENTS.md](../AGENTS.md), [çalışma durumu](calisma-durumu.md), [ürün gereksinimleri](urun-gereksinimleri.md) §1 ve ilgili bölüm esas alınır. [Kod haritası](kod-haritasi.md) ve [önceki inceleme](proje-incelemesi.md) başlangıç ipuçlarıdır. Eski tespitleri güncel sürümde tekrarla.
3. Bulutta her kabukta `cd /workspace/citymate && source /workspace/cm-tools/activate`. Flutter ve Dart sürümlerini denetle. Tanımadığın kaynakları okumadan önce `graphify query "<konu>" --budget 700` çalıştır. Dizin eksikse veya dal değiştiyse yerel AST ile `graphify update .` çalıştır. Sır içeren dosyaları dizine alma. Ücretli semantik çıkarım çalıştırma.
4. Önce açık engelleri yeniden dene. Her iş için tek hedef, kabul ölçütü, etkilenen dosyalar ve geri dönüş yöntemi kaydet. Ödeme, üretim veritabanı değişikliği ve mağazaya gönderim ayrı ayrı ürün sahibinin açık onayını gerektirir. Derleme ve önizlemenin maliyeti belirsizse başlatma.

## İnceleme ve kanıt

- Kapsamı küçük tut. Doküman değişikliğinde bağlantıları ve diff'i kontrol et. Uygulama değişikliğinde planner → tasarım kararı varsa ui-agent → builder → reviewer sırasını kullan. Veri kaynağı ve lisans için data-agent, şema ve yetki için supabase-agent katılır. Kimlik, ödeme, veri üretimi ve erişim denetiminde ikinci inceleyen sonuçları bağımsız üretir. Rol tanımının bulunması, inceleme yapıldığı anlamına gelmez.
- Ajan kaynağı `.claude/agents/`. Eşleme aracı `tools/agents/sync_codex_agents.py`. Kod ve tasarım kararları için [dağıtım kuralları](../.agents/skills/dispatching-citymate-agents/SKILL.md) geçerlidir. Ajan veya araç çalışmıyorsa ilgili işi taslakta bırak.
- Hata önce yeniden üretilir. İlgili test, analiz ve regresyon paketi ayrı kaydedilir. `app/` altında `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub`, `flutter test --no-pub --concurrency=3 --reporter expanded`, `git diff --exit-code -- pubspec.lock` çalıştır. Test sayısını ve çıkış kodunu kaydet. Coğrafi veri için kökten `/workspace/cm-tools/geo/bin/python -m unittest discover -s tools/geo`, harita stili için `python3 -m unittest discover -s tools/map` kullan.
- 30 Aralık 2026 tarihli tasarım tercihi yeni sayfalar için de geçerli. Giriş ve kayıttaki mavi ışığı, anlamlı renk vurgularını ve kısa geçişleri [Ayarlar örneğindeki](kanit/2026-12-30/ayarlar-gorunum/README.md) gibi kullan. Okuma alanlarını sade tut. Ek düğmelerden ve dikkat dağıtan hareketlerden kaçın. [Ayarlar profil kartında](kanit/2026-12-30/ayarlar-profil-karti/README.md) mavi ışığı kenarda tut, iç yüzeyi nötr bırak. Sistem hareketi azaltıyorsa geçişi atla.
- Görsel değişikliklerde önce üç tasarım referansı ve mevcut tasarım sistemiyle karşılaştırma yap. Açık/koyu tema, küçük ekran, büyük yazı, uzun Türkçe metin, hareketi azaltma, ekran okuyucu, ağsız kullanım, izin reddi, yükleme, boş ve hata durumlarını doğrula. İlk açılış ve geri dönüşleri kaydet. Widget, Android, iOS ve fiziksel cihaz kanıtını ayrı tut.
- Profil ölçümünde cihaz, işletim sistemi, sürüm, veri seti, senaryo ve tekrar sayısı aynı kalmalı. Başlangıç süresi, kare süreleri, takılma, bellek ve ağ tüketimini baz sürümle karşılaştır. §1.9 kapsamındaki 60 FPS ve 16 ms hedefini alt sınırdaki fiziksel Android cihazda ölç. Cihaz olmadan performans kabulü verme.
- Her oturum sonunda önce kaynak farkını incele, gerekli Graphify güncellemesini çalıştır. [Çalışma durumu](calisma-durumu.md) başına tarih, test edilen SHA, kapsam, karar, ölçüm/kanıt, geçmeyen veya koşulmayan kontroller, engel ve sıradaki tek işi ekle. Gizli değerleri, kişisel verileri veya ham servis günlüklerini ekleme. Yalnız amaçlanan dosyaları ayrı dala gönder. Uzak SHA'yı doğrula. Ana dala birleştirme ve yayın işlemlerini durum kaydından ayrı tut.

## İlk geliştirme dönemi · Tek şehirde temel keşif

[Ürün gereksinimleri §14](urun-gereksinimleri.md) sırasını izle. Her oturumda tek doğrulanabilir hedef seç. Kredi azaldığında yeni işe başlamadan önce çalışan kısmı ve kalan işi kaydet. Her tamamlanan büyük adımı ilgili testlerle ayrı commit olarak çalışma dalına gönder. Uzak SHA’yı doğrula, bağlantıyı paylaş. Ana dala birleştirme ayrı karardır.

| Sıra | İş | Tamamlanma kanıtı |
|---|---|---|
| 0 | Ortamı tekrarlanabilir kıl | Yeni görevde `dev/cloud-readiness` dalını getir. Önce araçların otomatik gelip gelmediğini kaydet. Eksikse `bash tools/cloud/bootstrap.sh` ile kur. Yerel Supabase ve kilitli testleri doğrula. #3 ile çakışan betiği birleştirme öncesinde karşılaştır. |
| 1 | Mevcut kullanıcı yolculuğunu doğrula | Tanıtım, izin reddi, misafir ve kayıtlı girişten şehir seçimine kadar kanıt topla. Apple ile giriş, iki adımlı doğrulama ve hesap kurtarma açıklarını ayrı kaydet. Cihaz gerektiren kontrolleri açık bırak. |
| 2 | Ayarlar bölümünü tamamla | Önce mevcut ekranları gereksinimlerle karşılaştır. İlk eksik bölümden başla. Tema ve tercihlerin yeniden açılışta korunduğunu, geri dönüşü ve erişilebilirliği test et. |
| 3 | Mersin haritasını doğrula | Yerel MapLibre yüzeyinde ilk kadrajı kaydet. Mersin adını, Tarsus etiketini ve il maskesini kontrol et. Tekrarlanan hatayı düzelt, yakınlaştırma ve çevrimdışı davranışı cihazda ölç. |
| 4 | Pilot keşfi tamamla | Veri lisansı ve güncelliğini doğrula. Bir kategoride harita, liste ve profil aynı işletmeyi göstermeli. Ardından diğer kategoriler, puan ve yorum akışlarını sırayla ele al. |
| 5 | Pilot sürümü değerlendir | Sunucu yetkileri, bakım ve sürüm uyumluluğu, moderasyon, reklam, gizlilik ve hukuk kontrollerini tamamla. Android ve iOS için aynı commit üzerinden cihaz kanıtı ve ayrı yayın kararı gerekir. |

İlk kullanıcı akışında engel çıkarsa önce onu çöz. Maliyet belirsizken mobil derleme veya Quick Launch başlatma. Premium, işletme yönetimi, ulaşım ve çevrimdışı paketler sonraki sürümlerde kalır.

## Ayarlardaki “Yakında” seçenekleri

29 Aralık 2026 tarihli kullanıcı önceliğine göre her iş için ana listedeki
kategori sırası ve sayfadaki satır sırası izlenir. İlgili işlem çalıştığında
ve test edildiğinde etiketi kaldır. Sağlayıcı ya da mağaza gerektiren
adımların yerel kanıtını ve yayım eksiğini ayrı kaydet.
[Hangi ayarın nerede tutulduğunu ve hangi testle sınandığını incele.](ayar-verileri.md)

| Sıra | Sayfa | İşler |
| --- | --- | --- |
| 1 | Hesabım | [Telefon](kanit/2026-12-29/telefon/README.md) ve [şifre değiştirme](kanit/2026-12-29/sifre/README.md) yerelde doğrulandı. [Bağlı hesaplar](kanit/2026-12-30/bagli-hesaplar/README.md) için gerçek sağlayıcı denemesi bekliyor. [Oturum listesi ve diğer cihazlardan çıkış](kanit/2026-12-30/oturumlar/README.md) yerelde doğrulandı. |
| 2 | Gizlilik ve güvenlik | [İki adımlı doğrulama ve kurtarma](kanit/2026-12-30/iki-adim/README.md) yerelde doğrulandı. [Uygulama kilidi](kanit/2026-12-30/uygulama-kilidi/README.md) Flutter testlerini geçti. Telefonda doğrulama bekliyor. [Konum tercihleri](kanit/2026-12-30/konum/README.md) yerel hesapla doğrulandı. [Engellenenler](kanit/2026-12-30/engellenenler/README.md) yerelde iki hesapla çalışıyor. Gerçek içerik yayımı bekliyor. [Verilerimi indir](kanit/2026-12-30/verilerimi-indir/README.md) yerel Supabase ve dosya ile doğrulandı. Cihaz testi bekliyor. |
| 3 | Bildirimler | [Bildirim türleri ve cihaz testi](kanit/2026-12-30/bildirimler/README.md) yerelde doğrulandı. [Sessiz saatler](kanit/2026-12-30/sessiz-saatler/README.md) hesap ve sunucu kararıyla çalışıyor. Fiziksel telefon kontrolü bekliyor. |
| 4 | Abonelik ve ödeme | [CityMate Premium erişimi](kanit/2026-12-30/premium/README.md) yerel hesaplarda doğrulandı. [Satın alımları geri yükleme](kanit/2026-12-30/geri-yukleme/README.md) yerelde test edildi. Gerçek mağaza yapılandırması ve cihaz doğrulaması bekliyor. |
| 5 | Görünüm | [Harita renkleri](kanit/2026-12-30/harita-renkleri/README.md) uygulamayı izler. [Sokak ve Uydu](kanit/2026-12-30/uydu/README.md) yerelde doğrulandı. [Yazı boyutu](kanit/2026-12-30/yazi-boyutu/README.md) etkin. Bu kategoride bekleyen satır kalmadı. |
| 6 | Konum ve harita | [Toplu taşıma](#konum-ve-harita) için kaynak incelemesi ve teknik ön kontrol yapıldı. Belediye yanıtı bekleniyor. [Mesafe birimi ve ölçek](kanit/2026-12-30/mesafe-birimi/README.md) etkin. |
| 7 | Veri ve depolama | [Önbelleği temizleme](kanit/2026-12-30/onbellek/README.md) Flutter testlerini geçti. Çevrimdışı şehirler bekliyor. |
| 8 | Erişilebilirlik | [Yüksek kontrast](kanit/2026-12-30/yuksek-kontrast/README.md) iki temada etkin. Bu kategoride bekleyen satır kalmadı. |
| 9 | Yardım ve destek | [Hata veya sorun bildir](kanit/2026-12-30/sorun-bildir/README.md) Flutter ve yerel Supabase üzerinde doğrulandı. [Mağaza bağlantısı](kanit/2026-12-30/magaza/README.md) yerelde sınandı. Yayın ve cihaz doğrulaması bekliyor. |

### Engellenenler için ilk gerçek hedef

30 Aralık 2026 · [Engelleme ve kaldırma](kanit/2026-12-30/engellenenler/README.md)
Flutter ve yerel Supabase üzerinde geçici yayınlarla doğrulandı. Yazar,
yayımlanmış yorumdan çözümlenir. Özel profil, e-posta ve telefon araması
yok. İşletme engeli harita, liste, arama ve yorumları kapsar. Yazar engeli
o kişinin tüm işletmelerdeki yorumlarını gizler. Engeller hesaba özgüdür.

**Gerçek yayın bekliyor** — [Harita altlığı](veri-kaynaklari.md) bir işletme
kataloğu sağlamıyor. Mersin'deki ilk hastane için kaynağı, kalıcı kimliği,
kullanım ve yayım hakkını, güncelleme tarihini, doğrulanmış koordinatı
ve geçerlilik süresini kaydet. İl sınırı içinde olduğunu ayrıca doğrula.
Yorumlarda yayımlanmasına izin verilmiş görünen adı kullan. İşletme
sahipliğini hesap türünden çıkarma. [Yayım koşulları](supabase-kurulum.md#3f-engellenenler)
sağlanmadan gerçek veri yükleme.

### Kişisel veri aktarımı

[Verilerimi indir](kanit/2026-12-30/verilerimi-indir/README.md) sunucudaki
oturum sahibinin verilerini tek bir JSON dosyasına yazar. [Veri kapsamı ve
yayım kontrolleri](supabase-kurulum.md#3g-verilerimi-indir) kayıt konumunu,
oturum denetimini ve telefon testlerini açıklar.

### Bildirimler

[Test bildirimi gönder](kanit/2026-12-30/bildirimler/README.md) kullanıcı
dokunduğunda yalnız o cihazda çalışır. Beş tür için anlık bildirim,
e-posta ve SMS seçimleri sunucudadır. Hesap tercihleri, işletim sistemi
izinleri ve pazarlama rızası ayrıdır. [Gönderim kararı](supabase-kurulum.md#3h-bildirim-türleri)
yerel yığında sınandı. Uzaktan iletim, mağaza hak doğrulaması ve gerçek
gönderim için sağlayıcı kurulumu ve ayrıca onay gerekir.

[Sessiz saatler](supabase-kurulum.md#3i-sessiz-saatler) hesapta kapalı başlar.
Seçilen dilimde başlangıç dakikası dahil, bitiş dakikası hariçtir.
Saatler ve kanal tercihleri ayrı kaydedilir. Elle başlatılan test bağımsızdır.

### Abonelik ve ödeme

[Premium ekranı](kanit/2026-12-30/premium/README.md) erişim durumunu ve
tarihleri sunucudan okur. Ödeme, fiyatlandırma ve gerçek mağaza doğrulaması
hazır değildir. Tanıtımdaki plan tutarları mağaza fiyatı sayılmaz.

[Geri yükleme](supabase-kurulum.md#3k-satın-alımları-geri-yükleme)
mevcut hakları mağazadan doğrulamak üzere geliştirildi. Yerel testlerde
mağaza yanıtları benzetildi. Yeni satış, mağaza hesabıyla işlem eşleştiren
ilk satın alma, mağaza bildirimleriyle sürekli güncelleme ve test mağazası
denemeleri bekliyor. Bu işler bitmeden üretimde etkinleştirme.

### Görünüm

30 Aralık 2026 tarihli ürün kararıyla il seçimi ve şehir haritası yalnız
uygulamanın açık ve koyu renklerini izler. Harita için ek renk seçimi,
hesap tercihi veya Premium ayrıcalığı yok. Dört kategoride yedi ayar kaldı.

[Varsayılan harita görünümü](kanit/2026-12-30/uydu/README.md) bu cihazda
saklanır. Sokak ve Uydu arasında geçiş renkleri değiştirmez. 81 il için
[Sentinel-2 görüntüleri ve lisans kaydı](veri-kaynaklari.md#uydu-görünümü--copernicus-sentinel-2)
mevcut. İki temada yerel çizim, etiket kuralları, il maskesi, kamera ayarları
ve ağ hatasında geri dönüş test edildi. Yayından önce her iki mobil platformda
canlı OpenFreeMap verisini, hızlı geçişte kamera konumunu, zayıf bağlantıyı,
bellek tüketimini ve yakın planda okunabilirliği denetle.

[Yazı boyutu](kanit/2026-12-30/yazi-boyutu/README.md) başlangıçta
telefonun ayarına uyar. Cihazda saklanan Büyük ve Daha büyük tercihleri
sistemin hesapladığı her boyutu ayrı ayrı %10 veya %20 büyütür. Kayıt
hatası, yeniden açılış, küçük ekran, iki tema, uzun metinler ve harita
etiketleri yerelde denetlendi. Yayından önce gerçek cihazda TalkBack,
VoiceOver ve işletim sisteminin farklı yazı ölçekleriyle kontrol et.

### Konum ve harita

**Mesafe birimi** — Kilometre ve Mil cihazda tutulur. Açık ve koyu temada,
Sokak ve Uydu görünümlerinde kamera ölçeğine bağlandı. [Kayıt ve
önizlemeler](kanit/2026-12-30/mesafe-birimi/README.md). Gerçek Android ve
iOS cihazlarında hareket, ekran okuyucu ve kaynak düğmesi erişimini doğrula.

**Belediye yanıtı bekleniyor** — Toplu taşıma katmanı. [Mersin belediye otobüslerinde](veri-kaynaklari.md#mersin-belediye-otobüsleri--30-aralık-2026)
10M hattının iki yönü incelendi. Tarife günlerinin tamamı, yayın tarihi,
güncelleme yöntemi ve yeniden dağıtım hakkı henüz doğrulanmadı.

1. [Başvuru](mersin-ulasim-veri-talebi.md) 30 Aralık 2026'da gönderildi. Belediyenin yanıtını aynı yazışmada kontrol et. Ticari kullanım, saklama, çevrimdışı dağıtım, atıf ve güncellik koşullarını belgeleyip kaynak kaydına işle.
2. Onaylı GTFS paketi varsa [yerel kontrol](../tools/transit/README.md) ile hafta içi, cumartesi, pazar ve istisna tarihlerini birlikte denetle. Sefer olmayan günle tarife dönemi dışındaki günü ayır. Farklı bir resmî format sağlanırsa aynı kontrolleri ona uyarla. Dönüş yönünü gidiş çizgisini ters çevirerek üretme. Durak sırasını ve kalkışları bağımsız doğrula.
3. [Ürün kapsamını](urun-gereksinimleri.md#5-toplu-taşıma-katmanı) ve [harita kararlarını](harita-devralma.md) izle. Ulaşım aramasını işletmelerden ayrı tut. Gerçek veri, Sokak ve Uydu katmanları, kaynak tarihi, çevrimdışı durum ve kayıtlı tercih birlikte doğrulanana kadar satırı etkinleştirme.

### Veri ve depolama

**Çevrimdışı şehirler** — [Mersin harita kapsamı ve ölçüm aracı](cevrimdisi-harita.md)
hazır. 81 ilin sınırı ve uydu görüntüsü zaten uygulamada. Mersin'de
6–12 düzeylerinde il çizgisiyle kesişen 463 karo var. Mevcut bölge
indirmesi dikdörtgen kullandığından 871 karo ve 103 ek kaynak bekleniyor.
6–14 aralığı için karşılaştırma 6.056 ve 12.970 karo.

- Yeniden dağıtıma uygun gerçek bir arşiv temin edildiğinde önce
  [kaynak kaydını](veri-kaynaklari.md#mersin-çevrimdışı-harita-kapsamı) tamamla.
  Yerel ölçümle gerçek aktarımı ve kurulum boyutunu karşılaştır. Genel
  karo sunucusundan toplu indirme yapma. Belediye verisini izin gelmeden ekleme.
- [Ürün kapsamı](urun-gereksinimleri.md#9-çevrimdışı-kullanım) uyarınca
  açık şehir ve sunucuda doğrulanmış Premium erişimiyle şehir kartından
  indirme, ayarlardan yönetim sağla. Eksik içeriği hazır gösterme. Fiziksel
  Android ve iOS üzerinde bağlantı kesintisini, yeniden açmayı, yakınlaştırma
  sınırlarını, duraklatmayı, sürdürmeyi, güncellemeyi ve silmeyi doğrula.

[Önbelleği temizle](kanit/2026-12-30/onbellek/README.md) işlemi tamamlandı.
MapLibre GL 0.27.0 yalnızca geçici kayıtları temizliyor. Fiziksel Android
ve iOS kontrolünde önce bir bölge indir, başka bir bölgeyi çevrimiçi gez,
önbelleği temizle ve uçak modunda indirilen bölgenin açıldığını doğrula.
Ardından bağlantıyı aç ve geçici verilerin yeniden geldiğini kontrol et.
[Bulut ağ listesini](ag-erisimi.md) mobil cihaz izinlerinden ayrı değerlendir.

[Canlı ağ denemesinde](kanit/2026-12-30/canli-harita/README.md) Linux
harita yüzeyinde Mersin adı görünmedi ve Tarsus etiketi il sınırında
kesildi. İlk cihaz turunda Android ve iOS ile karşılaştır.

### Erişilebilirlik

[Yüksek kontrast](kanit/2026-12-30/yuksek-kontrast/README.md) cihazda
saklanır. Telefon yüksek kontrast bildirirse bu tercih önceliklidir.
Flutter 3.38.4 ile Android'de elle seçim kullanılabilir. iOS'ta sistem
ayarını ve uygulama tercihini birlikte dene. Fiziksel cihazda TalkBack
ve VoiceOver ile anahtarı, odak sırasını ve açık formda yazının korunmasını
doğrula. Harita ve kategori renklerini ayrı değerlendir.

### Yardım ve destek

[Hata veya sorun bildir](kanit/2026-12-30/sorun-bildir/README.md)
misafir ve üye için yerelde doğrulandı. Aynı gönderim iki kez kaydedilmez.
Üye bildirimleri hesap dosyasına dahil. Canlıya geçişte
[saklama süresi, belge sürümü ve dağıtım adımlarını](supabase-kurulum.md#3l-sorun-bildirimleri)
tamamla. Destek adresini kopyalama ve güvenlik iletişimi korunuyor.

[Uygulamayı değerlendir](kanit/2026-12-30/magaza/README.md) için bağlantı,
mağaza yoksa tarayıcıya geçiş, iptal ve hata durumları yerelde sınandı.
Türkiye mağaza kayıtları ve yayıncı kimlikleri doğrulanana kadar ilgili
platformda “Yakında” korunur. Canlı mağaza ve fiziksel cihaz denemesi bekliyor.

**Sıradaki bağımsız iş** — [Mersin ilk kadrajı](kanit/2026-12-30/canli-harita/README.md).
Mersin adının görünmemesini ve Tarsus etiketinin sağ kenarda kesilmesini iki
temada tekrar ölç. Etiket, maske ve kamera etkilerini ayır. Gerçek görüntüyle
doğrula. Belediye verisi ve toplu çevrimdışı indirme izinleri bekliyor.

## İş sırası

| Öncelik | İş | Çıkış ölçütü |
|---|---|---|
| P0 | Bulutun tekrar kurulması | Yeni görevde Flutter 3.38.4, Dart 3.10.3, paket kilidi, Graphify sorgusu, analiz ve tam testler geçer. #3 resmî indirme yolu ayrıca doğrulanır. |
| P0 | Güvenli test altyapısı | İzole Supabase üzerinde migration, iki kullanıcıyla veri ayrımı, kayıt, oturum, onay ve silme doğrulanır. Mobil önizleme yalnız ayrı test projesine bağlanır. |
| P0 | Mobil önizleme | Codemagic'te salt okunur erişim, ekip ve maliyet kontrolü. Aynı SHA için Android APK ve iOS simulator çıktısı, açılış ve etkileşim kanıtı. Android Gradle izinleri ile SDK 37.0 kontrolü dahil. |
| P0 | Açık PR'lar | Her başlık değiştiğinde taban ve uç SHA, içerik, CI sonuçları ve riskleri yeniden incele. #1 macOS derlemesi, #2 güncel ortam bilgisi, #3 temiz kurulum doğrulaması. |
| P1 | İlk cihaz turu | Şehir seçimi, Mersin ilk kadrajı, Tarsus etiketinin kesilmesi, yakınlaştırma, iki tema ve çevrimdışı yazı davranışı için [harita devri](harita-devralma.md) ile karşılaştırmalı kanıt. Önce gözlem. |
| P1 | Güvenlik ve erişilebilirlik | Kayıt yolları arasında rıza kanıtı, zaman damgası, yaklaşık konum, hesap kurtarma ve oturum sonlandırma risklerini ayrı testlerle değerlendir. |

## Yaklaşık bir yıllık yön

| Dönem | Odak | Karar için kanıt |
|---|---|---|
| Ay 1–2 | Güvenilir kurulum, erişim, mevcut davranışın kaydı | P0 kontrolleri, iki mobil platform, fiziksel cihaz planı, güvenlik risk listesi |
| Ay 3–4 | Kimlik, izinler, tasarım sistemi ve erişilebilirlik | Regresyon matrisi, rol ayrımı, ekran incelemeleri ve hata senaryoları |
| Ay 5–7 | Tek şehirde harita, veri güvenilirliği ve performans | Mersin pilotu, kaynak lisansları, gerçek sınırlar, ağ kaybı ve cihaz profilleri |
| Ay 8–10 | §14 sürüm 1 kapsamında pilot keşif ve operasyon hazırlığı | Yalnız onaylanmış kapsam, doğrulanmış işletme verisi, moderasyon, sunucu yetkileri, ölçülen performans |
| Ay 11–12 | Pilot değerlendirmesi, güvenlik, hukuk ve dağıtım hazırlığı | §1.12–1.13 ve §13 kontrol listesi, geri dönüş denemesi, açık risk kararı ve ayrı yayın onayı |

Her ay kapsamı ve riskleri tekrar değerlendir. Eksik kalite kanıtı süreyi uzatır. Premium, ulaşım, çevrimdışı paketler ve Pusula için §14 sırasını koru. Bu belge yeni ürün geliştirme veya yayın izni vermez.
