extends Node
## M3D-1 scaffold entry point. It mounts the scaffold screen only.
## No gameplay, driving, missions, or delivery systems are implemented here.

func _ready() -> void:
	App3D.host = self
	App3D.show_scaffold()
