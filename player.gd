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

# Articulated visual rig; these nodes never affect physics or collision.
var torso: Node3D
var head: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_forearm: Node3D
var right_forearm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_knee: Node3D
var right_knee: Node3D
var animation_clock := 0.0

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
	pivot.position.y = 1.42
	add_child(pivot)
	arm = SpringArm3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.3
	arm.shape = s
	arm.spring_length = 3.25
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
	_update_character_animation(delta, sprint)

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

# --- Articulated low-poly character ------------------------------------------
# Visual-only rig: all pivots and meshes are children of Model. The CharacterBody3D
# collision capsule, controller, camera and touch controls remain independent.
const MAT_SKIN := Color(0.78, 0.57, 0.43)
const MAT_HAIR := Color(0.035, 0.025, 0.022)
const MAT_HAIR_LIGHT := Color(0.085, 0.060, 0.048)
const MAT_SHIRT := Color(0.045, 0.043, 0.050)
const MAT_SHIRT_DARK := Color(0.018, 0.018, 0.024)
const MAT_PANTS := Color(0.035, 0.045, 0.065)
const MAT_PANTS_LIGHT := Color(0.085, 0.105, 0.14)
const MAT_SHOE := Color(0.94, 0.94, 0.91)
const MAT_SOLE := Color(0.12, 0.12, 0.13)
const MAT_EYE := Color(0.075, 0.045, 0.035)
const MAT_WHITE := Color(0.96, 0.91, 0.82)
const MAT_ACCENT := Color(0.72, 0.70, 0.64)

var _materials: Dictionary = {}

func _material(key: String, color: Color) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.88
	_materials[key] = mat
	return mat

func _part(parent: Node3D, part_name: String, mesh: Mesh, color: Color, pos: Vector3, scale := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = mesh
	instance.material_override = _material(part_name + str(color), color)
	instance.position = pos
	instance.scale = scale
	instance.rotation = rot
	parent.add_child(instance)
	return instance

func _capsule(parent: Node3D, part_name: String, radius: float, height: float, color: Color, pos: Vector3, scale := Vector3.ONE) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh.rings = 3
	return _part(parent, part_name, mesh, color, pos, scale)

func _sphere(parent: Node3D, part_name: String, size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 8
	mesh.rings = 5
	return _part(parent, part_name, mesh, color, pos, size)

func _box_part(parent: Node3D, part_name: String, size: Vector3, color: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(parent, part_name, mesh, color, pos, Vector3.ONE, rot)

func _build_placeholder() -> void:
	_materials.clear()

	# Legs: separate hip/knee pivots make the walk and run cycles readable.
	left_leg = Node3D.new()
	left_leg.name = "LeftLegPivot"
	left_leg.position = Vector3(-0.092, 0.94, 0.0)
	model.add_child(left_leg)
	right_leg = Node3D.new()
	right_leg.name = "RightLegPivot"
	right_leg.position = Vector3(0.092, 0.94, 0.0)
	model.add_child(right_leg)

	for leg in [left_leg, right_leg]:
		var is_left: bool = (leg == left_leg)
		var xsign := -1.0 if is_left else 1.0
		_capsule(leg, "TrouserThigh", 0.075, 0.44, MAT_PANTS, Vector3(0, -0.205, 0), Vector3(0.96, 1.0, 0.96))
		var knee := Node3D.new()
		knee.name = "KneePivot"
		knee.position.y = -0.40
		leg.add_child(knee)
		if is_left:
			left_knee = knee
		else:
			right_knee = knee
		_capsule(knee, "TrouserShin", 0.061, 0.42, MAT_PANTS, Vector3(0, -0.22, 0), Vector3(0.96, 1.0, 0.94))
		_capsule(knee, "TrouserCuff", 0.062, 0.075, MAT_PANTS_LIGHT, Vector3(0, -0.405, 0), Vector3(0.96, 0.7, 0.94))
		_box_part(knee, "SneakerSole", Vector3(0.125, 0.035, 0.265), MAT_SOLE, Vector3(0, -0.49, -0.045))
		_box_part(knee, "SneakerUpper", Vector3(0.116, 0.105, 0.235), MAT_SHOE, Vector3(0, -0.455, -0.052))
		_box_part(knee, "SneakerToe", Vector3(0.112, 0.065, 0.09), MAT_SHOE, Vector3(0, -0.465, -0.13))
		_box_part(knee, "SneakerStripe", Vector3(0.012, 0.012, 0.12), MAT_ACCENT, Vector3(xsign * 0.059, -0.45, -0.055))

	# Pelvis and tailored shirt torso.
	_box_part(model, "Waist", Vector3(0.285, 0.16, 0.18), MAT_PANTS, Vector3(0, 0.99, 0))
	torso = Node3D.new()
	torso.name = "TorsoPivot"
	torso.position.y = 1.08
	model.add_child(torso)
	_capsule(torso, "ShirtTorso", 0.17, 0.54, MAT_SHIRT, Vector3(0, 0.17, 0), Vector3(1.06, 1.0, 0.84))
	_box_part(torso, "ShirtHem", Vector3(0.28, 0.045, 0.18), MAT_SHIRT_DARK, Vector3(0, -0.055, 0))
	_box_part(torso, "ShirtPlacket", Vector3(0.018, 0.19, 0.012), MAT_SHIRT_DARK, Vector3(0, 0.31, -0.124))
	for button_y in [0.25, 0.31, 0.37]:
		_sphere(torso, "ShirtButton", Vector3(0.012, 0.012, 0.008), MAT_ACCENT, Vector3(0, button_y, -0.134))
	_box_part(torso, "CollarLeft", Vector3(0.075, 0.028, 0.026), MAT_SHIRT_DARK, Vector3(-0.045, 0.455, -0.112), Vector3(0, 0, -0.28))
	_box_part(torso, "CollarRight", Vector3(0.075, 0.028, 0.026), MAT_SHIRT_DARK, Vector3(0.045, 0.455, -0.112), Vector3(0, 0, 0.28))

	# Arms with upper and lower arm pivots.
	left_arm = Node3D.new()
	left_arm.name = "LeftArmPivot"
	left_arm.position = Vector3(-0.20, 0.37, 0)
	torso.add_child(left_arm)
	right_arm = Node3D.new()
	right_arm.name = "RightArmPivot"
	right_arm.position = Vector3(0.20, 0.37, 0)
	torso.add_child(right_arm)
	for arm_node in [left_arm, right_arm]:
		_capsule(arm_node, "ShirtSleeve", 0.069, 0.23, MAT_SHIRT, Vector3(0, -0.075, 0), Vector3(1.0, 1.0, 0.94))
		_capsule(arm_node, "UpperArm", 0.047, 0.29, MAT_SKIN, Vector3(0, -0.255, 0), Vector3(0.96, 1.0, 0.96))
		var forearm := Node3D.new()
		forearm.name = "ForearmPivot"
		forearm.position.y = -0.39
		arm_node.add_child(forearm)
		_capsule(forearm, "Forearm", 0.041, 0.26, MAT_SKIN, Vector3(0, -0.13, 0), Vector3(0.96, 1.0, 0.96))
		_sphere(forearm, "Hand", Vector3(0.082, 0.105, 0.072), MAT_SKIN, Vector3(0, -0.28, -0.008))
		if arm_node == left_arm:
			left_forearm = forearm
		else:
			right_forearm = forearm

	# Neck and youthful head.
	var neck := _capsule(model, "Neck", 0.057, 0.25, MAT_SKIN, Vector3(0, 1.59, 0))
	head = Node3D.new()
	head.name = "HeadPivot"
	head.position = Vector3(0, 1.75, 0)
	model.add_child(head)
	# Rounded male face with a defined jaw, matching the uploaded Cool Man model.
	_sphere(head, "Face", Vector3(0.252, 0.325, 0.218), MAT_SKIN, Vector3(0, 0, -0.008))
	_sphere(head, "Jaw", Vector3(0.205, 0.132, 0.184), MAT_SKIN, Vector3(0, -0.092, -0.018))
	_sphere(head, "Chin", Vector3(0.105, 0.065, 0.105), MAT_SKIN, Vector3(0, -0.135, -0.066))
	# Full, neatly shaped dark beard: cheek lines, chin and moustache are separate
	# visual pieces so the mouth remains readable from the front.
	_sphere(head, "BeardLeftCheek", Vector3(0.092, 0.145, 0.070), MAT_HAIR, Vector3(-0.105, -0.090, -0.080))
	_sphere(head, "BeardRightCheek", Vector3(0.092, 0.145, 0.070), MAT_HAIR, Vector3(0.105, -0.090, -0.080))
	_sphere(head, "BeardChin", Vector3(0.155, 0.075, 0.082), MAT_HAIR, Vector3(0, -0.157, -0.065))
	_sphere(head, "MoustacheLeft", Vector3(0.080, 0.032, 0.026), MAT_HAIR, Vector3(-0.043, -0.073, -0.143))
	_sphere(head, "MoustacheRight", Vector3(0.080, 0.032, 0.026), MAT_HAIR, Vector3(0.043, -0.073, -0.143))
	_sphere(head, "EarLeft", Vector3(0.05, 0.085, 0.05), MAT_SKIN, Vector3(-0.135, -0.005, 0))
	_sphere(head, "EarRight", Vector3(0.05, 0.085, 0.05), MAT_SKIN, Vector3(0.135, -0.005, 0))
	# Eyes, stronger brows and a defined nose. No beard, stubble or pale chin pieces.
	for x in [-0.055, 0.055]:
		_sphere(head, "EyeWhite", Vector3(0.034, 0.022, 0.012), MAT_WHITE, Vector3(x, 0.018, -0.117))
		_sphere(head, "EyePupil", Vector3(0.015, 0.018, 0.009), MAT_EYE, Vector3(x, 0.017, -0.126))
		_box_part(head, "Eyebrow", Vector3(0.055, 0.017, 0.014), MAT_HAIR, Vector3(x, 0.055, -0.119), Vector3(0, 0, -0.13 if x < 0 else 0.13))
	_sphere(head, "Nose", Vector3(0.034, 0.052, 0.038), MAT_SKIN, Vector3(0, -0.025, -0.132))
	_box_part(head, "Mouth", Vector3(0.042, 0.006, 0.008), Color(0.30, 0.12, 0.10), Vector3(0, -0.078, -0.116))
	# Slim dark rectangular spectacles, matching the reference model's eyewear.
	for x in [-0.056, 0.056]:
		_box_part(head, "GlassesTop", Vector3(0.105, 0.009, 0.012), MAT_HAIR, Vector3(x, 0.040, -0.139))
		_box_part(head, "GlassesBottom", Vector3(0.105, 0.008, 0.012), MAT_HAIR, Vector3(x, -0.004, -0.139))
		_box_part(head, "GlassesOuter", Vector3(0.009, 0.045, 0.012), MAT_HAIR, Vector3(x + (-0.052 if x < 0 else 0.052), 0.018, -0.139))
		_box_part(head, "GlassesInner", Vector3(0.009, 0.045, 0.012), MAT_HAIR, Vector3(x + (0.052 if x < 0 else -0.052), 0.018, -0.139))
	_box_part(head, "GlassesBridge", Vector3(0.025, 0.008, 0.012), MAT_HAIR, Vector3(0, 0.032, -0.141))

	# Short, dense dark hairstyle with a raised textured top and close sides.
	_sphere(head, "HairCap", Vector3(0.270, 0.145, 0.238), MAT_HAIR, Vector3(0, 0.145, 0.018))
	_sphere(head, "HairTop", Vector3(0.205, 0.085, 0.175), MAT_HAIR_LIGHT, Vector3(-0.005, 0.205, -0.025))
	_sphere(head, "HairFront", Vector3(0.165, 0.052, 0.078), MAT_HAIR, Vector3(0, 0.145, -0.145))
	_sphere(head, "HairFrontLeft", Vector3(0.075, 0.045, 0.070), MAT_HAIR_LIGHT, Vector3(-0.085, 0.177, -0.118))
	_sphere(head, "HairFrontRight", Vector3(0.075, 0.045, 0.070), MAT_HAIR, Vector3(0.085, 0.177, -0.118))
	# Tapered temples and compact back; no long or feminine-looking locks.
	_sphere(head, "TempleLeft", Vector3(0.035, 0.095, 0.055), MAT_HAIR, Vector3(-0.13, 0.055, -0.005))
	_sphere(head, "TempleRight", Vector3(0.035, 0.095, 0.055), MAT_HAIR, Vector3(0.13, 0.055, -0.005))
	_sphere(head, "HairBack", Vector3(0.245, 0.16, 0.13), MAT_HAIR, Vector3(0, 0.035, 0.105))
	_sphere(head, "HairNape", Vector3(0.16, 0.055, 0.065), MAT_HAIR_LIGHT, Vector3(0, -0.105, 0.105))
	_sphere(head, "TopTextureLeft", Vector3(0.075, 0.045, 0.095), MAT_HAIR_LIGHT, Vector3(-0.075, 0.235, -0.005))
	_sphere(head, "TopTextureRight", Vector3(0.075, 0.04, 0.09), MAT_HAIR, Vector3(0.075, 0.225, 0.025))

	# Minimal white animal crest on the upper back, echoing the uploaded shirt graphic.
	_sphere(torso, "BackCrestHead", Vector3(0.075, 0.075, 0.012), MAT_WHITE, Vector3(0, 0.25, 0.105))
	_capsule(torso, "BackCrestEarLeft", 0.018, 0.105, MAT_WHITE, Vector3(-0.035, 0.33, 0.105))
	_capsule(torso, "BackCrestEarRight", 0.018, 0.105, MAT_WHITE, Vector3(0.035, 0.33, 0.105))
	# Tiny collar/shoulder seams add definition without textures.
	_box_part(torso, "ShoulderSeam", Vector3(0.30, 0.012, 0.012), MAT_SHIRT_DARK, Vector3(0, 0.39, -0.09))
	# Subtle rear yoke and pocket details make the outfit visibly different from the front.
	_box_part(torso, "BackYoke", Vector3(0.25, 0.055, 0.018), MAT_SHIRT_DARK, Vector3(0, 0.34, 0.145))
	_box_part(torso, "BackPanelSeam", Vector3(0.012, 0.20, 0.012), MAT_SHIRT_DARK, Vector3(0, 0.20, 0.15))
	_box_part(model, "RearLeftPocket", Vector3(0.075, 0.085, 0.012), MAT_PANTS_LIGHT, Vector3(-0.075, 0.99, 0.096))
	_box_part(model, "RearRightPocket", Vector3(0.075, 0.085, 0.012), MAT_PANTS_LIGHT, Vector3(0.075, 0.99, 0.096))

func _update_character_animation(delta: float, sprinting: bool) -> void:
	if model == null or left_leg == null:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var moving := horizontal_speed > 0.35 and is_on_floor()
	var running := moving and sprinting
	var blend := minf(1.0, delta * 7.5)
	animation_clock += delta

	if moving:
		var cadence := 9.0 if running else 6.7
		var phase := animation_clock * cadence
		var stride := sin(phase)
		var opposite := sin(phase + PI + 0.045)
		var leg_swing := 0.52 if running else 0.39
		var arm_swing := 0.43 if running else 0.30
		var knee_lift := 0.88 if running else 0.55

		# Softer gait with bent knees, relaxed elbows and counter-rotation through the torso.
		left_leg.rotation.x = lerpf(left_leg.rotation.x, stride * leg_swing, blend)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, opposite * leg_swing, blend)
		left_knee.rotation.x = lerpf(left_knee.rotation.x, maxf(0.0, -stride) * knee_lift, blend)
		right_knee.rotation.x = lerpf(right_knee.rotation.x, maxf(0.0, -opposite) * knee_lift, blend)
		left_arm.rotation.x = lerpf(left_arm.rotation.x, -opposite * arm_swing, blend)
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -stride * arm_swing, blend)
		left_arm.rotation.z = lerpf(left_arm.rotation.z, -0.045, blend)
		right_arm.rotation.z = lerpf(right_arm.rotation.z, 0.045, blend)
		left_forearm.rotation.x = lerpf(left_forearm.rotation.x, 0.10 + maxf(0.0, stride) * 0.18, blend)
		right_forearm.rotation.x = lerpf(right_forearm.rotation.x, 0.10 + maxf(0.0, opposite) * 0.18, blend)
		torso.rotation.x = lerpf(torso.rotation.x, -0.045 if running else -0.018, blend)
		torso.rotation.z = lerpf(torso.rotation.z, sin(phase) * 0.018, blend)
		head.rotation.x = lerpf(head.rotation.x, 0.015, blend)
		head.rotation.z = lerpf(head.rotation.z, -sin(phase) * 0.012, blend)
		model.position.y = lerpf(model.position.y, absf(sin(phase * 2.0 + 0.25)) * (0.016 if running else 0.008), blend)
		model.position.x = lerpf(model.position.x, sin(phase) * 0.012, blend)
	else:
		var breath := sin(animation_clock * 1.35)
		var weight_shift := sin(animation_clock * 0.72)
		left_leg.rotation.x = lerpf(left_leg.rotation.x, 0.0, blend)
		right_leg.rotation.x = lerpf(right_leg.rotation.x, 0.0, blend)
		left_knee.rotation.x = lerpf(left_knee.rotation.x, 0.0, blend)
		right_knee.rotation.x = lerpf(right_knee.rotation.x, 0.0, blend)
		left_arm.rotation.x = lerpf(left_arm.rotation.x, 0.025 + sin(animation_clock * 0.8) * 0.018, blend)
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -0.025 - sin(animation_clock * 0.8) * 0.018, blend)
		left_arm.rotation.z = lerpf(left_arm.rotation.z, -0.035, blend)
		right_arm.rotation.z = lerpf(right_arm.rotation.z, 0.035, blend)
		left_forearm.rotation.x = lerpf(left_forearm.rotation.x, 0.10, blend)
		right_forearm.rotation.x = lerpf(right_forearm.rotation.x, 0.10, blend)
		torso.rotation.x = lerpf(torso.rotation.x, breath * 0.009, blend)
		torso.rotation.z = lerpf(torso.rotation.z, weight_shift * 0.008, blend)
		head.rotation.x = lerpf(head.rotation.x, -breath * 0.006, blend)
		head.rotation.z = lerpf(head.rotation.z, -weight_shift * 0.008, blend)
		model.position.y = lerpf(model.position.y, 0.0, blend)
		model.position.x = lerpf(model.position.x, weight_shift * 0.006, blend)
