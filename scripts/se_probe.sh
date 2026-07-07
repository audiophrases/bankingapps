#!/system/bin/sh
PID=$(pidof com.imaginbank.app)
echo "imagin pid=$PID"
echo "=== imagin app-bundled native libs (.so from /data/app) ==="
[ -n "$PID" ] && grep -oE '/data/app/[^ ]+\.so' /proc/$PID/maps 2>/dev/null | sort -u
echo "=== SE service dump (readers / clients / terminals) ==="
dumpsys secure_element 2>/dev/null | head -50
echo "=== SE readers via cmd (if supported) ==="
cmd secure_element 2>/dev/null | head -20
echo "=== imagin APK: OMAPI class references ==="
APK=$(pm path com.imaginbank.app | grep -m1 base | sed 's/package://')
echo "apk=$APK"
if command -v unzip >/dev/null 2>&1; then
  unzip -l "$APK" 2>/dev/null | grep -iE "lib/arm64|\.so" | head -40
fi
echo "=== strings scan of imagin dex/so for OMAPI api (best-effort) ==="
[ -n "$PID" ] && grep -aoE "org/simalliance/openmobileapi|android/se/omapi|openmobileapi|SEService|getReaders|isSecureElementPresent" /proc/$PID/maps >/dev/null 2>&1; echo "(maps grep n/a)"
