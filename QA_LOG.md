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

## Iteration H - Source-linked search, toggle reset, and profile index

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| ApplySearch | Official Luau CLI through `Run-IsolatedTests.ps1`; extracted current function with fake UI tree | Checked empty/whitespace queries, localized and case-insensitive match, tab-name match, no-result state, repeated results, and active-page restore. A harness bug (nested wrapper around extracted function) and a fake parent-visibility omission were corrected; neither was a product defect. | PASS (isolated source-linked function, no live GUI) |
| Registered toggle reset | Official Luau CLI through full runner; extracted current reset loop with deterministic mock iteration | A getter and setter failure were placed before working widgets; later toggle resets continued, non-boolean settings stayed intact, and a fake resource counter was cleared by the mock `Set(false)` contract. Production callbacks and resources were not run. | PASS (loop source only; live teardown unverified) |
| Profile index | Official Luau CLI through full runner; extracted current `LoadProfileIndex` and `SaveProfileIndex` | Direct save/load, malformed entry filtering, whitespace normalization, absent writer, encode/write/read/decode errors, and state preservation passed with in-memory files. | PASS (isolated source-linked functions; real disk unverified) |
| Full isolated regression | `tests/gui_isolated/Run-IsolatedTests.ps1` | 19 of 19 programs passed; `results/latest.txt` records every generated source block and the test outputs. | PASS |
| Runner failure path | `Run-IsolatedTests.ps1 -LuauPath fixtures/fail-luau.cmd` with a temporary command that writes stderr and exits 23 | Confirmed and fixed a runner defect: PowerShell treated native stderr as terminating before the normal suite failure was recorded. Runner now stopped on test 1/19, returned 1, and `latest.txt` included the suite name, exit 23, and stderr. Temporary fixture was removed. | PASS (controlled failure path after runner fix) |
| Syntax and analyzer | Official `luau-compile.exe --only-parse SiriusLoader.lua`; official `luau-analyze.exe SiriusLoader.lua` | Parse completed successfully. Analyzer exited 1 with many diagnostics for unavailable Roblox/executor globals (`Enum`, `UDim2`, `task`, file APIs) and a type-complexity diagnostic; output is not treated as a clean analysis. | PASS syntax; analyzer BLOCKED/FAIL without project platform definitions |
| Repository state | `git diff --check`; branch, HEAD, history and remote ref inspection | Feature branch is `codex/ui-settings-qa`; remote branch matched the pre-commit HEAD at inspection. Staged and unstaged diff checks passed; this change is published only to the feature branch. No Roblox script or gameplay action was run. | PASS for branch scope |
| Real MCP diagnostics | `ping`; `list_clients` | `pong`; one client responded to a read-only health probe. No screenshot, console read, script execution, or UI input in this iteration. | PASS for availability only |

No product defect was confirmed in Iteration H. The tested resource release is a fake callback contract only. Theme retest, real filesystem behavior, runtime UI rendering, and real toggle callback cleanup still need an isolated Roblox runtime.

## Iteration I - Notification behavior in an isolated GUI

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Notify | Official Luau CLI through `Run-IsolatedTests.ps1`; extracted current `Notify` function with fake GUI tree and timer | Verified disabled/snapshot suppression, force display, RU→EN title/body, error/warning colors, 1.5-second minimum, mobile height, timer cleanup, and idempotent manual close. An initial assertion used the wrong fake `UDim2` slot; it was corrected to the source's Y.Offset slot without changing expected behavior. | PASS (isolated source-linked function; no Roblox rendering) |
| Full isolated regression | `tests/gui_isolated/Run-IsolatedTests.ps1` | 20 of 20 programs passed; `latest.txt` traces `Notify` and all other current extracted source blocks. | PASS |
| Product/source state | `git diff --name-only` review | No `SiriusLoader.lua` product logic changed; changes remain test fixtures, runner, traceability, and QA record. | PASS |

Notification layout/timing remains unverified in a Roblox renderer. Existing Real MCP errors are historical anonymous line-4 errors; no game script or UI action was run for this isolated test.

## Iteration J - Menu blur setting

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| SetMenuBlur | Official Luau CLI through `Run-IsolatedTests.ps1`; extracted current function with a fake blur effect and deterministic tween callbacks | Checked desktop/mobile timing, enable/disable, tween cancel and replacement, stale completion after reopen, size clamp/fallback, disabled setting, and destroyed/missing effect. | PASS (isolated source-linked function; no Roblox Lighting effect created) |
| Full isolated regression | `tests/gui_isolated/Run-IsolatedTests.ps1` | 21 of 21 programs passed; menu blur source trace included. | PASS |

Real menu blur rendering, actual Tween completion timing, and its `OnUnload` registration remain unverified in Roblox. No product code changed in Iteration J.

## Iteration K - Menu key guard

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| HasValidMenuToggleKey | Official Luau CLI through `Run-IsolatedTests.ps1`; extracted current guard with mock Enum | Known key accepted; empty, missing, Unknown and wrong-type values rejected; Enum lookup exception contained. No input callback or feature Toggle ran. | PASS (isolated source-linked helper) |
| Full isolated regression | `tests/gui_isolated/Run-IsolatedTests.ps1` | 22 of 22 programs passed; current `latest.txt` includes the helper trace. | PASS |

Actual keyboard/focus handling and menu open/close wiring remain unverified because they are attached to the live interface. No product code changed in Iteration K.

## Iteration L - Menu visibility and animation state

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| SetVisible | Official Luau CLI through `Run-IsolatedTests.ps1`; extracted current visibility function with deterministic tween/delay stubs | Verified show/hide, invalid-bind refusal without state changes, ScreenGui re-enable, configured scale/transparency, minimized bar, drag release, snappy fade durations, delayed body reveal, and stale show callback rejection after close. A prior stale-callback assertion only checked that the frame remained visible during its closing animation; strengthened it to also require the body remain hidden and no final clamp occur. No prior test failure was observed. | PASS (isolated source-linked function; no Roblox rendering) |
| Full isolated regression | `tests/gui_isolated/Run-IsolatedTests.ps1` | 23 of 23 programs passed; menu visibility source trace is present in `latest.txt`. | PASS |

Actual Roblox UI input, real tween scheduling/rendering, live sidebar layout, and effect integration remain unverified; the isolated test does not run game functions. `ApplySearch` was rechecked in the same source-linked suite: no production-logic discrepancy was confirmed, so it is not recorded as a bug.

## Iteration M - Toggle callback cleanup and global search lifecycle

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Configs toggle reset + `Toggle:Set` | Official Luau CLI through full runner; extracted both the reset loop and production Toggle:Set method | Getter, setter, and toggle callback errors were contained; the reset continued to healthy toggles; non-boolean settings stayed unchanged; safe callback stub released an in-memory resource once and repeat reset did not reacquire/release it. No gameplay callback was executed. | PASS (source-linked isolated methods with safe callbacks) |
| ApplySearch query clearing | Full runner, exact current `ApplySearch` extraction; clicked a fake global result and measured state | Failed assertion expected `SearchBox.Text=""`, results hidden, and zero rows; diagnostic actual was `""`, `false`, and `1`. Production empty-query path hid the Results frame but left prior result rows attached. Moved row cleanup before the query branch so both new searches and clearing remove old rows. | FAIL reproduced; FIXED in `SiriusLoader.lua` |
| ApplySearch navigation and inputs | Full runner with fake signals, RenderStepped/task stubs and page geometry | Verified cross-tab match and click navigation, search clearing, old-row removal, scroll offset 147 for test geometry, localized/case-insensitive match, active-tab restoration, whitespace/empty/malformed queries, and repeated search. A stale test expectation for Settings after intentional navigation to Home was corrected to follow the current active tab; no product defect. | PASS (source-linked function; no Roblox rendering) |
| Profile index | Current suite extraction of `LoadProfileIndex` and `SaveProfileIndex` with memory filesystem/codec | Save/load, malformed entries and read/write/encode/decode failures remained passing; no user files touched. | PASS (isolated in-memory dependencies) |
| Runtime diagnostics | Read-only Real MCP `ping`, `list_clients`, `get_console_output(severity="errors", limit=20)`, `get_diagnostics` | `ping` returned `pong`; the responsive client had rejoined since the previous observation and was not currently in a game; diagnostics returned `[]`; console contained four prior anonymous line-4 runtime errors (seq 0, 17, 18, 20) and none with a newer sequence. No screenshot, script execution, or UI input was performed. | BLOCKED for live UI/runtime verification |
| Full isolated regression | `tests/gui_isolated/Run-IsolatedTests.ps1` | 23 of 23 programs passed; `latest.txt` includes updated source traces for both reset loop and `Toggle:Set`, plus the ApplySearch body. | PASS |

The search cleanup is a confirmed UI lifecycle defect; the hidden rows otherwise persist until another non-empty query and retain result references. Roblox rendering/input and real file persistence remain unverified.

## Iteration N - Dropdown option callbacks and close lifecycle

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Dropdown popup rows | Official Luau CLI through `Run-IsolatedTests.ps1`; extracted current `notifyChange`, `closePopup`, `setValue`, `choiceRowHeight`, and `renderOptions` blocks | Single-select click applies/callbacks then destroys popup/overlay after its delayed close; multi-select click toggles, refreshes rows, stays open, filters no-match, and closes immediately when requested. | PASS (source-linked callbacks, fake GUI/timing) |
| Fake `GetChildren` contract | Dropdown multi-click assertion expected old row removed, same popup open, overlay alive; observed old row remained because fake returned its mutable internal child list. Official Roblox API documentation describes `GetChildren()` as returning an array of children; updated dropdown/search fakes to return a cloned array. Also added the missing fake method to generated Instances after the first run raised a runtime error. No production dropdown bug was confirmed. | Harness fidelity issue fixed; assertion unchanged | PASS (verified by rerun) |
| Full isolated regression | `tests/gui_isolated/Run-IsolatedTests.ps1` | 23 of 23 programs passed; current dropdown source trace now lists all extracted callback blocks. | PASS |

Popup creation from the anchor button, real outside-overlay click delivery, Roblox tween timing, and rendered hit targets remain unverified. No gameplay or executor code was run or changed.

## Iteration O - Regression verification and runtime status

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Registered Toggle reset | Full isolated runner; 23 generated Luau programs, including fresh extraction of the reset loop and production `Toggle:Set` | Getter, setter, and callback failures were contained; later toggles still reset; boolean states rendered off; non-boolean values stayed unchanged; a safe fake callback released its test resource once; repeat reset was stable. | PASS (source-linked isolated code; real feature callbacks/resources remain unverified) |
| ApplySearch | Full isolated runner; fresh extraction of current function | Global/tab and localized matching, stale-row cleanup, clear-to-active-tab restore, result click navigation/scroll target, empty/whitespace/malformed inputs, and repeated calls passed. The previously confirmed stale-row defect remains fixed in production source. | PASS (source-linked isolated function) |
| Profile index | Full isolated runner; fresh `LoadProfileIndex`/`SaveProfileIndex` extraction and memory filesystem | Save/restore, malformed index entries, missing writer, encode/write/read/decode failures and repeated operations passed without touching real files. | PASS (source-linked isolated functions) |
| Real MCP read-only diagnostics | `ping`, `list_clients(probe=true)`, `get_console_output(severity="errors", limit=20)`, `get_diagnostics` | `ping=pong`; client PID 10016 answered at 58 FPS, alive/in-game, generation 7 (rejoined since the previous observation); editor diagnostics `[]`; console returned four retained anonymous line-4 nil-call errors (seq 0, 17, 18, 20). No cause can be attributed from these lines. No UI action or script execution. | PASS for diagnostic reads; live UI behavior not tested |
| Full isolated suite and compiler | `Run-IsolatedTests.ps1`; `luau-compile.exe --only-parse SiriusLoader.lua` | 23/23 generated tests passed; full production file parsed with exit code 0. `latest.txt` contains the latest runner output and source traces. | PASS |
| Patch hygiene | `git diff --check`; `git diff --cached --check` | Both returned exit code 0. | PASS |

Traceability remains 23 source-linked generated programs, 0 guarded-copy, 0 model-only. Roblox rendering, actual runtime callbacks and filesystem integration remain unverified. Next priority: source-link any still model-only cases found during the broader inventory, then arrange a safe local Roblox Studio verification for rendering/input and real persistence without invoking gameplay features.

## Iteration P - Config sanitization edge cases

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Safe startup-config normalization | `Run-IsolatedTests.ps1`; extracts Accent/scalar, bind, collection, interface/blur/tutorial/animation blocks directly from the current source | Valid, malformed, out-of-range, sparse, legacy, and repeated values passed. Checked key validation, default bind mode, recent/favorite filtering, strict UI booleans, and clamping. The `ExecutorEnv` assignment and gameplay/ESP/FPS settings were excluded. No new production defect was confirmed. | PASS (source-linked isolated blocks) |
| Harness assembly diagnostics | Official Luau CLI reported two syntax errors from missing newlines at extracted-block boundaries; after fixing those, an Accent assertion exposed an incorrect test expectation (invalid third component uses source default 218), and a TutorialCompleted assertion showed that field was outside the selected source slice. Corrected the boundaries/expectation and included only the exact safe production line. No assertion was weakened to pass. | Harness-only issues fixed; no product defect | PASS after rerun |
| Full isolated regression | `tests/gui_isolated/Run-IsolatedTests.ps1` | 24 of 24 programs passed; `latest.txt` includes the new normalization trace and both edge-case scenarios. | PASS |

Traceability is now 24 source-linked programs, 0 guarded-copy, 0 model-only. The new normalization tests do not validate the excluded executor/gameplay settings, real Roblox UI rendering, or disk persistence. Next priority: audit any remaining config/UI source that lacks a source-linked behavioral check, then preserve live Roblox tests as unverified under the read-only Real MCP boundary.

## Iteration Q - Dropdown popup event wiring

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Dropdown anchor and popup search | Full `Run-IsolatedTests.ps1`; fresh extraction of production `openPopup` and its anchor-click connection with fake ScreenGui, viewport, and signals | Anchor click created the popup and option rows; desktop search received focus; Text property signal filtered rows and clearing restored them. | PASS (source-linked isolated GUI model) |
| Outside click, mobile mode, and unload | Same source-linked harness; fake overlay click, mobile viewport and captured `OnUnload` callback | Outside click began animated close then destroyed popup/overlay; mobile popup fit the fake viewport without capturing keyboard focus; unload callback closed and destroyed the popup. | PASS (source-linked isolated GUI model) |
| Regression | Full runner | 24/24 programs passed; no production defect reproduced. Updated `TRACEABILITY.md` now distinguishes the verified fake event wiring from unverified Roblox rendering/timing/touch delivery. | PASS |

This iteration used no Real MCP tools and tested no real Roblox client. UI timing, visual hit regions and touch input remain runtime-only checks.

## Iteration R - Malformed FPS setting regression

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| FPSOptions malformed value reproduction | Before the production fix, full runner extracted current FPS option initialization, `fpsSaveProperty`, and `fpsApplyObject`; invoked only with a fake PointLight table and `{Lights="false"}` | Failed assertion expected fake `Enabled=true`; actual was `Enabled=false`. The default loop only replaced nil values, and the production condition `if fpsOptions.Lights then` treats a non-empty string as true. This confirmed a config bug without touching Roblox objects. | FAIL reproduced; fixed |
| FPSOptions normalization | Changed the default seeding loop to replace every non-boolean option with its existing default; retained valid true/false values | Same source-linked regression now passes: malformed `"false"` falls back to `Lights=false`, fake PointLight remains enabled, valid values stay intact, and empty saved options receive defaults. | PASS (isolated fake object) |
| Full regression | `Run-IsolatedTests.ps1` | 25 of 25 programs passed after the fix. | PASS |

Traceability is now 25 source-linked programs, 0 guarded-copy, 0 model-only. The isolated FPS test does not exercise the real master toggle or any Workspace/Lighting object. Next priority: continue auditing settings/config initialization with the same fake-only boundary; live Roblox visuals and real filesystem integration remain unverified.

## Iteration S - Bind capture lifecycle

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| BeginBindCapture / StopBindCapture | `Run-IsolatedTests.ps1`; freshly extracts the current capture functions and unload registration, then runs against a fake input signal and deterministic timers | Mouse, Unknown, and disallowed modifier inputs were ignored; overlapping capture was rejected; valid and explicitly allowed modifier keys were captured once; Escape/Backspace cleared the bind; stale timer did not alter a completed capture; timeout, callback error, unload, disconnect, and repeated stop behavior passed. No real keyboard input or feature callback ran. | PASS (source-linked isolated harness) |
| Full isolated regression | `Run-IsolatedTests.ps1` | 26 of 26 programs passed; `latest.txt` lists the bind-capture trace and all test results. | PASS |

Traceability is now 26 source-linked programs, 0 guarded-copy, 0 model-only. Actual Roblox keyboard focus and widget behavior remain unverified. This iteration used no Real MCP tools and made no production-code changes.

## Iteration T - Bind widget integration

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| AttachBind GUI wiring | Official Luau CLI through Run-IsolatedTests.ps1; fresh extraction of production AttachBind and ParseBindName, fake GUI signals/config/save/toggle state | Saved chip text/mode, held Ctrl+Shift modifier capture, persisted clear, timeout restore and notification, Toggle → Hold → Always → Toggle cycle, no-hotkey persisted-state cleanup, and mobile hiding passed. The feature action callback counter stayed at zero. | PASS (source-linked isolated harness; no feature callback run) |
| Harness diagnostics | Targeted generated Luau test and full runner | Initial failures were harness construction issues: duplicate function declaration, Enum fakes used identical boolean values, and capture stub did not reset Listening before callback. Each issue was fixed in the fake contract; assertions remained strict. No production defect was confirmed. | PASS after correction |
| Full isolated regression | Run-IsolatedTests.ps1 | 27 of 27 programs passed; latest.txt contains the new AttachBind source trace and test result. | PASS |

Traceability is now 27 source-linked programs, 0 guarded-copy, 0 model-only. Actual Roblox focus/input delivery, visual widget rendering, disk persistence, and callbacks for real game features remain unverified. This iteration used no Real MCP tools and made no production-code changes.

## Iteration U - Slider numeric input and state

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Slider value model and numeric input | Official Luau CLI through Run-IsolatedTests.ps1; freshly extracts production fmt/setValue/Set/SetBounds and TextBox FocusLost callback | Rounding, low/high clamp, reversed-bound normalization, silent update, decimal-comma entry, invalid-input restoration/notification, release callback, repeated input, and callback error containment passed. All callbacks were controlled local test functions. Pointer and touch drag callbacks were not exercised. | PASS (source-linked isolated block) |
| Harness diagnostics | First generated run hit a controlled callback error branch with no fake text label; production error reporting uses it in the warning. Added the test label dependency and retained the error assertion. No production defect was confirmed. | Harness dependency corrected | PASS after correction |
| Full isolated regression | Run-IsolatedTests.ps1 | 28 of 28 programs passed; latest.txt includes the slider input source trace and test result. | PASS |

Traceability is now 28 source-linked programs, 0 guarded-copy, 0 model-only. Actual Roblox text input/rendering, pointer/touch dragging, live page scrolling, persistence and callbacks for real feature settings remain unverified. No Real MCP tools or production-code changes in this iteration.

## Iteration V - Slider pointer/touch drag lifecycle

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Slider drag and shared input router | Official Luau CLI through Run-IsolatedTests.ps1; freshly extracts Slider begin/from/release/cancel callbacks plus the shared UIS InputChanged/InputEnded and OnUnload handlers | Mouse drag updated values and fired OnRelease; unrelated keyboard input was ignored; another slider could not steal an active drag. Touch ownership rejected a competing touch, updated only for the owned TouchInputObject, and released cleanly. Page scrolling was restored on release and unload; unload cancellation did not send a false OnRelease. All feature callbacks were safe in-memory counters. | PASS (source-linked isolated GUI harness) |
| Full isolated regression | Run-IsolatedTests.ps1 | 29 of 29 programs passed; latest.txt includes the fresh pointer/touch source trace and PASS results. | PASS |

Traceability is now 29 source-linked programs, 0 guarded-copy, 0 model-only. Real mouse/touch delivery, frame timing and rendered layout remain unverified in Roblox. No production code changed in this iteration; no Real MCP tools were used.

## Iteration W - Profile save/list UI integration

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Save profile UI callback | `Run-IsolatedTests.ps1`; freshly extracts the current Configs profile-name Input and Save button wiring, uses a fake button and in-memory profile callback | Whitespace-only names were rejected without saving; valid names were trimmed; failed save did not rebuild the list; successful save triggered one list rebuild. | PASS (source-linked isolated GUI harness) |
| Dynamic profile list | Same generated Luau program; freshly extracts production `RebuildProfileList`, with fake load/delete callbacks and fake frame destruction | Generated Alpha/Beta load/delete rows; loading Beta updated selection and destroyed stale rows; deleting Alpha retained Beta; failed load preserved selection; empty and repeated rebuild produced the empty label without stale buttons. | PASS (source-linked isolated GUI harness) |
| Harness diagnostic | First attempt failed because the fake omitted the lexical `profileListItems` upvalue. Added that dependency and corrected the shared `RebuildProfileList` binding; assertions were retained. No product defect was confirmed. | Harness-only issue fixed and rerun passed | PASS after correction |
| Full regression and parser | Full `Run-IsolatedTests.ps1`; `..\luau-tools\luau-compile.exe --only-parse SiriusLoader.lua`; `git diff --check`; `git diff --cached --check` | 30 of 30 generated tests passed. Luau parse and both whitespace checks passed. One initial compiler invocation used an incorrect relative path and did not run; the corrected exact path ran successfully. | PASS |

Traceability is now 30 source-linked programs, 0 guarded-copy, 0 model-only. Profile UI behavior was verified against current function bodies and fake UI/filesystem callbacks only; Roblox click rendering and real disk integration remain unverified. No Real MCP tools were used and no production code changed in this iteration.

## Iteration X - Read-only Real MCP recheck

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Real MCP and client state | `ping`; `list_clients` | MCP returned `pong`. One client answered (59 FPS, character present) but reported `inGame=false`; this does not establish a usable test session. | PASS (connection/state read only) |
| Current Roblox window | `list_roblox_windows`; `screenshot_window` for the listed PID; `dump_visible_ui` (`maxItems=100`) | The screenshot showed Roblox's disconnected dialog: idle for 20 minutes, error code 278. UI dump reported 319 elements but was truncated to 100; it did not confirm a visible SiriusLoader window. No input was sent and no settings were changed. | BLOCKED (no active game UI) |
| Runtime console and editor diagnostics | `get_console_output(severity="errors")`; `get_diagnostics` | Console returned four anonymous `Script '', Line 4: attempt to call a nil value` errors (seq 0, 17, 18, 20); no source identity is available to attribute them to SiriusLoader. Real editor diagnostics returned an empty list for its currently open tabs. | BLOCKED for attribution; PASS for read |
| PR state | GitHub `get_pr_info` for PR #10 | PR is open and unmerged; head is `524693b`. No merge or metadata changes were made. | PASS |

This iteration was diagnostic only and used the read-only Real MCP tools listed above. It did not run a script in Roblox or exercise the disconnected UI. Live visual and functional checks remain unverified until an active Roblox session is available. `latest.txt` remains the output of the most recent full isolated run (30/30).

## Iteration Y - Segmented settings control

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| `SegmentedControl` selection and Set | Full isolated runner; freshly extracts `tab:SegmentedControl` from current `SiriusLoader.lua` and wires fake buttons/signals, theme colors, callbacks, and warning sink | Defaults, ID/label normalization, click selection, active styling, silent Set, valid/repeated Set, empty choices, and callback-error containment passed. The initial invalid-value assertion failed against production: expected the callback count to remain 1 after `Set("not-an-option")`; actual count became 2 while selection remained `minimal`. | FAIL reproduced; production defect confirmed |
| Fix and retest | Updated `setValue` to return before rendering/callback when the requested value is not among `choices`; reran the source-linked full suite | Invalid Set now leaves selected state and callback count unchanged. All other covered behaviors, including valid repeated Set and callback error handling, passed. | PASS |
| Regression, parser and diff | `Run-IsolatedTests.ps1`; `..\luau-tools\luau-compile.exe --only-parse SiriusLoader.lua`; both diff checks | 31/31 source-linked programs passed. Luau parse and both diff checks passed. | PASS |

Traceability is now 31 source-linked programs, 0 guarded-copy, 0 model-only. The generic segmented control is tested with fake UI; actual animation settings rendering and persistence remain unverified in Roblox. This code change affects only the ordinary UI widget method.

## Iteration Z - Search Text event wiring

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| SearchBox Text signal | Extended the existing source-linked `ApplySearch` harness to extract the exact production `GetPropertyChangedSignal("Text"):Connect(ApplySearch)` binding and dispatch a fake property-changed signal | A unique no-match query removed prior rows and showed the empty state; clearing through the same signal restored the active page. The direct function scenarios continued to pass. | PASS (current function and binding, isolated fake UI) |
| Harness setup | Full runner initially rejected a line-anchored regex against CRLF source, then one assertion inspected the button's empty text instead of the separate result-label child. Removed the anchor and changed the assertion to distinguish the no-match state. No production issue was indicated. | Harness fixes only; assertions still verify visible state/result count | PASS after correction |
| Full regression | `Run-IsolatedTests.ps1` | All 31 programs passed, including segmented-control regression and the SearchBox signal path. | PASS |

Traceability remains 31 source-linked, 0 guarded-copy, 0 model-only. Real Roblox TextBox event delivery and rendering remain unverified because the client screenshot showed the session disconnected.

## Iteration AA - Settings language callbacks

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| RU/EN interface buttons | Full isolated runner; freshly extracts the Settings button callback slice and invokes it with fake buttons, memory writer, JSON encoder and notification sink | Russian and English callbacks selected the matching language, updated `Config.Language`, wrote the expected in-memory payload, and notified. Controlled write failure remained inside the callback's `pcall`; a missing writer did not block language selection or notification. | PASS (source-linked Settings callbacks) |
| Full regression | `Run-IsolatedTests.ps1` | 32/32 programs passed, including the current segmented-control and search-signal cases. | PASS |

Traceability is now 32 source-linked programs, 0 guarded-copy, 0 model-only. The callback test does not verify actual disk writes or real GUI clicks; both remain runtime-only checks and were not attempted with the disconnected Roblox client.

## Iteration AB - Animation settings callbacks

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Animation profile setting | Full runner; freshly extracts the production Settings section containing the animation profile callback and executes it with fake controls/config/save/notify | All three values (`smooth`, `snappy`, `minimal`) updated `Config.MenuAnimationMode`, generated save snapshots, and notifications. | PASS (source-linked callbacks) |
| Menu animation setting and refresh | Same fresh source slice; callbacks for `book`, `zoom`, `slide`, `fade`, and `none`, then `updateMenuAnimationButton` with a fake control | Every option updated and persisted; refresh copied the current value with `silent=true`, with no extra save or notification. | PASS (source-linked callbacks) |
| Harness assembly | First attempt ended extraction at the animation section header, before the controls. Adjusted the end marker to the next Settings section. No product assertion was weakened and no product defect was found. | Harness source slice corrected | PASS after correction |
| Full regression | `Run-IsolatedTests.ps1` | 33/33 programs passed. | PASS |

Traceability is now 33 source-linked programs, 0 guarded-copy, 0 model-only. Roblox clicks, disk persistence, and visual animation behavior remain unverified.

## Iteration AC - Dashboard/Classic style buttons

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Interface style buttons | Full runner; freshly extracts Dashboard/Classic callbacks and status label with fake Settings buttons, persistence sink and notifications | Both buttons set the expected `Config.InterfaceStyle`, upgraded `InterfaceStyleVersion` to 4, stored the updated snapshot, refreshed the status label, and notified. Repeating Classic stayed stable. | PASS (source-linked callbacks) |
| Full regression | `Run-IsolatedTests.ps1` | 34/34 generated programs passed. | PASS |

Traceability is now 34 source-linked programs, 0 guarded-copy, 0 model-only. Live UI click delivery and applying the saved style after a Roblox restart remain unverified.

## Iteration AD - Blur setting callbacks

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Blur toggle and strength slider | Full runner; freshly extracts production Settings callbacks and release handler with fake controls, menu visibility, `SetMenuBlur` recorder and save sink | Strength changes applied only when blur was enabled and the menu visible; moving the slider did not save until release. Toggle-off updated config, requested blur reevaluation and saved; changes while disabled skipped apply but saved on release; enabling while hidden passed the hidden state to the blur helper. | PASS (source-linked callbacks) |
| Full regression | `Run-IsolatedTests.ps1` | 35/35 programs passed. | PASS |

Traceability is now 35 source-linked programs, 0 guarded-copy, 0 model-only. Actual blur rendering/tween behavior and file persistence still need Roblox runtime verification.

## Iteration AE - Hidden-tab settings

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Category visibility toggles | Full runner; freshly extracts the production `hiddenTabToggles` initialization and per-tab callback loop with fake Settings toggles and navigation state | Home/Settings had no toggles; persisted Movement=false initialized hidden; hiding active Visuals updated config/button and navigated to Home before save; showing restored it; hiding/showing background Movement did not disturb Home. Repeated state writes remained isolated by tab. | PASS (source-linked callbacks) |
| Full regression | `Run-IsolatedTests.ps1` | 36/36 generated programs passed. | PASS |

Traceability is now 36 source-linked programs, 0 guarded-copy, 0 model-only. Live navigation rendering and config-file startup restoration remain unverified.

## Iteration AF - Reset Settings callback

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Complete Reset Settings button | Full runner; freshly extracts the full production button callback and invokes it with fake settings controls, in-memory SaveConfig, UI effect recorders and a queued defer stub | Restored interface/theme/style/animation/blur/update/bind-HUD/hidden-tab/accent/wallpaper defaults; updated control values and labels; made safe helper calls, scheduled frame clamp, saved and notified. Repeated reset retained defaults and did not touch a real file or game feature. | PASS (source-linked callback) |
| Harness diagnostic | First runs exposed missing fake dependencies for `uiVisible` and `MovementState.AccentState.refreshAccentMode`. Added those explicit test dependencies; no product assertion was relaxed and no product defect was confirmed. | Harness-only contract corrected | PASS after correction |
| Full regression | `Run-IsolatedTests.ps1` | 37/37 programs passed. | PASS |

Traceability is now 37 source-linked programs, 0 guarded-copy, 0 model-only. Real reset-button input/rendering and persisted-disk output remain unverified.

## Iteration AG - Light theme toggle callback

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Light/dark theme setting | Full runner; freshly extracts the production `lightThemeToggle` registration/callback with fake toggle, theme applier, memory save and notifications | Default false initialized correctly; switching to light then dark then light called the theme applier with matching values, persisted each resulting config state and emitted one notification per action. | PASS (source-linked callback) |
| Full regression | `Run-IsolatedTests.ps1` | 38/38 generated programs passed. | PASS |

Traceability is now 38 source-linked programs, 0 guarded-copy, 0 model-only. Actual theme repaint and click delivery still need an active Roblox session.

## Iteration AH - Auto-update interval control

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Update interval button | Full runner; freshly extracts the current option table, config-to-index initialization, update label helper and button callback; uses only a local fake environment | Starting at saved 120 seconds, cycling covered 300, 600, 900, 1800, 3600, disabled (0), 60, then wrapped to 120. Config and local runtime value matched at every step; each action saved, refreshed the label and notified. | PASS (source-linked settings logic; no executor environment access) |
| Full regression | `Run-IsolatedTests.ps1` | 39/39 generated programs passed. | PASS |

Traceability is now 39 source-linked programs, 0 guarded-copy, 0 model-only. The runtime update scheduler, real click delivery and file persistence remain unverified.

## Iteration AI - Menu-key Settings callback

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| Menu-key button and bind capture | Full isolated runner; freshly slices production `MenuKeyDisplay`, button text, and desktop Settings button callback. Uses fake capture queue, local Config/Listening state, memory SaveConfig recorder and Notify sink. | Saved key was displayed; click entered capture state; a second click did not start overlapping capture; successful key selection updated Config, label and save; timeout restored the label and notified without saving; failed capture start restored the label; clearing the key showed unassigned and persisted empty value. | PASS (source-linked callback; keyboard delivery/rendering unverified) |
| Full regression | `Run-IsolatedTests.ps1` with `luau.exe` | 40/40 generated programs passed; latest.txt updated by this run. | PASS |

Traceability is now 40 source-linked programs, 0 guarded-copy, 0 model-only. Real keyboard delivery, rendered Settings behavior and persisted disk output remain unverified.


## Iteration AJ - ESP health-bar distance scaling

| Component | Action and tool | Result | Status |
| --- | --- | --- | --- |
| ESP health-bar layout | Updated the source calculation in `SiriusLoader.lua`; added a runner-generated source-linked regression that extracts the exact production bounds calculation | Replaced the fixed 65px minimum with an inset scaled to 20% of projected box height (capped at 22px). The bar is now derived from the projected top/bottom bounds, so it should not extend below small/distant targets. Regression cases cover heights 6–260px, monotonic scaling, positive in-bounds height, near/far comparison, and preservation of the configured Y offset. | Change and test definition committed; runner execution pending |
| Verification limitation | Checked the added source and runner changes through GitHub contents; this environment does not have the project's PowerShell/Luau CLI tools | No claim is made that the new test passed. Existing `latest.txt` still represents the previous 40-test run and must be regenerated locally. Live Roblox rendering was not tested. | PENDING |

