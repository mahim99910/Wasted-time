extends Node3D

# City 3 uses the uploaded Quaternius castle-wall module as its actual perimeter.
# The source GLB bounds are approximately 2.1m long x 0.94m high x 1.95m deep.
# The instance scale turns each module into a large wall segment:
# 10.5m long x 11.2m high x 1.07m thick.
const WALL_SCENE: PackedScene = preload("res://Castle by Quaternius - opTOmcN3o9.glb")

const CITY_SIZE := 240.0
const WALL_LINE := 105.0
const SEGMENT_LENGTH := 10.5
const WALL_HEIGHT := 11.2
const WALL_THICKNESS := 1.07
const WALL_SCALE := Vector3(5.0, 12.0, 0.55)
const SEGMENTS_PER_SIDE := 20
const GATE_LEFT_INDEX := 9
const GATE_RIGHT_INDEX := 10

func _ready() -> void:
	_build_ground()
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
