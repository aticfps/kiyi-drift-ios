#!/bin/bash
set -euo pipefail
[[ "$BUNDLE_ID" == com.aticfps.kiyidrift ]]
[[ "$(find build -name '*.ipa' -type f | wc -l | tr -d ' ')" == 1 ]]
ipa=$(find build -name '*.ipa' -type f -print -quit)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unzip -q "$ipa" -d "$work"
app=$(find "$work/Payload" -maxdepth 1 -name '*.app' -type d -print -quit)
test -n "$app"
codesign --verify --deep --strict "$app"
codesign -d --verbose=4 "$app" 2> "$work/signature"
grep -Eq '^Authority=(Apple Distribution|iPhone Distribution):' "$work/signature"
grep -Fxq "TeamIdentifier=$APPLE_TEAM_ID" "$work/signature"
actual=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")
[[ "$actual" == "$BUNDLE_ID" ]]
echo "KIYI_DISTRIBUTION_VERIFIED $actual"
/usr/libexec/PlistBuddy -c 'Print :UISupportedInterfaceOrientations' "$app/Info.plist"
