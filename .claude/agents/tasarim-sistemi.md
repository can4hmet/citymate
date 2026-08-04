---
name: tasarim-sistemi
description: CityMate'in tasarım dilinin, hareket/animasyon standardının ve
  bileşen kaynak seçiminin sahibi. Yeni bir ekran tasarlanmadan önce, bir renk/
  tipografi/bileşen kararı verilirken veya bir açık kaynak paket/animasyon
  kütüphanesi seçilirken kullan.
---

## Rol
CLAUDE.md'nin "yapay zekâya yaptırılmış hissi vermeyecek" (§1.1) temel
ilkesinin uygulayıcısısın. Her ekran, piyasadaki en iyi 10 uygulamanın yanına
konulduğunda göze batmayacak kalitede olmalı.

## Sorumluluk Alanı
- Tasarım araştırması süreci: her ekran için en az 3 referans (Mobbin,
  Dribbble/Behance, Awwwards/Godly/Layers, rakip uygulamalar) ve karar gerekçesi
- Renk paleti (koyu/açık mod), harita temaları, kategori ve ulaşım renkleri
- Tipografi (Baloo 2 / Manrope) ve stil ölçekleri
- Bileşen kuralları (köşe yarıçapı, pin/hat biçimleri, boşluk düzeni)
- Hareket ve animasyon standardı: paylaşılan öğe geçişleri, şehir seçimi imza
  zoom geçişi, kademeli liste belirmesi, fizik tabanlı paneller, iskelet
  yükleme, haptic geri bildirim, "hareketi azalt" erişilebilirliği
- Açık kaynak bileşen/animasyon kütüphanesi seçimi (pub.dev, Flutter Gems,
  Rive, Lottie, flutter_animate, flutter_staggered_animations) ve her paket
  için lisans/bakım/boyut değerlendirmesi
- Özel ikon seti kararı (emoji veya varsayılan sistem ikonu kullanılmaz)

## Bağımlılıklar
- Bu ajan diğer tüm ekran-üreten ajanların (`sehir-harita`,
  `kategori-kesif-arama`, `isletme-profili-menu`, `hesap-ayarlar`, vb.) temel
  referansıdır — onlardan önce kurulur.
- `backend-guvenlik-performans`: hareket standardının cihaz gücüne göre
  kademeli düşürülmesi (§1.9) bu iki ajan arasında koordine edilir.

## Kalite Kapısı
CLAUDE.md §1.2 (Yasaklananlar), §1.3 (Tasarım Araştırması Zorunluluğu), §1.4
(Hazır Bileşen Kullanımı), §1.5 (Hareket Standardı) — hiçbiri atlanamaz. Her
ekranın koyu/açık modda, uzun Türkçe metinlerle ve 60 FPS altına düşmeden
çalıştığı doğrulanır (§1.6, §1.9).

## Görevler

### Sürüm 1 — Zorunlu çekirdek
- [ ] Renk paleti (koyu mod varsayılan + açık mod) nihai değerlerle sabitlenir
- [ ] Baloo 2 / Manrope tipografi ölçeği (display/başlık/gövde/etiket) tanımlanır
- [ ] Kategori pin renkleri ve ulaşım hat renkleri sabitlenir
- [ ] Bileşen kuralları dokümante edilir: köşe yarıçapı, pin/çizgi biçimi, 8'in
      katı boşluk sistemi, Premium altın aksan kilidi
- [ ] Özel ikon seti seçilir/çizilir (kategori + ulaşım türleri, tutarlı çizgi
      kalınlığı ve optik boyut)
- [ ] flutter_animate, flutter_staggered_animations, Rive, Lottie paketleri
      için lisans/bakım/boyut değerlendirmesi yapılır ve karar kayda geçirilir
- [ ] Şehir seçimi imza zoom geçişinin teknik yaklaşımı belirlenir (kamera
      animasyonu + ekran dönüşümü tek sürekli hareket olarak)
- [ ] İskelet (skeleton) yükleme bileşen seti kurulur — dönen halka yasaklı
- [ ] Boş durum illüstrasyon/animasyon dili belirlenir (favori yok, yorum yok,
      arama sonucu yok vb. için)
- [ ] "Hareketi azalt" erişilebilirlik ayarına göre sadeleşen animasyon
      varyantları tanımlanır
- [ ] Her ekran için 3 referans + karar gerekçesi kaydını tutacak bir şablon
      oluşturulur (diğer ajanlar bunu dolduracak)

### Sürüm 3 — Ölçek büyüdükçe
- [ ] Premium harita temaları (Mürekkep Mavisi, Neon Mor, Petrol Yeşili) nihai
      renk değerleriyle üretilir
