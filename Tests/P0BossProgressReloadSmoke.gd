extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const BOSS_ROOM_ID: String = "p0_boss_001_test"
const EXPECTED_ENEMY_COUNT: int = 5

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0BossProgressReloadSmoke] start")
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
	await _run_reload_cycle(save_path)
	_remove_save_file(save_path)
	_finish()


func _run_reload_cycle(save_path: String) -> void:
	var start_room: Node = _manager.call("get_current_room") as Node
	_assert(start_room != null, "reload cycle should start in P0 enemy room")
	if start_room == null:
		return
	_assert(start_room.has_method("get_boss_gate_state"), "start room should expose Boss Gate state")
	_assert(start_room.has_method("handle_boss_gate_interact"), "start room should expose Boss Gate interaction")
	if not start_room.has_method("get_boss_gate_state") or not start_room.has_method("handle_boss_gate_interact"):
		return

	var player: Node2D = start_room.get_node_or_null("Player") as Node2D
	_assert(player != null, "start room should contain player for reload cycle")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats for reload cycle")
	if stats == null:
		return
	stats.set("attack_power", 999)

	for defeated_index: int in range(EXPECTED_ENEMY_COUNT):
		var enemy: Node2D = _first_alive_enemy()
		_assert(enemy != null, "reload cycle should find alive P0 enemy %d" % defeated_index)
		if enemy == null:
			return
		await _defeat_enemy_and_pickup_drop(start_room, player, enemy)

	var boss_gate_state: Dictionary = start_room.call("get_boss_gate_state") as Dictionary
	_assert(bool(boss_gate_state.get("unlocked", false)), "Boss Gate should unlock before first Boss entry")
	var boss_gate: Area2D = start_room.get_node_or_null("BossGate") as Area2D
	_assert(boss_gate != null, "start room should contain Boss Gate before first entry")
	if boss_gate == null:
		return
	player.global_position = boss_gate.global_position
	await process_frame
	_assert(bool(start_room.call("handle_boss_gate_interact")), "reload cycle should enter Boss room the first time")
	await process_frame
	await process_frame

	var boss_room: Node = _manager.call("get_current_room") as Node
	_assert(boss_room != null and boss_room.has_method("get_boss_encounter_state"), "Boss room should expose encounter state before reload")
	_assert(boss_room != null and boss_room.has_method("handle_exit_gate_interact"), "Boss room should expose return gate interaction before reload")
	if boss_room == null or not boss_room.has_method("get_boss_encounter_state") or not boss_room.has_method("handle_exit_gate_interact"):
		return
	var boss_player: Node2D = boss_room.get_node_or_null("Player") as Node2D
	var boss: Node2D = boss_room.get_node_or_null("BossRoot/Boss001") as Node2D
	_assert(boss_player != null, "Boss room should contain player before reload")
	_assert(boss != null, "Boss room should contain Boss_001 before reload")
	if boss_player == null or boss == null:
		return
	if boss_player.has_method("set_facing_direction"):
		boss_player.call("set_facing_direction", 1.0)
	boss_player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	boss_player.call("play_action", "attack")
	_set_owner_frame(boss_player, _first_active_attack_frame(boss_player))
	_assert(bool(boss_player.call("try_attack_target", boss)), "reload cycle should defeat Boss_001 once")
	await process_frame
	await process_frame

	var defeated_state: Dictionary = boss_room.call("get_boss_encounter_state") as Dictionary
	_assert(bool(defeated_state.get("boss_defeated", false)), "Boss room should mark Boss_001 defeated before reload")
	boss_room.call("collect_all_pending_drops", boss_player)
	await process_frame
	var first_boss_soul: int = int((boss_player.get("stats") as Resource).get("soul"))

	var return_gate_state: Dictionary = boss_room.call("get_exit_gate_state") as Dictionary
	_assert(bool(return_gate_state.get("unlocked", false)), "Boss return gate should unlock before reload")
	var return_gate: Area2D = boss_room.get_node_or_null("ExitGate") as Area2D
	_assert(return_gate != null, "Boss room should contain return gate before reload")
	if return_gate == null:
		return
	boss_player.global_position = return_gate.global_position
	await process_frame
	_assert(bool(boss_room.call("handle_exit_gate_interact")), "reload cycle should return to start room after first Boss defeat")
	await process_frame
	await process_frame

	var returned_room: Node = _manager.call("get_current_room") as Node
	_assert(returned_room != null and returned_room.has_method("get_boss_gate_state"), "returned start room should expose Boss Gate state")
	if returned_room == null or not returned_room.has_method("get_boss_gate_state"):
		return
	var returned_player: Node2D = returned_room.get_node_or_null("Player") as Node2D
	_assert(returned_player != null, "returned start room should contain player before reload")
	if returned_player == null:
		return
	_assert(int((returned_player.get("stats") as Resource).get("soul")) == first_boss_soul, "returned player should keep Boss rewards before reload")

	var reload_boss_gate_state: Dictionary = returned_room.call("get_boss_gate_state") as Dictionary
	_assert(bool(reload_boss_gate_state.get("unlocked", false)), "Boss Gate should stay unlocked after returning")
	var reload_gate: Area2D = returned_room.get_node_or_null("BossGate") as Area2D
	_assert(reload_gate != null, "returned start room should still contain Boss Gate")
	if reload_gate == null:
		return
	returned_player.global_position = reload_gate.global_position
	await process_frame
	_assert(bool(returned_room.call("handle_boss_gate_interact")), "reload cycle should enter Boss room a second time")
	await process_frame
	await process_frame

	var reloaded_boss_room: Node = _manager.call("get_current_room") as Node
	_assert(reloaded_boss_room != null and reloaded_boss_room.has_method("get_boss_encounter_state"), "Boss room should expose encounter state after reload")
	if reloaded_boss_room == null or not reloaded_boss_room.has_method("get_boss_encounter_state"):
		return
	var reloaded_state: Dictionary = reloaded_boss_room.call("get_boss_encounter_state") as Dictionary
	_assert(bool(reloaded_state.get("boss_defeated", false)), "Boss room should remain defeated after re-entry")
	_assert(bool(reloaded_state.get("clear_reward_claimed", false)), "Boss room should keep clear reward state after re-entry")
	_assert(int(reloaded_state.get("current_hp", -1)) == 0, "Boss room should keep Boss HP at zero after re-entry")
	_assert(int(reloaded_state.get("pending_drop_count", -1)) == 0, "Boss room should not respawn drops after re-entry")
	_assert(not reloaded_boss_room.has_node("BossRoot/Boss001"), "Boss room should not respawn Boss_001 after re-entry")
	var reloaded_return_gate: Dictionary = reloaded_boss_room.call("get_exit_gate_state") as Dictionary
	_assert(bool(reloaded_return_gate.get("unlocked", false)), "Boss room should keep return gate unlocked after re-entry")
	_assert(String(reloaded_return_gate.get("target_room_id", "")) == START_ROOM_ID, "Boss room should keep return gate target after re-entry")
	_assert(FileAccess.file_exists(save_path), "reload cycle should keep autosave file present")


func _defeat_enemy_and_pickup_drop(room: Node, player: Node2D, enemy: Node2D) -> void:
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "reload cycle active attack should defeat %s" % enemy.name)
	await process_frame

	var drop_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	var drop_position: Vector2 = drop_state.get("first_drop_position", enemy.global_position) as Vector2
	player.global_position = drop_position
	for frame_index: int in range(24):
		await process_frame
	var after_pickup_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	_assert(int(after_pickup_state.get("pending_drop_count", -1)) == 0, "reload cycle should auto-pickup defeated enemy drop")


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
		print("[P0BossProgressReloadSmoke] PASS")
		quit(0)
	else:
		print("[P0BossProgressReloadSmoke] FAILURES: %s" % str(_failures))
		quit(1)
