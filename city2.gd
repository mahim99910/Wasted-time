extends Node3D
# City 2 — Royal Citadel. Custom architectural mesh rebuild for Godot 4.3.
# No vegetation. Uses the shared world/day-night lighting from main.gd.

const C := {
	"limestone": Color(0.49, 0.43, 0.35),
	"light_stone": Color(0.63, 0.56, 0.45),
	"shadow_stone": Color(0.34, 0.32, 0.30),
	"marble": Color(0.56, 0.57, 0.54),
	"slate": Color(0.075, 0.105, 0.15),
	"slate_blue": Color(0.105, 0.16, 0.22),
	"gold": Color(0.48, 0.32, 0.13),
	"gold_light": Color(0.68, 0.51, 0.25),
	"glass": Color(0.055, 0.19, 0.25),
	"glass_light": Color(0.16, 0.31, 0.34),
	"wood": Color(0.12, 0.065, 0.035),
	"red": Color(0.25, 0.045, 0.06),
	"carpet": Color(0.22, 0.045, 0.055),
	"paving": Color(0.35, 0.33, 0.30),
	"paving_light": Color(0.43, 0.40, 0.35)
}
var materials: Dictionary = {}
var gate_left_hinge: AnimatableBody3D
var gate_right_hinge: AnimatableBody3D
var gate_action_button: Button
var gate_open := false
var gate_animating := false
var gate_player_near := false
var gate_interaction_point := Vector3(0.0, 1.0, -7.05)

func _ready() -> void:
	_make_materials()
	_build_forecourt()
	_build_palace_shell()
	_build_front_wall_infill()
	_build_front_facade()
	_build_architecture_details()
	_build_towers()
	_build_roofs()
	_build_entrance()
	_build_gate_model()
	_build_gate_collision()
	_build_interiors()
	_build_mezzanine()
	# Deliberately no local directional light: main.gd owns the day/night sun.
	# A second sun was the major source of City 2's washed-out lighting.

func _process(_delta: float) -> void:
	# Poll the main-scene Player directly; Area3D signals were unreliable on mobile.
	var player := get_parent().get_node_or_null("Player") as CharacterBody3D
	var near := false
	if is_instance_valid(player) and visible and process_mode != Node.PROCESS_MODE_DISABLED:
		var p := to_local(player.global_position)
		var dxz := Vector2(p.x - gate_interaction_point.x, p.z - gate_interaction_point.z).length()
		near = dxz <= 16.0 and absf(p.y - gate_interaction_point.y) <= 8.0
	gate_player_near = near
	if is_instance_valid(gate_action_button):
		gate_action_button.visible = near


func _make_materials() -> void:
	for key in C:
		var m := StandardMaterial3D.new()
		m.albedo_color = C[key]
		m.roughness = 0.82
		if key == "gold" or key == "gold_light":
			m.metallic = 0.42
			m.roughness = 0.48
		if key == "glass" or key == "glass_light":
			m.roughness = 0.32
		if key == "slate" or key == "slate_blue" or key == "glass":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
		materials[key] = m

func _box(label: String, pos: Vector3, size: Vector3, mat: String, solid := false) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = bm
	mi.material_override = materials[mat]
	mi.position = pos
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.name = label + "_Body"
		body.position = pos
		var shape := BoxShape3D.new()
		shape.size = size
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		add_child(body)

func _cylinder(label: String, pos: Vector3, radius: float, height: float, mat: String, sides := 12, solid := false) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = sides
	cm.rings = 1
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = cm
	mi.material_override = materials[mat]
	mi.position = pos
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		add_child(body)

func _mesh_instance(label: String, mesh: ArrayMesh, pos: Vector3, mat: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.material_override = materials[mat]
	mi.position = pos
	add_child(mi)

# Pointed-arch silhouette, custom triangulated mesh rather than a scaled box.
func _arch_points(w: float, h: float) -> Array[Vector2]:
	return [
		Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0),
		Vector2(w * 0.5, h * 0.57), Vector2(w * 0.43, h * 0.73),
		Vector2(w * 0.29, h * 0.88), Vector2(0, h),
		Vector2(-w * 0.29, h * 0.88), Vector2(-w * 0.43, h * 0.73),
		Vector2(-w * 0.5, h * 0.57)
	]

func _arch_fill_mesh(w: float, h: float) -> ArrayMesh:
	var pts := _arch_points(w, h)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, pts.size() - 1):
		st.set_normal(Vector3(0, 0, 1))
		st.add_vertex(Vector3(pts[0].x, pts[0].y, 0))
		st.add_vertex(Vector3(pts[i].x, pts[i].y, 0))
		st.add_vertex(Vector3(pts[i + 1].x, pts[i + 1].y, 0))
	st.generate_normals()
	return st.commit()

func _arch_ring_mesh(w: float, h: float, border: float) -> ArrayMesh:
	var outer := _arch_points(w, h)
	var inner := _arch_points(w - border * 2.0, h - border * 1.55)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(outer.size()):
		var j := (i + 1) % outer.size()
		var a := outer[i]
		var b := outer[j]
		var c := inner[j]
		var d := inner[i]
		for p in [a, b, c, a, c, d]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(p.x, p.y, 0))
	st.generate_normals()
	return st.commit()

func _arch_window(label: String, x: float, y: float, z: float, w: float, h: float, face: String) -> void:
	var rot := 0.0
	var offset := Vector3.ZERO
	if face == "front":
		offset = Vector3(x, y, z)
	elif face == "left":
		rot = -PI * 0.5
		offset = Vector3(x, y, z)
	elif face == "right":
		rot = PI * 0.5
		offset = Vector3(x, y, z)
	var root := Node3D.new()
	root.name = label
	root.position = offset
	root.rotation.y = rot
	add_child(root)
	_mesh_instance_child(root, "Recessed lancet glass", _arch_fill_mesh(w, h), Vector3(0, 0, 0), "glass")
	_mesh_instance_child(root, "Carved stone arch surround", _arch_ring_mesh(w + 0.9, h + 0.55, 0.42), Vector3(0, 0, -0.035), "light_stone")
	_box_child(root, "Window central mullion", Vector3(0, h * 0.38, 0.035), Vector3(0.12, h * 0.72, 0.12), "gold")
	_box_child(root, "Window crossbar", Vector3(0, h * 0.43, 0.045), Vector3(w * 0.78, 0.12, 0.12), "gold")

func _mesh_instance_child(parent: Node3D, label: String, mesh: ArrayMesh, pos: Vector3, mat: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = mesh
	mi.material_override = materials[mat]
	mi.position = pos
	parent.add_child(mi)

func _box_child(parent: Node3D, label: String, pos: Vector3, size: Vector3, mat: String) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = bm
	mi.material_override = materials[mat]
	mi.position = pos
	parent.add_child(mi)

# A custom extruded gable roof with two sloped planes and end caps.
func _gable_roof(label: String, center: Vector3, width: float, depth: float, rise: float, mat: String) -> void:
	var x := width * 0.5
	var z := depth * 0.5
	var p := [
		Vector3(-x, 0, -z), Vector3(x, 0, -z), Vector3(0, rise, -z),
		Vector3(-x, 0, z), Vector3(x, 0, z), Vector3(0, rise, z)
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := [
		[0, 2, 5, 0, 5, 3], [2, 1, 4, 2, 4, 5],
		[0, 1, 2], [3, 5, 4], [0, 3, 4, 0, 4, 1]
	]
	for face in faces:
		for idx in face:
			st.add_vertex(p[idx])
	st.generate_normals()
	var mesh := st.commit()
	_mesh_instance(label, mesh, center, mat)

func _dome_mesh(radius: float, height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 8
	var segments := 20
	for ring in range(rings):
		var t0 := float(ring) / float(rings)
		var t1 := float(ring + 1) / float(rings)
		var y0 := height * t0
		var y1 := height * t1
		var r0 := radius * sqrt(maxf(0.0, 1.0 - t0 * t0))
		var r1 := radius * sqrt(maxf(0.0, 1.0 - t1 * t1))
		for seg in range(segments):
			var a0 := TAU * float(seg) / float(segments)
			var a1 := TAU * float(seg + 1) / float(segments)
			var v00 := Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var v01 := Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var v10 := Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var v11 := Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			for v in [v00, v10, v11, v00, v11, v01]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()

func _build_forecourt() -> void:
	_box("Stone foundation", Vector3(0, -0.65, 8), Vector3(142, 1.3, 120), "paving", true)
	_box("Processional court", Vector3(0, 0.03, 24), Vector3(92, 0.12, 78), "paving_light")
	# Warm grey stone paving with darker joints, not a flat blue runway.
	var dark_transforms: Array[Transform3D] = []
	var light_transforms: Array[Transform3D] = []
	for x in range(-11, 12):
		for z in range(0, 13):
			var px := float(x) * 4.0
			var pz := float(z) * 5.8
			var xf := Transform3D(Basis.IDENTITY, Vector3(px, 0.14, pz))
			if (x + z) % 3 == 0:
				light_transforms.append(xf)
			else:
				dark_transforms.append(xf)
	_add_paving_batch("paving", dark_transforms)
	_add_paving_batch("paving_light", light_transforms)
	_box("Dark processional inlay", Vector3(0, 0.22, 24), Vector3(10.5, 0.08, 74), "slate_blue")
	for side in [-1, 1]:
		_box("Processional gold edge", Vector3(float(side) * 5.45, 0.28, 24), Vector3(0.12, 0.04, 74), "gold")
		_box("Outer court low wall", Vector3(float(side) * 36, 0.8, 25), Vector3(0.8, 1.5, 68), "light_stone", true)
		for i in range(9):
			var zz := -7.0 + float(i) * 8.0
			_cylinder("Carved court pier", Vector3(float(side) * 36, 1.8, zz), 0.48, 2.0, "light_stone", 8, true)
			_cylinder("Pier gold collar", Vector3(float(side) * 36, 2.75, zz), 0.55, 0.16, "gold", 8)
	# Matched heraldic obelisks frame the central approach.
	for side in [-1, 1]:
		var xx := float(side) * 19.0
		_box("Heraldic plinth", Vector3(xx, 1.0, 11), Vector3(4.2, 2.0, 4.2), "shadow_stone", true)
		_box("Obelisk shaft", Vector3(xx, 4.1, 11), Vector3(1.35, 5.8, 1.35), "light_stone")
		_box("Obelisk gold collar", Vector3(xx, 7.1, 11), Vector3(1.7, 0.28, 1.7), "gold")
		var tip := CylinderMesh.new()
		tip.top_radius = 0.0
		tip.bottom_radius = 0.92
		tip.height = 2.1
		tip.radial_segments = 4
		var tip_node := MeshInstance3D.new()
		tip_node.mesh = tip
		tip_node.position = Vector3(xx, 8.25, 11)
		tip_node.material_override = materials["slate"]
		add_child(tip_node)

func _add_paving_batch(mat: String, transforms: Array[Transform3D]) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var tile := BoxMesh.new()
	tile.size = Vector3(3.88, 0.12, 5.62)
	mm.mesh = tile
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var inst := MultiMeshInstance3D.new()
	inst.name = "Batched limestone paving"
	inst.multimesh = mm
	inst.material_override = materials[mat]
	add_child(inst)

func _build_palace_shell() -> void:
	# The palace has a deep central hall and two separate side wings.
	_box("Palace raised plinth", Vector3(0, 0.8, -39), Vector3(82, 1.6, 68), "shadow_stone", true)
	_box("Continuous interior floor", Vector3(0, 1.72, -39), Vector3(76, 0.28, 62), "marble", true)
	# Main side/rear walls; front wall is built as separated bays around real door openings.
	_box("West outer wall", Vector3(-37.8, 8.8, -39), Vector3(1.4, 14, 62), "limestone", true)
	_box("East outer wall", Vector3(37.8, 8.8, -39), Vector3(1.4, 14, 62), "limestone", true)
	_box("Rear outer wall", Vector3(0, 8.8, -70), Vector3(76, 14, 1.4), "limestone", true)
	# Main front wall is split into piers, leaving a 14m central entrance.
	for x in [-32.0, -22.0, -12.0, 12.0, 22.0, 32.0]:
		_box("Front wall pier", Vector3(x, 8.8, -7.8), Vector3(8, 14, 1.4), "limestone", true)
	_box("Front wall above portal", Vector3(0, 16.2, -7.8), Vector3(16, 2.8, 1.4), "limestone", true)
	# Upper central keep and wings create a stepped skyline rather than a flat box.
	_box("West wing upper mass", Vector3(-23, 16.5, -39), Vector3(28, 3.8, 56), "light_stone")
	_box("East wing upper mass", Vector3(23, 16.5, -39), Vector3(28, 3.8, 56), "light_stone")
	_box("Central keep upper mass", Vector3(0, 19.2, -39), Vector3(34, 9.2, 35), "light_stone")
	_box("Central keep dark belt", Vector3(0, 14.2, -39), Vector3(35, 0.5, 36), "gold")
	_box("West wing shadow belt", Vector3(-23, 14.3, -39), Vector3(28.5, 0.32, 57), "gold")
	_box("East wing shadow belt", Vector3(23, 14.3, -39), Vector3(28.5, 0.32, 57), "gold")

func _build_front_facade() -> void:
	# Central portal: layered, recessed, pointed arch with dark inner reveal.
	# Keep the portal opening visually empty. The old full rectangular slate panel\n	# looked like a second closed gate even when both hinged leaves were open.
	_mesh_instance("Monumental pointed portal surround", _arch_ring_mesh(15.4, 14.5, 1.35), Vector3(0, 2.0, -6.78), "light_stone")
	_mesh_instance("Portal inner arch", _arch_ring_mesh(12.4, 12.0, 0.55), Vector3(0, 2.0, -6.72), "gold")
	# Carved entrance piers and capitals.
	for side in [-1, 1]:
		var xx := float(side) * 8.8
		_box("Portal pier lower plinth", Vector3(xx, 2.2, -7.1), Vector3(2.6, 1.2, 2.8), "shadow_stone")
		_box("Portal pier shaft", Vector3(xx, 8.2, -7.1), Vector3(1.55, 10.8, 1.8), "light_stone", true)
		_box("Portal pier capital", Vector3(xx, 14.0, -7.1), Vector3(2.5, 0.9, 2.6), "gold")
		_box("Portal pier abacus", Vector3(xx, 14.7, -7.1), Vector3(3.1, 0.45, 3.0), "marble")
	# Broad central gable with a raised heraldic crest.
	_gable_roof("Portal crown gable", Vector3(0, 16.8, -7.7), 24, 3.5, 5.2, "slate")
	_box("Royal crest shield", Vector3(0, 19.2, -5.75), Vector3(3.4, 3.8, 0.5), "slate_blue")
	_mesh_instance("Crest pointed gold frame", _arch_ring_mesh(3.7, 4.1, 0.35), Vector3(0, 17.35, -5.45), "gold")
	_cylinder("Crest crown boss", Vector3(0, 20.0, -5.25), 0.48, 0.35, "gold", 12)

func _build_architecture_details() -> void:
	# Recessed pointed windows in each wing, each with its own carved surround.
	for side in [-1, 1]:
		for z in [-18.0, -32.0, -47.0, -61.0]:
			var x := float(side) * 37.02
			_arch_window("Wing lancet window", x, 5.0, z, 3.2, 7.3, "left" if side < 0 else "right")
			_box("Wing buttress base", Vector3(float(side) * 36.9, 2.1, z - 2.1), Vector3(1.8, 1.2, 1.9), "shadow_stone")
			_box("Wing buttress shaft", Vector3(float(side) * 36.9, 8.0, z - 2.1), Vector3(1.05, 10.8, 1.2), "light_stone")
			_box("Wing buttress cap", Vector3(float(side) * 36.9, 13.8, z - 2.1), Vector3(1.65, 0.8, 1.8), "gold")
	# Front-facing bays use tall lancets with deep stone hoods.
	for side in [-1, 1]:
		for x in [float(side) * 15.5, float(side) * 25.0, float(side) * 33.0]:
			_arch_window("Front royal lancet", x, 4.8, -6.98, 3.2, 7.2, "front")
			_box("Front window sill", Vector3(x, 4.65, -6.55), Vector3(4.2, 0.35, 0.8), "gold")
			_box("Front window hood", Vector3(x, 12.35, -6.65), Vector3(4.0, 0.45, 0.9), "light_stone")
	# Upper central keep has a second register of larger windows.
	for x in [-11.0, -5.5, 5.5, 11.0]:
		_arch_window("Keep upper lancet", x, 17.0, -21.45, 3.1, 7.0, "front")
	# Layered belt courses and repeated stone corbels give the facade real depth.
	for y in [3.0, 14.2, 16.2]:
		_box("Continuous carved string course", Vector3(0, y, -7.05), Vector3(74, 0.38, 0.8), "gold")
	for x in range(-34, 35, 4):
		_box("Roofline corbel", Vector3(float(x), 14.75, -7.2), Vector3(0.9, 0.8, 1.0), "shadow_stone")

func _build_towers() -> void:
	# Octagonal towers with stepped drums and multi-ring spires; no primitive cone roofs.
	for p in [Vector3(-33, 0, -12), Vector3(33, 0, -12), Vector3(-33, 0, -66), Vector3(33, 0, -66)]:
		_cylinder("Octagonal tower foundation", Vector3(p.x, 1.0, p.z), 5.4, 2.0, "shadow_stone", 8, true)
		_cylinder("Tower base torus course", Vector3(p.x, 2.15, p.z), 4.9, 0.42, "gold", 8)
		_cylinder("Octagonal tower shaft", Vector3(p.x, 10.2, p.z), 4.2, 16.0, "light_stone", 8, true)
		_cylinder("Tower mid-level belt", Vector3(p.x, 17.5, p.z), 4.65, 0.45, "shadow_stone", 8)
		_cylinder("Tower crown gallery", Vector3(p.x, 19.0, p.z), 5.2, 1.0, "slate_blue", 8)
		_cylinder("Gallery gold balustrade ring", Vector3(p.x, 19.7, p.z), 5.25, 0.22, "gold", 8)
		for i in range(8):
			var a := TAU * float(i) / 8.0
			var q := Vector3(p.x + cos(a) * 4.7, 20.35, p.z + sin(a) * 4.7)
			_cylinder("Gallery baluster", q, 0.18, 1.1, "light_stone", 8)
		_cylinder("Upper octagonal lantern drum", Vector3(p.x, 23.0, p.z), 3.25, 5.0, "limestone", 8)
		_cylinder("Lantern drum dark band", Vector3(p.x, 25.45, p.z), 3.55, 0.34, "gold", 8)
		_mesh_instance("Layered curved spire", _dome_mesh(3.35, 5.2), Vector3(p.x, 25.5, p.z), "slate")
		_cylinder("Spire upper collar", Vector3(p.x, 30.9, p.z), 0.9, 0.38, "gold", 8)
		_cylinder("Tower finial shaft", Vector3(p.x, 32.0, p.z), 0.16, 2.0, "gold", 8)
	# Central dome is a larger ribbed silhouette over the keep.
	_cylinder("Central dome drum", Vector3(0, 24.2, -39), 8.8, 3.2, "slate_blue", 16)
	_cylinder("Central dome lower ring", Vector3(0, 22.7, -39), 9.35, 0.42, "gold", 16)
	_mesh_instance("Grand royal dome", _dome_mesh(8.7, 8.0), Vector3(0, 25.8, -39), "slate")
	_cylinder("Grand dome crown", Vector3(0, 34.0, -39), 1.1, 0.5, "gold", 12)
	_cylinder("Grand dome finial", Vector3(0, 35.0, -39), 0.18, 1.8, "gold", 12)

func _build_roofs() -> void:
	# Roof masses are steep gables, with visible ridge caps and eaves.
	_gable_roof("West wing slate roof", Vector3(-23, 18.5, -39), 31, 61, 5.5, "slate")
	_gable_roof("East wing slate roof", Vector3(23, 18.5, -39), 31, 61, 5.5, "slate")
	_gable_roof("Central keep roof", Vector3(0, 23.8, -39), 38, 39, 7.0, "slate_blue")
	_box("West wing eave cornice", Vector3(-23, 18.45, -39), Vector3(32, 0.55, 62), "gold")
	_box("East wing eave cornice", Vector3(23, 18.45, -39), Vector3(32, 0.55, 62), "gold")
	_box("Keep eave cornice", Vector3(0, 23.7, -39), Vector3(39, 0.5, 40), "gold")

func _build_entrance() -> void:
	# Broad, continuous steps: each tread overlaps the next and has a solid collision.
	for i in range(9):
		var z := 5.0 - float(i) * 1.45
		var y := 0.24 + float(i) * 0.22
		_box("Monumental entrance stair tread", Vector3(0, y, z), Vector3(22, 0.48, 1.72), "marble", true)
		_box("Carved stair nosing", Vector3(0, y + 0.25, z - 0.76), Vector3(22, 0.12, 0.18), "gold")
	_box("Entrance upper landing", Vector3(0, 2.05, -8.2), Vector3(22, 0.38, 4.2), "marble", true)
	for side in [-1, 1]:
		var x := float(side) * 11.8
		_box("Stair balustrade base", Vector3(x, 1.2, -1.1), Vector3(0.75, 1.9, 14), "light_stone", true)
		for i in range(8):
			var z := 4.1 - float(i) * 1.45
			var y := 2.0 + float(i) * 0.22
			_cylinder("Carved baluster", Vector3(x, y, z), 0.22, 1.0, "light_stone", 8, true)
		_box("Gold stair handrail", Vector3(x, 2.7, -1.1), Vector3(0.35, 0.32, 14), "gold")
	# Door opening is 14m wide and unobstructed; the portal frame surrounds it.
	_box("Entry vestibule floor", Vector3(0, 1.94, -13.5), Vector3(14, 0.28, 10), "marble", true)

func _build_interiors() -> void:
	# Room dividers create distinct chambers while preserving broad walk-through doors.
	for z in [-29.0, -47.0, -68.0]:
		for side in [-1, 1]:
			var sx := float(side)
			_box("Side chamber partition A", Vector3(sx * 32.5, 6.8, z), Vector3(7, 10.2, 0.7), "limestone", true)
			_box("Side chamber partition B", Vector3(sx * 21.5, 6.8, z), Vector3(7, 10.2, 0.7), "limestone", true)
			_mesh_instance("Side chamber pointed doorway", _arch_ring_mesh(4.8, 8.6, 0.48), Vector3(sx * 27.0, 1.8, z + 0.42), "light_stone")
	# Coffered ceilings close the interior volume and give each wing a readable scale.
	_box("Central gallery ceiling", Vector3(0, 15.0, -39), Vector3(27.5, 0.55, 59), "slate")
	_box("West wing ceiling", Vector3(-27.0, 15.0, -39), Vector3(19.0, 0.55, 59), "slate")
	_box("East wing ceiling", Vector3(27.0, 15.0, -39), Vector3(19.0, 0.55, 59), "slate")
	for z in [-20.0, -30.0, -40.0, -50.0, -60.0]:
		_box("Central ceiling cross rib", Vector3(0, 14.55, z), Vector3(27.0, 0.38, 0.55), "gold")
		for side in [-1, 1]:
			_box("Wing ceiling cross rib", Vector3(float(side) * 27.0, 14.55, z), Vector3(18.0, 0.38, 0.55), "gold")
	# The interior uses a clear central gallery with connected side-room openings.
	_box("Main entrance hall carpet", Vector3(0, 1.91, -18), Vector3(10, 0.08, 9), "carpet")
	_box("Audience hall carpet", Vector3(0, 1.91, -36), Vector3(12, 0.08, 15), "carpet")
	_box("Throne hall carpet", Vector3(0, 1.91, -57), Vector3(15, 0.08, 18), "carpet")
	# Pillar pairs line the central hall without blocking its route.
	for z in [-20.0, -31.0, -43.0, -54.0]:
		for side in [-1, 1]:
			var x := float(side) * 13.0
			_cylinder("Hall column foot", Vector3(x, 2.25, z), 1.15, 0.55, "gold", 12)
			_cylinder("Tall fluted hall column", Vector3(x, 8.1, z), 0.72, 11.3, "light_stone", 12, true)
			_cylinder("Hall column capital", Vector3(x, 14.0, z), 1.25, 0.75, "gold", 12)
	# Side rooms are enclosed at the back and sides, with open access from the gallery.
	_box("West library rear wall", Vector3(-29, 7.2, -65), Vector3(16, 10.8, 0.8), "limestone", true)
	_box("West library outer wall", Vector3(-36, 7.2, -56), Vector3(0.8, 10.8, 18), "limestone", true)
	_box("Library carpet", Vector3(-29, 1.92, -57), Vector3(13, 0.08, 15), "carpet")
	for z in [-62.0, -53.0]:
		_box("Library bookcase", Vector3(-35.1, 5.4, z), Vector3(0.55, 7, 6.2), "wood", true)
		for y in [2.6, 4.0, 5.4, 6.8]:
			_box("Library shelf", Vector3(-34.7, y, z), Vector3(0.45, 0.16, 6.0), "gold")
			for j in range(6):
				_box("Leather-bound volume", Vector3(-34.35, y + 0.42, z - 2.4 + float(j) * 0.8), Vector3(0.2, 0.68, 0.48), "red" if j % 2 == 0 else "slate_blue")
	# Council room and dining room in the east wing.
	_box("Council chamber carpet", Vector3(29, 1.92, -36), Vector3(13, 0.08, 15), "slate_blue")
	_box("Royal council table", Vector3(29, 2.65, -36), Vector3(5.8, 0.9, 10), "wood", true)
	for z in [-40.0, -36.0, -32.0]:
		for x in [25.5, 32.5]:
			_box("Council chair", Vector3(x, 2.35, z), Vector3(1.2, 1.2, 1.2), "red", true)
	_box("Royal dining chamber carpet", Vector3(29, 1.92, -57), Vector3(13, 0.08, 15), "carpet")
	_box("Royal dining table", Vector3(29, 2.65, -57), Vector3(5.4, 0.9, 10), "wood", true)
	for z in [-61.0, -57.0, -53.0]:
		_box("Dining chair", Vector3(25.3, 2.3, z), Vector3(1.2, 1.1, 1.2), "light_stone", true)
		_box("Dining chair", Vector3(32.7, 2.3, z), Vector3(1.2, 1.1, 1.2), "light_stone", true)
	# Private chamber in the west front wing.
	_box("Private chamber carpet", Vector3(-28, 1.92, -22), Vector3(13, 0.08, 14), "carpet")
	_box("Royal bed frame", Vector3(-28, 2.55, -22), Vector3(5.2, 0.8, 7), "wood", true)
	_box("Royal bed canopy", Vector3(-28, 5.4, -22), Vector3(6, 0.25, 7.8), "red")
	# Throne hall focal point with layered dais and an ornate silhouette.
	_box("Throne hall raised dais", Vector3(0, 2.45, -63), Vector3(19, 1.0, 10), "slate_blue", true)
	_box("Throne dais gold step", Vector3(0, 3.1, -63), Vector3(16, 0.42, 8), "gold", true)
	_box("Throne seat", Vector3(0, 4.0, -65.0), Vector3(4.2, 0.75, 3.2), "red", true)
	_box("Throne high back", Vector3(0, 6.3, -66.0), Vector3(3.8, 4.5, 0.55), "gold")
	_box("Throne velvet inset", Vector3(0, 6.35, -65.68), Vector3(3.0, 3.65, 0.16), "red")
	for side in [-1, 1]:
		_box("Throne arm", Vector3(float(side) * 2.15, 4.8, -65.0), Vector3(0.65, 1.8, 2.7), "gold", true)
		_cylinder("Throne finial", Vector3(float(side) * 2.15, 5.9, -65), 0.42, 0.7, "gold", 8)
	_box("Throne canopy", Vector3(0, 9.0, -66), Vector3(7.4, 0.55, 4.4), "slate")
	# Gold and stone coffered ceiling ribs make the throne room read as a hall.
	for x in [-12.0, -6.0, 0.0, 6.0, 12.0]:
		_box("Throne ceiling rib", Vector3(x, 14.7, -58), Vector3(0.45, 0.6, 22), "gold")


func _build_mezzanine() -> void:
	# Walkable upper galleries with continuous collision and two stair connections.
	for side in [-1, 1]:
		var sx := float(side)
		_box("Upper gallery stone floor", Vector3(sx * 27.0, 10.35, -39), Vector3(18.5, 0.45, 58), "marble", true)
		_box("Upper gallery outer parapet", Vector3(sx * 36.0, 11.35, -39), Vector3(0.55, 1.55, 58), "light_stone", true)
		_box("Upper gallery inner rail base", Vector3(sx * 17.9, 11.0, -39), Vector3(0.35, 0.75, 58), "gold", true)
		var ramp_body := StaticBody3D.new()
		ramp_body.name = "Upper gallery continuous stair ramp"
		ramp_body.position = Vector3(sx * 17.2, 6.4, -21.5)
		ramp_body.rotation.x = 0.464
		var ramp_shape := BoxShape3D.new()
		ramp_shape.size = Vector3(3.0, 0.42, 17.2)
		var ramp_collision := CollisionShape3D.new()
		ramp_collision.shape = ramp_shape
		ramp_body.add_child(ramp_collision)
		add_child(ramp_body)
		for i in range(18):
			var z := -14.0 - float(i) * 0.88
			var y := 2.35 + float(i) * 0.45
			_box("Upper gallery stair tread", Vector3(sx * 17.2, y, z), Vector3(3.0, 0.5, 1.02), "marble")
			_box("Upper stair gold nosing", Vector3(sx * 17.2, y + 0.26, z - 0.45), Vector3(3.0, 0.10, 0.12), "gold")
		_box("Upper stair handrail", Vector3(sx * 15.45, 6.4, -21.5), Vector3(0.25, 0.25, 17.5), "gold")
		_box("Upper gallery cross balcony", Vector3(sx * 27.0, 11.35, -16.5), Vector3(18.5, 1.4, 0.45), "light_stone", true)
		for z in [-24.0, -38.0, -52.0, -65.0]:
			_box("Upper gallery carved panel", Vector3(sx * 36.45, 12.7, z), Vector3(0.18, 1.7, 5.0), "gold")


func _build_gate_model() -> void:
	# Keep the uploaded model's frame and decorative glass. Hide its static
	# Door2 surface so the two hinged leaves below can animate separately.
	var gate_resource := load("res://Door and Frame 3.obj")
	if gate_resource == null:
		push_error("Palace gate OBJ could not be loaded.")
		return

	if gate_resource is PackedScene:
		var gate_instance := (gate_resource as PackedScene).instantiate()
		gate_instance.name = "PalaceGateFrameModel"
		gate_instance.position = Vector3(0.0, 2.16, -7.05)
		gate_instance.scale = Vector3(0.035, 0.035, 0.035)
		add_child(gate_instance)
		_hide_named_door_meshes(gate_instance)
	elif gate_resource is Mesh:
		var gate_mesh := MeshInstance3D.new()
		gate_mesh.name = "PalaceGateFrameModel"
		gate_mesh.mesh = gate_resource
		gate_mesh.position = Vector3(0.0, 2.16, -7.05)
		gate_mesh.scale = Vector3(0.035, 0.035, 0.035)
		add_child(gate_mesh)
		# OBJ groups are imported as surfaces; Door2 is the third group.
		if gate_resource.get_surface_count() > 2:
			var invisible := StandardMaterial3D.new()
			invisible.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			invisible.albedo_color = Color(1.0, 1.0, 1.0, 0.0)
			invisible.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
			gate_mesh.set_surface_override_material(2, invisible)
	else:
		push_error("Palace gate OBJ imported as an unsupported resource type: " + str(gate_resource.get_class()))

	_create_hinged_gate_leaf(true)
	_create_hinged_gate_leaf(false)
	_build_gate_interaction()


func _hide_named_door_meshes(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and (child.name.to_lower().contains("door2") or child.name.to_lower().contains("door_leaf")):
			(child as MeshInstance3D).visible = false
		_hide_named_door_meshes(child)


func _create_hinged_gate_leaf(is_left: bool) -> void:
	# Two 6.1m leaves cover the 12.2m entrance and rotate on their own hinges.
	var hinge := AnimatableBody3D.new()
	hinge.name = "LeftSwingingGate" if is_left else "RightSwingingGate"
	hinge.collision_layer = 1
	hinge.collision_mask = 1
	hinge.position = Vector3(-8.0 if is_left else 8.0, 8.8, -7.05)

	var leaf_width := 8.0
	var leaf_height := 13.5
	var leaf_x := leaf_width * 0.5 if is_left else -leaf_width * 0.5

	var panel := MeshInstance3D.new()
	panel.name = "GateDoorVisual"
	var panel_mesh := BoxMesh.new()
	panel_mesh.size = Vector3(leaf_width, leaf_height, 0.48)
	panel.mesh = panel_mesh
	panel.material_override = materials["wood"]
	panel.position.x = leaf_x
	hinge.add_child(panel)

	# Decorative metal cross-bands and a central vertical brace.
	for y in [-5.2, -1.8, 1.8, 5.2]:
		var band := MeshInstance3D.new()
		var band_mesh := BoxMesh.new()
		band_mesh.size = Vector3(leaf_width, 0.22, 0.12)
		band.mesh = band_mesh
		band.material_override = materials["gold"]
		band.position = Vector3(leaf_x, y, -0.29)
		hinge.add_child(band)

	var brace := MeshInstance3D.new()
	var brace_mesh := BoxMesh.new()
	brace_mesh.size = Vector3(0.24, leaf_height, 0.14)
	brace.mesh = brace_mesh
	brace.material_override = materials["gold_light"]
	brace.position = Vector3(leaf_x, 0.0, -0.30)
	hinge.add_child(brace)

	var collision := CollisionShape3D.new()
	collision.name = "MovingDoorCollision"
	var shape := BoxShape3D.new()
	shape.size = Vector3(leaf_width, leaf_height, 0.8)
	collision.shape = shape
	collision.position = Vector3(leaf_x, 0.0, 0.0)
	hinge.add_child(collision)
	add_child(hinge)

	if is_left:
		gate_left_hinge = hinge
	else:
		gate_right_hinge = hinge


func _build_gate_collision() -> void:
	# Side jambs and lintel stay solid. The two swinging bodies carry the
	# door collision and rotate clear of the doorway when opened.
	var frame := StaticBody3D.new()
	frame.name = "PalaceGateFrameCollision"
	frame.collision_layer = 1
	frame.collision_mask = 1

	var left_jamb := BoxShape3D.new()
	left_jamb.size = Vector3(0.8, 13.8, 1.8)
	var left_shape := CollisionShape3D.new()
	left_shape.name = "LeftGateJambCollision"
	left_shape.shape = left_jamb
	left_shape.position = Vector3(-8.0, 8.9, -7.05)
	frame.add_child(left_shape)

	var right_jamb := BoxShape3D.new()
	right_jamb.size = Vector3(0.8, 13.8, 1.8)
	var right_shape := CollisionShape3D.new()
	right_shape.name = "RightGateJambCollision"
	right_shape.shape = right_jamb
	right_shape.position = Vector3(8.0, 8.9, -7.05)
	frame.add_child(right_shape)

	var lintel := BoxShape3D.new()
	lintel.size = Vector3(16.0, 1.0, 1.8)
	var lintel_shape := CollisionShape3D.new()
	lintel_shape.name = "GateLintelCollision"
	lintel_shape.shape = lintel
	lintel_shape.position = Vector3(0.0, 16.3, -7.05)
	frame.add_child(lintel_shape)
	add_child(frame)


func _build_gate_interaction() -> void:
	var layer := CanvasLayer.new()
	layer.name = "GateInteractionUI"
	layer.layer = 20
	add_child(layer)
	var button := Button.new()
	button.name = "GateActionButton"
	button.text = "OPEN GATE"
	button.custom_minimum_size = Vector2(240, 72)
	button.anchor_left = 0.5
	button.anchor_right = 0.5
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = -120
	button.offset_right = 120
	button.offset_top = -150
	button.offset_bottom = -78
	button.size = Vector2(240, 72)
	button.visible = false
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Color(0.12, 0.08, 0.04))
	button.add_theme_stylebox_override("normal", _gate_button_style(Color(0.82, 0.66, 0.34)))
	button.add_theme_stylebox_override("hover", _gate_button_style(Color(0.94, 0.78, 0.45)))
	button.add_theme_stylebox_override("pressed", _gate_button_style(Color(0.62, 0.46, 0.22)))
	button.pressed.connect(_toggle_gate)
	layer.add_child(button)
	gate_action_button = button


func _gate_button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(0.20, 0.14, 0.07)
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	return style


func _on_gate_player_entered(body: Node3D) -> void:
	if body is CharacterBody3D and body.name == "Player":
		gate_player_near = true
		if is_instance_valid(gate_action_button):
			gate_action_button.visible = true


func _on_gate_player_exited(body: Node3D) -> void:
	if body is CharacterBody3D and body.name == "Player":
		gate_player_near = false
		if is_instance_valid(gate_action_button):
			gate_action_button.visible = false


func _toggle_gate() -> void:
	if gate_animating or not gate_player_near:
		return
	gate_animating = true
	gate_open = not gate_open
	gate_action_button.disabled = true
	gate_action_button.text = "CLOSING..." if not gate_open else "OPENING..."

	var target_left := deg_to_rad(-82.0) if gate_open else 0.0
	var target_right := deg_to_rad(82.0) if gate_open else 0.0
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(gate_left_hinge, "rotation:y", target_left, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(gate_right_hinge, "rotation:y", target_right, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.finished.connect(_on_gate_animation_finished)


func _on_gate_animation_finished() -> void:
	gate_animating = false
	if is_instance_valid(gate_action_button):
		gate_action_button.disabled = false
		gate_action_button.text = "CLOSE GATE" if gate_open else "OPEN GATE"


func _build_front_wall_infill() -> void:
	# Close the four unintended 2m gaps between the front facade piers.
	# These infill panels sit behind the decorative lancet windows.
	for x in [-27.0, -17.0, 17.0, 27.0]:
		_box("Front facade gap infill", Vector3(x, 8.8, -7.8), Vector3(2.2, 14.0, 1.4), "limestone", true)
