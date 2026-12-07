extends CharacterBody3D
# Third-person player. Everything is built in code so the project runs with no assets.
# To use a real model: see MODEL_GUIDE.md and call use_custom_model().

const WALK_SPEED := 5.0
const SPRINT_SPEED := 8.5
const JUMP_VELOCITY := 5.5
const TURN_SPEED := 10.0
const MOUSE_SENS := 0.003

const BLACK := Color(0.07, 0.07, 0.09)
const GOLD := Color(0.85, 0.68, 0.2)
const SKIN := Color(0.78, 0.6, 0.48)

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var model: Node3D
var animation_player: AnimationPlayer
var active_animation: StringName = &""
var pivot: Node3D
var arm: SpringArm3D
var cam: Camera3D
var yaw := 0.0
var pitch := -0.3

# --- Touch controls ---
const TOUCH_SENS := 0.006
const JOY_RADIUS := 100.0
const JUMP_RADIUS := 70.0
var hud: Control
var move_touch := -1
var look_touch := -1
var jump_touch := -1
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

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var size := _screen_size()
		if event.pressed:
			if jump_touch == -1 and event.position.distance_to(_jump_center()) < JUMP_RADIUS + 30:
				jump_touch = event.index
				jump_held = true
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
	# Jump button
	var jc := _jump_center()
	hud.draw_circle(jc, JUMP_RADIUS, Color(0.85, 0.68, 0.2, 0.35) if jump_held else fill)
	hud.draw_arc(jc, JUMP_RADIUS, 0, TAU, 48, gold, 3.0)
	var font := ThemeDB.fallback_font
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

	# Push the joystick all the way (or hold Shift) to sprint
	var sprint := Input.is_physical_key_pressed(KEY_SHIFT) or joy_vec.length() > 0.95
	var speed := SPRINT_SPEED if sprint else WALK_SPEED
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed

	if dir != Vector3.ZERO:
		var target := atan2(-dir.x, -dir.z)
		model.rotation.y = lerp_angle(model.rotation.y, target, TURN_SPEED * delta)

	move_and_slide()
	_update_character_animation(sprint)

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
	if scene == null:
		return
	for c in model.get_children():
		c.queue_free()
	animation_player = null
	active_animation = &""
	var character_instance := scene.instantiate()
	model.add_child(character_instance)
	animation_player = _find_animation_player(character_instance)
	if animation_player != null:
		_play_character_animation(&"Idle")
	else:
		push_warning("The custom character loaded, but no AnimationPlayer was found.")

func _find_animation_player(root: Node) -> AnimationPlayer:
	if root is AnimationPlayer:
		return root as AnimationPlayer
	for child in root.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null

func _play_character_animation(animation_name: StringName) -> void:
	if animation_player == null or not is_instance_valid(animation_player):
		return
	if not animation_player.has_animation(animation_name):
		return
	if active_animation == animation_name and animation_player.is_playing():
		return
	active_animation = animation_name
	animation_player.play(animation_name, 0.15)

func _update_character_animation(sprinting: bool) -> void:
	if animation_player == null or not is_instance_valid(animation_player):
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	if horizontal_speed < 0.15:
		_play_character_animation(&"Idle")
	elif sprinting:
		_play_character_animation(&"Run")
	else:
		_play_character_animation(&"Walk")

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

func _build_placeholder() -> void:
	var coat := CylinderMesh.new()
	coat.top_radius = 0.28
	coat.bottom_radius = 0.5
	coat.height = 1.3
	_mesh(coat, BLACK, Vector3(0, 0.75, 0))

	var shoulders := SphereMesh.new()
	shoulders.radius = 0.3
	shoulders.height = 0.5
	_mesh(shoulders, BLACK, Vector3(0, 1.35, 0))

	var head := SphereMesh.new()
	head.radius = 0.17
	head.height = 0.34
	_mesh(head, SKIN, Vector3(0, 1.62, 0))

	var hair := SphereMesh.new()
	hair.radius = 0.18
	hair.height = 0.2
	_mesh(hair, Color(0.15, 0.1, 0.07), Vector3(0, 1.72, 0.0))

	var belt := CylinderMesh.new()
	belt.top_radius = 0.38
	belt.bottom_radius = 0.38
	belt.height = 0.07
	_mesh(belt, GOLD, Vector3(0, 0.95, 0), 0.8)

	var staff := CylinderMesh.new()
	staff.top_radius = 0.03
	staff.bottom_radius = 0.03
	staff.height = 2.1
	_mesh(staff, Color(0.12, 0.1, 0.08), Vector3(0.5, 1.05, -0.1))

	var orb := SphereMesh.new()
	orb.radius = 0.13
	orb.height = 0.26
	_mesh(orb, GOLD, Vector3(0.5, 2.15, -0.1), 0.9)

	# A small "front" marker so you can see which way he faces (-Z).
	var nose := BoxMesh.new()
	nose.size = Vector3(0.06, 0.06, 0.1)
	_mesh(nose, SKIN, Vector3(0, 1.62, -0.18))
