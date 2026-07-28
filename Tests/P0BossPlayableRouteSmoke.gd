extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const BOSS_ROOM_ID: String = "p0_boss_001_test"
const EXPECTED_ENEMY_COUNT: int = 5

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0BossPlayableRouteSmoke] start")
	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "playable manager scene should load")
	if packed == null:
		_finish()
		return

	_manager = packed.instantiate()
	root.add_child(_manager)
	await process_frame
	await process_frame

	var save_path: String = String(_manager.call("get_room_progress_save_path"))
	_remove_save_file(save_path)
	await _run_boss_playable_route(save_path)
	_remove_save_file(save_path)
	_finish()


func _run_boss_playable_route(save_path: String) -> void:
	var room: Node = _manager.call("get_current_room") as Node
	_assert(room != null, "playable route should start in P0 enemy room")
	if room == null:
		return
	_assert(room.has_method("get_boss_gate_state"), "P0 room should expose Boss Gate state")
	_assert(room.has_method("handle_boss_gate_interact"), "P0 room should expose Boss Gate interaction")
	if not room.has_method("get_boss_gate_state") or not room.has_method("handle_boss_gate_interact"):
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "P0 room should contain player before Boss route")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before Boss route")
	if stats == null:
		return
	stats.set("attack_power", 999)

	for defeated_index: int in range(EXPECTED_ENEMY_COUNT):
		var enemy: Node2D = _first_alive_enemy()
		_assert(enemy != null, "Boss route should find alive P0 enemy %d" % defeated_index)
		if enemy == null:
			return
		await _defeat_enemy_and_pickup_drop(room, player, enemy)

	var boss_gate_state: Dictionary = room.call("get_boss_gate_state") as Dictionary
	_assert(bool(boss_gate_state.get("unlocked", false)), "Boss Gate should unlock after clearing P0 enemies")
	_assert(String(boss_gate_state.get("target_room_id", "")) == BOSS_ROOM_ID, "Boss Gate should target Boss_001 room")
	var boss_gate: Area2D = room.get_node_or_null("BossGate") as Area2D
	_assert(boss_gate != null, "P0 room should contain a Boss Gate node")
	if boss_gate == null:
		return
	player.global_position = boss_gate.global_position
	await process_frame
	_assert(bool(room.call("handle_boss_gate_interact")), "Boss Gate should activate after P0 clear")
	await process_frame
	await process_frame

	var boss_transition_state: Dictionary = _manager.call("get_transition_state") as Dictionary
	_assert(String(boss_transition_state.get("current_room_id", "")) == BOSS_ROOM_ID, "Boss Gate should transition into Boss_001 room")
	var boss_room: Node = _manager.call("get_current_room") as Node
	_assert(boss_room != null and boss_room.has_method("get_boss_encounter_state"), "Boss room should expose encounter state")
	_assert(boss_room != null and boss_room.has_method("get_exit_gate_state"), "Boss room should expose return gate state")
	_assert(boss_room != null and boss_room.has_method("handle_exit_gate_interact"), "Boss room should expose return gate interaction")
	if boss_room == null or not boss_room.has_method("get_boss_encounter_state") or not boss_room.has_method("get_exit_gate_state") or not boss_room.has_method("handle_exit_gate_interact"):
		return

	var boss_player: Node2D = boss_room.get_node_or_null("Player") as Node2D
	var boss: Node2D = boss_room.get_node_or_null("BossRoot/Boss001") as Node2D
	_assert(boss_player != null, "Boss room should contain transitioned player")
	_assert(boss != null, "Boss room should contain Boss_001")
	if boss_player == null or boss == null:
		return
	if boss_player.has_method("set_facing_direction"):
		boss_player.call("set_facing_direction", 1.0)
	boss_player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	boss_player.call("play_action", "attack")
	_set_owner_frame(boss_player, _first_active_attack_frame(boss_player))
	_assert(bool(boss_player.call("try_attack_target", boss)), "Boss route attack should defeat Boss_001")
	await process_frame
	await process_frame

	var defeated_state: Dictionary = boss_room.call("get_boss_encounter_state") as Dictionary
	_assert(bool(defeated_state.get("boss_defeated", false)), "Boss_001 should be defeated in playable route")
	_assert(bool(defeated_state.get("clear_reward_claimed", false)), "Boss room should claim clear reward on defeat")
	_assert(int(defeated_state.get("pending_drop_count", 0)) >= 1, "Boss room should spawn a soul drop before collection")
	boss_room.call("collect_all_pending_drops", boss_player)
	await process_frame

	var return_gate_state: Dictionary = boss_room.call("get_exit_gate_state") as Dictionary
	_assert(bool(return_gate_state.get("unlocked", false)), "Boss return gate should unlock after Boss defeat")
	_assert(String(return_gate_state.get("target_room_id", "")) == START_ROOM_ID, "Boss return gate should target P0 enemy room")
	var return_gate: Area2D = boss_room.get_node_or_null("ExitGate") as Area2D
	_assert(return_gate != null, "Boss room should contain a return ExitGate")
	if return_gate == null:
		return
	boss_player.global_position = return_gate.global_position
	await process_frame
	_assert(bool(boss_room.call("handle_exit_gate_interact")), "Boss return gate should activate after Boss clear")
	await process_frame
	await process_frame

	var returned_state: Dictionary = _manager.call("get_transition_state") as Dictionary
	_assert(String(returned_state.get("current_room_id", "")) == START_ROOM_ID, "Boss return gate should return to P0 enemy room")
	var returned_room: Node = _manager.call("get_current_room") as Node
	_assert(returned_room != null and returned_room.has_method("get_combat_loop_state"), "returned P0 room should expose combat loop state")
	if returned_room != null and returned_room.has_method("get_combat_loop_state"):
		var returned_loop_state: Dictionary = returned_room.call("get_combat_loop_state") as Dictionary
		_assert(int(returned_loop_state.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "returned P0 room should preserve defeated enemies after Boss route")
		_assert(int(returned_loop_state.get("enemy_count", -1)) == 0, "returned P0 room should not respawn defeated enemies after Boss route")
	var progress_state: Dictionary = _manager.call("get_room_progress_state") as Dictionary
	var saved_rooms: Dictionary = progress_state.get("rooms", {}) as Dictionary
	_assert(saved_rooms.has(BOSS_ROOM_ID), "Boss room progress should be saved after Boss route")
	if saved_rooms.has(BOSS_ROOM_ID):
		var saved_boss_progress: Dictionary = saved_rooms.get(BOSS_ROOM_ID, {}) as Dictionary
		_assert(bool(saved_boss_progress.get("boss_defeated", false)), "saved Boss progress should record Boss defeated")
	_assert(FileAccess.file_exists(save_path), "Boss playable route should autosave progress")


func _defeat_enemy_and_pickup_drop(room: Node, player: Node2D, enemy: Node2D) -> void:
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "Boss route active attack should defeat %s" % enemy.name)
	await process_frame

	var drop_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	var drop_position: Vector2 = drop_state.get("first_drop_position", enemy.global_position) as Vector2
	player.global_position = drop_position
	for frame_index: int in range(24):
		await process_frame
	var after_pickup_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	_assert(int(after_pickup_state.get("pending_drop_count", -1)) == 0, "Boss route should auto-pickup defeated enemy drop")


func _first_alive_enemy() -> Node2D:
	for node: Node in get_nodes_in_group("p0_enemy"):
		if not is_instance_valid(node):
			continue
		if bool(node.get("is_dead")):
			continue
		var enemy: Node2D = node as Node2D
		if enemy != null:
			return enemy
	return null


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


func _remove_save_file(save_path: String) -> void:
	if save_path.is_empty() or not FileAccess.file_exists(save_path):
		return
	var absolute_path: String = ProjectSettings.globalize_path(save_path)
	DirAccess.remove_absolute(absolute_path)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	paused = false
	Engine.time_scale = 1.0
	if _manager != null and is_instance_valid(_manager):
		_manager.free()
	if _failures.is_empty():
		print("[P0BossPlayableRouteSmoke] PASS")
		quit(0)
	else:
		print("[P0BossPlayableRouteSmoke] FAILURES: %s" % str(_failures))
		quit(1)
