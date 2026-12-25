#!/bin/bash
# Drift yarışını denetler ve şifreli bir Xcode projesi olarak build/yaris-ios içine çıkarır.
# Ortak betikler (../ci) olduğu gibi kullanılır; açık dünya oyununun dosyalarına dokunmaz.
set -euo pipefail
cd "$(dirname "$0")/../.."
: "${GODOT:?}" "${APPLE_TEAM_ID:?}" "${BUNDLE_ID:?}" "${BUILD_NUMBER:?}"
[[ "$BUNDLE_ID" == com.aticfps.apexsideways && "$BUILD_NUMBER" =~ ^[0-9]+$ ]] || { echo 'BUNDLE_ID ya da BUILD_NUMBER yanlış'; exit 1; }
out="$PWD/build/yaris-ios"
[[ ! -e "$out" ]] || { echo "Zaten var: $out"; exit 1; }
mkdir -p "$out"
stage=$(mktemp -d)
(cd drift-yarisi && cp -R art cars drive race ui world tests *.gd *.uid *.tscn project.godot export_presets.cfg "$stage/")
python3 - "$stage" <<'PY'
import os, re, sys
root = sys.argv[1]
path = root + "/export_presets.cfg"
# Web ayarı burada gereksiz; ../ci/seal.py tek ayar bekler.
text = open(path).read().split("[preset.1]")[0]
for key, value in {"application/app_store_team_id": os.environ["APPLE_TEAM_ID"], "application/bundle_identifier": os.environ["BUNDLE_ID"], "application/version": os.environ["BUILD_NUMBER"]}.items():
    text, n = re.subn(rf"(?m)^{key}=.*$", f'{key}="{value}"', text)
    assert n == 1, key
# "Her şey açık" düğmesi yalnız deneme derlemesinde bulunur. Mağazaya gidecek derlemede olmaz.
if os.environ.get("TEST_BUILD") == "1":
    assert text.count('custom_features=""') == 1
    text = text.replace('custom_features=""', 'custom_features="deneme"')
    print("Deneme derlemesi: her şey açık düğmesi var")
open(path, "w").write(text)
# Ana ekranda simgenin altına sığan ad.
path = root + "/project.godot"
text = open(path).read()
assert text.count('config/name="APEX: Sideways"') == 1
open(path, "w").write(text.replace('config/name="APEX: Sideways"', 'config/name="APEX"'))
PY
clean() { if grep -E "SCRIPT ERROR|Parse Error|^ERROR:" "$1"; then exit 1; fi; }
"$GODOT" --headless --path "$stage" --import > "$stage/import.log" 2>&1 || { tail -n 30 "$stage/import.log"; exit 1; }
clean "$stage/import.log"
"$GODOT" --headless --path "$stage" --script res://tests/check.gd > "$stage/tests.log" 2>&1 || { cat "$stage/tests.log"; exit 1; }
grep -Fx '0 hata' "$stage/tests.log"
clean "$stage/tests.log"
python3 ci/seal.py preset "$stage/export_presets.cfg"
GODOT_SCRIPT_ENCRYPTION_KEY="$(openssl rand -hex 32)"
export GODOT_SCRIPT_ENCRYPTION_KEY
"$GODOT" --headless --path "$stage" --export-release iOS "$out/ApexSideways.ipa" 2>&1 | tail -n 25
test -d "$out/ApexSideways.xcodeproj"
# Bu metin olmazsa iPhone aynı Wi-Fi'daki odaları aratmaz.
grep -rqF --include='*.plist' NSLocalNetworkUsageDescription "$out"
python3 ci/offline.py "$out"
python3 ci/seal.py key "$out"
