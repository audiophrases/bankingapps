# imaginBank — bug report (for imagin / CaixaBank support)

**App:** imaginBank `com.imaginbank.app` v4.59.0 (targetSdk 36)
**Device/OS:** Android 16 (API 36), ARM64
**Symptom:** The app **crashes and restarts** when opening the **card request** screen (and other flows
that run the security check). Login, fingerprint, and signature activation work.

## Crash (uncaught exception, kills the process)

```
FATAL EXCEPTION: DefaultDispatcher-worker-N
Process: com.imaginbank.app
java.lang.IllegalStateException: Already resumed
    at kotlin.coroutines.SafeContinuation.resumeWith(SafeContinuationJvm.kt)
    at com.imaginbank.commons.utils.RootedUtils$ICustomTabsCallback.extraCallback
    at com.imaginbank.commons.utils.RootedUtils$ICustomTabsCallback.invoke
    at com.imaginbank.commons.utils.RootedUtils$extraCallbackWithResult.ICustomTabsCallback
    at com.caixabank.adam.arq.arqsecurity.checker.impl.RaspSecurityCheckerImpl$verifyAllSecurityChecks$1$1.onActivityLayout
    at com.caixabank.adam.arq.arqsecurity.checker.impl.RaspSecurityCheckerImpl$verifyAllSecurityChecks$1$1.emit
    at kotlinx.coroutines.flow.StateFlowImpl.collect
    at com.caixabank.adam.arq.arqsecurity.checker.impl.RaspSecurityCheckerImpl$verifyAllSecurityChecks$1.invokeSuspend
```

## Root cause

`RaspSecurityCheckerImpl.verifyAllSecurityChecks` `collect`s a **`StateFlow`** and calls
`Continuation.resume(...)` on a **single‑shot `SafeContinuation`** inside the collector. A `StateFlow`
emits its current value on subscription **and re‑emits on every change**, so the collector fires more than
once, and the second `resume` throws `IllegalStateException: Already resumed`. Because it runs on a
coroutine worker with no handler, it takes down the whole process.

This is a latent concurrency bug — it only needs the flow to emit ≥2 times before the awaiting coroutine
is torn down. Certain environments/timing (observed on an Android 16 build) reliably produce the second
emission, making the crash deterministic on the card‑request screen.

## Suggested fix

Resume the continuation **at most once**, e.g.:
- collect with `.first { … }` / `.take(1)`, or
- guard the resume (`if (!resumed.getAndSet(true)) cont.resume(...)`), or
- use `suspendCancellableCoroutine` + `cont.resume` once and cancel the collection.

## Repro

Rooted device is **not** required to reason about the defect (it's a coroutine/StateFlow lifecycle bug);
it was observed on a rooted Android‑16 device where root is otherwise hidden and login/signature succeed.
