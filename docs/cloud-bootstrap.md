# CityMate — cloud bootstrap

## Scope
Prepared for the Codex Cloud Linux x86_64 environment. This is a draft installation path, not evidence that a cloud VM, build or simulator exists. It intentionally keeps mobile builds on the existing manual Codemagic workflows. The current Codex Plus VM defaults are 2 vCPU / 8 GiB RAM / 8 GiB disk; check actual free disk before installing. Do not assume an Android emulator has KVM or that Linux can build iOS.

## Create environment
Web or desktop: Codex > Work in > Cloud > Select environment > Create environment (or Settings > Codex Cloud > Environments). Select can4hmet/citymate, private access. In setup conversation, use the prompt below. Do not publish until required smoke tests pass. Repository files are on dev/cloud-bootstrap pending review.

> Set up CityMate for long-term quality-first Flutter development. Read AGENTS.md and docs/gelistirme-ortami.md, fetch the dev/cloud-bootstrap branch and review tools/cloud/bootstrap.sh. Use Flutter 3.38.4 with bundled Dart and locked dependencies. Check free disk and Linux prerequisites (git, curl, Python 3, tar, xz, sha256sum, Flutter Linux test runtime libraries). Run bash tools/cloud/bootstrap.sh in the checkout after review. Keep SDK path on PATH in all subsequent task shells. Record versions, analyzer/test results and SHA. Keep network limited to required GitHub, official Flutter storage and package endpoints. Do not add credentials to source or modify production. Android/iOS builds go through existing manual Codemagic workflows. Review Graphify upstream security advisories and compatibility before pinning and installing a vetted version in an isolated environment without credentials; do not silently bypass graph-first or reviewer requirements. Report blockers rather than treating them as passing checks. Do not publish the environment until I review the report.

## Setup verification
- bash tools/cloud/bootstrap.sh (downloads official pinned SDK archive, validates manifest SHA-256, tests locked app).
- Confirm the SDK location remains available in a new task; set PATH using the saved install/start configuration.
- Record real results; no build or tests were executed when this file was authored.
- Graphify old 0.9.33 pin from previous workstation is not automatically installed: upstream advisories need review. Do not run arbitrary repository graph extraction in a credential-bearing environment. No paid semantic extraction.
- Android: existing Codemagic android-apk and android-preview flows already configure Java 21 and SDK 37.0; confirm latest commit builds. iOS: preview workflow produces Runner.app; simulator requires macOS on Codemagic. Do not install full Android tooling blindly into the limited Codex disk.
- Codemagic app preview needs a team and may cost money. Use Quick Launch on successful preview artifacts after owner approval. API authentication can be configured via protected HTTPS network secret scoped to api.codemagic.io; do not put tokens in chat, source, logs or shared environment. No automatic builds or releases. API access does not grant browser interaction.
- Supabase currently inactive as of 14 Dec 2026. For live tests use a separate authorized test project and environment variables SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY. Never use service-role keys in Flutter. Do not reactivate or change production without explicit approval.
- Cloud setup and live preview are different acceptance gates: static analysis and tests, actual mobile artifact, visual evidence on Android/iOS and real-device testing must be separately recorded.

## References
- https://learn.chatgpt.com/docs/environments/cloud-environments
- https://docs.flutter.dev/install/archive
- https://docs.codemagic.io/yaml-distributing/app-preview/
- https://docs.codemagic.io/rest-api/overview/
- https://github.com/Graphify-Labs/graphify/security/advisories
