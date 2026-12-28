#!/usr/bin/env bash
# Monta o APK a partir do build local (usado pelo GitHub Actions)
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
APK="$ROOT/build/SeteReinos-v5.4.0.apk"

cd "$ROOT"
node scripts/inline.mjs

rm -rf "$OUT"
mkdir -p "$OUT" "$OUT/classes" "$OUT/dex" "$OUT/gen"

"$BT/aapt2" compile --dir android/res -o "$OUT/res.zip"
"$BT/aapt2" link -o "$OUT/base.apk" -I "$PLATFORM" \
  --manifest android/AndroidManifest.xml -R "$OUT/res.zip" \
  --java "$OUT/gen" --auto-add-overlay \
  --min-sdk-version 24 --target-sdk-version 34

javac --release 8 -classpath "$PLATFORM" -d "$OUT/classes" \
  $(find android/java -name '*.java') \
  $(find "$OUT/gen" -name '*.java')

"$BT/d8" --lib "$PLATFORM" --min-api 24 --output "$OUT/dex" \
  $(find "$OUT/classes" -name '*.class')

cp "$OUT/base.apk" "$OUT/unsigned.apk"
cp -r android/assets "$OUT/assets"

# Biblioteca nativa (NDK) opcional: compila se o NDK estiver disponível
NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-}}"
if [ -n "$NDK" ] && [ -d "$NDK" ] && command -v cmake >/dev/null 2>&1; then
  node scripts/gen-terrain-header.mjs
  echo "Compilando biblioteca nativa (NDK)"
  rm -rf "$OUT/native" && mkdir -p "$OUT/native"
  cmake -S android -B "$OUT/native" -DCMAKE_TOOLCHAIN_FILE="$NDK/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-24 -DCMAKE_BUILD_TYPE=Release >/dev/null
  cmake --build "$OUT/native" --target setereinos 2>&1 | tail -20
  mkdir -p "$OUT/lib/arm64-v8a"
  find "$OUT/native" -name 'libsetereinos.so' -exec cp {} "$OUT/lib/arm64-v8a/" \;
fi

if [ -d "$OUT/lib" ]; then
  (cd "$OUT" && cp dex/classes.dex . && zip -q -r unsigned.apk classes.dex assets lib)
else
  (cd "$OUT" && cp dex/classes.dex . && zip -q -r unsigned.apk classes.dex assets)
fi

"$BT/zipalign" -f -p 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"
KS="${ANDROID_KEYSTORE:-$ROOT/build/freebuff-release.keystore}"
KS_PASS="${ANDROID_KEYSTORE_PASSWORD:-setereinos}"
KS_ALIAS="${ANDROID_KEY_ALIAS:-setereinos}"
if [ "${GITHUB_ACTIONS:-}" = "true" ]; then
  if [ ! -f "$KS" ] || [ -z "${ANDROID_KEYSTORE_PASSWORD:-}" ]; then
    echo "Faltam os segredos ANDROID_KEYSTORE_BASE64 e ANDROID_KEYSTORE_PASSWORD" >&2
    exit 1
  fi
elif [ ! -f "$KS" ]; then
  keytool -genkeypair -keystore "$KS" -storepass "$KS_PASS" -keypass "$KS_PASS" \
    -alias "$KS_ALIAS" -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Sete Reinos, O=ideiaslab, C=BR" >/dev/null 2>&1
fi
"$BT/apksigner" sign --ks "$KS" --ks-key-alias "$KS_ALIAS" \
  --ks-pass pass:"$KS_PASS" --key-pass pass:"$KS_PASS" \
  --out "$APK" "$OUT/aligned.apk"
"$BT/apksigner" verify "$APK"
ls -lh "$APK"
