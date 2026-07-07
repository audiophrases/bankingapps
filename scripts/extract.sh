#!/system/bin/sh
TB=$(ls -t /data/tombstones/tombstone_* 2>/dev/null | grep -v '\.pb' | head -1)
echo "tombstone=$TB"
echo "--- header (signal / process / thread) ---"
sed -n '1,22p' "$TB"
echo "--- abort message ---"
grep -i "Abort message" "$TB"
echo "--- backtrace frames ---"
grep -E '#[0-9]+ pc ' "$TB" | head -30
echo
echo "=== logcat context: SE / OMAPI / openmobile around crash ==="
logcat -b main -d -t 400 2>/dev/null | grep -iE "openmobile|omapi|secure ?element|SEService|libnfc|ese|no such|UnsupportedOperation|SecureElement|Reader" | tail -30
