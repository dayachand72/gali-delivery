extends Node
## M3D-2 entry point. Loads the playable graybox street level.

const STREET_SCENE := "res://scenes/StreetLevel.tscn"

func _ready() -> void:
	App3D.host = self
	var packed := load(STREET_SCENE) as PackedScene
	if packed:
		var level := packed.instantiate()
		add_child(level)
	else:
		push_warning("Main3D: StreetLevel missing, falling back to scaffold")
		App3D.show_scaffold()
