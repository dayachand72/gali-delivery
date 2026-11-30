class_name MapView
extends Node2D
## Draws the neighbourhood (roads, alleys, houses, shops, tea stalls, temple,
## obstacles, depot) with plain 2D drawing calls. No image files are needed, so
## all art is original, tiny, and fast on low-end phones. The drawing is
## static, so Godot caches it and only re-draws when the level changes.

const ROOFS := [Color("ef476f"), Color("06d6a0"), Color("4cc9f0"), Color("ffd166"), Color("b794f4"), Color("ff9f68")]

var grid: RoadGrid
var tile_px: float = 60.0
var start_tile := Vector2i(4, 15)
var font: Font

func setup(g: RoadGrid, tile_size: float, start: Vector2i) -> void:
	grid = g
	tile_px = tile_size
	start_tile = start
	font = ThemeDB.fallback_font
	queue_redraw()

func _r(x: int, y: int, inset: float = 0.0) -> Rect2:
	return Rect2(x * tile_px + inset, y * tile_px + inset, tile_px - 2.0 * inset, tile_px - 2.0 * inset)

func _draw() -> void:
	if grid == null:
		return
	draw_rect(Rect2(0, 0, grid.cols * tile_px, grid.rows * tile_px), Color("f6e7c1"))   # ground
	for y in grid.rows:
		for x in grid.cols:
			var c := grid.tile(x, y)
			if c == "." or c == "W" or c == "P" or c == "C":
				_draw_road(x, y)
			elif c == "a":
				_draw_alley(x, y)
	for y in grid.rows:
		for x in grid.cols:
			var c := grid.tile(x, y)
			if grid.is_building(x, y):
				_draw_building(x, y, c)
	for y in grid.rows:
		for x in grid.cols:
			match grid.tile(x, y):
				"P": _draw_parked(x, y)
				"C": _draw_construction(x, y)
				"W": _draw_cow(x, y)
	_draw_depot()

func _draw_road(x: int, y: int) -> void:
	draw_rect(_r(x, y), Color("5c6270"))
	var cx := x * tile_px + tile_px * 0.5
	var cy := y * tile_px + tile_px * 0.5
	var h := grid.is_passable(x - 1, y) or grid.is_passable(x + 1, y)
	var v := grid.is_passable(x, y - 1) or grid.is_passable(x, y + 1)
	var dash := Color("f1faee")
	if h and not v:
		draw_rect(Rect2(cx - tile_px * 0.22, cy - 1.5, tile_px * 0.44, 3), dash)
	elif v and not h:
		draw_rect(Rect2(cx - 1.5, cy - tile_px * 0.22, 3, tile_px * 0.44), dash)
	# kerb line next to buildings helps the eye see where the road ends
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		if grid.is_building(x + d.x, y + d.y):
			var a := Vector2(x * tile_px, y * tile_px)
			var b := a
			if d == Vector2i(0, -1):
				b = a + Vector2(tile_px, 0)
			elif d == Vector2i(1, 0):
				a += Vector2(tile_px, 0); b = a + Vector2(0, tile_px)
			elif d == Vector2i(0, 1):
				a += Vector2(0, tile_px); b = a + Vector2(tile_px, 0)
			else:
				b = a + Vector2(0, tile_px)
			draw_line(a, b, Color("c9ced6"), 3.0)

func _draw_alley(x: int, y: int) -> void:
	draw_rect(_r(x, y), Color("d9b98a"))
	var inner := Color("e8cfa6")
	if grid.is_passable(x - 1, y) or grid.is_passable(x + 1, y):
		draw_rect(Rect2(x * tile_px, y * tile_px + tile_px * 0.2, tile_px, tile_px * 0.6), inner)
	else:
		draw_rect(Rect2(x * tile_px + tile_px * 0.2, y * tile_px, tile_px * 0.6, tile_px), inner)

func _draw_building(x: int, y: int, c: String) -> void:
	var r := _r(x, y, 2.0)
	var col: Color = ROOFS[(x * 7 + y * 3) % ROOFS.size()]
	match c:
		"T":      # tea (chai) stall: striped awning and a steaming cup
			draw_rect(r, Color("ffe8d6"))
			for i in 6:
				draw_rect(Rect2(r.position.x + i * r.size.x / 6.0, r.position.y, r.size.x / 6.0, r.size.y * 0.45), Color("e76f51") if i % 2 == 0 else Color("fff1e6"))
			draw_circle(r.position + r.size * Vector2(0.5, 0.72), tile_px * 0.15, Color("8d5524"))
			draw_arc(r.position + r.size * Vector2(0.5, 0.55), tile_px * 0.08, PI, TAU, 8, Color("adb5bd"), 2.0)
		"K":      # mandir: golden dome, red flag
			draw_rect(r, Color("fde2e4"))
			draw_circle(r.get_center(), tile_px * 0.32, Color("f9c74f"))
			draw_circle(r.get_center(), tile_px * 0.18, Color("f8961e"))
			draw_line(r.get_center(), r.get_center() + Vector2(0, -tile_px * 0.42), Color("6d6875"), 2.0)
			draw_colored_polygon(PackedVector2Array([r.get_center() + Vector2(0, -tile_px * 0.42), r.get_center() + Vector2(tile_px * 0.2, -tile_px * 0.35), r.get_center() + Vector2(0, -tile_px * 0.28)]), Color("d00000"))
		"S":      # kirana shop: green awning with hanging goods
			draw_rect(r, Color("e9f5db"))
			for i in 5:
				draw_rect(Rect2(r.position.x + i * r.size.x / 5.0, r.position.y, r.size.x / 5.0, r.size.y * 0.4), Color("2d6a4f") if i % 2 == 0 else Color("95d5b2"))
			for i in 3:
				draw_circle(r.position + Vector2(r.size.x * (0.25 + 0.25 * i), r.size.y * 0.7), tile_px * 0.09, ROOFS[i + 1])
		"F":      # pharmacy: white roof with green cross
			draw_rect(r, Color("f8f9fa"))
			var ct := r.get_center()
			draw_rect(Rect2(ct.x - tile_px * 0.07, ct.y - tile_px * 0.25, tile_px * 0.14, tile_px * 0.5), Color("2a9d8f"))
			draw_rect(Rect2(ct.x - tile_px * 0.25, ct.y - tile_px * 0.07, tile_px * 0.5, tile_px * 0.14), Color("2a9d8f"))
		_:        # ordinary house with a clear number plate
			draw_rect(r, col.darkened(0.15))
			draw_rect(_r(x, y, 7.0), col)
			draw_circle(Vector2(x * tile_px + tile_px * 0.8, y * tile_px + tile_px * 0.22), tile_px * 0.07, Color("e5e5e5"))   # water tank
			var plate := Rect2(x * tile_px + tile_px * 0.16, y * tile_px + tile_px * 0.3, tile_px * 0.68, tile_px * 0.4)
			draw_rect(plate, Color("fffcf2"))
			draw_rect(plate, Color("3d405b"), false, 1.5)
			var num := _house_number(x, y)
			if num > 0:
				draw_string(font, plate.position + Vector2(0, plate.size.y * 0.76), str(num), HORIZONTAL_ALIGNMENT_CENTER, plate.size.x, int(tile_px * 0.34), Color("1d1d1d"))

## Same row-major numbering as tools/build_levels.py (only 'H' buildings count).
func _house_number(tx: int, ty: int) -> int:
	var n := 0
	for y in grid.rows:
		for x in grid.cols:
			if grid.tile(x, y) == "H":
				n += 1
				if x == tx and y == ty:
					return n
	return 0

func _draw_parked(x: int, y: int) -> void:
	var r := _r(x, y, 8.0)
	draw_rect(r, Color("3a86ff"))
	draw_rect(Rect2(r.position.x + 4, r.position.y + 4, r.size.x - 8, r.size.y * 0.35), Color("caf0f8"))
	draw_rect(r, Color("1d3557"), false, 2.0)

func _draw_construction(x: int, y: int) -> void:
	var r := _r(x, y, 6.0)
	draw_rect(r, Color("ffffff"))
	for i in 5:
		draw_rect(Rect2(r.position.x + i * r.size.x / 5.0, r.position.y, r.size.x / 5.0, r.size.y * 0.5), Color("fb8500") if i % 2 == 0 else Color("ffffff"))
	var cone := r.get_center() + Vector2(0, r.size.y * 0.2)
	draw_colored_polygon(PackedVector2Array([cone + Vector2(0, -12), cone + Vector2(-9, 10), cone + Vector2(9, 10)]), Color("e85d04"))

func _draw_cow(x: int, y: int) -> void:
	var c := Vector2(x * tile_px + tile_px * 0.5, y * tile_px + tile_px * 0.5)
	draw_circle(c, tile_px * 0.3, Color("fefae0"))
	draw_circle(c + Vector2(-8, -5), tile_px * 0.1, Color("8d6e63"))
	draw_circle(c + Vector2(7, 6), tile_px * 0.09, Color("8d6e63"))
	draw_circle(c + Vector2(tile_px * 0.3, 0), tile_px * 0.13, Color("fefae0"))
	draw_line(c + Vector2(tile_px * 0.34, -8), c + Vector2(tile_px * 0.44, -14), Color("6d6875"), 2.0)
	draw_line(c + Vector2(tile_px * 0.34, 8), c + Vector2(tile_px * 0.44, 14), Color("6d6875"), 2.0)

func _draw_depot() -> void:
	var c := Vector2(start_tile.x * tile_px + tile_px * 0.5, start_tile.y * tile_px + tile_px * 0.5)
	draw_arc(c, tile_px * 0.42, 0.0, TAU, 24, Color("ffb703"), 4.0)
	draw_arc(c, tile_px * 0.30, 0.0, TAU, 24, Color("ffffff"), 2.0)
