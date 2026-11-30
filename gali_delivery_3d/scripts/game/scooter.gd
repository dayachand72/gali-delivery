extends CharacterBody3D
## Arcade scooter controller for M3D-2.1. Original primitive visuals.

@export var max_speed: float = 13.5
@export var accel: float = 9.5
@export var brake_force: float = 16.0
@export var reverse_speed: float = 4.5
@export var turn_speed: float = 2.4
@export var friction: float = 3.5
@export var gravity: float = 20.0

var input_throttle: float = 0.0
var input_brake: float = 0.0
var input_steer: float = 0.0
var input_reverse: bool = false

var _speed_along: float = 0.0
var _steer_visual: float = 0.0
var _lean_visual: float = 0.0

@onready var body_mesh: MeshInstance3D = $BodyPivot/Body
@onready var front_wheel: MeshInstance3D = $FrontPivot/FrontWheel
@onready var rear_wheel: MeshInstance3D = $RearWheel
@onready var front_pivot: Node3D = $FrontPivot
@onready var body_pivot: Node3D = $BodyPivot

func _ready() -> void:
	_build_scooter_mesh()

func _build_scooter_mesh() -> void:
	# Original modular primitive scooter
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = Color("1f8f88")
	body_mat.roughness = 0.55
	var dark_mat := StandardMaterial3D.new()
	dark_mat.albedo_color = Color("2b2d42")
	dark_mat.roughness = 0.7
	var seat_mat := StandardMaterial3D.new()
	seat_mat.albedo_color = Color("3a3a3a")
	seat_mat.roughness = 0.85
	var rider_mat := StandardMaterial3D.new()
	rider_mat.albedo_color = Color("e76f51")
	rider_mat.roughness = 0.8

	var deck := BoxMesh.new()
	deck.size = Vector3(0.52, 0.18, 1.0)
	body_mesh.mesh = deck
	body_mesh.material_override = body_mat
	body_mesh.position = Vector3(0, -0.05, 0.1)

	_add_box(body_pivot, Vector3(0.45, 0.42, 0.55), Vector3(0, 0.15, 0.35), body_mat)
	_add_box(body_pivot, Vector3(0.42, 0.16, 0.55), Vector3(0, 0.42, 0.05), seat_mat)
	_add_box(body_pivot, Vector3(0.35, 0.35, 0.25), Vector3(0, 0.25, -0.45), body_mat)
	_add_box(body_pivot, Vector3(0.12, 0.3, 0.2), Vector3(0, 0.48, -0.05), rider_mat) # rider torso silhouette
	_add_box(body_pivot, Vector3(0.22, 0.2, 0.18), Vector3(0, 0.72, -0.05), Color("f4d35e")) # helmet silhouette

	var fork := BoxMesh.new()
	fork.size = Vector3(0.08, 0.55, 0.1)
	var fork_mesh := MeshInstance3D.new()
	fork_mesh.mesh = fork
	fork_mesh.position = Vector3(0, 0.15, 0)
	fork_mesh.material_override = dark_mat
	front_pivot.add_child(fork_mesh)

	var bar := BoxMesh.new()
	bar.size = Vector3(0.62, 0.07, 0.07)
	var bar_mesh := MeshInstance3D.new()
	bar_mesh.mesh = bar
	bar_mesh.position = Vector3(0, 0.45, -0.02)
	bar_mesh.material_override = dark_mat
	front_pivot.add_child(bar_mesh)

	_add_box(front_pivot, Vector3(0.18, 0.22, 0.08), Vector3(0, 0.25, -0.08), body_mat) # front shield

func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat_or_color: Variant) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	var mat: StandardMaterial3D
	if mat_or_color is StandardMaterial3D:
		mat = mat_or_color
	else:
		mat = StandardMaterial3D.new()
		mat.albedo_color = mat_or_color
		mat.roughness = 0.8
	mi.material_override = mat
	parent.add_child(mi)

func set_inputs(throttle: float, brake: float, steer: float, reverse_pressed: bool) -> void:
	input_throttle = clampf(throttle, 0.0, 1.0)
	input_brake = clampf(brake, 0.0, 1.0)
	input_steer = clampf(steer, -1.0, 1.0)
	input_reverse = reverse_pressed

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = maxf(velocity.y, -0.1)

	var forward := -transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	var planar := Vector3(velocity.x, 0, velocity.z)
	_speed_along = planar.dot(forward)

	var reverse_active := input_reverse and input_throttle > 0.1
	var target_speed := 0.0
	var rate := friction
	if reverse_active:
		target_speed = -reverse_speed * input_throttle
		rate = accel
	elif input_throttle > 0.01:
		target_speed = max_speed * input_throttle
		rate = accel
	_speed_along = move_toward(_speed_along, target_speed, rate * delta)

	if input_brake > 0.01:
		_speed_along = move_toward(_speed_along, 0.0, brake_force * input_brake * delta)

	var speed_factor: float = clampf(absf(_speed_along) / max_speed, 0.0, 1.0)
	var steer_response := lerpf(1.1, 0.45, speed_factor)
	if absf(_speed_along) > 0.15:
		var steer_dir := -signf(_speed_along)
		rotate_y(input_steer * turn_speed * steer_response * steer_dir * delta)

	var new_planar := forward * _speed_along
	velocity.x = new_planar.x
	velocity.z = new_planar.z
	move_and_slide()
	_update_visuals(delta)

func _update_visuals(delta: float) -> void:
	_steer_visual = lerpf(_steer_visual, input_steer, clampf(8.0 * delta, 0.0, 1.0))
	_lean_visual = lerpf(_lean_visual, -input_steer * clampf(absf(_speed_along) / max_speed, 0.0, 1.0), clampf(5.0 * delta, 0.0, 1.0))
	if front_pivot:
		front_pivot.rotation.y = _steer_visual * 0.45
	if body_pivot:
		body_pivot.rotation.z = _lean_visual * 0.12
	var wheel_spin := _speed_along * delta * 2.2
	if front_wheel:
		front_wheel.rotate_x(wheel_spin)
	if rear_wheel:
		rear_wheel.rotate_x(wheel_spin)

func get_speed_kmh() -> float:
	var planar := Vector3(velocity.x, 0, velocity.z)
	return planar.length() * 3.6
