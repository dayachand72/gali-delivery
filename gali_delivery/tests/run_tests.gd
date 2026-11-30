extends SceneTree
## Headless logic tests. Run with:
##   godot --headless --path . -s res://tests/run_tests.gd
## Exit code 0 = all passed. (Not yet run in the authoring environment: it had no Godot.)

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
