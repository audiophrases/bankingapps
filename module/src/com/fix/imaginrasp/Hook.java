package com.fix.imaginrasp;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.callbacks.XC_LoadPackage.LoadPackageParam;

public class Hook implements IXposedHookLoadPackage {

    public void handleLoadPackage(LoadPackageParam lpparam) throws Throwable {
        if (lpparam == null || !"com.imaginbank.app".equals(lpparam.packageName)) {
            return;
        }
        XposedBridge.log("[imaginfix] active in " + lpparam.packageName);

        // The RASP (RaspSecurityCheckerImpl.verifyAllSecurityChecks) collects a StateFlow and
        // resumes a kotlin SafeContinuation on each emit. On this device the flow emits twice,
        // so the second resumeWith throws IllegalStateException("Already resumed") on a
        // coroutine worker thread -> uncaught -> app crash/restart during card/SCA operations.
        // A correct implementation ignores a redundant resume; we make the second one a no-op
        // by swallowing exactly that exception. Nothing else is altered.
        XposedHelpers.findAndHookMethod("kotlin.coroutines.SafeContinuation", lpparam.classLoader, "resumeWith", Object.class, new XC_MethodHook() {
            @Override
            protected void afterHookedMethod(MethodHookParam param) throws Throwable {
                Throwable t = param.getThrowable();
                if (t instanceof IllegalStateException) {
                    if (t.getMessage() != null && t.getMessage().contains("Already resumed")) {
                        // Swallow the exception silently by clearing it
                        param.setThrowable(null);
                        param.setResult(null);
                    }
                }
            }
        });
    }
}
