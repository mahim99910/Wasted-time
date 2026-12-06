extends Node3D
# Procedurally builds a walled gothic city. No art assets needed.
# 5x5 blocks around a central plaza (fountain, market stalls, cathedral).
# Many small details are batched into MultiMeshes so phones can handle it.

const PITCH := 40.0
const BLOCK := 30.0
const GRID := 2 # Keep the full 5x5 city layout
const WALL := 105.0
const GOLD := Color(0.9, 0.7, 0.22)

var rng := RandomNumberGenerator.new()
var stones: Array[StandardMaterial3D] = []
var m_roofs: Array[StandardMaterial3D] = []
var m_gold: StandardMaterial3D
var m_bronze: StandardMaterial3D
var m_ground: StandardMaterial3D
var m_slab: StandardMaterial3D
var m_plaza: StandardMaterial3D
var m_stone_light: StandardMaterial3D
var m_chimney: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_glow: StandardMaterial3D
var m_window: StandardMaterial3D
var m_banner: StandardMaterial3D
var m_leaf: StandardMaterial3D
var m_vcol: StandardMaterial3D
var m_timber: StandardMaterial3D
var m_plasters: Array[StandardMaterial3D] = []
var m_ship: StandardMaterial3D

var arch_mesh: ArrayMesh

# Batched instances
var win_xf: Array[Transform3D] = []
var win_col: Array[Color] = []
var frame_xf: Array[Transform3D] = []
var door_xf: Array[Transform3D] = []
var stone_xf: Array[Transform3D] = []
var chim_xf: Array[Transform3D] = []
var trim_xf: Array[Transform3D] = []
var banner_xf: Array[Transform3D] = []
var banner_col: Array[Color] = []
var post_xf: Array[Transform3D] = []
var lamp_xf: Array[Transform3D] = []
var trunk_xf: Array[Transform3D] = []
var leaf_xf: Array[Transform3D] = []
var leaf_col: Array[Color] = []
var shutter_xf: Array[Transform3D] = []
var shutter_col: Array[Color] = []
var awning_xf: Array[Transform3D] = []
var awning_col: Array[Color] = []
var beam_xf: Array[Transform3D] = []
var bloom_xf: Array[Transform3D] = []
var bloom_col: Array[Color] = []

var stone_fine_xf: Array[Transform3D] = []
var beam_fine_xf: Array[Transform3D] = []
var batches: Dictionary = {}
var unit_meshes: Dictionary = {}

var lamp_count := 0
var lights: Array[Dictionary] = []
var ships: Array[Dictionary] = []

func _ready() -> void:
	rng.seed = 20261204
	_make_materials()
	arch_mesh = _make_arch_mesh()
	_build_ground()
	_build_blocks()
	_build_farmhouse()
	_build_plaza()
	_build_stalls()
	_build_trees()
	_build_walls()
	_build_lamps()
	_build_airships()
	_flush_all()

func _build_farmhouse() -> void:
	var model_path := "res://Farm house by Poly by Google - bHyQe5jzdiQ.glb"
	var packed := load(model_path) as PackedScene
	if packed == null:
		push_warning("Farmhouse GLB could not be loaded: " + model_path)
		return
	var farmhouse := packed.instantiate() as Node3D
	if farmhouse == null:
		push_warning("Farmhouse GLB did not instantiate as Node3D.")
		return
	farmhouse.name = "Farmhouse"
	farmhouse.position = Vector3(0.0, 0.0, -40.0)
	farmhouse.scale = Vector3(0.45, 0.45, 0.45)
	add_child(farmhouse)
	_add_farmhouse_collisions(farmhouse)

func _add_farmhouse_collisions(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.mesh != null:
			var body := StaticBody3D.new()
			body.name = "FarmhouseCollision"
			body.transform = child.transform
			var collision := CollisionShape3D.new()
			collision.shape = child.mesh.create_trimesh_shape()
			body.add_child(collision)
			child.get_parent().add_child(body)
		_add_farmhouse_collisions(child)

func _process(delta: float) -> void:
	for s in ships:
		s["ang"] += s["speed"] * delta
		var a: float = s["ang"]
		var node: Node3D = s["node"]
		node.position = Vector3(cos(a) * s["r"], s["y"], sin(a) * s["r"])
		node.rotation.y = -a - PI * 0.5

# Called by main.gd every frame: n = 0 (day) .. 1 (night)
func set_night(n: float) -> void:
	m_window.albedo_color = Color(0.32, 0.38, 0.52).lerp(Color.WHITE, n)
	m_glow.albedo_color = Color(0.55, 0.5, 0.4).lerp(Color(1.0, 0.8, 0.4), n)
	m_gold.emission_energy_multiplier = lerpf(0.05, 0.5, n)
	for l in lights:
		var node: OmniLight3D = l["node"]
		node.light_energy = l["energy"] * n
		node.visible = n > 0.02

# ---------- materials & basic helpers ----------

func _mat(color: Color, metallic := 0.0, rough := 0.8, emissive := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = rough
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emissive
	return m

func _unshaded(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m

func _make_materials() -> void:
	stones = [
		_mat(Color(0.52, 0.48, 0.44)),
		_mat(Color(0.60, 0.54, 0.46)),
		_mat(Color(0.46, 0.46, 0.50)),
	]
	m_roofs = [
		_mat(Color(0.16, 0.20, 0.34), 0.0, 0.6),   # slate blue
		_mat(Color(0.42, 0.17, 0.12), 0.0, 0.7),   # terracotta
		_mat(Color(0.16, 0.38, 0.34), 0.0, 0.6),   # verdigris
	]
	m_gold = _mat(GOLD, 0.3, 0.4, 0.5)
	m_bronze = _mat(Color(0.50, 0.38, 0.14), 0.2, 0.6, 0.1)
	m_ground = _mat(Color(0.30, 0.28, 0.28))
	m_slab = _mat(Color(0.56, 0.52, 0.48))
	m_plaza = _mat(Color(0.68, 0.62, 0.52))
	m_stone_light = _mat(Color(0.66, 0.62, 0.55))
	m_chimney = _mat(Color(0.30, 0.26, 0.26))
	m_wood = _mat(Color(0.26, 0.15, 0.08))
	m_glow = _unshaded(Color(1.0, 0.8, 0.4))
	m_window = _unshaded(Color.WHITE)
	m_window.vertex_color_use_as_albedo = true
	m_window.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_banner = _mat(Color.WHITE, 0.0, 0.9)
	m_banner.vertex_color_use_as_albedo = true
	m_banner.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_leaf = _mat(Color.WHITE, 0.0, 0.9)
	m_leaf.vertex_color_use_as_albedo = true
	m_ship = _mat(Color(0.14, 0.12, 0.18), 0.0, 0.7)
	m_vcol = _mat(Color.WHITE, 0.0, 0.9)
	m_vcol.vertex_color_use_as_albedo = true
	m_timber = _mat(Color(0.16, 0.10, 0.07), 0.0, 0.9)
	m_plasters = [
		_mat(Color(0.86, 0.80, 0.66)),
		_mat(Color(0.82, 0.62, 0.30)),
		_mat(Color(0.78, 0.52, 0.46)),
		_mat(Color(0.60, 0.70, 0.58)),
	]
	# Arch-shaped meshes are double sided so winding never matters
	m_bronze.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_wood.cull_mode = BaseMaterial3D.CULL_DISABLED

# A flat gothic pointed-arch shape (1 x 1 unit, facing +Z)
func _make_arch_mesh() -> ArrayMesh:
	var pts: Array[Vector2] = [
		Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.1), Vector2(0.42, 0.26),
		Vector2(0.25, 0.4), Vector2(0.0, 0.5), Vector2(-0.25, 0.4), Vector2(-0.42, 0.26),
		Vector2(-0.5, 0.1),
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(1, pts.size() - 1):
		for p in [pts[0], pts[i + 1], pts[i]]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(p.x, p.y, 0.0))
	return st.commit()

func _solid_box(pos: Vector3, size: Vector3, mat: Material, collide := true) -> void:
	_batch("box", mat, Transform3D(Basis.from_scale(size), pos))
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		add_child(body)

func _child_box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)
	return mi

func _cone(base: Vector3, radius: float, height: float, mat: Material, segs := 16) -> void:
	_batch("cone%d" % segs, mat, Transform3D(Basis.from_scale(Vector3(radius, height, radius)), base + Vector3(0, height * 0.5, 0)))

func _pyramid(base: Vector3, width: float, height: float, mat: Material) -> void:
	var r := width * 0.7071 + 0.4
	var b := Basis(Vector3.UP, PI * 0.25) * Basis.from_scale(Vector3(r, height, r))
	_batch("cone4", mat, Transform3D(b, base + Vector3(0, height * 0.5, 0)))

func _cyl(pos: Vector3, radius: float, height: float, mat: Material, segs := 24) -> void:
	_batch("cyl%d" % segs, mat, Transform3D(Basis.from_scale(Vector3(radius, height, radius)), pos))

func _sphere(pos: Vector3, radius: float, mat: Material, sc := Vector3.ONE) -> void:
	_batch("sph", mat, Transform3D(Basis.from_scale(sc * radius), pos))

# Roof prism (gable): unit prism scaled to size, centred at pos
func _prism(pos: Vector3, size: Vector3, mat: Material, rot := Basis.IDENTITY) -> void:
	_batch("prism", mat, Transform3D(rot * Basis.from_scale(size), pos))

# Shared unit meshes + batching: thousands of parts become a handful of draw calls
func _unit_mesh(kind: String) -> Mesh:
	if unit_meshes.has(kind):
		return unit_meshes[kind]
	var m: Mesh
	if kind == "box":
		var b := BoxMesh.new()
		b.size = Vector3.ONE
		m = b
	elif kind == "sph":
		var sp := SphereMesh.new()
		sp.radius = 1.0
		sp.height = 2.0
		sp.radial_segments = 16
		sp.rings = 8
		m = sp
	elif kind == "prism":
		var pr := PrismMesh.new()
		pr.size = Vector3.ONE
		pr.left_to_right = 0.5
		m = pr
	elif kind.begins_with("cone"):
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = int(kind.substr(4))
		c.rings = 1
		m = c
	else:
		var cy := CylinderMesh.new()
		cy.top_radius = 1.0
		cy.bottom_radius = 1.0
		cy.height = 1.0
		cy.radial_segments = int(kind.substr(3))
		cy.rings = 1
		m = cy
	unit_meshes[kind] = m
	return m

func _batch(kind: String, mat: Material, xf: Transform3D) -> void:
	var key := kind + "|" + str(mat.get_instance_id())
	if not batches.has(key):
		var list: Array[Transform3D] = []
		batches[key] = {"kind": kind, "mat": mat, "xfs": list}
	var entry: Dictionary = batches[key]
	entry["xfs"].append(xf)

func _add_light(pos: Vector3, color: Color, energy: float, rng_m: float) -> void:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng_m
	l.shadow_enabled = false
	add_child(l)
	lights.append({"node": l, "energy": energy})

func _trim(pos: Vector3, size: Vector3, rot := Basis.IDENTITY) -> void:
	trim_xf.append(Transform3D(rot * Basis.from_scale(size), pos))

func _stone(pos: Vector3, size: Vector3, rot := Basis.IDENTITY) -> void:
	stone_xf.append(Transform3D(rot * Basis.from_scale(size), pos))

func _stone_fine(pos: Vector3, size: Vector3, rot := Basis.IDENTITY) -> void:
	stone_fine_xf.append(Transform3D(rot * Basis.from_scale(size), pos))

# Gothic arched window (glass + bronze frame). pos is on the wall surface, rot faces outward.
func _arch_window(pos: Vector3, rot: Basis, w: float, hgt: float, col: Color) -> void:
	frame_xf.append(Transform3D(rot * Basis.from_scale(Vector3(w + 0.4, hgt + 0.4, 1.0)), pos + rot * Vector3(0, 0, 0.03)))
	win_xf.append(Transform3D(rot * Basis.from_scale(Vector3(w, hgt, 1.0)), pos + rot * Vector3(0, 0, 0.07)))
	win_col.append(col)

func _arch_door(pos: Vector3, rot: Basis, w: float, hgt: float) -> void:
	frame_xf.append(Transform3D(rot * Basis.from_scale(Vector3(w + 0.6, hgt + 0.5, 1.0)), pos + rot * Vector3(0, 0.05, 0.03)))
	door_xf.append(Transform3D(rot * Basis.from_scale(Vector3(w, hgt, 1.0)), pos + rot * Vector3(0, 0, 0.07)))

# ---------- ground & blocks ----------

func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.position = Vector3(0, -0.5, 0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(240, 1, 240)
	cs.shape = bs
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(240, 1, 240)
	mi.mesh = bm
	mi.material_override = m_ground
	body.add_child(mi)
	add_child(body)

func _build_blocks() -> void:
	for i in range(-GRID, GRID + 1):
		for j in range(-GRID, GRID + 1):
			# Reserve the north-central block for the cathedral so it never
			# intersects the fountain/plaza or randomly generated houses.
			if i == 0 and j == -1:
				continue
			var bx := i * PITCH
			var bz := j * PITCH
			var slab := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(BLOCK, 0.06, BLOCK)
			slab.mesh = sm
			slab.material_override = m_slab
			slab.position = Vector3(bx, 0.03, bz)
			add_child(slab)
			if i == 0 and j == 0:
				continue
			var dist := Vector2(bx, bz).length()
			var base := lerpf(16.0, 9.5, clampf(dist / 100.0, 0.0, 1.0))
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var s := rng.randf_range(9.0, 11.8)
					var h := clampf(base + rng.randf_range(-2.5, 3.5), 7.5, 17.5)
					if i == 0 and j == 1 and sx == -1.0 and sz == -1.0:
						# This slot is intentionally left clear; the handcrafted tavern is placed at the spawn-facing plaza edge below.
						continue
					_building(bx + sx * 8.0, bz + sz * 8.0, s, h, sx, sz)
	# Place the featured timber-and-stone tavern directly in the player's forward view.
	# Player spawns at z=12 and faces -Z; the +Z facade faces the spawn.

# One handcrafted reference-style test house. Only one city slot uses this design.
func _reference_timber_house(cx: float, cz: float, s: float, h: float, sx: float, sz: float) -> void:
	var half := s * 0.5
	var lower_h := 5.8
	var upper_h := h - lower_h
	# Give this one landmark a deliberately different, high-contrast palette.
	var plaster := _mat(Color(0.91, 0.84, 0.69), 0.0, 0.95)
	var stone := _mat(Color(0.57, 0.53, 0.47), 0.0, 0.95)
	var featured_oak := _mat(Color(0.105, 0.055, 0.032), 0.0, 0.9)
	# Ground floor is built as collidable wall sections, leaving the front door genuinely open.
	# The door sits on the +Z facade, offset to the right as shown by the timber frame.
	var door_center_x := s * 0.27
	var wall_t := 0.7
	var front_z := cz + half - wall_t * 0.5
	var door_w := 1.55
	var left_w := door_center_x - door_w * 0.5 + half
	var right_w := half - door_center_x - door_w * 0.5
	if left_w > 0.1:
		_solid_box(Vector3(cx - half + left_w * 0.5, lower_h * 0.5, front_z), Vector3(left_w, lower_h, wall_t), stone)
	if right_w > 0.1:
		_solid_box(Vector3(door_center_x + door_w * 0.5 + right_w * 0.5, lower_h * 0.5, front_z), Vector3(right_w, lower_h, wall_t), stone)
	# Lintel above the doorway; no collision is placed inside the doorway opening.
	var lintel_h := lower_h - 3.85
	if lintel_h > 0.1:
		_solid_box(Vector3(cx + door_center_x, 3.85 + lintel_h * 0.5, front_z), Vector3(door_w, lintel_h, wall_t), stone)
	# Side and rear ground-floor walls.
	_solid_box(Vector3(cx - half + wall_t * 0.5, lower_h * 0.5, cz), Vector3(wall_t, lower_h, s), stone)
	_solid_box(Vector3(cx + half - wall_t * 0.5, lower_h * 0.5, cz), Vector3(wall_t, lower_h, s), stone)
	_solid_box(Vector3(cx, lower_h * 0.5, cz - half + wall_t * 0.5), Vector3(s, lower_h, wall_t), stone)
	# Upper storey remains a solid, collidable mass with a projecting timber-framed facade.
	_solid_box(Vector3(cx, lower_h + upper_h * 0.5, cz), Vector3(s + 0.9, upper_h, s + 0.9), plaster)
	_base_and_cornice(cx, cz, s, lower_h, true)
	# Jettied upper floor and exposed dark oak framing on all four elevations.
	for face in 4:
		var rot := Basis(Vector3.UP, face * PI * 0.5)
		var normal := rot * Vector3(0, 0, 1)
		var right := rot * Vector3(1, 0, 0)
		var wall := Vector3(cx, 0, cz) + normal * (half + 0.48)
		var top_y := lower_h + upper_h
		_beam(wall + Vector3(0, lower_h + 0.16, 0), Vector3(s + 1.2, 0.28, 0.18), rot)
		_beam(wall + Vector3(0, top_y - 0.16, 0), Vector3(s + 1.2, 0.28, 0.18), rot)
		for k in range(5):
			var xoff := -half + 0.35 + k * ((s - 0.7) / 4.0)
			_beam(wall + right * xoff + Vector3(0, (lower_h + top_y) * 0.5, 0), Vector3(0.24, upper_h - 0.2, 0.18), rot)
		# Traditional diagonal braces in each plaster panel.
		for k in range(4):
			var xoff := -half + (k + 0.5) * s / 4.0
			var brace_len := minf(s / 4.0 - 0.3, upper_h * 0.42)
			var brace_angle := atan2(brace_len, s / 4.0 - 0.3)
			_beam(wall + right * xoff + Vector3(0, lower_h + upper_h * 0.5, 0), Vector3(brace_len, 0.13, 0.16), rot * Basis(Vector3(0, 0, 1), brace_angle))
		# Upper-storey rectangular-looking paired windows with timber surrounds.
		var window_y := lower_h + upper_h * 0.56
		for xoff in [-s * 0.24, s * 0.24]:
			var wp: Vector3 = wall + right * xoff + Vector3(0, window_y, 0)
			_arch_window(wp, rot, 1.25, 1.8, Color(1.0, 0.72, 0.42))
			_beam(wp + right * -0.78, Vector3(0.12, 2.2, 0.16), rot)
			_beam(wp + right * 0.78, Vector3(0.12, 2.2, 0.16), rot)
			_beam(wp + Vector3(0, 1.08, 0), Vector3(1.7, 0.12, 0.16), rot)
			_beam(wp + Vector3(0, -1.08, 0), Vector3(1.7, 0.12, 0.16), rot)
		# Stone lower-floor shop windows and deep timber lintels.
		var lower_wp := wall + Vector3(0, 3.0, 0)
		if face == 0:
			_arch_door(lower_wp + right * (s * 0.27) + Vector3(0, -1.0, 0), rot, 1.55, 3.7)
			_arch_window(lower_wp + right * (-s * 0.25), rot, 1.8, 2.0, Color(0.95, 0.68, 0.34))
			_beam(lower_wp + Vector3(0, 1.35, 0), Vector3(s * 0.82, 0.22, 0.2), rot)
			_beam(lower_wp + normal * 0.45 + Vector3(0, 0.15, 0), Vector3(s * 0.9, 0.22, 1.0), rot)
		else:
			_arch_window(lower_wp, rot, 1.7, 2.1, Color(0.95, 0.68, 0.34))
	# Projecting upper floor, carved stone corner blocks, and a hanging shop sign.
	for side in [-1.0, 1.0]:
		_stone(Vector3(cx + side * (half + 0.43), lower_h - 0.3, cz), Vector3(0.65, 0.8, s + 0.8))
		_stone(Vector3(cx, lower_h - 0.3, cz + side * (half + 0.43)), Vector3(s + 0.8, 0.8, 0.65))
	var front_rot := Basis(Vector3.UP, PI * 0.5 * sx)
	var front_normal := Vector3(sx, 0, 0)
	var sign_pos := Vector3(cx, 4.5, cz) + front_normal * (half + 1.0)
	_beam(sign_pos + Vector3(0, 0.8, 0), Vector3(0.16, 1.6, 0.16), front_rot)
	_stone(sign_pos + Vector3(0, 0.0, 0), Vector3(1.8, 0.85, 0.18), front_rot)
	# Steep, irregular-looking gabled tiled roof, ridge cap, exposed rafters and chimney.
	var roof_h := 7.2
	_prism(Vector3(cx, h + roof_h * 0.36, cz), Vector3(s + 2.0, roof_h, s + 1.8), m_roofs[1])
	# Warm, individually colored shingle rows reproduce the reference's terracotta roof.
	# They share the existing batched box draw call to keep the mobile render cost low.
	var tile_colors := [Color(0.72, 0.30, 0.18), Color(0.86, 0.43, 0.25), Color(0.61, 0.22, 0.15), Color(0.93, 0.55, 0.32)]
	for side in [-1.0, 1.0]:
		for row in range(7):
			var zoff: float = side * (0.65 + float(row) * 1.0)
			var yoff: float = h + roof_h * 0.70 - float(row) * 0.48
			for col in range(-8, 9):
				var xoff: float = float(col) * 0.95 + (0.42 if row % 2 == 1 else 0.0)
				var tile_color: Color = tile_colors[(col + row * 3 + 32) % tile_colors.size()]
				var tile_rot := Basis(Vector3.RIGHT, side * 0.48)
				shutter_xf.append(Transform3D(tile_rot * Basis.from_scale(Vector3(0.92, 0.12, 0.92)), Vector3(cx + xoff, yoff, cz + zoff)))
				shutter_col.append(tile_color)
		# Heavy dark-oak eaves and exposed roof edges.
		_beam(Vector3(cx, h + 0.82, cz + side * (half + 0.82)), Vector3(s + 2.0, 0.30, 0.30))
		_beam(Vector3(cx + side * (half + 0.82), h + 0.82, cz), Vector3(0.30, 0.30, s + 1.8))
	_beam(Vector3(cx, h + roof_h * 0.73, cz), Vector3(0.34, 0.34, s + 2.2))
	# Pale stone chimney with a broad cap, matching the light masonry in the references.
	_solid_box(Vector3(cx - half * 0.45, h + 3.0, cz + half * 0.20), Vector3(1.45, 6.0, 1.45), m_stone_light)
	_solid_box(Vector3(cx - half * 0.45, h + 6.15, cz + half * 0.20), Vector3(2.0, 0.35, 2.0), m_stone_light)

func _building(cx: float, cz: float, s: float, h: float, sx: float, sz: float) -> void:
	var r := rng.randf()
	if r < 0.22:
		_cottage_house(cx, cz, s, rng.randf_range(6.5, 9.0), sx, sz)
	elif r < 0.44:
		_gothic_house(cx, cz, s, h, sx, sz)
	elif r < 0.70:
		_timber_house(cx, cz, s, maxf(h, 9.5), sx, sz)
	elif r < 0.84:
		_merchant_house(cx, cz, s, maxf(h, 9.5), sx, sz)
	else:
		_tiered_house(cx, cz, s, maxf(h, 10.0), sx, sz)

func _beam(pos: Vector3, size: Vector3, rot := Basis.IDENTITY) -> void:
	beam_xf.append(Transform3D(rot * Basis.from_scale(size), pos))

func _beam_fine(pos: Vector3, size: Vector3, rot := Basis.IDENTITY) -> void:
	beam_fine_xf.append(Transform3D(rot * Basis.from_scale(size), pos))

# ----- Style 1: compact cottage ----- 
func _cottage_house(cx: float, cz: float, s: float, h: float, sx: float, sz: float) -> void:
	var half := s * 0.5
	var plaster := m_plasters[rng.randi() % m_plasters.size()]
	_solid_box(Vector3(cx, h * 0.5, cz), Vector3(s, h, s), plaster)
	_base_and_cornice(cx, cz, s, h, true)
	for dx: float in [-1.0, 1.0]:
		for dz: float in [-1.0, 1.0]:
			_stone(Vector3(cx + dx * half, (h - 0.4) * 0.5 + 0.2, cz + dz * half), Vector3(0.75, maxf(h - 0.4, 1.0), 0.75))
	_windows(cx, cz, s, 3.5, h - 0.4)
	_facade_features(cx, cz, s, h, sx, sz, false)
	_roof(cx, cz, s, h, true)

# ----- Style 2: medieval merchant house with a projecting shopfront ----- 
func _merchant_house(cx: float, cz: float, s: float, h: float, sx: float, sz: float) -> void:
	var half := s * 0.5
	var plaster := m_plasters[rng.randi() % m_plasters.size()]
	var lower_h := h * 0.56
	var upper_h := h - lower_h
	# Keep the same single building footprint and solid collision volumes.
	_solid_box(Vector3(cx, lower_h * 0.5, cz), Vector3(s, lower_h, s), stones[rng.randi() % stones.size()])
	_solid_box(Vector3(cx, lower_h + upper_h * 0.5, cz), Vector3(s + 1.0, upper_h, s + 1.0), plaster)
	_base_and_cornice(cx, cz, s, lower_h, true)
	_timber_frame(cx, cz, s + 1.0, lower_h, h)
	# A broad timber shopfront on the two street-facing sides.
	for f in [
		{"normal": Vector3(sx, 0, 0), "angle": PI * 0.5 * sx},
		{"normal": Vector3(0, 0, sz), "angle": 0.0 if sz > 0.0 else PI}
	]:
		var normal: Vector3 = f["normal"]
		var rot := Basis(Vector3.UP, f["angle"])
		var right := rot * Vector3.RIGHT
		var wall := Vector3(cx, 0, cz) + normal * (half + 0.58)
		# Shop counter, heavy frame, and divided display windows.
		_beam(wall + Vector3(0, 1.0, 0), Vector3(s * 0.72, 0.28, 0.22), rot)
		_beam(wall + Vector3(0, 3.1, 0), Vector3(s * 0.72, 0.24, 0.22), rot)
		for side: float in [-1.0, 1.0]:
			_beam(wall + right * (s * 0.36 * side) + Vector3(0, 2.0, 0), Vector3(0.24, 2.2, 0.22), rot)
		for xoff: float in [-s * 0.18, 0.0, s * 0.18]:
			_beam(wall + right * xoff + Vector3(0, 2.0, 0), Vector3(0.12, 1.8, 0.16), rot)
		# Distinctive timber signboard and bracket, with no foliage or flower props.
		var sign_pos := wall + right * (s * 0.39) + Vector3(0, 4.2, 0) + normal * 0.35
		_beam(sign_pos + Vector3(0, 0.9, 0), Vector3(0.12, 1.8, 0.12), rot)
		_stone(sign_pos + Vector3(0, 0.05, 0), Vector3(1.8, 0.9, 0.16), rot)
	# Upper storey has a visible overhang and individually framed windows.
	_windows(cx, cz, s + 1.0, lower_h + 2.0, h - 0.4)
	for side: float in [-1.0, 1.0]:
		_beam(Vector3(cx + side * (half + 0.45), lower_h - 0.45, cz), Vector3(0.45, 0.9, s + 0.9))
		_beam(Vector3(cx, lower_h - 0.45, cz + side * (half + 0.45)), Vector3(s + 0.9, 0.9, 0.45))
	# Cross-gabled roof: two differently oriented roof masses create a less uniform silhouette.
	var roof_h := rng.randf_range(4.0, 5.5)
	var roof_mat := m_roofs[rng.randi() % m_roofs.size()]
	_prism(Vector3(cx, h + roof_h * 0.4, cz - s * 0.12), Vector3(s + 2.0, roof_h, s * 0.72), roof_mat)
	_prism(Vector3(cx + s * 0.12, h + roof_h * 0.31, cz), Vector3(s * 0.72, roof_h * 0.78, s + 1.8), roof_mat)
	_chimney(Vector3(cx - half * 0.45, h + roof_h * 0.7, cz + half * 0.25))
	# Exposed rafters and ridge caps make the roof read as crafted timber construction.
	for side: float in [-1.0, 1.0]:
		_beam(Vector3(cx + side * (half + 0.55), h + 1.0, cz), Vector3(0.22, 0.22, s + 1.4))
		_beam(Vector3(cx, h + 1.0, cz + side * (half + 0.55)), Vector3(s + 1.4, 0.22, 0.22))

# ----- Style 2: gothic stone townhouse -----
func _gothic_house(cx: float, cz: float, s: float, h: float, sx: float, sz: float) -> void:
	var half := s * 0.5
	_solid_box(Vector3(cx, h * 0.5, cz), Vector3(s, h, s), stones[rng.randi() % stones.size()])
	_base_and_cornice(cx, cz, s, h, true)
	for dx: float in [-1.0, 1.0]:
		for dz: float in [-1.0, 1.0]:
			_stone(Vector3(cx + dx * half, (h - 0.4) * 0.5 + 0.2, cz + dz * half), Vector3(1.1, h - 0.4, 1.1))
	_windows(cx, cz, s, 5.4, h - 0.5)
	_facade_features(cx, cz, s, h, sx, sz, true)
	_roof(cx, cz, s, h, false)
	_maybe_corner_tower(cx, cz, s, h)

# ----- Style 2: half-timbered house with a jettied (overhanging) upper floor -----
func _timber_house(cx: float, cz: float, s: float, h: float, sx: float, sz: float) -> void:
	var jy := 8.2
	var su := s + 1.0
	var plaster := m_plasters[rng.randi() % m_plasters.size()]
	_solid_box(Vector3(cx, jy * 0.5, cz), Vector3(s, jy, s), plaster)
	_solid_box(Vector3(cx, (jy + h) * 0.5, cz), Vector3(su, h - jy, su), plaster)
	_base_and_cornice(cx, cz, s, jy, true)
	_base_and_cornice(cx, cz, su, h, false)
	_timber_frame(cx, cz, s, 0.0, jy)
	_timber_frame(cx, cz, su, jy, h)
	# Corbels under the overhang
	for face in 4:
		var rot := Basis(Vector3.UP, face * PI * 0.5)
		var n := rot * Vector3(0, 0, 1)
		var right := rot * Vector3(1, 0, 0)
		for i in 5:
			var x := -s * 0.5 + 1.2 + i * (s - 2.4) / 4.0
			_beam(Vector3(cx, jy - 0.5, cz) + n * (s * 0.5 + 0.25) + right * x, Vector3(0.4, 0.7, 0.5), rot)
	_windows(cx, cz, s, 5.4, jy)
	_windows(cx, cz, su, 9.4, h - 0.5)
	_facade_features(cx, cz, s, h, sx, sz, false)
	_roof(cx, cz, su, h, true)

# ----- Style 3: stepped tower house with pinnacles -----
func _tiered_house(cx: float, cz: float, s: float, h: float, sx: float, sz: float) -> void:
	var stone := stones[rng.randi() % stones.size()]
	var rm := m_roofs[rng.randi() % m_roofs.size()]
	var w1 := s
	var w2 := s * 0.78
	var w3 := s * 0.55
	var h1 := maxf(h * 0.48, 5.5)
	var h2 := h1 + maxf(h * 0.26, 3.5)
	var h3 := h2 + maxf(h * 0.26, 3.5)
	_solid_box(Vector3(cx, h1 * 0.5, cz), Vector3(w1, h1, w1), stone)
	_solid_box(Vector3(cx, (h1 + h2) * 0.5, cz), Vector3(w2, h2 - h1, w2), stone)
	_solid_box(Vector3(cx, (h2 + h3) * 0.5, cz), Vector3(w3, h3 - h2, w3), stone)
	_base_and_cornice(cx, cz, w1, h1, true)
	_base_and_cornice(cx, cz, w2, h2, false)
	_base_and_cornice(cx, cz, w3, h3, false)
	for dx: float in [-1.0, 1.0]:
		for dz: float in [-1.0, 1.0]:
			_stone(Vector3(cx + dx * w1 * 0.5, (h1 - 0.4) * 0.5 + 0.2, cz + dz * w1 * 0.5), Vector3(1.1, h1 - 0.4, 1.1))
			var p1 := Vector3(cx + dx * (w1 * 0.5 - 0.7), h1, cz + dz * (w1 * 0.5 - 0.7))
			_pyramid(p1, 1.2, 3.5, rm)
			_cone(p1 + Vector3(0, 3.5, 0), 0.15, 1.0, m_gold, 6)
			var p2 := Vector3(cx + dx * (w2 * 0.5 - 0.6), h2, cz + dz * (w2 * 0.5 - 0.6))
			_pyramid(p2, 1.0, 3.0, rm)
	_windows(cx, cz, w1, 5.4, h1 - 0.5)
	_windows(cx, cz, w2, h1 + 2.4, h2 - 0.5)
	_windows(cx, cz, w3, h2 + 2.4, h3 - 0.5)
	_facade_features(cx, cz, s, h1, sx, sz, true)
	var rh := rng.randf_range(9.0, 13.0)
	_pyramid(Vector3(cx, h3, cz), w3, rh, rm)
	_cone(Vector3(cx, h3 + rh, cz), 0.35, 4.0, m_gold, 8)

func _maybe_corner_tower(cx: float, cz: float, s: float, h: float) -> void:
	if rng.randf() >= 0.12:
		return
	var ts := 3.6
	var dir_x := 1.0 if rng.randf() > 0.5 else -1.0
	var dir_z := 1.0 if rng.randf() > 0.5 else -1.0
	var tx := cx + dir_x * (s * 0.5 - 1.8)
	var tz := cz + dir_z * (s * 0.5 - 1.8)
	var th := h + rng.randf_range(3.0, 6.0)
	var rm := m_roofs[rng.randi() % m_roofs.size()]
	_solid_box(Vector3(tx, th * 0.5, tz), Vector3(ts, th, ts), stones[1])
	_trim(Vector3(tx, th - 0.5, tz), Vector3(ts + 0.4, 0.4, ts + 0.4))
	_arch_window(Vector3(tx, th - 3.0, tz + ts * 0.5), Basis.IDENTITY, 0.9, 1.8, Color(1.0, 0.75, 0.35))
	_pyramid(Vector3(tx, th, tz), ts, 5.0, rm)
	_cone(Vector3(tx, th + 5.0, tz), 0.25, 1.8, m_gold, 8)

# Plinth, floor-line string courses, and a stepped cornice with dentils
func _base_and_cornice(cx: float, cz: float, w: float, ytop: float, plinth: bool) -> void:
	if plinth:
		_stone(Vector3(cx, 0.7, cz), Vector3(w + 0.3, 1.4, w + 0.3))
		_trim(Vector3(cx, 1.45, cz), Vector3(w + 0.45, 0.12, w + 0.45))
	var y := 7.4
	while y < ytop - 1.5:
		_stone(Vector3(cx, y, cz), Vector3(w + 0.3, 0.25, w + 0.3))
		y += 4.0
	_stone(Vector3(cx, ytop - 0.15, cz), Vector3(w + 0.9, 0.35, w + 0.9))
	_stone(Vector3(cx, ytop - 0.5, cz), Vector3(w + 0.5, 0.25, w + 0.5))
	_trim(Vector3(cx, ytop - 0.85, cz), Vector3(w + 0.55, 0.14, w + 0.55))
	var n := maxi(int(w / 1.1), 1)
	var edge := w * 0.5 + 0.1
	for i in n:
		var o := -w * 0.5 + (i + 0.5) * w / n
		for sgn: float in [-1.0, 1.0]:
			_stone_fine(Vector3(cx + o, ytop - 0.75, cz + sgn * edge), Vector3(0.4, 0.3, 0.4))
			_stone_fine(Vector3(cx + sgn * edge, ytop - 0.75, cz + o), Vector3(0.4, 0.3, 0.4))

func _timber_frame(cx: float, cz: float, w: float, y0: float, y1: float) -> void:
	var half := w * 0.5
	var ya := y0 + 1.5 if y0 < 1.0 else y0
	var hgt := y1 - ya
	var nseg := maxi(int(w / 3.2), 2)
	var pw := w / nseg
	for face in 4:
		var rot := Basis(Vector3.UP, face * PI * 0.5)
		var n := rot * Vector3(0, 0, 1)
		var right := rot * Vector3(1, 0, 0)
		var mid := Vector3(cx, (ya + y1) * 0.5, cz) + n * half
		_beam(mid + Vector3(0, -hgt * 0.5 + 0.12, 0), Vector3(w + 0.2, 0.26, 0.10), rot)
		_beam(mid + Vector3(0, hgt * 0.5 - 0.12, 0), Vector3(w + 0.2, 0.26, 0.10), rot)
		for i in nseg + 1:
			var px := -w * 0.5 + i * pw
			_beam(mid + right * px, Vector3(0.24, hgt, 0.10), rot)
		if hgt <= 8.0:
			for i in nseg:
				if rng.randf() < 0.6:
					var dx := -w * 0.5 + (i + 0.5) * pw
					var ang := atan2(hgt, pw) * (1.0 if rng.randf() > 0.5 else -1.0)
					var length := sqrt(pw * pw + hgt * hgt) * 0.98
					_beam(mid + right * dx, Vector3(length, 0.16, 0.08), rot * Basis(Vector3(0, 0, 1), ang))
		else:
			var yb := y0 + 3.2
			while yb < y1 - 0.6:
				_beam(Vector3(cx, yb, cz) + n * half, Vector3(w + 0.2, 0.22, 0.10), rot)
				yb += 4.0

func _windows(cx: float, cz: float, s: float, y_start: float, y_end: float) -> void:
	var half := s * 0.5
	var cols := maxi(int(s / 3.5), 1)
	for face in 4:
		var rot := Basis(Vector3.UP, face * PI * 0.5)
		var normal := rot * Vector3(0, 0, 1)
		var right := rot * Vector3(1, 0, 0)
		var y := y_start
		while y < y_end - 2.5:
			for c in cols:
				var off := (c - (cols - 1) * 0.5) * 3.2
				var pos := Vector3(cx, y, cz) + normal * half + right * off
				var col := Color(0.12, 0.15, 0.24)
				if rng.randf() < 0.6:
					var warm := rng.randf_range(0.0, 1.0)
					col = Color(1.0, 0.62 + 0.25 * warm, 0.25 + 0.3 * warm)
				_arch_window(pos, rot, 1.2, 2.0, col)
				_dress_window(pos, rot, right)
			y += 4.0

# Sill, and sometimes shutters or a flower box
func _dress_window(pos: Vector3, rot: Basis, right: Vector3) -> void:
	_stone_fine(pos + rot * Vector3(0, -1.3, 0.2), Vector3(1.7, 0.15, 0.45), rot)
	var r := rng.randf()
	if r < 0.3:
		var shutter_cols := [Color(0.15, 0.32, 0.2), Color(0.15, 0.2, 0.42), Color(0.42, 0.1, 0.1), Color(0.1, 0.1, 0.12)]
		var sc: Color = shutter_cols[rng.randi() % shutter_cols.size()]
		for side: float in [-1.0, 1.0]:
			shutter_xf.append(Transform3D(rot * Basis.from_scale(Vector3(0.55, 2.1, 0.08)), pos + right * (1.05 * side) + rot * Vector3(0, 0, 0.06)))
			shutter_col.append(sc)
	elif r < 0.55:
		_beam_fine(pos + rot * Vector3(0, -1.1, 0.3), Vector3(1.5, 0.3, 0.45), rot)
		var bloom_cols := [Color(0.85, 0.15, 0.2), Color(0.95, 0.5, 0.65), Color(0.95, 0.8, 0.2), Color(0.55, 0.3, 0.75), Color(0.95, 0.95, 0.9)]
		var bc: Color = bloom_cols[rng.randi() % bloom_cols.size()]
		for k in 3:
			bloom_xf.append(Transform3D(rot * Basis.from_scale(Vector3(0.28, 0.3, 0.25)), pos + rot * Vector3((k - 1) * 0.45, -0.88, 0.3)))
			bloom_col.append(bc)
		bloom_xf.append(Transform3D(rot * Basis.from_scale(Vector3(0.7, 0.18, 0.2)), pos + rot * Vector3(0, -0.98, 0.3)))
		bloom_col.append(Color(0.18, 0.42, 0.2))

# Doors, shopfronts, awnings, steps, balconies, banners, signs and ivy on the two street-facing sides
func _facade_features(cx: float, cz: float, s: float, h: float, sx: float, sz: float, balcony_ok: bool) -> void:
	var half := s * 0.5
	var center := Vector3(cx, 0, cz)
	var faces := [
		{"n": Vector3(sx, 0, 0), "ang": PI * 0.5 * sx},
		{"n": Vector3(0, 0, sz), "ang": 0.0 if sz > 0.0 else PI},
	]
	var awning_cols := [Color(0.62, 0.1, 0.12), Color(0.9, 0.85, 0.7), Color(0.12, 0.2, 0.45), Color(0.15, 0.4, 0.22)]
	for f in faces:
		var n: Vector3 = f["n"]
		var rot := Basis(Vector3.UP, f["ang"])
		var right := rot * Vector3(1, 0, 0)
		var base_pos := center + n * (half + 0.2)
		_arch_door(base_pos + Vector3(0, 1.9, 0), rot, 2.3, 3.8)
		_stone(center + n * (half + 0.55) + Vector3(0, 0.125, 0), Vector3(3.2, 0.25, 0.8), rot)
		var awn: Color = awning_cols[rng.randi() % awning_cols.size()]
		for side: float in [-1.0, 1.0]:
			var wp := base_pos + right * (3.4 * side) + Vector3(0, 2.1, 0)
			var lit := Color(1.0, 0.75, 0.4) if rng.randf() < 0.6 else Color(0.12, 0.15, 0.24)
			_arch_window(wp, rot, 1.8, 2.6, lit)
			var ap := base_pos + right * (3.4 * side) + n * 0.6 + Vector3(0, 3.55, 0)
			awning_xf.append(Transform3D(rot * Basis(Vector3.RIGHT, deg_to_rad(-20.0)) * Basis.from_scale(Vector3(2.5, 0.08, 1.3)), ap))
			awning_col.append(awn)
		if balcony_ok and rng.randf() < 0.55:
			var bpos := center + n * (half + 0.75) + Vector3(0, 7.4, 0)
			_stone(bpos, Vector3(3.4, 0.3, 1.5), rot)
			_trim(bpos + Vector3(0, 0.55, 0) + n * 0.7, Vector3(3.4, 0.8, 0.1), rot)
			for side: float in [-1.0, 1.0]:
				_trim(bpos + Vector3(0, 0.55, 0) + right * (1.65 * side), Vector3(0.1, 0.8, 1.5), rot)
		if rng.randf() < 0.5:
			var side_off := right * (s * 0.38 * (1.0 if rng.randf() > 0.5 else -1.0))
			var bp := center + n * (half + 0.2) + side_off + Vector3(0, h * 0.55, 0)
			banner_xf.append(Transform3D(rot * Basis.from_scale(Vector3(1.3, 4.2, 1.0)), bp))
			var pick := rng.randi() % 3
			banner_col.append([Color(0.5, 0.08, 0.1), Color(0.1, 0.13, 0.34), Color(0.08, 0.08, 0.1)][pick])
			_trim(bp + Vector3(0, 2.15, 0) + n * 0.05, Vector3(1.6, 0.2, 0.25), rot)
		if rng.randf() < 0.3:
			var so := right * (4.9 * (1.0 if rng.randf() > 0.5 else -1.0))
			_trim(center + n * (half + 0.75) + so + Vector3(0, 3.9, 0), Vector3(0.1, 0.1, 1.1), rot)
			_trim(center + n * (half + 1.0) + so + Vector3(0, 3.3, 0), Vector3(0.1, 0.8, 0.9), rot)
		if rng.randf() < 0.25:
			var shade := rng.randf_range(0.8, 1.2)
			for k in rng.randi_range(3, 5):
				var ix := rng.randf_range(-s * 0.35, s * 0.35)
				var iy := rng.randf_range(1.5, h * 0.75)
				var sc := Vector3(rng.randf_range(0.7, 1.3), rng.randf_range(1.2, 2.2), 0.3)
				leaf_xf.append(Transform3D(rot * Basis.from_scale(sc), center + n * (half + 0.12) + right * ix + Vector3(0, iy, 0)))
				leaf_col.append(Color(0.16 * shade, 0.38 * shade, 0.18 * shade))

func _roof(cx: float, cz: float, s: float, h: float, force_gable: bool) -> void:
	var half := s * 0.5
	var kind := 0.6 if force_gable else rng.randf()
	var rm := m_roofs[rng.randi() % m_roofs.size()]
	var rh := rng.randf_range(3.5, 6.5)
	if kind < 0.45:
		# Pyramid spire roof
		_pyramid(Vector3(cx, h, cz), s, rh, rm)
		_cone(Vector3(cx, h + rh, cz), 0.35, 3.5, m_gold, 8)
		var cs := 1.0 if rng.randf() > 0.5 else -1.0
		_chimney(Vector3(cx + cs * s * 0.26, h + rh * 0.48 + 1.2, cz + 1.0))
	elif kind < 0.8:
		# Gabled roof with dormers
		var turned := rng.randf() > 0.5
		var ridge := Vector3(0, 0, 1)
		var rb := Basis.IDENTITY
		if turned:
			rb = Basis(Vector3.UP, PI * 0.5)
			ridge = Vector3(1, 0, 0)
		_prism(Vector3(cx, h + rh * 0.4, cz), Vector3(s + 0.8, rh * 0.8, s + 0.8), rm, rb)
		var top := h + rh * 0.8
		for e: float in [-1.0, 1.0]:
			_cone(Vector3(cx, top, cz) + ridge * (half + 0.2) * e, 0.25, 2.2, m_gold, 8)
		_chimney(Vector3(cx, top + 0.4, cz) + ridge * s * 0.25)
		_chimney(Vector3(cx, top + 0.4, cz) - ridge * s * 0.2)
		_dormers(cx, cz, h, (s + 0.8) * 0.5, rh * 0.8, ridge, rm)
	else:
		# Flat roof with battlements and corner turrets
		var w := s + 0.8
		_stone(Vector3(cx, h + 0.25, cz), Vector3(w, 0.5, w))
		var n := int(w / 1.7)
		for i in n:
			var o := -w * 0.5 + (i + 0.5) * w / n
			for sgn: float in [-1.0, 1.0]:
				_stone(Vector3(cx + o, h + 1.0, cz + sgn * (w * 0.5 - 0.4)), Vector3(0.9, 1.0, 0.8))
				_stone(Vector3(cx + sgn * (w * 0.5 - 0.4), h + 1.0, cz + o), Vector3(0.8, 1.0, 0.9))
		for dx: float in [-1.0, 1.0]:
			for dz: float in [-1.0, 1.0]:
				var base := Vector3(cx + dx * (half - 0.1), h, cz + dz * (half - 0.1))
				_cyl(base + Vector3(0, 3.0, 0), 1.3, 6.0, stones[1], 12)
				_cone(base + Vector3(0, 6.0, 0), 1.9, 3.8, rm, 12)
				_cone(base + Vector3(0, 9.8, 0), 0.2, 1.5, m_gold, 6)

# Small windowed dormers sitting on the two roof slopes
func _dormers(cx: float, cz: float, h: float, w: float, hh: float, ridge: Vector3, rm: Material) -> void:
	var across := Vector3(-ridge.z, 0, ridge.x)
	for sgn: float in [-1.0, 1.0]:
		var d := w * 0.45
		var surf := h + hh * (1.0 - d / w)
		var z_off := rng.randf_range(-1.0, 1.0) * 2.0
		var pos := Vector3(cx, surf + 0.9, cz) + across * (sgn * d) + ridge * z_off
		_stone(pos, Vector3(1.7, 1.8, 1.7))
		var nrm := across * sgn
		var rot := Basis(Vector3.UP, atan2(nrm.x, nrm.z))
		_arch_window(pos + nrm * 0.85, rot, 0.8, 1.3, Color(1.0, 0.72, 0.35))
		_pyramid(pos + Vector3(0, 0.9, 0), 1.7, 1.6, rm)

func _chimney(pos: Vector3) -> void:
	chim_xf.append(Transform3D(Basis.from_scale(Vector3(0.9, 3.0, 0.9)), pos))
	chim_xf.append(Transform3D(Basis.from_scale(Vector3(1.2, 0.25, 1.2)), pos + Vector3(0, 1.55, 0)))

# ---------- landmarks ----------

func _build_plaza() -> void:
	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 14.0
	cm.bottom_radius = 14.0
	cm.height = 0.1
	cm.radial_segments = 48
	disc.mesh = cm
	disc.material_override = m_plaza
	disc.position.y = 0.05
	add_child(disc)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 13.7
	tm.outer_radius = 14.2
	ring.mesh = tm
	ring.material_override = m_gold
	ring.position.y = 0.12
	add_child(ring)

	# Fountain
	var body := StaticBody3D.new()
	body.position = Vector3(0, 1.6, 0)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 5.0
	shape.height = 3.2
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	_cyl(Vector3(0, 0.4, 0), 5.0, 0.8, stones[1], 32)
	_cyl(Vector3(0, 0.78, 0), 4.5, 0.1, _mat(Color(0.25, 0.5, 0.65), 0.1, 0.2), 32)
	_cyl(Vector3(0, 1.5, 0), 3.0, 1.4, stones[0], 32)
	_cyl(Vector3(0, 2.2, 0), 2.6, 0.12, _mat(Color(0.25, 0.5, 0.65), 0.1, 0.2), 32)
	_cyl(Vector3(0, 2.7, 0), 1.2, 1.0, stones[1], 24)
	_cyl(Vector3(0, 3.3, 0), 1.7, 0.2, m_gold, 24)
	_sphere(Vector3(0, 4.1, 0), 0.7, m_glow)
	_add_light(Vector3(0, 4.5, 0), Color(1.0, 0.8, 0.5), 2.5, 20.0)

func _build_cathedral() -> void:
	var c := Vector3(0, 0, -40)
	_solid_box(c + Vector3(0, 7, 0), Vector3(14, 14, 14), stones[2])
	_trim(c + Vector3(0, 13.6, 0), Vector3(14.6, 0.6, 14.6))
	_trim(c + Vector3(0, 1.4, 0), Vector3(14.5, 0.5, 14.5))
	_pyramid(c + Vector3(0, 14, 0), 14.0, 8.0, m_roofs[0])
	# Great tower
	_solid_box(c + Vector3(0, 22, 0), Vector3(6, 44, 6), stones[2])
	_trim(c + Vector3(0, 30, 0), Vector3(6.6, 0.6, 6.6))
	_trim(c + Vector3(0, 43.5, 0), Vector3(6.8, 0.8, 6.8))
	_pyramid(c + Vector3(0, 44, 0), 6.0, 18.0, m_roofs[0])
	_cone(c + Vector3(0, 62, 0), 0.5, 5.0, m_gold, 8)
	_sphere(c + Vector3(0, 36, 3.1), 1.8, m_glow, Vector3(1, 1, 0.15))
	# Front: grand portal, rose window, tall lancet windows
	var front := Basis.IDENTITY
	_arch_door(c + Vector3(0, 3.4, 7.0), front, 3.8, 6.8)
	for x: float in [-4.5, 4.5]:
		_arch_window(c + Vector3(x, 8.0, 7.0), front, 2.0, 6.0, Color(1.0, 0.78, 0.4))
	_sphere(c + Vector3(0, 10.8, 7.05), 1.6, m_glow, Vector3(1, 1, 0.1))
	# Belfry arches on all four faces of the tower
	for face in 4:
		var rot := Basis(Vector3.UP, face * PI * 0.5)
		var pos := c + Vector3(0, 38, 0) + rot * Vector3(0, 0, 3.0)
		_arch_window(pos, rot, 1.6, 4.5, Color(1.0, 0.78, 0.4))
		_arch_window(c + Vector3(0, 24, 0) + rot * Vector3(0, 0, 3.0), rot, 0.9, 2.6, Color(1.0, 0.7, 0.3))
	# Side buttresses and corner pinnacles
	for sx: float in [-1.0, 1.0]:
		for z: float in [-4.0, 0.0, 4.0]:
			_stone(c + Vector3(sx * 7.8, 4.5, z), Vector3(1.4, 9.0, 1.8))
			_stone(c + Vector3(sx * 7.5, 9.4, z), Vector3(1.0, 0.8, 1.4))
		for sz: float in [-1.0, 1.0]:
			var p := c + Vector3(sx * 6.5, 14, sz * 6.5)
			_pyramid(p, 2.0, 6.0, m_roofs[0])
			_cone(p + Vector3(0, 6, 0), 0.25, 2.0, m_gold, 8)
	_add_light(Vector3(0, 10, -2), Color(1.0, 0.75, 0.4), 2.0, 22.0)

func _round_tower(pos: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, 11, 0)
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 4.5
	shape.height = 22.0
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	_cyl(pos + Vector3(0, 11, 0), 4.5, 22.0, stones[0], 16)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 4.4
	tm.outer_radius = 5.0
	ring.mesh = tm
	ring.material_override = m_gold
	ring.position = pos + Vector3(0, 21.5, 0)
	add_child(ring)
	_cone(pos + Vector3(0, 22, 0), 6.0, 9.0, m_roofs[1], 16)
	_cone(pos + Vector3(0, 31, 0), 0.35, 3.0, m_gold, 8)

func _build_walls() -> void:
	var t := 3.0
	var hgt := 12.0
	var span := WALL * 2.0 + t
	_solid_box(Vector3(0, hgt * 0.5, -WALL), Vector3(span, hgt, t), stones[0])
	_solid_box(Vector3(0, hgt * 0.5, WALL), Vector3(span, hgt, t), stones[0])
	_solid_box(Vector3(-WALL, hgt * 0.5, 0), Vector3(t, hgt, span), stones[0])
	_solid_box(Vector3(WALL, hgt * 0.5, 0), Vector3(t, hgt, span), stones[0])
	_trim(Vector3(0, hgt, -WALL), Vector3(span, 0.6, t + 0.6))
	_trim(Vector3(0, hgt, WALL), Vector3(span, 0.6, t + 0.6))
	_trim(Vector3(-WALL, hgt, 0), Vector3(t + 0.6, 0.6, span))
	_trim(Vector3(WALL, hgt, 0), Vector3(t + 0.6, 0.6, span))
	# Battlements along the wall tops
	var n := int(span / 2.4)
	for i in n:
		var o := -span * 0.5 + (i + 0.5) * span / n
		for sgn: float in [-1.0, 1.0]:
			_stone(Vector3(o, hgt + 0.9, sgn * (WALL + 1.0)), Vector3(1.2, 1.4, 0.9))
			_stone(Vector3(sgn * (WALL + 1.0), hgt + 0.9, o), Vector3(0.9, 1.4, 1.2))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_round_tower(Vector3(sx * WALL, 0, sz * WALL))

# ---------- market stalls & trees ----------

func _build_stalls() -> void:
	var canopies := [Color(0.55, 0.08, 0.1), Color(0.12, 0.16, 0.4), Color(0.85, 0.65, 0.2), Color(0.12, 0.35, 0.2)]
	var idx := 0
	for k in 8:
		var a := k * TAU / 8.0 + 0.2
		var p := Vector3(cos(a) * 8.8, 0, sin(a) * 8.8)
		if p.z < -0.5 and absf(p.x) < 10.0:
			continue
		_stall(p, canopies[idx % canopies.size()])
		idx += 1

func _stall(pos: Vector3, canopy: Color) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation.y = atan2(pos.x, pos.z)
	add_child(n)
	var counter := StaticBody3D.new()
	counter.position = Vector3(0, 0.55, -0.4)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(3.0, 1.1, 1.0)
	cs.shape = bs
	counter.add_child(cs)
	n.add_child(counter)
	_child_box(n, Vector3(0, 0.55, -0.4), Vector3(3.0, 1.1, 1.0), stones[1])
	_child_box(n, Vector3(0, 1.15, -0.4), Vector3(3.2, 0.1, 1.2), m_wood)
	for px: float in [-1.5, 1.5]:
		for pz: float in [-0.9, 0.9]:
			_child_box(n, Vector3(px, 1.2, pz), Vector3(0.12, 2.4, 0.12), m_wood)
	var roof := _child_box(n, Vector3(0, 2.55, 0), Vector3(3.6, 0.12, 2.4), _mat(canopy, 0.0, 0.9))
	roof.rotation.x = deg_to_rad(10)
	_child_box(n, Vector3(-0.8, 1.5, -0.4), Vector3(0.5, 0.5, 0.5), m_wood)
	_child_box(n, Vector3(-0.2, 1.4, -0.5), Vector3(0.35, 0.35, 0.35), m_wood)
	_child_box(n, Vector3(0.7, 1.32, -0.4), Vector3(0.3, 0.3, 0.3), m_gold)
	_child_box(n, Vector3(1.1, 1.32, -0.5), Vector3(0.25, 0.25, 0.25), m_gold)

func _build_trees() -> void:
	for i in range(-GRID, GRID + 1):
		for j in range(-GRID, GRID + 1):
			if i == 0 and j == 0:
				continue
			for off in [Vector2(16.5, 0), Vector2(-16.5, 0), Vector2(0, 16.5), Vector2(0, -16.5)]:
				var tree_pos := Vector3(i * PITCH + off.x, 0, j * PITCH + off.y)
				# Keep the featured house facade and doorway unobstructed from the spawn viewpoint.
				if Vector2(tree_pos.x, tree_pos.z).distance_to(Vector2(0, -23)) < 12.0:
					continue
				_tree(tree_pos)
	for k in 8:
		var a := k * TAU / 8.0 + 0.39
		var p := Vector3(cos(a) * 12.2, 0, sin(a) * 12.2)
		if p.z < -1.0 and absf(p.x) < 9.0:
			continue
		_tree(p)

func _tree(p: Vector3) -> void:
	trunk_xf.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 1.5, 0)))
	var base_col := Color(0.18, 0.40, 0.20)
	var r := rng.randf()
	if r < 0.22:
		base_col = Color(0.78, 0.55, 0.14)
	elif r < 0.45:
		base_col = Color(0.14, 0.36, 0.34)
	var v := rng.randf_range(0.85, 1.15)
	var col := Color(base_col.r * v, base_col.g * v, base_col.b * v)
	leaf_xf.append(Transform3D(Basis.from_scale(Vector3(2.4, 2.1, 2.4)), p + Vector3(0, 4.2, 0)))
	leaf_col.append(col)
	leaf_xf.append(Transform3D(Basis.from_scale(Vector3(1.7, 1.5, 1.7)), p + Vector3(0.5, 5.5, -0.3)))
	leaf_col.append(col.lightened(0.1))
# ---------- street lamps ----------

func _build_lamps() -> void:
	for i in range(-GRID, GRID + 1):
		for j in range(-GRID, GRID + 1):
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var px := i * PITCH + sx * 16.5
					var pz := j * PITCH + sz * 16.5
					post_xf.append(Transform3D(Basis.IDENTITY, Vector3(px, 2.25, pz)))
					lamp_xf.append(Transform3D(Basis.IDENTITY, Vector3(px, 4.9, pz)))
					if lamp_count % 7 == 0:
						_add_light(Vector3(px, 4.9, pz), Color(1.0, 0.72, 0.38), 2.0, 18.0)
					lamp_count += 1

# ---------- airships ----------

func _build_airships() -> void:
	var specs := [
		{"r": 70.0, "y": 52.0, "speed": 0.05, "ang": 0.0},
		{"r": 88.0, "y": 62.0, "speed": -0.04, "ang": 2.1},
		{"r": 55.0, "y": 46.0, "speed": 0.06, "ang": 4.2},
	]
	for sp in specs:
		var node := _make_airship()
		add_child(node)
		sp["node"] = node
		ships.append(sp)

func _make_airship() -> Node3D:
	var n := Node3D.new()
	var balloon := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	balloon.mesh = sm
	balloon.material_override = m_ship
	balloon.scale = Vector3(14, 5, 5)
	n.add_child(balloon)
	for x: float in [-2.5, 2.5]:
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 2.3
		tm.outer_radius = 2.7
		ring.mesh = tm
		ring.material_override = m_gold
		ring.rotation.z = PI * 0.5
		ring.position.x = x
		n.add_child(ring)
	_child_box(n, Vector3(0, -3.6, 0), Vector3(5, 1.4, 1.8), m_ship)
	_child_box(n, Vector3(-6, 0, 0), Vector3(2.0, 0.2, 5.0), m_gold)
	_child_box(n, Vector3(-6, 0, 0), Vector3(2.0, 4.0, 0.2), m_gold)
	var lamp := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 0.3
	lm.height = 0.6
	lamp.mesh = lm
	lamp.material_override = m_glow
	lamp.position.y = -4.5
	n.add_child(lamp)
	return n

# ---------- batch everything into a few draw calls, in chunks that can be culled ----------

# The city is split into 3x3 chunks so the phone skips whatever is off screen.
func _chunk_of(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x + 100.0) / 80.0), floori((p.z + 100.0) / 80.0))

func _flush_all() -> void:
	var no_cols: Array[Color] = []
	# Structure: building bodies, roofs, towers, cylinders
	for key in batches:
		var e: Dictionary = batches[key]
		_flush(_unit_mesh(e["kind"]), e["mat"], e["xfs"])

	_flush(arch_mesh, m_window, win_xf, win_col, false)
	_flush(arch_mesh, m_bronze, frame_xf, no_cols, false)
	_flush(arch_mesh, m_wood, door_xf, no_cols, false)

	var box := BoxMesh.new()
	box.size = Vector3.ONE
	_flush(box, m_gold, trim_xf, no_cols, false)
	_flush(box, m_stone_light, stone_xf)
	_flush(box, m_chimney, chim_xf)
	_flush(box, m_timber, beam_xf)
	# Tiny details are only drawn within 60 m (invisible from further away anyway)
	_flush(box, m_stone_light, stone_fine_xf, no_cols, false, 60.0)
	_flush(box, m_timber, beam_fine_xf, no_cols, false, 60.0)
	_flush(box, m_vcol, shutter_xf, shutter_col, false)
	_flush(box, m_vcol, awning_xf, awning_col, false)

	var bloom := SphereMesh.new()
	bloom.radius = 1.0
	bloom.height = 2.0
	bloom.radial_segments = 6
	bloom.rings = 3
	_flush(bloom, m_vcol, bloom_xf, bloom_col, false, 60.0)

	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	_flush(quad, m_banner, banner_xf, banner_col, false)

	var post := CylinderMesh.new()
	post.top_radius = 0.12
	post.bottom_radius = 0.15
	post.height = 4.5
	post.radial_segments = 8
	_flush(post, m_gold, post_xf, no_cols, false)

	var lamp := SphereMesh.new()
	lamp.radius = 0.4
	lamp.height = 0.8
	lamp.radial_segments = 12
	lamp.rings = 6
	_flush(lamp, m_glow, lamp_xf, no_cols, false)

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.2
	trunk.bottom_radius = 0.3
	trunk.height = 3.0
	trunk.radial_segments = 8
	_flush(trunk, m_wood, trunk_xf)

	var leaf := SphereMesh.new()
	leaf.radius = 1.0
	leaf.height = 2.0
	leaf.radial_segments = 10
	leaf.rings = 5
	_flush(leaf, m_leaf, leaf_xf, leaf_col)

func _flush(mesh: Mesh, mat: Material, xfs: Array[Transform3D], cols: Array[Color] = [], shadows := true, lod_end := 0.0) -> void:
	if xfs.is_empty():
		return
	var groups := {}
	for i in xfs.size():
		var gk := _chunk_of(xfs[i].origin)
		if not groups.has(gk):
			groups[gk] = []
		groups[gk].append(i)
	var use_cols := not cols.is_empty()
	for gk in groups:
		var idxs: Array = groups[gk]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = use_cols
		mm.mesh = mesh
		mm.instance_count = idxs.size()
		for k in idxs.size():
			var src: int = idxs[k]
			mm.set_instance_transform(k, xfs[src])
			if use_cols:
				mm.set_instance_color(k, cols[src])
		var inst := MultiMeshInstance3D.new()
		inst.multimesh = mm
		inst.material_override = mat
		if not shadows:
			inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if lod_end > 0.0:
			inst.visibility_range_end = lod_end
		add_child(inst)

