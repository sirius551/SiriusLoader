# SiriusX

**SiriusX** is a client-side Roblox utility and customization hub. It combines a configurable interface, player and character tools, movement controls, visual effects, ESP overlays, session utilities, diagnostics, and profile management in one Luau script.

- [Русская версия документации](README_RU.md)
- Main source: [SiriusX.lua](SiriusX.lua)
- Repository: https://github.com/sirius551/SiriusLoader

> **Important:** Feature availability and behavior depend on the Roblox experience, the current character, and the executor environment. Some options only change what the local client displays; others attempt client/server interactions and may be blocked or handled differently by a particular game. Use the project only in experiences where you are allowed to use and test it. Follow Roblox rules and the rules of the experience. This project is provided without guarantees.

[Feature reference](docs/FUNCTIONS.md) · [Interface checklist](docs/interface-checklist.md)

The main source is `SiriusX.lua`. The compatibility loader keeps the name `SiriusLoader.lua`, and preferences still use `SiriusLoader_Config.json`.

## Contents

1. [Quick start](#quick-start)
2. [Overview](#overview)
3. [Interface controls](#interface-controls)
4. [Tabs and features](#tabs-and-features)
5. [Configuration and profiles](#configuration-and-profiles)
6. [Keybinds](#keybinds)
7. [Updates and source loading](#updates-and-source-loading)
8. [Executor compatibility](#executor-compatibility)
9. [Diagnostics and troubleshooting](#diagnostics-and-troubleshooting)
10. [Limitations](#limitations)

## Quick start

1. Join a Roblox experience where you are permitted to use client-side tools.
2. Open a compatible executor and run the loader from the official repository:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/sirius551/SiriusLoader/main/SiriusX.lua"))()
```

3. Wait for the interface to initialize. On desktop, use the configured menu key; on touch devices, use the floating **SL** button.
4. Open **Settings** to choose a theme, language, layout, and menu key. Use **Configs** to save supported settings as a named profile.

The loader requires an environment that can retrieve the source over HTTP and compile/execute Lua code. Individual features may require additional executor APIs; see [Executor compatibility](#executor-compatibility).

Use the raw source and updates from this repository only. Avoid modified copies and do not execute code you have not reviewed.

## Overview

SiriusX is organized into tabs. The Home tab provides a dashboard, while the remaining tabs group related tools. The interface supports desktop and touch layouts, a Dashboard or Classic layout, light and dark themes, accent colors, wallpaper, blur, scaling, menu animations, notifications, and configurable keybinds.

The script also includes lifecycle cleanup. When a new copy is launched, it attempts to unload the previous instance and remove leftover interface objects. Unload is intended to disconnect tracked connections, stop managed child scripts, restore temporary changes where cleanup handlers exist, and remove the hub interface.

## Interface controls

The interface library exposes these control types:

| Control | Meaning |
|---|---|
| Section / Subsection | Groups related controls under a heading. |
| Label | Displays help text, current status, or information. |
| Button | Runs a one-time action. |
| Toggle | Enables or disables a feature. |
| Slider | Changes a numeric setting. |
| Range Slider | Sets a minimum and maximum value, used for ESP distance ranges. |
| Dropdown | Selects one item from a list. |
| Multi-Dropdown | Selects multiple items, for example event categories in Diagnostics. |
| Color Picker | Selects a color and, where supported, transparency. |
| Segmented Control | Selects one option from a compact set of choices. |
| Input | Accepts text such as a player name, file path, asset ID, or command. |
| Code Box | Provides a multiline editor for Lua code in the Executor tab. |
| Progress Bar | Displays a value relative to a range. |
| Keybind | Assigns a keyboard key and activation mode to a feature. |

Many controls expose Get, Set, and similar methods internally so the interface can update their values programmatically. A setting control does not necessarily mean that the corresponding game action is supported in every experience.

## Tabs and features

[Browse all 20 tabs and core functions](docs/FUNCTIONS.md)

- [Home](docs/FUNCTIONS.md#home) keeps eight recent actions per session.
- [Guide](docs/FUNCTIONS.md#guide) explains search and tooltips.
- [Diagnostics](docs/FUNCTIONS.md#diagnostics) shows the journal, module status and report export.
- [Settings](docs/FUNCTIONS.md#settings) controls appearance and input. [Configs](docs/FUNCTIONS.md#configs) manages profiles.

## Configuration and profiles

The main settings file is named **SiriusLoader_Config.json**. It stores interface preferences and supported feature settings, including keybinds, theme, dimensions, language, wallpaper, and profile-related preferences.

Named profiles are managed separately by the Configs tab. The script includes migrations for older configuration formats. If the configuration file is missing or cannot be decoded, defaults are used where the script allows it.

Do not manually edit the configuration while SiriusX is running unless you understand the format. Invalid values may be replaced with defaults during startup validation.

## Keybinds

Keybinds can include modifier keys (Ctrl, Shift, Alt) and a main key. Supported activation modes are:

- **Press:** activate on key press.
- **Hold:** remain active while the key is held.
- **Toggle:** switch between enabled and disabled on each press.
- **Always:** keep the feature active without requiring repeated key presses, where supported by that control.

The Settings tab can display active binds in a small HUD. Esc or Backspace removes a captured bind in the bind editor. The menu toggle key is configured separately.

## Updates and source loading

The updater checks the repository's main branch for a newer commit and can offer to reload the latest script. The reload path fetches the source, checks that the response resembles usable Lua source, attempts compilation, saves a snapshot of supported toggle states, unloads the current instance, and starts the new version. If source fetching or compilation fails before unload, the current session is intended to remain active.

The loader can also reload from a local source file when a valid source path is configured. Local path discovery depends on executor debug/file APIs and is not guaranteed.

## Executor compatibility

SiriusX detects several executor capabilities conditionally. Depending on the feature, it may use:

- HTTP request functions for update checks and optional URL loading.
- File functions for configuration, profiles, local script files, and pending state restoration.
- A clipboard function for copy/paste actions.
- Drawing support for ESP overlays and diagnostics.
- A custom asset function for local image or audio assets.
- Lua compilation support for the Executor editor, custom URLs, and updater.

Not every executor provides every API. Unsupported features may be hidden, show an error, or simply be unavailable. Mobile layouts are supported by the interface, but this does not guarantee that every executor feature works on mobile.

## Diagnostics and troubleshooting

1. If the interface does not appear, wait for the Roblox client UI to finish loading and try again.
2. If an update fails, check the executor's HTTP and loadstring support, then use the Diagnostics tab to inspect the environment report.
3. If local profiles or wallpaper files do not load, verify that the executor supports the required file APIs and that the path is correct.
4. If ESP elements do not render, verify Drawing support and check the ESP distance range and selected style.
5. If a feature stops working after respawn, disable and re-enable it. Some features depend on the current character instance.
6. If the UI appears duplicated, use Unload before starting another instance. Startup also attempts to clean up a previous SiriusX instance.
7. If a game blocks or overrides an action, that is an experience limitation rather than proof that the UI control is broken.

## Limitations

- The code is not runtime-tested in every Roblox experience or executor.
- No single executor API set is guaranteed.
- Client-side changes are not necessarily replicated to other players.
- Server-authoritative movement, combat, physics, and remote validation may reject or overwrite local changes.
- ESP and suspicious-behavior checks can produce false positives or miss behavior.
- Third-party tools and user-supplied scripts are independent of SiriusX and must be reviewed separately.
- Use only where you have permission to test. Do not use debugging or remote tools to interfere with experiences or players.
