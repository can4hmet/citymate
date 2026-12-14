# CityMate — bulut geliştirme ve kalite kapıları

14 Aralık 2026 · Devralma ve ortam planı. Ürün gereksinimlerinin yerine geçmez.

## Mevcut durum

- GitHub: `can4hmet/citymate`, ana dal `master`. Okuma ve ayrı dalda commit/PR oluşturma doğrulandı.
- Flutter 3.38.4 / Dart 3.10.3, kilitli paketler ve Java 21 korunacak. Mevcut sohbet terminalinde Flutter/Dart/Graphify/Android SDK yok; GitHub'a doğrudan git bağlantısı DNS hatası veriyor. Bu yüzden gerçek Flutter analizi veya emülatör testi bu ortamda yapılmış sayılmaz.
- Codemagic: mevcut `preview` (iOS simulator) ve `android-preview` (APK) akışları elle başlatılıyor. Hesap/derleme/Quick Launch erişimi bu sohbetten doğrulanamadı. Otomatik derleme veya yayın açılmadı.
- Supabase: proje 14 Aralık'ta yönetim sorgusunda INACTIVE. Yeniden etkinleştirilmedi. Canlı auth ve veri testleri bloklu.

## Kurulum ve doğrulama sırası

1. Codex Cloud'da web/masaüstü üzerinden CityMate deposuna bağlı bir ortam oluştur ve yayınla. Flutter/Dart sürümünü mevcut depoyla eşleştir; Android işlerinde Java 21 ve mevcut SDK 37.0 gereksinimini koru. Mevcut ağ ve kurulum izinlerini doğrula. Graphify ve ajan yapılandırmalarını AGENTS.md'ye göre hazırla; araç yoksa eksikliği kaydet. [Codex Cloud](https://help.openai.com/en/articles/20001545-using-codex-cloud).
2. Temiz checkout üzerinde `git status --short`, `flutter --version`, `flutter doctor -v`; `app/` altında `flutter pub get --enforce-lockfile`, `flutter analyze --no-pub`, `flutter test --no-pub`. Sonuçları commit SHA ile kaydet. Gerçek anahtarlar yalnız güvenli ortam değişkenlerinde; repoya veya sohbete kopyalama.
3. Codemagic'te uygulama erişimini doğrula. Mevcut manuel `android-apk` akışıyla son Gradle düzeltmesini doğrula. Sonra `android-preview` veya `preview` akışından uygun artifact üret. [App Preview](https://docs.codemagic.io/yaml-distributing/app-preview/). Quick Launch takım hesabı ve ücretli kullanım gerektirebilir; ücretli oturum için sahibin onayını al. Yetkili tarayıcı erişimi olmadan canlı görüntüleme yapılmış sayılmaz.
4. Supabase yeniden etkinleştirme durumunu sahibiyle değerlendir; mevcut üretim verisini değiştirmeden ayrı test ortamı planla. Auth ve migration kabul testleri canlı/test backend hazır olmadan tamamlanamaz.
5. İlk görsel kabul: şehir seçimi, Mersin ilk kadrajı, Tarsus etiketi, zoom ve her iki tema. Ekran görüntüsü/cihaz/OS/commit bilgisi kaydet; sonra açık harita hatasına müdahale et.

## Her özellik için kabul kaydı

- Gereksinim ve tasarım referansları, değişiklik kapsamı, riskler.
- İlgili testler, analyzer, gerekli derleme; beklenen/hata/boş/yükleme/offline/izin durumları.
- Görsel özelliklerde çalışan uygulama kanıtı: Android ve iOS, küçük ekran, erişilebilirlik; gerçek cihaz doğrulaması ayrıca belirtilir.
- Güvenlik ve lisans kontrolleri, bağımsız inceleme derinliği AGENTS.md'ye uygun.
- Açık bloklar ve bir sonraki adım. Eksik kanıt varsa taslak; yayın için ürün sahibinin onayı.

Bir yıllık ufuk tahmini ürün vizyonudur, teslimat taahhüdü değildir. Her aşama bir önceki kabul kapısının kanıtına göre ilerler.
