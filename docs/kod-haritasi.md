# Kod Haritası — hangi dosyada ne var

> Bir şeyi değiştirmek istediğinizde önce buraya bakın. Dosya adları
> değiştirilmedi çünkü Flutter/Dart dünyasında bu adlandırma (feature →
> katman → dosya) standarttır; bir dosyayı "daha anlaşılır" bir isme
> taşımak, o ismi bilen herkesin (ve arama sonuçlarının) kafasını karıştırır.
> Onun yerine burada her dosyanın ne yaptığı yazıyor.

## Düzenin mantığı

```
app/lib/
  main.dart          uygulamanın giriş noktası
  bootstrap.dart     açılışta ne kurulur (Supabase, depolama, hata yakalama)
  app.dart           MaterialApp: tema + router bağlanır

  core/              tüm özelliklerin ortak altyapısı
  design_system/     görsel dil: renk, tipografi, bileşen
  features/          ürünün kendisi, özellik özellik
    <özellik>/
      domain/        veri modelleri ve sözleşmeler (Flutter'a bağımlı değil)
      data/          sözleşmelerin gerçek uygulamaları (Supabase, sahte)
      application/   durum yönetimi (Riverpod provider'ları)
      presentation/  ekranlar ve widget'lar
```

**Kural:** `presentation` → `application` → `domain` yönünde bağımlılık
vardır, tersi yoktur. `domain` hiçbir şeyi bilmez, `data` yalnızca
`domain`'i bilir. Bu yüzden Supabase'i değiştirmek `data/` klasöründe
biten bir iştir.

---

## Kök dosyalar

| Dosya | Ne yapar |
|---|---|
| `main.dart` | `bootstrap()` çağırır ve uygulamayı çalıştırır. İçinde mantık yoktur. |
| `bootstrap.dart` | Açılış sırası: ortam değişkenleri kontrolü, Supabase başlatma, SharedPreferences, hata yakalama. Buraya bir şey eklemek uygulamanın açılışını yavaşlatır. |
| `app.dart` | `MaterialApp.router` — açık/koyu tema ve router burada birleşir. |

## core/ — ortak altyapı

| Dosya | Ne yapar |
|---|---|
| `core/config/env_config.dart` | `SUPABASE_URL` / `SUPABASE_PUBLISHABLE_KEY` derleme zamanında okunur. Yoksa uygulama bilerek durur. |
| `core/auth/secure_session_storage.dart` | Oturum anahtarını cihazın güvenli alanında saklar (§1.8). |
| `core/routing/app_routes.dart` | **Tüm URL'ler burada.** Yeni ekran = önce buraya bir sabit. |
| `core/routing/app_router.dart` | Rota tablosu: hangi yol hangi ekranı açar, hangi geçişle. |
| `core/routing/auth_redirect.dart` | **Kim nereye gidebilir.** Misafir/üye/oturum çözülmemiş kurallarının tamamı burada, tek saf fonksiyonda. |
| `core/routing/app_route_transitions.dart` | Ekranlar arası geçiş animasyonu; "hareketi azalt" açıkken sadeleşir. |
| `core/theme/app_theme.dart` | Açık ve koyu `ThemeData`. |
| `core/theme/app_color_scheme.dart` | Anlamsal renk rolleri (`background`, `surface`, `brand`…). Widget'lar `context.colors` ile buradan okur. |
| `core/theme/app_palette_families.dart` | Kategori (eczane, kafe…) ve ulaşım (metro, tramvay…) renkleri. |
| `core/theme/app_typography.dart` | Font ailelerinin `TextTheme`'e bağlanması. |
| `core/theme/theme_mode_controller.dart` | Açık/koyu/sistem tercihi ve kalıcılığı. `sharedPreferencesProvider` da burada. |
| `core/utils/context_extensions.dart` | `context.colors` kısayolu. |
| `core/utils/reduced_motion.dart` | "Hareketi azalt" ayarını okur. |
| `core/utils/accessible_foreground.dart` | Bir zemin üzerinde okunur metin rengi seçer (kontrast hesabı). |

## design_system/ — görsel dil

| Dosya | Ne yapar |
|---|---|
| `tokens/app_colors.dart` | Ham renk değerleri. **Renk değiştirmek istiyorsanız burası.** |
| `tokens/app_gradients.dart` | Marka gradyanı (buton, açılış, marka bandı). |
| `tokens/app_spacing.dart` | Boşluk ölçeği (8'in katları). |
| `tokens/app_radii.dart` | Köşe yarıçapları. |
| `tokens/app_text_styles.dart` | Metin stilleri (`display`, `heading`, `body`, `labelSmall`, `script`). |
| `icons/app_icons.dart` | **Tüm ikonlar tek isimden geçer.** İkon setini değiştirmek burada tek dosyalık iştir. |
| `components/buttons/app_button.dart` | Birincil / ikincil / metin butonu, yükleniyor durumu dahil. |
| `components/inputs/app_text_field.dart` | Etiketli, canlı doğrulamalı metin alanı. |
| `components/cards/app_card.dart` | Kart yüzeyi. |
| `components/chips/app_chip.dart` | Çip / etiket. |
| `components/sheets/app_bottom_sheet.dart` | Alttan açılan panel. |
| `components/navigation/app_top_bar.dart` | Üst çubuk. |
| `components/feedback/app_skeleton.dart` | İskelet yükleme (dönen halka yasak — §1.2). |
| `components/feedback/app_empty_state.dart` | Boş durum. |
| `components/surfaces/glass_surface.dart` | Cam yüzey (yalnızca bir şeyin üstünde yüzerken). |
| `components/glass/*` | Cam buton ve yüzeyin varyantları. |
| `components/backdrop/aurora_mesh.dart` | Giriş/kayıt ekranlarının hareketli renk zemini. |
| `components/backdrop/grain_overlay.dart` | İnce tane dokusu. |
| `components/backdrop/mesh_field.dart`, `transit_flow.dart` | Vitrin ekranındaki arka plan denemeleri. |
| `components/data/app_stat.dart` | "İri sayı" kalıbı (§10). |

## features/auth/ — giriş, kayıt, hesap

Uygulamanın en tamamlanmış parçası. Sözleşme → uygulama → ekran sırasıyla:

### domain/ (Flutter bilmez, saf Dart)

| Dosya | Ne yapar |
|---|---|
| `auth_repository.dart` | **Sözleşme.** Uygulamanın bir kimlik sağlayıcısından istediği her şey: kayıt, giriş, kod doğrulama, telefon, Google, rıza. Yeni bir yetenek eklemek önce buraya bir metot eklemekle başlar. |
| `app_user.dart` | Giriş yapmış kullanıcı (id, ad, e-posta, hesap türü). |
| `auth_state.dart` | `AuthUnknown` / `AuthGuest` / `AuthAuthenticated`. Yönlendirme bunun üzerine kurulu. |
| `auth_failure.dart` | Olabilecek tüm hatalar, kapalı küme olarak. Yeni bir hata eklemek onu işlemeyen her `switch`'i derleme hatasına düşürür — kasıtlı. |
| `password_policy.dart` | Şifre kuralları ve güç hesabı. |
| `consent_decisions.dart` | Kayıt sırasında neye onay verildiği + belge sürümü. |
| `verification_channel.dart` | Kodun e-posta ile mi SMS ile mi geldiği. |
| `verification_purpose.dart` | Kodun ne için geldiği: hesap etkinleştirme mi, şifre sıfırlama mı. Aynı ekran, farklı uç nokta. |
| `sign_up_outcome.dart` | Kaydın ardından oturum açıldı mı, yoksa doğrulama mı gerekiyor. Sunucunun "Confirm email" ayarını uygulamaya taşıyan tip. |

### data/ (sözleşmenin gerçek uygulamaları)

| Dosya | Ne yapar |
|---|---|
| `supabase_auth_repository.dart` | Gerçek sağlayıcı. Supabase'in tipleri burada uygulamanın kendi tiplerine çevrilir; `supabase_flutter` bu dosyanın dışına sızmaz. |
| `supabase_auth_error_mapper.dart` | Sunucu hatalarını `AuthFailure`'a çevirir. Tanınmayan hata asla tarif edilmez. |
| `fake_auth_repository.dart` | Bellek içi sahte sağlayıcı. **Tüm testler ve Supabase'siz çalışma bunun üzerinde.** Doğrulama kodu `FakeAuthRepository.validCode` = `123456`. |

### application/

| Dosya | Ne yapar |
|---|---|
| `auth_controller.dart` | `authRepositoryProvider` ve oturum durumu provider'ı. Ekranlar buradan okur. |
| `splash_gate.dart` | Açılış animasyonu bitene kadar yönlendirmeyi bekletir. |

### presentation/screens/

| Dosya | Ekran |
|---|---|
| `splash_screen.dart` | Açılış. Arkasında gidilecek ekranı çizer. |
| `sign_in_screen.dart` | E-posta + şifre ile giriş. Doğrulanmamış adres kod ekranına yönlendirilir. |
| `sign_up_screen.dart` | Kayıt formu (ad, e-posta, şifre, zorunlu onay). |
| `phone_sign_in_screen.dart` | Telefonla giriş **ve** kayıt — ikisi aynı ekran, çünkü aynı iki adım. |
| `verify_code_screen.dart` | 6 haneli kod ekranı. Hem e-posta hem SMS için aynı ekran. |
| `forgot_password_screen.dart` | Şifre sıfırlama isteği. **Adres kayıtlı değilse söyler** ve kayıt olmayı önerir — uygulamada bunu yapan tek ekran (bkz. `supabase/README.md`, `email_lookup`). |
| `new_password_screen.dart` | Sıfırlama kodu doğrulandıktan sonra yeni şifrenin belirlendiği ekran. "Tüm cihazlardan çıkış" varsayılan olarak açık. |
| `account_screen.dart` | Hesabım: kimlik, kampanya onayı anahtarı, hukuki belgeler, çıkış. |

### presentation/widgets/

| Dosya | Ne yapar |
|---|---|
| `auth_scaffold.dart` | Tüm auth ekranlarının ortak kabuğu: hareketli zemin + cam panel + klavye davranışı. |
| `otp_field.dart` | 6 kutulu kod alanı. Altında tek gerçek alan vardır (yapıştırma, SMS otomatik doldurma, geri silme bu yüzden çalışır). |
| `alternative_sign_in.dart` | "veya" satırı: Google, Apple, Telefon. |
| `consent_section.dart` | Kayıt formundaki zorunlu onay. |
| `marketing_consent_row.dart` | Hesabım'daki kampanya bildirimi anahtarı (§12: ayrı toplanır, geri alınabilir). |
| `password_strength_meter.dart` | Şifre kuralları, yazarken dolan. |
| `auth_notice.dart` | Hata / başarı bildirimi şeridi. |
| `brand_marks.dart` | Google ve Apple logoları (SVG/PNG). |

### presentation/ (kök)

| Dosya | Ne yapar |
|---|---|
| `form_validators.dart` | E-posta, ad ve telefon doğrulama; `normalisePhone` numarayı E.164'e çevirir. |
| `auth_failure_messages.dart` | **Hataların Türkçe karşılığı yalnızca burada.** Bir hata mesajını değiştirmek tek dosyalık iştir. |

## features/onboarding/ — ilk açılış akışı

| Dosya | Ne yapar |
|---|---|
| `domain/onboarding_slide.dart` | Dört tanıtım slaydının başlık ve metinleri. **Metin değiştirmek burada.** |
| `application/onboarding_controller.dart` | "Bu cihaz akışı gördü mü" bayrağı. |
| `presentation/screens/first_run_flow_screen.dart` | Akışın tamamı: slaytlar, tema, izinler, paywall, hesap seçimi. |
| `presentation/widgets/slide_artwork.dart` | Dört slaydın çizimleri (harita, hat ağı, indirme halkası, asistan sohbeti). |
| `presentation/widgets/onboarding_field.dart` | Akışın altındaki zemin: ızgara, yol, yol kenarındaki işletmeler, ufuktaki siluet. |
| `presentation/widgets/theme_preview_card.dart` | Tema seçimindeki üç önizleme. |
| `presentation/widgets/permission_preview.dart` | Bildirim ve konum izinlerinin ne kazandırdığını gösteren çizimler. |
| `presentation/widgets/premium_offer.dart` | Paywall: marka bandı, karşılaştırma tablosu, fiyat kartları, hukuki satır. |

## features/legal/ — hukuki belgeler

| Dosya | Ne yapar |
|---|---|
| `data/legal_documents.dart` | **Belgelerin metinleri ve sürüm numarası.** Metin güncellemek burada. |
| `domain/legal_document.dart` | Belge modeli. |
| `presentation/legal_document_screen.dart` | Belge okuma ekranı. |

## features/premium/, features/home/, features/showcase/

| Dosya | Ne yapar |
|---|---|
| `premium/domain/premium_plan.dart` | Aylık/yıllık plan bilgileri (fiyat, rozet). |
| `home/presentation/screens/home_screen.dart` | Ana ekran — şu an bir karşılama; harita artımıyla yerini alacak. |
| `showcase/**` | Yalnızca hata ayıklama derlemesinde açılan tasarım sistemi vitrini. Yayın derlemesinde rota bile kayıtlı değildir. |

---

## Testler

`app/test/` altındaki klasörler `lib/` ile aynı şekli izler:

| Klasör | Ne doğrular |
|---|---|
| `test/features/auth/auth_flow_test.dart` | Gerçek router üzerinde uçtan uca: giriş, kayıt, kod, telefon, Google, rıza. |
| `test/features/auth/auth_layout_test.dart` | Her auth ekranı küçük/büyük ekranda, iki temada, 1.3x yazıda taşmıyor mu. |
| `test/features/onboarding/first_run_flow_test.dart` | Slaytlar, adımlar, akışın bir kez gösterilmesi. |
| `test/core/**` | Yönlendirme kuralları, tema, kontrast. |
| `test/design_system/**` | Palet kuralları, tipografi ağırlıkları, bileşenler. |

## Backend

`supabase/migrations/` — şema, RLS politikaları ve tetikleyiciler.
Ayrıntı için [supabase/README.md](../supabase/README.md).
