extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const ROOM_REGISTRY_PATH: String = "res://Data/Rooms/p0_room_registry.json"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const BOSS_ROOM_ID: String = "p0_boss_001_test"
const TARGET_ROOM_ID: String = "p0_next_room_stub"
const TARGET_ENTRY_SPAWN_ID: String = "from_p0_enemy_spawn_test"
const BOSS_ENTRY_SPAWN_ID: String = "from_p0_enemy_spawn_test"
const BOSS_RETURN_SPAWN_ID: String = "default"
const RETURN_ENTRY_SPAWN_ID: String = "from_p0_next_room_stub"
const EXPECTED_START_DEFAULT_SPAWN: Vector2 = Vector2(96.0, 396.0)
const EXPECTED_TARGET_ENTRY_SPAWN: Vector2 = Vector2(126.0, 396.0)
const EXPECTED_RETURN_ENTRY_SPAWN: Vector2 = Vector2(1168.0, 396.0)
const EXPECTED_ENEMY_COUNT: int = 5

var _failures: Array[String] = []
var _manager: Node
var _expected_player_hp_after_transition: int = 0
var _expected_player_soul_after_transition: int = 0


func _initialize() -> void:
	print("[P0RoomTransitionManagerSmoke] start")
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

	_assert(manager.has_method("get_transition_state"), "manager should expose transition state")
	_assert(manager.has_method("get_current_room"), "manager should expose current room")
	_assert(manager.has_method("transition_to_room"), "manager should expose room transition API")
	_assert(manager.has_method("get_room_connection_state"), "manager should expose room connection state")
	if not manager.has_method("get_transition_state") or not manager.has_method("get_current_room") or not manager.has_method("transition_to_room") or not manager.has_method("get_room_connection_state"):
		_finish()
		return

	_verify_transition_overlay(manager)
	_verify_room_connections(manager)
	_verify_initial_room(manager)
	await _trigger_exit_transition(manager)
	_verify_stub_room(manager)
	await _trigger_return_transition(manager)
	_verify_returned_room(manager)
	_finish()


func _verify_initial_room(manager: Node) -> void:
	var state: Dictionary = manager.call("get_transition_state") as Dictionary
	var current_room: Node = manager.call("get_current_room") as Node
	_assert(state.has("is_transitioning"), "transition state should expose transition lock")
	_assert(state.has("pending_room_id"), "transition state should expose pending target room")
	_assert(state.has("pending_entry_spawn_id"), "transition state should expose pending entry spawn")
	_assert(state.has("last_entry_spawn_id"), "transition state should expose last entry spawn")
	_assert(state.has("fade_alpha"), "transition state should expose fade alpha")
	_assert(String(state.get("current_room_id", "")) == START_ROOM_ID, "manager should start in P0 enemy room")
	_assert(int(state.get("transition_count", -1)) == 0, "initial room load should not count as player transition")
	_assert(not bool(state.get("is_transitioning", true)), "initial room should not start inside a transition")
	_assert(String(state.get("pending_room_id", "missing")) == "", "initial transition should not have a pending room")
	_assert(String(state.get("pending_entry_spawn_id", "missing")) == "", "initial transition should not have a pending entry spawn")
	_assert(String(state.get("last_entry_spawn_id", "")) == "default", "initial room should report default entry spawn")
	_assert(is_equal_approx(float(state.get("fade_alpha", -1.0)), 0.0), "initial transition fade should be hidden")
	_assert(current_room != null, "manager should instantiate current room")
	_assert(current_room != null and current_room.has_signal("exit_gate_activated"), "current room should expose exit gate signal")
	_assert(current_room != null and current_room.has_method("handle_exit_gate_interact"), "current room should expose exit interaction handler")
	_assert(current_room != null and current_room.has_method("get_entry_spawn_state"), "current room should expose entry spawn state")
	if current_room != null and current_room.has_method("get_entry_spawn_state"):
		var spawn_state: Dictionary = current_room.call("get_entry_spawn_state") as Dictionary
		_assert(String(spawn_state.get("entry_spawn_id", "")) == "default", "initial room should use default spawn id")
		_assert_vector2_close(spawn_state.get("spawn_position", Vector2.ZERO) as Vector2, EXPECTED_START_DEFAULT_SPAWN, "initial room should use default spawn position")


func _verify_transition_overlay(manager: Node) -> void:
	var fade_layer: CanvasLayer = manager.get_node_or_null("TransitionFadeLayer") as CanvasLayer
	var fade_overlay: ColorRect = manager.get_node_or_null("TransitionFadeLayer/TransitionFadeOverlay") as ColorRect
	_assert(fade_layer != null, "manager should create transition fade layer")
	_assert(fade_overlay != null, "manager should create transition fade overlay")


func _verify_room_connections(manager: Node) -> void:
	var connection_state: Dictionary = manager.call("get_room_connection_state") as Dictionary
	var room_ids: Array = connection_state.get("room_ids", []) as Array
	_assert(bool(connection_state.get("registry_loaded", false)), "manager should load room registry data")
	_assert(String(connection_state.get("registry_path", "")) == ROOM_REGISTRY_PATH, "manager should report P0 room registry path")
	_assert(int(connection_state.get("connection_count", -1)) == 4, "manager should expose four P0 room connections")
	_assert(room_ids.has(START_ROOM_ID), "room registry should include P0 enemy room")
	_assert(room_ids.has(BOSS_ROOM_ID), "room registry should include P0 boss room")
	_assert(room_ids.has(TARGET_ROOM_ID), "room registry should include target stub room")
	_assert(String(connection_state.get("start_to_target_spawn_id", "")) == TARGET_ENTRY_SPAWN_ID, "start to target route should name target entry spawn")
	_assert(String(connection_state.get("target_to_start_spawn_id", "")) == RETURN_ENTRY_SPAWN_ID, "target to start route should name return entry spawn")
	var connections: Dictionary = connection_state.get("connections", {}) as Dictionary
	var start_routes: Dictionary = connections.get(START_ROOM_ID, {}) as Dictionary
	var boss_routes: Dictionary = connections.get(BOSS_ROOM_ID, {}) as Dictionary
	_assert(start_routes.has(BOSS_ROOM_ID), "start room should route to boss room")
	_assert(String((start_routes.get(BOSS_ROOM_ID, {}) as Dictionary).get("entry_spawn_id", "")) == BOSS_ENTRY_SPAWN_ID, "start to boss route should name boss entry spawn")
	_assert(boss_routes.has(START_ROOM_ID), "boss room should route back to start room")
	_assert(String((boss_routes.get(START_ROOM_ID, {}) as Dictionary).get("entry_spawn_id", "")) == BOSS_RETURN_SPAWN_ID, "boss to start route should use default entry spawn")


func _trigger_exit_transition(manager: Node) -> void:
	var current_room: Node = manager.call("get_current_room") as Node
	_assert(current_room != null, "current room should exist before exit transition")
	if current_room == null:
		return

	await _clear_room(current_room)
	var player: Node = current_room.get_node_or_null("Player")
	var exit_gate: Area2D = current_room.get_node_or_null("ExitGate") as Area2D
	_assert(player != null, "current room should contain player before exit transition")
	_assert(exit_gate != null, "current room should contain exit gate before exit transition")
	if player != null:
		var stats: Resource = player.get("stats") as Resource
		_assert(stats != null, "current player should expose stats before transition")
		if stats != null:
			_expected_player_hp_after_transition = int(stats.get("current_hp"))
			_expected_player_soul_after_transition = int(stats.get("soul"))
	if player is Node2D and exit_gate != null:
		(player as Node2D).global_position = exit_gate.global_position

	var activated: bool = bool(current_room.call("handle_exit_gate_interact"))
	_assert(activated, "exit interaction should activate after room clear")
	var duplicate_room_activation: bool = bool(current_room.call("handle_exit_gate_interact"))
	_assert(not duplicate_room_activation, "exit interaction should reject repeated activation while transition is pending")
	var pending_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(bool(pending_state.get("is_transitioning", false)), "manager should lock while exit transition is pending")
	_assert(String(pending_state.get("pending_room_id", "")) == TARGET_ROOM_ID, "manager should report pending exit target room")
	_assert(String(pending_state.get("pending_entry_spawn_id", "")) == TARGET_ENTRY_SPAWN_ID, "manager should report pending exit entry spawn")
	_assert(float(pending_state.get("fade_alpha", 0.0)) > 0.0, "manager should show fade overlay during exit transition")
	var duplicate_manager_transition: bool = bool(manager.call("transition_to_room", TARGET_ROOM_ID, "duplicate_exit"))
	_assert(not duplicate_manager_transition, "manager should ignore duplicate transition requests while locked")
	await process_frame
	await process_frame


func _verify_stub_room(manager: Node) -> void:
	var state: Dictionary = manager.call("get_transition_state") as Dictionary
	var current_room: Node = manager.call("get_current_room") as Node
	_assert(String(state.get("current_room_id", "")) == TARGET_ROOM_ID, "manager should transition to target stub room")
	_assert(String(state.get("previous_room_id", "")) == START_ROOM_ID, "manager should remember previous room")
	_assert(int(state.get("transition_count", -1)) == 1, "exit transition should increment transition count")
	_assert(not bool(state.get("is_transitioning", true)), "manager should unlock after exit transition finishes")
	_assert(String(state.get("pending_room_id", "missing")) == "", "manager should clear pending room after exit transition")
	_assert(String(state.get("pending_entry_spawn_id", "missing")) == "", "manager should clear pending entry spawn after exit transition")
	_assert(String(state.get("last_entry_spawn_id", "")) == TARGET_ENTRY_SPAWN_ID, "manager should remember target entry spawn after exit transition")
	_assert(is_equal_approx(float(state.get("fade_alpha", -1.0)), 0.0), "manager should hide fade overlay after exit transition")
	_assert(current_room != null, "target stub room should instantiate")
	_assert(current_room != null and current_room.has_method("get_room_stub_state"), "target stub room should expose stub state")
	if current_room != null and current_room.has_method("get_room_stub_state"):
		var stub_state: Dictionary = current_room.call("get_room_stub_state") as Dictionary
		_assert(String(stub_state.get("room_id", "")) == TARGET_ROOM_ID, "stub room state should report target room id")
		_assert(String(stub_state.get("entry_reason", "")) == "p0_exit_gate", "stub room should explain the transition source")
		_assert(String(stub_state.get("entry_spawn_id", "")) == TARGET_ENTRY_SPAWN_ID, "stub room should receive target entry spawn id")
		_assert_vector2_close(stub_state.get("spawn_position", Vector2.ZERO) as Vector2, EXPECTED_TARGET_ENTRY_SPAWN, "stub room should resolve target entry spawn position")
	var stub_player: Node = current_room.get_node_or_null("Player") if current_room != null else null
	_assert(stub_player != null, "target stub room should contain a transitioned player")
	if stub_player != null:
		if stub_player is Node2D:
			_assert_vector2_close((stub_player as Node2D).global_position, EXPECTED_TARGET_ENTRY_SPAWN, "transitioned player should spawn at target entry point")
		var stub_stats: Resource = stub_player.get("stats") as Resource
		_assert(stub_stats != null, "transitioned player should expose stats")
		if stub_stats != null:
			_assert(int(stub_stats.get("current_hp")) == _expected_player_hp_after_transition, "transitioned player should preserve current HP")
			_assert(int(stub_stats.get("soul")) == _expected_player_soul_after_transition, "transitioned player should preserve soul")
	_assert(get_nodes_in_group("p0_enemy").is_empty(), "old P0 enemies should be cleared after scene transition")


func _trigger_return_transition(manager: Node) -> void:
	var current_room: Node = manager.call("get_current_room") as Node
	_assert(current_room != null, "stub room should exist before return transition")
	if current_room == null:
		return

	_assert(current_room.has_method("get_return_gate_state"), "stub room should expose return gate state")
	_assert(current_room.has_method("handle_exit_gate_interact"), "stub room should expose return exit interaction handler")
	if not current_room.has_method("get_return_gate_state") or not current_room.has_method("handle_exit_gate_interact"):
		return

	var return_gate: Area2D = current_room.get_node_or_null("ReturnGate") as Area2D
	var stub_player: Node = current_room.get_node_or_null("Player")
	_assert(return_gate != null, "stub room should contain return gate")
	_assert(stub_player != null, "stub room should contain player before return transition")
	if stub_player is Node2D and return_gate != null:
		(stub_player as Node2D).global_position = return_gate.global_position
	await process_frame

	var return_state: Dictionary = current_room.call("get_return_gate_state") as Dictionary
	_assert(bool(return_state.get("player_in_range", false)), "stub return gate should report player in range")
	var activated: bool = bool(current_room.call("handle_exit_gate_interact"))
	_assert(activated, "stub return interaction should activate")
	var duplicate_room_activation: bool = bool(current_room.call("handle_exit_gate_interact"))
	_assert(not duplicate_room_activation, "stub return interaction should reject repeated activation while transition is pending")
	var pending_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(bool(pending_state.get("is_transitioning", false)), "manager should lock while return transition is pending")
	_assert(String(pending_state.get("pending_room_id", "")) == START_ROOM_ID, "manager should report pending return target room")
	_assert(String(pending_state.get("pending_entry_spawn_id", "")) == RETURN_ENTRY_SPAWN_ID, "manager should report pending return entry spawn")
	_assert(float(pending_state.get("fade_alpha", 0.0)) > 0.0, "manager should show fade overlay during return transition")
	var duplicate_manager_transition: bool = bool(manager.call("transition_to_room", START_ROOM_ID, "duplicate_return"))
	_assert(not duplicate_manager_transition, "manager should ignore duplicate return requests while locked")
	await process_frame
	await process_frame


func _verify_returned_room(manager: Node) -> void:
	var state: Dictionary = manager.call("get_transition_state") as Dictionary
	var current_room: Node = manager.call("get_current_room") as Node
	_assert(String(state.get("current_room_id", "")) == START_ROOM_ID, "manager should return to P0 enemy room")
	_assert(String(state.get("previous_room_id", "")) == TARGET_ROOM_ID, "manager should remember stub as previous room")
	_assert(int(state.get("transition_count", -1)) == 2, "return transition should increment transition count")
	_assert(not bool(state.get("is_transitioning", true)), "manager should unlock after return transition finishes")
	_assert(String(state.get("pending_room_id", "missing")) == "", "manager should clear pending room after return transition")
	_assert(String(state.get("pending_entry_spawn_id", "missing")) == "", "manager should clear pending entry spawn after return transition")
	_assert(String(state.get("last_entry_spawn_id", "")) == RETURN_ENTRY_SPAWN_ID, "manager should remember return entry spawn after return transition")
	_assert(is_equal_approx(float(state.get("fade_alpha", -1.0)), 0.0), "manager should hide fade overlay after return transition")
	_assert(current_room != null and current_room.has_signal("exit_gate_activated"), "returned room should expose exit gate signal")
	_assert(current_room != null and current_room.has_method("get_entry_spawn_state"), "returned room should expose entry spawn state")
	if current_room != null and current_room.has_method("get_entry_spawn_state"):
		var spawn_state: Dictionary = current_room.call("get_entry_spawn_state") as Dictionary
		_assert(String(spawn_state.get("entry_spawn_id", "")) == RETURN_ENTRY_SPAWN_ID, "returned room should receive return entry spawn id")
		_assert_vector2_close(spawn_state.get("spawn_position", Vector2.ZERO) as Vector2, EXPECTED_RETURN_ENTRY_SPAWN, "returned room should resolve return spawn position")
	var returned_player: Node = current_room.get_node_or_null("Player") if current_room != null else null
	_assert(returned_player != null, "returned P0 room should contain player")
	if returned_player != null:
		if returned_player is Node2D:
			_assert_vector2_close((returned_player as Node2D).global_position, EXPECTED_RETURN_ENTRY_SPAWN, "returned player should spawn at return entry point")
		var returned_stats: Resource = returned_player.get("stats") as Resource
		_assert(returned_stats != null, "returned player should expose stats")
		if returned_stats != null:
			_assert(int(returned_stats.get("soul")) == _expected_player_soul_after_transition, "returned player should preserve soul")
			_assert(int(returned_stats.get("current_hp")) == _expected_player_hp_after_transition, "returned player should preserve current HP")
	_assert(get_nodes_in_group("p0_next_room_stub").is_empty(), "stub room group should be cleared after return transition")


func _clear_room(room: Node) -> void:
	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "P0 room should contain player before clearing")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before clearing")
	if stats != null:
		stats.set("attack_power", 999)

	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		enemies.append(node)
	_assert(enemies.size() == EXPECTED_ENEMY_COUNT, "P0 room should spawn five enemies before clearing")

	for enemy: Node in enemies:
		if not is_instance_valid(enemy):
			continue
		if enemy is Node2D and player is Node2D:
			(player as Node2D).global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
			if player.has_method("set_facing_direction"):
				player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		var hit_ok: bool = bool(player.call("try_attack_target", enemy))
		_assert(hit_ok, "active attack should defeat enemy before room transition: %s" % enemy.name)
		await process_frame


func _set_owner_frame(owner: Node, frame_number: int) -> void:
	var sprite: AnimatedSprite2D = owner.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.frame = frame_number


func _first_active_attack_frame(owner: Node) -> int:
	if not owner.has_method("get_animation_combat_state"):
		return 0
	var state: Dictionary = owner.call("get_animation_combat_state") as Dictionary
	var active_frames: Array = state.get("attack_active_frames", []) as Array
	if active_frames.is_empty():
		return 0
	return int(active_frames[0])


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _assert_vector2_close(actual: Vector2, expected: Vector2, message: String) -> void:
	_assert(actual.distance_to(expected) <= 0.01, "%s (actual=%s expected=%s)" % [message, actual, expected])


func _finish() -> void:
	Engine.time_scale = 1.0
	if _manager != null and is_instance_valid(_manager):
		_manager.free()
	if _failures.is_empty():
		print("[P0RoomTransitionManagerSmoke] PASS")
		quit(0)
	else:
		print("[P0RoomTransitionManagerSmoke] FAILURES: %s" % str(_failures))
		quit(1)
