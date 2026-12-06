#!/bin/bash
# Builds SkiSuisse.apk without Gradle. Requirements: JDK 17+, Android SDK (build-tools 35, platform android-35).
# Usage: ANDROID_HOME=~/Android/Sdk ./build.sh
set -euo pipefail
: "${ANDROID_HOME:?Set ANDROID_HOME (Android SDK folder)}"
BT="$ANDROID_HOME/build-tools/35.0.1"
JAR="$ANDROID_HOME/platforms/android-35/android.jar"
cd "$(dirname "$0")"
rm -rf out && mkdir -p out/classes
"$BT/aapt2" compile --dir res -o out/res.zip
"$BT/aapt2" link -o out/base.apk -I "$JAR" --manifest AndroidManifest.xml out/res.zip -A assets \
  -0 json -0 pbf -0 js --min-sdk-version 26 --target-sdk-version 34 --replace-version --version-code "${VERSION_CODE:-1}" --version-name "${VERSION_NAME:-1.0}"
javac -source 8 -target 8 -bootclasspath "$JAR" -d out/classes $(find src -name '*.java')
"$BT/d8" --release --min-api 26 --lib "$JAR" --output out $(find out/classes -name '*.class')
(cd out && zip -q base.apk classes.dex)
"$BT/zipalign" -f -p 4 out/base.apk out/aligned.apk
# Signing key: keep it private and always reuse the same one, otherwise updates will not install.
[ -f skisuisse.keystore ] || keytool -genkeypair -keystore skisuisse.keystore -alias skisuisse -keyalg RSA -keysize 2048 \
  -validity 10000 -storepass "${KS_PASS:-skisuisse}" -keypass "${KS_PASS:-skisuisse}" -dname "CN=Ski Suisse, C=CH"
"$BT/apksigner" sign --ks skisuisse.keystore --ks-pass "pass:${KS_PASS:-skisuisse}" --out SkiSuisse.apk out/aligned.apk
echo "✅ SkiSuisse.apk"
