extends Node3D
## M3D-2 graybox street level. Original primitive geometry only.

@onready var buildings: Node3D = $Buildings
@onready var props: Node3D = $Props
@onready var scooter: CharacterBody3D = $Scooter
@onready var mission: Node3D = $DeliveryMission
@onready var hud_label: Label = $HUD/StatusLabel

func _ready() -> void:
	_build_street()
	if mission.has_signal("mission_completed"):
		mission.mission_completed.connect(_on_mission_completed)
	if mission.has_method("setup"):
		mission.setup(scooter, hud_label)

func _build_street() -> void:
	_add_road()
	_add_building_row(Vector3(-8.5, 2.0, -18), 6, 6.5, Color("b56576"))
	_add_building_row(Vector3(8.5, 2.0, -18), 6, 6.5, Color("6d597a"))
	_add_props()

func _add_road() -> void:
	var road := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(10, 0.1, 70)
	road.mesh = mesh
	road.position = Vector3(0, 0.02, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("4a4a4a")
	mat.roughness = 1.0
	road.material_override = mat
	add_child(road)

	# Simple lane stripe
	var stripe := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.2, 0.11, 60)
	stripe.mesh = sm
	stripe.position = Vector3(0, 0.03, 0)
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color("e9c46a")
	stripe.material_override = smat
	add_child(stripe)

func _add_building_row(start: Vector3, count: int, spacing: float, color: Color) -> void:
	for i in range(count):
		var b := StaticBody3D.new()
		b.position = Vector3(start.x, 0, start.z + i * spacing)
		var h := 3.0 + float(i % 3) * 1.5
		var body := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(4.5, h, 4.0)
		body.mesh = mesh
		body.position = Vector3(0, h / 2.0, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color.lightened(float(i % 2) * 0.08)
		mat.roughness = 0.95
		body.material_override = mat
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = mesh.size
		col.shape = shape
		col.position = body.position
		b.add_child(body)
		b.add_child(col)
		buildings.add_child(b)

func _add_props() -> void:
	# Simple barriers near road edges
	for z in [-10.0, 0.0, 10.0]:
		for x in [-5.3, 5.3]:
			var barrier := StaticBody3D.new()
			barrier.position = Vector3(x, 0, z)
			var mesh_i := MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.3, 0.8, 2.5)
			mesh_i.mesh = mesh
			mesh_i.position = Vector3(0, 0.4, 0)
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("f4a261")
			mesh_i.material_override = mat
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = mesh.size
			col.shape = shape
			col.position = mesh_i.position
			barrier.add_child(mesh_i)
			barrier.add_child(col)
			props.add_child(barrier)

func _on_mission_completed() -> void:
	if hud_label:
		hud_label.text = "Delivery complete! M3D-2 prototype"
