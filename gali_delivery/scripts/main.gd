extends Node
## Entry point: tells the GameManager where to put screens, then shows the menu.

func _ready() -> void:
	Game.host = self
	Audio.apply_settings()
	Game.go("menu")
