class_name VehicleModel
extends RefCounted
## Deterministic top-down bicycle model for the delivery scooter.
## It owns no nodes, which keeps it fast and testable headless. PlayerScooter
## feeds the resulting position through CharacterBody2D.move_and_collide().

var stats: VehicleStats
var position := Vector2.ZERO
var heading := 0.0
var velocity := Vector2.ZERO
var steer_angle := 0.0
var last_impact_speed := 0.0
var collision_count := 0

# Cached heading basis. Rebuilt whenever heading changes so the per-step code
# avoids repeated sin/cos work.
var _forward := Vector2.RIGHT
var _right := Vector2.DOWN

func _init(vehicle_stats: VehicleStats = null) -> void:
	stats = vehicle_stats if vehicle_stats != null else VehicleStats.scooter()
	_refresh_basis()

func reset(at: Vector2, angle: float = 0.0) -> void:
	position = at
	heading = wrapf(angle, -PI, PI)
	velocity = Vector2.ZERO
	steer_angle = 0.0
	last_impact_speed = 0.0
	collision_count = 0
	_refresh_basis()

## Used by PlayerScooter when its node transform was changed externally.
func set_heading(angle: float) -> void:
	heading = wrapf(angle, -PI, PI)
	_refresh_basis()

func _refresh_basis() -> void:
	_forward = Vector2(cos(heading), sin(heading))
	_right = Vector2(-_forward.y, _forward.x)

func current_forward_speed() -> float:
	return velocity.dot(_forward)

func current_lateral_speed() -> float:
	return velocity.dot(_right)

func speed_kmh() -> float:
	return velocity.length() * 3.6

func is_valid() -> bool:
	return is_finite(position.x) and is_finite(position.y) \
		and is_finite(heading) and is_finite(steer_angle) \
		and is_finite(velocity.x) and is_finite(velocity.y)

## Advance one physics tick. Inputs are clamped, so callers cannot inject
## invalid values from a joystick or a test.
func step(delta: float, throttle: float, brake: float, steer: float, handbrake: bool) -> void:
	if delta <= 0.0 or not is_finite(delta):
		return
	# A long frame hitch should not teleport the scooter through a wall.
	delta = minf(delta, stats.max_physics_step)

	# A broken joystick, a paused timer or a test can hand us NaN/inf. Treat
	# those as "no input" so one bad frame cannot poison the whole simulation.
	if not is_finite(throttle):
		throttle = 0.0
	if not is_finite(brake):
		brake = 0.0
	if not is_finite(steer):
		steer = 0.0

	throttle = clampf(throttle, 0.0, 1.0)
	brake = clampf(brake, 0.0, 1.0)
	steer = clampf(steer, -1.0, 1.0)

	# Speed-sensitive steering: the same input gives a smaller wheel angle at
	# high speed, so the turn radius grows instead of the scooter snapping.
	var speed_ratio := clampf(absf(current_forward_speed()) / stats.max_forward_speed, 0.0, 1.0)
	var steer_limit := lerpf(stats.max_steer_angle, stats.high_speed_steer_angle, speed_ratio)
	var target_steer := steer * steer_limit
	var steer_speed := stats.steer_rate if absf(steer) > 0.01 else stats.steer_return_rate
	steer_angle = move_toward(steer_angle, target_steer, steer_speed * delta)

	var forward_speed := current_forward_speed()
	var lateral_speed := current_lateral_speed()

	if handbrake:
		# Handbrake is a strong longitudinal brake. The reduced lateral grip
		# below lets the rear slide instead of following the nose instantly.
		forward_speed = move_toward(forward_speed, 0.0, stats.handbrake_deceleration * delta)
	elif brake > 0.0:
		if forward_speed > 0.2:
			forward_speed = move_toward(forward_speed, 0.0, stats.brake_deceleration * brake * delta)
		else:
			# Holding brake at a standstill engages reverse, like rolling a
			# scooter backwards after coming to a complete stop.
			var reverse_step := stats.reverse_acceleration * brake * delta
			forward_speed = move_toward(forward_speed, -stats.max_reverse_speed, reverse_step)
	elif throttle > 0.0:
		if forward_speed < -0.2:
			# Throttle first cancels reverse instead of changing direction abruptly.
			forward_speed = move_toward(forward_speed, 0.0, stats.brake_deceleration * throttle * delta)
		else:
			forward_speed += stats.engine_acceleration * throttle * delta
	else:
		forward_speed = move_toward(forward_speed, 0.0, stats.rolling_resistance * delta)

	# Drag tapers acceleration near the top speed; the hard clamp below is the
	# final guarantee that the vehicle never exceeds its rated speed.
	forward_speed -= forward_speed * stats.aerodynamic_drag * delta
	forward_speed = clampf(forward_speed, -stats.max_reverse_speed, stats.max_forward_speed)

	# Kinematic bicycle yaw. Yaw scales with forward speed, so a stationary
	# scooter cannot rotate in place and reversing mirrors the steering.
	if absf(forward_speed) > stats.min_turning_speed:
		var yaw_rate := (forward_speed / stats.wheelbase) * tan(steer_angle)
		if handbrake:
			yaw_rate *= stats.handbrake_steer_multiplier
		heading = wrapf(heading + yaw_rate * delta, -PI, PI)

	# Keep the world-space momentum from before the heading change, then
	# re-project it onto the new axes. This produces the slide: the nose turns
	# first and lateral grip pulls the velocity after it.
	var world_velocity := _forward * forward_speed + _right * lateral_speed
	_refresh_basis()
	forward_speed = world_velocity.dot(_forward)
	lateral_speed = world_velocity.dot(_right)

	var grip := stats.handbrake_lateral_grip if handbrake else stats.lateral_grip
	lateral_speed *= exp(-grip * delta)

	var speed_limit := stats.max_forward_speed if forward_speed >= 0.0 else stats.max_reverse_speed
	var total_speed := sqrt(forward_speed * forward_speed + lateral_speed * lateral_speed)
	if total_speed > speed_limit:
		var scale := speed_limit / total_speed
		forward_speed *= scale
		lateral_speed *= scale

	velocity = _forward * forward_speed + _right * lateral_speed
	position += velocity * delta

	if absf(forward_speed) < 0.001:
		# Snap tiny forward residuals to zero so a stopped scooter does not
		# creep from floating-point noise.
		velocity = _right * lateral_speed
	if not is_valid():
		reset(Vector2.ZERO, 0.0)

## Resolves a collision normal supplied by CharacterBody2D.move_and_collide().
## The normal points out of the wall toward the scooter.
func apply_collision(normal: Vector2) -> void:
	if not is_finite(normal.x) or not is_finite(normal.y):
		return
	var length_sq := normal.length_squared()
	if length_sq < 1e-8:
		return

	var n := normal / sqrt(length_sq)
	var normal_speed := velocity.dot(n)
	if normal_speed >= 0.0:
		return                                  # already moving away from the wall

	var impact := -normal_speed
	var restitution := stats.collision_restitution if impact > 0.5 else 0.0
	# Remove the velocity component driving into the wall. The small
	# restitution gives a soft bounce; a slow touch simply stops.
	velocity -= n * (1.0 + restitution) * normal_speed
	# Scrub some tangential speed too, so scraping a wall costs momentum but
	# still allows the scooter to slide along it.
	velocity *= stats.collision_friction
	last_impact_speed = impact
	collision_count += 1

	_refresh_basis()
	if not is_valid():
		reset(Vector2.ZERO, 0.0)
