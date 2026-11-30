extends Node
## SaveSystem (autoload "Save")
## Local, offline persistence in user://. Writes go to a temp file first and the
## previous good save is kept as a .bak, so a crash or power-off while saving
## cannot destroy the player's progress.

signal changed

const SAVE_PATH := "user://gali_save.json"
const TMP_PATH := "user://gali_save.tmp"
const BAK_PATH := "user://gali_save.bak"
const VERSION := 1

var data: Dictionary = {}

func _ready() -> void:
	load_game()

func _default() -> Dictionary:
	return {
		"version": VERSION,
		"coins": 0,
		"stars": {},          # "level number" -> best stars (0-3)
		"engine": 0,          # upgrade levels
		"bumper": 0,
		"lang": "en",
		"sfx": true,
		"music": true,
		"volume": 0.8,
		"tutorial_seen": {},  # hint key -> true
		"resume": {},         # snapshot of an unfinished level ({} = none)
	}

## Reads the save file. Falls back to the backup, then to defaults.
func load_game() -> void:
	data = _default()
	for path in [SAVE_PATH, BAK_PATH]:
		var parsed = _read_json(path)
		if parsed is Dictionary:
			for k in parsed.keys():
				data[k] = parsed[k]
			return

func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var text := f.get_as_text()
	f.close()
	return JSON.parse_string(text)   # null when the file is corrupt

## Writes the save atomically. Returns true on success.
func flush() -> bool:
	var f := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Save: cannot open temp file")
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	var d := DirAccess.open("user://")
	if d == null:
		return false
	if FileAccess.file_exists(SAVE_PATH):
		d.copy(SAVE_PATH, BAK_PATH)
		d.remove(SAVE_PATH)
	var err := d.rename(TMP_PATH, SAVE_PATH)
	if err != OK:
		push_warning("Save: rename failed (%d)" % err)
		return false
	return true

func reset_all() -> void:
	var keep_lang = data.get("lang", "en")
	data = _default()
	data["lang"] = keep_lang
	flush()
	changed.emit()

# ---------------------------------------------------------------- progress ---
func get_stars(level: int) -> int:
	return int(data["stars"].get(str(level), 0))

## Keeps only the best result for a level.
func set_stars(level: int, stars: int) -> void:
	if stars > get_stars(level):
		data["stars"][str(level)] = stars

## Level 1 is always open; every other level needs >= 1 star on the previous one.
func is_unlocked(level: int) -> bool:
	return level <= 1 or get_stars(level - 1) >= 1

func total_stars() -> int:
	var s := 0
	for k in data["stars"].keys():
		s += int(data["stars"][k])
	return s

func highest_unlocked(max_level: int) -> int:
	var h := 1
	for n in range(1, max_level + 1):
		if is_unlocked(n):
			h = n
	return h

func add_coins(n: int) -> void:
	data["coins"] = int(data["coins"]) + n
	changed.emit()

func spend_coins(n: int) -> bool:
	if int(data["coins"]) < n:
		return false
	data["coins"] = int(data["coins"]) - n
	changed.emit()
	return true

func coins() -> int:
	return int(data["coins"])

func has_resume() -> bool:
	return not (data.get("resume", {}) as Dictionary).is_empty()

func clear_resume() -> void:
	data["resume"] = {}
