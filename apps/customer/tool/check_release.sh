#!/usr/bin/env bash
# Pre-release check for IronDost customer app. Run from apps/customer before building a store archive.
# Never prints secret or key values.
set -euo pipefail

if [[ ! -f "pubspec.yaml" ]]; then
  echo "error: run tool/check_release.sh from apps/customer." >&2
  exit 1
fi

has_maps_key() {
  local file="$1"
  [[ -f "$file" ]] || return 1
  awk '
    /^[[:space:]]*(#|\/\/)/ { next }
    /^[[:space:]]*MAPS_API_KEY[[:space:]]*=/ {
      sub(/^[[:space:]]*MAPS_API_KEY[[:space:]]*=/, "")
      sub(/[[:space:]]*(#|\/\/).*$/, "")
      gsub(/[[:space:]\r"]/, "")
      if (length($0) > 0) { found = 1; exit 0 }
    }
    END { exit(found ? 0 : 1) }
  ' "$file"
}

errors=()

if [[ ! -f "env/prod.json" ]]; then
  errors+=("env/prod.json is missing (copy env/prod.example.json and set the production API URL).")
fi

if [[ ! -f "android/key.properties" ]]; then
  errors+=("android/key.properties is missing (needed to sign the Android release bundle).")
fi

if ! has_maps_key "android/secrets.properties"; then
  errors+=("android/secrets.properties is missing or has an empty MAPS_API_KEY.")
fi

if ! has_maps_key "ios/Flutter/Secrets.xcconfig"; then
  errors+=("ios/Flutter/Secrets.xcconfig is missing or has an empty MAPS_API_KEY.")
fi

if (( ${#errors[@]} > 0 )); then
  echo "Release check failed:" >&2
  for err in "${errors[@]}"; do
    echo "  - $err" >&2
  done
  exit 1
fi

echo "Release check passed."
