class_name Scooter
extends Node2D
## Player controller: the delivery scooter. It follows the legs planned by the
## OrderManager, slows on cow tiles, stalls for a moment after a bump with
## traffic and after each delivery. The game screen calls tick() every frame.

signal delivered(order_id: int)
signal bumped
signal route_finished

const DELIVER_PAUSE := 0.4
const BUMP_IMMUNITY := 2.5     # seconds without a second bump after one

var grid: RoadGrid
var tile_px: float = 60.0
var speed: float = 3.0          # tiles/s on a clear road (upgrades, rain applied by caller)
var bump_stall: float = 1.0

var tpos: Vector2 = Vector2.ZERO    # position in tile units
var running: bool = false
var carrying_fragile: bool = false

var _legs: Array = []
var _leg := 0
var _idx := 1
var _stall := 0.0
var _pending_delivery := -1
var _immune_until := -1.0
var _heading := Vector2.RIGHT
var _wheel := 0.0

func setup(g: RoadGrid, tile_size: float, move_speed: float, stall_after_bump: float) -> void:
	grid = g
	tile_px = tile_size
	speed = move_speed
	bump_stall = stall_after_bump

func place_at(tile: Vector2) -> void:
	tpos = tile
	_sync_node()

func current_tile() -> Vector2i:
	return Vector2i(roundi(tpos.x), roundi(tpos.y))

func start(legs: Array) -> void:
	_legs = legs
	_leg = 0
	_idx = 1
	_stall = 0.0
	_pending_delivery = -1
	running = not legs.is_empty()

func stop() -> void:
	running = false

## Advance by dt seconds. `elapsed` is level time (after dt), `vehicles` the traffic.
func tick(dt: float, elapsed: float, vehicles: Array) -> void:
	_wheel += dt * speed * 6.0
	if not running:
		queue_redraw()
		return
	# bump check (bumps only matter while moving, never right after another one)
	if elapsed >= _immune_until and _pending_delivery < 0:
		for v in vehicles:
			if v.pos_at(elapsed).distance_to(tpos) < TrafficVehicle.HIT_RADIUS:
				_immune_until = elapsed + BUMP_IMMUNITY
				_stall += bump_stall
				bumped.emit()
				break
	if _stall > 0.0:
		_stall -= dt
		if _stall <= 0.0:
			_stall = 0.0
			if _pending_delivery >= 0:
				var id := _pending_delivery
				_pending_delivery = -1
				delivered.emit(id)
				_advance_leg()
		_sync_node()
		queue_redraw()
		return
	var path: Array = _legs[_leg]["path"]
	if _idx >= path.size():                # zero-length leg: already standing at the door
		_pending_delivery = int(_legs[_leg]["order_id"])
		_stall = DELIVER_PAUSE
		return
	var target := Vector2(path[_idx])
	var v := speed * grid.speed_mult(int(target.x), int(target.y))
	var dist := tpos.distance_to(target)
	if dist > 0.0001:
		_heading = (target - tpos).normalized()
	var step := v * dt
	if step >= dist:
		tpos = target
		_idx += 1
		if _idx >= path.size():            # reached the customer's door
			_pending_delivery = int(_legs[_leg]["order_id"])
			_stall = DELIVER_PAUSE
	else:
		tpos += _heading * step
	_sync_node()
	queue_redraw()

func _advance_leg() -> void:
	_leg += 1
	_idx = 1
	if _leg >= _legs.size():
		running = false
		route_finished.emit()

func _sync_node() -> void:
	position = (tpos + Vector2(0.5, 0.5)) * tile_px
	rotation = lerp_angle(rotation, _heading.angle(), 0.35)

func _draw() -> void:
	var s := tile_px / 60.0
	var bob := sin(_wheel) * 0.8 * s if running and _stall <= 0.0 else 0.0
	# wheels
	draw_rect(Rect2(Vector2(-19, -6 + bob) * s, Vector2(10, 12) * s), Color("2b2d42"))
	draw_rect(Rect2(Vector2(10, -6 - bob) * s, Vector2(10, 12) * s), Color("2b2d42"))
	# body
	draw_rect(Rect2(Vector2(-16, -9) * s, Vector2(32, 18) * s), Color("e63946"))
	draw_rect(Rect2(Vector2(-16, -9) * s, Vector2(32, 5) * s), Color("c1121f"))
	# delivery box on the back
	draw_rect(Rect2(Vector2(-20, -9) * s, Vector2(13, 18) * s), Color("ffb703"))
	draw_rect(Rect2(Vector2(-20, -1) * s, Vector2(13, 2) * s), Color("fb8500"))
	# handle bar, rider and helmet
	draw_line(Vector2(10, -11) * s, Vector2(10, 11) * s, Color("1d3557"), 3.0 * s)
	draw_circle(Vector2(0, 0), 6.5 * s, Color("457b9d"))
	draw_circle(Vector2(1, 0), 5.0 * s, Color("f1faee"))
	# headlight
	draw_circle(Vector2(17, 0), 2.6 * s, Color("fff3b0"))
	if _stall > 0.0 and _pending_delivery < 0:                # bump feedback
		draw_arc(Vector2.ZERO, 22.0 * s, 0.0, TAU, 20, Color(1, 0.2, 0.2, 0.8), 2.5 * s)
