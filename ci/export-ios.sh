#!/bin/bash
# Create a fresh Xcode export without overwriting the tracked Godot preset.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${APPLE_TEAM_ID:?Set APPLE_TEAM_ID to your 10-character Apple developer team ID}"
: "${BUNDLE_ID:=com.aticfps.kiyidrift}"
: "${BUILD_NUMBER:=1}"
: "${GODOT:=/Applications/Godot.app/Contents/MacOS/Godot}"
[[ "$(uname -s)" == Darwin ]] || { echo 'Requires macOS with Xcode'; exit 1; }
[[ "$APPLE_TEAM_ID" =~ ^[A-Z0-9]{10}$ && "$BUNDLE_ID" =~ ^[a-zA-Z0-9.-]+$ && "$BUILD_NUMBER" =~ ^[0-9]+$ ]] || { echo 'Check APPLE_TEAM_ID, BUNDLE_ID and BUILD_NUMBER'; exit 1; }
out="$(pwd)/build/ios-$BUILD_NUMBER"
if [[ -e "$out" ]]; then echo "Output exists, choose a new BUILD_NUMBER: $out"; exit 1; fi
mkdir -p "$out"
stage=$(mktemp -d)
if [[ -z "${CM_BUILD_DIR:-}" ]]; then trap 'rm -rf "$stage"' EXIT; fi
cp -R art drive life world tests coast.tscn project.godot export_presets.cfg game.gd "$stage/"
sed -i '' -e "s|^application/app_store_team_id=.*|application/app_store_team_id=\"$APPLE_TEAM_ID\"|" \
 -e "s|^application/bundle_identifier=.*|application/bundle_identifier=\"$BUNDLE_ID\"|" \
 -e "s|^application/version=.*|application/version=\"$BUILD_NUMBER\"|" "$stage/export_presets.cfg"
"$GODOT" --headless --path "$stage" --import 2>&1 | tee "$stage/import.log"
if grep -Eq "SCRIPT ERROR|Parse Error|^ERROR:" "$stage/import.log"; then exit 1; fi
"$GODOT" --headless --path "$stage" --script res://tests/check.gd 2>&1 | tee "$stage/tests.log"
grep -Fxq FAILURES=0 "$stage/tests.log"
if grep -Eq "SCRIPT ERROR|Parse Error|^ERROR:" "$stage/tests.log"; then exit 1; fi
# The game files go in encrypted, with a random key that only this build knows.
python3 ci/seal.py preset "$stage/export_presets.cfg"
export GODOT_SCRIPT_ENCRYPTION_KEY="$(openssl rand -hex 32)"
"$GODOT" --headless --path "$stage" --export-release iOS "$out/KiyiDrift.ipa"
test -d "$out/KiyiDrift.xcodeproj"
echo "$out/KiyiDrift.xcodeproj"
python3 ci/offline.py "$out"
python3 ci/seal.py key "$out"
