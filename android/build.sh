#!/bin/sh
# Builds an Android test APK with the locally installed official Android SDK.
set -eu
cd "$(dirname "$0")"
SDK=${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}
[ -n "$SDK" ] || { echo 'Android SDK not configured.' >&2; exit 1; }
PLATFORM="$SDK/platforms/android-35/android.jar"
TOOLS="$SDK/build-tools/35.0.0"
for f in "$PLATFORM" "$TOOLS/aapt2" "$TOOLS/d8" "$TOOLS/zipalign" "$TOOLS/apksigner"; do
  [ -e "$f" ] || { echo "Missing SDK dependency: $f" >&2; exit 1; }
done
mkdir -p build/classes build/dex
rm -rf build/classes build/dex; mkdir -p build/classes build/dex
"$TOOLS/aapt2" link -I "$PLATFORM" --manifest AndroidManifest.xml -o build/base.apk
javac -source 8 -target 8 -bootclasspath "$PLATFORM" -d build/classes $(find src -name '*.java')
jar cf build/classes.jar -C build/classes .
"$TOOLS/d8" --lib "$PLATFORM" --min-api 23 --output build/dex build/classes.jar
python3 - <<'PY'
import zipfile,pathlib,shutil
shutil.copyfile('build/base.apk','build/unsigned.apk')
with zipfile.ZipFile('build/unsigned.apk','a',compression=zipfile.ZIP_DEFLATED) as z:
    for p in sorted(pathlib.Path('build/dex').glob('classes*.dex')): z.write(p,p.name)
PY
"$TOOLS/zipalign" -f 4 build/unsigned.apk build/aligned.apk
# Local debug signing only; do not ship the private signing key.
KEY=${NEEDLE_DEBUG_KEYSTORE:-$HOME/.android/needle-zero-debug.keystore}
mkdir -p "$(dirname "$KEY")"
if [ ! -f "$KEY" ]; then
  keytool -genkeypair -keystore "$KEY" -storepass android -keypass android -alias needledebug -keyalg RSA -keysize 2048 -validity 10000 -dname 'CN=Needle Zero Debug' >/dev/null 2>&1
fi
"$TOOLS/apksigner" sign --ks "$KEY" --ks-key-alias needledebug --ks-pass pass:android --key-pass pass:android --out build/Needle-Zero-Android-debug.apk build/aligned.apk
"$TOOLS/apksigner" verify --verbose build/Needle-Zero-Android-debug.apk
