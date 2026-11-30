extends SceneTree
## M3D-2 smoke tests for the separate 3D project.
## Run with:
##   godot --headless --path . -s res://tests/run_tests.gd
##
## These tests validate project wiring and basic gameplay scene structure.
## They do NOT prove mobile runtime performance or Android device compatibility.

var _fails := 0
var _checks := 0

func _check(cond: bool, label: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
		print("FAIL: ", label)

func _initialize() -> void:
	# Run after root is attached and autoloads are ready.
	_run_all.call_deferred()

func _run_all() -> void:
	_test_project_settings()
	_test_required_files()
	_test_main_scene()
	_test_scaffold_screen()
	_test_street_level()
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _test_project_settings() -> void:
	_check(ProjectSettings.get_setting("application/config/name") == "Gali Delivery 3D", "project name is Gali Delivery 3D")
	_check(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/Main3D.tscn", "main scene is Main3D")
	_check(str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) == "mobile", "rendering method is mobile")
	_check(str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile")) == "mobile", "mobile rendering method is mobile")
	_check(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 1280, "viewport width is 1280")
	_check(int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 720, "viewport height is 720")
	var features: Variant = ProjectSettings.get_setting("application/config/features")
	_check(features is PackedStringArray and (features as PackedStringArray).has("4.3"), "project declares Godot 4.3 feature")
	_check(features is PackedStringArray and (features as PackedStringArray).has("Mobile"), "project declares Mobile feature")

func _test_required_files() -> void:
	for path in [
		"res://project.godot",
		"res://export_presets.cfg",
		"res://icon.svg",
		"res://scenes/Main3D.tscn",
		"res://scenes/StreetLevel.tscn",
		"res://scripts/core/app_3d.gd",
		"res://scripts/core/main_3d.gd",
		"res://scripts/core/scaffold_screen.gd",
		"res://scripts/game/street_level.gd",
		"res://scripts/game/scooter.gd",
		"res://scripts/game/follow_camera.gd",
		"res://scripts/game/delivery_mission.gd",
		"res://scripts/ui/touch_controls.gd",
		"res://tools/check_project.py",
		"res://README.md",
	]:
		_check(FileAccess.file_exists(path) or ResourceLoader.exists(path), "required file exists: %s" % path)

func _test_main_scene() -> void:
	var packed := load("res://scenes/Main3D.tscn") as PackedScene
	_check(packed != null, "Main3D scene loads")
	if packed == null:
		return
	var node := packed.instantiate()
	_check(node != null, "Main3D instantiates")
	if node == null:
		return
	get_root().add_child(node)
	_check(node.is_inside_tree(), "Main3D enters tree")
	_check(node.get_script() == load("res://scripts/core/main_3d.gd"), "Main3D uses main_3d.gd")
	node.free()

func _test_scaffold_screen() -> void:
	var script := load("res://scripts/core/scaffold_screen.gd") as GDScript
	_check(script != null, "scaffold screen script loads")
	if script == null:
		return
	var screen: Object = script.new()
	_check(screen is Control, "scaffold screen creates Control")
	if not (screen is Control):
		if screen != null:
			screen.free()
		return
	var control := screen as Control
	get_root().add_child(control)
	_check(control.get_node_or_null("Background") is ColorRect, "scaffold has background")
	_check(control.find_child("TitleLabel", true, false) is Label, "scaffold has title label")
	var status := control.find_child("StatusLabel", true, false) as Label
	_check(status != null, "scaffold has status label")
	if status != null:
		_check(status.text.find("no playable 3D gameplay yet") != -1, "scaffold status is explicit about non-gameplay")
	control.free()

func _test_street_level() -> void:
	var packed := load("res://scenes/StreetLevel.tscn") as PackedScene
	_check(packed != null, "StreetLevel scene loads")
	if packed == null:
		return
	var level := packed.instantiate()
	_check(level != null, "StreetLevel instantiates")
	if level == null:
		return
	get_root().add_child(level)
	await create_timer(0.05).timeout
	var scooter := level.get_node_or_null("Scooter")
	_check(scooter is CharacterBody3D, "StreetLevel has scooter CharacterBody3D")
	var cam := level.get_node_or_null("Scooter/CameraPivot/FollowCamera")
	_check(cam is Camera3D, "StreetLevel has follow camera")
	var touch := level.get_node_or_null("HUD/TouchControls")
	_check(touch is Control, "StreetLevel has touch controls")
	var marker := level.get_node_or_null("DeliveryMission/DestinationMarker")
	_check(marker is Area3D, "StreetLevel has destination marker")
	if scooter is CharacterBody3D:
		var sb := scooter as CharacterBody3D
		_check(sb.has_method("set_inputs"), "scooter exposes set_inputs")
		_check(sb.has_method("get_speed_kmh"), "scooter exposes speed")
	level.free()
