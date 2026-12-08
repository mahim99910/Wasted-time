extends Node3D

# City 3: independent medieval settlement. The palace is a small edge-district
# landmark, not the centre of the town. All building models come from the
# uploaded Ultimate Fantasy RTS pack.
const CITY_SIZE := 1000.0
const WALL_LINE := 480.0
const SEGMENT_LENGTH := 10.5
const WALL_HEIGHT := 16.8
const WALL_THICKNESS := 4.28
const WALL_SCALE := Vector3(5.0, 18.0, 2.2)
const SEGMENTS_PER_SIDE := 92
const GATE_LEFT_INDEX := 45
const GATE_RIGHT_INDEX := 46

const WALL_SCENE: PackedScene = preload("res://Castle by Quaternius - opTOmcN3o9.glb")
const PALACE_SCENE: PackedScene = preload("res://Palace by Poly by Google - f5wb0x6Qk3j.glb")
const PALACE_GROUND_OFFSET := 0.282

const ASSET_ROOT := "res://Ultimate_Fantasy_City_Assets_Organized/"
const CITY3_ASSET_BUNDLE := [
	preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_FirstAge_1_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_FirstAge_2_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_FirstAge_3_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_SecondAge_1_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/TowerHouse_FirstAge.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/02_Commercial_and_Civic/Market_FirstAge_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/02_Commercial_and_Civic/Market_SecondAge_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/02_Commercial_and_Civic/TownCenter_SecondAge_Level1.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/02_Commercial_and_Civic/Storage_SecondAge_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/03_Military/Barracks_SecondAge_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/03_Military/Archery_SecondAge_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/03_Military/WatchTower_SecondAge_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/04_Farms_and_Industry/Farm_SecondAge_Level2.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/04_Farms_and_Industry/Windmill_SecondAge.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/04_Farms_and_Industry/Mine.fbx"),
	preload("res://Ultimate_Fantasy_City_Assets_Organized/05_Fortifications/WallTowers_SecondAge.fbx")
]
const HOUSE_A: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_FirstAge_1_Level2.fbx")
const HOUSE_B: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_FirstAge_2_Level2.fbx")
const HOUSE_C: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_FirstAge_3_Level2.fbx")
const HOUSE_D: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_SecondAge_1_Level2.fbx")
const TOWER_HOUSE: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/TowerHouse_FirstAge.fbx")
const MARKET_A: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/02_Commercial_and_Civic/Market_FirstAge_Level2.fbx")
const MARKET_B: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/02_Commercial_and_Civic/Market_SecondAge_Level2.fbx")
const TOWN_CENTER: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/02_Commercial_and_Civic/TownCenter_SecondAge_Level1.fbx")
const STORAGE: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/02_Commercial_and_Civic/Storage_SecondAge_Level2.fbx")
const BARRACKS: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/03_Military/Barracks_SecondAge_Level2.fbx")
const ARCHERY: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/03_Military/Archery_SecondAge_Level2.fbx")
const WATCHTOWER: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/03_Military/WatchTower_SecondAge_Level2.fbx")
const FARM: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/04_Farms_and_Industry/Farm_SecondAge_Level2.fbx")
const WINDMILL: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/04_Farms_and_Industry/Windmill_SecondAge.fbx")
const MINE: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/04_Farms_and_Industry/Mine.fbx")
const WALL_TOWER: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/05_Fortifications/WallTowers_SecondAge.fbx")

func _ready() -> void:
	_build_ground()
	_build_roads_and_squares()
	_build_city_districts()
	_build_edge_palace()
	_build_perimeter()

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "City3Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(CITY_SIZE, CITY_SIZE)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.27, 0.31, 0.27)
	mat.roughness = 1.0
	ground.material_override = mat
	add_child(ground)

	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(CITY_SIZE, 0.5, CITY_SIZE)
	shape.shape = box
	shape.position.y = -0.25
	body.add_child(shape)
	add_child(body)

func _add_road(name: String, at: Vector3, dimensions: Vector2, color: Color) -> void:
	var road := MeshInstance3D.new()
	road.name = name
	var mesh := PlaneMesh.new()
	mesh.size = dimensions
	road.mesh = mesh
	road.position = at
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 1.0
	road.material_override = mat
	add_child(road)

func _build_roads_and_squares() -> void:
	# Main east-west avenue preserves the existing City 3 player spawn at (-275, 0).
	_add_road("MainStoneAvenue", Vector3(0, 0.012, 0), Vector2(850, 20), Color(0.34, 0.33, 0.30))
	_add_road("NorthSouthAvenue", Vector3(0, 0.014, 0), Vector2(20, 820), Color(0.34, 0.33, 0.30))
	_add_road("WestResidentialStreet", Vector3(-205, 0.016, 0), Vector2(14, 650), Color(0.38, 0.36, 0.32))
	_add_road("EastResidentialStreet", Vector3(205, 0.016, 0), Vector2(14, 650), Color(0.38, 0.36, 0.32))
	_add_road("NorthResidentialStreet", Vector3(0, 0.016, -205), Vector2(650, 14), Color(0.38, 0.36, 0.32))
	_add_road("SouthResidentialStreet", Vector3(0, 0.016, 205), Vector2(650, 14), Color(0.38, 0.36, 0.32))
	_add_road("MarketPlaza", Vector3(0, 0.025, 0), Vector2(92, 92), Color(0.46, 0.43, 0.36))
	_add_road("MilitaryYard", Vector3(285, 0.02, 190), Vector2(100, 82), Color(0.39, 0.37, 0.33))
	_add_road("FarmTrack", Vector3(-320, 0.018, 285), Vector2(230, 12), Color(0.40, 0.36, 0.29))

func _build_city_districts() -> void:
	# Civic and trading square, deliberately central to the town rather than the palace.
	_add_asset(TOWN_CENTER, Vector3(0, 0, -58), 4.5, 0.0, "CivicTownCenter")
	_add_asset(MARKET_A, Vector3(-62, 0, -12), 3.5, PI * 0.5, "WestMarket")
	_add_asset(MARKET_B, Vector3(62, 0, 12), 3.5, -PI * 0.5, "EastMarket")
	_add_asset(STORAGE, Vector3(105, 0, -85), 3.0, 0.0, "MarketStorage")

	# Residential quarters: varied house silhouettes on both sides of the avenues.
	var homes := [
		[HOUSE_A, Vector3(-150, 0, -105), 0.0], [HOUSE_B, Vector3(-235, 0, -105), 0.0],
		[HOUSE_C, Vector3(-150, 0, -175), PI], [HOUSE_D, Vector3(-235, 0, -175), PI],
		[TOWER_HOUSE, Vector3(-145, 0, 105), 0.0], [HOUSE_B, Vector3(-235, 0, 105), 0.0],
		[HOUSE_D, Vector3(-145, 0, 175), PI], [HOUSE_A, Vector3(-235, 0, 175), PI],
		[HOUSE_C, Vector3(145, 0, -105), 0.0], [HOUSE_A, Vector3(235, 0, -105), 0.0],
		[HOUSE_D, Vector3(145, 0, -175), PI], [TOWER_HOUSE, Vector3(235, 0, -175), PI],
		[HOUSE_B, Vector3(145, 0, 105), 0.0], [HOUSE_C, Vector3(235, 0, 105), 0.0],
		[HOUSE_A, Vector3(145, 0, 175), PI], [HOUSE_D, Vector3(235, 0, 175), PI],
		[HOUSE_B, Vector3(-70, 0, -285), 0.0], [HOUSE_C, Vector3(25, 0, -285), 0.0],
		[HOUSE_A, Vector3(115, 0, -285), 0.0], [HOUSE_D, Vector3(-70, 0, 285), PI],
		[HOUSE_B, Vector3(25, 0, 285), PI], [HOUSE_C, Vector3(115, 0, 285), PI]
	]
	for i in range(homes.size()):
		var entry: Array = homes[i]
		_add_asset(entry[0] as PackedScene, entry[1], 3.5, float(entry[2]), "House_%02d" % i)

	# Military quarter on the north-east side, separated from the market square.
	_add_asset(BARRACKS, Vector3(285, 0, 145), 4.0, PI, "Barracks")
	_add_asset(ARCHERY, Vector3(355, 0, 205), 3.5, PI, "ArcheryRange")
	_add_asset(WATCHTOWER, Vector3(250, 0, 245), 3.5, 0.0, "MilitaryWatchtower")
	_add_asset(WALL_TOWER, Vector3(385, 0, 120), 3.0, 0.0, "QuarterGateTower")

	# Working outskirts: farms, mill and mine occupy the south-west edge.
	_add_asset(FARM, Vector3(-350, 0, 300), 3.5, 0.0, "Farmstead")
	_add_asset(FARM, Vector3(-245, 0, 350), 3.5, PI * 0.5, "OuterFarm")
	_add_asset(WINDMILL, Vector3(-390, 0, 210), 3.5, 0.0, "Windmill")
	_add_asset(MINE, Vector3(-405, 0, 365), 3.5, 0.0, "Mine")
	_add_asset(STORAGE, Vector3(-285, 0, 255), 3.0, 0.0, "FarmStorage")

func _add_asset(packed: PackedScene, at: Vector3, scale_factor: float, turn: float, node_name: String) -> void:
	if packed == null:
		push_warning("City 3 model resource is missing: " + node_name)
		return
	var instance := packed.instantiate() as Node3D
	if instance == null:
		push_warning("City 3 model root is not Node3D: " + relative_path)
		return
	instance.name = node_name
	instance.position = at
	instance.rotation.y = turn
	instance.scale = Vector3.ONE * scale_factor
	_add_no_shadow(instance)
	add_child(instance)

func _build_edge_palace() -> void:
	# Palace is deliberately at the far south-east corner, away from the town centre.
	var palace := PALACE_SCENE.instantiate() as Node3D
	palace.name = "City3Palace_EdgeDistrict"
	palace.position = Vector3(365.0, PALACE_GROUND_OFFSET * 4.0, -365.0)
	palace.scale = Vector3(4.0, 4.0, 4.0)
	_add_no_shadow(palace)
	add_child(palace)
	_add_palace_collision(palace)

func _add_palace_collision(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		node.create_trimesh_collision()
	for child in node.get_children():
		_add_palace_collision(child)

func _build_perimeter() -> void:
	for i in range(SEGMENTS_PER_SIDE):
		var offset := -WALL_LINE + SEGMENT_LENGTH * 0.5 + float(i) * SEGMENT_LENGTH
		if i != GATE_LEFT_INDEX and i != GATE_RIGHT_INDEX:
			_add_wall_segment(Vector3(offset, 0.0, -WALL_LINE), 0.0, "FrontWall_%02d" % i)
		_add_wall_segment(Vector3(offset, 0.0, WALL_LINE), 0.0, "RearWall_%02d" % i)
		_add_wall_segment(Vector3(-WALL_LINE, 0.0, offset), PI * 0.5, "LeftWall_%02d" % i)
		_add_wall_segment(Vector3(WALL_LINE, 0.0, offset), PI * 0.5, "RightWall_%02d" % i)

func _add_wall_segment(at: Vector3, turn: float, node_name: String) -> void:
	var visual := WALL_SCENE.instantiate() as Node3D
	visual.name = node_name
	visual.position = at
	visual.rotation.y = turn
	visual.scale = WALL_SCALE
	_add_no_shadow(visual)
	add_child(visual)

	var collider := StaticBody3D.new()
	collider.name = node_name + "_Collision"
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SEGMENT_LENGTH + 0.12, WALL_HEIGHT, WALL_THICKNESS + 0.12)
	collision.shape = box
	collision.position.y = WALL_HEIGHT * 0.5
	collider.add_child(collision)
	collider.position = at
	collider.rotation.y = turn
	add_child(collider)

func _add_no_shadow(node: Node) -> void:
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_add_no_shadow(child)
