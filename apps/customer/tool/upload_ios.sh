#!/usr/bin/env bash
# Upload the Shorebird iOS archive (build/ios/archive/Runner.xcarchive) to App Store Connect.
# Run from apps/customer after `shorebird release ios ...` (signed for development; see docs/customer-app-release.md).
# Needs an Apple account signed in to Xcode (Settings > Accounts) for team AQLMTLP6PD; no password or API key is
# handled here.
#
# Old releases made with --no-codesign need one more fix, kept below: such an archive leaves Google's analytics frameworks (FirebaseAnalytics,
# GoogleAppMeasurement, GoogleAppMeasurementIdentitySupport, GoogleAdsOnDeviceConversion) with a broken ad-hoc
# "linker-signed" signature, and Apple's upload check rejects them ("Invalid Signature"). Removing that signature lets
# Xcode sign them fresh with the distribution certificate. Dart code (App.framework) is untouched, so Shorebird
# patches still apply. Xcode must not change the build number, or patches stop matching.
set -euo pipefail

ARCHIVE="build/ios/archive/Runner.xcarchive"
[[ -d "$ARCHIVE" ]] || { echo "error: $ARCHIVE not found; run shorebird release ios first." >&2; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
ditto "$ARCHIVE" "$WORK/Runner.xcarchive"   # ditto keeps framework symlinks and signatures intact; cp -R does not

FRAMEWORKS="$WORK/Runner.xcarchive/Products/Applications/Runner.app/Frameworks"
for name in FirebaseAnalytics GoogleAppMeasurement GoogleAppMeasurementIdentitySupport GoogleAdsOnDeviceConversion; do
  binary="$FRAMEWORKS/$name.framework/$name"
  [[ -f "$binary" ]] || continue
  # Read the whole output first: `codesign | grep -q` under pipefail fails at random when grep quits early.
  info="$(codesign -dv "$binary" 2>&1 || true)"
  if [[ "$info" == *"Signature=adhoc"* ]]; then
    codesign --remove-signature "$binary"
    echo "cleared ad-hoc signature: $name"
  fi
done

cat > "$WORK/ExportOptions.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>method</key><string>app-store-connect</string>
<key>teamID</key><string>AQLMTLP6PD</string>
<key>signingStyle</key><string>automatic</string>
<key>destination</key><string>upload</string>
<key>manageAppVersionAndBuildNumber</key><false/>
<key>uploadSymbols</key><true/>
</dict></plist>
PLIST

version=$(/usr/libexec/PlistBuddy -c "Print :ApplicationProperties:CFBundleShortVersionString" "$ARCHIVE/Info.plist")
build=$(/usr/libexec/PlistBuddy -c "Print :ApplicationProperties:CFBundleVersion" "$ARCHIVE/Info.plist")
echo "uploading $version ($build)"
xcodebuild -exportArchive -archivePath "$WORK/Runner.xcarchive" -exportPath "$WORK/out" \
  -exportOptionsPlist "$WORK/ExportOptions.plist" -allowProvisioningUpdates
