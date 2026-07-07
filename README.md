# imaginBank on rooted custom‑ROM — diagnostic & fix notes

Investigation into getting **imaginBank** (`com.imaginbank.app`, CaixaBank's youth brand) working on a
**rooted POCO X3 NFC (surya)** running a **custom ROM (Infinity‑X, Android 16 / API 36)**, connected over USB.

> **Scope / boundary:** everything here is device‑side configuration + a benign crash workaround on the
> owner's own device. It does **not** defeat imagin's anti‑tamper (Revelock) / anti‑fraud protection.
> The one operation that remains broken in‑app (card‑request) is blocked by that anti‑tamper, and getting
> past it would require evading a live bank's fraud protection — which was deliberately **not** done.

---

## TL;DR status

| Area | State |
|---|---|
| Install / launch / login (fingerprint) | ✅ works |
| Root hidden from app | ✅ (Magisk DenyList; login & signature accept it) |
| **Signature activation / signing** | ✅ works **with the hook OFF** |
| **Request card (and other flows hitting the coroutine bug)** | ⚠️ needs the hook (fixes Java crash) |
| Hook ON → Secure‑Element / signing ops | ❌ native anti‑tamper crash |
| **Fully functional in‑app (card + signing simultaneously)** | ❌ not achievable on this ROM without defeating anti‑tamper |

It's an **either/or**:

| | Hook ON (coroutine fix) | Hook OFF |
|---|---|---|
| Request card | ✅ Java crash suppressed → but then native crash | ❌ Java `Already resumed` crash |
| Signature / signing | ❌ native `openmobile` crash | ✅ works |

---

## Environment

- **Device:** POCO X3 NFC (`surya`, `M2007J20CG`), Infinity‑X custom ROM, Android **16** (API 36).
- **Root stack:** Magisk 30.7 + Zygisk Next (`zygisksu`) + LSPosed + Play Integrity Fix ("Integrity Box") +
  TrickyStore + NoHello. `com.imaginbank.app` is in the Magisk **DenyList** and TrickyStore target list.
- **App:** `com.imaginbank.app` v4.59.0, targetSdk 36. Native libs of note:
  `librevelock.so` (Revelock/Feedzai RASP), `libtoolChecker.so` (hook/Frida/Xposed detector),
  `libstaticSignature-lib.so`, OMAPI Secure Element usage. The app **suppresses its own tombstones**
  (anti‑analysis), so native crashes don't leave standard `/data/tombstones` entries.
- **adb:** `C:\Users\Admin\AppData\Local\Android\Sdk\platform-tools\adb.exe`

---

## Root cause of the card‑request crash (definitive)

Requesting a card runs imagin's client‑side RASP `verifyAllSecurityChecks`, which drives its
root‑detection helper `RootedUtils`. Exact stack:

```
java.lang.IllegalStateException: Already resumed
    at kotlin.coroutines.SafeContinuation.resumeWith
    at com.imaginbank.commons.utils.RootedUtils$ICustomTabsCallback.extraCallback
    at com.imaginbank.commons.utils.RootedUtils$ICustomTabsCallback.invoke
    at com.imaginbank.commons.utils.RootedUtils$extraCallbackWithResult.ICustomTabsCallback
    at com.caixabank.adam.arq.arqsecurity.checker.impl.RaspSecurityCheckerImpl$verifyAllSecurityChecks$1$1.onActivityLayout
    at com.caixabank.adam.arq.arqsecurity.checker.impl.RaspSecurityCheckerImpl$verifyAllSecurityChecks$1$1.emit
    at kotlinx.coroutines.flow.StateFlowImpl.collect
```

**What happens:** the check `collect`s a Kotlin **`StateFlow`** and resumes a *one‑shot* `SafeContinuation`
on **every** emission. A `StateFlow` always emits its current value on `collect`, then re‑emits on change.
On this ROM the value changes during the check, so it emits **twice** (confirmed: the callback fired 2×) →
the continuation is resumed a second time → `IllegalStateException: Already resumed` → uncaught on a
coroutine worker thread → process death / restart.

**It is 100% internal to imagin** — there is **no real browser Custom Tab** involved (no
`CustomTabsService` bind, no browser process wakes up; the `ICustomTabsCallback` / `onActivityLayout` /
`extraCallbackWithResult` names are just obfuscation of imagin's own classes; the app uses an in‑app
WebView). It reproduces on this custom ROM; imagin works on stock firmware, so the extra emission is
triggered by ROM‑specific behavior that imagin's coroutine code doesn't guard against.

## Why the hook then breaks signing

The LSPosed module (`module/`) hooks `SafeContinuation.resumeWith` and swallows exactly the
`Already resumed` exception — this makes card‑request get *past* the Java crash (verified:
`[imaginfix] suppressed redundant SafeContinuation resume`). **But** injecting LSPosed makes imagin's
native anti‑tamper (`librevelock` / `libtoolChecker`) detect the Xposed presence during the
Secure‑Element step and crash natively (`SIGSEGV`/`SIGABRT` on `openmobile-*` threads). So the hook
trades the card‑request Java crash for a native crash on SE/signing operations.

## Things tried and ruled out

- `am compat disable NATIVE_HEAP_POINTER_TAGGING com.imaginbank.app` → rejected ("non‑debuggable app,
  user build"), even with `force_non_debuggable_final_build_for_compat=1`.
- `persist.arm64.memtag.app.com.imaginbank.app=off` → applied, no effect (crash is not MTE; si‑codes are
  `SEGV_MAPERR`/`SEGV_ACCERR`, not `SEGV_MTE*`).
- Disabling the Secure Element service (`pm disable com.android.se`) → it's persistent, and disabling it
  did not stop the crash.
- Changing browser / Custom Tabs provider → irrelevant (no real browser is used).
- Repackaging the APK with the bug fixed → breaks imagin's own signature + Play Integrity → app rejects
  itself. Not viable.

## The only routes to a *real* in‑app fix (and why they're out here)

1. **imagin fixes the coroutine bug** (guard the `StateFlow` collection so it resumes once, e.g.
   `first()` / `take(1)` / idempotent resume). → the right fix; see `docs/BUG-REPORT.md`.
2. Runtime patch **hidden from the RASP** (defeating anti‑tamper). → **deliberately not done** — this is
   the on‑device banking‑malware primitive; not the device owner's control to authorize (it's the bank's).

---

## The workaround module (`module/`)

Minimal LSPosed/Xposed module scoped to `com.imaginbank.app` that suppresses the `Already resumed`
double‑resume. See `module/src/com/fix/imaginrasp/Hook.java`.

- **Build:** `module/build.sh` (needs JDK 26 + Android build‑tools 37.0.0 on the paths in the script).
  Produces `module/imaginfix.apk`.
- **Install / enable (LSPosed direct‑DB is unreliable — the daemon only picks it up via an install
  broadcast):**
  ```sh
  adb install -r module/imaginfix.apk           # registers module with LSPosed daemon
  adb shell su -c 'sh /data/local/tmp/register.sh'   # sets enabled=1 + scope=imagin in LSPosed DB
  adb install -r module/imaginfix.apk           # reinstall forces daemon reload so it actually injects
  ```
  Verify injection: LSPosed log shows `[imaginfix] active in com.imaginbank.app`
  (`scripts/checkmod.sh` / `scripts/diaghook.sh`).
- **Effect:** fixes Java `Already resumed` flows; **breaks** Secure‑Element/signing while active. Enable it
  for card/Java‑crash flows, disable it (`adb uninstall com.fix.imaginrasp`) for signing.

## `scripts/`

Diagnostic + management shell scripts used during the investigation (push with `adb push … /data/local/tmp`
and run with `su -c`). `register.sh` enable/scope, `checkmod.sh`/`diaghook.sh` state, `diag.sh`/`extract*.sh`
crash capture, `se_probe.sh`/`se_off.sh` Secure‑Element, `toggle.sh` compat/memtag.

## Mode‑switch app (`switcher/`)

On‑device one‑tap toggle instead of adb. Package `com.fix.imaginmode` ("imagin Mode"), a small
root app (uses `su`) with three buttons:

- **Enable SIGNATURE mode** → `pm uninstall com.fix.imaginrasp` + force‑stop imagin → hook gone,
  signing / Secure‑Element works.
- **Enable CARD mode** → (re)install the bundled `imaginfix.apk`, set enabled+scope in the LSPosed DB,
  reinstall to force the daemon to reload, force‑stop imagin → crash‑fix hook active.
- **Check current mode** → reports whether the hook is installed.

It bundles `module/imaginfix.apk` in its assets. Build with `switcher/build.sh` → `switcher/imaginmode.apk`.
Install: `adb install -r switcher/imaginmode.apk`. Grant it root on first tap (Magisk prompt), or pre‑grant
via a Magisk `policies` row for its uid. **It does not hide the hook from the RASP** — it only toggles the
benign crash‑fix module and restarts imagin; you still can't use both modes at once.

## Current device state

The mode‑switch app is installed and has persistent root. Current mode: **SIGNATURE** (hook removed —
signing works). Use the app (or `adb uninstall` / reinstall `com.fix.imaginrasp`) to switch.
