extends CharacterBody3D
# Third-person player. Everything is built in code so the project runs with no assets.
# To use a real model: see MODEL_GUIDE.md and call use_custom_model().

const WALK_SPEED := 6.5
const SPRINT_SPEED := 11.5
const JUMP_VELOCITY := 5.5
const TURN_SPEED := 10.0
const MOUSE_SENS := 0.003

const BLACK := Color(0.07, 0.07, 0.09)
const GOLD := Color(0.85, 0.68, 0.2)
const SKIN := Color(0.78, 0.6, 0.48)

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

func _mesh(mesh: Mesh, color: Color, pos: Vector3, metallic := 0.0) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = 0.5
	mi.material_override = mat
	mi.position = pos
	model.add_child(mi)

func _mesh_rotated(mesh: Mesh, color: Color, pos: Vector3, rot: Vector3) -> void:
	_mesh(mesh, color, pos)
	model.get_child(model.get_child_count() - 1).rotation = rot

func _build_placeholder() -> void:
	# Simple low-poly everyday outfit. The existing player controller and
	# collision capsule are intentionally left unchanged.
	var shirt_color := Color(0.18, 0.36, 0.52)
	var pants_color := Color(0.16, 0.18, 0.22)
	var shoe_color := Color(0.12, 0.13, 0.15)
	var skin_color := Color(0.78, 0.59, 0.47)
	var hair_color := Color(0.12, 0.075, 0.045)
	var eye_color := Color(0.035, 0.025, 0.02)

	# Shoes
	var shoe := BoxMesh.new()
	shoe.size = Vector3(0.19, 0.11, 0.31)
	_mesh(shoe, shoe_color, Vector3(-0.13, 0.085, -0.045))
	_mesh(shoe, shoe_color, Vector3(0.13, 0.085, -0.045))

	# Slim trousers and two clearly separated legs
	var leg := CylinderMesh.new()
	leg.top_radius = 0.085
	leg.bottom_radius = 0.105
	leg.height = 0.73
	leg.radial_segments = 7
	_mesh(leg, pants_color, Vector3(-0.13, 0.49, 0.015))
	_mesh(leg, pants_color, Vector3(0.13, 0.49, 0.015))

	# Plain casual shirt and shoulders
	var torso := CylinderMesh.new()
	torso.top_radius = 0.205
	torso.bottom_radius = 0.255
	torso.height = 0.66
	torso.radial_segments = 8
	_mesh(torso, shirt_color, Vector3(0, 1.23, 0))
	var shoulders := SphereMesh.new()
	shoulders.radius = 0.255
	shoulders.height = 0.30
	shoulders.radial_segments = 8
	shoulders.rings = 4
	_mesh(shoulders, shirt_color, Vector3(0, 1.49, 0))

	# Short sleeves, forearms and hands
	var sleeve := CylinderMesh.new()
	sleeve.top_radius = 0.085
	sleeve.bottom_radius = 0.09
	sleeve.height = 0.28
	sleeve.radial_segments = 7
	_mesh_rotated(sleeve, shirt_color, Vector3(-0.285, 1.36, 0), Vector3(0, 0, -0.16))
	_mesh_rotated(sleeve, shirt_color, Vector3(0.285, 1.36, 0), Vector3(0, 0, 0.16))
	var forearm := CylinderMesh.new()
	forearm.top_radius = 0.065
	forearm.bottom_radius = 0.055
	forearm.height = 0.29
	forearm.radial_segments = 7
	_mesh_rotated(forearm, skin_color, Vector3(-0.32, 1.08, 0), Vector3(0, 0, -0.16))
	_mesh_rotated(forearm, skin_color, Vector3(0.32, 1.08, 0), Vector3(0, 0, 0.16))
	var hand := SphereMesh.new()
	hand.radius = 0.065
	hand.height = 0.12
	hand.radial_segments = 7
	hand.rings = 4
	_mesh(hand, skin_color, Vector3(-0.34, 0.91, 0))
	_mesh(hand, skin_color, Vector3(0.34, 0.91, 0))

	# Neck and youthful face
	var neck := CylinderMesh.new()
	neck.top_radius = 0.065
	neck.bottom_radius = 0.07
	neck.height = 0.13
	neck.radial_segments = 7
	_mesh(neck, skin_color, Vector3(0, 1.56, 0))
	var head := SphereMesh.new()
	head.radius = 0.15
	head.height = 0.28
	head.radial_segments = 8
	head.rings = 5
	_mesh(head, skin_color, Vector3(0, 1.65, 0))

	# Natural short hairstyle, kept within the 1.8 m character silhouette
	var hair := SphereMesh.new()
	hair.radius = 0.153
	hair.height = 0.07
	hair.radial_segments = 8
	hair.rings = 4
	_mesh(hair, hair_color, Vector3(0, 1.765, 0.012))
	var fringe := SphereMesh.new()
	fringe.radius = 0.105
	fringe.height = 0.075
	fringe.radial_segments = 7
	fringe.rings = 3
	_mesh(fringe, hair_color, Vector3(0, 1.715, -0.105))

	# Small eyes and a subtle nose; character faces toward -Z
	var eye := SphereMesh.new()
	eye.radius = 0.018
	eye.height = 0.025
	eye.radial_segments = 6
	eye.rings = 3
	_mesh(eye, eye_color, Vector3(-0.052, 1.66, -0.137))
	_mesh(eye, eye_color, Vector3(0.052, 1.66, -0.137))
	var nose := BoxMesh.new()
	nose.size = Vector3(0.035, 0.045, 0.045)
	_mesh(nose, skin_color, Vector3(0, 1.625, -0.15))
