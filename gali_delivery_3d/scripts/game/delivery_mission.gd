extends Node3D
## Simple one-destination delivery mission for M3D-2.

signal mission_completed

@export var destination: Vector3 = Vector3(0, 0.5, -20)

var _scooter: Node3D
var _hud_label: Label
var _completed := false
@onready var marker: Area3D = $DestinationMarker

func setup(scooter: Node3D, hud_label: Label) -> void:
	_scooter = scooter
	_hud_label = hud_label
	_build_marker()
	marker.global_position = destination
	marker.body_entered.connect(_on_body_entered)
	_update_hud()

func _build_marker() -> void:
	# Visible marker: cylinder + collision
	var mesh_i := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.2
	mesh.bottom_radius = 1.2
	mesh.height = 0.2
	mesh_i.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffd166")
	mat.emission_enabled = true
	mat.emission = Color("ffd166")
	mat.emission_energy_multiplier = 0.6
	mesh_i.material_override = mat
	marker.add_child(mesh_i)

	var pole := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.08
	pm.bottom_radius = 0.08
	pm.height = 2.2
	pole.mesh = pm
	pole.position = Vector3(0, 1.2, 0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("ef476f")
	pole.material_override = pmat
	marker.add_child(pole)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.5
	shape.height = 2.5
	col.shape = shape
	col.position = Vector3(0, 1.0, 0)
	marker.add_child(col)

func _process(_delta: float) -> void:
	if not _completed:
		_update_hud()

func _update_hud() -> void:
	if _hud_label == null or _scooter == null:
		return
	var dist := _scooter.global_position.distance_to(marker.global_position)
	var speed_txt := ""
	if _scooter.has_method("get_speed_kmh"):
		speed_txt = " | %.0f km/h" % _scooter.get_speed_kmh()
	_hud_label.text = "Deliver to marker: %.1fm%s" % [dist, speed_txt]

func _on_body_entered(body: Node) -> void:
	if _completed:
		return
	if body == _scooter:
		_completed = true
		if _hud_label:
			_hud_label.text = "Delivery complete! M3D-2 prototype"
		mission_completed.emit()
