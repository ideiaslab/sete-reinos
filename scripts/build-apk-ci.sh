#!/usr/bin/env bash
# Monta o APK a partir do build já baixado em site/ (usado pelo GitHub Actions)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ANDROID_HOME=${ANDROID_HOME:-${ANDROID_SDK_ROOT:-/usr/local/lib/android/sdk}}
export ANDROID_HOME
BT=$(ls -d "$ANDROID_HOME"/build-tools/* 2>/dev/null | sort -V | tail -1)
PLATFORM=$(ls -d "$ANDROID_HOME"/platforms/android-* 2>/dev/null | sort -V | tail -1)/android.jar

if [ -z "$BT" ] || [ ! -f "$PLATFORM" ]; then
  echo "SDK Android não encontrado em $ANDROID_HOME" >&2
  exit 1
fi

OUT="$ROOT/build/android"
APK="$ROOT/build/SeteReinos-v4.0.apk"

cd "$ROOT"
node scripts/assemble.mjs site android/assets/index.html

rm -rf "$OUT"
mkdir -p "$OUT" "$OUT/classes" "$OUT/dex" "$OUT/gen"

"$BT/aapt2" compile --dir android/res -o "$OUT/res.zip"
"$BT/aapt2" link -o "$OUT/base.apk" -I "$PLATFORM" \
  --manifest android/AndroidManifest.xml -R "$OUT/res.zip" \
  --java "$OUT/gen" --auto-add-overlay \
  --min-sdk-version 24 --target-sdk-version 34

javac --release 8 -classpath "$PLATFORM" -d "$OUT/classes" \
  android/java/com/ideiaslab/setereinos/MainActivity.java \
  $(find "$OUT/gen" -name '*.java')

"$BT/d8" --lib "$PLATFORM" --min-api 24 --output "$OUT/dex" \
  $(find "$OUT/classes" -name '*.class')

cp "$OUT/base.apk" "$OUT/unsigned.apk"
cp -r android/assets "$OUT/assets"
(cd "$OUT" && cp dex/classes.dex . && zip -q -r unsigned.apk classes.dex assets)

"$BT/zipalign" -f -p 4 "$OUT/aligned.apk" "$OUT/aligned.apk"
"$BT/apksigner" sign --ks "$KS" --ks-pass pass:setereinos --key-pass pass:setereinos \
  --out "$APK" "$OUT/aligned.apk"
"$BT/apksigner" verify "$APK"
ls -lh "$APK"
