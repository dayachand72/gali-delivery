extends CharacterBody3D
## Simple arcade scooter controller for M3D-2. Original primitive visuals.

@export var max_speed: float = 12.0
@export var accel: float = 8.0
@export var brake_force: float = 12.0
@export var reverse_speed: float = 4.0
@export var turn_speed: float = 2.2
@export var friction: float = 4.0
@export var gravity: float = 20.0

var input_throttle: float = 0.0
var input_brake: float = 0.0
var input_steer: float = 0.0
var input_reverse: bool = false

@onready var body_mesh: MeshInstance3D = $Body

func _ready() -> void:
	_build_scooter_mesh()

func _build_scooter_mesh() -> void:
	# Body: simple original box+sphere composition
	var base := BoxMesh.new()
	base.size = Vector3(0.6, 0.35, 1.4)
	body_mesh.mesh = base
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("2a9d8f")
	mat.roughness = 0.6
	body_mesh.material_override = mat

	var seat := MeshInstance3D.new()
	var seat_mesh := BoxMesh.new()
	seat_mesh.size = Vector3(0.45, 0.15, 0.5)
	seat.mesh = seat_mesh
	seat.position = Vector3(0, 0.3, 0.15)
	var seat_mat := StandardMaterial3D.new()
	seat_mat.albedo_color = Color("264653")
	seat.material_override = seat_mat
	add_child(seat)

	var handle := MeshInstance3D.new()
	var h_mesh := BoxMesh.new()
	h_mesh.size = Vector3(0.5, 0.08, 0.08)
	handle.mesh = h_mesh
	handle.position = Vector3(0, 0.55, -0.55)
	var h_mat := StandardMaterial3D.new()
	h_mat.albedo_color = Color("333333")
	handle.material_override = h_mat
	add_child(handle)

	var stem := MeshInstance3D.new()
	var st_mesh := BoxMesh.new()
	st_mesh.size = Vector3(0.08, 0.6, 0.08)
	stem.mesh = st_mesh
	stem.position = Vector3(0, 0.3, -0.55)
	stem.material_override = h_mat
	add_child(stem)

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
	var speed_along := planar.dot(forward)

	# Reverse toggles direction intent when nearly stopped or already reversing
	var reverse_active := input_reverse and input_throttle > 0.1
	if reverse_active:
		speed_along = move_toward(speed_along, -reverse_speed, accel * delta)
	elif input_throttle > 0.01:
		speed_along = move_toward(speed_along, max_speed * input_throttle, accel * delta)
	else:
		speed_along = move_toward(speed_along, 0.0, friction * delta)

	if input_brake > 0.01:
		speed_along = move_toward(speed_along, 0.0, brake_force * input_brake * delta)

	# Steering stronger at speed, but allow low-speed turning
	var speed_factor: float = clampf(absf(speed_along) / max_speed, 0.2, 1.0)
	if absf(speed_along) > 0.2:
		var steer_dir := -signf(speed_along)
		rotate_y(input_steer * turn_speed * speed_factor * steer_dir * delta)

	var new_planar := forward * speed_along
	velocity.x = new_planar.x
	velocity.z = new_planar.z
	move_and_slide()

func get_speed_kmh() -> float:
	var planar := Vector3(velocity.x, 0, velocity.z)
	return planar.length() * 3.6
