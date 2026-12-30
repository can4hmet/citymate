#!/usr/bin/env bash
# Only the disposable CityMate test stack. Never link, push or reset.
set -euo pipefail
umask 077
unset CODEMAGIC_API_TOKEN SUPABASE_ACCESS_TOKEN SUPABASE_DB_PASSWORD SUPABASE_STACK
root="$(cd "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/../.." && pwd)"
source /workspace/cm-tools/activate
[[ "$(supabase --version)" == 3.6.0 ]]
export SUPABASE_EXPERIMENTAL_STACK_ENABLED=1 SUPABASE_TELEMETRY_DISABLED=1
mkdir -p /workspace/cm-local
cd /workspace/cm-local
[[ "$PWD" == "$(pwd -P)" && ! -e supabase/.temp/project-ref && ! -e supabase/.env ]]
if [[ ! -e supabase ]]; then
  supabase init
  # CLI 3.6.0 uses JSONC. No external SMS credentials are needed.
  sed -i '/^    "email": {/,/^    },/s/"enable_confirmations": false/"enable_confirmations": true/; s/"email_sent": 2,/"email_sent": 20,/' supabase/config.jsonc
fi
grep -q '"project_id": "cm-local"' supabase/config.jsonc
sed -n '/^    "email": {/,/^    },/p' supabase/config.jsonc | grep -q '"enable_confirmations": true'
# Enable authenticator apps only in this disposable stack, without SMS.
sed -i '/^      "totp": {/,/^      },/s/\("enroll_enabled"\|"verify_enabled"\): false/\1: true/' supabase/config.jsonc
totp_config="$(sed -n '/^      "totp": {/,/^      },/p' supabase/config.jsonc)"
grep -q '"enroll_enabled": true' <<<"$totp_config"
grep -q '"verify_enabled": true' <<<"$totp_config"
# Supabase Auth ignores current_password on a normal update by default.
# Only change the disabled template in our disposable project.
sed -i '/^    "email": {/,/^    },/s@// "require_current_password": true,@"require_current_password": true,@' supabase/config.jsonc
# Use exactly the same code-only template as the app's release checklist.
# Restrict edits to the disposable CLI project and preserve custom settings.
email_config="$(sed -n '/^    "email": {/,/^    },/p' supabase/config.jsonc)"
grep -q '^[[:space:]]*"require_current_password": true' <<<"$email_config"
grep -q '"double_confirm_changes": true' <<<"$email_config"
grep -q '"otp_length": 6,' <<<"$email_config"
mkdir -p supabase/templates
template=supabase/templates/email_change.html
if [[ ! -e "$template" ]]; then
  cp "$root/$template" "$template"
fi
cmp "$root/$template" "$template"
if ! grep -q '^[[:space:]]*"template":' <<<"$email_config"; then
  sed -i '/"double_confirm_changes": true,/a\      "template": {"email_change": {"subject": "CityMate e-posta değişiklik kodunuz", "content_path": "./supabase/templates/email_change.html"}},' supabase/config.jsonc
fi
grep -q '"content_path": "./supabase/templates/email_change.html"' supabase/config.jsonc
# An existing disposable stack can lag behind the repo. Add missing
# versions only. Leave any local edits in place and fail on drift.
mkdir -p supabase/migrations
for migration in "$root"/supabase/migrations/*.sql; do
  target="supabase/migrations/${migration##*/}"
  [[ -e "$target" ]] || cp "$migration" "$target"
done
diff -qr "$root/supabase/migrations" supabase/migrations
# The CLI prints keys on success. Keep its status output private.
python3 "$root/tools/cloud/start_native.py"
# CLI 3.6 targets the local stack by default. A restored volume can still
# contain the previous schema even after copying the new migration files.
supabase migration up
supabase db lint --schema public,citymate_private --fail-on warning
python3 "$root/tools/cloud/check_local.py"
