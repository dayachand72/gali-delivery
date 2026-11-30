class_name RouteOverlay
extends Node2D
## Dynamic layer drawn above the map: order highlights, door markers, queue
## numbers and the planned route line. Redrawn only when the plan changes.

var tile_px: float = 60.0
var orders: OrderManager
var route_points: Array[Vector2] = []     # tile coordinates of the planned route
var pulse_order := -1                      # tutorial highlight
var font: Font
var _t := 0.0

const PARCEL_COLORS := {"box": Color("fb8500"), "sweets": Color("ff4d9d"), "medicine": Color("2ec4b6")}

func setup(order_manager: OrderManager, tile_size: float) -> void:
	orders = order_manager
	tile_px = tile_size
	font = ThemeDB.fallback_font
	queue_redraw()

func set_route(tiles: Array) -> void:
	route_points.clear()
	for t in tiles:
		route_points.append(Vector2(t))
	queue_redraw()

func _process(delta: float) -> void:
	if pulse_order >= 0:                   # only animate while the tutorial pulses
		_t += delta
		queue_redraw()

func _draw() -> void:
	if orders == null:
		return
	if route_points.size() > 1:
		var pts := PackedVector2Array()
		for p in route_points:
			pts.append((p + Vector2(0.5, 0.5)) * tile_px)
		draw_polyline(pts, Color(1, 1, 1, 0.9), 9.0, true)
		draw_polyline(pts, Color("3a86ff"), 5.0, true)
	for o in orders.orders:
		var id := int(o["id"])
		var cell: Vector2 = Vector2(int(o["cell"][0]), int(o["cell"][1]))
		var door: Vector2 = Vector2(int(o["door"][0]), int(o["door"][1]))
		var col: Color = PARCEL_COLORS.get(o["parcel"], Color.WHITE)
		var cc := (cell + Vector2(0.5, 0.5)) * tile_px
		var dc := (door + Vector2(0.5, 0.5)) * tile_px
		if orders.is_delivered(id):
			draw_circle(cc, tile_px * 0.22, Color("52b788"))
			draw_polyline(PackedVector2Array([cc + Vector2(-8, 0), cc + Vector2(-2, 7), cc + Vector2(9, -7)]), Color.WHITE, 4.0)
			continue
		var extra := (sin(_t * 8.0) * 3.0 + 3.0) if id == pulse_order else 0.0
		draw_arc(cc, tile_px * 0.5 + extra, 0.0, TAU, 28, col, 4.0)
		draw_circle(dc, tile_px * 0.16, col)                    # where the scooter will stop
		draw_arc(dc, tile_px * 0.16, 0.0, TAU, 16, Color.WHITE, 2.0)
		var qi := orders.queue_index(id)
		if qi >= 0:                                              # route-order badge
			var b := cc + Vector2(tile_px * 0.32, -tile_px * 0.32)
			draw_circle(b, tile_px * 0.2, Color("3a86ff"))
			draw_string(font, b + Vector2(-tile_px * 0.2, tile_px * 0.1), str(qi + 1), HORIZONTAL_ALIGNMENT_CENTER, tile_px * 0.4, int(tile_px * 0.3), Color.WHITE)
