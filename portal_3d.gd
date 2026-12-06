extends Area3D

@export_file("*.tscn") var target_scene_path: String = ""
@export var target_spawn_name: String = "EntrySpawn"
@export var player_group: String = "player"
@export_enum("interior", "exterior") var destination_mode: String = "interior"

var _is_switching: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_exited(body: Node3D) -> void:
	if body.is_in_group(player_group):
		_is_switching = false

func _on_body_entered(body: Node3D) -> void:
	if _is_switching or not body.is_in_group(player_group):
		return
	var main := get_tree().current_scene
	if main != null:
		if destination_mode == "interior" and main.has_method("_enter_palace_interior"):
			_is_switching = true
			main.call("_enter_palace_interior", body)
			_is_switching = false
			return
		if destination_mode == "exterior" and main.has_method("_exit_palace_interior"):
			_is_switching = true
			main.call("_exit_palace_interior", body)
			_is_switching = false
			return
	# Fallback for standalone use; the integrated game uses the shared-player path above.
	if target_scene_path != "":
		_is_switching = true
		var game_state := get_node_or_null("/root/GameState")
		if game_state != null and "next_spawn_name" in game_state:
			game_state.next_spawn_name = target_spawn_name
		get_tree().change_scene_to_file(target_scene_path)
