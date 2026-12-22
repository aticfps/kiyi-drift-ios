#!/bin/bash
set -euo pipefail
project="$PWD/build/ios-$BUILD_NUMBER/KiyiDrift.xcodeproj"
archive="$PWD/build/KiyiDrift.xcarchive"
opts="$HOME/export_options.plist"
test -s "$opts"
test -d "$project"
xcodebuild -project "$project" -scheme KiyiDrift -configuration Release -destination 'generic/platform=iOS' -sdk iphoneos -archivePath "$archive" DEVELOPMENT_TEAM="$APPLE_TEAM_ID" CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="Apple Distribution" COMPILER_INDEX_STORE_ENABLE=NO archive 2>&1 |
  tee build/archive.log | grep -E -i 'error:|warning:|failed|succeeded|CodeSign |provisioning|missing |not found|cannot |invalid |duplicate ' || {
    tail -n 40 build/archive.log
    exit 1
  }
test -d "$archive/Products/Applications"
python3 ci/seal.py check "build/ios-$BUILD_NUMBER" "$archive/Products/Applications"
xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist "$opts" -exportPath "$PWD/build/ipa"
