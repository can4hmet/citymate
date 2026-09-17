# CityMate kod haritası

17 Eylül 2026, `cdc8833` kaynak yapısına göre güncellendi.
Bu belge sorumlulukları anlatır; yayın onayı değildir.
Eksikler: [Proje incelemesi](proje-incelemesi.md).
Çalıştırma: [Geliştirme ortamı](gelistirme-ortami.md).

## Depo

| Konum | Görev |
|---|---|
| `app/` | Flutter uygulaması, Android/iOS projeleri, testler ve varlıklar |
| `supabase/migrations/` | Auth şeması, RLS, tetikleyiciler ve RPC'ler |
| `tools/` | Ortam ayarları, coğrafi veri, harita stili ve görsel üretimi |
| `docs/` | Mimari, tasarım kararları, kurulum, lisans ve inceleme |
| `codemagic.yaml` | Elle başlatılan dört iOS derleme akışı |
| `.agents/skills/`, `.codex/` | Codex yönergeleri ve proje araç ayarları |
| `.claude/` | Önceki çalışma bağlamı ve skill kopyaları |
| `graphify-out/` | Git dışındaki yerel bilgi grafiği, geçmiş ve inceleme envanteri |

Android Studio'da `app/` açılır. iOS için GitHub'daki commit Codemagic'te
`ios-unsigned` ile derlenir; IPA Sideloadly/AltStore'a verilir.

## Açılış ve veri akışı

```mermaid
flowchart TD
  Main[main.dart] --> Boot[bootstrap.dart]
  Boot --> Env[Derleme zamanı bağlantı ayarları]
  Boot --> Secure[SecureSessionStorage]
  Boot --> SB[Supabase.initialize]
  Boot --> Prefs[SharedPreferences]
  Boot --> Scope[ProviderScope ve gerçek repository]
  Scope --> App[CityMateApp / MaterialApp.router]
  App --> Router[go_router]
  Router --> Gates[Splash + onboarding + oturum + seçili şehir]
  Gates --> Intro[İlk açılış]
  Gates --> Auth[Giriş / kayıt / doğrulama]
  Gates --> Picker[Türkiye il seçimi]
  Picker --> City[MapLibre şehir haritası]
```

`core/config/env_config.dart` gerekli derleme parametrelerini denetler.
`bootstrap.dart` tercihleri ve güvenli oturum deposunu kurar, Supabase'i başlatır,
gerçek `SupabaseAuthRepository` nesnesini provider'a bağlar. Eksik bağlantıda
üretim sessizce fake backend'e dönmez. `app.dart` tema ve router'ı birleştirir.

Oturum FlutterSecureStorage'da; tema, onboarding ve seçili şehir SharedPreferences'ta.
İstemci publishable/anon anahtarı bir sır veya yetkilendirme sınırı değildir;
kişisel verinin sınırı sunucudaki RLS ve grant kurallarıdır.

## Katmanlar ve ortak altyapı

Özelliklerde çoğunlukla `domain / data / application / presentation` düzeni
var: modeller/sözleşmeler, erişim/uygulama, durum yönetimi ve ekranlar.
Her klasör için katı bağımlılık garantisi yok; şehir çizim verisi Flutter
geometri türlerini de kullanıyor. Riverpod provider'ları elle yazılıyor;
`@riverpod` kod üretimi kullanılmıyor.

| Konum (`app/lib/` altında) | Görev |
|---|---|
| `core/routing/app_routes.dart` | Rota sabitleri, giriş/doğrulama URL üretimi |
| `core/routing/app_router.dart` | Ekran ağacı ve durum değişince router yenileme |
| `core/routing/auth_redirect.dart` | Misafir/üye/splash/onboarding kuralları, güvenli dönüş hedefi |
| `core/routing/app_route_transitions.dart` | Sayfa geçişleri ve azaltılmış hareket |
| `core/auth/secure_session_storage.dart` | Supabase oturumunun güvenli depolaması |
| `core/theme/` | Açık/koyu tema, anlamsal renkler, kategori paleti, tipografi ve tercih |
| `core/utils/` | Türkçe arama, kontrast, context kısayolları, azaltılmış hareket |

## Kimlik doğrulama — features/auth

- `domain/auth_repository.dart`: e-posta kaydı/girişi, telefon OTP, Google,
  şifre sıfırlama, onay tercihleri, çıkış ve hesap silme sözleşmesi.
- `domain/`: AppUser, auth durumları/hataları, şifre politikası,
  ConsentDecisions, doğrulama kanalı/amacı ve kayıt sonucu.
- `data/supabase_auth_repository.dart`: gerçek Supabase işlemleri;
  `supabase_auth_error_mapper.dart`: hata dönüşümleri.
- `data/fake_auth_repository.dart`: testlerdeki bellek içi uygulama;
  normal çalıştırmanın Supabase'siz modu değil.
- `application/auth_controller.dart`: repository ve auth durum provider'ları.
  `splash_gate.dart`: açılış animasyonu bitene kadar yönlendirmeyi bekletir.
- `presentation/screens/`: splash, giriş, kayıt, telefon, doğrulama,
  şifremi unuttum ve yeni şifre.
- `presentation/widgets/`: auth_shell, alternatif giriş, onay bölümü,
  pazarlama tercihi, şifre gücü, hesap kapısı ve marka görselleri.
- `form_validators.dart` / `auth_failure_messages.dart`: form kuralları
  ve Türkçe hata metinleri.

Apple girişi ve bazı hesap/onay işlemleri eksik. Eski belgelerdeki
`account_screen.dart`, `auth_scaffold.dart`, `otp_field.dart`,
`auth_notice.dart` güncel dosya adları değil. Hesap işlemleri Ayarlar'da;
ortak kontroller tasarım sisteminde.

## Şehir seçimi — features/city

`CityCanvasScreen`, Flutter `ProvinceCanvas` çizimi, jestler ve kamera
matematiği kullanır. Ülke ekranı native MapLibre yüzeyi değildir.
**81 ilin tamamı seçilebilir; isOpen ayrımı kaldırıldı.**

| Bölüm | Dosyalar / görev |
|---|---|
| Domain | `province.dart`: il; `canvas_camera.dart`: hareket; `map_fit.dart`: sınırı sığdırma |
| Veri | `province_repository.dart`: yerel atlas; `province_shapes.dart`: geometri; `province_labels.dart`: etiket |
| Çizim | `province_outline.dart`, `province_canvas_palette.dart`; `city_mask.dart`: dış alan maskesi |
| Tercih | `selected_city_controller.dart`: seçili slug |
| Ekran | `city_canvas_screen.dart`: arama/liste/seçim; `city_screen.dart`: tek şehir |
| Widget | Canvas, il listesi/arama sonucu, şehir kartı/dock ve görsel bitişler |

İl tercihi kaydedilince rota değişir. Ülkenin açılış hareketi ve şehrin varış
silueti mevcut; seçilen ile kesintisiz kamera uçuşu açık bir gereksinim.

## Native şehir haritası — features/map

`data/map_style.dart`, paketlenmiş OpenFreeMap stil iskeletini uygulamanın
anlamsal renkleriyle boyar. `presentation/widgets/city_map_view.dart`,
`MapSurfaceSpec` ve değiştirilebilir yüzey builder'ı üzerinden MapLibre'yi bağlar.
Testler native yüzey yerine fake yüzey verir.

Üretimde `CityScreen` bu yüzey altyapısını doğrudan kullanır. İlk kamera ilin
tam sınırını sığdırır. Kamera sınırı, ters maske ve kontur şehir odağını sağlar.
Dış alan opak maskeyle kapatılır; bu, motorun yalnız şehir içi tile indirdiği
anlamına gelmez. Stil hazır olunca native yüzey siluet üzerinde görünür.

Sınırlar ve stil yerel; harita tile'ları ağdan gelir. Tam çevrimdışı şehir
paketi, gerçek işletme ve ulaşım katmanları henüz yok.

## İlk açılış ve diğer özellikler

`features/onboarding/presentation/screens/first_run_flow_screen.dart`:
dört tanıtım → tema → bildirim/konum ön izni → Premium önizlemesi → hesap seçimi.
`onboarding_controller.dart` tamamlanmayı saklar; `ALWAYS_ONBOARDING`
özel test derlemesinde tekrar gösterir.

`slide_artwork.dart`, `onboarding_field.dart`, `permission_preview.dart`,
`theme_preview_card.dart`, `premium_offer.dart`, `slide_autoplay.dart`
görsel ve hareketi sağlar. Tanıtım çizimleri çalışan işletme/transit servisi değildir.

| Özellik | Görev / sınır |
|---|---|
| `settings` | Tema, hesap, izin, pazarlama tercihi ve hukuki bağlantılar; bazı satırlar yalnız mesaj gösterir. |
| `legal` | Belge modeli, sürümlü metin ve okuma ekranı; hukukçu onayı ayrıca gerekir. |
| `premium` | Teklif/plan önizlemesi; mağaza satın alma ve sunucu doğrulaması yok. |
| `showcase` | Debug tasarım vitrini; release'te rota eklenmez. |

Eski `features/home/home_screen.dart` özeti geçersiz; ana deneyim şehir
seçimi ve şehir ekranıdır.

## Tasarım sistemi

`design_system/tokens/`: renk, gradyan, boşluk, yarıçap ve metin ölçekleri.
Tema bağları `core/theme/` içinde. `icons/app_icons.dart`, Lucide ikonlarını
uygulamanın ortak arayüzüne bağlar.

`components/` genel buton/input/kart/chip/sheet/skeleton yanında
`neon_field`, `code_cells`, `mark_checkbox`, `flash_notice`, `provider_tile`
gibi özel kontroller içerir. Backdrop, cam yüzeyler ve `motion/ambient_motion.dart`
hareketi sağlar. Azaltılmış hareket ortak yardımcıyla okunur.

Manrope, Baloo Two ve Caveat lisanslarıyla paketlenir. Ülke etiketleri yerel
Flutter fontlarını kullanır; native harita yazı kaynağı ayrıca stil/MapLibre
üzerinden değerlendirilir.

## Backend

| Migration | İçerik |
|---|---|
| `20260816171932_auth_foundation.sql` | profiles, user_consents, indeksler, kayıt/güncelleme tetikleyicileri, RLS ve yetkiler |
| `20260817104029_account_deletion.sql` | Kendi hesabını silme RPC'si |
| `20260817195025_email_lookup.sql` | Şifre sıfırlama UX'i için e-posta varlığını sorgulayan RPC |

İşletme/menü/yorum/randevu/transit/abonelik tabloları yok. Migration dosyası,
canlı projeye uygulandığının kanıtı değildir. 17 Eylül'de yönetim API'si
`INACTIVE` döndürdü. [Backend README](../supabase/README.md) ve
[inceleme](proje-incelemesi.md) birlikte okunmalı.

## Araçlar ve varlık üretimi

- `tools/make_dart_define.ps1` / `.sh`: yerel istemci yapılandırması.
- `tools/geo/build_boundaries.py`: kaynak sınır/meta verisinden GeoJSON üretir.
- `tools/map/pin_basemap_style.py`: dış stil iskeletini sabitler, renk
  rollerini ayırır ve etiketleri düzenler.
- `tools/icons/process_logo.py`: gerçek logodan marka varlıkları/native ikonlar.
  Eski `make_launcher_icons.py` aynı çıktılarla çakışabilir.
- `tools/city/prepare_skyline.py`: kaynak görselden siluet. Diğer eski şehir
  üreticileri için temizlik raporuna bakılmalı.
- `tools/palette/oklch.py`: renk hesapları. Python araçlarının bağımlılıkları
  tek requirements dosyasında henüz sabitlenmemiş.

Kaynak/lisans: [Veri kaynakları](veri-kaynaklari.md).

## Testler ve Graphify

`app/test/` core/domain/widget ve sahte bağımlılıklı akışları test eder.
Auth testleri gerçek router'ı kullanır; canlı Supabase'e bağlanmaz.
Harita testleri geometri, stil, maske, kamera, 81 il varış ölçeği ve yüzey
sözleşmesini kapsar; telefonda MapLibre render'ını kanıtlamaz.

17 Eylül'de analiz temiz ve **510 test başarılı**. Gerçek SMS/OAuth, iPhone
izinleri, native harita ağı, düşük donanım ve uçak modu ayrıca cihazda
denenmelidir. `integration_test/` takımı yok.

```powershell
graphify query 'SupabaseAuthRepository auth_redirect' --budget 1200
graphify query 'CityScreen MapSurfaceSpec city_mask' --budget 1200
graphify query 'user_consents handle_new_user' --budget 1200
graphify update .
```

Mevcut grafik korunur; SQL desteği kuruludur. Dar sorgudan sonra kaynak/test
okunur. Grafik yönsüzdür; skill kopyaları gürültü oluşturabilir.
`codebase-memory` için ayrıca proje indeksi varsayılmamalı: devralmada
kullanılan mevcut beyin Graphify'dir.
