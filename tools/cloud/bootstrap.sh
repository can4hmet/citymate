#!/usr/bin/env bash
# CityMate Codex Cloud (Linux x64). No linked backend, builds or deployments.
set -euo pipefail
umask 077
unset CODEMAGIC_API_TOKEN SUPABASE_ACCESS_TOKEN SUPABASE_DB_PASSWORD
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
[[ -f app/pubspec.yaml && -f app/pubspec.lock ]] || { echo "CityMate checkout required" >&2; exit 1; }
[[ "$(uname -sm)" == "Linux x86_64" ]] || { echo "Linux x86_64 required" >&2; exit 1; }
for cmd in git curl python3 tar xz sha256sum uv npm zstd; do
  command -v "$cmd" >/dev/null || { echo "Missing prerequisite: $cmd" >&2; exit 1; }
done
cache=/workspace/cm-tools
mkdir -p "$cache/bin"
sdk="$cache/flutter-3.38.4"
revision=66dd93f9a27ffe2a9bfc8297506ce066ff51265f
if [[ ! -x "$sdk/bin/flutter" ]]; then
  [[ ! -e "$sdk" ]] || { echo "Incomplete SDK at $sdk; inspect before retry" >&2; exit 1; }
  tmp="$(mktemp -d "$cache/.install.XXXXXX")"
  trap 'rm -rf -- "$tmp"' EXIT
  base=https://storage.googleapis.com/flutter_infra_release/releases
  archive=stable/linux/flutter_linux_3.38.4-stable.tar.xz
  # SHA-256 from releases_linux.json for the stable x64 archive.
  checksum=1deb32975560b12b580a7b57a46c5043b5b855403ef4b9b783bd36f8b7b9686a
  curl -fsSL --retry 2 "$base/$archive" -o "$tmp/flutter.tar.xz"
  printf "%s  %s\n" "$checksum" "$tmp/flutter.tar.xz" | sha256sum --check --status
  tar -xJf "$tmp/flutter.tar.xz" -C "$tmp"
  mv -T "$tmp/flutter" "$sdk"
  rm -- "$tmp/flutter.tar.xz"
fi
[[ "$(git -C "$sdk" rev-parse HEAD)" == "$revision" ]] || { echo "Unexpected Flutter revision" >&2; exit 1; }
cat >"$cache/activate" <<'ACTIVATE'
export CITYMATE_SDK_CACHE=/workspace/cm-tools
export PATH="/workspace/cm-tools/bin:/workspace/cm-tools/flutter-3.38.4/bin:$PATH"
export CI=true FLUTTER_SUPPRESS_ANALYTICS=true DART_SUPPRESS_ANALYTICS=true
export SUPABASE_TELEMETRY_DISABLED=1
ACTIVATE
source "$cache/activate"
flutter --version --machine | python3 -c '
import json, sys
d = json.load(sys.stdin)
if (d["frameworkVersion"], d["dartSdkVersion"], d["frameworkRevision"]) != ("3.38.4", "3.10.3", sys.argv[1]):
    sys.exit("Unexpected Flutter/Dart SDK")
print("Flutter", d["frameworkVersion"], "/ Dart", d["dartSdkVersion"])' "$revision"
dart --version
export UV_SYSTEM_CERTS=true
install_python_tools() {
  local env="$cache/$1"
  shift
  [[ -x "$env/bin/python" ]] || uv venv "$env"
  uv pip install --python "$env/bin/python" "$@"
}
install_python_tools graph 'graphifyy[sql]==0.9.130'
install_python_tools geo shapely==2.2.0 topojson==2.2
install_python_tools ci codemagic-cli-tools==0.73.2 PyYAML==6.0.4 jsonschema==4.26.0
npm install --ignore-scripts --no-audit --no-fund --prefix "$cache/sb" @supabase/cli-linux-x64@3.6.0
ln -sfn "$cache/sb/node_modules/@supabase/cli-linux-x64/bin/supabase" "$cache/bin/supabase"
ln -sfn "$cache/graph/bin/graphify" "$cache/bin/graphify"
ln -sfn "$cache/ci/bin/codemagic-cli-tools" "$cache/bin/codemagic-cli-tools"
ln -sfn "$root/tools/cloud/start-local.sh" "$cache/start-local.sh"
ln -sfn "$root/tools/cloud/city-inspect" "$cache/bin/city-inspect"
# The Cloud login shell includes ~/.local/bin. Preserve existing commands.
mkdir -p "$HOME/.local/bin"
for tool in "$sdk/bin/"{flutter,dart} "$cache/bin/"{supabase,graphify,codemagic-cli-tools,city-inspect}; do
  dest="$HOME/.local/bin/${tool##*/}"
  if [[ ! -e "$dest" && ! -L "$dest" ]]; then ln -s "$tool" "$dest"; fi
done
supabase --version
graphify --version
graphify update .
graphify query 'CityScreen MapSurfaceSpec' --budget 700
python3 -m unittest discover -s tools/map
"$cache/geo/bin/python" -m unittest discover -s tools/geo
cd app
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --concurrency=3 --reporter expanded
git diff --exit-code -- pubspec.lock
printf 'Passed at %s. For new shells: source %s/activate\n' "$(git rev-parse HEAD)" "$cache"
