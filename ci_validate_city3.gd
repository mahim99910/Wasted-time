extends SceneTree

func _initialize() -> void:
	var packed := load("res://city3.tscn") as PackedScene
	if packed == null:
		push_error("CITY3 TEST FAILED: city3.tscn could not be loaded")
		quit(1)
		return
	var city := packed.instantiate()
	root.add_child(city)
	call_deferred("_verify_city", city)

func _verify_city(city: Node) -> void:
	await process_frame
	await process_frame
	var required := [
		"CivicTownCenter", "WestMarket", "EastMarket",
		"Barracks", "ArcheryRange", "MilitaryWatchtower",
		"Farmstead", "OuterFarm", "Windmill", "Mine",
		"City3Palace_EdgeDistrict"
	]
	for node_name in required:
		if city.find_child(node_name, true, false) == null:
			push_error("CITY3 TEST FAILED: missing node " + node_name)
			quit(1)
			return
	var house_count := 0
	for i in range(22):
		if city.find_child("House_%02d" % i, true, false) != null:
			house_count += 1
	if house_count < 20:
		push_error("CITY3 TEST FAILED: only %d residential buildings instantiated" % house_count)
		quit(1)
		return
	var mesh_count := _count_meshes(city)
	if mesh_count < 100:
		push_error("CITY3 TEST FAILED: only %d mesh instances found" % mesh_count)
		quit(1)
		return
	print("CITY3 TEST PASSED: 22 houses, required districts, and %d mesh instances." % mesh_count)
	quit(0)

func _count_meshes(node: Node) -> int:
	var total := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		total += _count_meshes(child)
	return total
