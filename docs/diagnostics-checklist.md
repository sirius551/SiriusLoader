# Stage 3 — Diagnostics

## What changed
- A bounded in-memory journal of 200 retained entries, with repeat coalescing, original event counts, severity filtering and chronological export.
- The on-screen journal shows the latest 50 matching entries; export includes all retained structured records.
- Direct errors from UI handlers, config writes and registered cleanup are captured even without LogService. Legacy log capture accepts Sirius-prefixed messages only; unrelated game logs are ignored.
- The active module display distinguishes requested ON, pending, startup, completed handler, and error states. A successful handler is not proof of actual engine-side behavior.
- Shows tracked connected listeners, live child tasks, client FPS sample, client-wide memory, uptime and export capability availability.
- Clipboard and verified text-file export are manual. No network upload, raw error messages, game/server identifiers, configuration data or child script names are added to the report. Review module labels before sharing.
- Reuses the existing menu sampler; no new frame loop and no registry scans while Diagnostics is hidden. Log rendering occurs only when its revision changes.

## Verification
Run `python tests/diagnostics_regression.py` (Python 3 and Lua 5.4). Tests exercise capacity, duplicate coalescing, older filtered errors, structured report, active states, own-log filtering, hidden UI, clipboard and file export, and unload. The stage 1 and 2 regression suites also pass after the changes.

## Manual Roblox checks
Open Diagnostics, enable/disable a benign test feature in your own place, verify status changes; switch tabs, return and check for fresh entries. Copy/export and inspect the result before sharing. Verify FPS and memory under the same workload. No actual Roblox runtime validation was performed here.
