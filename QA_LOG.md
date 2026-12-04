# SiriusLoader QA journal

Updated: 2026-12-04
Branch: `codex/ui-settings-qa`
PR: [#10](https://github.com/sirius551/SiriusLoader/pull/10) (open, not merged)

This journal records observed checks only. PASS means the stated output was observed; source inspection alone is not a functional PASS.

## Iteration A — Settings theme and search

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Theme toggle | Real MCP `watch_value` + `screenshot_window`; changed dark→light and back | Light theme rendered, but the hovered toggle label stayed dark against a dark row (measured contrast about 1.28:1). Restored dark theme. No new console errors. | FAIL reproduced; source fix committed as `dfefd97`; patched runtime retest still pending |
| Global search | Real MCP UI tree + `watch_value`; typed “Светлая тема”; screenshot showed one matching result and Settings action | Query result appeared; no new console errors. Query text was restored afterward. | PASS |
| Real diagnostics | `ping`, `list_clients`, `get_console_output`, `get_diagnostics` | `pong`; client responsive; no new errors since sequence 22; diagnostics `[]`. Four older anonymous `:4: attempt to call a nil value` entries remain unattributed. | PASS for connectivity/readout; old errors unresolved |

## Iteration B — Static components and isolated checks

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Localization | Official Luau `luau.exe` ran an isolated harness containing the exact `LocalizeText` source block | 6 checks passed: RU→EN and EN→RU labels, dynamic status prefixes, unknown text, and unset language. | PASS (isolated function checks; not live UI) |
| Profile paths | Official Luau `luau.exe` ran an isolated harness containing the exact `ProfilePath` source block | 5 checks passed: ASCII path, blank-name fallback, Unicode encoding, rejection of an unsafe indexed path, and reuse of a valid indexed path. No files were read or written by the harness. | PASS (path helper only; not save/load end-to-end) |
| Harness setup | Luau CLI was first given a Unicode absolute path; a first profile harness had a missing newline | Both were harness invocation/assembly errors, not project failures. Switched to relative CLI paths and corrected the separator; final harness run passed. | Resolved |
| Source syntax | `luau-compile --only-parse SiriusLoader.lua` had passed after the source fix in the preceding iteration; source has not changed since. | Not rerun to avoid repeating an unchanged successful check. | PASS (prior run) |
| Repository checks | `git diff --check`, branch/status and commit comparison | Clean before this journal entry; current source is unchanged from the tested PR head. | PASS (prior run) |

## Iteration C — Current live-client boundary

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Real connection | Real MCP `ping` and `list_clients` | `pong`; injected client answered the probe and is alive. | PASS for availability only |
| Visible UI | Real MCP `screenshot_window` (1920 px) and `dump_visible_ui` | Screenshot showed Home at 1920×1009. UI tree returned 31 interactive items. The Home view displayed 25 active game features, including gameplay-affecting categories. | Observed |
| Navigation and controls | No clicks or property changes made in this iteration | Live interaction is blocked while gameplay features are already active; this avoids risking an accidental toggle or game-side action. | BLOCKED |
| Console and editor diagnostics | Real MCP `get_console_output` (`errors`, since 22) and `get_diagnostics` | 0 new console errors; diagnostics `[]`. | PASS for readout only |

## Iteration D — Isolated layout and cleanup checks

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Mobile sizing | Official Luau `luau.exe` ran a harness containing the source mobile dimension formulas and fit-scale calculation | 6 viewport cases passed (portrait, landscape, saved oversized dimensions, and narrow boundaries); rendered bounds stayed within the tested margins. | PASS (formula harness; not a device visual test) |
| Unload cleanup | Official Luau `luau.exe` ran the extracted cleanup/disconnect loop with stub connections and callbacks | Cleanup order, continuation after one isolated error, event disconnect, non-connection filtering, and registry clearing passed. The complete `UnloadHub` was not executed. | PASS (cleanup loop only) |

## Iteration E — Isolated bind, dropdown, and text-input checks

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Keybind parser | Official Luau `luau.exe` ran the exact `ParseBindName` source function against a mocked KeyCode enum | 9 checks passed for modifiers, standalone modifier keys, duplicate/empty modifiers, unknown keys, and empty binds. | PASS (parser only; no live key capture) |
| Dropdown state | Official Luau `luau.exe` ran the exact dropdown `setValue` source helper with mock options | Single selection fallback and silent update passed; multi-selection filtering, deduplication, and invalid-value normalization passed. | PASS (helper only; popup not opened) |
| Color text field | Official Luau `luau.exe` ran the exact HEX parser from ColorPicker | 4 checks passed for mixed-case RGB, invalid/short inputs, alpha parsing, and clamping; invalid input left color state unchanged. | PASS (parser only; no live field edit) |

## Remaining checks

- Recheck the theme fix in a runtime that has the patched source loaded.
- Test ordinary navigation and UI settings with gameplay controls safely inactive.
- Test Dropdown popup placement/scroll/search and keybind capture live in an isolated UI session.
- Test disposable profile save/load/restore end-to-end; do not use or delete a user profile.
- Test dropdowns, settings fields, keybind capture, RU/EN live rendering, notifications, and unload cleanup.
- Test the mobile layout on a mobile runtime or emulator; the formula harness is not a visual mobile test.
- Resolve the four older anonymous runtime errors if they can be attributed safely.

No new product defect was confirmed in Iterations B–C. No source file was changed in these iterations; this commit adds the requested QA record only.

## Iteration F - Isolated profile flow and live UI boundary

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Profile save/load | Official Luau `luau.exe` ran extracted `SnapshotState`, `ApplySnapshot`, `SaveProfile`, and `LoadProfile` with mocked widgets, codec, and in-memory filesystem | 3 checks passed: save/load restored values; missing profile preserved current values; saving an existing profile updated the entry without duplication. No real profile or user file was touched. | PASS (in-memory harness only; not end-to-end persistence) |
| Live GUI observation | CUA screenshot of the already-running Roblox window | Confirmed SiriusLoader is open and the Home panel lists 25 active gameplay features. No input was sent. Because the visible GUI exposes gameplay-affecting controls in the same navigation, interactive input was stopped to avoid an accidental game-side action. | BLOCKED for live controls |
| Sidebar navigation | Real MCP native `send_input` mousemove + scroll (reported `ok:true`); screenshot and `dump_visible_ui` showed no sidebar movement. CUA observation showed the menu, but no scroll/click was attempted. | Settings stayed outside the visible sidebar; no settings changed. Tool acceptance did not prove a UI response. | BLOCKED (input-to-scroll behavior unconfirmed) |
| Diagnostics | Real MCP read-only `get_console_output` and `get_diagnostics` from the preceding live read | No new console errors; diagnostics empty. Older anonymous errors remain unattributed. | PASS for readout only |

No product code changed in Iteration F. Live theme retest, navigation, and settings remain unverified against the patched runtime.

## Iteration G - Fresh Real MCP read-only diagnostics

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| MCP/server and client | Real MCP `ping`; `list_clients(probe=true)` | `ping` returned `pong`; one live client responded to probe at about 63 FPS. | PASS for connectivity/response only |
| Runtime errors | Real MCP `get_console_output(severity="errors", since=22)` | Returned `matched: 0`, `returned: 0`, `nextSince: 22`. | PASS for this read window; earlier errors remain unresolved |
| Editor diagnostics | Real MCP `get_diagnostics` | Returned `[]`. | PASS for currently open editor diagnostics only |

No GUI action or game-side code was executed in Iteration G. These diagnostics do not validate UI behavior.
