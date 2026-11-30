class_name LevelManager
extends RefCounted
## Level manager: loads and validates level JSON from res://data/levels/.
## To add a level: see docs/ADDING_CONTENT.md (generate it with tools/build_levels.py).

const LEVEL_COUNT := 20
const PATH := "res://data/levels/level_%02d.json"

## Returns the level dictionary, or {} when missing or malformed.
static func load_level(n: int) -> Dictionary:
	var path := PATH % n
	if not FileAccess.file_exists(path):
		push_error("Level file missing: " + path)
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_error("Level JSON invalid: " + path)
		return {}
	var err := validate(parsed)
	if err != "":
		push_error("Level %d invalid: %s" % [n, err])
		return {}
	return parsed

## Cheap structural check that also guarantees every order can be reached.
static func validate(d: Dictionary) -> String:
	for key in ["grid", "start", "orders", "par_time", "cols", "rows"]:
		if not d.has(key):
			return "missing key " + key
	var grid := RoadGrid.new()
	grid.setup(d["grid"])
	if grid.cols != int(d["cols"]) or grid.rows != int(d["rows"]):
		return "grid size mismatch"
	var start := Vector2i(int(d["start"][0]), int(d["start"][1]))
	if not grid.is_passable(start.x, start.y):
		return "start is not on a road"
	if (d["orders"] as Array).is_empty():
		return "no orders"
	for o in d["orders"]:
		var door := Vector2i(int(o["door"][0]), int(o["door"][1]))
		if grid.find_path(start, door).is_empty():
			return "order %d unreachable" % int(o["id"])
	return ""

static func make_grid(d: Dictionary) -> RoadGrid:
	var g := RoadGrid.new()
	g.setup(d["grid"])
	return g
