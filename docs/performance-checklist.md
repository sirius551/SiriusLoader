# Stage 2 — performance

## Search fixes
- Removes a duplicate section heading only when its own same-named control is present; separate controls remain searchable.
- Debounces input and cancels stale scheduled searches. Search text is not run through UI localization.
- Reuses a viewport-sized pool of result rows, indexes localized names, and yields when filtering exceeds a small CPU budget.

## UI performance
- Caches translation dictionaries/patterns per language and bounds the dynamic result cache.
- One shared FPS/ping/player-count sample for footer and dashboard. Hidden menus do not poll statistics; hidden Home page does not traverse the widget registry.
- Static wallpaper has no animation connection; animated wallpaper pauses when the menu is hidden and disconnects when disabled.
- Menu recovery checks no longer write a GUI attribute per frame.
- Unchanged pinned functions do not rebuild the pinned panel.
- Clock and coordinate text refresh at readability-oriented intervals instead of each rendered frame.

## Verification
Run `python tests/performance_regression.py` (Python 3 and Lua 5.4). The regression extracts functions from the source, using deterministic mocks: 1,000 search results, scroll reuse, duplicate section suppression, distinct controls, language changes, pending search cancellation, unmodified input, bounded translation cache, shared metric sampling, and wallpaper connection lifetime.

Engine-level frame-time and memory measurements remain pending. Use the Roblox Studio MicroProfiler and compare the same scene, settings and active modules before and after. Test continuous typing, scrolling, closing the menu, and wallpaper changes. This branch is based on stage 1 and incorporates the search optimization from PR #16, not its unrelated animation changes.
