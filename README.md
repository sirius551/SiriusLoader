# SiriusLoader

**SiriusLoader** is a client-side Roblox utility and customization hub. It combines a configurable interface, player and character tools, movement controls, visual effects, ESP overlays, session utilities, diagnostics, and profile management in one LuaU script.

- [Русская версия документации](README_RU.md)
- Main source: [SiriusLoader.lua](SiriusLoader.lua)
- Repository: https://github.com/sirius551/SiriusLoader

> **Important:** Feature availability and behavior depend on the Roblox experience, the current character, and the executor environment. Some options only change what the local client displays; others attempt client/server interactions and may be blocked or handled differently by a particular game. Use the project only in experiences where you are allowed to use and test it. Follow Roblox rules and the rules of the experience. This project is provided without guarantees.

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
loadstring(game:HttpGet("https://raw.githubusercontent.com/sirius551/SiriusLoader/main/SiriusLoader.lua"))()
```

3. Wait for the interface to initialize. On desktop, use the configured menu key; on touch devices, use the floating **SL** button.
4. Open **Settings** to choose a theme, language, layout, and menu key. Use **Configs** to save supported settings as a named profile.

The loader requires an environment that can retrieve the source over HTTP and compile/execute Lua code. Individual features may require additional executor APIs; see [Executor compatibility](#executor-compatibility).

Use the raw source and updates from this repository only. Avoid modified copies and do not execute code you have not reviewed.

## Overview

SiriusLoader is organized into tabs. The Home tab provides a dashboard, while the remaining tabs group related tools. The interface supports desktop and touch layouts, a Dashboard or Classic layout, light and dark themes, accent colors, wallpaper, blur, scaling, menu animations, notifications, and configurable keybinds.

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

### Home

The dashboard is the main overview screen. It provides a central place to see the hub and access its main areas. The sidebar contains the feature tabs; on supported layouts, sections and categories can be reorganized or collapsed.

### Fling

Groups the built-in fling-related tools:

- **Touch Fling:** the built-in touch-triggered fling tool.
- **Fling All:** attempts the corresponding action against players in the current session.
- **Loop Fling All:** repeats the Fling All action while enabled.
- **FlingTrap:** a protection toggle intended to detect and mitigate incoming fling-like movement affecting the local character. It tracks contacts and movement, applies protective handling, and cleans up its connections when disabled or when the hub unloads.

These actions are highly experience-dependent and may not work as expected in games with server-side movement validation.

### Combat

Combat contains target-selection and combat-assistance controls:

- **Aimbot:** aims toward a selected target while the configured activation key or mouse input is held. Settings include field-of-view radius, smoothing, movement prediction, team filtering, and a visibility check.
- **Triggerbot:** triggers an equipped tool when a target is detected under the crosshair. Options select the detection method and configure delay, interval, and hitbox threshold.
- **Spinbot:** rotates the local character.
- **Kill Aura:** repeatedly activates an equipped tool against nearby targets. Its radius, attack delay, facing behavior, and team filtering can be configured.
- **Reach:** changes the local weapon/tool reach behavior where the experience and executor permit it.
- **Anti-Knockback:** attempts to reduce or prevent knockback affecting the local character.
- **Target HUD:** displays information about a nearby target.
- **Auto Clicker:** repeatedly activates a tool or click input at a configured rate.
- **Positioning actions:** includes jumping behind a nearby player and moving above a nearby player.
- **Damage indicator:** displays damage values above player characters when the game exposes the required information.

These are game-dependent assistance or modification features, not guarantees of a successful hit or server-side effect.

### Target

Target is a dedicated player-selection and tracking panel:

- **Player browser and search:** select a player from the current server or search by part of a username/display name.
- **Player information:** refresh the list and display information about the selected target.
- **Mark / clear target:** highlight the selected player or clear the current selection.
- **Orbit:** move around the selected target using configurable radius and speed.
- **Hover above:** maintain a configured height over the target.
- **Behind / front positioning:** attempt to keep the local character behind or in front of the target at a chosen distance.
- **Teleport to target:** attempts to move the local character to the selected player.
- **Face Lock:** turns the local character toward the selected target.
- **Distance Keeper:** attempts to maintain a chosen distance from the target.
- **Camera Lock:** points the camera at the selected target.
- **Mirror:** attempts to stay opposite the target at a configured distance.
- **Highlight:** applies a local visual highlight to the selected target.
- **Freeze / Unfreeze:** attempts to apply or release a movement constraint on the selected target; actual authority depends on the game.
- **Fling target:** invokes the target fling action.
- **Copy username:** copies the selected player's username when clipboard support is available.
- **Live Info:** refreshes selected-player information periodically.

### Rage

Rage contains more aggressive movement and targeting options:

- **Bunnyhop:** automates jumping; optional progressive speed, fixed speed, jump timing, air control, and auto-jump settings are available.
- **Anti-Aim:** changes the local character's facing behavior using selectable modes, spin speed, and jitter angle.
- **Fake Lag:** introduces locally configured pauses in movement/network-related behavior; results vary by executor and experience.
- **Rage Aimbot:** a target-selection mode without the standard FOV limitation. It can select a target body part, optionally fire automatically, check visibility, and ignore teammates.
- **Hitbox Expander:** changes target hitbox dimensions where the experience allows the client-side change. Options control size, team filtering, and whether additional R6/R15 parts or accessories are included.
- **Hitbox Visualizer:** displays the configured hitbox area using available 2D/3D box styles and optional fill.
- **Velocity Abuse:** applies a configured impulse-like movement action to the local character; direction and force are configurable.
- **Orbit:** moves around the nearest eligible player with adjustable radius and speed.
- **Camlock:** smoothly aims the camera toward the nearest eligible player.
- **Underground teleport:** provides a one-step downward movement and an optional continuous mode.
- **Auto Parry / Auto Block:** sends the selected block key after the configured damage event is detected.
- **Predicted Shot:** combines a configurable delay with target movement prediction.

### Movement

Movement groups local character movement and navigation controls:

- **Custom WalkSpeed and JumpPower:** set custom character movement values.
- **Sprint:** hold a configurable key to sprint; sprint speed and keybind can be changed.
- **Climb speed:** changes ladder/climbing speed where supported.
- **Infinite Jump:** allows repeated jump input while active.
- **Noclip:** attempts to disable local character collision.
- **Air Walk:** creates a local walking surface/behavior while active.
- **Fly:** standard directional flight using movement keys and vertical controls.
- **Glide, Jetpack, Velocity Fly, and CFrame Fly:** alternative movement modes with separate speed controls.
- **Gravity:** changes the local gravity setting and provides a reset action.
- **Click TP:** attempts to move to the point selected with the configured mouse/key combination.
- **Sit / Stand and Reset Character:** quick character actions.
- **Follow Player:** follows a named player at a chosen distance; includes a direct teleport action.
- **Speed Hack:** applies a configurable movement multiplier.
- **Swim Fly:** provides movement controls while swimming or in supported airborne states.
- **Long Jump:** adjusts jump movement using a configurable multiplier.
- **Auto Run and Circle Movement:** automated forward or circular movement with radius and speed settings.
- **Moon Walk:** reverses movement direction.
- **Markers:** save a named position, teleport back to it, and review saved markers.
- **Warp Loop:** repeats movement between configured coordinates/positions at a chosen interval.
- **WallHop:** built-in wall-jump style movement.
- **Anti-Teleport:** monitors sudden position changes during supported flight modes and applies configured thresholds.

Movement options may be overridden by the experience's own scripts or server validation.

### Visuals

Visuals changes local lighting, camera appearance, and cosmetic effects:

- **Celestial and Soft Shader presets:** apply bundled local visual presets.
- **Fullbright:** increases local scene brightness.
- **Time of day:** sets the local clock time, offers Day/Night shortcuts, and can lock the selected time.
- **Rain options:** adjust the local rain atmosphere and optionally suppress rain indoors.
- **Custom Crosshair:** displays an adjustable crosshair with line-length and center-gap settings.
- **Character effects:** Local Aura, Orbit Ring, Jump Circle, Landing Ripple, Footstep Rings, Speed Trail, Jump Trail, Character Glow, and Outline Only.
- **Screen/camera effects:** Vignette Overlay, Cool Screen Tint, Extra Bloom, Soft Blur, and Camera Focus.
- **World atmosphere effects:** Ambient Particles, Star Particles, Snow Atmosphere, Extra Fog, and Extra Sun Rays.
- **HUD finishing effects:** Neon World Tint, Center Dot, and Pulse Crosshair.
- **Additional filters:** pink, teal, and purple tints; subtle blur; cinematic bloom; extra sun rays; saturation and contrast adjustments; warm/cool color temperature; depth of field; light glow; soft monochrome; and dusk filter.
- **Clear Extra Visual Effects:** removes the additional visual filters managed by this section.

These are primarily local presentation changes. Other players do not necessarily see them.

### ESP

ESP draws information about other players on the local screen:

- **Distance range:** enable unlimited distance or set a minimum/maximum range.
- **Player Tracers:** draws lines toward players. The origin can be selected.
- **Player Boxes:** draws player bounds using Corners, Box2D, or Box3D styles.
- **Skeleton and Head Outline:** draws a rig-based skeleton and a head outline.
- **Names, Health Bars, HP Text, and Distance:** toggle player labels and status overlays.
- **Team Colors:** uses team-based colors where teams are available.
- **Chams:** adds a player highlight with selectable style and separate Fill, Outline, Glow, through-wall, and glow-intensity settings.
- **Bacon Preview:** provides a local preview of ESP geometry, including rotation controls.
- **ESP layout and colors:** reset element positions, choose an ESP element, set an exact color, or enter a HEX color. Separate sliders control tracer, box, health-bar, head-outline, name, distance, HP text, and Chams appearance.
- **Suspicious Behavior Detector:** uses configurable thresholds to flag patterns such as unusual speed, jump velocity/JumpPower, extended hovering, large position changes, and fling-like movement.
- **Manual player marks:** manually mark or unmark a player.
- **Detector exemptions:** add players to or remove players from the ignore list; clear the list when needed.
- **Suspicious-player actions:** mark a player as suspicious or clear manual marks and automatic detections.

The detector is heuristic. Lag, game mechanics, vehicles, scripted movement, and unusual character physics can produce false positives. A detection is not proof that someone is cheating.

### Fun

Fun contains sound, skybox, and avatar-cosmetic tools:

- **Kill Sound:** plays the selected sound when another player in the current server dies. Choose from the built-in sound list or enter a custom Roblox audio asset ID. A test button plays the selected sound immediately.
- **Death Sound:** plays the selected sound when the local character dies. It has its own built-in list, custom audio asset ID, and test button. While enabled, the feature also suppresses supported default death sounds on the local character; the original sound volumes are restored when the feature is disabled or the hub unloads.
- **Sky changer:** cycle through the **Pink Sky, Sunset, Minecraft, Old Roblox, Space, and Bloxburg** presets, or enter a custom sky asset ID. Apply the selected sky and use the reset action to restore the sky objects captured when the module initialized.
- **Kurkupa Skin:** fetches the avatar description for [Roblox user 2805651611](https://www.roblox.com/users/2805651611/profile/) and attempts to apply it to the local character.
- **Restore original skin:** reapplies the local character's saved appearance description when the original character instance is still available.

The avatar feature changes the local character appearance; it does not change the Roblox account avatar. Avatar retrieval and appearance application can fail or be overridden by the experience. The selected audio asset must be available to the client and permitted by Roblox for playback.

### Misc

Misc contains session information and small utilities:

- Copy PlaceId, game URL, JobId, player count, date/time, server information, and player list.
- **Block Game Pass Prompts:** suppresses supported purchase prompts on the local client.
- **Anti-AFK:** periodically generates activity to reduce idle disconnection where the game allows it.
- **Local HP controls:** set a local health value using a slider and apply it, including a one-HP preset. This may be overwritten by the game.
- **Clock and Coordinates overlays:** display local time and character coordinates.
- **Watermark / System Monitor:** displays performance information such as FPS, ping, and process memory.
- **Player join notifications:** notify when a player joins.
- **Client diagnostics:** show/copy FPS, server time, game name, creator ID, device mode, available memory, Place version, MaxPlayers, and Workspace object count.
- **Quick actions:** toggle the menu, reset camera FOV, reset local lighting effects, toggle local shadows, configure leave notifications, show player count, copy server/place name, show local time, and clear temporary overlays.

### Player

Player focuses on the local character and camera:

- **Profile actions:** copy username/display name, UserId, and profile URL; inspect character properties; reset or respawn the local character.
- **Character display:** hide the local nameplate, accessories, shadow, particles, trails, or apply local invisibility/highlight effects.
- **Camera follow and visual reset:** lock the camera to the local character, restore the camera, and clear local character appearance changes.
- **Local appearance:** change body color, randomize it, animate rainbow colors, adjust character/head size, and reduce the local hitbox.
- **Animations:** change animation speed, freeze/resume animations, and inspect playing animations.
- **Camera controls:** change zoom distance, camera offset X/Y, and third-person shoulder offset.
- **Stats:** track distance traveled, session time, local deaths, and player deaths; view or reset counters.
- **Quick character actions:** auto-reset when stuck or below a configured HP threshold, auto-stand, apply a directional impulse, and teleport to spawn or map center.
- **Other players:** show player information/distance and receive death notifications.
- **FE Emotes:** play supported emotes/animations that the experience replicates, stop an emote, or loop it.
- **Custom animation:** enter an animation asset ID or an emote name and set animation speed.

The labels marked local are intended to affect only the user's client. Server-replicated emotes depend on the experience and animation permissions.

### Utility

Utility provides general tools and server navigation:

- **External tools:** optional Infinite Yield and Dex++ Explorer entries. These are separate third-party tools, not SiriusLoader-native modules.
- **Sirius Command Console:** a small built-in command interface. The source lists commands such as help, speed, jump, gravity, fov, tp, pos, sit, stand, and reset. It is a limited command set, not a full command framework.
- **Sirius Explorer:** a read-only explorer for browsing and searching the object hierarchy.
- **Shortcuts:** open Movement, Player, Extras/music, and Anti-AFK tools.
- **Custom URL script:** optionally fetch and run a user-supplied raw script URL. Only use code from sources you trust.
- **Server actions:** copy JobId, rejoin, and server hop.
- **Server Browser:** browse available servers; favorite/recent server records can be selected, joined, copied, or cleared.
- **Freecam and Spectate:** move the camera independently or watch a named player.
- **Zoom Unlock:** removes the local camera zoom cap where supported.
- **Anti-Void:** attempts to recover the local character after falling below the map.
- **FPS Boost:** applies a selected local graphics profile and provides a restore action.

### World

World groups environment and world-level tools:

- **Character/world interaction:** Anti-Ragdoll, local character hiding, player collision changes, and first-person camera mode.
- **Teleportation:** select a movement method, configure Tween/Lerp speed, save/return to a position, teleport to the nearest or a random player, and teleport to entered coordinates.
- **World display:** local Click Delete with an undo action, X-Ray transparency, fog removal, and a day/night cycle.
- **Connection:** optional automatic rejoin after a kick or disconnect.
- **Server information:** PlaceId, JobId, initial player count, and related session data.
- **Remote diagnostics:** Remote Spy logs RemoteEvent activity; the search panel lists remotes and includes a FireServer test action. These are advanced debugging controls and should only be used in experiences you own or are explicitly allowed to test. Do not assume that a client-side call is authorized or will be accepted by the server.
- **Time controls:** Day/Night actions with local and, where supported, replicated behavior.
- **World cosmetics:** character trail/aura/particle effects, sky lightning, cycling world colors, random world colors, color restoration, and material selection/application/restoration.

World behavior is particularly experience-dependent. A button label mentioning server behavior does not guarantee that the server accepts or replicates the change.

### Client

Client contains a collection of local client experiments and convenience tools:

- **Camera:** freeze camera, cinematic zoom toward the nearest player, camera shake with intensity, camera roll with speed, save/restore FOV, and fisheye FOV.
- **Character controls:** freeze character, sit/stand, jump, AFK pose, turn toward the mouse, disable automatic character rotation, invert WASD controls, and show a speedometer.
- **Physics:** zero gravity, super gravity, freeze world physics, animation speed, and anti-freeze activity.
- **Local object action:** remove local objects by name.
- **Interface:** hide all CoreGui, chat, leaderboard, or character HP/name UI.
- **Screen filters:** drunk effect, color inversion, monochrome, high contrast, night vision, and chromatic aberration.
- **Timer tools:** on-screen stopwatch with start/stop/reset, configurable countdown, and countdown display.
- **Chat tools:** timed auto-chat and a one-time wave message. Use responsibly and respect the experience's chat rules.
- **Diagnostics:** ping graph, player list/description, player search, camera tracking of the searched player, and local object renaming.
- **FPS Optimizer:** configurable graphics filter, low-quality rendering option, and restoration of changed graphics settings.
- **Client automation:** jump on collision, auto-pickup tools, drop all tools, equip first tool, local tool cloning, tool highlighting, HP history tracker, local death notifications, player join/leave notifications, and a player minimap.

### Executor

Executor is a built-in Lua code editor:

- Paste or write Lua code in the Code Box.
- Run the entered code.
- Clear the editor.
- Paste from or copy to the clipboard where supported.
- Save, load, and list script files through the executor's file functions.

Code entered here runs with the permissions of the executor. Review code before running it; unknown scripts can access executor capabilities or modify the client.

### Diagnostics

Diagnostics displays the loader's status and event log:

- Current status and log summary.
- Log fill level.
- Filter the event log by one or more event types.
- Copy or clear the log.
- Re-run environment diagnostics.
- Copy an environment report.

Diagnostics can help distinguish a loader initialization issue from a missing executor capability. It does not replace testing in the target experience.

### Settings

Settings controls the loader itself:

- Check for GitHub updates and configure the automatic check interval.
- Switch light/dark theme and choose an accent preset or custom RGB/HEX color.
- Configure accent behavior, gradient colors, and color-change speed.
- Open the color palette or randomize the interface color.
- Select Dashboard or Classic interface style.
- Choose an animation profile (Smooth, Snappy, Minimal) and a menu entrance/exit animation.
- Enable menu background blur and set its strength.
- Configure window transparency, scale, width, and height.
- Enable/disable notifications.
- Set a wallpaper using an asset ID or local image file. Animated wallpaper uses a sprite sheet with configurable frame count, columns, FPS, and transparency.
- Change the menu key on desktop; touch devices use a floating menu button.
- Configure keybind activation modes and the on-screen active-bind HUD.
- Set the local source-file path and reload from that file, or reload the latest version from GitHub.
- Reset settings, unload the hub, switch UI language, show/hide sidebar tabs, and replay the tutorial.
- Display project/about information.

### Extras

Extras contains quick actions and local presentation tools:

- Copy username, display name, UserId, PlaceId, JobId, game URL, character position, XYZ coordinates, server details, and player count.
- Reset the camera, restore default FOV, refresh the player list, and restore standard lighting.
- **Local visual effects:** soft blur, color filter, Bloom, and Sun Rays, with a button to remove SiriusLoader-managed effects.
- **Screenshot Mode:** hides the interface for a clean screenshot.
- **Background Music:** play/pause local music and cycle through the built-in track list; a custom audio asset ID can also be entered where supported.
- **Relaxed Scene:** applies a local night/atmosphere look and the associated lo-fi music. The scene is local to the user's client.

### Configs

Configs manages named settings profiles:

- Save the current supported settings under a profile name.
- Load, delete, and rename profiles.
- Refresh the profile list.
- Copy the current configuration to the clipboard or import configuration JSON from the clipboard.
- Turn off all registered toggles; sliders and other settings are retained.
- **Game Profiles:** optionally load a profile automatically for a game and bind the active profile to the current experience.

Profiles store supported SiriusLoader configuration/state. They do not guarantee that every temporary game-side effect can be restored after a respawn or server transition.

## Configuration and profiles

The main settings file is named **SiriusLoader_Config.json**. It stores interface preferences and supported feature settings, including keybinds, theme, dimensions, language, wallpaper, and profile-related preferences.

Named profiles are managed separately by the Configs tab. The script includes migrations for older configuration formats. If the configuration file is missing or cannot be decoded, defaults are used where the script allows it.

Do not manually edit the configuration while SiriusLoader is running unless you understand the format. Invalid values may be replaced with defaults during startup validation.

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

SiriusLoader detects several executor capabilities conditionally. Depending on the feature, it may use:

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
6. If the UI appears duplicated, use Unload before starting another instance. Startup also attempts to clean up a previous SiriusLoader instance.
7. If a game blocks or overrides an action, that is an experience limitation rather than proof that the UI control is broken.

## Limitations

- The code is not runtime-tested in every Roblox experience or executor.
- No single executor API set is guaranteed.
- Client-side changes are not necessarily replicated to other players.
- Server-authoritative movement, combat, physics, and remote validation may reject or overwrite local changes.
- ESP and suspicious-behavior checks can produce false positives or miss behavior.
- Third-party tools and user-supplied scripts are independent of SiriusLoader and must be reviewed separately.
- Use only where you have permission to test. Do not use debugging or remote tools to interfere with experiences or players.
