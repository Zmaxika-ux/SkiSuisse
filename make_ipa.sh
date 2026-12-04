#!/bin/bash
# Compile l'app sans signature et produit SkiSuisse.ipa pour AltServer / AltStore
# (AltStore re-signe l'app avec ton identifiant Apple au moment de l'installation).
set -euo pipefail
cd "$(dirname "$0")"
rm -rf build Payload SkiSuisse.ipa
xcodebuild -project SkiSuisse.xcodeproj -scheme SkiSuisse -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="" \
  MARKETING_VERSION="${VERSION_NAME:-1.0}" CURRENT_PROJECT_VERSION="${VERSION_CODE:-1}" build
mkdir Payload
cp -R build/Build/Products/Release-iphoneos/SkiSuisse.app Payload/
zip -qry SkiSuisse.ipa Payload
rm -rf Payload
echo "✅ SkiSuisse.ipa est prêt : $(pwd)/SkiSuisse.ipa"
