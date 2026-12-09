extends SceneTree

func _initialize() -> void:
	var packed := load("res://city4.tscn") as PackedScene
	if packed == null:
		push_error("CITY4 TEST FAILED: city4.tscn could not be loaded")
		quit(1)
		return
	var city := packed.instantiate()
	root.add_child(city)
	call_deferred("_verify_city", city)

func _verify_city(city: Node) -> void:
	await process_frame
	await process_frame
	for node_name in ["TownCenter_SecondAge_Level3", "Market_SecondAge_Level3", "Barracks_SecondAge_Level3",
			"Archery_SecondAge_Level3", "Windmill_SecondAge", "Mine", "Wall_S_3", "Wall_N_0"]:
		if city.find_child(node_name, true, false) == null:
			push_error("CITY4 TEST FAILED: missing node " + node_name)
			quit(1)
			return
	var meshes := _count_meshes(city)
	if meshes < 100:
		push_error("CITY4 TEST FAILED: only %d mesh instances found" % meshes)
		quit(1)
		return
	var bodies := _count_bodies(city)
	if bodies < 40:
		push_error("CITY4 TEST FAILED: only %d colliders found" % bodies)
		quit(1)
		return
	print("CITY4 TEST PASSED: %d mesh instances, %d colliders." % [meshes, bodies])
	quit(0)

func _count_meshes(node: Node) -> int:
	var total := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		total += _count_meshes(child)
	return total

func _count_bodies(node: Node) -> int:
	var total := 1 if node is StaticBody3D else 0
	for child in node.get_children():
		total += _count_bodies(child)
	return total
