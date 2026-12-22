#!/bin/bash
# Signs an archived (unsigned) app with a temporary distribution certificate and uploads it.
#
# Apple's own export signs with a designated requirement that spells the
# certificate name in decomposed Unicode. When the team name has letters such
# as ö or ç the app then fails its own requirement and App Store Connect
# rejects it ("Invalid Signature"). Here the requirement is written out with
# the name exactly as the certificate stores it.
#
# Needs: BUNDLE_ID, BUILD_NUMBER, APP_STORE_CONNECT_KEY_IDENTIFIER,
# APP_STORE_CONNECT_ISSUER_ID, $RUNNER_TEMP/AuthKey.p8 and the Python venv in
# $RUNNER_TEMP/tf (pyjwt, cryptography). ci/temp_signing.py cleanup removes
# the certificate and profile afterwards.
set -euo pipefail
archive="$1"
py="$RUNNER_TEMP/tf/bin/python"
work="$RUNNER_TEMP/sign"
rm -rf "$work" && mkdir -p "$work"

# 1. Key and certificate request on the runner; certificate and profile from the API.
openssl req -new -newkey rsa:2048 -nodes -keyout "$work/key.pem" -out "$work/csr.pem" -subj "/CN=KiyiDrift CI" 2>/dev/null
"$py" ci/temp_signing.py create "$work/csr.pem" "$work"
openssl x509 -inform DER -in "$work/cert.cer" -out "$work/cert.pem"
sha1=$(openssl x509 -in "$work/cert.pem" -noout -fingerprint -sha1 | cut -d= -f2 | tr -d :)

# 2. A temporary keychain with the identity and Apple's intermediate certificate.
kc="$work/ci.keychain-db"
kcpass=$(uuidgen)
security create-keychain -p "$kcpass" "$kc"
echo "$kc" > "$RUNNER_TEMP/ci-keychain-path"
security set-keychain-settings -lut 3600 "$kc"
security unlock-keychain -p "$kcpass" "$kc"
# Key and certificate go in separately; macOS pairs them into an identity.
openssl rsa -in "$work/key.pem" -out "$work/key.rsa.pem" -traditional 2>/dev/null || openssl rsa -in "$work/key.pem" -out "$work/key.rsa.pem"
security import "$work/key.rsa.pem" -k "$kc" -t priv -f openssl -T /usr/bin/codesign >/dev/null
security import "$work/cert.cer" -k "$kc" -t cert -f x509 >/dev/null
curl -fsSL -o "$work/wwdr.cer" https://www.apple.com/certificateauthority/AppleWWDRCAG3.cer && security import "$work/wwdr.cer" -k "$kc" >/dev/null || true
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$kcpass" "$kc" >/dev/null
security list-keychains -d user -s "$kc" $(security list-keychains -d user | tr -d '"')
security find-identity -v -p codesigning "$kc"

# 3. The app from the archive, with the App Store profile and release entitlements.
mkdir "$work/Payload"
cp -R "$archive"/Products/Applications/*.app "$work/Payload/"
app=$(ls -d "$work"/Payload/*.app)
cp "$work/app.mobileprovision" "$app/embedded.mobileprovision"
security cms -D -i "$work/app.mobileprovision" > "$work/profile.plist"
"$py" - "$work/profile.plist" "$work/entitlements.plist" "$work/cert.cer" "$work/requirement.txt" <<'PY'
import os, plistlib, sys
from cryptography import x509
from cryptography.x509.oid import NameOID
src, dst, cer, req = sys.argv[1:]
# The archive carries no signature, so the app's identity comes from the profile.
allowed = plistlib.load(open(src, "rb"))["Entitlements"]
ent = {k: allowed[k] for k in ("application-identifier", "com.apple.developer.team-identifier")}
if not ent["application-identifier"].endswith("." + os.environ["BUNDLE_ID"]):
    sys.exit("the profile is for another app: " + ent["application-identifier"])
ent["get-task-allow"] = False
ent["beta-reports-active"] = True
plistlib.dump(ent, open(dst, "wb"))
print("entitlements:", sorted(ent))
cert = x509.load_der_x509_certificate(open(cer, "rb").read())
cn = cert.subject.get_attributes_for_oid(NameOID.COMMON_NAME)[0].value
print("certificate:", cn)
raw = cn.encode("utf-8")
bundle = os.environ["BUNDLE_ID"]
open(req, "w").write(
    f'designated => anchor apple generic and identifier "{bundle}" '
    f"and certificate leaf[subject.CN] = 0x{raw.hex()} "
    "and certificate 1[field.1.2.840.113635.100.6.2.1] /* exists */\n")
PY

# 4. Sign inside out, with the explicit requirement on the app.
find "$app" -depth \( -name "*.framework" -o -name "*.dylib" -o -name "*.appex" \) -print0 | while IFS= read -r -d '' part; do
  codesign -f -s "$sha1" --keychain "$kc" "$part"
done
codesign -f -s "$sha1" --keychain "$kc" --entitlements "$work/entitlements.plist" --generate-entitlement-der -r "$work/requirement.txt" "$app"
codesign -d -r- "$app" 2>&1 | tail -n 1
codesign --verify --deep --strict --verbose=2 "$app"

# 5. Package and upload.
(cd "$work" && zip -qry KiyiDrift.ipa Payload)
mkdir -p "$HOME/.appstoreconnect/private_keys"
cp "$RUNNER_TEMP/AuthKey.p8" "$HOME/.appstoreconnect/private_keys/AuthKey_${APP_STORE_CONNECT_KEY_IDENTIFIER}.p8"
key=(--apiKey "$APP_STORE_CONNECT_KEY_IDENTIFIER" --apiIssuer "$APP_STORE_CONNECT_ISSUER_ID")
if ! xcrun altool --upload-app -f "$work/KiyiDrift.ipa" -t ios "${key[@]}" --output-format normal; then
  short=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$app/Info.plist")
  echo "Retrying with --upload-package (version $short, build $BUILD_NUMBER)"
  xcrun altool --upload-package "$work/KiyiDrift.ipa" -t ios --apple-id "$APP_APPLE_ID" --bundle-id "$BUNDLE_ID" \
    --bundle-version "$BUILD_NUMBER" --bundle-short-version-string "$short" "${key[@]}" --output-format normal
fi
rm -f "$HOME/.appstoreconnect/private_keys/AuthKey_${APP_STORE_CONNECT_KEY_IDENTIFIER}.p8"
