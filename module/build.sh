#!/usr/bin/env bash
set -e
SDK="/c/Users/Admin/AppData/Local/Android/Sdk"
BT="$SDK/build-tools/37.0.0"
AJ="$SDK/platforms/android-36.1/android.jar"
JDK="/c/Program Files/Java/jdk-26.0.1/bin"
cd "$(dirname "$0")"
echo "workdir: $(pwd)"
rm -rf out base.apk aligned.apk imaginfix.apk classes.dex
mkdir -p out

echo "=== [1/6] javac ==="
"$JDK/javac.exe" --release 8 -d out $(find src -name '*.java')
echo "compiled classes:"; find out -name '*.class' | sed 's#out/##'

echo "=== [2/6] d8 (dex only com/fix/*) ==="
"$BT/d8.bat" --min-api 24 --lib "$AJ" --classpath out --output . out/com/fix/imaginrasp/Hook*.class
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
echo "base.apk entries:"; "$JDK/jar.exe" tf base.apk

echo "=== [5/6] add classes.dex ==="
"$JDK/jar.exe" uf base.apk classes.dex
"$JDK/jar.exe" tf base.apk

echo "=== [6/6] align + sign ==="
"$BT/zipalign.exe" -f 4 base.apk aligned.apk
"$BT/apksigner.bat" sign --ks debug.keystore --ks-pass pass:android \
  --ks-key-alias androiddebugkey --key-pass pass:android --out imaginfix.apk aligned.apk
echo "=== verify signature ==="
"$BT/apksigner.bat" verify --print-certs imaginfix.apk | head -4
ls -la imaginfix.apk
echo "BUILD OK"
