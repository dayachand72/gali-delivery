extends SceneTree
## M3D-1 smoke tests for the separate 3D project.
## Run with:
##   godot --headless --path . -s res://tests/run_tests.gd
##
## These tests validate scaffold/config wiring only. They do NOT prove 3D
## gameplay, mobile runtime performance, or Android device compatibility.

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
	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)

func _test_project_settings() -> void:
	_check(ProjectSettings.get_setting("application/config/name") == "Gali Delivery 3D", "project name is Gali Delivery 3D")
	_check(str(ProjectSettings.get_setting("application/run/main_scene")) == "res://scenes/Main3D.tscn", "main scene is Main3D")
	_check(str(ProjectSettings.get_setting("rendering/renderer/rendering_method")) == "mobile", "rendering method is mobile")
	_check(str(ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile")) == "mobile", "mobile rendering method is mobile")
	_check(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 720, "viewport width is 720")
	_check(int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 1280, "viewport height is 1280")
	var features: Variant = ProjectSettings.get_setting("application/config/features")
	_check(features is PackedStringArray and (features as PackedStringArray).has("4.3"), "project declares Godot 4.3 feature")
	_check(features is PackedStringArray and (features as PackedStringArray).has("Mobile"), "project declares Mobile feature")

func _test_required_files() -> void:
	for path in [
		"res://project.godot",
		"res://export_presets.cfg",
		"res://icon.svg",
		"res://scenes/Main3D.tscn",
		"res://scripts/core/app_3d.gd",
		"res://scripts/core/main_3d.gd",
		"res://scripts/core/scaffold_screen.gd",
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
	_check(control.get_node_or_null("Center/Panel/Margin/Content/TitleLabel") is Label, "scaffold has title label")
	var status := control.get_node_or_null("Center/Panel/Margin/Content/StatusLabel") as Label
	_check(status != null, "scaffold has status label")
	if status != null:
		_check(status.text.find("no playable 3D gameplay yet") != -1, "scaffold status is explicit about non-gameplay")
	control.free()
