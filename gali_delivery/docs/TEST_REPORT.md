# Test report – Gali Delivery MVP

Date: 2026-11-29. Environment: Linux sandbox with Python 3.13. **No Godot, no Android SDK, no
network, no device.** Therefore the game itself was never run. Nothing below claims otherwise.

## Tests actually run
| # | What | How | Result |
|---|------|-----|--------|
| 1 | All 20 levels are solvable | `python3 tools/build_levels.py` – Python reference simulator tries every delivery order (up to 720 permutations) on each level at base speed (no upgrades) | **Pass**: every level has ≥1 order that meets all deadlines and a collision-free run exists for the 3-star target. Output: `docs/level_validation_output.txt` |
| 2 | Every order door reachable from the depot; obstacles/traffic placed on valid tiles | same script (errors fail the build) | **Pass** after fixing 9 data errors found on the first run (unreachable doors, traffic crossing obstacles, targets that were landmarks) and 4 levels where traffic made 3 stars luck-only |
| 3 | JSON level files exist and have the expected fields | script writes them; 20 files present | **Pass** |
| 4 | Static project checks | `python3 tools/check_project.py`: tab indentation, bracket balance, every `Loc.t("key")` exists in both languages, referenced `res://` files exist, every `X.new()` class exists | **Pass** (23 GDScript files). This is NOT a GDScript compiler. |
| 5 | Economy arithmetic | max coins from first 3-star clear of all levels = 2475; all upgrades cost 920 | Computed, plausible balance (upgrades reachable by mid-game) |

## Written but NOT run
- `tests/run_tests.gd` (scoring, level loading, order queue, scooter delivery on level 1).
  Run: `godot --headless --path . -s res://tests/run_tests.gd`

## Not tested at all (needs Godot / a phone)
Compilation of the GDScript (typos or API mismatches are possible), real gameplay on all 20
levels, route validation in-game, delivery animations, collision feel, touch input, screen
aspect ratios, Android back button, pause/resume and app-background save, save/load on device,
sound playback, Hindi text rendering, low-end performance, APK export.
The Python simulator mirrors the game rules but is a separate implementation: a pass there
shows the level DATA is solvable, not that the GDScript behaves identically.

## Manual QA checklist (do this first on your machine)
1. Open in Godot 4.3+, check the Output/Debugger panel for script errors → fix any.
2. Run `tests/run_tests.gd` headless; expect `0 failed`.
3. Play levels 1, 5, 8, 11, 15, 20 start to finish; confirm stars/coins on the result panel.
4. Tap an order card and its house on the map: both toggle the route; a number badge appears.
5. Press back during play (pause opens), in pause (resume), on menu (needs 2 presses to exit).
6. Start a level, deliver one parcel, press the Android Home button, reopen: pause panel shows.
   Force-close the app, reopen: **Continue** appears and restores the level.
7. Switch language English ⇄ Hindi in Settings; check Hindi glyphs show (else add the font).
8. Resize the window / try 16:9, 19.5:9, 4:3: map and panels must stay on screen.
9. Rain levels (15–20): check frame rate on a low-end phone (Profiler / `adb shell dumpsys gfxinfo`).
