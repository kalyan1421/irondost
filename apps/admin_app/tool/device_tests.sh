#!/usr/bin/env bash
# Runs the on-device flows (integration_test/app_test.dart) on a simulator or phone against a local IronDost API.
#
#   tool/device_tests.sh <device-id> [env-json]
#
#   device-id  from `flutter devices` (an iOS simulator UDID, or an Android serial / adb Wi-Fi address)
#   env-json   optional --dart-define-from-file JSON; when omitted, uses FLAVOR=dev,
#              API_BASE_URL=${API_BASE_URL:-http://localhost:4010}, and
#              DEV_ADMIN_PHONE=${DEV_ADMIN_PHONE:-+919000000000}
#
# The API must run with AUTH_DEV_BYPASS=true on port 4010. See "On-device tests" in README.md.
set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: tool/device_tests.sh <device-id> [env-json]" >&2
  exit 64
fi

device="$1"
env_file=""
if [[ $# -eq 2 ]]; then
  if [[ ! -f "$2" ]]; then
    echo "No env file at $2" >&2
    exit 66
  fi
  env_file="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"
fi

cd "$(dirname "$0")/.."

api_base_url="${API_BASE_URL:-http://localhost:4010}"
dev_admin_phone="${DEV_ADMIN_PHONE:-+919000000000}"

# An iOS simulator id is a UUID (8-4-4-4-12 hex). Anything else is a phone or emulator: let it reach the Mac's
# localhost:4010 through adb.
uuid='^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$'
if [[ ! "$device" =~ $uuid ]] && command -v adb >/dev/null 2>&1; then
  adb -s "$device" reverse tcp:4010 tcp:4010
fi

if ! curl -sf "${api_base_url}/v1/config" >/dev/null; then
  echo "Hint: the API at ${api_base_url} is not answering. Start apps/api with AUTH_DEV_BYPASS=true and PORT=4010." >&2
fi

if [[ -n "$env_file" ]]; then
  flutter test integration_test/app_test.dart -d "$device" --dart-define-from-file="$env_file"
else
  flutter test integration_test/app_test.dart \
    -d "$device" \
    --dart-define=FLAVOR=dev \
    --dart-define=API_BASE_URL="$api_base_url" \
    --dart-define=DEV_ADMIN_PHONE="$dev_admin_phone"
fi
