extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const BOSS_ROOM_ID: String = "p0_boss_001_test"
const EXPECTED_ENEMY_COUNT: int = 5

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0PlayableRunAcceptanceSmoke] start")
	_assert(String(ProjectSettings.get_setting("application/run/main_scene", "")) == MANAGER_SCENE, "project should launch into the playable P0 manager scene")
	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "playable manager scene should load")
	if packed == null:
		_finish()
		return

	var manager: Node = packed.instantiate()
	_manager = manager
	root.add_child(manager)
	await process_frame
	await process_frame

	_assert(manager.has_method("get_current_room"), "manager should expose current room for playable run")
	_assert(manager.has_method("get_transition_state"), "manager should expose transition state for playable run")
	_assert(manager.has_method("get_debug_hud_state"), "manager should expose debug HUD fold state")
	_assert(manager.has_method("set_debug_hud_expanded"), "manager should expose debug HUD fold API")
	_assert(manager.has_method("toggle_debug_hud"), "manager should expose debug HUD toggle API")
	if not manager.has_method("get_current_room") or not manager.has_method("get_transition_state"):
		_finish()
		return
	if not manager.has_method("get_debug_hud_state") or not manager.has_method("set_debug_hud_expanded") or not manager.has_method("toggle_debug_hud"):
		_finish()
		return

	var save_path: String = String(manager.call("get_room_progress_save_path"))
	_remove_save_file(save_path)
	_verify_debug_hud_fold(manager)
	await _run_complete_playable_loop(manager, save_path)
	_remove_save_file(save_path)
	_finish()


func _verify_debug_hud_fold(manager: Node) -> void:
	var toggle_button: Button = manager.get_node_or_null("DebugHudLayer/DebugHudToggleButton") as Button
	_assert(toggle_button != null, "manager should include an always-visible debug HUD toggle button")
	var initial_state: Dictionary = manager.call("get_debug_hud_state") as Dictionary
	_assert(bool(initial_state.get("expanded", false)), "debug HUD should start expanded for tuning")
	_assert(bool(initial_state.get("save_panel_visible", false)), "expanded debug HUD should show save panel")
	_assert(int(initial_state.get("room_debug_visible_count", 0)) >= 2, "expanded debug HUD should show room tuning panels")

	manager.call("set_debug_hud_expanded", false)
	var collapsed_state: Dictionary = manager.call("get_debug_hud_state") as Dictionary
	_assert(not bool(collapsed_state.get("expanded", true)), "debug HUD fold API should collapse debug panels")
	_assert(not bool(collapsed_state.get("save_panel_visible", true)), "collapsed debug HUD should hide save panel")
	_assert(int(collapsed_state.get("room_debug_visible_count", -1)) == 0, "collapsed debug HUD should hide room debug panels")
	_assert(toggle_button != null and toggle_button.visible, "debug HUD toggle should remain visible while panels are collapsed")

	var toggled_open: bool = bool(manager.call("toggle_debug_hud"))
	_assert(toggled_open, "debug HUD toggle API should reopen collapsed panels")
	var expanded_state: Dictionary = manager.call("get_debug_hud_state") as Dictionary
	_assert(bool(expanded_state.get("expanded", false)), "debug HUD should report expanded after toggle")
	_assert(bool(expanded_state.get("save_panel_visible", false)), "expanded debug HUD should restore save panel")
	_assert(int(expanded_state.get("room_debug_visible_count", 0)) >= 2, "expanded debug HUD should restore room debug panels")


func _run_complete_playable_loop(manager: Node, save_path: String) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "playable loop should start with a room")
	if room == null:
		return
	_assert(room.has_method("get_combat_loop_state"), "start room should expose combat loop state")
	_assert(room.has_method("get_soul_drop_debug_state"), "start room should expose soul drop state")
	if not room.has_method("get_combat_loop_state") or not room.has_method("get_soul_drop_debug_state"):
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "start room should contain player for playable loop")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats for playable loop")
	if stats == null:
		return
	stats.set("attack_power", 999)
	var expected_soul_gain: int = int(room.get("clear_reward"))

	for defeated_index: int in range(EXPECTED_ENEMY_COUNT):
		var enemy: Node2D = _first_alive_enemy()
		_assert(enemy != null, "playable loop should find alive enemy %d" % defeated_index)
		if enemy == null:
			return
		expected_soul_gain += int(enemy.get("soul_reward"))
		await _defeat_enemy_and_pickup_drop(room, player, enemy)

	var cleared_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(cleared_state.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "playable loop should defeat all P0 enemies")
	_assert(int(cleared_state.get("pending_drop_count", -1)) == 0, "playable loop should pick up all enemy drops")
	_assert(bool(cleared_state.get("clear_reward_claimed", false)), "playable loop should claim clear reward")
	_assert(int(cleared_state.get("player_soul", -1)) == expected_soul_gain, "playable loop should award clear reward plus all drops")

	var boss_gate_state: Dictionary = room.call("get_boss_gate_state") as Dictionary
	_assert(bool(boss_gate_state.get("unlocked", false)), "playable loop should unlock Boss Gate after clear")
	_assert(String(boss_gate_state.get("target_room_id", "")) == BOSS_ROOM_ID, "playable loop should route Boss Gate to Boss_001")
	var boss_gate: Area2D = room.get_node_or_null("BossGate") as Area2D
	_assert(boss_gate != null, "start room should contain Boss Gate for playable loop")
	if boss_gate == null:
		return
	player.global_position = boss_gate.global_position
	await process_frame
	_assert(bool(room.call("handle_boss_gate_interact")), "playable loop should activate Boss Gate after clear")
	await process_frame
	await process_frame

	var transition_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(String(transition_state.get("current_room_id", "")) == BOSS_ROOM_ID, "playable loop should transition to Boss_001 room")
	_assert(FileAccess.file_exists(save_path), "playable loop autosave should create progress file")

	var boss_room: Node = manager.call("get_current_room") as Node
	_assert(boss_room != null and boss_room.has_method("get_boss_encounter_state"), "Boss room should expose encounter state during playable loop")
	_assert(boss_room != null and boss_room.has_method("get_exit_gate_state"), "Boss room should expose return gate state during playable loop")
	_assert(boss_room != null and boss_room.has_method("handle_exit_gate_interact"), "Boss room should expose return gate interaction during playable loop")
	if boss_room == null or not boss_room.has_method("get_boss_encounter_state") or not boss_room.has_method("get_exit_gate_state") or not boss_room.has_method("handle_exit_gate_interact"):
		return
	var boss_player: Node2D = boss_room.get_node_or_null("Player") as Node2D
	var boss: Node2D = boss_room.get_node_or_null("BossRoot/Boss001") as Node2D
	_assert(boss_player != null, "Boss room should contain player during playable loop")
	_assert(boss != null, "Boss room should contain Boss_001 during playable loop")
	if boss_player == null or boss == null:
		return
	if boss_player.has_method("set_facing_direction"):
		boss_player.call("set_facing_direction", 1.0)
	boss_player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	boss_player.call("play_action", "attack")
	_set_owner_frame(boss_player, _first_active_attack_frame(boss_player))
	_assert(bool(boss_player.call("try_attack_target", boss)), "playable loop should defeat Boss_001 in Boss room")
	await process_frame
	await process_frame

	var boss_state: Dictionary = boss_room.call("get_boss_encounter_state") as Dictionary
	_assert(bool(boss_state.get("boss_defeated", false)), "Boss room should mark Boss_001 defeated")
	_assert(bool(boss_state.get("clear_reward_claimed", false)), "Boss room should claim its clear reward")
	_assert(int(boss_state.get("pending_drop_count", -1)) >= 1, "Boss room should spawn soul drops before collection")
	boss_room.call("collect_all_pending_drops", boss_player)
	await process_frame
	var boss_player_soul: int = int((boss_player.get("stats") as Resource).get("soul"))
	_assert(boss_player_soul == expected_soul_gain + int(boss_state.get("expected_total_reward", 0)), "Boss room should add boss rewards on top of P0 clear rewards")

	var return_state: Dictionary = boss_room.call("get_exit_gate_state") as Dictionary
	_assert(bool(return_state.get("unlocked", false)), "Boss room should unlock return gate after defeat")
	_assert(String(return_state.get("target_room_id", "")) == START_ROOM_ID, "Boss room should route back to start room")
	var return_gate: Area2D = boss_room.get_node_or_null("ExitGate") as Area2D
	_assert(return_gate != null, "Boss room should contain return gate for playable loop")
	if return_gate == null:
		return
	boss_player.global_position = return_gate.global_position
	await process_frame
	_assert(bool(boss_room.call("handle_exit_gate_interact")), "playable loop should return from Boss room")
	await process_frame
	await process_frame

	var returned_room: Node = manager.call("get_current_room") as Node
	_assert(returned_room != null, "playable loop should return to start room after Boss")
	var returned_transition_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(String(returned_transition_state.get("current_room_id", "")) == START_ROOM_ID, "manager should report returned start room after Boss")
	if returned_room == null:
		return
	var returned_loop_state: Dictionary = returned_room.call("get_combat_loop_state") as Dictionary
	_assert(int(returned_loop_state.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "returned room should preserve cleared enemies after Boss")
	_assert(int(returned_loop_state.get("enemy_count", -1)) == 0, "returned room should not respawn cleared enemies after Boss")
	var returned_player: Node2D = returned_room.get_node_or_null("Player") as Node2D
	_assert(returned_player != null, "returned room should contain player before death respawn")
	if returned_player == null:
		return
	_assert(int((returned_player.get("stats") as Resource).get("soul")) == boss_player_soul, "returned player should keep Boss rewards after return")

	manager.call("set_pause_menu_open", true)
	var pause_save_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseSaveButton") as Button
	var pause_resume_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseResumeButton") as Button
	_assert(pause_save_button != null, "pause menu should expose save during playable loop")
	_assert(pause_resume_button != null, "pause menu should expose resume during playable loop")
	if pause_save_button != null:
		pause_save_button.emit_signal("pressed")
	if pause_resume_button != null:
		pause_resume_button.emit_signal("pressed")
	await process_frame

	var death_position: Vector2 = Vector2(688.0, 396.0)
	returned_player.global_position = death_position
	_assert(bool(returned_player.call("receive_hit", 999, death_position + Vector2(64.0, 0.0), 0.0)), "playable loop should accept fatal hit after return")
	await process_frame
	await process_frame
	await process_frame
	var respawn_state: Dictionary = returned_room.call("get_respawn_debug_state") as Dictionary
	var player_state: Dictionary = returned_player.call("get_combat_state") as Dictionary
	_assert(not bool(player_state.get("is_dead", true)), "playable loop should respawn player after fatal hit")
	_assert(int(respawn_state.get("respawn_count", -1)) == 1, "playable loop should record one checkpoint respawn")


func _defeat_enemy_and_pickup_drop(room: Node, player: Node2D, enemy: Node2D) -> void:
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "playable loop active attack should defeat %s" % enemy.name)
	await process_frame

	var drop_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	var drop_position: Vector2 = drop_state.get("first_drop_position", enemy.global_position) as Vector2
	player.global_position = drop_position
	for frame_index: int in range(24):
		await process_frame
	var after_pickup_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	_assert(int(after_pickup_state.get("pending_drop_count", -1)) == 0, "playable loop should auto-pickup defeated enemy drop")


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
		print("[P0PlayableRunAcceptanceSmoke] PASS")
		quit(0)
	else:
		print("[P0PlayableRunAcceptanceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
