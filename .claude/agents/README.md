# CityMate Alt Ajanları

Bu dizin, [CLAUDE.md](../../CLAUDE.md)'deki CityMate projesini sorumluluk
alanlarına bölen 16 kalıcı alt ajanı içerir. Her ajan `Agent` aracıyla
`subagent_type: <dosya-adı>` ile çağrılabilir; kendi `Görevler` checklist'ini
taşır ve tamamlandıkça işaretlenmesi beklenir.

Tasarım kararları: [docs/superpowers/specs/2026-08-04-citymate-subagents-design.md](../../docs/superpowers/specs/2026-08-04-citymate-subagents-design.md)

## Temel Kural: Aşamalı İlerleme (CLAUDE.md §1.14)

Ajanların hepsi aynı anda çalışmaz. CLAUDE.md §1.14'teki sıra korunur: önce
sağlam bir temel, sonra üzerine ekle. Bir ajanın görevi, o görevin "bitti
tanımını" (§1.6) karşılamadan bir sonraki ajana veya sonraki Sürüm'e
geçilmez.

## Kurulum Sırası (Bağımlılıklar)

```
backend-guvenlik-performans  ─┐
tasarim-sistemi               ─┼─► kimlik-dogrulama ─► hesap-ayarlar
hukuki-uyumluluk              ─┘         │
                                          ▼
                        sehir-harita ─► kategori-kesif-arama
                                          │
                                          ▼
                        isletme-profili-menu ─┬─► puanlama-yorum
                                               ├─► randevu-sistemi ─► isletme-paneli
                                               └─► favoriler-bildirim-nobetci

toplu-tasima            (sehir-harita'ya bağlı, bağımsız katman)
yonetim-moderasyon      (isletme-paneli + puanlama-yorum'un ürettiği raporlanan içeriğe bağlı)
freemium-premium-odeme  (kimlik-dogrulama + hesap-ayarlar'a bağlı)
yayin-magaza-hazirlik   (tüm Sürüm 1 ajanları tamamlanınca devreye girer)
```

`backend-guvenlik-performans`, `tasarim-sistemi` ve `hukuki-uyumluluk` en
erken kurulması gereken üç ajandır — geri kalan her ajan bunlardan en az
birinin çıktısına (mimari, tasarım dili veya onay metinleri) dayanır.

## Sürüm 1 — Temel Keşif (Tek Pilot Şehir)

| Ajan | Rol |
|---|---|
| `tasarim-sistemi` | Tasarım dili, hareket standardı, bileşen kaynakları |
| `backend-guvenlik-performans` | Mimari, güvenlik, hız/kararlılık altyapısı |
| `hukuki-uyumluluk` | Zorunlu hukuki belgeler (avukat onayına gidecek şablon) |
| `kimlik-dogrulama` | Kayıt/giriş/doğrulama akışının eksiksiz hali |
| `sehir-harita` | Şehir seçimi imza geçişi, şehir haritası |
| `kategori-kesif-arama` | Kategori filtreleme, liste görünümü, arama |
| `isletme-profili-menu` | İşletme profili, dijital menü görüntüleme |
| `puanlama-yorum` | Puanlama ve yorum |
| `hesap-ayarlar` | Hesap ve tema ayarları |
| `yonetim-moderasyon` | Raporlanan içerik için temel manuel panel |
| `yayin-magaza-hazirlik` | Mağaza listeleme içeriği (Sürüm 1 yayını için) |

## Sürüm 2 — İşletme Tarafı ve Premium

| Ajan | Rol |
|---|---|
| `isletme-paneli` | İşletme profil/menü yönetimi, doğrulama, yorum itirazı |
| `freemium-premium-odeme` | Kullanıcı Premium, satın alma geri yükleme, reklamsız geçiş |

## Sürüm 3 — Ulaşım ve Çevrimdışı

| Ajan | Rol |
|---|---|
| `toplu-tasima` | Hatlar, duraklar, hat detayı, yolculuk bulma |
| `randevu-sistemi` | Randevu sistemi (kullanıcı + işletme tarafı) |
| `favoriler-bildirim-nobetci` | Favoriler, bildirimler, nöbetçi eczane |
| `backend-guvenlik-performans` | (devam) Çevrimdışı senkronizasyon altyapısı |

## Sürüm 4 — Olgunlaşma

Sürüm 1-3 ajanlarının hepsi, CLAUDE.md §14'teki Sürüm 4 maddelerini (tanıtım
akışı, sınırsız koleksiyon, fiyat/menü takibi bildirimi, İngilizce dil desteği
vb.) kendi sorumluluk alanlarına geri dönerek tamamlar; Sürüm 4 için ayrı bir
ajan yoktur.
