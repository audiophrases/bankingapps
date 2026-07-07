#!/system/bin/sh
echo "=== SE service before ==="; service list 2>/dev/null | grep -i secure_element
echo "=== disable com.android.se ==="
pm disable com.android.se 2>&1
echo "=== disabled list check ==="
pm list packages -d 2>/dev/null | grep -i "com.android.se"
echo "=== kill running SE + imagin ==="
am force-stop com.android.se 2>/dev/null
am force-stop com.imaginbank.app
echo "=== SE service after ==="; service list 2>/dev/null | grep -i secure_element || echo "secure_element service GONE"
echo DONE
