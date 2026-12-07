extends Node3D

# City 3 uses the uploaded Quaternius castle-wall module as its actual perimeter.
# The source GLB bounds are approximately 2.1m long x 0.94m high x 1.95m deep.
# The instance scale turns each module into a large wall segment:
# 10.5m long x 16.8m high x 4.28m thick.
const WALL_SCENE: PackedScene = preload("res://Castle by Quaternius - opTOmcN3o9.glb")
const PALACE_SCENE: PackedScene = preload("res://Palace by Poly by Google - f5wb0x6Qk3j.glb")

const CITY_SIZE := 1000.0
const WALL_LINE := 480.0
const SEGMENT_LENGTH := 10.5
const WALL_HEIGHT := 16.8
const WALL_THICKNESS := 4.28
const WALL_SCALE := Vector3(5.0, 18.0, 2.2)
const SEGMENTS_PER_SIDE := 92
const GATE_LEFT_INDEX := 45
const GATE_RIGHT_INDEX := 46

# The palace GLB bounds are about 29m x 22.7m x 38.9m.
# Its lowest vertex is slightly below its origin, so lift it to sit on the city ground.
const PALACE_GROUND_OFFSET := 0.282

func _ready() -> void:
	_build_ground()
	_build_palace()
	_build_perimeter()

func _build_ground() -> void:
	var ground := MeshInstance3D.new()
	ground.name = "City3Ground"
	var plane := PlaneMesh.new()
	plane.size = Vector2(CITY_SIZE, CITY_SIZE)
	ground.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.34, 0.36, 0.34)
	mat.roughness = 1.0
	ground.material_override = mat
	add_child(ground)

	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(CITY_SIZE, 0.5, CITY_SIZE)
	shape.shape = box
	shape.position.y = -0.25
	body.add_child(shape)
	add_child(body)

func _build_palace() -> void:
	var palace := PALACE_SCENE.instantiate() as Node3D
	palace.name = "City3Palace"
	palace.position = Vector3(0.0, PALACE_GROUND_OFFSET, 0.0)
	palace.scale = Vector3(12.0, 12.0, 12.0)
	_add_no_shadow(palace)
	add_child(palace)

	# Generate static triangle-mesh collision from the imported palace geometry.
	# This keeps the visible building and its collision aligned without adding
	# a second, oversized box that would block the entrances.
	_add_palace_collision(palace)

func _add_palace_collision(node: Node) -> void:
	if node is MeshInstance3D and node.mesh != null:
		node.create_trimesh_collision()
	for child in node.get_children():
		_add_palace_collision(child)

func _build_perimeter() -> void:
	# Front and rear walls. Two front modules are deliberately omitted to
	# leave a centered 21m-wide main entrance.
	for i in range(SEGMENTS_PER_SIDE):
		var offset := -WALL_LINE + SEGMENT_LENGTH * 0.5 + float(i) * SEGMENT_LENGTH
		if i != GATE_LEFT_INDEX and i != GATE_RIGHT_INDEX:
			_add_wall_segment(Vector3(offset, 0.0, -WALL_LINE), 0.0, "FrontWall_%02d" % i)
		_add_wall_segment(Vector3(offset, 0.0, WALL_LINE), 0.0, "RearWall_%02d" % i)

	# Left and right sides meet the front/rear ends without corner gaps.
	for i in range(SEGMENTS_PER_SIDE):
		var offset := -WALL_LINE + SEGMENT_LENGTH * 0.5 + float(i) * SEGMENT_LENGTH
		_add_wall_segment(Vector3(-WALL_LINE, 0.0, offset), PI * 0.5, "LeftWall_%02d" % i)
		_add_wall_segment(Vector3(WALL_LINE, 0.0, offset), PI * 0.5, "RightWall_%02d" % i)

func _add_wall_segment(at: Vector3, turn: float, node_name: String) -> void:
	var visual := WALL_SCENE.instantiate() as Node3D
	visual.name = node_name
	visual.position = at
	visual.rotation.y = turn
	visual.scale = WALL_SCALE
	_add_no_shadow(visual)
	add_child(visual)

	# Use a simple, reliable box collider matching the enlarged wall module.
	# A tiny overlap at the ends prevents hairline gaps between collision boxes.
	var collider := StaticBody3D.new()
	collider.name = node_name + "_Collision"
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(SEGMENT_LENGTH + 0.12, WALL_HEIGHT, WALL_THICKNESS + 0.12)
	collision.shape = box
	collision.position.y = WALL_HEIGHT * 0.5
	collider.add_child(collision)
	collider.position = at
	collider.rotation.y = turn
	add_child(collider)

func _add_no_shadow(node: Node) -> void:
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_add_no_shadow(child)
