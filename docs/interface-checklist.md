# Stage 4 — Interface

- Display brand: SiriusX / SX. Main source: SiriusX.lua. SiriusLoader.lua remains the compatibility entry point; config keys and storage folder remain unchanged.
- Home: up to eight unique recent manual actions per session; clicking navigates rather than runs the action.
- Desktop tooltips: hover over supported control types. Guide covers search, settings and diagnostics.
- Desktop viewport resize fits the window and switches existing two-column pages to one column below 760 logical pixels. A session initially opened in single-column mode stays single-column; restart to initialize the wide layout.
- Possible overlap indicator: the two listed color presets. Warnings do not disable settings.
- Technical error notifications are simplified while full details stay in Diagnostics.

## Manual checks in an authorized Roblox Studio test place

1. Open Home, interact with ordinary UI settings, verify the recent list updates, then click one entry and confirm the setting is not executed.
2. Hover ordinary controls, scroll away, switch tabs, and hide the menu; verify the tooltip disappears.
3. Resize from wide to narrow and back. Verify saved size preferences remain unchanged.
4. Check the Guide, language selection and Unload.
5. Verify UI notifications and Diagnostics retain useful error information.

Automated regression tests cover the isolated UI state and prior regression suites, not Roblox rendering.
