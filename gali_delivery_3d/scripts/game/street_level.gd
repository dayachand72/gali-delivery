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
	_add_sidewalks()
	_add_house_row(-1)
	_add_house_row(1)
	_add_props()
	_add_parked_vehicles()
	_add_pedestrians()

func _add_road() -> void:
	var road := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(12, 0.1, 74)
	road.mesh = mesh
	road.position = Vector3(0, 0.02, 0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3e3e3e")
	mat.roughness = 1.0
	road.material_override = mat
	add_child(road)

	for i in range(-6, 7):
		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.18, 0.11, 2.0)
		stripe.mesh = sm
		stripe.position = Vector3(0, 0.03, i * 5.0)
		var smat := StandardMaterial3D.new()
		smat.albedo_color = Color("d8c46a")
		stripe.material_override = smat
		add_child(stripe)

func _add_sidewalks() -> void:
	for side in [-1, 1]:
		var sw := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(4.2, 0.25, 74)
		sw.mesh = mesh
		sw.position = Vector3(side * 8.1, 0.12, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("8d99ae")
		mat.roughness = 1.0
		sw.material_override = mat
		add_child(sw)

func _add_house_row(side: int) -> void:
	var x := 11.2 * side
	var colors := [Color("d9c2a3"), Color("c9ada7"), Color("b7c4cf"), Color("e0b089")]
	for i in range(6):
		var z := -22.0 + i * 8.0
		var is_shop := i % 2 == 0
		if is_shop:
			_build_kirana_shop(Vector3(x, 0, z), colors[i % colors.size()], side)
		else:
			_build_house(Vector3(x, 0, z), colors[i % colors.size()], side)

func _build_house(pos: Vector3, base_color: Color, side: int) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	var h := 4.2
	var body := _mesh_box(Vector3(4.8, h, 5.0), Vector3(0, h / 2.0, 0), base_color)
	var roof := _mesh_box(Vector3(5.1, 0.35, 5.3), Vector3(0, h + 0.18, 0), Color("6b705c"))
	var door := _mesh_box(Vector3(0.9, 1.6, 0.08), Vector3(-0.8 * side, 0.8, -2.52 * side), Color("5d4037"))
	var win1 := _mesh_box(Vector3(0.8, 0.7, 0.08), Vector3(0.9 * side, 2.3, -2.52 * side), Color("a8dadc"))
	var win2 := _mesh_box(Vector3(0.8, 0.7, 0.08), Vector3(0.9 * side, 1.2, -2.52 * side), Color("a8dadc"))
	var balcony := _mesh_box(Vector3(2.0, 0.12, 0.8), Vector3(0.8 * side, 1.8, -2.9 * side), Color("7f8c8d"))
	var tank := _mesh_cylinder(0.35, 0.35, 0.5, Vector3(-1.2 * side, h + 0.55, 1.2), Color("457b9d"))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.8, h, 5.0)
	col.shape = shape
	col.position = Vector3(0, h / 2.0, 0)
	for n in [body, roof, door, win1, win2, balcony, tank, col]:
		b.add_child(n)
	buildings.add_child(b)

func _build_kirana_shop(pos: Vector3, base_color: Color, side: int) -> void:
	var b := StaticBody3D.new()
	b.position = pos
	var h := 3.6
	var body := _mesh_box(Vector3(5.0, h, 5.2), Vector3(0, h / 2.0, 0), base_color.darkened(0.05))
	var roof := _mesh_box(Vector3(5.3, 0.3, 5.5), Vector3(0, h + 0.15, 0), Color("495057"))
	var shutter := _mesh_box(Vector3(2.4, 2.0, 0.08), Vector3(0.0, 1.0, -2.62 * side), Color("adb5bd"))
	var awning := _mesh_box(Vector3(2.8, 0.08, 0.9), Vector3(0.0, 2.15, -3.05 * side), Color("e63946"))
	var sign := _mesh_box(Vector3(2.2, 0.5, 0.08), Vector3(0.0, 2.7, -2.62 * side), Color("f1faee"))
	var win := _mesh_box(Vector3(0.7, 0.6, 0.08), Vector3(1.7 * side, 2.0, -2.62 * side), Color("a8dadc"))
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.0, h, 5.2)
	col.shape = shape
	col.position = Vector3(0, h / 2.0, 0)
	for n in [body, roof, shutter, awning, sign, win, col]:
		b.add_child(n)
	buildings.add_child(b)

func _mesh_box(size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mi.material_override = mat
	return mi

func _mesh_cylinder(top_r: float, bottom_r: float, h: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_r
	mesh.bottom_radius = bottom_r
	mesh.height = h
	mesh.radial_segments = 10
	mi.mesh = mesh
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mi.material_override = mat
	return mi

func _add_props() -> void:
	# Poles and small barriers
	for z in [-20.0, -8.0, 4.0, 16.0]:
		for side in [-1, 1]:
			var pole := StaticBody3D.new()
			pole.position = Vector3(side * 6.6, 0, z)
			var pmesh := _mesh_cylinder(0.08, 0.08, 3.2, Vector3(0, 1.6, 0), Color("495057"))
			var lamp := _mesh_box(Vector3(0.5, 0.1, 0.2), Vector3(-side * 0.2, 3.1, 0), Color("ffe066"))
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(0.3, 3.2, 0.3)
			col.shape = shape
			col.position = Vector3(0, 1.6, 0)
			pole.add_child(pmesh)
			pole.add_child(lamp)
			pole.add_child(col)
			props.add_child(pole)
	for z in [-12.0, 2.0, 14.0]:
		for side in [-1, 1]:
			var barrier := StaticBody3D.new()
			barrier.position = Vector3(side * 5.8, 0, z)
			var mesh_i := _mesh_box(Vector3(0.3, 0.8, 2.4), Vector3(0, 0.4, 0), Color("f4a261"))
			var col := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = Vector3(0.3, 0.8, 2.4)
			col.shape = shape
			col.position = Vector3(0, 0.4, 0)
			barrier.add_child(mesh_i)
			barrier.add_child(col)
			props.add_child(barrier)

func _add_parked_vehicles() -> void:
	_spawn_parked_car(Vector3(-7.2, 0, -6), Color("457b9d"))
	_spawn_parked_car(Vector3(7.2, 0, 8), Color("e76f51"))

func _spawn_parked_car(pos: Vector3, color: Color) -> void:
	var car := StaticBody3D.new()
	car.position = pos
	var body := _mesh_box(Vector3(1.8, 0.55, 3.2), Vector3(0, 0.45, 0), color)
	var top := _mesh_box(Vector3(1.4, 0.45, 1.4), Vector3(0, 0.9, -0.1), Color("ced4da"))
	var w1 := _mesh_cylinder(0.28, 0.28, 0.18, Vector3(-0.85, 0.28, 1.0), Color("222222"))
	w1.rotation.z = PI / 2.0
	var w2 := _mesh_cylinder(0.28, 0.28, 0.18, Vector3(0.85, 0.28, 1.0), Color("222222"))
	w2.rotation.z = PI / 2.0
	var w3 := _mesh_cylinder(0.28, 0.28, 0.18, Vector3(-0.85, 0.28, -1.0), Color("222222"))
	w3.rotation.z = PI / 2.0
	var w4 := _mesh_cylinder(0.28, 0.28, 0.18, Vector3(0.85, 0.28, -1.0), Color("222222"))
	w4.rotation.z = PI / 2.0
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 1.0, 3.2)
	col.shape = shape
	col.position = Vector3(0, 0.55, 0)
	for n in [body, top, w1, w2, w3, w4, col]:
		car.add_child(n)
	props.add_child(car)

func _add_pedestrians() -> void:
	var spots := [Vector3(-6.7, 0, -14), Vector3(6.8, 0, -2), Vector3(-6.6, 0, 12)]
	var colors := [Color("ffbe0b"), Color("3a86ff"), Color("8338ec")]
	for i in range(spots.size()):
		var p := Node3D.new()
		p.position = spots[i]
		var body := _mesh_box(Vector3(0.35, 0.7, 0.25), Vector3(0, 0.85, 0), colors[i])
		var head := _mesh_box(Vector3(0.28, 0.28, 0.28), Vector3(0, 1.35, 0), Color("f1c27d"))
		var legs := _mesh_box(Vector3(0.32, 0.55, 0.22), Vector3(0, 0.28, 0), Color("2f3e46"))
		p.add_child(body)
		p.add_child(head)
		p.add_child(legs)
		props.add_child(p)

func _on_mission_completed() -> void:
	if hud_label:
		hud_label.text = "Delivery complete! M3D-2 prototype"
