extends Node3D

# Preload the procedural world so Godot parses city.gd before the game starts.
const CITY_SCRIPT: Script = preload("res://city.gd")
const PLAYER_SCRIPT: Script = preload("res://player.gd")
const CITY2_SCENE: PackedScene = preload("res://city2.tscn")
const CITY3_SCENE: PackedScene = preload("res://city3.tscn")
const CITY4_SCENE: PackedScene = preload("res://city4.tscn")
# Day/night cycle, sky, sun, moon and stars. Spawns the city and the player.

const DAY_LENGTH := 360.0   # real seconds for one full 24h day
const START_TIME := 0.33    # 0 = midnight, 0.25 = sunrise, 0.5 = noon, 0.75 = sunset
const TIME_RECT := Rect2(20, 20, 190, 64)

const C_DAY_TOP := Color(0.20, 0.45, 0.88)
const C_DAY_HOR := Color(0.68, 0.80, 0.93)
const C_DUSK_TOP := Color(0.30, 0.30, 0.60)
const C_DUSK_HOR := Color(1.00, 0.55, 0.28)
const C_NIGHT_TOP := Color(0.02, 0.03, 0.10)
const C_NIGHT_HOR := Color(0.12, 0.10, 0.22)
const C_DAY_AMB := Color(0.62, 0.70, 0.86)
const C_NIGHT_AMB := Color(0.22, 0.26, 0.48)

var t := START_TIME
var sun: DirectionalLight3D
var moon_light: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var moon: MeshInstance3D
var star_dome: Node3D
var star_mat: StandardMaterial3D
var city: Node3D
var city2: Node3D
var city3: Node3D
var city4: Node3D
var city_select_layer: CanvasLayer
var player: CharacterBody3D
var hud: Control
var hud_refresh := 0.0
var main_menu: Control
var city_menu_button: Button
var return_to_city_after_selection := false

func _ready() -> void:
	_build_sky()
	city = Node3D.new()
	city.name = "City"
	city.set_script(CITY_SCRIPT)
	add_child(city)
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PLAYER_SCRIPT)
	add_child(player)
	player.position = Vector3(0, 1, 12)
	_build_hud()
	_build_city_menu_button()
	_build_main_menu()
	_apply_time()

func _process(delta: float) -> void:
	t = fposmod(t + delta / DAY_LENGTH, 1.0)
	hud_refresh += delta
	if hud_refresh >= 0.25:
		hud_refresh = 0.0
		_apply_time()
		hud.queue_redraw()


func _build_main_menu() -> void:
	# Keep the city visible, but dim it so the title and controls remain readable.
	player.set_physics_process(false)
	player.set_process_input(false)
	player.hud.visible = false

	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	main_menu = Control.new()
	main_menu.name = "MainMenu"
	main_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	layer.add_child(main_menu)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.012, 0.024, 0.78)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_menu.add_child(shade)

	# Subtle gold frame gives the menu a deliberate, finished edge.
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 12
	frame.offset_top = 12
	frame.offset_right = -12
	frame.offset_bottom = -12
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0, 0, 0, 0)
	frame_style.border_color = Color(0.62, 0.45, 0.20, 0.42)
	frame_style.set_border_width_all(1)
	frame_style.set_corner_radius_all(7)
	frame.add_theme_stylebox_override("panel", frame_style)
	main_menu.add_child(frame)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_menu.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.035, 0.055, 0.98)
	panel_style.border_color = Color(0.72, 0.53, 0.24, 0.95)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(10)
	panel_style.shadow_color = Color(0, 0, 0, 0.72)
	panel_style.shadow_size = 24
	panel_style.content_margin_left = 34
	panel_style.content_margin_right = 34
	panel_style.content_margin_top = 22
	panel_style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", panel_style)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)

	var emblem := TextureRect.new()
	emblem.texture = load("res://dragon_icon.svg")
	emblem.custom_minimum_size = Vector2(76, 76)
	emblem.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emblem.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(emblem)

	var title := Label.new()
	title.text = "WASTED TIME"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color(0.96, 0.82, 0.55))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 3)
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "A FANTASY ADVENTURE"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 12)
	subtitle.add_theme_color_override("font_color", Color(0.68, 0.73, 0.82))
	column.add_child(subtitle)

	var divider := HSeparator.new()
	divider.add_theme_color_override("separator_color", Color(0.56, 0.40, 0.19, 0.85))
	column.add_child(divider)

	var start_button := _make_menu_button("BEGIN ADVENTURE", true)
	start_button.pressed.connect(_start_game)
	column.add_child(start_button)

	var exit_button := _make_menu_button("EXIT GAME", false)
	exit_button.pressed.connect(_exit_game)
	column.add_child(exit_button)

	var footer := Label.new()
	footer.text = "EXPLORE  •  DISCOVER  •  SURVIVE"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 10)
	footer.add_theme_color_override("font_color", Color(0.55, 0.58, 0.65))
	column.add_child(footer)

	# A short entrance animation; it does not delay or intercept button input.
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.97, 0.97)
	var intro := create_tween()
	intro.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	intro.tween_property(panel, "modulate:a", 1.0, 0.32)
	intro.parallel().tween_property(panel, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _make_menu_button(caption: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(320, 54 if primary else 46)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.add_theme_font_size_override("font_size", 17 if primary else 14)
	button.add_theme_color_override("font_color", Color(0.10, 0.08, 0.045) if primary else Color(0.86, 0.84, 0.79))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.94, 0.78))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.78, 0.59, 0.29) if primary else Color(0.075, 0.095, 0.13)
	normal.border_color = Color(0.96, 0.79, 0.46) if primary else Color(0.40, 0.35, 0.27)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(6)
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	button.add_theme_stylebox_override("normal", normal)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.91, 0.72, 0.39) if primary else Color(0.15, 0.19, 0.26)
	hover.border_color = Color(1.0, 0.86, 0.56)
	button.add_theme_stylebox_override("hover", hover)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.61, 0.44, 0.20) if primary else Color(0.045, 0.06, 0.085)
	button.add_theme_stylebox_override("pressed", pressed)

	var focus := hover.duplicate() as StyleBoxFlat
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	return button

func _build_city_menu_button() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	city_menu_button = Button.new()
	city_menu_button.text = "CITY MENU"
	city_menu_button.anchor_left = 1.0
	city_menu_button.anchor_right = 1.0
	city_menu_button.offset_left = -150
	city_menu_button.offset_right = -18
	city_menu_button.offset_top = 18
	city_menu_button.offset_bottom = 64
	city_menu_button.custom_minimum_size = Vector2(132, 46)
	city_menu_button.add_theme_font_size_override("font_size", 15)
	city_menu_button.visible = false
	city_menu_button.pressed.connect(_return_to_city_menu)
	layer.add_child(city_menu_button)

func _return_to_city_menu() -> void:
	if is_instance_valid(player):
		player.set_physics_process(false)
		player.set_process_input(false)
		player.hud.visible = false
		player.velocity = Vector3.ZERO
	return_to_city_after_selection = true
	city_menu_button.visible = false
	_show_city_selection()

func _resume_city() -> void:
	if is_instance_valid(city_select_layer):
		city_select_layer.queue_free()
	city_select_layer = null
	return_to_city_after_selection = false
	if is_instance_valid(player):
		player.set_process_input(true)
		player.set_physics_process(true)
		player.hud.visible = true
	city_menu_button.visible = true

func _start_game() -> void:
	if is_instance_valid(main_menu):
		main_menu.queue_free()
	main_menu = null
	_show_city_selection()

func _show_city_selection() -> void:
	city_select_layer = CanvasLayer.new()
	city_select_layer.layer = 110
	add_child(city_select_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	city_select_layer.add_child(root)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.008, 0.012, 0.024, 0.86)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.025, 0.035, 0.055, 0.99)
	style.border_color = Color(0.72, 0.53, 0.24, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 25
	style.content_margin_bottom = 25
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	var heading := Label.new()
	heading.text = "CHOOSE YOUR DESTINATION"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", Color(0.96, 0.82, 0.55))
	col.add_child(heading)
	var c1 := _make_menu_button("CITY 1  ·  THE OLD CITY", true)
	c1.pressed.connect(_select_city1)
	col.add_child(c1)
	var c2 := _make_menu_button("CITY 2  ·  GRAND PALACE", true)
	c2.pressed.connect(_select_city2)
	col.add_child(c2)
	var c3 := _make_menu_button("CITY 3  ·  CASTLE WALLS", true)
	c3.pressed.connect(_select_city3)
	col.add_child(c3)
	var c4 := _make_menu_button("CITY 4  ·  WALLED TOWN", true)
	c4.pressed.connect(_select_city4)
	col.add_child(c4)
	var back := _make_menu_button("BACK TO GAME" if return_to_city_after_selection else "BACK", false)
	back.pressed.connect(_resume_city if return_to_city_after_selection else _back_to_title)
	col.add_child(back)

func _back_to_title() -> void:
	if is_instance_valid(city_select_layer):
		city_select_layer.queue_free()
	_build_main_menu()

func _select_city1() -> void:
	player.collision_mask = 1
	_hide_city4()
	if is_instance_valid(city_select_layer):
		city_select_layer.queue_free()
	if is_instance_valid(city2):
		city2.visible = false
		city2.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(city3):
		city3.visible = false
		city3.process_mode = Node.PROCESS_MODE_DISABLED
	city.visible = true
	city.process_mode = Node.PROCESS_MODE_INHERIT
	player.position = Vector3(0, 1, 12)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.set_process_input(true)
	player.set_physics_process(true)
	player.hud.visible = true
	city_menu_button.visible = true
	return_to_city_after_selection = false

func _select_city2() -> void:
	player.collision_mask = 1
	_hide_city4()
	if is_instance_valid(city_select_layer):
		city_select_layer.queue_free()
	city.visible = false
	city.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(city3):
		city3.visible = false
		city3.process_mode = Node.PROCESS_MODE_DISABLED
	if not is_instance_valid(city2):
		city2 = CITY2_SCENE.instantiate() as Node3D
		add_child(city2)
	else:
		city2.visible = true
		city2.process_mode = Node.PROCESS_MODE_INHERIT
	player.position = Vector3(0, 1.0, 43)
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.set_process_input(true)
	player.set_physics_process(true)
	player.hud.visible = true
	city_menu_button.visible = true
	return_to_city_after_selection = false
	# City 2 disables real-time shadows to keep palace rendering smooth on low-end Android.
	sun.shadow_enabled = false


func _select_city3() -> void:
	player.collision_mask = 1
	_hide_city4()
	if is_instance_valid(city_select_layer):
		city_select_layer.queue_free()
	city.visible = false
	city.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(city2):
		city2.visible = false
		city2.process_mode = Node.PROCESS_MODE_DISABLED
	if not is_instance_valid(city3):
		city3 = CITY3_SCENE.instantiate() as Node3D
		add_child(city3)
	else:
		city3.visible = true
		city3.process_mode = Node.PROCESS_MODE_INHERIT
	player.position = Vector3(-275, 1.0, 0)
	player.velocity = Vector3.ZERO
	player.yaw = -PI / 2.0
	player.set_process_input(true)
	player.set_physics_process(true)
	player.hud.visible = true
	city_menu_button.visible = true
	return_to_city_after_selection = false
	# City 3 uses the GLB wall modules without real-time shadows for mobile performance.
	sun.shadow_enabled = false

func _city4_spawn_z() -> float:
	if is_instance_valid(city4) and city4.has_method("spawn_z"):
		return float(city4.call("spawn_z"))
	return 406.32

func _hide_city4() -> void:
	if is_instance_valid(city4):
		city4.visible = false
		city4.process_mode = Node.PROCESS_MODE_DISABLED

func _select_city4() -> void:
	player.collision_mask = 1
	if is_instance_valid(city_select_layer):
		city_select_layer.queue_free()
	city.visible = false
	city.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(city2):
		city2.visible = false
		city2.process_mode = Node.PROCESS_MODE_DISABLED
	if is_instance_valid(city3):
		city3.visible = false
		city3.process_mode = Node.PROCESS_MODE_DISABLED
	if not is_instance_valid(city4):
		city4 = CITY4_SCENE.instantiate() as Node3D
		add_child(city4)
	else:
		city4.visible = true
		city4.process_mode = Node.PROCESS_MODE_INHERIT
	player.position = Vector3(0.0, 1.0, _city4_spawn_z())
	player.velocity = Vector3.ZERO
	player.yaw = 0.0
	player.set_process_input(true)
	player.set_physics_process(true)
	player.hud.visible = true
	city_menu_button.visible = true
	return_to_city_after_selection = false
	sun.shadow_enabled = false

func _recover_player(target_player: CharacterBody3D) -> void:
	if not is_instance_valid(target_player):
		return
	if is_instance_valid(city4) and city4.visible:
		target_player.global_position = Vector3(0.0, 1.0, _city4_spawn_z())
		target_player.yaw = 0.0
		target_player.velocity = Vector3.ZERO
	elif is_instance_valid(city2) and city2.visible:
		target_player.global_position = Vector3(0.0, 1.0, 43.0)
		target_player.velocity = Vector3.ZERO
	elif is_instance_valid(city3) and city3.visible:
		target_player.global_position = Vector3(-275.0, 1.0, 0.0)
		target_player.yaw = -PI / 2.0
		target_player.velocity = Vector3.ZERO
	else:
		target_player.global_position = Vector3(0.0, 1.0, 12.0)
		target_player.velocity = Vector3.ZERO

func _exit_game() -> void:
	get_tree().quit()

# ---------- setup ----------

func _build_sky() -> void:
	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	# City 3 is much larger than the original town. Keep nearby buildings
	# (especially the palace) clear and let fog soften only the far skyline.
	env.fog_depth_begin = 180.0
	env.fog_depth_end = 1000.0
	env.volumetric_fog_enabled = false
	env.ssao_enabled = false
	env.ssil_enabled = false
	env.glow_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = false
	sun.directional_shadow_max_distance = 75.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.light_angular_distance = 1.2
	add_child(sun)

	moon_light = DirectionalLight3D.new()
	moon_light.light_color = Color(0.7, 0.78, 1.0)
	moon_light.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(moon_light)

	# Moon disc
	moon = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 16.0
	sm.height = 32.0
	moon.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(0.88, 0.92, 1.0)
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.disable_fog = true
	moon.material_override = mm
	add_child(moon)

	# Stars
	star_dome = Node3D.new()
	add_child(star_dome)
	star_mat = StandardMaterial3D.new()
	star_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	star_mat.disable_fog = true
	star_mat.albedo_color = Color(1, 1, 1, 0)
	var stars := MultiMesh.new()
	stars.transform_format = MultiMesh.TRANSFORM_3D
	var star_mesh := SphereMesh.new()
	star_mesh.radius = 0.8
	star_mesh.height = 1.6
	star_mesh.radial_segments = 4
	star_mesh.rings = 2
	stars.mesh = star_mesh
	stars.instance_count = 260
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 260:
		var v := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
		if v.length() < 0.1:
			v = Vector3.UP
		var sc := rng.randf_range(0.6, 1.6)
		stars.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sc), v.normalized() * 330.0))
	var smi := MultiMeshInstance3D.new()
	smi.multimesh = stars
	smi.material_override = star_mat
	star_dome.add_child(smi)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)

func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var hours := t * 24.0
	var hh := int(hours) % 24
	var mins := int((hours - floorf(hours)) * 60.0)
	hud.draw_rect(TIME_RECT, Color(0, 0, 0, 0.35))
	hud.draw_rect(TIME_RECT, Color(0.85, 0.68, 0.2, 0.8), false, 2.0)
	hud.draw_string(font, TIME_RECT.position + Vector2(0, 33), "%02d:%02d" % [hh, mins],
		HORIZONTAL_ALIGNMENT_CENTER, TIME_RECT.size.x, 30, Color(1, 0.9, 0.6))
	hud.draw_string(font, TIME_RECT.position + Vector2(0, 55), "tap to skip time",
		HORIZONTAL_ALIGNMENT_CENTER, TIME_RECT.size.x, 15, Color(1, 1, 1, 0.7))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and TIME_RECT.has_point(event.position):
		_skip_time()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_T:
		_skip_time()

func _skip_time() -> void:
	var phases := [0.0, 0.27, 0.5, 0.73]
	for ph in phases:
		if ph > t + 0.01:
			t = ph
			return
	t = phases[0]

# ---------- the actual day/night math ----------

func _aim(light: DirectionalLight3D, travel_dir: Vector3) -> void:
	light.transform = Transform3D(Basis.looking_at(travel_dir, Vector3.UP), Vector3.ZERO)

func _apply_time() -> void:
	# Sun position (direction from the world to the sun). Elevation e: >0 day, <0 night.
	var a := (t - 0.25) * TAU
	var p := Vector3(cos(a), sin(a), 0.35).normalized()
	var e := p.y
	_aim(sun, -p)
	_aim(moon_light, p)

	var day := smoothstep(-0.08, 0.30, e)
	var dusk := clampf(1.0 - absf(e) / 0.30, 0.0, 1.0)
	var night := 1.0 - smoothstep(-0.14, 0.10, e)

	var sun_e := smoothstep(-0.02, 0.30, e)
	sun.light_energy = 1.3 * sun_e
	sun.light_color = Color(1.0, 0.5, 0.22).lerp(Color(1.0, 0.96, 0.88), smoothstep(0.0, 0.5, e))
	sun.visible = sun_e > 0.01
	moon_light.light_energy = 0.8 * (1.0 - smoothstep(-0.25, 0.02, e))
	moon_light.visible = moon_light.light_energy > 0.01

	var top := C_NIGHT_TOP.lerp(C_DAY_TOP, day).lerp(C_DUSK_TOP, dusk * 0.75)
	var hor := C_NIGHT_HOR.lerp(C_DAY_HOR, day).lerp(C_DUSK_HOR, dusk * 0.85)
	sky_mat.sky_top_color = top
	sky_mat.sky_horizon_color = hor
	sky_mat.ground_horizon_color = hor
	sky_mat.ground_bottom_color = hor.darkened(0.6)

	env.ambient_light_color = C_NIGHT_AMB.lerp(C_DAY_AMB, day)
	env.ambient_light_energy = lerpf(0.8, 1.0, day)
	# Use a subtle atmospheric haze instead of washing nearby architecture white.
	env.fog_light_color = hor.darkened(0.18)
	env.fog_density = lerpf(0.0010, 0.00045, day)

	# Moon and stars follow the player so they always look far away
	var pp := player.position if player != null else Vector3.ZERO
	moon.position = pp - p * 280.0
	moon.visible = e < 0.05
	star_dome.position = pp
	star_dome.basis = Basis(Vector3(0.3, 1.0, 0.2).normalized(), t * TAU)
	var star_alpha := clampf(night * 1.2 - 0.1, 0.0, 1.0)
	star_mat.albedo_color = Color(1, 1, 1, star_alpha)
	star_dome.visible = star_alpha > 0.02

	if city != null and city.has_method("set_night"):
		city.call("set_night", night)
