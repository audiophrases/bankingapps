#!/system/bin/sh
echo "===== PIF CONFIG ====="
for f in /data/adb/pif.json /data/adb/modules/playintegrityfix/pif.json /data/adb/modules/playintegrityfix/custom.pif.json /data/adb/modules/playintegrityfix/module.prop; do
  echo ">>> $f"; cat "$f" 2>/dev/null; echo
done
echo "===== TRICKY STORE ====="
ls -la /data/adb/tricky_store/ 2>/dev/null
echo ">>> target.txt"; cat /data/adb/tricky_store/target.txt 2>/dev/null
echo ">>> security_patch.txt"; cat /data/adb/tricky_store/security_patch.txt 2>/dev/null
echo ">>> keybox.xml"; ls -la /data/adb/tricky_store/keybox.xml 2>/dev/null; md5sum /data/adb/tricky_store/keybox.xml 2>/dev/null
echo "===== MODULE VERSIONS ====="
for m in playintegrityfix tricky_store zygisksu zn_magisk_compat zygisk_nohello zygisk_lsposed zygisk-detach; do
  v=$(grep -E '^version=|^versionCode=' /data/adb/modules/$m/module.prop 2>/dev/null | tr '\n' ' ')
  echo "$m : $v"
done
echo "===== MAGISK SETTINGS (denylist enforce=1?) ====="
magisk --sqlite "SELECT * FROM settings" 2>/dev/null
echo "===== SU LEAK CHECK ====="
echo "which su -> $(command -v su)"
ls -la /product/bin/su /system/bin/su /system/xbin/su /sbin/su /vendor/bin/su /debug_ramdisk/su 2>/dev/null
echo "-- is /product/bin/su visible in imagin namespace? --"
PID=$(pidof com.imaginbank.app)
echo "imagin pid=$PID"
if [ -n "$PID" ]; then
  nsenter -t $PID -m ls -la /product/bin/su /system/bin/su 2>/dev/null
  echo "-- magisk mounts visible to app? --"
  nsenter -t $PID -m sh -c 'grep -iE "magisk|/data/adb|worker" /proc/self/mounts' 2>/dev/null | head
fi
echo "===== VERIFIED BOOT / ROOT PROPS ====="
for p in ro.boot.verifiedbootstate ro.boot.flash.locked ro.boot.vbmeta.device_state sys.oem_unlock_allowed ro.oem_unlock_supported ro.debuggable ro.secure ro.build.type ro.build.tags init.svc.adbd service.adb.root ro.boot.veritymode vendor.boot.verifiedbootstate ro.boot.warranty_bit; do
  echo "$p = $(getprop $p)"
done
echo "===== FINGERPRINT / VERSION CONSISTENCY ====="
echo "release = $(getprop ro.build.version.release)"
echo "sdk     = $(getprop ro.build.version.sdk)"
echo "id      = $(getprop ro.build.id)"
echo "sec_patch = $(getprop ro.build.version.security_patch)"
echo "fp      = $(getprop ro.build.fingerprint)"
echo "===== GMS VERSION ====="
dumpsys package com.google.android.gms 2>/dev/null | grep -m1 versionName
echo "===== DONE ====="
