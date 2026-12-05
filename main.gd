extends Node3D

# Preload the procedural world so Godot parses city.gd before the game starts.
const CITY_SCRIPT: Script = preload("res://city.gd")
const PLAYER_SCRIPT: Script = preload("res://player.gd")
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
var player: CharacterBody3D
var hud: Control
var hud_refresh := 0.0
var main_menu: Control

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
	# Keep the game world loaded behind the menu, but prevent movement until Start Game.
	player.set_physics_process(false)
	player.set_process_input(false)
	player.hud.visible = false

	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)

	main_menu = Control.new()
	main_menu.name = "MainMenu"
	main_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(main_menu)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025, 0.025, 0.04, 0.88)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	main_menu.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_menu.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 300)
	center.add_child(panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.07, 0.065, 0.08, 0.98)
	panel_style.border_color = Color(0.85, 0.68, 0.2, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 28
	panel_style.content_margin_right = 28
	panel_style.content_margin_top = 24
	panel_style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", panel_style)

	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)

	var title := Label.new()
	title.text = "WASTED TIME"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.95, 0.78, 0.36))
	column.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "A Fantasy Adventure"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color(0.78, 0.76, 0.72))
	column.add_child(subtitle)

	var start_button := Button.new()
	start_button.text = "START GAME"
	start_button.custom_minimum_size = Vector2(280, 58)
	start_button.add_theme_font_size_override("font_size", 22)
	start_button.pressed.connect(_start_game)
	column.add_child(start_button)

	var exit_button := Button.new()
	exit_button.text = "EXIT THE GAME"
	exit_button.custom_minimum_size = Vector2(280, 52)
	exit_button.add_theme_font_size_override("font_size", 19)
	exit_button.pressed.connect(_exit_game)
	column.add_child(exit_button)

func _start_game() -> void:
	if main_menu != null:
		main_menu.queue_free()
	main_menu = null
	player.set_process_input(true)
	player.set_physics_process(true)
	player.hud.visible = true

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
	env.fog_light_color = hor.darkened(0.05)
	env.fog_density = lerpf(0.0045, 0.0028, day)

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
