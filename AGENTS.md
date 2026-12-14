# CityMate - working instructions

## Product contract
Flutter iOS + Android city guide; MapLibre, Riverpod, Supabase. Information and discovery, not turn-by-turn navigation. Preserve single-city focus, actual boundaries, category colors, local fonts, light/dark themes and accessible reduced motion.

The full, binding product/quality specification is preserved verbatim in [docs/urun-gereksinimleri.md](docs/urun-gereksinimleri.md). Read the sections relevant to the change, not the entire document every turn: section 1 quality/security/completion; section 4 city/map; section 5 transit; section 6 business; section 8 premium; section 9 offline; section 10 design tokens; section 12 legal; section 13 release. Moving it does not relax any requirement. Existing references to AGENTS.md section numbers refer to that document.

## Quality-first delivery — user's explicit preference, 14 December 2026
- Plan for roughly one year of iterative product development, not a rushed launch or a fixed deadline. Quality, maintainability, security, accessibility and verified behavior take priority over speed; economy rules reduce duplicate work, never quality gates.
- Do not mark a feature complete solely because it compiles or tests pass. For visual/interaction changes, inspect the running app on representative Android and iOS screens (light/dark, small screens, large text and reduced motion as applicable), record evidence and review against the approved design. Physical-device and simulator results are distinct.
- If a required environment, agent, Graphify step, live preview or test is unavailable, disclose the gap; keep affected work in draft and do not treat it as release-ready. Do not invent passing results or bypass the existing agent/review process.
- Maintain a reproducible cloud development environment and manual Codemagic preview/build workflows; avoid unapproved paid usage, production changes, secrets in source, or automatic releases. See [cloud development handover](docs/bulut-gelistirme.md).
- Release only after the existing product specification and acceptance gates are satisfied, with explicit owner approval. Never imply that absolute defect-free software can be guaranteed.

## Economy - user's explicit preference, 18 September 2026
- The planner / ui-agent / builder / reviewer pipeline (`.codex/agents/*.toml`) is back, but depth now scales with risk instead of running unconditionally — see `.agents/skills/dispatching-citymate-agents/SKILL.md`'s "Cost discipline" and "Review tiers" sections (mirrored 1:1 from the Claude-side skill, same rules apply to both tools). Short version: a docs/copy/single-file mechanical edit gets a self-check (you read the diff, no dispatch); a real feature/UI/behavior change gets planner -> (ui-agent if a real design call) -> builder -> reviewer at "standard" depth (reasoning over the diff, not independently re-deriving numbers builder already reported); only data-integrity-critical work (a generator script, a bundled asset pipeline, RLS/migrations, auth/payment code) gets "full independent" review (re-run things yourself, don't trust the diff's claims). Batch related fixes into one follow-up dispatch instead of one per finding.
- Before ANY subagent (or you, in the main loop) reads source to orient on unfamiliar code, run `graphify query "<question>" --budget 700` (or `graphify explain "<concept>"` / `graphify path "<A>" "<B>"`) first — raw `Read`/`rg` come after the graph has oriented you, or to touch specific lines already located. This applies inside dispatched agent prompts too, not just the main session: tell the agent to graphify-first when you brief it.
- Ponytail full: reuse existing code, native capabilities and installed packages; implement the requested complete behavior with the smallest maintainable change. Never remove security, validation, accessibility or requested scope to save tokens.
- Caveman lite: concise, clear Turkish updates and conclusions; no repeated plans or narration.
- Open only relevant skill instructions. Do not chain overlapping planning/design skills or reload a skill already read. Existing approved plans need no renewed approval.
- Use `graphify query "specific symbol/question" --budget 700` before broad code discovery. Graph results locate code; verify current files and Git diff because the index can be stale. If results are poor, use targeted `rg`; do not repeatedly enlarge the graph budget.
- Read changed/relevant files, not the whole repository. Save long test/build output to a local log; report status and failures. Do not repeat passing checks without a new change or concern.
- Run `graphify update .` once after completed changes (local AST indexing). Never launch paid semantic extraction or automatic whole-repo audits for navigation.
- Keep the next actionable state in docs/calisma-durumu.md so a fresh conversation does not need a full rediscovery. Report unfinished work honestly.

## Quality gate
Finish one working slice at a time. No dummy data, dead buttons or placeholder screens. Handle loading, empty, error, offline and permission states; validate forms. Preserve both themes, small screens, long Turkish text, keyboard behavior, at least 44x44 targets, screen-reader labels and reduced motion. New screen designs use three documented references; reuse existing approved designs. Run meaningful tests and analyzer for changed behavior; distinguish emulator checks from physical-device/iPhone validation.

Backend authorization and validation stay server-side; RLS, secure sessions, TLS, pagination and privacy-safe logging remain mandatory. No credentials in code, output or commits. No live backend/deployment changes, commits, pushes or file cleanup beyond user authorization. Preserve other contributors' uncommitted changes.

## Project entry points
- Architecture: docs/kod-haritasi.md
- Current work: docs/calisma-durumu.md
- Recovered Claude decisions: docs/harita-devralma.md
- Environment/build: docs/gelistirme-ortami.md
- Data provenance: docs/veri-kaynaklari.md
- Flutter root: app/. Android: Android Studio / Pixel 9. iOS: GitHub -> Codemagic unsigned IPA -> Sideloadly/AltStore; Windows cannot validate an iOS build locally.
