package com.fix.imaginmode;

import android.app.Activity;
import android.os.Bundle;
import android.view.View;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import java.io.BufferedReader;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;

/**
 * imagin Mode Switch.
 *
 * "Signature mode"  = crash-fix LSPosed hook OFF (uninstalled) -> no Xposed in imagin's process,
 *                     so Secure-Element / signing operations work.
 * "Card mode"       = crash-fix LSPosed hook ON (installed + scoped) -> suppresses the
 *                     'Already resumed' Java crash; Secure-Element/signing break while active.
 *
 * Switching restarts imagin. Only one mode can be active at a time. This app does NOT hide the
 * hook from imagin's anti-tamper; it only toggles the benign crash-fix module.
 */
public class MainActivity extends Activity {

    private static final String HOOK_PKG = "com.fix.imaginrasp";
    private static final String IMAGIN   = "com.imaginbank.app";
    private static final String LSPD_DB  = "/data/adb/lspd/config/modules_config.db";

    private TextView status;
    private String apkPath;

    @Override
    protected void onCreate(Bundle b) {
        super.onCreate(b);
        float d = getResources().getDisplayMetrics().density;
        int pad = (int) (16 * d);

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(pad, pad, pad, pad);

        TextView title = new TextView(this);
        title.setText("imagin Mode Switch");
        title.setTextSize(22);
        title.setPadding(0, 0, 0, pad);
        root.addView(title);

        TextView desc = new TextView(this);
        desc.setText("SIGNATURE mode = crash-fix hook OFF -> signing / Secure-Element works.\n\n"
                + "CARD mode = crash-fix hook ON -> suppresses the 'Already resumed' crash on card "
                + "flows, but signing / Secure-Element break while it is on.\n\n"
                + "Switching restarts imagin. Only one mode at a time.");
        desc.setPadding(0, 0, 0, pad);
        root.addView(desc);

        root.addView(makeButton("🖊  Enable SIGNATURE mode", "signature"));
        root.addView(makeButton("💳  Enable CARD mode", "card"));
        root.addView(makeButton("ℹ  Check current mode", "status"));

        status = new TextView(this);
        status.setPadding(0, pad, 0, 0);
        status.setTextIsSelectable(true);
        ScrollView sc = new ScrollView(this);
        sc.addView(status);
        root.addView(sc);

        setContentView(root);

        // Extract the bundled crash-fix APK so root (su) can (re)install it.
        try {
            File out = new File(getFilesDir(), "imaginfix.apk");
            InputStream in = getAssets().open("imaginfix.apk");
            FileOutputStream fo = new FileOutputStream(out);
            byte[] buf = new byte[8192];
            int n;
            while ((n = in.read(buf)) > 0) fo.write(buf, 0, n);
            fo.close();
            in.close();
            out.setReadable(true, false);
            apkPath = out.getAbsolutePath();
            setStatus("Ready. Tap 'Check current mode' to see the current state.");
        } catch (Exception e) {
            apkPath = null;
            setStatus("Could not unpack bundled hook APK: " + e);
        }
    }

    private Button makeButton(String label, final String mode) {
        Button btn = new Button(this);
        btn.setText(label);
        btn.setOnClickListener(new View.OnClickListener() {
            @Override public void onClick(View v) { run(mode); }
        });
        return btn;
    }

    private void setStatus(final String s) {
        runOnUiThread(new Runnable() { @Override public void run() { status.setText(s); } });
    }

    private void run(final String mode) {
        setStatus("Working…");
        new Thread(new Runnable() {
            @Override public void run() {
                String cmd;
                if ("signature".equals(mode)) {
                    cmd = "pm uninstall " + HOOK_PKG + " 2>&1; "
                        + "am force-stop " + IMAGIN + "; "
                        + "echo; echo '=> SIGNATURE mode active (hook removed).'; "
                        + "echo 'Reopen imagin and do your signing / card-request confirmation.'";
                } else if ("card".equals(mode)) {
                    if (apkPath == null) { setStatus("Hook APK not available."); return; }
                    cmd = "A=" + apkPath + "; "
                        + "pm install -r $A 2>&1; sleep 3; "
                        + "sqlite3 " + LSPD_DB + " \"INSERT OR REPLACE INTO modules_state "
                        + "(module_pkg_name,user_id,enabled,scope_request_blocked) VALUES ('"
                        + HOOK_PKG + "',0,1,0);\"; "
                        + "sqlite3 " + LSPD_DB + " \"INSERT OR REPLACE INTO scope "
                        + "(module_pkg_name,app_pkg_name,user_id) VALUES ('"
                        + HOOK_PKG + "','" + IMAGIN + "',0);\"; "
                        + "pm install -r $A 2>&1; sleep 2; "
                        + "am force-stop " + IMAGIN + "; "
                        + "echo; echo '=> CARD mode active (crash-fix hook on).'; "
                        + "echo 'Reopen imagin. Signing / Secure-Element will not work in this mode.'";
                } else {
                    cmd = "if pm path " + HOOK_PKG + " >/dev/null 2>&1; then "
                        + "echo 'CURRENT: CARD mode (crash-fix hook installed).'; else "
                        + "echo 'CURRENT: SIGNATURE mode (hook removed).'; fi";
                }
                setStatus(su(cmd));
            }
        }).start();
    }

    private String su(String cmd) {
        StringBuilder sb = new StringBuilder();
        try {
            Process p = Runtime.getRuntime().exec(new String[]{"su", "-c", cmd});
            BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()));
            String line;
            while ((line = r.readLine()) != null) sb.append(line).append("\n");
            BufferedReader er = new BufferedReader(new InputStreamReader(p.getErrorStream()));
            while ((line = er.readLine()) != null) sb.append(line).append("\n");
            p.waitFor();
        } catch (Exception e) {
            sb.append("ERROR (is root granted to this app?): ").append(e);
        }
        return sb.length() == 0 ? "(no output)" : sb.toString();
    }
}
