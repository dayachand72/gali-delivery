class_name DriveTestScreen
extends Screen
## Temporary M1 driving test. It is reachable from the main menu but Classic
## remains the default mode. The world lives under a Node2D so the Camera2D can
## move it, while status UI sits in a CanvasLayer so it stays on screen.
## Touch driving controls belong to M1-D and are intentionally absent.

const ZOOM_PX_PER_M := 20.0

var world: Node2D
var track: TestTrack
var player: PlayerScooter
var camera: DriveCamera
var hud_layer: CanvasLayer
var speed_label: Label

var _hud_timer := 0.0

func build() -> void:
	world = Node2D.new()
	world.name = "World"
	add_child(world)

	track = TestTrack.new()
	track.name = "TestTrack"
	world.add_child(track)
	track.build()

	player = PlayerScooter.new()
	player.name = "PlayerScooter"
	player.position = track.spawn_position
	player.rotation = track.spawn_heading
	player.collision_layer = TestTrack.LAYER_PLAYER
	player.collision_mask = TestTrack.LAYER_WORLD
	world.add_child(player)

	camera = DriveCamera.new()
	camera.name = "DriveCamera"
	world.add_child(camera)
	camera.setup(player, track.world_rect, ZOOM_PX_PER_M)

	_build_hud()
	set_process(true)

func _process(delta: float) -> void:
	if player == null or track == null:
		return

	# Safety net: the walls are closed, but never let a physics edge case leave
	# the scooter outside the test area.
	if not track.world_rect.grow(1.0).has_point(player.global_position):
		_reset_scooter()
		return

	if player.model == null or speed_label == null:
		return
	_hud_timer += delta
	if _hud_timer >= 0.1:                     # 10 updates per second is plenty
		_hud_timer = 0.0
		speed_label.text = "%s %d km/h" % [Loc.t("speed"), int(round(player.model.speed_kmh()))]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_reset_scooter()
		get_viewport().set_input_as_handled()

func _reset_scooter() -> void:
	if player == null or track == null:
		return
	player.reset_scooter(track.spawn_position, track.spawn_heading)
	if camera != null:
		camera.global_position = track.spawn_position
		camera.reset_smoothing()

func on_back() -> bool:
	return false                              # GameManager returns to the menu

func on_app_paused() -> void:
	if player != null:
		player.controls_enabled = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		if player != null:
			player.controls_enabled = true

func _on_language_changed() -> void:
	pass                                      # keep the live test intact, like GameScreen

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HUD"
	hud_layer.layer = 5
	add_child(hud_layer)

	var root := Control.new()
	root.name = "HudRoot"
	root.theme = UIKit.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var back := UIKit.button(Loc.t("back"), UIKit.BG, Vector2(150, 72), 26)
	root.add_child(back)
	back.set_anchors_preset(Control.PRESET_TOP_LEFT)
	back.offset_left = 18
	back.offset_top = 18
	back.offset_right = 168
	back.offset_bottom = 90
	back.pressed.connect(func(): Audio.play("tap"); Game.go("menu"))

	speed_label = UIKit.label("%s 0 km/h" % Loc.t("speed"), 30, UIKit.CREAM)
	root.add_child(speed_label)
	speed_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	speed_label.offset_left = -330
	speed_label.offset_top = 18
	speed_label.offset_right = -18
	speed_label.offset_bottom = 78

	var hint := UIKit.label(Loc.t("drive_hint"), 24, UIKit.CREAM)
	root.add_child(hint)
	hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_left = 30
	hint.offset_right = -30
	hint.offset_top = -110
	hint.offset_bottom = -30
