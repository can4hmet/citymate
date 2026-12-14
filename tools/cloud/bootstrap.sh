#!/usr/bin/env bash
# Reproducible Linux analysis/test bootstrap. No credentials or deploys.
set -euo pipefail
umask 077
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$root"
[[ -f app/pubspec.yaml && -f app/pubspec.lock ]] || { echo "CityMate checkout required" >&2; exit 1; }
[[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 ]] || { echo "Linux x86_64 required" >&2; exit 1; }
for cmd in git curl python3 tar xz sha256sum; do command -v "$cmd" >/dev/null || { echo "Missing prerequisite: $cmd" >&2; exit 1; }; done
version=3.38.4
cache="${CITYMATE_SDK_CACHE:-$HOME/.cache/citymate-sdk}"
mkdir -p "$cache"
sdk="$cache/flutter-$version"
if [[ ! -x "$sdk/bin/flutter" ]]; then
  [[ ! -e "$sdk" ]] || { echo "Incomplete SDK at $sdk; inspect before retry" >&2; exit 1; }
  tmp="$(mktemp -d "$cache/.install.XXXXXX")"
  trap 'rm -rf -- "$tmp"' EXIT
  base=https://storage.googleapis.com/flutter_infra_release/releases
  archive=stable/linux/flutter_linux_3.38.4-stable.tar.xz
  curl --fail --silent --show-error --location --retry 2 "$base/releases_linux.json" -o "$tmp/releases.json"
  checksum="$(python3 -c 'import json,sys,re; d=json.load(open(sys.argv[1])); m=[x for x in d["releases"] if x["archive"]==sys.argv[2] and x["version"]=="3.38.4" and x["channel"]=="stable"]; assert len(m)==1 and re.fullmatch(r"[0-9a-f]{64}",m[0]["sha256"]); print(m[0]["sha256"])' "$tmp/releases.json" "$archive")"
  curl --fail --silent --show-error --location --retry 2 "$base/$archive" -o "$tmp/flutter.tar.xz"
  printf "%s  %s\n" "$checksum" "$tmp/flutter.tar.xz" | sha256sum --check --status
  tar -xJf "$tmp/flutter.tar.xz" -C "$tmp"
  mv "$tmp/flutter" "$sdk"
fi
export PATH="$sdk/bin:$PATH"
export CI=true
flutter --version --machine | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["frameworkVersion"]=="3.38.4", d["frameworkVersion"]; print("Flutter",d["frameworkVersion"],"/ Dart",d["dartSdkVersion"])'
flutter config --no-analytics >/dev/null
flutter precache --linux
cd "$root/app"
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
git diff --exit-code -- pubspec.lock
printf "\nAnalysis and tests passed for %s.\n" "$(git rev-parse HEAD)"
printf "SDK: %s\n" "$sdk"
printf "Use this SDK bin directory on PATH in new task shells.\n"
printf "Android/iOS builds, Graphify review and live preview are separate acceptance gates.\n"
