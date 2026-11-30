extends Camera3D
## Third-person chase camera with smoothing and look-ahead.

@export var follow_offset: Vector3 = Vector3(0, 2.4, 5.8)
@export var look_offset: Vector3 = Vector3(0, 0.9, -1.2)
@export var smooth_speed: float = 6.0
@export var look_speed: float = 8.0

var _look_target: Vector3 = Vector3.ZERO

func _ready() -> void:
	_look_target = global_position

func _physics_process(delta: float) -> void:
	var pivot := get_parent() as Node3D
	if pivot == null:
		return
	var target_pos: Vector3 = pivot.global_transform * follow_offset
	global_position = global_position.lerp(target_pos, clampf(smooth_speed * delta, 0.0, 1.0))
	var desired_look: Vector3 = pivot.global_position + pivot.global_transform.basis * look_offset
	_look_target = _look_target.lerp(desired_look, clampf(look_speed * delta, 0.0, 1.0))
	look_at(_look_target, Vector3.UP)
