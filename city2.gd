extends Node3D
# City 2: Grand Fantasy Palace. Rebuilt architectural scene for Godot 4.3 GL Compatibility.
# Shared materials, restrained lighting and no vegetation.

const PALETTE := {
	"stone": Color(0.67, 0.63, 0.55), "ivory": Color(0.84, 0.80, 0.71),
	"marble": Color(0.70, 0.73, 0.75), "navy": Color(0.075, 0.12, 0.19),
	"roof": Color(0.045, 0.065, 0.105), "blue": Color(0.10, 0.22, 0.32),
	"gold": Color(0.58, 0.40, 0.18), "bright_gold": Color(0.82, 0.66, 0.35),
	"wood": Color(0.16, 0.075, 0.04), "glass": Color(0.12, 0.29, 0.38),
	"floor": Color(0.39, 0.43, 0.47), "red": Color(0.31, 0.065, 0.07)
}
var mats: Dictionary = {}

func _ready() -> void:
	for key in PALETTE:
		var m := StandardMaterial3D.new()
		m.albedo_color = PALETTE[key]
		m.roughness = 0.76
		if key == "gold" or key == "bright_gold":
			m.metallic = 0.55
			m.roughness = 0.38
		elif key == "glass":
			m.roughness = 0.24
		mats[key] = m
	_courtyard()
	_shell()
	_facade_details()
	_towers()
	_entrance()
	_interiors()
	_lighting()

func _box(label: String, p: Vector3, s: Vector3, mat: String, solid := false) -> void:
	var mesh := BoxMesh.new()
	mesh.size = s
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = mats[mat]
	visual.position = p
	add_child(visual)
	if solid:
		var body := StaticBody3D.new()
		body.name = label + "_Collision"
		body.position = p
		var shape := BoxShape3D.new()
		shape.size = s
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		add_child(body)

func _cylinder(label: String, p: Vector3, r: float, h: float, mat: String, solid := false, sides := 20) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = h
	mesh.radial_segments = sides
	var visual := MeshInstance3D.new()
	visual.name = label
	visual.mesh = mesh
	visual.material_override = mats[mat]
	visual.position = p
	add_child(visual)
	if solid:
		var body := StaticBody3D.new()
		body.position = p
		var shape := CylinderShape3D.new()
		shape.radius = r
		shape.height = h
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		add_child(body)

func _orb(label: String, p: Vector3, r: float, mat: String, scale := Vector3.ONE) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2.0
	mesh.radial_segments = 20
	mesh.rings = 10
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.material_override = mats[mat]
	mi.position = p
	mi.scale = scale
	add_child(mi)

func _courtyard() -> void:
	_box("Foundation", Vector3(0,-0.9,0), Vector3(170,1.8,170), "navy", true)
	_box("Royal forecourt", Vector3(0,-0.05,25), Vector3(94,0.3,78), "floor", true)
	for x in range(-9,10):
		for z in range(10):
			var tone := "marble" if (x+z)%3 == 0 else ("stone" if (x+z)%2 == 0 else "floor")
			_box("Cut stone paving", Vector3(float(x)*5.0,0.12,float(z)*7.4-8.0), Vector3(4.8,0.22,4.8), tone)
	_box("Processional dark-stone path", Vector3(0,0.19,26), Vector3(17,0.12,72), "navy")
	for side in [-1,1]:
		_box("Path gold border", Vector3(float(side)*8.7,0.27,26), Vector3(0.16,0.06,72), "bright_gold")
		_box("Forecourt balustrade", Vector3(float(side)*29,0.72,25), Vector3(1.1,1.4,58), "ivory", true)
		for i in range(8):
			var z := -2.0 + float(i)*7.5
			_cylinder("Balustrade post", Vector3(float(side)*29,1.7,z), 0.28,1.15,"gold",true,12)
		_box("Heraldic pedestal", Vector3(float(side)*20.5,1.1,12), Vector3(3.8,2.2,3.8), "navy", true)
		_cylinder("Pedestal crown", Vector3(float(side)*20.5,2.4,12),1.35,0.5,"gold")
		_orb("Heraldic jewel", Vector3(float(side)*20.5,3.15,12),0.8,"bright_gold",Vector3(1,1.2,1))

func _shell() -> void:
	_box("Palace plinth",Vector3(0,0.8,-39),Vector3(78,1.6,68),"navy",true)
	_box("Interior marble floor",Vector3(0,1.78,-39),Vector3(72,0.28,62),"marble",true)
	# Front facade is split around the central entrance; the other three walls enclose the palace.
	_box("Front west facade",Vector3(-24,9.3,-7.8),Vector3(24,15,1.8),"stone",true)
	_box("Front east facade",Vector3(24,9.3,-7.8),Vector3(24,15,1.8),"stone",true)
	_box("Front upper lintel",Vector3(0,17,-7.8),Vector3(25,3.4,1.8),"ivory",true)
	_box("Rear facade",Vector3(0,9.3,-70),Vector3(72,15,1.8),"stone",true)
	_box("West facade",Vector3(-35.2,9.3,-39),Vector3(1.8,15,62),"stone",true)
	_box("East facade",Vector3(35.2,9.3,-39),Vector3(1.8,15,62),"stone",true)
	# Connected upper wings and a raised central pavilion.
	_box("West upper wing",Vector3(-23.5,18,-39),Vector3(22,4.5,56),"ivory")
	_box("East upper wing",Vector3(23.5,18,-39),Vector3(22,4.5,56),"ivory")
	_box("Central upper pavilion",Vector3(0,19.2,-39),Vector3(34,7,30),"ivory")
	_box("Main roof lower tier",Vector3(0,22,-39),Vector3(76,1,66),"roof")
	_box("Main gold cornice",Vector3(0,22.65,-39),Vector3(77,0.22,67),"gold")
	_box("Pavilion roof tier",Vector3(0,23.2,-39),Vector3(39,0.7,35),"blue")
	_box("Pavilion upper roof",Vector3(0,24,-39),Vector3(35,0.7,31),"roof")
	_box("Pavilion crown course",Vector3(0,24.5,-39),Vector3(37,0.22,33),"bright_gold")

func _facade_details() -> void:
	# Tall, deeply framed windows and pilasters break up the long wings.
	for side in [-1,1]:
		var sx := float(side)
		for z in [-18.0,-31.0,-45.0,-59.0]:
			_box("Carved pilaster",Vector3(sx*34.05,9,z),Vector3(0.55,14.8,0.95),"ivory")
			_box("Pilaster foot",Vector3(sx*34.05,2,z),Vector3(1.1,0.8,1.6),"gold")
			_box("Pilaster capital",Vector3(sx*34.05,16.4,z),Vector3(1.35,0.75,1.7),"gold")
			_box("Blue stained glass",Vector3(sx*34,9.6,z+2.7),Vector3(0.12,5.5,2),"glass")
			for zz in [-1.15,1.15]:
				_box("Window jamb",Vector3(sx*33.65,9.7,z+2.7+zz),Vector3(0.5,6.5,0.24),"ivory")
			_box("Deep window sill",Vector3(sx*33.45,6.35,z+2.7),Vector3(1,0.38,2.8),"gold")
			_box("Window crown",Vector3(sx*33.6,13,z+2.7),Vector3(0.65,0.5,2.8),"ivory")
		_box("Lower wing string course",Vector3(sx*35,4,-39),Vector3(0.5,0.42,61),"gold")
		_box("Upper wing string course",Vector3(sx*35,15.4,-39),Vector3(0.55,0.42,61),"gold")
		_box("Wing roof cornice",Vector3(sx*24,20.5,-39),Vector3(23,0.55,60),"gold")
	for side in [-1,1]:
		for x in [13.0,20.0,28.0]:
			_box("Front stained-glass bay",Vector3(float(side)*x,10,-8.78),Vector3(2,6.5,0.14),"glass")
			for dx in [-1.2,1.2]:
				_box("Front window stone frame",Vector3(float(side)*x+dx,10,-8.65),Vector3(0.22,7.2,0.3),"ivory")
			_box("Front window crown",Vector3(float(side)*x,13.8,-8.65),Vector3(3,0.65,0.45),"gold")
	for x in [-28.0,-14.0,0.0,14.0,28.0]:
		_box("Rear carved panel",Vector3(x,9.2,-70.95),Vector3(8.5,10.5,0.25),"ivory")
		_box("Rear blue inset",Vector3(x,9.2,-71.12),Vector3(5.6,7.4,0.16),"blue")
	for y in [2.4,15.4,17.9]:
		_box("Front facade belt course",Vector3(0,y,-8.95),Vector3(70,0.34,0.45),"gold")

func _dome(center: Vector3, radius: float, height: float) -> void:
	_cylinder("Dome drum",Vector3(center.x,center.y,center.z),radius,1.2,"blue")
	_cylinder("Dome base ring",Vector3(center.x,center.y-0.55,center.z),radius+0.35,0.22,"gold")
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius*2
	mesh.radial_segments = 24
	mesh.rings = 12
	var mi := MeshInstance3D.new()
	mi.name = "Royal curved dome"
	mi.mesh = mesh
	mi.material_override = mats["roof"]
	mi.position = Vector3(center.x,center.y+0.35,center.z)
	mi.scale = Vector3(1,height/radius,1)
	add_child(mi)
	_cylinder("Dome crown band",Vector3(center.x,center.y+height*0.88,center.z),radius*0.24,0.35,"gold")
	_cylinder("Dome finial",Vector3(center.x,center.y+height+0.7,center.z),0.16,1.3,"gold")
	_orb("Dome gold orb",Vector3(center.x,center.y+height+1.45,center.z),0.32,"bright_gold")

func _tower(base: Vector3, shaft_h: float, radius: float) -> void:
	_cylinder("Tower foot",Vector3(base.x,1.2,base.z),radius+0.8,2.4,"navy",true)
	_cylinder("Tower base moulding",Vector3(base.x,2.65,base.z),radius+0.35,0.5,"gold")
	_cylinder("Tower shaft",Vector3(base.x,shaft_h*0.5+2.8,base.z),radius,shaft_h,"ivory",true)
	_cylinder("Tower balcony",Vector3(base.x,shaft_h+3,base.z),radius+1,0.65,"blue")
	_cylinder("Tower balcony edge",Vector3(base.x,shaft_h+3.38,base.z),radius+1.12,0.18,"gold")
	_cylinder("Tower upper drum",Vector3(base.x,shaft_h+5.7,base.z),radius*0.72,4.4,"stone",false,20)
	for i in range(8):
		var a := TAU*float(i)/8.0
		var q := Vector3(base.x+cos(a)*(radius+0.08),shaft_h*0.55+2.8,base.z+sin(a)*(radius+0.08))
		_box("Tower shaft rib",q,Vector3(0.42,shaft_h*0.84,0.42),"marble")
	_cylinder("Tower crown collar",Vector3(base.x,shaft_h+8.05,base.z),radius*0.85,0.42,"gold")
	_dome(Vector3(base.x,shaft_h+8.4,base.z),radius*0.88,3.8)
	_cylinder("Tower finial stem",Vector3(base.x,shaft_h+12.3,base.z),0.22,1.2,"gold")
	_orb("Tower finial",Vector3(base.x,shaft_h+13.1,base.z),0.42,"bright_gold")

func _towers() -> void:
	for p in [Vector3(-31,0,-12),Vector3(31,0,-12),Vector3(-31,0,-67),Vector3(31,0,-67)]:
		_tower(p,23,4.2)
	_dome(Vector3(0,25,-39),8,5)
	_dome(Vector3(-17,20.8,-39),4.4,3)
	_dome(Vector3(17,20.8,-39),4.4,3)

func _entrance() -> void:
	# Continuous broad steps rise from the forecourt to the interior floor.
	for i in range(8):
		var y := 0.22+float(i)*0.22
		var z := 4.5-float(i)*1.55
		_box("Monumental marble stair",Vector3(0,y,z),Vector3(23,0.44,1.8),"marble",true)
		_box("Gold stair nosing",Vector3(0,y+0.22,z-0.78),Vector3(23,0.10,0.16),"gold")
	_box("Entrance landing",Vector3(0,1.88,-7.2),Vector3(24,0.35,4),"ivory",true)
	# The doors are open and recessed against the sides; the central route remains clear.
	_box("Left open royal door",Vector3(-7.3,5.5,-8.55),Vector3(0.48,7.4,1.1),"wood",true)
	_box("Right open royal door",Vector3(7.3,5.5,-8.55),Vector3(0.48,7.4,1.1),"wood",true)
	for side in [-1,1]:
		var x := float(side)*10
		_cylinder("Grand entrance column",Vector3(x,8.4,-8),1,13,"ivory",true)
		_cylinder("Column gold base",Vector3(x,2,-8),1.45,0.8,"gold")
		_cylinder("Column gold capital",Vector3(x,15,-8),1.45,0.8,"gold")
		_box("Column abacus",Vector3(x,15.55,-8),Vector3(3.2,0.55,3.2),"ivory")
	_box("Ceremonial entrance arch",Vector3(0,16,-8),Vector3(22,1.1,2.2),"gold")
	_box("Royal crest plaque",Vector3(0,18,-8),Vector3(5.5,3,0.7),"blue")
	_orb("Crest jewel",Vector3(0,18,-8.48),0.78,"bright_gold",Vector3(1,1.35,0.45))
	for side in [-1,1]:
		for i in range(8):
			_cylinder("Stair baluster",Vector3(float(side)*12,1.2+float(i)*0.22,4.5-float(i)*1.55),0.18,1.4,"ivory",true,12)
		_box("Stair handrail",Vector3(float(side)*12,2.35,-1),Vector3(0.35,0.35,14),"gold")

func _interiors() -> void:
	# Main gallery connects the entrance, audience hall and throne room.
	for z in [-26.0,-45.0]:
		_box("West gallery partition",Vector3(-22,8.2,z),Vector3(25,12.8,1.2),"stone",true)
		_box("East gallery partition",Vector3(22,8.2,z),Vector3(25,12.8,1.2),"stone",true)
	for z in [-35.0,-56.0]:
		_box("West room divider",Vector3(-24,7.5,z),Vector3(1,11.5,18),"stone",true)
		_box("East room divider",Vector3(24,7.5,z),Vector3(1,11.5,18),"stone",true)
	for z in [-17.0,-35.0,-54.0]:
		_cylinder("Gallery floor medallion",Vector3(0,1.96,z),3,0.08,"gold",false,32)
		_cylinder("Medallion blue centre",Vector3(0,2.02,z),1.65,0.08,"blue",false,32)
	for side in [-1,1]:
		_box("Gallery floor border",Vector3(float(side)*13,1.96,-39),Vector3(0.28,0.08,58),"gold")
		for z in [-17.0,-29.0,-42.0,-55.0]:
			_cylinder("Hall pillar base",Vector3(float(side)*16,2.25,z),1,0.7,"gold")
			_cylinder("Grand hall pillar",Vector3(float(side)*16,8.1,z),0.62,11.2,"ivory",true)
			_cylinder("Pillar capital",Vector3(float(side)*16,14,z),0.95,0.7,"gold")
	# West wing library and private chamber.
	_box("Library carpet",Vector3(-27.5,1.98,-56),Vector3(11,0.08,18),"red")
	for z in [-62.0,-52.0]:
		_box("Library bookcase",Vector3(-31,5.3,z),Vector3(0.75,7,5.8),"wood",true)
		for y in [2.7,4.2,5.7,7.2]:
			_box("Library shelf",Vector3(-30.5,y,z),Vector3(0.5,0.18,5.8),"gold")
			for j in range(7):
				_box("Bound book",Vector3(-30.15,y+0.48,z-2.4+float(j)*0.78),Vector3(0.28,0.75,0.52),"red" if j%2==0 else "blue")
	_box("Royal bed",Vector3(-27.5,2.8,-23),Vector3(5.2,1.2,7),"wood",true)
	_box("Royal bed canopy",Vector3(-27.5,6.5,-23),Vector3(6,0.3,7.8),"red")
	# East wing council and dining rooms.
	_box("Council table",Vector3(27.5,2.8,-35),Vector3(6.8,1,11),"wood",true)
	for z in [-39.0,-35.0,-31.0]:
		for x in [24.5,30.5]:
			_box("Council chair",Vector3(x,2.2,z),Vector3(1.5,1,1.5),"blue",true)
	_box("Royal dining table",Vector3(27.5,2.7,-57),Vector3(6,1.1,12),"wood",true)
	for z in [-62.0,-57.0,-52.0]:
		_box("Dining chair",Vector3(23.5,2.3,z),Vector3(1.3,1,1.3),"red",true)
		_box("Dining chair",Vector3(31.5,2.3,z),Vector3(1.3,1,1.3),"red",true)
	# Throne room: broad dais, layered gilded throne and deep red upholstery.
	_box("Throne dais",Vector3(0,2.35,-63),Vector3(19,0.9,11),"blue",true)
	_box("Throne dais gold step",Vector3(0,3,-63),Vector3(15,0.45,8),"gold",true)
	_box("Throne cushion",Vector3(0,4,-65.2),Vector3(4.2,0.8,3),"red",true)
	_box("Throne carved frame",Vector3(0,6.4,-66.3),Vector3(4.5,4.8,0.65),"gold")
	_box("Throne back upholstery",Vector3(0,6.35,-65.9),Vector3(3.5,3.9,0.3),"blue")
	for side in [-1,1]:
		_box("Throne armrest",Vector3(float(side)*2.15,4.7,-65.1),Vector3(0.55,1.8,2.8),"gold",true)
		_orb("Throne finial",Vector3(float(side)*2.15,5.8,-65.1),0.38,"bright_gold")
	_box("Throne canopy",Vector3(0,9.3,-66),Vector3(7.5,0.55,4.2),"red")
	# Warm lanterns; limited light count for low-memory Android hardware.
	for p in [Vector3(0,12.5,-17),Vector3(0,12.5,-35),Vector3(0,12.5,-54),Vector3(-27,10,-56),Vector3(27,10,-35),Vector3(27,10,-57)]:
		_cylinder("Hanging brass lantern",p,0.5,1.2,"gold")
		var light := OmniLight3D.new()
		light.position = p+Vector3(0,-1,0)
		light.light_color = Color(1,0.72,0.42)
		light.light_energy = 0.55
		light.omni_range = 9
		add_child(light)

func _lighting() -> void:
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-48,-28,0)
	key.light_color = Color(1,0.91,0.78)
	key.light_energy = 0.72
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 75
	add_child(key)
