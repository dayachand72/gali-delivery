extends SceneTree
## Headless logic tests. Run with:
##   godot --headless --path . -s res://tests/run_tests.gd
## Exit code 0 = all passed. (Not yet run in the authoring environment: it had no Godot.)

const _STEP := 1.0 / 60.0

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	_test_scoring()
	_test_levels()
	_test_orders()
	_test_scooter()
	_test_vehicle()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _test_scoring() -> void:
	_check(Scoring.order_coins(20, true, false) == 20, "on-time coins")
	_check(Scoring.order_coins(20, false, false) == 10, "late halves coins")
	_check(Scoring.order_coins(40, false, true) == 10, "late+damaged quarter coins")
	_check(Scoring.stars(false, true, 1.0, 5.0, 0, false) == 0, "no stars when unfinished")
	_check(Scoring.stars(true, false, 1.0, 5.0, 0, false) == 1, "1 star when late")
	_check(Scoring.stars(true, true, 9.0, 5.0, 0, false) == 2, "2 stars when slow")
	_check(Scoring.stars(true, true, 4.0, 5.0, 0, false) == 3, "3 stars")
	_check(Scoring.stars(true, true, 4.0, 5.0, 1, false) == 2, "bump costs the 3rd star")
	_check(Scoring.level_reward(50, 2) == 70, "reward with star bonus")
	_check(Scoring.level_reward(50, -1) == 50, "no negative star bonus")
	_check(Scoring.upgrade_cost("engine", 3) == -1, "engine maxed")
	_check(Scoring.scooter_speed(0, true) < Scoring.scooter_speed(0, false), "rain is slower")

func _test_levels() -> void:
	for n in range(1, LevelManager.LEVEL_COUNT + 1):
		var d := LevelManager.load_level(n)
		_check(not d.is_empty(), "level %d loads and validates" % n)
		if d.is_empty():
			continue
		var g := LevelManager.make_grid(d)
		var start := Vector2i(int(d["start"][0]), int(d["start"][1]))
		for o in d["orders"]:
			var door := Vector2i(int(o["door"][0]), int(o["door"][1]))
			_check(not g.find_path(start, door).is_empty(), "level %d order %d reachable" % [n, int(o["id"])])
			_check(g.is_building(int(o["cell"][0]), int(o["cell"][1])), "level %d order %d is a building" % [n, int(o["id"])])

func _test_orders() -> void:
	var d := LevelManager.load_level(3)
	var g := LevelManager.make_grid(d)
	var om := OrderManager.new()
	om.setup(d["orders"])
	om.toggle(1)
	om.toggle(2)
	_check(om.queue == [1, 2], "queue keeps tap order")
	om.toggle(1)
	_check(om.queue == [2], "tap again removes")
	om.toggle(1)
	var legs := om.build_legs(g, Vector2i(d["start"][0], d["start"][1]))
	_check(legs.size() == 2, "one leg per queued order")
	var r := om.complete(2, 1.0, false)
	_check(not r["late"] and om.is_delivered(2), "complete on time")
	_check(om.complete(1, 9999.0, false)["late"], "late detected")

func _test_scooter() -> void:
	var d := LevelManager.load_level(1)
	var g := LevelManager.make_grid(d)
	var om := OrderManager.new()
	om.setup(d["orders"])
	om.toggle(1)
	var s := Scooter.new()
	s.setup(g, 60.0, 3.0, 1.0)
	s.place_at(Vector2(int(d["start"][0]), int(d["start"][1])))
	var got := []
	s.delivered.connect(func(id): got.append(id))
	s.start(om.build_legs(g, s.current_tile()))
	var t := 0.0
	while s.running and t < 60.0:
		t += 0.02
		s.tick(0.02, t, [])
	_check(got == [1], "scooter delivers order 1")
	_check(t < 10.0, "level 1 delivery takes under 10 s")
	s.free()

# --- M1-B manual driving physics -------------------------------------------

func _vehicle() -> VehicleModel:
	return VehicleModel.new(VehicleStats.scooter())

func _run_steps(
	m: VehicleModel, steps: int, throttle: float,
	brake: float, steer: float, handbrake: bool
) -> void:
	for i in range(steps):
		m.step(_STEP, throttle, brake, steer, handbrake)

func _test_vehicle() -> void:
	_test_vehicle_acceleration()
	_test_vehicle_max_speed()
	_test_vehicle_braking()
	_test_vehicle_reverse()
	_test_vehicle_steering()
	_test_vehicle_friction()
	_test_vehicle_handbrake()
	_test_vehicle_collision()
	_test_vehicle_valid_state()
	_test_driving_actions()

func _test_vehicle_acceleration() -> void:
	var m := _vehicle()
	m.reset(Vector2.ZERO, 0.0)
	_run_steps(m, 60, 1.0, 0.0, 0.0, false)
	_check(m.current_forward_speed() > 1.0, "vehicle accelerates under throttle")
	_check(m.position.x > 0.5, "vehicle moves forward in world space")
	_check(absf(m.current_lateral_speed()) < 0.01, "straight acceleration has no lateral slip")

func _test_vehicle_max_speed() -> void:
	var m := _vehicle()
	m.reset(Vector2.ZERO, 0.0)
	_run_steps(m, 60 * 20, 1.0, 0.0, 0.0, false)
	var speed := m.current_forward_speed()
	_check(speed <= m.stats.max_forward_speed + 0.001, "forward speed respects maximum")
	_check(speed > m.stats.max_forward_speed * 0.8, "vehicle reaches near top speed")

func _test_vehicle_braking() -> void:
	var m := _vehicle()
	m.reset(Vector2.ZERO, 0.0)
	_run_steps(m, 120, 1.0, 0.0, 0.0, false)
	var before := m.current_forward_speed()
	_run_steps(m, 30, 0.0, 1.0, 0.0, false)
	var after := m.current_forward_speed()
	_check(after < before, "braking reduces forward speed")
	_check(after >= -0.01, "short braking does not instantly reverse")
	_run_steps(m, 240, 0.0, 1.0, 0.0, false)
	_check(m.current_forward_speed() <= 0.01, "sustained braking stops or reverses")

func _test_vehicle_reverse() -> void:
	var m := _vehicle()
	m.reset(Vector2.ZERO, 0.0)
	_run_steps(m, 180, 0.0, 1.0, 0.0, false)
	var speed := m.current_forward_speed()
	_check(speed < -0.5, "brake from rest engages reverse")
	_check(speed >= -m.stats.max_reverse_speed - 0.001, "reverse respects maximum speed")
	_check(m.position.x < 0.0, "reverse moves backwards in world space")

## Returns the turn radius in metres for a constant speed and full steering.
func _turning_radius(speed: float) -> float:
	var m := _vehicle()
	m.reset(Vector2.ZERO, 0.0)
	var start_heading := m.heading
	var start_position := m.position
	for i in range(30):
		# Re-align the velocity with the current heading so the comparison
		# isolates steering geometry instead of speed loss from friction.
		m.velocity = Vector2(cos(m.heading), sin(m.heading)) * speed
		m.step(_STEP, 0.0, 0.0, 1.0, false)
	var turned := absf(wrapf(m.heading - start_heading, -PI, PI))
	var travelled := start_position.distance_to(m.position)
	if turned < 0.0001:
		return INF
	return travelled / turned

func _test_vehicle_steering() -> void:
	var low_radius := _turning_radius(2.0)
	var high_radius := _turning_radius(16.0)
	_check(low_radius < 6.0, "low speed steering turns tightly")
	_check(high_radius > low_radius * 1.5, "high speed turn radius is larger than low speed")
	_check(high_radius < 100.0, "high speed steering still turns")

func _test_vehicle_friction() -> void:
	var m := _vehicle()
	m.reset(Vector2.ZERO, 0.0)
	m.velocity = Vector2.RIGHT * 8.0
	_run_steps(m, 60, 0.0, 0.0, 0.0, false)
	var speed := m.current_forward_speed()
	_check(speed < 8.0, "coasting reduces speed through friction")
	_check(speed > 0.0, "friction does not overshoot through zero")

func _test_vehicle_handbrake() -> void:
	var coast := _vehicle()
	coast.reset(Vector2.ZERO, 0.0)
	coast.velocity = Vector2.RIGHT * 12.0
	_run_steps(coast, 30, 0.0, 0.0, 0.0, false)
	var coast_speed := coast.current_forward_speed()

	var slide := _vehicle()
	slide.reset(Vector2.ZERO, 0.0)
	slide.velocity = Vector2.RIGHT * 12.0
	_run_steps(slide, 30, 0.0, 0.0, 0.0, true)
	var slide_speed := slide.current_forward_speed()
	_check(slide_speed < coast_speed, "handbrake decelerates faster than coasting")

	# Lateral grip: handbrake should let sideways momentum survive longer.
	var grip := _vehicle()
	grip.reset(Vector2.ZERO, 0.0)
	grip.velocity = Vector2.RIGHT * 6.0 + Vector2.DOWN * 3.0
	_run_steps(grip, 20, 0.0, 0.0, 0.0, false)
	var normal_slip := absf(grip.current_lateral_speed())

	var drift := _vehicle()
	drift.reset(Vector2.ZERO, 0.0)
	drift.velocity = Vector2.RIGHT * 6.0 + Vector2.DOWN * 3.0
	_run_steps(drift, 20, 0.0, 0.0, 0.0, true)
	var handbrake_slip := absf(drift.current_lateral_speed())
	_check(handbrake_slip > normal_slip, "handbrake keeps more lateral slip")

func _test_vehicle_collision() -> void:
	var m := _vehicle()
	m.reset(Vector2.ZERO, 0.0)
	m.velocity = Vector2.RIGHT * 6.0
	m.apply_collision(Vector2(-1.0, 0.0))  # wall on +x, normal points back at us
	_check(m.collision_count == 1, "collision is counted")
	_check(m.last_impact_speed > 5.0, "collision records impact speed")
	_check(m.velocity.x <= 0.01, "head-on collision cancels inward velocity")
	_check(m.is_valid(), "collision leaves a valid state")

	# A collision must not freeze the scooter: it can drive away next tick.
	var x_before := m.position.x
	_run_steps(m, 30, 1.0, 0.0, 0.0, false)
	_check(m.position.x > x_before, "scooter can drive away after a collision")

	# Grazing a wall keeps tangential movement instead of stopping dead.
	var g := _vehicle()
	g.reset(Vector2.ZERO, 0.0)
	g.velocity = Vector2(4.0, 6.0)
	g.apply_collision(Vector2(-1.0, 0.0))
	_check(g.velocity.y > 0.0, "grazing a wall keeps tangential speed")

func _test_vehicle_valid_state() -> void:
	var m := _vehicle()
	m.reset(Vector2.ZERO, 0.0)
	var inputs := [
		[1.0, 0.0, 1.0, false],
		[1.0, 0.0, -1.0, false],
		[0.0, 1.0, 1.0, false],
		[0.0, 0.0, 0.0, true],
		[NAN, NAN, NAN, false],
		[-5.0, 9.0, 4.0, false],
	]
	for i in range(600):
		var inp: Array = inputs[i % inputs.size()]
		m.step(_STEP, inp[0], inp[1], inp[2], inp[3])
		if not m.is_valid():
			break
	_check(m.is_valid(), "vehicle state stays finite under mixed inputs")
	_check(is_finite(m.position.x) and is_finite(m.position.y), "position remains finite")
	_check(is_finite(m.heading) and absf(m.heading) <= PI + 0.0001, "heading stays finite and wrapped")
	_check(is_finite(m.speed_kmh()), "speed remains finite")

	var bad := _vehicle()
	bad.reset(Vector2(1.0, 2.0), 0.0)
	bad.step(NAN, 1.0, 0.0, 0.0, false)
	_check(bad.position == Vector2(1.0, 2.0), "NaN delta is ignored")
	_check(bad.is_valid(), "NaN delta leaves a valid state")

func _test_driving_actions() -> void:
	InputSetup.ensure_driving_actions()
	var actions := [
		InputSetup.THROTTLE,
		InputSetup.BRAKE_REVERSE,
		InputSetup.STEER_LEFT,
		InputSetup.STEER_RIGHT,
		InputSetup.HANDBRAKE,
	]
	for action in actions:
		_check(InputMap.has_action(action), "input action registered: %s" % action)
		if InputMap.has_action(action):
			var events := InputMap.action_get_events(action)
			_check(not events.is_empty(), "input action has a binding: %s" % action)
