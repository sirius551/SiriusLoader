# Isolated GUI checks

Run `./tests/gui_isolated/Run-IsolatedTests.ps1` from the repository root. The default runner uses the official Luau CLI at `work/luau-tools/luau.exe`; pass `-LuauPath` to select another local Luau CLI.

The runner extracts the current `SelectTab`, `ApplyFullTheme`, and `SaveConfig` function bodies from `SiriusLoader.lua`. Their tests use only in-memory tables, temporary payload strings, and harmless callbacks. It also verifies that the checked-in localization, bind parser, and profile-path fixtures still contain the corresponding source excerpts, and stops if any have drifted.

The suite covers navigation and page visibility, light/dark theme refresh, RU/EN text localization, keybind parsing, single/multi dropdown state, HEX input parsing, mobile size calculations, settings normalization/reset, profile save/load using an in-memory filesystem, repeated saves, writer errors, callback failure isolation, and cleanup behavior. Each Luau test runs in a separate process. `results/latest.txt` is the saved output of the latest actual run; these results are isolated tests and do not claim live Roblox validation.
