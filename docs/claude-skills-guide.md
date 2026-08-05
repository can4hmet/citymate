# Claude Code Skill/Plugin Rehberi — CityMate

Bu dosya, bu makinede kurulu Claude Code plugin'lerinin/skill'lerinin CityMate ile ilgisini belgeler; böylece bu projede çalışan herhangi bir oturum (bu dahil, ve eşzamanlı çalışan diğer alt-ajan/oturum) hangi aracın ne zaman kullanılacağını bilir. Envanter 2026-08-05'te bu makinedeki `C:\Users\can\.claude\plugins\` altından çıkarıldı; tek kayıtlı marketplace `claude-plugins-official` (resmi Anthropic marketplace).

## Graphify — kuruldu (2026-08-05)

Graphify resmi Claude Code marketplace'inde **değil**; bağımsız bir açık kaynak proje ([Graphify-Labs/graphify](https://github.com/Graphify-Labs/graphify), PyPI paket adı `graphifyy`). Bu yüzden ilk taramada bulunamamıştı; internetten bulunup kuruldu.

**Ne yapar:** Kod tabanını (ve istenirse dokümanları) tree-sitter ile yerel olarak ayrıştırıp sorgulanabilir bir bilgi grafiğine çevirir. Amaç, ajanların dosyaları körlemesine grep'lemek yerine önce grafiği okuyup çok daha küçük ve isabetli bir bağlam almasıdır.

**Bu makinedeki kurulum:**
- `pip install graphifyy` (v0.9.33, Python 3.14). Kurulum `C:\Users\can\AppData\Local\Python\pythoncore-3.14-64\Scripts` altına `graphify.exe` bırakır; bu dizin PATH'te olmadığı için **kullanıcı PATH'ine** eklendi (sistem PATH'ine dokunulmadı; önceki değer `%TEMP%\user_path_backup_before_graphify.txt` dosyasına yedeklendi).
- `graphify install --project --platform claude` ile **projeye özel** kuruldu: `.claude/skills/graphify/`, `.claude/CLAUDE.md`, ve `.claude/settings.json` içine `PreToolUse` hook'ları (Bash|Grep ve Read|Glob öncesi grafiği kontrol eder). Kök `CLAUDE.md`'nin **sonuna** 10 satırlık bir kullanım bölümü eklendi — ürün spesifikasyonunun içeriğine dokunulmadı.
- Grafik `graphify update app` ile üretildi: 490 düğüm, 674 kenar, 31 topluluk. Çıktı (`app/graphify-out/`) üretilmiş dosya olduğu için gitignore'landı; yeniden üretmek için `graphify update app` yeterli (AST-only, API anahtarı/maliyet gerektirmez).

**Sınır:** Kod dışı içerik (PDF, görsel, doküman) için semantik çıkarım bir LLM backend'i ister; `/graphify` skill'i üzerinden çalıştırıldığında Claude Code oturumunun modelini kullanır, ayrı anahtar gerekmez. Saf kod indekslemesi tamamen yereldir.

**codebase-memory-mcp ile ilişkisi:** İkisi de bilgi grafiği kurar ve işlevleri örtüşür. Bu projenin SessionStart hook'u codebase-memory-mcp'yi öncelikli kılıyor; çakışma durumunda o esas alınır, graphify tamamlayıcı olarak (özellikle `graphify path` / `graphify explain` gibi ilişki sorguları için) kullanılır.

## Kurulu plugin'ler ve CityMate'teki rolü

| Plugin | Sağladığı | CityMate'te kullanım |
|---|---|---|
| **superpowers** | brainstorming, TDD, systematic-debugging, writing-plans/executing-plans, code-review istekleri, subagent-driven-development, git-worktrees, verification-before-completion vb. süreç skill'leri | **Zaten aktif kullanılıyor** — increment 1 boyunca TDD (`superpowers:test-driven-development`) ile her gerçek davranış için önce test yazıldı. Yeni bir özelliğe başlamadan önce `brainstorming`, bir hata ile karşılaşınca `systematic-debugging`, artım sonunda `verification-before-completion` devreye girecek. |
| **supabase** (`supabase:supabase`, `supabase:supabase-postgres-best-practices`) | Supabase Auth/DB/Storage/RLS entegrasyonu, Postgres şema/migration/güvenlik en iyi pratikleri | **Artım 2'nin (kimlik doğrulama) temel aracı.** Gerçek Supabase projesi bağlanıp `supabase/migrations` yazılmaya başlandığında her şema/RLS/migration kararında zorunlu olarak yüklenecek. |
| **frontend-design** | Şablon görünümden kaçınan, kasıtlı görsel kimlik kurma süreci | **Az önce kullanıldı** — showcase kart tasarımını "sadece ikon+başlık" şablonundan çıkarmak için (bkz. AppCard accentColor, ShowcaseCategoryPreview). İleride her yeni ekran tasarımında tekrar devreye girecek. |
| **security-guidance** | Hook tabanlı otomatik güvenlik kontrolleri (skill değil, `hooks/` üzerinden çalışıyor) | Arka planda pasif çalışır; CLAUDE.md §1.8'in (OWASP MASVS) sürekli tarama ilkesiyle örtüşür. Elle çağrılmaz. |
| **claude-md-management** (`claude-md-improver`, `revise-claude-md`) | CLAUDE.md kalite denetimi/güncellemesi | CLAUDE.md zaten avukat/ürün onaylı, elle yazılmış kapsamlı bir belge — bu skill onu **bozmadan** küçük, gerekçeli revizyonlar için kullanılabilir; toptan yeniden yazım için kullanılmayacak. |
| **code-review** (`/code-review`) | Çok ajanlı bulut kod incelemesi (kullanıcı tetiklemeli, ücretli) | Kullanıcı `/code-review` veya "ultrareview" isterse devreye girer; kendiliğinden çağrılmaz. |
| **context7** (MCP) | Güncel kütüphane/framework dokümantasyonu (pub.dev paketleri dahil) | Flutter paket API'leri (`go_router`, `riverpod`, `supabase_flutter` vb.) hakkında emin olunmayan bir noktada eğitim verisine güvenmek yerine burada aranacak. |
| **github** (MCP) | GitHub API erişimi (PR, issue, repo) | Depo bir GitHub remote'una bağlandığında ve PR/issue işlemleri gerektiğinde. |
| **serena** (MCP) | LSP tabanlı semantik kod analizi/refactor önerisi | codebase-memory-mcp'nin (zaten SessionStart hook'unda zorunlu kılınan) yaptığı işe yakın; şu an ikisi de kuruluysa codebase-memory-mcp öncelikli kullanılıyor (proje talimatı bunu zorunlu kılıyor). Çakışma olursa codebase-memory-mcp esas alınır. |
| **figma** | Figma ↔ kod senkronizasyonu, tasarım üretimi | **Şu an kullanılmıyor** — CLAUDE.md §1.3 tasarım referansı olarak Mobbin/Dribbble/Behance/Awwwards'ı sayıyor, Figma'yı proje tasarım aracı olarak belirtmiyor. Kullanıcı gerçek bir Figma dosyasından tasarım aktarmak isterse (`figma-design-to-code`) veya SwiftUI değil ama benzer bir akışla Flutter'a Figma'dan geçmek isterse devreye girer — bugüne kadar böyle bir istek gelmedi. |
| **expo** | Expo/React Native derleme, mağaza dağıtımı, native modüller, routing (Expo Router) | **CityMate'e uygun değil** — proje Flutter ile inşa ediliyor (kullanıcı onayıyla, bkz. increment 1), Expo/React Native değil. Bu plugin'in hiçbir skill'i bu depoda kullanılmayacak; kurulu olması muhtemelen başka bir projeden kalma. |

## Sonuç

Yukarıdaki eşleştirme uygulanabilir olanı zaten kapsıyor; kurulum gerektiren yeni bir plugin/marketplace eklemek bu oturumdan bağımsız bir onay/kaynak gerektirir (bkz. "Graphify bulunamadı").
