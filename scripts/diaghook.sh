#!/system/bin/sh
DB=/data/adb/lspd/config/modules_config.db
echo "=== DB state now ==="
sqlite3 "$DB" "SELECT 'STATE '||module_pkg_name||' enabled='||enabled FROM modules_state WHERE module_pkg_name='com.fix.imaginrasp';"
sqlite3 "$DB" "SELECT 'SCOPE '||app_pkg_name FROM scope WHERE module_pkg_name='com.fix.imaginrasp';"
echo "=== module apk registered ==="
sqlite3 "$DB" "SELECT apk_path FROM modules WHERE module_pkg_name='com.fix.imaginrasp';"
echo "=== recent imaginfix log lines (active + suppressed) ==="
cat /data/adb/lspd/log/modules_*.log 2>/dev/null | grep imaginfix | tail -15
echo "=== hook present for crashing pids 25288 / 26394 ? ==="
cat /data/adb/lspd/log/modules_*.log 2>/dev/null | grep -E "25288|26394" | head
echo "=== uptime (did device reboot during cool-off?) ==="
uptime
cat /proc/uptime
