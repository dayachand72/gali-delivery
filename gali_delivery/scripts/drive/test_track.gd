class_name TestTrack
extends Node2D
## Closed procedural test track. One world unit is one metre; the follow camera
## scales the world up for play. Static bodies form the outer wall, the solid
## inner island and four construction obstacles. All geometry is data so the
## headless tests can inspect it without running physics.

const LAYER_WORLD := 1
const LAYER_PLAYER := 2

const WORLD_RECT := Rect2(0.0, 0.0, 80.0, 110.0)
const ISLAND_RECT := Rect2(20.0, 25.0, 40.0, 60.0)
const WALL_THICKNESS := 1.0
const SPAWN_POSITION := Vector2(20.0, 97.5)
const SPAWN_HEADING := 0.0
const OBSTACLE_SIZE := Vector2(3.0, 3.0)
const OBSTACLE_CENTRES := [
	Vector2(55.0, 97.5),   # bottom straight, straight ahead of the spawn
	Vector2(70.0, 45.0),   # right straight
	Vector2(38.0, 12.0),   # top straight
	Vector2(10.0, 70.0),   # left straight
]

var world_rect := WORLD_RECT
var spawn_position := SPAWN_POSITION
var spawn_heading := SPAWN_HEADING
var wall_bodies: Array[StaticBody2D] = []
var obstacle_bodies: Array[StaticBody2D] = []
var island_body: StaticBody2D

var _wall_rects: Array[Rect2] = []

## Creates the collision geometry. Called explicitly by DriveTestScreen so the
## spawn data is available before the player is added.
func build() -> void:
	_wall_rects = [
		Rect2(-WALL_THICKNESS, 0.0, WALL_THICKNESS, WORLD_RECT.size.y),
		Rect2(WORLD_RECT.size.x, 0.0, WALL_THICKNESS, WORLD_RECT.size.y),
		Rect2(0.0, -WALL_THICKNESS, WORLD_RECT.size.x, WALL_THICKNESS),
		Rect2(0.0, WORLD_RECT.size.y, WORLD_RECT.size.x, WALL_THICKNESS),
	]
	for rect in _wall_rects:
		wall_bodies.append(_add_body(rect))
	island_body = _add_body(ISLAND_RECT)
	for centre in OBSTACLE_CENTRES:
		var rect := Rect2(centre - OBSTACLE_SIZE * 0.5, OBSTACLE_SIZE)
		obstacle_bodies.append(_add_body(rect))
	if is_inside_tree():
		queue_redraw()

func _add_body(rect: Rect2) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.position = rect.position + rect.size * 0.5

	var shape := CollisionShape2D.new()
	shape.name = "CollisionShape2D"
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)

	add_child(body)
	return body

func _draw() -> void:
	# Grass margin so the camera never shows an empty void at the limits.
	draw_rect(Rect2(-40.0, -40.0, 160.0, 190.0), Color("6a994e"))
	draw_rect(WORLD_RECT, Color("3d405b"))                    # asphalt

	# Inner island: concrete kerb around a grass park.
	draw_rect(ISLAND_RECT.grow(0.6), Color("adb5bd"))
	draw_rect(ISLAND_RECT, Color("6a994e"))

	for rect in _wall_rects:
		draw_rect(rect, Color("adb5bd"))
		draw_rect(
			Rect2(rect.position, Vector2(rect.size.x, minf(rect.size.y, 0.18))),
			Color("dee2e6")
		)

	# Dashed centre line for each straight.
	_draw_dashes(Vector2(10.0, 3.0), Vector2(10.0, 107.0), 3.0, 5.0)
	_draw_dashes(Vector2(70.0, 3.0), Vector2(70.0, 107.0), 3.0, 5.0)
	_draw_dashes(Vector2(3.0, 12.5), Vector2(77.0, 12.5), 3.0, 5.0)
	_draw_dashes(Vector2(3.0, 97.5), Vector2(77.0, 97.5), 3.0, 5.0)

	for centre in OBSTACLE_CENTRES:
		var rect := Rect2(centre - OBSTACLE_SIZE * 0.5, OBSTACLE_SIZE)
		draw_rect(rect, Color("f77f00"))
		draw_rect(
			Rect2(rect.position + Vector2(0.4, 0.5), Vector2(rect.size.x - 0.8, 0.5)),
			Color("fff3b0")
		)
		draw_rect(
			Rect2(rect.position + Vector2(0.4, rect.size.y - 1.0), Vector2(rect.size.x - 0.8, 0.5)),
			Color("fff3b0")
		)

	# Spawn marker, drawn under the scooter.
	draw_circle(SPAWN_POSITION, 1.4, Color(1.0, 1.0, 1.0, 0.25))

func _draw_dashes(from: Vector2, to: Vector2, dash: float, gap: float) -> void:
	var span := to - from
	var total := span.length()
	if total < 0.001:
		return
	var dir := span / total
	var travelled := 0.0
	while travelled < total:
		var end := minf(travelled + dash, total)
		draw_line(from + dir * travelled, from + dir * end, Color(1.0, 1.0, 1.0, 0.5), 0.18)
		travelled = end + gap
