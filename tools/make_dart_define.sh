#!/usr/bin/env bash
# Turns .env into the dart_define.json that `flutter run
# --dart-define-from-file` expects. Both files are git-ignored; this exists
# so the two never drift apart by hand.
set -euo pipefail
cd "$(dirname "$0")/.."
[ -f .env ] || { echo ".env yok — .env.example'i kopyalayin." >&2; exit 1; }
set -a; . ./.env; set +a
cat > dart_define.json <<JSON
{
  "SUPABASE_URL": "${SUPABASE_URL}",
  "SUPABASE_PUBLISHABLE_KEY": "${SUPABASE_PUBLISHABLE_KEY}"
}
JSON
echo "dart_define.json yazildi."
