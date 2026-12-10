extends CharacterBody3D
# Third-person player. Everything is built in code so the project runs with no assets.
# To use a real model: see MODEL_GUIDE.md and call use_custom_model().

const WALK_SPEED := 6.5
const SPRINT_SPEED := 11.5
const JUMP_VELOCITY := 5.5
const TURN_SPEED := 10.0
const MOUSE_SENS := 0.003

const SKIN := Color(0.78, 0.6, 0.48)
const HAIR := Color(0.16, 0.10, 0.07)
const SHIRT := Color(0.20, 0.45, 0.70)
const PANTS := Color(0.16, 0.18, 0.26)
const SHOE := Color(0.93, 0.93, 0.95)
const SOLE := Color(0.55, 0.57, 0.62)

const M_SKIN := 0
const M_HAIR := 1
const M_SHIRT := 2
const M_PANTS := 3
const M_SHOE := 4
const M_SOLE := 5
const PALETTE := [SKIN, HAIR, SHIRT, PANTS, SHOE, SOLE]

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var model: Node3D
var pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var yaw := 0.0
var pitch := -0.3

# --- Touch controls ---
const TOUCH_SENS := 0.006
const JOY_RADIUS := 100.0
const JUMP_RADIUS := 70.0
const SPRINT_RADIUS := 58.0
var hud: Control
var move_touch := -1
var look_touch := -1
var jump_touch := -1
var sprint_touch := -1
var sprint_held := false
var joy_origin := Vector2.ZERO
var joy_pos := Vector2.ZERO
var joy_vec := Vector2.ZERO
var jump_held := false

func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)

	model = Node3D.new()
	model.name = "Model"
	add_child(model)
	_build_placeholder()

	pivot = Node3D.new()
	pivot.position.y = 1.5
	add_child(pivot)
	arm = SpringArm3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.3
	arm.shape = s
	arm.spring_length = 4.5
	arm.add_excluded_object(get_rid())
	pivot.add_child(arm)
	cam = Camera3D.new()
	arm.add_child(cam)
	cam.current = true

	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)

func _screen_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func _jump_center() -> Vector2:
	return _screen_size() - Vector2(160, 160)

func _sprint_center() -> Vector2:
	return _screen_size() - Vector2(160, 310)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var size := _screen_size()
		if event.pressed:
			if jump_touch == -1 and event.position.distance_to(_jump_center()) < JUMP_RADIUS + 5:
				jump_touch = event.index
				jump_held = true
			elif sprint_touch == -1 and event.position.distance_to(_sprint_center()) < SPRINT_RADIUS + 15:
				sprint_touch = event.index
				sprint_held = true
			elif move_touch == -1 and event.position.x < size.x * 0.5:
				move_touch = event.index
				joy_origin = event.position
				joy_pos = event.position
				joy_vec = Vector2.ZERO
			elif look_touch == -1 and event.position.x >= size.x * 0.5:
				look_touch = event.index
		else:
			if event.index == jump_touch:
				jump_touch = -1
				jump_held = false
			elif event.index == sprint_touch:
				sprint_touch = -1
				sprint_held = false
			elif event.index == move_touch:
				move_touch = -1
				joy_vec = Vector2.ZERO
			elif event.index == look_touch:
				look_touch = -1
		hud.queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == move_touch:
			var d: Vector2 = event.position - joy_origin
			joy_pos = joy_origin + d.limit_length(JOY_RADIUS)
			joy_vec = d.limit_length(JOY_RADIUS) / JOY_RADIUS
		elif event.index == look_touch:
			yaw -= event.relative.x * TOUCH_SENS
			pitch = clamp(pitch - event.relative.y * TOUCH_SENS, -1.2, 0.5)
		hud.queue_redraw()

func _draw_hud() -> void:
	var size := _screen_size()
	var gold := Color(0.85, 0.68, 0.2, 0.7)
	var fill := Color(1, 1, 1, 0.12)
	# Joystick
	var base := joy_origin if move_touch != -1 else Vector2(200, size.y - 200)
	var knob := joy_pos if move_touch != -1 else base
	hud.draw_circle(base, JOY_RADIUS, fill)
	hud.draw_arc(base, JOY_RADIUS, 0, TAU, 48, gold, 3.0)
	hud.draw_circle(knob, 40, Color(0.85, 0.68, 0.2, 0.55))
	# Sprint button (hold to run)
	var sc := _sprint_center()
	hud.draw_circle(sc, SPRINT_RADIUS, Color(0.85, 0.68, 0.2, 0.48) if sprint_held else fill)
	hud.draw_arc(sc, SPRINT_RADIUS, 0, TAU, 48, gold, 3.0)
	var font := ThemeDB.fallback_font
	hud.draw_string(font, sc + Vector2(-SPRINT_RADIUS, 7), "RUN",
		HORIZONTAL_ALIGNMENT_CENTER, SPRINT_RADIUS * 2, 22, Color(1, 1, 1, 0.9))
	# Jump button
	var jc := _jump_center()
	hud.draw_circle(jc, JUMP_RADIUS, Color(0.85, 0.68, 0.2, 0.35) if jump_held else fill)
	hud.draw_arc(jc, JUMP_RADIUS, 0, TAU, 48, gold, 3.0)
	hud.draw_string(font, jc + Vector2(-JUMP_RADIUS, 8), "JUMP",
		HORIZONTAL_ALIGNMENT_CENTER, JUMP_RADIUS * 2, 24, Color(1, 1, 1, 0.8))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * MOUSE_SENS
		pitch = clamp(pitch - event.relative.y * MOUSE_SENS, -1.2, 0.5)
	elif event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	pivot.rotation = Vector3(pitch, yaw, 0)

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_physical_key_pressed(KEY_SPACE) or jump_held:
		velocity.y = JUMP_VELOCITY

	var iv := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if joy_vec != Vector2.ZERO:
		iv = joy_vec
	iv = iv.limit_length(1.0)
	var dir := Vector3.ZERO
	if iv.length() > 0.1:
		dir = Basis(Vector3.UP, yaw) * Vector3(iv.x, 0, iv.y)

	# Hold the on-screen RUN button or Shift to sprint.
	var sprint := sprint_held or Input.is_physical_key_pressed(KEY_SHIFT)
	var speed := SPRINT_SPEED if sprint else WALK_SPEED
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed

	if dir != Vector3.ZERO:
		var target := atan2(-dir.x, -dir.z)
		model.rotation.y = lerp_angle(model.rotation.y, target, TURN_SPEED * delta)

	move_and_slide()

	# Recover if the player falls through a missing or failed world collision.
	if global_position.y < -20.0:
		var main := get_tree().current_scene
		if main != null and main.has_method("_recover_player"):
			main.call("_recover_player", self)
		else:
			global_position = Vector3(0, 1, 12)
			velocity = Vector3.ZERO

# Replace the placeholder with a real model, e.g.
# player.use_custom_model(load("res://models/magician.glb"))
func use_custom_model(scene: PackedScene) -> void:
	for c in model.get_children():
		c.queue_free()
	model.add_child(scene.instantiate())

# --- Placeholder body -------------------------------------------------------
# Low-poly teenage boy, ~1.8 m tall, facing -Z, feet at y = 0. Built once from
# primitives and merged into a single ArrayMesh with 6 surfaces (6 draw calls,
# 6 flat-colour materials, no textures). Purely visual: the collision capsule
# and movement code are untouched. Every part stays well inside the 0.4 m capsule.
var _tools: Array = []
var _used: Array = []

func _add(mesh: Mesh, slot: int, pos: Vector3, scl := Vector3.ONE, rot := Vector3.ZERO) -> void:
	var xf := Transform3D(Basis.from_euler(rot) * Basis.from_scale(scl), pos)
	var st: SurfaceTool = _tools[slot]
	st.append_from(mesh, 0, xf)
	_used[slot] = true

func _box(size: Vector3, slot: int, pos: Vector3, rot := Vector3.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = size
	_add(m, slot, pos, Vector3.ONE, rot)

func _cyl(r_top: float, r_bot: float, h: float, slot: int, pos: Vector3, scl := Vector3.ONE) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = 8
	m.rings = 1
	_add(m, slot, pos, scl)

func _ball(size: Vector3, slot: int, pos: Vector3) -> void:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 8
	m.rings = 4
	_add(m, slot, pos, size)

func _build_placeholder() -> void:
	_tools.clear()
	_used.clear()
	for i in PALETTE.size():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools.append(st)
		_used.append(false)

	# Sneakers (white upper, grey sole and lace patch)
	_box(Vector3(0.10, 0.07, 0.25), M_SHOE, Vector3(0.095, 0.065, -0.04))
	_box(Vector3(0.10, 0.07, 0.25), M_SHOE, Vector3(-0.095, 0.065, -0.04))
	_box(Vector3(0.108, 0.03, 0.27), M_SOLE, Vector3(0.095, 0.015, -0.04))
	_box(Vector3(0.108, 0.03, 0.27), M_SOLE, Vector3(-0.095, 0.015, -0.04))
	_box(Vector3(0.05, 0.012, 0.08), M_SOLE, Vector3(0.095, 0.102, -0.075))
	_box(Vector3(0.05, 0.012, 0.08), M_SOLE, Vector3(-0.095, 0.102, -0.075))

	# Trousers: shins, thighs, hips
	_cyl(0.062, 0.048, 0.42, M_PANTS, Vector3(0.095, 0.29, 0.0))
	_cyl(0.062, 0.048, 0.42, M_PANTS, Vector3(-0.095, 0.29, 0.0))
	_cyl(0.078, 0.062, 0.44, M_PANTS, Vector3(0.09, 0.72, 0.0))
	_cyl(0.078, 0.062, 0.44, M_PANTS, Vector3(-0.09, 0.72, 0.0))
	_box(Vector3(0.27, 0.16, 0.17), M_PANTS, Vector3(0.0, 0.95, 0.0))

	# T-shirt: slim athletic torso (broad shoulders, narrower waist), short sleeves
	_cyl(0.16, 0.135, 0.52, M_SHIRT, Vector3(0.0, 1.21, 0.0), Vector3(1.2, 1.0, 0.72))
	_ball(Vector3(0.12, 0.11, 0.11), M_SHIRT, Vector3(0.225, 1.43, 0.0))
	_ball(Vector3(0.12, 0.11, 0.11), M_SHIRT, Vector3(-0.225, 1.43, 0.0))
	_cyl(0.054, 0.05, 0.20, M_SHIRT, Vector3(0.245, 1.34, 0.0))
	_cyl(0.054, 0.05, 0.20, M_SHIRT, Vector3(-0.245, 1.34, 0.0))

	# Bare arms and hands
	_cyl(0.042, 0.03, 0.40, M_SKIN, Vector3(0.245, 1.06, 0.0))
	_cyl(0.042, 0.03, 0.40, M_SKIN, Vector3(-0.245, 1.06, 0.0))
	_ball(Vector3(0.062, 0.13, 0.085), M_SKIN, Vector3(0.245, 0.80, 0.0))
	_ball(Vector3(0.062, 0.13, 0.085), M_SKIN, Vector3(-0.245, 0.80, 0.0))

	# Neck, head, jaw, ears
	_cyl(0.054, 0.058, 0.12, M_SKIN, Vector3(0.0, 1.515, 0.0))
	_ball(Vector3(0.15, 0.22, 0.19), M_SKIN, Vector3(0.0, 1.65, 0.0))
	_ball(Vector3(0.115, 0.09, 0.13), M_SKIN, Vector3(0.0, 1.58, -0.015))
	_ball(Vector3(0.025, 0.05, 0.04), M_SKIN, Vector3(0.076, 1.65, 0.01))
	_ball(Vector3(0.025, 0.05, 0.04), M_SKIN, Vector3(-0.076, 1.65, 0.01))

	# Face (front is -Z): eyes, brows, nose, mouth
	_box(Vector3(0.026, 0.016, 0.012), M_HAIR, Vector3(0.04, 1.66, -0.085))
	_box(Vector3(0.026, 0.016, 0.012), M_HAIR, Vector3(-0.04, 1.66, -0.085))
	_box(Vector3(0.042, 0.009, 0.012), M_HAIR, Vector3(0.042, 1.688, -0.078))
	_box(Vector3(0.042, 0.009, 0.012), M_HAIR, Vector3(-0.042, 1.688, -0.078))
	_box(Vector3(0.022, 0.04, 0.03), M_SKIN, Vector3(0.0, 1.635, -0.098))
	_box(Vector3(0.03, 0.006, 0.01), M_HAIR, Vector3(0.0, 1.592, -0.083))

	# Hair: short sides and back, swept-up quiff at the front, sideburns
	_ball(Vector3(0.17, 0.125, 0.215), M_HAIR, Vector3(0.0, 1.74, 0.025))
	_box(Vector3(0.12, 0.04, 0.12), M_HAIR, Vector3(0.0, 1.765, -0.045), Vector3(0.3, 0.0, 0.0))
	_box(Vector3(0.012, 0.035, 0.03), M_HAIR, Vector3(0.076, 1.678, -0.01))
	_box(Vector3(0.012, 0.035, 0.03), M_HAIR, Vector3(-0.076, 1.678, -0.01))

	# Merge into one mesh, one surface (= one material, one draw call) per colour.
	var merged := ArrayMesh.new()
	for i in PALETTE.size():
		if not _used[i]:
			continue
		var mat := StandardMaterial3D.new()
		mat.albedo_color = PALETTE[i]
		mat.roughness = 0.9
		var st: SurfaceTool = _tools[i]
		st.set_material(mat)
		st.commit(merged)
	var body := MeshInstance3D.new()
	body.name = "Body"
	body.mesh = merged
	model.add_child(body)
	_tools.clear()
	_used.clear()
