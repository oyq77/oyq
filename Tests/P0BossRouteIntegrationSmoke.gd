extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const BOSS_ROOM_ID: String = "p0_boss_001_test"
const EXPECTED_ROOM_COUNT: int = 3
const EXPECTED_CONNECTION_COUNT: int = 4
const BOSS_ENTRY_SPAWN_ID: String = "from_p0_enemy_spawn_test"
const START_RETURN_SPAWN_ID: String = "default"
const EXPECTED_BOSS_ENTRY_POSITION: Vector2 = Vector2(150.0, 396.0)

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0BossRouteIntegrationSmoke] start")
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

	_assert(manager.has_method("get_room_connection_state"), "manager should expose room connection state")
	_assert(manager.has_method("transition_to_room"), "manager should expose transition API")
	_assert(manager.has_method("get_current_room"), "manager should expose current room")
	if not manager.has_method("get_room_connection_state") or not manager.has_method("transition_to_room") or not manager.has_method("get_current_room"):
		_finish()
		return

	_verify_registry(manager)
	await _verify_transition_to_boss(manager)
	await _verify_return_to_start(manager)
	_finish()


func _verify_registry(manager: Node) -> void:
	var connection_state: Dictionary = manager.call("get_room_connection_state") as Dictionary
	var room_ids: Array = connection_state.get("room_ids", []) as Array
	var connections: Dictionary = connection_state.get("connections", {}) as Dictionary
	_assert(bool(connection_state.get("registry_loaded", false)), "manager should load room registry")
	_assert(room_ids.size() == EXPECTED_ROOM_COUNT, "room registry should expose three P0 rooms including Boss_001")
	_assert(int(connection_state.get("connection_count", -1)) == EXPECTED_CONNECTION_COUNT, "room registry should expose four P0 room routes")
	_assert(room_ids.has(BOSS_ROOM_ID), "room registry should include Boss_001 room")
	var start_routes: Dictionary = connections.get(START_ROOM_ID, {}) as Dictionary
	var boss_routes: Dictionary = connections.get(BOSS_ROOM_ID, {}) as Dictionary
	_assert(start_routes.has(BOSS_ROOM_ID), "P0 enemy room should route to Boss_001 room")
	_assert(String((start_routes.get(BOSS_ROOM_ID, {}) as Dictionary).get("entry_spawn_id", "")) == BOSS_ENTRY_SPAWN_ID, "P0 enemy to Boss_001 route should use boss entry spawn")
	_assert(boss_routes.has(START_ROOM_ID), "Boss_001 room should route back to P0 enemy room")
	_assert(String((boss_routes.get(START_ROOM_ID, {}) as Dictionary).get("entry_spawn_id", "")) == START_RETURN_SPAWN_ID, "Boss_001 return route should use start default spawn")


func _verify_transition_to_boss(manager: Node) -> void:
	var accepted: bool = bool(manager.call("transition_to_room", BOSS_ROOM_ID, "boss_route_smoke"))
	_assert(accepted, "manager should accept transition from P0 enemy room to Boss_001")
	var pending_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(String(pending_state.get("pending_room_id", "")) == BOSS_ROOM_ID, "manager should report pending Boss_001 room")
	_assert(String(pending_state.get("pending_entry_spawn_id", "")) == BOSS_ENTRY_SPAWN_ID, "manager should report Boss_001 entry spawn")
	await process_frame
	await process_frame

	var state: Dictionary = manager.call("get_transition_state") as Dictionary
	var current_room: Node = manager.call("get_current_room") as Node
	_assert(String(state.get("current_room_id", "")) == BOSS_ROOM_ID, "manager should arrive in Boss_001 room")
	_assert(String(state.get("previous_room_id", "")) == START_ROOM_ID, "manager should remember P0 enemy room as previous room")
	_assert(String(state.get("last_entry_spawn_id", "")) == BOSS_ENTRY_SPAWN_ID, "manager should remember Boss_001 entry spawn")
	_assert(current_room != null and current_room.has_method("get_boss_encounter_state"), "current room should expose Boss_001 encounter state")
	_assert(current_room != null and current_room.has_method("get_entry_spawn_state"), "Boss_001 room should expose entry spawn state")
	if current_room != null and current_room.has_method("get_entry_spawn_state"):
		var spawn_state: Dictionary = current_room.call("get_entry_spawn_state") as Dictionary
		_assert(String(spawn_state.get("entry_spawn_id", "")) == BOSS_ENTRY_SPAWN_ID, "Boss_001 room should receive route entry spawn")
		_assert_vector2_close(spawn_state.get("spawn_position", Vector2.ZERO) as Vector2, EXPECTED_BOSS_ENTRY_POSITION, "Boss_001 room should resolve route entry position")


func _verify_return_to_start(manager: Node) -> void:
	var accepted: bool = bool(manager.call("transition_to_room", START_ROOM_ID, "boss_route_return"))
	_assert(accepted, "manager should accept transition from Boss_001 room back to P0 enemy room")
	var pending_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(String(pending_state.get("pending_room_id", "")) == START_ROOM_ID, "manager should report pending return to P0 enemy room")
	_assert(String(pending_state.get("pending_entry_spawn_id", "")) == START_RETURN_SPAWN_ID, "manager should use default start spawn on Boss_001 return")
	await process_frame
	await process_frame

	var state: Dictionary = manager.call("get_transition_state") as Dictionary
	var current_room: Node = manager.call("get_current_room") as Node
	_assert(String(state.get("current_room_id", "")) == START_ROOM_ID, "manager should return to P0 enemy room after Boss_001 route")
	_assert(String(state.get("previous_room_id", "")) == BOSS_ROOM_ID, "manager should remember Boss_001 room as previous room")
	_assert(current_room != null and current_room.has_method("get_entry_spawn_state"), "returned P0 enemy room should expose entry spawn state")
	if current_room != null and current_room.has_method("get_entry_spawn_state"):
		var spawn_state: Dictionary = current_room.call("get_entry_spawn_state") as Dictionary
		_assert(String(spawn_state.get("entry_spawn_id", "")) == START_RETURN_SPAWN_ID, "returned P0 enemy room should use default spawn")


func _assert_vector2_close(actual: Vector2, expected: Vector2, message: String, tolerance: float = 0.1) -> void:
	_assert(actual.distance_to(expected) <= tolerance, "%s (actual=%s expected=%s)" % [message, str(actual), str(expected)])


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	Engine.time_scale = 1.0
	if _manager != null and is_instance_valid(_manager):
		_manager.queue_free()
	if _failures.is_empty():
		print("[P0BossRouteIntegrationSmoke] PASS")
		quit(0)
	else:
		print("[P0BossRouteIntegrationSmoke] FAILURES: %s" % str(_failures))
		quit(1)
