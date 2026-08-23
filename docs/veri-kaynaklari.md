# Veri Kaynakları

> Uygulamanın içinde duran ve bizim çizmediğimiz her veri burada kayıtlıdır:
> nereden geldi, hangi sürümü, ne zaman indirildi, hangi lisansla ve
> kullanıcıya hangi atfı borçluyuz. CLAUDE.md §12 bu atfı ürünün içinde
> göstermeyi şart koşuyor; buradaki "Atıf" satırları o ekranın kaynağıdır.

---

## İl sınırları

`app/assets/geo/provinces.geojson` ve `app/assets/geo/mersin.geojson`

| | |
|---|---|
| **Ne** | Türkiye'nin 81 ilinin idarî sınırları |
| **Nereden** | [`ttezer/turkiye-harita-verisi`](https://github.com/ttezer/turkiye-harita-verisi) → `dist/geojson/provinces.geojson` |
| **Sürüm** | commit `83eeb7a1e0a476dde81ada1a62f803231cf16e61` (8 Temmuz 2026) |
| **İndirme tarihi** | 23 Ağustos 2026 |
| **Asıl kaynak** | [HDX `COD-AB-TUR`](https://data.humdata.org/dataset/cod-ab-tur) — OCHA'nın dağıttığı idarî sınır veri paketi |
| **Depo kodunun lisansı** | MIT |
| **Verinin lisansı** | CC BY-IGO (aşağıdaki nota bakın) |

### Verinin lisansı hakkında dürüst not

Ara deponun kendi `DATA-LICENSE.md` dosyası, il ve ilçe katmanları için
**"beklenen lisans ailesi: CC BY-IGO"** diyor — yani lisansı kendisi
belgelemiyor, HDX'teki asıl veri setine işaret ediyor ve atıf sorumluluğunu
veri sağlayıcısına bırakıyor. Bu bizim için iki şey demek:

1. Atıf HDX/OCHA'ya yapılır, ara depoya değil.
2. **İlk gerçek yayından önce** HDX üzerindeki `COD-AB-TUR` sayfasındaki
   güncel lisans metni birebir okunup buraya yapıştırılır. CLAUDE.md §1.13
   hukuki belgeleri zorunlu çekirdeğe koyuyor; bu satır o çekirdeğin açık
   kalan tek ucudur ve pilot yayından önce kapatılır.

CC BY ailesinin ODbL'e göre avantajı, ürünün kendi verisine share-alike
bulaştırmamasıdır: sınırları kullanmak, CityMate'in işletme verisini açmayı
gerektirmez.

### Atıf (ürün içinde gösterilecek)

> İl sınırları: OCHA / HDX — Türkiye İdarî Sınırları (COD-AB-TUR).

### Üretim

Ham veriye elle dokunulmaz. `tools/geo/source/` altındaki iki dosya kaynaktır,
`app/assets/geo/` altındaki iki dosya çıktıdır:

```
python tools/geo/build_boundaries.py
```

| Dosya | SHA-256 (ilk 16) | Boyut |
|---|---|---|
| `tools/geo/source/provinces.geojson` | `b3e4a5247568829c` | 8,46 MB |
| `tools/geo/source/provinces_meta.json` | `c3af25d24aa72b11` | 63,5 KB |

Kaynak dosyalar da depoya girer. Sebebi tek satırla: yukarıdaki depo yarın
silinirse veya yeniden düzenlenirse, bizim çıktımızın nereden geldiği hâlâ
kanıtlanabilir olmalı.

Betiğin neyi neden yaptığı kendi başlığında yazılı; özeti:

- **TopoJSON ara formatı.** Her il ayrı ayrı sadeleştirilirse iki komşunun
  ortak sınırı iki farklı yöne kayar ve ülke her iç sınırında kıl payı
  çatlar. TopoJSON poligonları önce yaylara böler, ortak sınır tek kopya
  olarak sadeleşir. Doğrulandı: 81 ilin birleşiminde **0 iç boşluk, 0
  örtüşme**.
- **Visvalingam-Whyatt sadeleştirme.** Douglas-Peucker bu oranlarda koyları
  kirişe çeviriyor; VW en küçük üçgeni atarak kıyıyı kıyı gibi inceltiyor.
- **İki farklı çözünürlük.** `provinces.geojson` ülke ölçeğinde bakılır,
  sert sadeleştirilir (81 il, 16.845 nokta, 310 KB). `mersin.geojson`
  maskedir — şehir mesafesinden bakılan tek kenar — ve kaynağın kendi
  çözünürlüğünde kalır (3.947 nokta, 76 KB).
- Boyut bütçeleri betiğin içinde sabittir ve aşılırsa **derleme durur**;
  uygulama boyutu sürpriz değil karardır.

### Bu veriyle ne söylemiyoruz

Sınırlar idarî referanstır; resmî işlem, kadastro veya hukukî delil değildir.
Aynı çekince asıl kaynağın kendi kullanım koşullarında da yazılıdır ve
CLAUDE.md §12'nin "Sorumluluk Reddi" belgesine bu haliyle taşınır.
