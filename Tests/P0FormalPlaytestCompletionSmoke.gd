extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const BOSS_ROOM_ID: String = "p0_boss_001_test"
const EXPECTED_ENEMY_COUNT: int = 5

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0FormalPlaytestCompletionSmoke] start")
	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load")
	if packed == null:
		_finish()
		return

	_manager = packed.instantiate()
	root.add_child(_manager)
	await process_frame
	await process_frame

	_assert(_manager.has_method("set_formal_playtest_mode_enabled"), "manager should expose formal toggle")
	_assert(_manager.has_method("start_formal_playtest_run"), "manager should expose formal start")
	_assert(_manager.has_method("get_formal_playtest_mode_state"), "manager should expose formal state")
	if not _manager.has_method("set_formal_playtest_mode_enabled") \
			or not _manager.has_method("start_formal_playtest_run") \
			or not _manager.has_method("get_formal_playtest_mode_state"):
		_finish()
		return

	_manager.call("set_formal_playtest_mode_enabled", true)
	_assert(bool(_manager.call("start_formal_playtest_run")), "formal run should start")
	await process_frame
	var running_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	_assert(String(running_state.get("status_text", "")) == "FORMAL RUNNING", "formal run should start running before completion")
	_assert(bool(running_state.get("run_active", false)), "formal run should be active before completion")

	await _complete_formal_route()
	await process_frame
	await process_frame

	var complete_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	_assert(String(complete_state.get("status_text", "")) == "FORMAL COMPLETE", "formal run should auto-complete after Boss return")
	_assert(not bool(complete_state.get("run_active", true)), "formal complete state should stop active run")
	_assert(String(complete_state.get("current_room_id", "")) == START_ROOM_ID, "formal completion should finish in start room")
	_assert(String(complete_state.get("walkthrough_status", "")) == "WALKTHROUGH READY", "formal completion should attach ready walkthrough")
	_assert(int(complete_state.get("walkthrough_complete_step_count", 0)) == 7, "formal completion should include complete walkthrough count")
	_assert(_formal_status_text().contains("FORMAL COMPLETE"), "formal overlay should show completion status")
	_finish()


func _complete_formal_route() -> void:
	var room: Node = _manager.call("get_current_room") as Node
	_assert(room != null, "formal completion should start in P0 room")
	if room == null:
		return
	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "P0 room should contain player")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	if stats != null:
		stats.set("attack_power", 999)

	for defeated_index: int in range(EXPECTED_ENEMY_COUNT):
		var enemy: Node2D = _first_alive_enemy()
		_assert(enemy != null, "formal route should find alive enemy %d" % defeated_index)
		if enemy == null:
			return
		await _defeat_enemy_and_pickup_drop(room, player, enemy)

	var boss_gate: Area2D = room.get_node_or_null("BossGate") as Area2D
	_assert(boss_gate != null, "P0 room should contain Boss Gate")
	if boss_gate == null:
		return
	player.global_position = boss_gate.global_position
	await process_frame
	_assert(bool(room.call("handle_boss_gate_interact")), "formal route should enter Boss room")
	await process_frame
	await process_frame

	var boss_room: Node = _manager.call("get_current_room") as Node
	_assert(boss_room != null, "formal route should have Boss room")
	if boss_room == null:
		return
	var boss_player: Node2D = boss_room.get_node_or_null("Player") as Node2D
	var boss: Node2D = boss_room.get_node_or_null("BossRoot/Boss001") as Node2D
	_assert(boss_player != null, "Boss room should contain player")
	_assert(boss != null, "Boss room should contain Boss_001")
	if boss_player == null or boss == null:
		return
	var boss_stats: Resource = boss_player.get("stats") as Resource
	if boss_stats != null:
		boss_stats.set("attack_power", 999)
	if boss_player.has_method("set_facing_direction"):
		boss_player.call("set_facing_direction", 1.0)
	boss_player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	boss_player.call("play_action", "attack")
	_set_owner_frame(boss_player, _first_active_attack_frame(boss_player))
	_assert(bool(boss_player.call("try_attack_target", boss)), "formal route should defeat Boss_001")
	await process_frame
	await process_frame

	boss_room.call("collect_all_pending_drops", boss_player)
	await process_frame
	var return_gate: Area2D = boss_room.get_node_or_null("ExitGate") as Area2D
	_assert(return_gate != null, "Boss room should contain return gate")
	if return_gate == null:
		return
	boss_player.global_position = return_gate.global_position
	await process_frame
	_assert(bool(boss_room.call("handle_exit_gate_interact")), "formal route should activate return gate")
	await process_frame
	await process_frame
	var transition_state: Dictionary = _manager.call("get_transition_state") as Dictionary
	_assert(String(transition_state.get("current_room_id", "")) == START_ROOM_ID, "formal route should return to P0 room")


func _defeat_enemy_and_pickup_drop(room: Node, player: Node2D, enemy: Node2D) -> void:
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "formal route active attack should defeat %s" % enemy.name)
	await process_frame

	var drop_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	var drop_position: Vector2 = drop_state.get("first_drop_position", enemy.global_position) as Vector2
	player.global_position = drop_position
	for frame_index: int in range(24):
		await process_frame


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


func _formal_status_text() -> String:
	var label: Label = _manager.get_node_or_null("FormalPlaytestLayer/FormalPlaytestPanel/FormalStatusLabel") as Label
	if label == null:
		return ""
	return label.text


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
		print("[P0FormalPlaytestCompletionSmoke] PASS")
		quit(0)
	else:
		print("[P0FormalPlaytestCompletionSmoke] FAILURES: %s" % str(_failures))
		quit(1)
