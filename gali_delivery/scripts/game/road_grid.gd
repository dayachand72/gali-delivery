class_name RoadGrid
extends RefCounted
## Road and obstacle logic. Holds the tile map of one level and finds routes.
## Tile characters: '.' road, 'a' alley, 'W' cow (passable but slow),
## 'P' parked vehicle and 'C' construction (both blocked), letters/H = buildings.

const COW_COST := 2.0
const COW_SPEED_MULT := 0.5

var cols: int = 0
var rows: int = 0
var cells: Array = []           # Array of String, one per row

func setup(grid_rows: Array) -> void:
	cells = grid_rows
	rows = cells.size()
	cols = String(cells[0]).length() if rows > 0 else 0

func tile(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= cols or y >= rows:
		return "#"
	return String(cells[y]).substr(x, 1)

func is_passable(x: int, y: int) -> bool:
	var c := tile(x, y)
	return c == "." or c == "a" or c == "W"

func is_blocked_obstacle(x: int, y: int) -> bool:
	var c := tile(x, y)
	return c == "P" or c == "C"

func is_building(x: int, y: int) -> bool:
	return not (tile(x, y) in [".", "a", "W", "P", "C", "#"])

func speed_mult(x: int, y: int) -> float:
	return COW_SPEED_MULT if tile(x, y) == "W" else 1.0

func step_cost(x: int, y: int) -> float:
	return COW_COST if tile(x, y) == "W" else 1.0

## Cheapest path from -> to (inclusive) as Array[Vector2i], or [] if blocked.
## Neighbour order (up, right, down, left) and tie-breaking by insertion order
## match tools/build_levels.py so the validator and the game choose alike.
func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not is_passable(from.x, from.y) or not is_passable(to.x, to.y):
		return result
	var best: Dictionary = {from: 0.0}
	var prev: Dictionary = {}
	var open: Array = [[0.0, 0, from]]     # [cost, insertion counter, tile]
	var counter := 0
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	while not open.is_empty():
		var bi := 0
		for i in range(1, open.size()):          # smallest cost, then oldest
			if open[i][0] < open[bi][0] or (open[i][0] == open[bi][0] and open[i][1] < open[bi][1]):
				bi = i
		var entry = open[bi]
		open.remove_at(bi)
		var d: float = entry[0]
		var cur: Vector2i = entry[2]
		if cur == to:
			break
		if d > float(best.get(cur, 1e9)):
			continue
		for dir in dirs:
			var n: Vector2i = cur + dir
			if not is_passable(n.x, n.y):
				continue
			var nd := d + step_cost(n.x, n.y)
			if nd < float(best.get(n, 1e9)) - 1e-9:
				best[n] = nd
				prev[n] = cur
				counter += 1
				open.append([nd, counter, n])
	if not best.has(to):
		return result
	var c: Vector2i = to
	result.append(c)
	while c != from:
		c = prev[c]
		result.append(c)
	result.reverse()
	return result
