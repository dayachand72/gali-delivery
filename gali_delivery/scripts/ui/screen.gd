class_name Screen
extends Control
## Base class for every full-screen page. The GameManager talks to the active
## screen only through these hooks.

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UIKit.theme()
	if not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	build()

func _on_language_changed() -> void:
	for c in get_children():
		c.queue_free()
	build()

## Create all child controls. Called on start and again after a language change.
func build() -> void:
	pass

## Android back button / Escape. Return true when handled.
func on_back() -> bool:
	return false

## Called when the app goes to the background or closes: store anything unfinished.
func snapshot_to_save() -> void:
	pass

func on_app_paused() -> void:
	pass
