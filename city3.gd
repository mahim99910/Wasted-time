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
	preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_FirstAge_1_Level2.fbx"),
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
const HOUSE_C: PackedScene = preload("res://Ultimate_Fantasy_City_Assets_Organized/01_Residential/Houses_FirstAge_1_Level2.fbx")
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
	_build_street_details()
	_build_edge_palace()
	_build_perimeter()
	_build_interactive_gate()

func _process(_delta: float) -> void:
	# The player is created by Main and remains outside the City3 scene.
	# Reacquire it if City3 is loaded/re-enabled after switching cities.
	if not is_instance_valid(_gate_player):
		_gate_player = get_tree().root.find_child("Player", true, false) as CharacterBody3D
	if is_instance_valid(_gate_player) and is_instance_valid(_gate_button):
		var gate_center_x := 3.0
		var distance := Vector2(_gate_player.global_position.x - gate_center_x, _gate_player.global_position.z + WALL_LINE).length()
		# A slightly wider approach range makes the touch control appear before
		# the player is pressed against the gate.
		var in_range := distance <= 32.0
		_gate_button.visible = in_range
		_gate_button.disabled = not in_range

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
	# Continuous avenues and secondary streets form a readable grid. Buildings
	# are placed only in the blocks between these road corridors.
	_add_road("MainEastWestAvenue", Vector3(0, 0.012, 0), Vector2(920, 20), Color(0.34, 0.33, 0.30))
	_add_road("MainNorthSouthAvenue", Vector3(0, 0.014, 0), Vector2(20, 920), Color(0.34, 0.33, 0.30))
	_add_road("WestResidentialStreet", Vector3(-205, 0.016, 0), Vector2(14, 920), Color(0.38, 0.36, 0.32))
	_add_road("EastResidentialStreet", Vector3(205, 0.016, 0), Vector2(14, 920), Color(0.38, 0.36, 0.32))
	_add_road("NorthResidentialStreet", Vector3(0, 0.016, -205), Vector2(920, 14), Color(0.38, 0.36, 0.32))
	_add_road("SouthResidentialStreet", Vector3(0, 0.016, 205), Vector2(920, 14), Color(0.38, 0.36, 0.32))
	# The spawn-side lane connects the existing player start to the avenue.
	_add_road("SpawnResidentialLane", Vector3(-275, 0.018, 0), Vector2(14, 920), Color(0.38, 0.36, 0.32))
	_add_road("MarketPlaza", Vector3(85, 0.025, 80), Vector2(72, 72), Color(0.46, 0.43, 0.36))
	_add_road("MilitaryYard", Vector3(330, 0.02, 300), Vector2(100, 82), Color(0.39, 0.37, 0.33))
	_add_road("FarmTrack", Vector3(-365, 0.018, 330), Vector2(180, 12), Color(0.40, 0.36, 0.29))

func _build_city_districts() -> void:
	# Each building is assigned to a plot set back from the road edges.
	# Plot spacing leaves walking access around the buildings and preserves
	# the existing player spawn at (-275, 0, 0).
	_build_town_hall(Vector3(85, 0, -95), 2.15)
	_build_market(Vector3(105, 0, 105), 1.8)
	_build_market(Vector3(105, 0, 35), 1.8)
	_build_town_hall(Vector3(-350, 0, -315), 2.0)
	_build_barracks(Vector3(335, 0, 285))
	_build_watch_post(Vector3(405, 0, 345))
	_build_farmstead(Vector3(-365, 0, 270))
	_build_windmill(Vector3(-420, 0, 385))
	_build_storage_shed(Vector3(-330, 0, 365))
	var homes := [
		# West residential plots around the spawn lane; none sit on the lane.
		Vector3(-355, 0, -105), Vector3(-355, 0, -165),
		Vector3(-355, 0, 75), Vector3(-355, 0, 145),
		Vector3(-355, 0, 215),
		# North-west inner block, set between the west and central streets.
		Vector3(-125, 0, -285), Vector3(-65, 0, -285),
		Vector3(-125, 0, -345), Vector3(-65, 0, -345),
		# North-east residential plots.
		Vector3(70, 0, -285), Vector3(140, 0, -285),
		Vector3(70, 0, -350), Vector3(140, 0, -350),
		Vector3(280, 0, -125), Vector3(350, 0, -125),
		# South-east residential plots, clear of the military compound.
		Vector3(70, 0, 285), Vector3(140, 0, 285),
		Vector3(70, 0, 365), Vector3(145, 0, 365),
		Vector3(275, 0, 115), Vector3(350, 0, 115),
		# South-west plots near, but not on, the farm access track.
		Vector3(-125, 0, 285), Vector3(-65, 0, 285)
	]
	for i in range(homes.size()):
		var house_scale := 1.75 + float(i % 3) * 0.08
		_build_timber_house(homes[i], house_scale, i % 4)
		(get_child(get_child_count() - 1) as Node3D).name = "House_%02d" % i

func _build_street_details() -> void:
	# Low-cost decorative street furniture: no real-time lights or particles.
	# Lamps sit just outside the main road edges and avoid the cross-street junctions.
	for z in [-360.0, -300.0, -120.0, 120.0, 300.0, 360.0]:
		_build_street_lamp(Vector3(-13.0, 0.0, z), "WestAvenueLamp")
		_build_street_lamp(Vector3(13.0, 0.0, z), "EastAvenueLamp")
	for x in [-360.0, -300.0, -120.0, 120.0, 300.0, 360.0]:
		_build_street_lamp(Vector3(x, 0.0, -13.0), "NorthAvenueLamp")
		_build_street_lamp(Vector3(x, 0.0, 13.0), "SouthAvenueLamp")

	# A stone well gives the market square a clear focal point without
	# blocking the stall rows or the main walking routes.
	_build_market_well(Vector3(50.0, 0.0, 80.0))
	_build_district_sign(Vector3(-230.0, 0.0, -20.0), "RESIDENTIAL")
	_build_district_sign(Vector3(30.0, 0.0, 30.0), "MARKET")
	_build_district_sign(Vector3(300.0, 0.0, 235.0), "GARRISON")
	_build_district_sign(Vector3(-300.0, 0.0, 245.0), "FARMLANDS")


func _build_street_lamp(at: Vector3, node_name: String) -> void:
	var root := Node3D.new()
	root.name = node_name
	root.position = at
	add_child(root)
	var iron := _mat(Color(0.12, 0.14, 0.16))
	var brass := _mat(Color(0.62, 0.43, 0.19))
	var glow := _mat(Color(1.0, 0.67, 0.25), 0.45)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.42, 0.12)
	glow.emission_energy_multiplier = 1.15

	var pole := MeshInstance3D.new()
	pole.name = "IronLampPost"
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.16
	pole_mesh.bottom_radius = 0.24
	pole_mesh.height = 5.4
	pole.mesh = pole_mesh
	pole.material_override = iron
	pole.position.y = 2.7
	root.add_child(pole)
	_add_box(root, "LampBase", Vector3(0.8, 0.25, 0.8), Vector3(0.0, 0.16, 0.0), brass)
	_add_box(root, "LanternFrame", Vector3(1.0, 1.0, 1.0), Vector3(0.0, 5.65, 0.0), iron)
	_add_box(root, "LanternGlass", Vector3(0.66, 0.68, 0.66), Vector3(0.0, 5.65, 0.0), glow)
	_add_box(root, "LanternCap", Vector3(1.25, 0.18, 1.25), Vector3(0.0, 6.24, 0.0), brass)
	var body := StaticBody3D.new()
	body.name = "LampCollision"
	var shape := CollisionShape3D.new()
	var cylinder := CylinderShape3D.new()
	cylinder.radius = 0.28
	cylinder.height = 5.5
	shape.shape = cylinder
	shape.position.y = 2.75
	body.add_child(shape)
	root.add_child(body)


func _build_market_well(at: Vector3) -> void:
	var root := Node3D.new()
	root.name = "MarketStoneWell"
	root.position = at
	add_child(root)
	var stone := _mat(Color(0.48, 0.45, 0.39))
	var water := _mat(Color(0.12, 0.31, 0.38), 0.22)
	var base := MeshInstance3D.new()
	base.name = "StoneWellRim"
	var rim_mesh := CylinderMesh.new()
	rim_mesh.top_radius = 3.8
	rim_mesh.bottom_radius = 4.2
	rim_mesh.height = 1.25
	base.mesh = rim_mesh
	base.material_override = stone
	base.position.y = 0.625
	root.add_child(base)
	var water_surface := MeshInstance3D.new()
	water_surface.name = "WellWater"
	var water_mesh := CylinderMesh.new()
	water_mesh.top_radius = 3.25
	water_mesh.bottom_radius = 3.25
	water_mesh.height = 0.08
	water_surface.mesh = water_mesh
	water_surface.material_override = water
	water_surface.position.y = 1.12
	root.add_child(water_surface)
	var body := StaticBody3D.new()
	body.name = "WellCollision"
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 4.0
	shape.height = 1.25
	collision.shape = shape
	collision.position.y = 0.625
	body.add_child(collision)
	root.add_child(body)


func _build_district_sign(at: Vector3, label_text: String) -> void:
	var root := Node3D.new()
	root.name = "DistrictSign_" + label_text.to_lower()
	root.position = at
	add_child(root)
	var wood := _mat(Color(0.25, 0.14, 0.075))
	var lettering := _mat(Color(0.88, 0.72, 0.43))
	_add_box(root, "SignPost", Vector3(0.35, 3.6, 0.35), Vector3(0.0, 1.8, 0.0), wood)
	_add_box(root, "SignBoard", Vector3(5.8, 1.45, 0.28), Vector3(0.0, 3.45, 0.0), wood)
	var label := Label3D.new()
	label.name = "DistrictName"
	label.text = label_text
	label.font_size = 48
	label.pixel_size = 0.012
	label.modulate = Color(0.96, 0.83, 0.58)
	label.position = Vector3(0.0, 3.45, 0.17)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	root.add_child(label)
	var body := StaticBody3D.new()
	body.name = "SignCollision"
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.5, 3.6, 0.5)
	collision.shape = shape
	collision.position.y = 1.8
	body.add_child(collision)
	root.add_child(body)


func _mat(color: Color, roughness: float = 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _add_box(parent: Node3D, node_name: String, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.material_override = material
	item.position = at
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
	return item

func _add_wall_collision(body: StaticBody3D, size: Vector3, at: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = at
	body.add_child(cs)

func _add_gable_panel(parent: Node3D, node_name: String, z_pos: float, material: Material) -> void:
	var mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-5.0, 6.15, 0.0), Vector3(5.0, 6.15, 0.0), Vector3(0.0, 10.0, 0.0)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var panel := MeshInstance3D.new()
	panel.name = node_name
	panel.mesh = mesh
	panel.material_override = material
	panel.position.z = z_pos
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(panel)

func _add_box_collision(parent: Node3D, node_name: String, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = node_name + "_Collision"
	body.collision_layer = 1
	body.collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = at
	body.add_child(collision)
	parent.add_child(body)

func _build_timber_house(at: Vector3, scale_factor: float, style: int) -> void:
	var root := Node3D.new()
	root.name = "CompleteHouse_%02d" % style
	root.position = at
	root.scale = Vector3.ONE * scale_factor
	add_child(root)
	var wall_colors := [Color(0.78,0.65,0.46), Color(0.72,0.57,0.39), Color(0.83,0.74,0.58), Color(0.67,0.59,0.46)]
	var roof_colors := [Color(0.34,0.12,0.09), Color(0.22,0.25,0.27), Color(0.43,0.22,0.12), Color(0.28,0.16,0.12)]
	var plaster := _mat(wall_colors[style % wall_colors.size()])
	var timber := _mat(Color(0.25,0.13,0.075))
	var roof := _mat(roof_colors[style % roof_colors.size()])
	var dark := _mat(Color(0.10,0.075,0.055))
	var glass := _mat(Color(0.16,0.28,0.34), 0.45)
	var trim := _mat(Color(0.86,0.72,0.48))
	var w := 10.0
	var d := 12.0
	var h := 6.2
	var t := 0.55
	# Four separate walls leave a real doorway opening on the south-facing side.
	_add_box(root, "RearWall", Vector3(w,h,t), Vector3(0,h*0.5,-d*0.5), plaster)
	_add_box(root, "LeftWall", Vector3(t,h,d), Vector3(-w*0.5,h*0.5,0), plaster)
	_add_box(root, "RightWall", Vector3(t,h,d), Vector3(w*0.5,h*0.5,0), plaster)
	# Fit the front opening closely around a wider, taller door.
	_add_box(root, "FrontWallLeft", Vector3(w*0.37,h,t), Vector3(-3.15,h*0.5,d*0.5), plaster)
	_add_box(root, "FrontWallRight", Vector3(w*0.37,h,t), Vector3(3.15,h*0.5,d*0.5), plaster)
	_add_box(root, "Door", Vector3(2.45,3.45,0.22), Vector3(0,1.725,d*0.5+0.18), dark)
	# Close the oversized empty opening above the door with a solid plaster infill.
	# The previous facade only had left/right wall pieces, leaving a dark void
	# from the door lintel up to the gable. Match the surrounding wall material.
	_add_box(root, "DoorUpperWallInfill", Vector3(2.70,2.35,t), Vector3(0,4.95,d*0.5), plaster)
	_add_box(root, "DoorUpperTimberLintel", Vector3(3.05,0.22,0.38), Vector3(0,3.82,d*0.5+0.10), timber)
	_add_box(root, "DoorFrameTop", Vector3(2.95,0.32,0.42), Vector3(0,3.62,d*0.5+0.12), timber)
	_add_box(root, "DoorFrameLeft", Vector3(0.25,3.7,0.42), Vector3(-1.35,1.85,d*0.5+0.12), timber)
	_add_box(root, "DoorFrameRight", Vector3(0.25,3.7,0.42), Vector3(1.35,1.85,d*0.5+0.12), timber)
	_add_box(root, "DoorThreshold", Vector3(2.9,0.18,1.0), Vector3(0,0.09,d*0.5+0.28), trim)
	# Timber framing, window recesses and warm trim make the facades readable at player scale.
	for x in [-4.45, 4.45]:
		_add_box(root, "FrontTimberPost", Vector3(0.32,h+0.2,0.34), Vector3(x,h*0.5,d*0.5+0.08), timber)
	for x in [-2.8, 2.8]:
		_add_box(root, "FrontWindow", Vector3(1.45,1.55,0.18), Vector3(x,3.55,d*0.5+0.12), glass)
		_add_box(root, "WindowSill", Vector3(1.8,0.18,0.38), Vector3(x,2.72,d*0.5+0.2), trim)
		_add_box(root, "WindowLintel", Vector3(1.8,0.18,0.38), Vector3(x,4.38,d*0.5+0.2), timber)
		_add_box(root, "WindowMullion", Vector3(0.12,1.5,0.22), Vector3(x,3.55,d*0.5+0.24), timber)
	for y in [0.45, 5.7]:
		_add_box(root, "FacadeBeam", Vector3(w+0.3,0.28,0.42), Vector3(0,y,d*0.5+0.08), timber)
	# Add matching side windows and trim so the elevations are not blank.
	for z in [-3.5, 3.5]:
		for side_sign in [-1.0, 1.0]:
			_add_box(root, "SideWindow", Vector3(0.18,1.45,1.55), Vector3(side_sign*(w*0.5+0.12),3.55,z), glass)
			_add_box(root, "SideWindowSill", Vector3(0.38,0.18,1.85), Vector3(side_sign*(w*0.5+0.2),2.72,z), trim)
			_add_box(root, "SideWindowLintel", Vector3(0.38,0.18,1.85), Vector3(side_sign*(w*0.5+0.2),4.38,z), timber)
			_add_box(root, "SideWindowMullion", Vector3(0.22,1.4,0.12), Vector3(side_sign*(w*0.5+0.2),3.55,z), timber)

	# Pitched roof: two broad sloped panels plus triangular gable ends.
	var roof_angle := atan(5.0 / 6.0)
	var panel_length := 7.9
	var left_roof := _add_box(root, "LeftRoofSlope", Vector3(panel_length,0.48,d+1.0), Vector3(-2.9,7.15,0), roof)
	left_roof.rotation.z = roof_angle
	var right_roof := _add_box(root, "RightRoofSlope", Vector3(panel_length,0.48,d+1.0), Vector3(2.9,7.15,0), roof)
	right_roof.rotation.z = -roof_angle
	# Solid triangular gable infill closes the large holes below the roof slopes.
	_add_gable_panel(root, "FrontGable", d*0.5-t*0.5, plaster)
	_add_gable_panel(root, "RearGable", -d*0.5+t*0.5, plaster)
	_add_box(root, "FrontGableBeamLeft", Vector3(0.24,4.2,0.3), Vector3(-2.45,8.1,d*0.5+0.06), timber).rotation.z = -roof_angle
	_add_box(root, "FrontGableBeamRight", Vector3(0.24,4.2,0.3), Vector3(2.45,8.1,d*0.5+0.06), timber)
	_add_box(root, "RoofRidge", Vector3(0.5,0.55,d+1.2), Vector3(0,9.65,0), timber)
	_add_box(root, "Chimney", Vector3(0.9,2.8,0.9), Vector3(3.0,8.0,-3.2), plaster)
	_add_box(root, "ChimneyCap", Vector3(1.2,0.25,1.2), Vector3(3.0,9.45,-3.2), timber)
	# Continuous side and rear collision, with an open front doorway.
	var body := StaticBody3D.new()
	body.name = "HouseCollision"
	_add_wall_collision(body, Vector3(w,h,t), Vector3(0,h*0.5,-d*0.5))
	_add_wall_collision(body, Vector3(t,h,d), Vector3(-w*0.5,h*0.5,0))
	_add_wall_collision(body, Vector3(t,h,d), Vector3(w*0.5,h*0.5,0))
	_add_wall_collision(body, Vector3(w*0.34,h,t), Vector3(-w*0.33,h*0.5,d*0.5))
	_add_wall_collision(body, Vector3(w*0.34,h,t), Vector3(w*0.33,h*0.5,d*0.5))
	# The doorway is visually fitted with a closed door, so it must block the
	# player too. Previously the wall collision deliberately left this gap empty.
	_add_wall_collision(body, Vector3(2.45,3.45,0.42), Vector3(0,1.725,d*0.5+0.18))
	# Collision for the upper infill above the doorway.
	_add_wall_collision(body, Vector3(2.70,2.35,t), Vector3(0,4.95,d*0.5))
	root.add_child(body)

func _build_town_hall(at: Vector3, scale_factor: float) -> void:
	_build_timber_house(at, scale_factor, 2)
	var root := get_child(get_child_count()-1) as Node3D
	root.name = "TownHall"
	_add_box(root, "HallBanner", Vector3(0.22,3.0,0.12), Vector3(0,6.0,6.5), _mat(Color(0.55,0.12,0.08)))
	_add_box(root, "HallBannerCrossbar", Vector3(2.2,0.18,0.18), Vector3(0,7.3,6.5), _mat(Color(0.82,0.66,0.38)))

func _build_market(at: Vector3, scale_factor: float = 1.0) -> void:
	var root := Node3D.new()
	root.name = "MarketStalls"
	root.position = at
	root.scale = Vector3.ONE * scale_factor
	add_child(root)
	var wood := _mat(Color(0.28,0.16,0.09))
	var canvas_a := _mat(Color(0.68,0.19,0.12))
	var canvas_b := _mat(Color(0.88,0.72,0.46))
	for i in range(3):
		var z := float(i) * 13.0
		_add_box(root, "StallCounter", Vector3(10,1.5,5), Vector3(float(i-1)*13.0,0.75,z), wood)
		_add_box_collision(root, "StallCounter", Vector3(10,1.5,5), Vector3(float(i-1)*13.0,0.75,z))
		_add_box(root, "Canopy", Vector3(11,0.35,6), Vector3(float(i-1)*13.0,4.0,z), canvas_a if i%2==0 else canvas_b)
		for x in [-4.6,4.6]:
			for zz in [-2.4,2.4]:
				_add_box(root, "CanopyPost", Vector3(0.25,4.0,0.25), Vector3(float(i-1)*13.0+x,2.0,z+zz), wood)
				_add_box_collision(root, "CanopyPost", Vector3(0.25,4.0,0.25), Vector3(float(i-1)*13.0+x,2.0,z+zz))
		_add_box(root, "GoodsCrate", Vector3(2.0,1.2,1.6), Vector3(float(i-1)*13.0,2.0,z), canvas_b)
		_add_box_collision(root, "GoodsCrate", Vector3(2.0,1.2,1.6), Vector3(float(i-1)*13.0,2.0,z))

func _build_barracks(at: Vector3) -> void:
	_build_timber_house(at, 2.0, 1)
	var root := get_child(get_child_count()-1) as Node3D
	root.name = "Barracks"
	_add_box(root, "BarracksSign", Vector3(3.0,1.0,0.2), Vector3(0,5.0,10.0), _mat(Color(0.48,0.12,0.08)))

func _build_watch_post(at: Vector3) -> void:
	var root := Node3D.new()
	root.name = "WatchPost"
	root.position = at
	add_child(root)
	var wood := _mat(Color(0.27,0.16,0.09))
	var stone := _mat(Color(0.48,0.45,0.39))
	_add_box(root, "TowerBase", Vector3(12,16,12), Vector3(0,8,0), stone)
	_add_box(root, "TowerTop", Vector3(16,1.8,16), Vector3(0,17,0), wood)
	_add_box(root, "TowerRoof", Vector3(18,1.0,18), Vector3(0,20,0), _mat(Color(0.34,0.13,0.09)))
	var body := StaticBody3D.new()
	_add_wall_collision(body, Vector3(12,16,12), Vector3(0,8,0))
	root.add_child(body)

func _build_farmstead(at: Vector3) -> void:
	_build_timber_house(at, 1.7, 0)
	var root := get_child(get_child_count()-1) as Node3D
	root.name = "Farmhouse"
	var field := _mat(Color(0.39,0.34,0.18))
	for row in range(5):
		_add_box(root, "CropRow", Vector3(18,0.12,0.8), Vector3(0,0.12,-14.0+float(row)*2.5), field)
	_add_box(root, "HayStack", Vector3(4,2.8,4), Vector3(11,1.4,10), _mat(Color(0.72,0.56,0.25)))

func _build_windmill(at: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Windmill"
	root.position = at
	add_child(root)
	var stone := _mat(Color(0.65,0.56,0.42))
	var wood := _mat(Color(0.28,0.16,0.09))
	_add_box(root, "MillTower", Vector3(7,13,7), Vector3(0,6.5,0), stone)
	_add_box_collision(root, "MillTower", Vector3(7,13,7), Vector3(0,6.5,0))
	_add_box(root, "MillRoof", Vector3(9,1.0,9), Vector3(0,13.5,0), _mat(Color(0.32,0.14,0.10)))
	for i in range(4):
		var sail := _add_box(root, "MillSail", Vector3(1.1,13,0.35), Vector3(0,17.0,4.6), wood)
		sail.rotation.z = float(i) * PI * 0.5

func _build_storage_shed(at: Vector3) -> void:
	_build_timber_house(at, 1.5, 3)
	var root := get_child(get_child_count()-1) as Node3D
	root.name = "StorageShed"
	_add_box(root, "ShedSign", Vector3(2.5,0.8,0.2), Vector3(0,4.0,6.4), _mat(Color(0.38,0.22,0.10)))

func _add_asset(packed: PackedScene, at: Vector3, scale_factor: float, turn: float, node_name: String) -> void:
	if packed == null:
		push_warning("City 3 model resource is missing: " + node_name)
		return
	var instance := packed.instantiate() as Node3D
	if instance == null:
		push_warning("City 3 model root is not Node3D: " + node_name)
		return
	instance.name = node_name
	instance.position = at
	instance.rotation.y = turn
	instance.scale = Vector3.ONE * scale_factor
	_add_no_shadow(instance)
	_add_static_mesh_collisions(instance)
	add_child(instance)

func _add_static_mesh_collisions(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		node.create_trimesh_collision()
	for child in node.get_children():
		_add_static_mesh_collisions(child)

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


# The entrance is a pair of hinged leaves. Their collision bodies rotate with
# the leaves, so the opening is physically blocked while closed and passable
# only after the player opens it.
var _gate_left_pivot: Node3D
var _gate_right_pivot: Node3D
var _gate_open := false
var _gate_tween: Tween
var _gate_button: Button
var _gate_player: CharacterBody3D
var _gate_blocker_shape: CollisionShape3D

func _build_interactive_gate() -> void:
	var gate_center_x := -WALL_LINE + SEGMENT_LENGTH * 0.5 + float(GATE_LEFT_INDEX) * SEGMENT_LENGTH
	var right_segment_center := -WALL_LINE + SEGMENT_LENGTH * 0.5 + float(GATE_RIGHT_INDEX) * SEGMENT_LENGTH
	gate_center_x = (gate_center_x + right_segment_center) * 0.5
	var half_leaf_width := SEGMENT_LENGTH * 0.5
	var gate_z := -WALL_LINE
	# Hinge each leaf at the OUTER edge of the opening. The previous pivots
	# were placed at the leaf centres, causing both leaves to overlap.
	_gate_left_pivot = _create_gate_leaf("LeftGateLeaf", Vector3(gate_center_x - SEGMENT_LENGTH, 0.0, gate_z), half_leaf_width)
	_gate_right_pivot = _create_gate_leaf("RightGateLeaf", Vector3(gate_center_x + SEGMENT_LENGTH, 0.0, gate_z), -half_leaf_width)

	# A single fixed blocker spans the complete gate opening. This is the
	# authoritative collision while closed; it is disabled only after opening.
	var blocker := StaticBody3D.new()
	blocker.name = "CityGateClosedBlocker"
	blocker.collision_layer = 1
	blocker.collision_mask = 1
	var blocker_shape := CollisionShape3D.new()
	blocker_shape.name = "GateBlockingShape"
	var blocker_box := BoxShape3D.new()
	blocker_box.size = Vector3(SEGMENT_LENGTH * 2.0 + 0.8, WALL_HEIGHT + 1.0, WALL_THICKNESS + 1.0)
	blocker_shape.shape = blocker_box
	blocker_shape.position = Vector3(gate_center_x, (WALL_HEIGHT + 1.0) * 0.5, 0.0)
	blocker.add_child(blocker_shape)
	blocker.position = Vector3(0.0, 0.0, gate_z)
	add_child(blocker)
	_gate_blocker_shape = blocker_shape

	# Only show the touch control when the player is close enough to use the gate.
	var trigger := Area3D.new()
	trigger.name = "GateInteractionArea"
	trigger.position = Vector3(gate_center_x, 5.0, gate_z + 4.0)
	var trigger_shape := CollisionShape3D.new()
	var trigger_box := BoxShape3D.new()
	trigger_box.size = Vector3(34.0, 12.0, 24.0)
	trigger_shape.shape = trigger_box
	trigger.add_child(trigger_shape)
	trigger.body_entered.connect(_on_gate_area_entered)
	trigger.body_exited.connect(_on_gate_area_exited)
	add_child(trigger)

	var layer := CanvasLayer.new()
	layer.name = "GateInteractionUI"
	layer.layer = 200
	add_child(layer)
	_gate_button = Button.new()
	_gate_button.name = "OpenCloseGateButton"
	_gate_button.text = "OPEN GATE"
	_gate_button.visible = false
	_gate_button.disabled = true
	_gate_button.mouse_filter = Control.MOUSE_FILTER_STOP
	_gate_button.custom_minimum_size = Vector2(280.0, 72.0)
	_gate_button.anchor_left = 0.5
	_gate_button.anchor_right = 0.5
	_gate_button.anchor_top = 1.0
	_gate_button.anchor_bottom = 1.0
	_gate_button.offset_left = -140.0
	_gate_button.offset_right = 140.0
	# Keep the action in the clear lower-middle area, away from RUN/JUMP.
	_gate_button.offset_top = -170.0
	_gate_button.offset_bottom = -98.0
	_gate_button.focus_mode = Control.FOCUS_NONE
	_gate_button.process_mode = Node.PROCESS_MODE_ALWAYS
	_gate_button.add_theme_font_size_override("font_size", 22)
	var gate_button_style := StyleBoxFlat.new()
	gate_button_style.bg_color = Color(0.12, 0.16, 0.20, 0.96)
	gate_button_style.border_color = Color(0.86, 0.68, 0.30, 1.0)
	gate_button_style.set_border_width_all(3)
	gate_button_style.set_corner_radius_all(12)
	_gate_button.add_theme_stylebox_override("normal", gate_button_style)
	var gate_button_hover := gate_button_style.duplicate() as StyleBoxFlat
	gate_button_hover.bg_color = Color(0.22, 0.25, 0.27, 1.0)
	_gate_button.add_theme_stylebox_override("hover", gate_button_hover)
	_gate_button.add_theme_stylebox_override("pressed", gate_button_hover)
	_gate_button.pressed.connect(_toggle_city_gate)
	layer.add_child(_gate_button)

func _create_gate_leaf(node_name: String, hinge_position: Vector3, panel_offset_x: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = node_name + "_Hinge"
	pivot.position = hinge_position
	add_child(pivot)

	var panel := MeshInstance3D.new()
	panel.name = node_name + "_WoodPanel"
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(SEGMENT_LENGTH, WALL_HEIGHT - 1.0, 1.15)
	panel.mesh = panel_mesh
	panel.position = Vector3(panel_offset_x, (WALL_HEIGHT - 1.0) * 0.5, 0.0)
	panel.material_override = _mat(Color(0.25, 0.13, 0.075))
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(panel)

	# Reinforced horizontal bands and diagonal braces make both gate faces readable.
	for y in [1.0, 5.0, 9.0, 13.0]:
		_add_box(pivot, node_name + "_IronBand", Vector3(SEGMENT_LENGTH + 0.15, 0.32, 1.42), Vector3(panel_offset_x, y, 0.0), _mat(Color(0.18, 0.19, 0.20)))
	for x_sign in [-1.0, 1.0]:
		_add_box(pivot, node_name + "_Upright", Vector3(0.42, WALL_HEIGHT - 1.0, 1.5), Vector3(panel_offset_x + x_sign * (SEGMENT_LENGTH * 0.43), (WALL_HEIGHT - 1.0) * 0.5, 0.0), _mat(Color(0.38, 0.23, 0.12)))

	# Gate leaf visuals are intentionally not individually collidable. The
	# fixed full-opening blocker above prevents clipping when closed and avoids
	# rotated StaticBody3D collision artefacts while the doors swing open.
	return pivot

func _on_gate_area_entered(body: Node3D) -> void:
	if body is CharacterBody3D and is_instance_valid(_gate_button):
		_gate_button.visible = true

func _on_gate_area_exited(body: Node3D) -> void:
	if body is CharacterBody3D and is_instance_valid(_gate_button):
		_gate_button.visible = false

func _toggle_city_gate() -> void:
	_set_city_gate_open(not _gate_open)

func _set_city_gate_open(opened: bool) -> void:
	_gate_open = opened
	if not is_instance_valid(_gate_left_pivot) or not is_instance_valid(_gate_right_pivot):
		return
	if is_instance_valid(_gate_blocker_shape):
		_gate_blocker_shape.set_deferred("disabled", opened)
	if _gate_tween and _gate_tween.is_running():
		_gate_tween.kill()
	_gate_tween = create_tween().set_parallel(true)
	var left_angle := -PI * 0.5 if opened else 0.0
	var right_angle := PI * 0.5 if opened else 0.0
	_gate_tween.tween_property(_gate_left_pivot, "rotation:y", left_angle, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_gate_tween.tween_property(_gate_right_pivot, "rotation:y", right_angle, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if is_instance_valid(_gate_button):
		_gate_button.text = "CLOSE GATE" if opened else "OPEN GATE"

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
