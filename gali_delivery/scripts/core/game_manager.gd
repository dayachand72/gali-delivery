extends Node
## GameManager (autoload "Game"): screen navigation, Android back button and
## app pause / resume / close handling. Gameplay itself lives in GameScreen.

const DRIVE_TEST_SCENE := preload("res://scenes/DriveTest.tscn")

var host: Node                      # set by Main; screens are added here
var current: Screen

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_auto_accept_quit(false)         # we save before quitting

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:           # Android back button / gesture
			handle_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if current != null:
				current.on_app_paused()
			save_now()                             # app may be killed while in background
		NOTIFICATION_WM_CLOSE_REQUEST:
			save_now()
			get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):       # Esc on desktop = back
		handle_back()

func handle_back() -> void:
	if current != null and current.on_back():
		return
	go("menu")

## Stores unfinished-level state and flushes the save file to disk.
func save_now() -> void:
	if current != null:
		current.snapshot_to_save()
	Save.flush()

func go(screen_name: String) -> void:
	match screen_name:
		"levels": _show(LevelSelectScreen.new())
		"garage": _show(GarageScreen.new())
		"settings": _show(SettingsScreen.new())
		"drive_test": _show_drive_test()
		_: _show(MenuScreen.new())

## Loads the M1 test track directly so the scene and its script stay together.
func _show_drive_test() -> void:
	_show(DRIVE_TEST_SCENE.instantiate() as Screen)

## Starts level n. `resume` is a saved snapshot for that level, or {} for a fresh start.
func start_level(n: int, resume: Dictionary = {}) -> void:
	n = clampi(n, 1, LevelManager.LEVEL_COUNT)
	if not Save.is_unlocked(n):
		n = Save.highest_unlocked(LevelManager.LEVEL_COUNT)
		resume = {}
	if not resume.is_empty() and int(resume.get("level", -1)) != n:
		resume = {}
	var s := GameScreen.new()
	s.setup_level(n, resume)
	_show(s)

func _show(screen: Screen) -> void:
	if current != null:
		current.snapshot_to_save()                 # keep unfinished progress when leaving
		Save.flush()
		current.queue_free()
	current = screen
	host.add_child(screen)
