extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const EXPECTED_ROOM_COUNT: int = 3
const EXPECTED_CONNECTION_COUNT: int = 4

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0RoomRegistryValidationSmoke] start")
	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load")
	if packed == null:
		_finish()
		return

	var manager: Node = packed.instantiate()
	_manager = manager
	root.add_child(manager)
	await process_frame
	await process_frame

	_assert(manager.has_method("get_room_registry_validation_state"), "manager should expose room registry validation state")
	if not manager.has_method("get_room_registry_validation_state"):
		_finish()
		return

	var validation_state: Dictionary = manager.call("get_room_registry_validation_state") as Dictionary
	_assert(bool(validation_state.get("is_valid", false)), "P0 room registry should validate cleanly")
	_assert(int(validation_state.get("room_count", -1)) == EXPECTED_ROOM_COUNT, "P0 room registry should include expected room count")
	_assert(int(validation_state.get("connection_count", -1)) == EXPECTED_CONNECTION_COUNT, "P0 room registry should include expected connection count")
	_assert((validation_state.get("missing_scene_paths", []) as Array).is_empty(), "P0 room registry should not reference missing scenes")
	_assert((validation_state.get("unknown_connection_rooms", []) as Array).is_empty(), "P0 room registry should not connect unknown rooms")
	_assert((validation_state.get("missing_target_spawn_ids", []) as Array).is_empty(), "P0 room registry should not reference missing target spawn ids")
	_finish()


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	Engine.time_scale = 1.0
	if _manager != null and is_instance_valid(_manager):
		_manager.free()
	if _failures.is_empty():
		print("[P0RoomRegistryValidationSmoke] PASS")
		quit(0)
	else:
		print("[P0RoomRegistryValidationSmoke] FAILURES: %s" % str(_failures))
		quit(1)
