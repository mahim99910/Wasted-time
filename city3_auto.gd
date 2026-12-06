extends Node3D
# City 3 exterior: a pale-stone royal palace and a long formal avenue.
# Uses the shared player, camera, sky and day/night lighting from main.gd.

@export var avenue_length: float = 90.0
@export var avenue_width: float = 14.0

var _marble_mat: StandardMaterial3D
var _trim_mat: StandardMaterial3D
var _roof_mat: StandardMaterial3D
var _road_mat: StandardMaterial3D

func _ready() -> void:
	_setup_materials()
	_build_plaza_and_avenue()
	_build_palace_facade()
	_build_spawn_markers()
	_build_palace_portal()
	_set_world_collision_layer(2)

func _setup_materials() -> void:
	_marble_mat = StandardMaterial3D.new()
	_marble_mat.albedo_color = Color(0.92, 0.89, 0.82)
	_marble_mat.roughness = 0.55

	_trim_mat = StandardMaterial3D.new()
	_trim_mat.albedo_color = Color(0.22, 0.28, 0.36)
	_trim_mat.roughness = 0.45
	_trim_mat.metallic = 0.25

	_roof_mat = StandardMaterial3D.new()
	_roof_mat.albedo_color = Color(0.14, 0.34, 0.36)
	_roof_mat.roughness = 0.5

	_road_mat = StandardMaterial3D.new()
	_road_mat.albedo_color = Color(0.36, 0.35, 0.33)
	_road_mat.roughness = 0.85

func _add_box(name_str: String, size: Vector3, pos: Vector3, mat: Material, with_collision: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name_str
	body.position = pos
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh_inst.mesh = box
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	if with_collision:
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
	add_child(body)
	return body

func _add_cylinder(name_str: String, radius: float, height: float, pos: Vector3, mat: Material, with_collision: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = name_str
	body.position = pos
	var mesh_inst := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius * 1.06
	cyl.height = height
	mesh_inst.mesh = cyl
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)
	if with_collision:
		var col := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius * 1.03
		shape.height = height
		col.shape = shape
		body.add_child(col)
	add_child(body)
	return body

func _build_plaza_and_avenue() -> void:
	_add_box("GrandAvenue", Vector3(avenue_width, 0.4, avenue_length), Vector3(0, -0.2, 0), _road_mat)
	for i in range(-5, 6):
		var z_pos := float(i) * 8.0
		_add_cylinder("LeftCol_%d" % i, 0.65, 7.0, Vector3(-avenue_width * 0.5 - 2.5, 3.5, z_pos), _marble_mat)
		_add_cylinder("RightCol_%d" % i, 0.65, 7.0, Vector3(avenue_width * 0.5 + 2.5, 3.5, z_pos), _marble_mat)

func _build_palace_facade() -> void:
	var base_z := -avenue_length * 0.5 - 14.0
	_add_box("PalacePlinth1", Vector3(34.0, 1.2, 24.0), Vector3(0, 0.6, base_z), _marble_mat)
	_add_box("PalacePlinth2", Vector3(28.0, 1.2, 20.0), Vector3(0, 1.8, base_z), _trim_mat)
	_add_box("PalaceMainHall", Vector3(24.0, 11.0, 16.0), Vector3(0, 7.9, base_z), _marble_mat)
	_add_box("PalaceUpperTier", Vector3(14.0, 6.0, 10.0), Vector3(0, 16.4, base_z), _marble_mat)
	_add_cylinder("PalaceCentralDome", 5.5, 5.0, Vector3(0, 21.9, base_z), _roof_mat, false)
	# Broad, solid stair treads rise from the avenue to the palace plinth.
	for i in range(8):
		var z := -39.5 - float(i) * 1.0
		var y := 0.28 + float(i) * 0.15
		_add_box("PalaceEntranceStep_%02d" % i, Vector3(18.0, 0.56, 1.18), Vector3(0.0, y, z), _marble_mat)
	_add_box("PalaceEntranceLanding", Vector3(18.0, 0.45, 3.0), Vector3(0.0, 1.32, -47.0), _marble_mat)

func _build_spawn_markers() -> void:
	var menu_spawn := Marker3D.new()
	menu_spawn.name = "MenuSpawn"
	menu_spawn.position = Vector3(0.0, 1.0, 25.0)
	add_child(menu_spawn)
	var door_spawn := Marker3D.new()
	door_spawn.name = "PalaceDoorSpawn"
	door_spawn.position = Vector3(0.0, 2.0, -40.0)
	add_child(door_spawn)

func _build_palace_portal() -> void:
	var area := Area3D.new()
	area.name = "EnterPalaceInterior"
	area.position = Vector3(0.0, 2.0, -45.5)
	area.set_script(load("res://portal_3d.gd"))
	area.set("destination_mode", "interior")
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(5.0, 4.0, 3.0)
	shape_node.shape = shape
	area.add_child(shape_node)
	add_child(area)

func _set_world_collision_layer(layer_number: int) -> void:
	for child in get_children():
		if child is StaticBody3D:
			child.collision_layer = layer_number
			child.collision_mask = 0
