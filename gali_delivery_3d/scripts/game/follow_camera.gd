extends Camera3D
## Simple third-person follow camera.

@export var follow_offset: Vector3 = Vector3(0, 2.2, 5.5)
@export var look_offset: Vector3 = Vector3(0, 0.8, 0)
@export var smooth_speed: float = 5.0

func _physics_process(delta: float) -> void:
	var target := get_parent() as Node3D
	if target == null:
		return
	# FollowCamera is child of CameraPivot; keep local transform stable
	# and let pivot follow scooter. This script ensures look-at stability.
	var world_target: Vector3 = target.global_position + target.global_transform.basis * look_offset
	look_at(world_target, Vector3.UP)
