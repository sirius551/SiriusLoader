# Stage 1: Stability

## Completed in this branch
- Serialized toggle transitions; pending enable requests cannot start after unloading.
- Idempotent registry cleanup, disconnect events first, reverse-order cleanup, isolate failures, release references.
- Verified config writes, last-known-good global config and profile index backups, validated profile loading order.
- Optional separate `bootstrap/SiriusLoader.lua` entry point: GitHub raw, GitHub raw redirect, then jsDelivr; compile before execution; never retry after runtime error.

The existing root `SiriusLoader.lua` remains the application entry point until the pending PRs are integrated. This intentionally avoids replacing the shared file with a loader while other changes are waiting for merge.

## Regression tests
Run `python tests/stability_regression.py` from the repository root (Python 3 and Lua 5.4, either a lua5.4 executable or liblua5.4.so.0). These tests extract the actual functions from the source and run them with small deterministic mocks. They do not simulate the Roblox engine.

## Manual release gate (not yet verified in Roblox)
1. Open/close repeatedly; quickly turn a function on/off; ensure only the final state remains active.
2. Respawn with each supported module enabled; disable it after respawn and check that its objects are removed.
3. Unload during an active module and while switching profiles; verify no lingering UI, module-owned instances, or callbacks. Run again once.
4. Save and load a profile with toggles and changed parameters; test damaged config recovery with an existing .bak file.
5. Profile frame time and memory after repeated open/close, respawn and unload cycles. Record the baseline and after values.
6. Test loader mirror failures; only one execution is allowed, and a runtime error must not trigger another mirror.
7. Review module conflicts individually; the shared toggle lifecycle does not automatically prove that all module combinations are compatible.

Do not merge the release branch without resolving prior PR overlap and completing the Roblox runtime checks.
