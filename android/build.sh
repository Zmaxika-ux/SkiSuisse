#!/bin/bash
# Compile SkiSuisse.apk sans Gradle. Prérequis : JDK 17+, Android SDK (build-tools 35, platform android-35).
# Utilisation : ANDROID_HOME=~/Android/Sdk ./build.sh
set -euo pipefail
: "${ANDROID_HOME:?Définis ANDROID_HOME (dossier du SDK Android)}"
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
# Clé de signature : garde-la privée et réutilise toujours la même, sinon les mises à jour ne s'installent pas.
[ -f skisuisse.keystore ] || keytool -genkeypair -keystore skisuisse.keystore -alias skisuisse -keyalg RSA -keysize 2048 \
  -validity 10000 -storepass "${KS_PASS:-skisuisse}" -keypass "${KS_PASS:-skisuisse}" -dname "CN=Ski Suisse, C=CH"
"$BT/apksigner" sign --ks skisuisse.keystore --ks-pass "pass:${KS_PASS:-skisuisse}" --out SkiSuisse.apk out/aligned.apk
echo "✅ SkiSuisse.apk"
