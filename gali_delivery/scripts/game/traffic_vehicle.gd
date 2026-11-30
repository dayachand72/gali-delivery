class_name TrafficVehicle
extends Node2D
## Moving traffic: an auto-rickshaw that drives back and forth along a straight
## stretch of road. Its position is a pure function of level time, so the game
## is deterministic, a saved/resumed level behaves identically, and the level
## validator (tools/build_levels.py) can predict every collision.

const SPEED := 1.5            # tiles per second
const HIT_RADIUS := 0.6       # tiles

var path: Array[Vector2] = []
var phase: float = 0.0
var tile_px: float = 60.0

func setup(points: Array, phase_tiles: float, tile_size: float) -> void:
	path.clear()
	for p in points:
		path.append(Vector2(float(p[0]), float(p[1])))
	phase = phase_tiles
	tile_px = tile_size

## Position in tile units at level time t (ping-pong along the path).
func pos_at(t: float) -> Vector2:
	var last := path.size() - 1
	if last <= 0:
		return path[0]
	var s := fposmod(SPEED * t + phase, 2.0 * last)
	var i := s if s <= last else 2.0 * last - s
	var a := int(floor(i))
	var b := mini(a + 1, last)
	return path[a].lerp(path[b], i - a)

func place(t: float) -> void:
	var p := pos_at(t)
	var ahead := pos_at(t + 0.05)
	position = (p + Vector2(0.5, 0.5)) * tile_px
	if ahead.distance_to(p) > 0.0001:
		rotation = (ahead - p).angle()

func _draw() -> void:
	var s := tile_px / 60.0
	# body (green & yellow auto-rickshaw seen from above, facing +x)
	draw_rect(Rect2(Vector2(-20, -13) * s, Vector2(40, 26) * s), Color("2a9d8f"))
	draw_rect(Rect2(Vector2(-20, -13) * s, Vector2(24, 26) * s), Color("f4d35e"))   # canopy
	draw_rect(Rect2(Vector2(8, -9) * s, Vector2(10, 18) * s), Color("bde0fe"))       # windscreen
	draw_circle(Vector2(20, 0) * s, 3.0 * s, Color("fff3b0"))                         # headlight
	draw_rect(Rect2(Vector2(-16, -16) * s, Vector2(8, 4) * s), Color("222222"))
	draw_rect(Rect2(Vector2(-16, 12) * s, Vector2(8, 4) * s), Color("222222"))
	draw_rect(Rect2(Vector2(10, -2) * s, Vector2(8, 4) * s), Color("222222"))
