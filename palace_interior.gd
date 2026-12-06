extends Node3D
# Interior instance for City 3. The main scene keeps the shared player alive
# and switches visibility between the exterior and this interior.

var _floor_mat: StandardMaterial3D
var _wall_mat: StandardMaterial3D
var _accent_mat: StandardMaterial3D
var _lamp_mat: StandardMaterial3D

func _ready() -> void:
	_build_materials()
	_build_rooms()
	_add_lighting()
	_add_exit_portal()
	_set_world_collision_layer(4)

func _build_materials() -> void:
	_floor_mat = StandardMaterial3D.new()
	_floor_mat.albedo_color = Color(0.24, 0.22, 0.26)
	_floor_mat.roughness = 0.35
	_floor_mat.metallic = 0.1
	_wall_mat = StandardMaterial3D.new()
	_wall_mat.albedo_color = Color(0.93, 0.90, 0.84)
	_wall_mat.roughness = 0.6
	_accent_mat = StandardMaterial3D.new()
	_accent_mat.albedo_color = Color(0.68, 0.18, 0.22)
	_accent_mat.roughness = 0.55
	_lamp_mat = StandardMaterial3D.new()
	_lamp_mat.albedo_color = Color(1.0, 0.82, 0.52)
	_lamp_mat.emission_enabled = true
	_lamp_mat.emission = Color(1.0, 0.72, 0.35)
	_lamp_mat.emission_energy_multiplier = 2.2

func _make_box(box_name: String, size: Vector3, pos: Vector3, mat: Material, solid: bool = true) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = box_name
	body.position = pos
	var mesh_node := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh_node.mesh = box_mesh
	mesh_node.material_override = mat
	body.add_child(mesh_node)
	if solid:
		var col_node := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		col_node.shape = box_shape
		body.add_child(col_node)
	add_child(body)
	return body

func _build_rooms() -> void:
	_make_box("PalaceFloor", Vector3(26.0, 1.0, 44.0), Vector3(0.0, -0.5, -4.0), _floor_mat)
	_make_box("WestWall", Vector3(1.2, 8.0, 44.0), Vector3(-13.6, 4.0, -4.0), _wall_mat)
	_make_box("EastWall", Vector3(1.2, 8.0, 44.0), Vector3(13.6, 4.0, -4.0), _wall_mat)
	_make_box("NorthWall", Vector3(28.4, 8.0, 1.2), Vector3(0.0, 4.0, -26.6), _wall_mat)
	# South wall is split into two sections, leaving a real, collision-free exit.
	_make_box("SouthWallLeft", Vector3(11.2, 8.0, 1.2), Vector3(-8.6, 4.0, 18.6), _wall_mat)
	_make_box("SouthWallRight", Vector3(11.2, 8.0, 1.2), Vector3(8.6, 4.0, 18.6), _wall_mat)
	_make_box("SouthWallHeader", Vector3(6.0, 3.0, 1.2), Vector3(0.0, 6.5, 18.6), _wall_mat)
	_make_box("RoyalRunner", Vector3(4.0, 0.05, 36.0), Vector3(0.0, 0.025, -4.0), _accent_mat, false)
	for z_pos in [-10.0, -2.0, 6.0]:
		_make_box("PillarL_%.0f" % z_pos, Vector3(1.4, 7.5, 1.4), Vector3(-6.5, 3.75, z_pos), _wall_mat)
		_make_box("PillarR_%.0f" % z_pos, Vector3(1.4, 7.5, 1.4), Vector3(6.5, 3.75, z_pos), _wall_mat)
	_make_box("InnerDais", Vector3(10.0, 0.8, 6.0), Vector3(0.0, 0.4, -20.0), _accent_mat)
	var foyer_spawn := Marker3D.new()
	foyer_spawn.name = "EntrySpawn"
	foyer_spawn.position = Vector3(0.0, 0.5, 14.0)
	add_child(foyer_spawn)

func _add_lighting() -> void:
	for z_pos in [10.0, -2.0, -16.0]:
		var lantern := _make_box("Lantern_%.0f" % z_pos, Vector3(0.6, 0.6, 0.6), Vector3(0.0, 4.5, z_pos), _lamp_mat, false)
		var light := OmniLight3D.new()
		light.position = Vector3(0.0, -0.4, 0.0)
		light.light_color = Color(1.0, 0.76, 0.42)
		light.light_energy = 2.0
		light.omni_range = 10.0
		light.shadow_enabled = false
		lantern.add_child(light)

func _add_exit_portal() -> void:
	var area := Area3D.new()
	area.name = "ExitToCity3"
	area.position = Vector3(0.0, 1.5, 17.0)
	area.set_script(load("res://portal_3d.gd"))
	area.set("destination_mode", "exterior")
	var shape_node := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.0, 3.0, 2.0)
	shape_node.shape = box
	area.add_child(shape_node)
	add_child(area)

func _set_world_collision_layer(layer_number: int) -> void:
	for child in get_children():
		if child is StaticBody3D:
			child.collision_layer = layer_number
			child.collision_mask = 0
