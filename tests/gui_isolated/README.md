# Isolated GUI checks

Run ./tests/gui_isolated/Run-IsolatedTests.ps1 from the repository root. The default runner uses the official Luau CLI at work/luau-tools/luau.exe; pass -LuauPath to select another local Luau CLI.

The suite runs 18 independent Luau programs. Twelve generated tests execute fresh source blocks from the current SiriusLoader.lua: navigation, theme refresh, config save/load, profile snapshot/save/load, dropdown state/placement, RGB/alpha input, accent application, localization, and bind parsing. Two copied function excerpts in two fixtures are locked to their source by exact-body checks. The remaining model tests are not treated as proof of production behavior.

The runner saves its output and source-block trace to results/latest.txt. Coverage and known limits for each test are in TRACEABILITY.md. These checks use test data and safe stubs only; they do not load SiriusLoader in Roblox or claim live-client verification.
