#!/bin/bash
set -eu
cd "$CM_BUILD_DIR"
work="$(mktemp -d)"
cd "$work"
curl --fail --location --retry 3 --output engine.zip 'https://downloads.godotengine.org/?flavor=stable&platform=macos.arm64&slug=macos.arm64.zip&version=4.8'
ditto -x -k engine.zip .
engine=$(find "$work" -path '*/Contents/MacOS/Godot' -type f -print -quit)
test -x "$engine"
echo "GODOT=$engine" >> "$CM_ENV"
"$engine" --version
curl --fail --location --retry 3 --output templates.tpz 'https://downloads.godotengine.org/?flavor=stable&platform=templates&slug=export_templates.tpz&version=4.8'
templates="$HOME/Library/Application Support/Godot/export_templates/4.8.stable"
mkdir -p "$templates"
unzip -j -o templates.tpz 'templates/ios.zip' -d "$templates"
