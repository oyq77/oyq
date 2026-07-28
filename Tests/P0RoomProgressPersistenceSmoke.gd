extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const TARGET_ROOM_ID: String = "p0_next_room_stub"
const EXPECTED_ENEMY_COUNT: int = 5
const EXPECTED_FULL_SOUL_REWARD: int = 74

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0RoomProgressPersistenceSmoke] start")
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

	_assert(manager.has_method("get_current_room"), "manager should expose current room")
	_assert(manager.has_method("get_room_progress_state"), "manager should expose room progress state")
	_assert(manager.has_method("reset_room_progress"), "manager should expose room progress reset")
	if not manager.has_method("get_current_room") or not manager.has_method("get_room_progress_state") or not manager.has_method("reset_room_progress"):
		_finish()
		return

	await _clear_collect_and_leave_start_room(manager)
	_verify_saved_start_room_progress(manager)
	await _return_to_start_room(manager)
	_verify_returned_start_room_stays_cleared(manager)
	_verify_reset_clears_progress(manager)
	_finish()


func _clear_collect_and_leave_start_room(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "start room should exist before progress clear")
	if room == null:
		return

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "start room should contain player before progress clear")
	if player == null:
		return

	await _clear_room(room, player)
	var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(loop_state.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "start room should be cleared before leaving")
	_assert(bool(loop_state.get("clear_reward_claimed", false)), "start room clear reward should be claimed before leaving")

	room.call("collect_all_pending_drops", player)
	await process_frame
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats after collecting drops")
	if stats != null:
		_assert(int(stats.get("soul")) == EXPECTED_FULL_SOUL_REWARD, "player should have full one-time P0 room reward before leaving")

	var exit_gate: Area2D = room.get_node_or_null("ExitGate") as Area2D
	_assert(exit_gate != null, "start room should contain exit gate before leaving")
	if player is Node2D and exit_gate != null:
		(player as Node2D).global_position = exit_gate.global_position
	await process_frame

	var activated: bool = bool(room.call("handle_exit_gate_interact"))
	_assert(activated, "start room exit should activate after clear")
	await process_frame
	await process_frame

	var current_room_id: String = String((manager.call("get_transition_state") as Dictionary).get("current_room_id", ""))
	_assert(current_room_id == TARGET_ROOM_ID, "manager should move to target room after saved clear")


func _verify_saved_start_room_progress(manager: Node) -> void:
	var progress_state: Dictionary = manager.call("get_room_progress_state") as Dictionary
	var room_progress: Dictionary = progress_state.get("rooms", {}) as Dictionary
	_assert(int(progress_state.get("saved_room_count", -1)) == 1, "manager should save one completed room")
	_assert(room_progress.has(START_ROOM_ID), "manager should save start room progress after leaving")
	if not room_progress.has(START_ROOM_ID):
		return

	var start_progress: Dictionary = room_progress.get(START_ROOM_ID, {}) as Dictionary
	_assert(bool(start_progress.get("clear_reward_claimed", false)), "saved start room progress should remember clear reward")
	_assert(bool(start_progress.get("exit_gate_unlocked", false)), "saved start room progress should remember unlocked exit")
	_assert(int(start_progress.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "saved start room progress should remember defeated enemies")
	_assert(int(start_progress.get("pending_drop_count", -1)) == 0, "saved start room progress should remember collected drops")


func _return_to_start_room(manager: Node) -> void:
	var stub_room: Node = manager.call("get_current_room") as Node
	_assert(stub_room != null, "stub room should exist before returning")
	if stub_room == null:
		return

	var player: Node = stub_room.get_node_or_null("Player")
	var return_gate: Area2D = stub_room.get_node_or_null("ReturnGate") as Area2D
	_assert(player != null, "stub room should contain player before returning")
	_assert(return_gate != null, "stub room should contain return gate before returning")
	if player is Node2D and return_gate != null:
		(player as Node2D).global_position = return_gate.global_position
	await process_frame

	var activated: bool = bool(stub_room.call("handle_exit_gate_interact"))
	_assert(activated, "stub return gate should activate")
	await process_frame
	await process_frame


func _verify_returned_start_room_stays_cleared(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "returned start room should exist")
	if room == null:
		return

	var transition_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(String(transition_state.get("current_room_id", "")) == START_ROOM_ID, "manager should return to start room")

	var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(loop_state.get("enemy_count", -1)) == 0, "cleared start room should not respawn defeated enemies")
	_assert(int(loop_state.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "cleared start room should restore defeated count")
	_assert(int(loop_state.get("pending_drop_count", -1)) == 0, "cleared start room should not recreate collected drops")
	_assert(bool(loop_state.get("clear_reward_claimed", false)), "cleared start room should remember one-time clear reward")

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "returned start room should contain player")
	if player != null:
		var stats: Resource = player.get("stats") as Resource
		_assert(stats != null, "returned player should expose stats")
		if stats != null:
			_assert(int(stats.get("soul")) == EXPECTED_FULL_SOUL_REWARD, "returned player soul should not gain duplicate clear reward")

	var exit_state: Dictionary = room.call("get_exit_gate_state") as Dictionary
	_assert(bool(exit_state.get("unlocked", false)), "cleared start room should keep exit unlocked")
	_assert(not bool(exit_state.get("activated", true)), "cleared start room should not mark exit as already activated after reload")


func _verify_reset_clears_progress(manager: Node) -> void:
	var reset_ok: bool = bool(manager.call("reset_room_progress", START_ROOM_ID))
	_assert(reset_ok, "manager should reset saved start room progress")

	var progress_state: Dictionary = manager.call("get_room_progress_state") as Dictionary
	var room_progress: Dictionary = progress_state.get("rooms", {}) as Dictionary
	_assert(not room_progress.has(START_ROOM_ID), "manager progress state should remove reset start room")

	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "current room should still exist after progress reset")
	if room == null:
		return

	var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(loop_state.get("enemy_count", -1)) == EXPECTED_ENEMY_COUNT, "progress reset should respawn P0 enemies in current room")
	_assert(int(loop_state.get("defeated_count", -1)) == 0, "progress reset should clear defeated count")
	_assert(not bool(loop_state.get("clear_reward_claimed", true)), "progress reset should clear room reward state")
	var exit_state: Dictionary = room.call("get_exit_gate_state") as Dictionary
	_assert(not bool(exit_state.get("unlocked", true)), "progress reset should lock the exit again")


func _clear_room(room: Node, player: Node) -> void:
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before clearing progress room")
	if stats != null:
		stats.set("attack_power", 999)

	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		enemies.append(node)
	_assert(enemies.size() == EXPECTED_ENEMY_COUNT, "progress room should spawn five enemies before clearing")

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
		_assert(hit_ok, "active attack should defeat enemy before progress save: %s" % enemy.name)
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


func _finish() -> void:
	Engine.time_scale = 1.0
	if _manager != null and is_instance_valid(_manager):
		_manager.free()
	if _failures.is_empty():
		print("[P0RoomProgressPersistenceSmoke] PASS")
		quit(0)
	else:
		print("[P0RoomProgressPersistenceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
