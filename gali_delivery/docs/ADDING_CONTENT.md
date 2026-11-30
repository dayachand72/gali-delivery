# Changing levels and adding content

## Edit or add a level
1. Open `tools/build_levels.py` and find the `LEVELS` list.
2. A level is `spec(n, "English name", "हिन्दी नाम", orders, obstacles, traffic, rain, hint)`.
   - order: `(house_x, house_y, parcel, urgency)`; parcel `box|sweets|medicine`;
     urgency `tight|normal|loose` (deadline slack 5 / 12 / 30 s after the best route).
     The target must be a numbered house (type `H`). House numbers are row-major over `H` cells.
   - obstacle: `(x, y, "P"|"C"|"W")` on a road/alley tile (parked, construction, cow).
   - traffic: `dict(axis="h"|"v", line=row_or_col, a=from, b=to, phase=offset_tiles)`.
3. Run `python3 tools/build_levels.py`. It rewrites `data/levels/level_NN.json` and prints
   how many delivery orders are feasible. It exits with an error if a level is unsolvable.
4. To raise the level count change `LEVEL_COUNT` in `scripts/game/level_manager.gd`.
5. New tutorial hint: add `tut_<hint>` to `i18n/strings.json` (en + hi) and use `hint="<hint>"`.

## Change the map
Edit `ROAD_ROWS`, `ROAD_COLS`, `ALLEYS`, `LANDMARKS` in the builder (grid size `W`,`H`). Keep
`GameScreen.MAP_W/MAP_H` (= size × 60) in sync.

## Strings / languages
`i18n/strings.json`: `{"key": {"en": "...", "hi": "..."}}`. Use `Loc.t("key")` in code.

## Economy and difficulty numbers
`scripts/game/scoring.gd` (coins, star bonus, upgrade prices, speeds) and the constants at the top of
`tools/build_levels.py` (must match the game: speed, rain, cow, bump stall).
