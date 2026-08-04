# CityMate — Alt Ajan Mimarisi Tasarımı

**Tarih:** 2026-08-04
**Durum:** Onaylandı

## Amaç

CLAUDE.md'de tanımlanan CityMate projesi çok geniş kapsamlı (kullanıcı tarafı,
işletme tarafı, yönetim paneli, backend/güvenlik, toplu taşıma, tasarım
sistemi, freemium/ödeme, hukuki belgeler, mağaza hazırlığı). Bu kapsamı tek bir
oturumda tutmak yerine, her biri net bir sorumluluk alanına sahip kalıcı
Claude Code alt ajanları (`.claude/agents/*.md`) kurulur. Bu ajanlar proje
boyunca tekrar tekrar çağrılabilir; bu adımda kod yazılmaz, yalnızca ekip
yapısı ve görev listeleri kurulur.

## Kapsam Kararı

Kullanıcıyla üç soruda netleşti:
1. Ajanlar kalıcı rol tanımları olacak (şimdi paralel çalışmaya başlamayacaklar).
2. Granularite: CLAUDE.md'nin alt başlıklarına göre ~12-15 yerine daha ayrıntılı,
   16 ajanlık bir kırılım seçildi.
3. Teknoloji: Flutter (CLAUDE.md §1.4'teki pub.dev/Flutter Gems referansından).

## Ajan Listesi (16)

| # | Ajan | Kapsam (CLAUDE.md) |
|---|---|---|
| 1 | `tasarim-sistemi` | §1.3-1.5, §10 — tasarım araştırması, hareket/animasyon standardı, renk/tipografi/bileşen sistemi |
| 2 | `kimlik-dogrulama` | §1.11 — kayıt, doğrulama, giriş, misafir modu, şifremi unuttum, oturum, hesap birleşme/kurtarma |
| 3 | `sehir-harita` | §4 — şehir seçimi (imza zoom geçişi), şehir haritası, Sokak/Uydu görünümü |
| 4 | `kategori-kesif-arama` | §4 — kategori filtreleme, liste görünümü, arama |
| 5 | `isletme-profili-menu` | §4 — işletme profil sayfası, dijital menü görüntüleme |
| 6 | `puanlama-yorum` | §4 — 5 yıldız puanlama, yorum yazma/sıralama, raporlama |
| 7 | `randevu-sistemi` | §4, §6 — kullanıcı randevu akışı + işletme müsaitlik/onay yönetimi |
| 8 | `favoriler-bildirim-nobetci` | §4 — favoriler/koleksiyonlar, nöbetçi eczane, bildirimler |
| 9 | `hesap-ayarlar` | §4 — geniş Ayarlar bölümü |
| 10 | `toplu-tasima` | §5 — hatlar, duraklar, hat detayı, 3 yolculuk bulma yolu, işletmeye ulaşım |
| 11 | `isletme-paneli` | §6 — işletme doğrulama, profil/menü yönetimi, yorum yanıtı/itiraz, performans özeti |
| 12 | `yonetim-moderasyon` | §7 — içerik moderasyonu, doğrulama onayı, şehir/veri yönetimi, kullanıcı yönetimi, uygulama durumu |
| 13 | `freemium-premium-odeme` | §8, §11 — ücretsiz/Premium ayrımı, IAP, reklam yerleşimi, geri yükleme |
| 14 | `backend-guvenlik-performans` | §1.7-1.9, §9 — katmanlı mimari, sunucu doğrulama/yetkilendirme, OWASP MASVS, hız/kararlılık standardı, çevrimdışı senkronizasyon altyapısı |
| 15 | `hukuki-uyumluluk` | §12 — Kullanım Koşulları, Gizlilik Politikası, KVKK, açık rıza metinleri, abonelik sözleşmesi |
| 16 | `yayin-magaza-hazirlik` | §13 — mağaza listeleme, yaş derecelendirmesi, gizlilik beyanı, test hesabı, sürüm notları |

## Dosya Şablonu

Her ajan dosyası şu bölümlerden oluşur:
- **Frontmatter:** `name`, `description` (ne zaman kullanılacağını net belirten
  tetikleyici anahtar kelimelerle). `tools`/`model` alanı belirtilmez — üst
  oturumdan tam araç erişimi devralınır (CLAUDE.md §1.10'daki gereksiz katman
  eklememe ilkesiyle tutarlı).
- **Rol:** Ajanın CityMate bağlamındaki tek cümlelik kimliği.
- **Sorumluluk Alanı:** Kapsadığı özellik/ekranların maddeler halinde listesi.
- **Bağımlılıklar:** Hangi diğer ajanların çıktısına dayandığı / hangi
  ajanları beslediği.
- **Kalite Kapısı:** İlgili CLAUDE.md bölümlerine (özellikle §1.6 Sayfa
  Tamamlama Kuralı) referans.
- **Görevler:** Sürüm 1-4'e (§14) göre gruplanmış, CLAUDE.md metninden türetilen
  somut checklist maddeleri. Zorunlu çekirdek kapsamına giren ajanlarda
  (`hukuki-uyumluluk`, `backend-guvenlik-performans`, `yonetim-moderasyon`)
  §1.13'teki "Zorunlu çekirdek" / "Ölçek büyüdükçe" ayrımı ayrıca işaretlenir.

## İndeks Dosyası

`.claude/agents/README.md`: 16 ajanı Sürüm 1-4 tablosunda gruplayan, kurulum
sırasını (§1.14'teki önerilen sıraya göre `backend-guvenlik-performans` ve
`tasarim-sistemi` en erken) ve ajanlar arası bağımlılıkları özetleyen kısa bir
harita. Görev listelerini tekrarlamaz, yalnızca yönlendirir.

## Kapsam Dışı

- Gerçek kod/ekran implementasyonu (bu adımda yok)
- Ajanların şimdi paralel çalıştırılması (kullanıcı bunu istemedi)
- Git deposu kurulumu (proje şu an git deposu değil; bu doküman commit
  edilmeden dosya sistemine yazılıyor)
