# Isolated GUI checks

Run ./tests/gui_isolated/Run-IsolatedTests.ps1 from the repository root. The default runner uses the official Luau CLI at work/luau-tools/luau.exe; pass -LuauPath to select another local Luau CLI.

The suite runs 18 independent Luau programs. Seventeen generated tests execute fresh source blocks from the current SiriusLoader.lua: mobile sizing, toggle reset, navigation, theme refresh, config save/load, language setup and translation, profile path/index/snapshot/save/load, dropdown state/placement, HEX/RGB/alpha input, accent application, and bind parsing. One remaining program is explicitly marked as a model and is not treated as proof of production behavior.

The runner saves its output and source-block trace to results/latest.txt. Coverage and known limits for each test are in TRACEABILITY.md. These checks use test data and safe stubs only; they do not load SiriusLoader in Roblox or claim live-client verification.
