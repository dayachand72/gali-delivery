extends Node
## App3D (autoload): minimal 3D host/scaffold fallback.
## M3D-1 scaffold remains available; M3D-2 uses StreetLevel as main scene.

const SCAFFOLD_SCRIPT := "res://scripts/core/scaffold_screen.gd"

var host: Node
var current: Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func show_scaffold() -> void:
	if host == null:
		push_warning("App3D: host is not set")
		return
	if current != null:
		current.queue_free()
		current = null
	var script := load(SCAFFOLD_SCRIPT) as GDScript
	if script == null:
		push_warning("App3D: scaffold script missing")
		return
	var node: Object = script.new()
	if node is Control:
		current = node as Control
		host.add_child(current)
	else:
		push_warning("App3D: scaffold script did not create a Control")
		node.free()
