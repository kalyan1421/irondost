#!/usr/bin/env bash
# Runs the on-device flows (integration_test/app_test.dart) on a simulator or phone against a local IronDost API.
#
#   tool/device_tests.sh <device-id> <env-json>
#
#   device-id  from `flutter devices` (an iOS simulator UDID, or an Android serial / adb Wi-Fi address)
#   env-json   a --dart-define-from-file with FLAVOR=dev, API_BASE_URL=http://localhost:4010, AUTH_MODE=dev,
#              MAPS_ENABLED=true
#
# The API must run with AUTH_DEV_BYPASS=true on port 4010. See "On-device tests" in README.md.
set -euo pipefail

if [[ $# -ne 2 ]]; then
  echo "Usage: tool/device_tests.sh <device-id> <env-json>" >&2
  exit 64
fi
device="$1"
env_file="$2"
if [[ ! -f "$env_file" ]]; then
  echo "No env file at $env_file" >&2
  exit 66
fi

cd "$(dirname "$0")/.."

# An iOS simulator id is a UUID (8-4-4-4-12 hex). Anything else is a phone or emulator: let it reach the Mac's
# localhost:4010 through adb.
uuid='^[0-9A-Fa-f]{8}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{4}-[0-9A-Fa-f]{12}$'
if [[ ! "$device" =~ $uuid ]] && command -v adb >/dev/null 2>&1; then
  adb -s "$device" reverse tcp:4010 tcp:4010
fi

if ! curl -sf http://localhost:4010/v1/config >/dev/null; then
  echo "Hint: the API at http://localhost:4010 is not answering. Start apps/api with AUTH_DEV_BYPASS=true and PORT=4010." >&2
fi

flutter test integration_test/app_test.dart -d "$device" --dart-define-from-file="$env_file"
