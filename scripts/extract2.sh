#!/system/bin/sh
echo "=== SecureElement / OMAPI service present? ==="
service list 2>/dev/null | grep -iE "secure_element|omapi|uicc"
echo "=== SE / NFC system features ==="
pm list features 2>/dev/null | grep -iE "se.omapi|securelement|secure_element|nfc|hce"
echo "=== SE / NFC HAL processes ==="
ps -A 2>/dev/null | grep -iE "secure_element|android.hardware.se|nfc|ese" | grep -v grep
echo "=== newest tombstones (all, top 8) ==="
ls -lt /data/tombstones/ 2>/dev/null | head -8
echo "=== dropbox native crash entries (top 8) ==="
ls -lt /data/system/dropbox/ 2>/dev/null | grep -iE "native|tombstone" | head -8
echo "=== crash-buffer native backtrace / SE refs (imagin) ==="
logcat -b crash -d 2>/dev/null | grep -iE "imaginbank|openmobile|DEBUG|backtrace| pc |\.so|omapi|SecureElement" | tail -50
