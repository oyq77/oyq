extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0LaunchPauseSmoke] start")
	_assert(String(ProjectSettings.get_setting("application/run/main_scene", "")) == MANAGER_SCENE, "project should launch directly into the P0 room manager")
	_assert(InputMap.has_action("pause"), "InputMap should define pause action")

	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load as launch scene")
	if packed == null:
		_finish()
		return

	var manager: Node = packed.instantiate()
	_manager = manager
	root.add_child(manager)
	await process_frame
	await process_frame

	_assert(manager.has_method("get_runtime_shell_state"), "manager should expose runtime shell state")
	_assert(manager.has_method("set_pause_menu_open"), "manager should expose pause open API")
	_assert(manager.has_method("toggle_pause_menu"), "manager should expose pause toggle API")
	if not manager.has_method("get_runtime_shell_state") or not manager.has_method("set_pause_menu_open") or not manager.has_method("toggle_pause_menu"):
		_finish()
		return

	_verify_pause_nodes(manager)
	_verify_initial_pause_state(manager)
	await _verify_pause_actions(manager)
	_finish()


func _verify_pause_nodes(manager: Node) -> void:
	var panel: Panel = manager.get_node_or_null("PauseLayer/PausePanel") as Panel
	var resume_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseResumeButton") as Button
	var save_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseSaveButton") as Button
	var load_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseLoadButton") as Button
	var restart_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseRestartRoomButton") as Button
	var status_label: Label = manager.get_node_or_null("PauseLayer/PausePanel/PauseStatusLabel") as Label
	_assert(panel != null, "pause layer should include pause panel")
	_assert(resume_button != null, "pause panel should include resume button")
	_assert(save_button != null, "pause panel should include save button")
	_assert(load_button != null, "pause panel should include load button")
	_assert(restart_button != null, "pause panel should include restart room button")
	_assert(status_label != null, "pause panel should include status label")


func _verify_initial_pause_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_runtime_shell_state") as Dictionary
	_assert(not bool(state.get("pause_menu_open", true)), "pause menu should start closed")
	_assert(not bool(state.get("tree_paused", true)), "SceneTree should start unpaused")
	_assert(String(state.get("current_room_id", "")) == "p0_enemy_spawn_test", "runtime shell should report initial room")


func _verify_pause_actions(manager: Node) -> void:
	var save_path: String = String(manager.call("get_room_progress_save_path"))
	_remove_save_file(save_path)
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "current room should exist before pause actions")
	if room == null:
		return

	await _defeat_one_enemy(room)
	manager.call("set_pause_menu_open", true)
	await process_frame

	var open_state: Dictionary = manager.call("get_runtime_shell_state") as Dictionary
	_assert(bool(open_state.get("pause_menu_open", false)), "pause API should open pause menu")
	_assert(bool(open_state.get("tree_paused", false)), "pause API should pause the SceneTree")
	var panel: Panel = manager.get_node_or_null("PauseLayer/PausePanel") as Panel
	_assert(panel != null and panel.visible, "pause panel should be visible while paused")

	var save_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseSaveButton") as Button
	var load_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseLoadButton") as Button
	var restart_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseRestartRoomButton") as Button
	var resume_button: Button = manager.get_node_or_null("PauseLayer/PausePanel/PauseResumeButton") as Button
	var status_label: Label = manager.get_node_or_null("PauseLayer/PausePanel/PauseStatusLabel") as Label
	if save_button == null or load_button == null or restart_button == null or resume_button == null:
		return

	var before_save_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	save_button.emit_signal("pressed")
	var after_save_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	_assert(int(after_save_state.get("manual_save_count", 0)) == int(before_save_state.get("manual_save_count", 0)) + 1, "pause save button should save progress")
	_assert(FileAccess.file_exists(save_path), "pause save should create save file")
	_assert(status_label != null and status_label.text.contains("SAVED"), "pause status should show save result")

	var before_load_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	load_button.emit_signal("pressed")
	var after_load_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	_assert(int(after_load_state.get("manual_load_count", 0)) == int(before_load_state.get("manual_load_count", 0)) + 1, "pause load button should load progress")

	restart_button.emit_signal("pressed")
	await process_frame
	var restarted_room: Node = manager.call("get_current_room") as Node
	var restarted_loop_state: Dictionary = restarted_room.call("get_combat_loop_state") as Dictionary
	_assert(int(restarted_loop_state.get("defeated_count", -1)) == 0, "pause restart should clear defeated progress")
	_assert(int(restarted_loop_state.get("enemy_count", -1)) == 5, "pause restart should respawn all P0 enemies")
	_assert(status_label != null and status_label.text.contains("ROOM RESET"), "pause status should show room reset")

	resume_button.emit_signal("pressed")
	await process_frame
	var closed_state: Dictionary = manager.call("get_runtime_shell_state") as Dictionary
	_assert(not bool(closed_state.get("pause_menu_open", true)), "resume button should close pause menu")
	_assert(not bool(closed_state.get("tree_paused", true)), "resume button should unpause the SceneTree")
	_remove_save_file(save_path)


func _defeat_one_enemy(room: Node) -> void:
	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "room should contain player before pause restart setup")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before pause restart setup")
	if stats != null:
		stats.set("attack_power", 999)

	var enemy: Node = null
	for node: Node in get_nodes_in_group("p0_enemy"):
		enemy = node
		break
	_assert(enemy != null, "pause restart setup should find an enemy")
	if enemy == null:
		return

	if enemy is Node2D and player is Node2D:
		(player as Node2D).global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	var hit_ok: bool = bool(player.call("try_attack_target", enemy))
	_assert(hit_ok, "pause restart setup should defeat one enemy")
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
		print("[P0LaunchPauseSmoke] PASS")
		quit(0)
	else:
		print("[P0LaunchPauseSmoke] FAILURES: %s" % str(_failures))
		quit(1)
