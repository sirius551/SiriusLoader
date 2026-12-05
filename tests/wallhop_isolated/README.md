# Isolated WallHop checks

Run from the repository root with PowerShell:

    .\tests\wallhop_isolated\Run-WallhopTests.ps1

The runner extracts the current impulse, rotation, configuration, save/load, and slider blocks from SiriusLoader.lua on each run. It supplies fake vectors, CFrames, raycasts, heartbeat events, a test Humanoid/root part, and an in-memory config sink. It does not load the full loader or access a Roblox client.

results/latest.txt records the most recent run. Passing results confirm source-linked behavior in this isolated model; live Roblox physics, actual wall contact, and character rotation remain unverified here.
