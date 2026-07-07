#!/system/bin/sh
echo "=== allow compat override on user build ==="
settings put global force_non_debuggable_final_build_for_compat 1
echo "=== disable NATIVE_HEAP_POINTER_TAGGING for imagin ==="
am compat disable NATIVE_HEAP_POINTER_TAGGING com.imaginbank.app 2>&1
echo "=== disable MTE for imagin (align with com.android.se / nfc) ==="
setprop persist.arm64.memtag.app.com.imaginbank.app off
echo "memtag.app.imagin = $(getprop persist.arm64.memtag.app.com.imaginbank.app)"
echo "=== verify compat override present ==="
su 2>/dev/null -c "dumpsys platform_compat" 2>/dev/null | grep -i imaginbank | head
echo "=== force-stop imagin so change applies on next launch ==="
am force-stop com.imaginbank.app
echo DONE
