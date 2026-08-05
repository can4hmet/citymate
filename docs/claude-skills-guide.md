# Claude Code Skill/Plugin Rehberi — CityMate

Bu dosya, bu makinede kurulu Claude Code plugin'lerinin/skill'lerinin CityMate ile ilgisini belgeler; böylece bu projede çalışan herhangi bir oturum (bu dahil, ve eşzamanlı çalışan diğer alt-ajan/oturum) hangi aracın ne zaman kullanılacağını bilir. Envanter 2026-08-05'te bu makinedeki `C:\Users\can\.claude\plugins\` altından çıkarıldı; tek kayıtlı marketplace `claude-plugins-official` (resmi Anthropic marketplace).

## "Graphify" bulunamadı

Bu isimde bir plugin/skill ne kurulu plugin önbelleğinde (`plugins/cache`) ne de kayıtlı tek marketplace'in (`claude-plugins-official`) kataloğunda mevcut — case-insensitive arama dahil "graph" içeren tek eşleşme yok. Muhtemel açıklamalar: (a) farklı bir isimle kastedilmiş olabilir, (b) henüz kurulmamış/farklı bir marketplace'te olabilir, (c) codebase-memory-mcp'nin kullandığı bilgi *grafiği* (knowledge graph) ile karıştırılmış olabilir — o bir plugin değil, zaten bu oturumda aktif bir MCP sunucusu (`mcp__codebase-memory-mcp__*` araçları). Kastedilen başka bir şeyse (tam isim, nereden görüldüğü, bir GitHub reposu vb.) belirtilirse `claude plugin marketplace add <kaynak>` ile o marketplace eklenip aranabilir — bu adım bana açık bir kaynak/URL verilmeden atılamaz.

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
