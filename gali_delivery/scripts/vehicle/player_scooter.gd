class_name PlayerScooter
extends CharacterBody2D
## Manual scooter controller. The physics live in VehicleModel; this node only
## reads input, asks the model for the next pose and resolves world collisions
## with CharacterBody2D.move_and_collide().

@export var stats: VehicleStats
@export var controls_enabled := true

var model: VehicleModel

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	if stats == null:
		stats = VehicleStats.scooter()
	if model == null:
		model = VehicleModel.new(stats)
	_ensure_collision_shape()
	InputSetup.ensure_driving_actions()
	model.reset(global_position, rotation)
	rotation = model.heading

func _physics_process(delta: float) -> void:
	if model == null:
		return
	if not controls_enabled:
		advance(delta, 0.0, 0.0, 0.0, false)
		return
	var throttle := Input.get_action_strength(InputSetup.THROTTLE)
	var brake := Input.get_action_strength(InputSetup.BRAKE_REVERSE)
	var steer := Input.get_axis(InputSetup.STEER_LEFT, InputSetup.STEER_RIGHT)
	var handbrake := Input.is_action_pressed(InputSetup.HANDBRAKE)
	advance(delta, throttle, brake, steer, handbrake)

## Advances one physics tick with explicit controls. Tests and future AI can
## call this without touching InputMap.
func advance(delta: float, throttle: float, brake: float, steer: float, handbrake: bool) -> void:
	if model == null:
		return
	model.position = global_position
	model.set_heading(rotation)
	model.step(delta, throttle, brake, steer, handbrake)

	var motion := model.position - global_position
	if motion.length_squared() > 0.00000001:
		var collision := move_and_collide(motion)
		if collision != null:
			# move_and_collide() already stopped the node at the contact point;
			# bring the model back to that pose and cancel inward momentum.
			model.position = global_position
			model.apply_collision(collision.get_normal())
	rotation = model.heading

## Places the scooter safely, for example after a reset or a future respawn.
func reset_scooter(at: Vector2, angle: float = 0.0) -> void:
	if model == null:
		model = VehicleModel.new(stats if stats != null else VehicleStats.scooter())
	model.reset(at, angle)
	global_position = at
	rotation = angle

func _ensure_collision_shape() -> void:
	var shape_node := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null:
		shape_node = CollisionShape2D.new()
		shape_node.name = "CollisionShape2D"
		add_child(shape_node)
	if shape_node.shape == null:
		var rect := RectangleShape2D.new()
		rect.size = Vector2(1.85, 0.68)
		shape_node.shape = rect

func _draw() -> void:
	# Top-down scooter in metres (one world unit = one metre). A future camera
	# milestone can zoom this without the physics depending on pixel scale.
	draw_rect(Rect2(Vector2(-0.86, -0.24), Vector2(1.8, 0.56)), Color(0, 0, 0, 0.18))
	draw_rect(Rect2(Vector2(-0.9, -0.28), Vector2(1.8, 0.56)), Color("e63946"))
	draw_rect(Rect2(Vector2(-0.9, -0.28), Vector2(1.8, 0.14)), Color("c1121f"))

	# Wheels.
	draw_rect(Rect2(Vector2(-0.58, -0.36), Vector2(0.34, 0.1)), Color("2b2d42"))
	draw_rect(Rect2(Vector2(-0.58, 0.26), Vector2(0.34, 0.1)), Color("2b2d42"))
	draw_rect(Rect2(Vector2(0.46, -0.36), Vector2(0.34, 0.1)), Color("2b2d42"))
	draw_rect(Rect2(Vector2(0.46, 0.26), Vector2(0.34, 0.1)), Color("2b2d42"))

	# Delivery box on the rear rack.
	draw_rect(Rect2(Vector2(-1.04, -0.3), Vector2(0.36, 0.6)), Color("ffb703"))
	draw_rect(Rect2(Vector2(-1.04, -0.04), Vector2(0.36, 0.08)), Color("fb8500"))

	# Rider and handlebar.
	draw_circle(Vector2(-0.06, 0.0), 0.2, Color("457b9d"))
	draw_circle(Vector2(-0.02, 0.0), 0.14, Color("f1faee"))
	draw_line(Vector2(0.58, -0.24), Vector2(0.58, 0.24), Color("1d3557"), 0.06)

	# Headlight.
	draw_circle(Vector2(0.88, 0.0), 0.08, Color("fff3b0"))
