#!/usr/bin/env bash
set -e
SDK="/c/Users/Admin/AppData/Local/Android/Sdk"
BT="$SDK/build-tools/37.0.0"
AJ="$SDK/platforms/android-36.1/android.jar"
JDK="/c/Program Files/Java/jdk-26.0.1/bin"
cd "$(dirname "$0")"
echo "workdir: $(pwd)"
rm -rf out base.apk aligned.apk imaginmode.apk classes.dex
mkdir -p out assets

# Bundle the current crash-fix hook APK (built by ../module/build.sh) as an asset.
cp -f ../module/imaginfix.apk assets/imaginfix.apk
echo "bundled hook apk: $(ls -la assets/imaginfix.apk)"

echo "=== [1/6] javac ==="
"$JDK/javac.exe" --release 8 -cp "$AJ" -d out $(find src -name '*.java')

echo "=== [2/6] d8 ==="
"$BT/d8.bat" --min-api 24 --lib "$AJ" --output . out/com/fix/imaginmode/*.class
ls -la classes.dex

echo "=== [3/6] keystore ==="
if [ ! -f debug.keystore ]; then
  "$JDK/keytool.exe" -genkeypair -keystore debug.keystore -storepass android -keypass android \
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
  echo "created debug.keystore"
else echo "debug.keystore exists"; fi

echo "=== [4/6] aapt2 link (manifest + assets) ==="
"$BT/aapt2.exe" link -I "$AJ" --manifest AndroidManifest.xml -A assets \
  --min-sdk-version 24 --target-sdk-version 36 -o base.apk

echo "=== [5/6] add classes.dex ==="
"$JDK/jar.exe" uf base.apk classes.dex

echo "=== [6/6] align + sign ==="
"$BT/zipalign.exe" -f 4 base.apk aligned.apk
"$BT/apksigner.bat" sign --ks debug.keystore --ks-pass pass:android \
  --ks-key-alias androiddebugkey --key-pass pass:android --out imaginmode.apk aligned.apk
"$BT/apksigner.bat" verify --print-certs imaginmode.apk | head -2
ls -la imaginmode.apk
echo "BUILD OK"
