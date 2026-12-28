#!/usr/bin/env bash
# Monta o APK dos Sete Reinos sem Gradle: aapt2 + javac + d8 + apksigner
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BASE=${ANDROID_BASE:-/tmp/android}
JDK="$BASE/jdk-17.0.21.1+2"
BT="$BASE/sdk/build-tools/34.0.0"
PLATFORM="$BASE/sdk/platforms/android-34/android.jar"
export JAVA_HOME="$JDK"
export PATH="$JDK/bin:$PATH"

OUT="$ROOT/build/android"
APK_NAME="SeteReinos-v5.3.1.apk"

cd "$ROOT"
echo "1/6 build do site"
npx vite build --logLevel warn
node scripts/inline.mjs

echo "2/6 recursos"
rm -rf "$OUT"
mkdir -p "$OUT/res" "$OUT/classes" "$OUT/dex" "$OUT/gen"
"$BT/aapt2" compile --dir android/res -o "$OUT/res.zip"
"$BT/aapt2" link -o "$OUT/base.apk" -I "$PLATFORM" \
  --manifest android/AndroidManifest.xml \
  -R "$OUT/res.zip" --java "$OUT/gen" --auto-add-overlay \
  --min-sdk-version 24 --target-sdk-version 34

echo "3/6 java"
javac --release 8 -classpath "$PLATFORM" -d "$OUT/classes" \
  $(find android/java -name '*.java') \
  $(find "$OUT/gen" -name '*.java')

echo "4/6 dex"
"$BT/d8" --lib "$PLATFORM" --min-api 24 --output "$OUT/dex" \
  $(find "$OUT/classes" -name '*.class')

echo "5/6 pacote"
cp "$OUT/base.apk" "$OUT/unsigned.apk"
cp -r android/assets "$OUT/assets"
(cd "$OUT" && cp dex/classes.dex . && zip -q -r unsigned.apk classes.dex assets)

echo "6/6 assinatura"
"$BT/zipalign" -f -p 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"
KS="${ANDROID_KEYSTORE:-$ROOT/build/freebuff-release.keystore}"
KS_PASS="${ANDROID_KEYSTORE_PASSWORD:-setereinos}"
KS_ALIAS="${ANDROID_KEY_ALIAS:-setereinos}"
if [ ! -f "$KS" ]; then
  keytool -genkeypair -keystore "$KS" -storepass "$KS_PASS" -keypass "$KS_PASS" \
    -alias "$KS_ALIAS" -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Sete Reinos, O=ideiaslab, C=BR" >/dev/null 2>&1
fi
"$BT/apksigner" sign --ks "$KS" --ks-key-alias "$KS_ALIAS" \
  --ks-pass pass:"$KS_PASS" --key-pass pass:"$KS_PASS" \
  --out "$ROOT/build/$APK_NAME" "$OUT/aligned.apk"
"$BT/apksigner" verify --print-certs "$ROOT/build/$APK_NAME" | head -3
ls -lh "$ROOT/build/$APK_NAME"
