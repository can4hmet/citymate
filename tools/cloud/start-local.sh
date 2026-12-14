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
  # CLI 3.6.0 uses JSONC. Only enable email confirmation, not SMS.
  sed -i '/^    "email": {/,/^    },/s/"enable_confirmations": false/"enable_confirmations": true/; s/"email_sent": 2,/"email_sent": 20,/' supabase/config.jsonc
  cp -R "$root/supabase/migrations" supabase/
fi
grep -q '"project_id": "cm-local"' supabase/config.jsonc
sed -n '/^    "email": {/,/^    },/p' supabase/config.jsonc | grep -q '"enable_confirmations": true'
diff -qr "$root/supabase/migrations" supabase/migrations
# The CLI prints keys on success. Keep its status output private.
python3 "$root/tools/cloud/start_native.py"
supabase db lint --schema public --fail-on warning
python3 "$root/tools/cloud/check_local.py"
