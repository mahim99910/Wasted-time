extends Node3D

# City 4: walled town built from the Ultimate Fantasy RTS pack (same pack as City 3).
# Layout table below was generated from the top-down plan; edit rows to move things.
# Row = [group, node name, model path, x, z, yaw degrees, add box collider]
const ASSET_ROOT := "res://Ultimate_Fantasy_City_Assets_Organized/"
const BASE_SCALE := 6.0        # the scale the layout table below was written for
const MODEL_SCALE := 24.0      # BIG KNOB: building size. 6 = original size, 24 = 4x bigger
const K := MODEL_SCALE / BASE_SCALE   # positions are stretched by this too, so nothing overlaps
const FACE_OFFSET_DEG := 0.0   # if buildings face away from the centre, try 180
const GROUND_SIZE := 1600.0
const GATE_Z := 41.58 * K
const GATE_CLEAR_NAME := "WallTowers_Door_SecondAge"  # gate piece gets no collider

const LAYOUT := [
	["Walls", "Wall_N_0", "05_Fortifications/WallTowers_SecondAge.fbx", -35.64, -41.58, 0.0, 1],
	["Walls", "Wall_S_0", "05_Fortifications/WallTowers_SecondAge.fbx", -35.64, 41.58, 0.0, 1],
	["Walls", "Wall_E_0", "05_Fortifications/WallTowers_SecondAge.fbx", 41.58, -35.64, 90.0, 1],
	["Walls", "Wall_W_0", "05_Fortifications/WallTowers_SecondAge.fbx", -41.58, -35.64, 90.0, 1],
	["Walls", "Wall_N_1", "05_Fortifications/WallTowers_SecondAge.fbx", -23.76, -41.58, 0.0, 1],
	["Walls", "Wall_S_1", "05_Fortifications/WallTowers_SecondAge.fbx", -23.76, 41.58, 0.0, 1],
	["Walls", "Wall_E_1", "05_Fortifications/WallTowers_SecondAge.fbx", 41.58, -23.76, 90.0, 1],
	["Walls", "Wall_W_1", "05_Fortifications/WallTowers_SecondAge.fbx", -41.58, -23.76, 90.0, 1],
	["Walls", "Wall_N_2", "05_Fortifications/WallTowers_SecondAge.fbx", -11.88, -41.58, 0.0, 1],
	["Walls", "Wall_S_2", "05_Fortifications/WallTowers_SecondAge.fbx", -11.88, 41.58, 0.0, 1],
	["Walls", "Wall_E_2", "05_Fortifications/WallTowers_SecondAge.fbx", 41.58, -11.88, 90.0, 1],
	["Walls", "Wall_W_2", "05_Fortifications/WallTowers_SecondAge.fbx", -41.58, -11.88, 90.0, 1],
	["Walls", "Wall_N_3", "05_Fortifications/WallTowers_SecondAge.fbx", 0.00, -41.58, 0.0, 1],
	["Walls", "Wall_S_3", "05_Fortifications/WallTowers_Door_SecondAge.fbx", 0.00, 41.58, 0.0, 0],
	["Walls", "Wall_E_3", "05_Fortifications/WallTowers_SecondAge.fbx", 41.58, 0.00, 90.0, 1],
	["Walls", "Wall_W_3", "05_Fortifications/WallTowers_SecondAge.fbx", -41.58, 0.00, 90.0, 1],
	["Walls", "Wall_N_4", "05_Fortifications/WallTowers_SecondAge.fbx", 11.88, -41.58, 0.0, 1],
	["Walls", "Wall_S_4", "05_Fortifications/WallTowers_SecondAge.fbx", 11.88, 41.58, 0.0, 1],
	["Walls", "Wall_E_4", "05_Fortifications/WallTowers_SecondAge.fbx", 41.58, 11.88, 90.0, 1],
	["Walls", "Wall_W_4", "05_Fortifications/WallTowers_SecondAge.fbx", -41.58, 11.88, 90.0, 1],
	["Walls", "Wall_N_5", "05_Fortifications/WallTowers_SecondAge.fbx", 23.76, -41.58, 0.0, 1],
	["Walls", "Wall_S_5", "05_Fortifications/WallTowers_SecondAge.fbx", 23.76, 41.58, 0.0, 1],
	["Walls", "Wall_E_5", "05_Fortifications/WallTowers_SecondAge.fbx", 41.58, 23.76, 90.0, 1],
	["Walls", "Wall_W_5", "05_Fortifications/WallTowers_SecondAge.fbx", -41.58, 23.76, 90.0, 1],
	["Walls", "Wall_N_6", "05_Fortifications/WallTowers_SecondAge.fbx", 35.64, -41.58, 0.0, 1],
	["Walls", "Wall_S_6", "05_Fortifications/WallTowers_SecondAge.fbx", 35.64, 41.58, 0.0, 1],
	["Walls", "Wall_E_6", "05_Fortifications/WallTowers_SecondAge.fbx", 41.58, 35.64, 90.0, 1],
	["Walls", "Wall_W_6", "05_Fortifications/WallTowers_SecondAge.fbx", -41.58, 35.64, 90.0, 1],
	["Civic", "TownCenter_SecondAge_Level3", "02_Commercial_and_Civic/TownCenter_SecondAge_Level3.fbx", 0.00, 0.00, 0.0, 1],
	["Civic", "Market_SecondAge_Level3", "02_Commercial_and_Civic/Market_SecondAge_Level3.fbx", -25.20, 1.80, 94.1, 1],
	["Civic", "Market_SecondAge_Level2", "02_Commercial_and_Civic/Market_SecondAge_Level2.fbx", 25.20, 1.80, -94.1, 1],
	["Civic", "Storage_SecondAge_Level2", "02_Commercial_and_Civic/Storage_SecondAge_Level2.fbx", -29.40, -15.00, 63.0, 1],
	["Civic", "Storage_FirstAge_Level2", "02_Commercial_and_Civic/Storage_FirstAge_Level2.fbx", 29.40, -15.00, -63.0, 1],
	["Civic", "TowerHouse_SecondAge", "01_Residential/TowerHouse_SecondAge.fbx", 0.00, -28.80, 0.0, 1],
	["Military", "Barracks_SecondAge_Level3", "03_Military/Barracks_SecondAge_Level3.fbx", -26.40, -28.80, 42.5, 1],
	["Military", "Archery_SecondAge_Level3", "03_Military/Archery_SecondAge_Level3.fbx", 26.40, -28.80, -42.5, 1],
	["Military", "WatchTower_SecondAge_Level3", "03_Military/WatchTower_SecondAge_Level3.fbx", -11.40, 36.00, 162.4, 1],
	["Military", "WatchTower_SecondAge_Level3_2", "03_Military/WatchTower_SecondAge_Level3.fbx", 11.40, 36.00, -162.4, 1],
	["Residential", "Houses_SecondAge_1_Level2", "01_Residential/Houses_SecondAge_1_Level2.fbx", -30.00, 18.00, 121.0, 1],
	["Residential", "Houses_SecondAge_2_Level1", "01_Residential/Houses_SecondAge_2_Level1.fbx", -18.00, 18.00, 135.0, 1],
	["Residential", "Houses_SecondAge_3_Level2", "01_Residential/Houses_SecondAge_3_Level2.fbx", 18.00, 18.00, -135.0, 1],
	["Residential", "Houses_SecondAge_1_Level3", "01_Residential/Houses_SecondAge_1_Level3.fbx", 30.00, 18.00, -121.0, 1],
	["Residential", "Houses_SecondAge_3_Level1", "01_Residential/Houses_SecondAge_3_Level1.fbx", -30.00, 31.80, 136.7, 1],
	["Residential", "Houses_FirstAge_2_Level3", "01_Residential/Houses_FirstAge_2_Level3.fbx", -18.00, 31.80, 150.5, 1],
	["Residential", "Houses_FirstAge_1_Level3", "01_Residential/Houses_FirstAge_1_Level3.fbx", 18.00, 31.80, -150.5, 1],
	["Residential", "Houses_SecondAge_2_Level2", "01_Residential/Houses_SecondAge_2_Level2.fbx", 30.00, 31.80, -136.7, 1],
	["Residential", "Houses_FirstAge_1_Level2", "01_Residential/Houses_FirstAge_1_Level2.fbx", -13.80, -16.20, 40.4, 1],
	["Residential", "Houses_FirstAge_3_Level3", "01_Residential/Houses_FirstAge_3_Level3.fbx", 13.80, -16.20, -40.4, 1],
	["Farms", "Farm_SecondAge_Level3", "04_Farms_and_Industry/Farm_SecondAge_Level3.fbx", 63.60, 12.00, 270.0, 1],
	["Farms", "Farm_SecondAge_Level2", "04_Farms_and_Industry/Farm_SecondAge_Level2.fbx", 63.60, 30.00, 270.0, 1],
	["Farms", "Farm_Dirt_Level3", "04_Farms_and_Industry/Farm_Dirt_Level3.fbx", 63.60, -6.00, 270.0, 1],
	["Farms", "Windmill_SecondAge", "04_Farms_and_Industry/Windmill_SecondAge.fbx", 80.40, 19.20, 270.0, 1],
	["Industry", "Mine", "04_Farms_and_Industry/Mine.fbx", -66.00, -36.00, 90.0, 1],
	["Industry", "Resource_Gold_1", "06_Nature_and_Resources/Resource_Gold_1.fbx", -76.80, -27.60, 20.0, 0],
	["Industry", "Resource_Gold_2", "06_Nature_and_Resources/Resource_Gold_2.fbx", -74.40, -46.80, 140.0, 0],
	["Industry", "Resource_Gold_3", "06_Nature_and_Resources/Resource_Gold_3.fbx", -56.40, -48.00, 80.0, 0],
	["Industry", "Logs", "06_Nature_and_Resources/Logs.fbx", -55.80, 28.80, 15.0, 0],
	["Nature", "Resource_Tree_Group", "06_Nature_and_Resources/Resource_Tree_Group.fbx", -69.00, 18.00, 116.6, 0],
	["Nature", "Resource_Tree_Group", "06_Nature_and_Resources/Resource_Tree_Group.fbx", -69.00, 39.60, 54.3, 0],
	["Nature", "Resource_PineTree_Group", "06_Nature_and_Resources/Resource_PineTree_Group.fbx", -61.20, 61.20, 234.3, 0],
	["Nature", "Resource_PineTree_Group", "06_Nature_and_Resources/Resource_PineTree_Group.fbx", 62.40, 62.40, 26.1, 0],
	["Nature", "Resource_PineTree_Group", "06_Nature_and_Resources/Resource_PineTree_Group.fbx", -25.20, 70.80, 192.9, 0],
	["Nature", "Resource_PineTree_Group", "06_Nature_and_Resources/Resource_PineTree_Group.fbx", 31.20, 75.60, 131.6, 0],
	["Nature", "Resource_Tree_Group", "06_Nature_and_Resources/Resource_Tree_Group.fbx", -45.00, 78.00, 20.9, 0],
	["Nature", "Resource_Tree_Group_Cut", "06_Nature_and_Resources/Resource_Tree_Group_Cut.fbx", -57.60, 49.20, 182.7, 0],
	["Nature", "Resource_PineTree_Group_Cut", "06_Nature_and_Resources/Resource_PineTree_Group_Cut.fbx", 48.00, 54.00, 13.5, 0],
	["Nature", "Resource_Tree_Group", "06_Nature_and_Resources/Resource_Tree_Group.fbx", 87.00, -27.00, 156.1, 0],
	["Nature", "Resource_PineTree_Group", "06_Nature_and_Resources/Resource_PineTree_Group.fbx", 79.20, -48.00, 25.1, 0],
	["Nature", "Resource_Tree_Group", "06_Nature_and_Resources/Resource_Tree_Group.fbx", -84.00, 3.00, 32.7, 0],
	["Mountains", "Mountain_Group_1", "06_Nature_and_Resources/Mountain_Group_1.fbx", -90.00, -78.00, 152.8, 1],
	["Mountains", "Mountain_Group_2", "06_Nature_and_Resources/Mountain_Group_2.fbx", 0.00, -105.00, 297.7, 1],
	["Mountains", "MountainLarge_Single", "06_Nature_and_Resources/MountainLarge_Single.fbx", 51.00, -93.00, 44.6, 1],
	["Mountains", "Mountain_Single", "06_Nature_and_Resources/Mountain_Single.fbx", 90.00, -69.00, 80.4, 1],
	["Mountains", "Mountain_Single", "06_Nature_and_Resources/Mountain_Single.fbx", -45.00, -99.00, 225.9, 1],
	["Mountains", "MountainLarge_Single", "06_Nature_and_Resources/MountainLarge_Single.fbx", -114.00, -30.00, 341.2, 1],
	["Nature", "Resource_Rock_1", "06_Nature_and_Resources/Resource_Rock_1.fbx", -48.00, -57.00, 207.8, 0],
	["Nature", "Resource_Rock_2", "06_Nature_and_Resources/Resource_Rock_2.fbx", 54.00, -51.00, 142.8, 0],
	["Nature", "Resource_Rock_3", "06_Nature_and_Resources/Resource_Rock_3.fbx", 42.00, 48.00, 351.5, 0],
	["Nature", "Resource_Rock_1", "06_Nature_and_Resources/Resource_Rock_1.fbx", -39.00, 55.80, 16.8, 0],
	["Nature", "Rock", "06_Nature_and_Resources/Rock.fbx", 21.00, 57.00, 309.0, 0],
	["Nature", "Rock", "06_Nature_and_Resources/Rock.fbx", -15.00, 63.00, 104.3, 0],
	["Nature", "Rock", "06_Nature_and_Resources/Rock.fbx", 70.80, 46.80, 51.9, 0]
]

var _cache := {}

func spawn_z() -> float:
	return GATE_Z + 60.0 * K

func _ready() -> void:
	_build_ground()
	_build_roads()
	_build_buildings()
	visibility_changed.connect(_on_visibility_changed)
	call_deferred("_place_player")

func _on_visibility_changed() -> void:
	if visible:
		call_deferred("_place_player")

# Puts the player outside the south gate. Works with any version of main.gd.
func _place_player() -> void:
	if not is_inside_tree() or not visible:
		return
	var main_node := get_parent()
	if main_node == null:
		return
	var p = main_node.get("player")
	if p is CharacterBody3D:
		p.global_position = Vector3(0.0, 1.0, spawn_z())
		p.velocity = Vector3.ZERO
		p.set("yaw", 0.0)

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "City4Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(GROUND_SIZE, GROUND_SIZE)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.34, 0.25)
	mat.roughness = 1.0
	ground.material_override = mat
	add_child(ground)
	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(GROUND_SIZE, 0.5, GROUND_SIZE)
	shape.shape = box
	shape.position.y = -0.25
	body.add_child(shape)
	add_child(body)

func _add_road(road_name: String, at: Vector3, dims: Vector2, color: Color) -> void:
	var road := MeshInstance3D.new()
	road.name = road_name
	var mesh := PlaneMesh.new()
	mesh.size = dims
	road.mesh = mesh
	road.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	road.material_override = mat
	add_child(road)

func _build_roads() -> void:
	var stone := Color(0.40, 0.38, 0.33)
	# Gate road runs from outside the gate to the town centre plaza.
	_add_road("GateRoad", Vector3(0, 0.02, GATE_Z * 0.5 + 40.0 * K), Vector2(24, GATE_Z + 80.0 * K), stone)
	_add_road("CrossStreet", Vector3(0, 0.03, 0), Vector2(GATE_Z * 1.6, 20), Color(0.38, 0.36, 0.32))
	_add_road("TownPlaza", Vector3(0, 0.04, 0), Vector2(40 * K, 40 * K), Color(0.47, 0.44, 0.37))

func _load_model(path: String) -> PackedScene:
	if _cache.has(path):
		return _cache[path]
	var scene = load(ASSET_ROOT + path) as PackedScene
	_cache[path] = scene
	return scene

func _build_buildings() -> void:
	var groups := {}
	for row in LAYOUT:
		var group_name: String = row[0]
		if not groups.has(group_name):
			var holder := Node3D.new()
			holder.name = group_name
			add_child(holder)
			groups[group_name] = holder
		var scene := _load_model(row[2])
		if scene == null:
			push_warning("City 4 model missing: " + row[2])
			continue
		var inst := scene.instantiate() as Node3D
		if inst == null:
			continue
		inst.name = row[1]
		inst.position = Vector3(row[3] * K, 0.0, row[4] * K)
		inst.rotation.y = deg_to_rad(row[5] + FACE_OFFSET_DEG if row[0] != "Walls" else row[5])
		inst.scale = Vector3.ONE * MODEL_SCALE
		_no_shadow(inst)
		groups[group_name].add_child(inst)
		if int(row[6]) == 1 and not String(row[2]).contains(GATE_CLEAR_NAME):
			_add_box_collision(inst)

# Box collider measured from the real imported meshes, so it is correct for any model orientation.
func _add_box_collision(inst: Node3D) -> void:
	var bounds := _mesh_bounds(inst, Transform3D.IDENTITY)
	if bounds.size == Vector3.ZERO:
		return
	var body := StaticBody3D.new()
	body.name = "Collision"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = bounds.size
	shape.shape = box
	shape.position = bounds.get_center()
	body.add_child(shape)
	inst.add_child(body)

func _mesh_bounds(node: Node, xform: Transform3D) -> AABB:
	var result := AABB()
	var have := false
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		result = xform * (node as MeshInstance3D).mesh.get_aabb()
		have = true
	for child in node.get_children():
		if child is Node3D:
			var child_bounds := _mesh_bounds(child, xform * (child as Node3D).transform)
			if child_bounds.size != Vector3.ZERO:
				result = child_bounds if not have else result.merge(child_bounds)
				have = true
	return result

func _no_shadow(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_no_shadow(child)
