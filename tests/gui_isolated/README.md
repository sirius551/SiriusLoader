# Isolated GUI checks

Run ./tests/gui_isolated/Run-IsolatedTests.ps1 from the repository root. The default runner uses the official Luau CLI at work/luau-tools/luau.exe; pass -LuauPath to select another local Luau CLI.

The suite runs 23 independent Luau programs. All 23 generated tests execute fresh source blocks from the current SiriusLoader.lua: mobile sizing, toggle reset, global search, notifications, menu visibility/blur/key guard, cleanup/disconnect, navigation, theme refresh, config save/load, language setup and translation, profile path/index/snapshot/save/load, dropdown state/placement, HEX/RGB/alpha input, and accent application/bind parsing.

The runner saves its output and source-block trace to results/latest.txt. Coverage and known limits for each test are in TRACEABILITY.md. These checks use test data and safe stubs only; they do not load SiriusLoader in Roblox or claim live-client verification.
