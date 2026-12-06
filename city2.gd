extends Node3D

# City 2 — Grand Royal Palace. Geometry and collision are generated locally.
# Built for Godot 4.3 GL Compatibility; no external assets or plant clutter.

const IVORY := Color(0.82, 0.79, 0.71)
const MARBLE := Color(0.94, 0.90, 0.82)
const BLUE := Color(0.055, 0.09, 0.16)
const ROOF := Color(0.035, 0.055, 0.095)
const GOLD := Color(0.72, 0.49, 0.17)
const WOOD := Color(0.20, 0.105, 0.055)
const DARK := Color(0.16, 0.18, 0.22)
var materials: Dictionary = {}

func _ready() -> void:
	_make_materials()
	_build_courtyard()
	_build_palace()
	_build_rooms()
	_build_lighting()

func _make_materials() -> void:
	var colors := {"ivory":IVORY,"marble":MARBLE,"blue":BLUE,"roof":ROOF,"gold":GOLD,"wood":WOOD,"dark":DARK}
	for key in colors:
		var m := StandardMaterial3D.new()
		m.albedo_color = colors[key]
		m.roughness = 0.68
		if key == "gold":
			m.metallic = 0.65
			m.roughness = 0.34
		materials[key] = m

func _piece(parent: Node3D, label: String, p: Vector3, s: Vector3, mat: String, collision := false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = s
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = materials[mat]
	visual.position = p
	parent.add_child(visual)
	if collision:
		var body := StaticBody3D.new()
		body.name = label + "_Solid"
		body.position = p
		var shape := BoxShape3D.new()
		shape.size = s
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		parent.add_child(body)

func _round_piece(parent: Node3D, label: String, p: Vector3, radius: float, height: float, mat: String, sides := 24, collision := false) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = materials[mat]
	visual.position = p
	parent.add_child(visual)
	if collision:
		var body := StaticBody3D.new()
		body.position = p
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		parent.add_child(body)

func _build_courtyard() -> void:
	_piece(self,"Palace grounds",Vector3(0,-0.7,0),Vector3(150,1.4,150),"dark",true)
	_piece(self,"Royal forecourt",Vector3(0,0.08,24),Vector3(90,0.22,68),"marble",true)
	for i in range(-4,5):
		_piece(self,"Paving inlay",Vector3(float(i)*10,0.205,24),Vector3(0.12,0.035,65),"gold")
	for i in range(-2,6):
		_piece(self,"Paving cross inlay",Vector3(0,0.21,float(i)*10),Vector3(88,0.035,0.12),"gold")
	_piece(self,"Approach road",Vector3(0,0.03,68),Vector3(28,0.16,36),"ivory",true)
	# Symmetrical sculptural plinths and standards, intentionally no vegetation.
	for side in [-1,1]:
		for i in range(4):
			var x := float(side)*23.0
			var z := 2.0 + float(i)*14.0
			_piece(self,"Ornamental pedestal",Vector3(x,0.7,z),Vector3(3.2,1.4,3.2),"blue",true)
			_round_piece(self,"Marble standard",Vector3(x,2.6,z),0.82,2.4,"ivory")
			_round_piece(self,"Gold collar",Vector3(x,3.8,z),0.94,0.25,"gold")
			_piece(self,"Standard crown",Vector3(x,4.8,z),Vector3(1.3,1.3,1.3),"gold")

func _build_palace() -> void:
	_piece(self,"Foundation",Vector3(0,0.8,-39),Vector3(76,1.6,66),"blue",true)
	_piece(self,"Main floor",Vector3(0,1.72,-39),Vector3(70,0.24,60),"marble",true)
	# Exterior walls split around the central grand entrance; all walls are solid.
	_piece(self,"Front west facade",Vector3(-24,9,-7.5),Vector3(22,15,1.6),"ivory",true)
	_piece(self,"Front east facade",Vector3(24,9,-7.5),Vector3(22,15,1.6),"ivory",true)
	_piece(self,"Front upper facade",Vector3(0,16.1,-7.5),Vector3(26,4.6,1.6),"ivory",true)
	_piece(self,"Rear facade",Vector3(0,9.5,-70),Vector3(70,16,1.8),"ivory",true)
	_piece(self,"West facade",Vector3(-35,9.5,-39),Vector3(1.8,16,62),"ivory",true)
	_piece(self,"East facade",Vector3(35,9.5,-39),Vector3(1.8,16,62),"ivory",true)
	# Front entry is open from courtyard to the entrance hall.
	_piece(self,"West entrance pier",Vector3(-7.8,8,-7.5),Vector3(1.8,13,1.6),"ivory",true)
	_piece(self,"East entrance pier",Vector3(7.8,8,-7.5),Vector3(1.8,13,1.6),"ivory",true)
	# Layered rooflines and central pavilion.
	_piece(self,"Main cornice",Vector3(0,17.7,-39),Vector3(75,0.9,65),"gold")
	_piece(self,"Main roof",Vector3(0,18.5,-39),Vector3(73,0.8,63),"roof")
	_piece(self,"Central pavilion",Vector3(0,22,-38),Vector3(31,7,27),"ivory")
	_piece(self,"Pavilion cap",Vector3(0,25.8,-38),Vector3(33,0.5,29),"gold")
	for side in [-1,1]:
		_piece(self,"Royal wing roof",Vector3(float(side)*24,17.2,-39),Vector3(23,0.9,62),"blue")
		_piece(self,"Wing roofline",Vector3(float(side)*24,16.7,-39),Vector3(24,0.35,63),"gold")
		# Tall facade pilasters and window panels.
		for z in [-17.0,-30.0,-44.0,-58.0]:
			_piece(self,"Facade pilaster",Vector3(float(side)*33.8,9.5,z),Vector3(0.35,15.5,0.65),"gold")
			_piece(self,"Tall window",Vector3(float(side)*33.7,10.0,z+2.1),Vector3(0.18,5.0,1.8),"blue")
	# Corner towers: stacked drums, crown bands, and pointed roof caps.
	for p in [Vector3(-31,0,-12),Vector3(31,0,-12),Vector3(-31,0,-67),Vector3(31,0,-67)]:
		_build_tower(p,22.0,4.0)
	_build_tower(Vector3(0,0,-39),29.0,4.8)
	# Seven broad steps; upper steps meet the landing at the open entrance.
	for i in range(7):
		var h := 0.27*float(i+1)
		var z := 2.0-float(i)*1.35
		_piece(self,"Grand marble stair",Vector3(0,h*0.5,z),Vector3(22,h,2.8),"marble",true)
	_piece(self,"Stair landing",Vector3(0,1.85,-7.0),Vector3(22,0.35,5.5),"marble",true)
	# Massive double doors are placed open against the side piers so the route remains usable.
	_piece(self,"Left open door",Vector3(-6.75,5.2,-8.45),Vector3(0.45,7.5,0.9),"wood",true)
	_piece(self,"Right open door",Vector3(6.75,5.2,-8.45),Vector3(0.45,7.5,0.9),"wood",true)
	for side in [-1,1]:
		_round_piece(self,"Grand entrance column",Vector3(float(side)*10.2,7.0,-7.4),0.9,14.0,"ivory",true)
		_round_piece(self,"Column gold capital",Vector3(float(side)*10.2,14.1,-7.4),1.15,0.6,"gold")
	_piece(self,"Entrance arch lintel",Vector3(0,15.3,-7.4),Vector3(22,0.8,2.1),"gold")

func _build_tower(base: Vector3, height: float, radius: float) -> void:
	_round_piece(self,"Tower foot",Vector3(base.x,1.0,base.z),radius+0.5,2.0,"blue",24,true)
	_round_piece(self,"Tower shaft",Vector3(base.x,height*0.5+1.0,base.z),radius,height,"ivory",24,true)
	_round_piece(self,"Tower crown",Vector3(base.x,height+1.2,base.z),radius+0.5,1.0,"gold")
	_round_piece(self,"Tower drum",Vector3(base.x,height+3.5,base.z),radius*0.82,3.8,"blue")
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius*1.2
	cone.height = 7.0
	cone.radial_segments = 24
	var cap := MeshInstance3D.new()
	cap.mesh = cone
	cap.material_override = materials["roof"]
	cap.position = Vector3(base.x,height+8.9,base.z)
	add_child(cap)

func _build_rooms() -> void:
	# Connected interior plan: entrance hall, audience gallery, throne hall, west library and east council room.
	_piece(self,"Entrance hall rear partition left",Vector3(-22,8,-25),Vector3(26,13,1.3),"ivory",true)
	_piece(self,"Entrance hall rear partition right",Vector3(22,8,-25),Vector3(26,13,1.3),"ivory",true)
	_piece(self,"Audience hall rear partition left",Vector3(-22,8,-45),Vector3(26,13,1.3),"ivory",true)
	_piece(self,"Audience hall rear partition right",Vector3(22,8,-45),Vector3(26,13,1.3),"ivory",true)
	_piece(self,"West wing divider",Vector3(-23,7,-57),Vector3(1.2,11,12),"ivory",true)
	_piece(self,"East wing divider",Vector3(23,7,-57),Vector3(1.2,11,12),"ivory",true)
	# Royal blue and gold floor medallions guide the player through the halls.
	for z in [-17.0,-34.0,-52.0]:
		_round_piece(self,"Hall floor medallion",Vector3(0,1.89,z),2.2,0.08,"gold")
	# Long colonnades and upper gallery rhythm.
	for side in [-1,1]:
		for z in [-16.0,-29.0,-42.0,-55.0]:
			_round_piece(self,"Interior pillar",Vector3(float(side)*16,8.0,z),0.62,12.5,"ivory",20,true)
			_round_piece(self,"Pillar capital",Vector3(float(side)*16,14.4,z),0.82,0.45,"gold")
	# Throne platform and high-backed throne, focal point at the rear of the main hall.
	_piece(self,"Throne dais lower",Vector3(0,2.35,-62),Vector3(17,0.8,10),"blue",true)
	_piece(self,"Throne dais upper",Vector3(0,3.0,-63),Vector3(13,0.5,7),"gold",true)
	_piece(self,"Throne seat",Vector3(0,4.0,-65),Vector3(4.2,1.0,2.5),"wood",true)
	_piece(self,"Throne back",Vector3(0,6.6,-66),Vector3(4.2,5.0,0.8),"blue",true)
	_piece(self,"Throne crown",Vector3(0,9.5,-66),Vector3(2.4,1.0,0.8),"gold")
	# Library shelves and council tables; furniture has physical collision.
	for side in [-1,1]:
		var x := float(side)*28.0
		_piece(self,"Library bookcase",Vector3(x,5.5,-55),Vector3(0.8,9.0,7.0),"wood",true)
		_piece(self,"Council table",Vector3(x,2.7,-36),Vector3(6.5,1.2,3.0),"wood",true)
	# Interior side rooms receive ceiling-level warm point lights.
	for x in [-27.0,27.0]:
		for z in [-20.0,-38.0,-57.0]:
			var light := OmniLight3D.new()
			light.position = Vector3(x,11,z)
			light.light_color = Color(1.0,0.78,0.52)
			light.light_energy = 1.15
			light.omni_range = 19.0
			add_child(light)

func _build_lighting() -> void:
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48,-28,0)
	key.light_energy = 1.15
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 90.0
	add_child(key)
