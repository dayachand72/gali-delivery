class_name DriveCamera
extends Camera2D
## Smooth follow camera for the driving test. Camera2D performs the position
## interpolation internally, so this script only chooses a target point once
## per physics tick. One world unit is one metre, so `zoom` is pixels per metre.

const CAMERA_MARGIN := 8.0

@export var pixels_per_metre := 20.0
@export var look_ahead_seconds := 0.18
@export var max_look_ahead := 3.0
@export var smoothing_speed := 6.0

var target: PlayerScooter

func setup(follow: PlayerScooter, bounds: Rect2, ppm: float = 20.0) -> void:
	target = follow
	pixels_per_metre = ppm
	anchor_mode = Camera2D.ANCHOR_MODE_DRAG_CENTER
	position_smoothing_enabled = true
	position_smoothing_speed = smoothing_speed
	limit_smoothed = true
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	zoom = Vector2.ONE * pixels_per_metre

	# Allow a small grass margin so the scooter can stay centred near the walls
	# without exposing empty space.
	var area := bounds.grow(CAMERA_MARGIN)
	limit_left = int(floor(area.position.x))
	limit_top = int(floor(area.position.y))
	limit_right = int(ceil(area.end.x))
	limit_bottom = int(ceil(area.end.y))

	global_position = follow.global_position
	make_current()
	reset_smoothing()

func _physics_process(_delta: float) -> void:
	if target == null:
		return
	var lead := Vector2.ZERO
	if target.model != null:
		lead = target.model.velocity * look_ahead_seconds
		lead = lead.limit_length(max_look_ahead)
	global_position = target.global_position + lead
