# Çalışma durumu

18 Eylül 2026. Önce `git status --short` ve son commit'leri kontrol et;
bu dosya bir devir notudur, test kanıtı değildir.

## Devralınan uygulama işi

- `ae2f3ac`: Claude, 81 ilin ayrı ayrıntılı sınırlarını tamamlayıp commit etmiş.
- Çalışma ağacında zoom/stil ve harita yüzeyi değişiklikleri var;
  Claude'un değişikliklerini koru.
- İlgili dosyalar: `city_mask.dart`, `city_screen.dart`, `city_map_view.dart`,
  `tools/map/pin_basemap_style.py`, testleri ve `docs/sehir-haritasi-tasarim.md`.
- Önce mevcut diff'i incele; planı baştan üretme. Odaklı testler → analyzer →
  gerekiyorsa düzeltme → Pixel 9 render kontrolü. iOS testi ayrıca gerekir.
- Veri kaynağı ve kapsam: `docs/harita-devralma.md`, `docs/veri-kaynaklari.md`.

### Bu turda doğrulananlar

- 94 odaklı Flutter testi geçti: city_mask, city_screen, city_map_view, map_style.
- Stil üreticisinin 11 Python testi geçti; `flutter analyze --no-pub` temiz.
- Debug APK derlendi ve mevcut uygulama verileri korunarak açık emülatöre
  yüklendi. Tüm zoom kademeleri/temalar ve iPhone henüz doğrulanmadı.
- Mersin seçimi ve native haritanın açılması emülatörde görüldü. İlk kadrajda
  sağdaki Tarsus etiketi il maskesinde kesiliyor; harita üzerindeki Mersin adı
  görünmüyor. Önceki yalnız-il-adı hedefi bu haliyle tamamlanmış değil.
  Sonraki uygulama işi bu etiket/ilk-kadraj davranışını çözmek; başarılı testleri
  tüm harita tasarımının kabulü gibi raporlama.
- Graphify yerel AST indeksi güncellendi: 7.134 düğüm, 8.905 ilişki.
- AGENTS.md 88.362 → 3.765 bayt. Ürün belgesi Git sürümüyle satır sonları
  normalize edilerek birebir karşılaştırıldı; TOML ayrıştırması ve altı Ponytail
  skill dosyasının varlığı doğrulandı. Bu boyut farkı kota tasarruf yüzdesi değildir.

## Kullanım tasarrufu

- Ponytail ve beş yardımcı skill kurulu; ana skill bu oturumda okundu.
- Caveman da zaten kurulu; kısa ama anlaşılır Türkçe için lite yaklaşımı kullanılıyor.
- Yeni, aynı işi yapan skill veya API servisi eklenmedi.
- AGENTS.md kısaltıldı; eski metin eksiksiz `docs/urun-gereksinimleri.md` içinde.
- Kullanıcının tercihiyle otomatik dört ajan akışı kaldırıldı; tek ajan varsayılan.
- `.codex/config.toml`: proje için `medium` düşünme, `low` yanıt uzunluğu.
  Mevcut oturumun aktif model/effort seçimini değiştirdiği iddia edilmez;
  yeni oturumda uygulanması, uygulama/CLI'nin açık seçimine ve proje güvenine bağlıdır.
- Tasarruf yüzdesi ölçülmedi. Skill benchmark'ları bu hesaba garanti değildir.

Kaynaklar: [Ponytail](https://github.com/DietrichGebert/ponytail),
[Codex yapılandırması](https://developers.openai.com/codex/config-reference/),
[AGENTS.md yüklemesi](https://developers.openai.com/codex/guides/agents-md/).
