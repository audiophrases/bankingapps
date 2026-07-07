#!/system/bin/sh
DB=/data/adb/lspd/config/modules_config.db
echo "-- modules --";       sqlite3 "$DB" "SELECT 'MOD:'||module_pkg_name||' | '||apk_path FROM modules;"
echo "-- modules_state --"; sqlite3 "$DB" "SELECT 'STATE:'||module_pkg_name||' enabled='||enabled||' user='||user_id FROM modules_state;"
echo "-- scope --";         sqlite3 "$DB" "SELECT 'SCOPE:'||module_pkg_name||' -> '||app_pkg_name FROM scope;"
echo "-- lspd logs (newest) --"; ls -lt /data/adb/lspd/log/ 2>/dev/null | head -6
