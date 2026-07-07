#!/system/bin/sh
DB=/data/adb/lspd/config/modules_config.db
APK="$(pm path com.fix.imaginrasp 2>/dev/null | sed 's/^package://')"
echo "module apk = $APK"
echo "=== [1] enable + scope module in LSPosed DB ==="
sqlite3 "$DB" "INSERT OR REPLACE INTO modules (module_pkg_name, apk_path) VALUES ('com.fix.imaginrasp', '$APK');"
sqlite3 "$DB" "INSERT OR REPLACE INTO modules_state (module_pkg_name, user_id, enabled, scope_request_blocked) VALUES ('com.fix.imaginrasp', 0, 1, 0);"
sqlite3 "$DB" "INSERT OR REPLACE INTO scope (module_pkg_name, app_pkg_name, user_id) VALUES ('com.fix.imaginrasp', 'com.imaginbank.app', 0);"
sqlite3 "$DB" "PRAGMA wal_checkpoint(TRUNCATE);"
echo "-- modules --";        sqlite3 "$DB" "SELECT module_pkg_name, apk_path FROM modules WHERE module_pkg_name='com.fix.imaginrasp';"
echo "-- modules_state --";  sqlite3 "$DB" "SELECT module_pkg_name,user_id,enabled FROM modules_state WHERE module_pkg_name='com.fix.imaginrasp';"
echo "-- scope --";          sqlite3 "$DB" "SELECT * FROM scope WHERE module_pkg_name='com.fix.imaginrasp';"
echo
echo "=== [2] ensure imagin in TrickyStore target (idempotent restore) ==="
T=/data/adb/tricky_store/target.txt
grep -qx com.imaginbank.app "$T" || printf 'com.imaginbank.app\n' >> "$T"
touch "$T"
echo "imaginbank lines in target.txt: $(grep -c imaginbank "$T")"
echo "=== DONE ==="
