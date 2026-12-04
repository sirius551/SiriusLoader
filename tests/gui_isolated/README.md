# Isolated GUI checks

Run ./tests/gui_isolated/Run-IsolatedTests.ps1 from the repository root. The default runner uses the official Luau CLI at work/luau-tools/luau.exe; pass -LuauPath to select another local Luau CLI.

The suite runs 16 independent Luau programs. Seven generated tests execute fresh source blocks from the current SiriusLoader.lua: navigation, theme refresh, configuration save, startup config loading, and dropdown state/callback handling, popup placement, and RGB text input. Copied function excerpts (eight bodies across five fixtures) are locked to their source by exact-body checks. The rest are explicit models and are not treated as proof of production behavior.

The runner saves its output and source-block trace to results/latest.txt. Coverage and known limits for each test are in TRACEABILITY.md. These checks use test data and safe stubs only; they do not load SiriusLoader in Roblox or claim live-client verification.
