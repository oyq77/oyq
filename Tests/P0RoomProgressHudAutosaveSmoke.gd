extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const TARGET_ROOM_ID: String = "p0_next_room_stub"
const EXPECTED_ENEMY_COUNT: int = 5
const EXPECTED_FULL_SOUL_REWARD: int = 74

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0RoomProgressHudAutosaveSmoke] start")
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

	_assert(manager.has_method("get_save_debug_state"), "manager should expose save debug state")
	_assert(manager.has_method("manual_save_room_progress"), "manager should expose manual room progress save")
	_assert(manager.has_method("manual_load_room_progress"), "manager should expose manual room progress load")
	_assert(manager.has_method("get_room_progress_save_path"), "manager should expose room progress save path")
	if not manager.has_method("get_save_debug_state") or not manager.has_method("manual_save_room_progress") or not manager.has_method("manual_load_room_progress") or not manager.has_method("get_room_progress_save_path"):
		_finish()
		return

	var save_path: String = String(manager.call("get_room_progress_save_path"))
	_remove_save_file(save_path)

	_verify_save_hud_nodes(manager)
	_verify_initial_save_debug_state(manager)
	await _clear_room_and_verify_autosave(manager, save_path)
	await _collect_leave_and_verify_transition_autosave(manager, save_path)
	_verify_manual_save_and_load_buttons(manager)
	_remove_save_file(save_path)
	_finish()


func _verify_save_hud_nodes(manager: Node) -> void:
	var panel: Panel = manager.get_node_or_null("DebugSaveLayer/DebugSavePanel") as Panel
	var save_button: Button = manager.get_node_or_null("DebugSaveLayer/DebugSavePanel/SaveProgressButton") as Button
	var load_button: Button = manager.get_node_or_null("DebugSaveLayer/DebugSavePanel/LoadProgressButton") as Button
	var auto_label: Label = manager.get_node_or_null("DebugSaveLayer/DebugSavePanel/AutosaveStatusLabel") as Label
	var status_label: Label = manager.get_node_or_null("DebugSaveLayer/DebugSavePanel/SaveStatusLabel") as Label
	_assert(panel != null, "manager should create save debug panel")
	_assert(save_button != null, "save debug panel should include save button")
	_assert(load_button != null, "save debug panel should include load button")
	_assert(auto_label != null, "save debug panel should include autosave label")
	_assert(status_label != null, "save debug panel should include save status label")


func _verify_initial_save_debug_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	_assert(bool(state.get("autosave_enabled", false)), "autosave should start enabled")
	_assert(int(state.get("auto_save_count", -1)) == 0, "autosave count should start at zero")
	_assert(int(state.get("manual_save_count", -1)) == 0, "manual save count should start at zero")
	_assert(int(state.get("manual_load_count", -1)) == 0, "manual load count should start at zero")
	_assert(String(state.get("last_save_status", "")).contains("READY"), "save debug status should start ready")


func _clear_room_and_verify_autosave(manager: Node, save_path: String) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "start room should exist before autosave clear")
	if room == null:
		return

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "start room should contain player before autosave clear")
	if player == null:
		return

	await _clear_room(room, player)
	await process_frame
	await process_frame

	var state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	_assert(int(state.get("auto_save_count", 0)) >= 1, "room clear should trigger autosave")
	_assert(String(state.get("last_save_status", "")).contains("AUTO SAVE"), "save debug status should report autosave after clear")
	_assert(FileAccess.file_exists(save_path), "autosave should create room progress JSON after clear")

	var saved_start_progress: Dictionary = _read_saved_room_progress(save_path, START_ROOM_ID)
	_assert(bool(saved_start_progress.get("clear_reward_claimed", false)), "clear autosave should persist clear reward")
	_assert(int(saved_start_progress.get("pending_drop_count", -1)) == EXPECTED_ENEMY_COUNT, "clear autosave should persist pending drops before collection")


func _collect_leave_and_verify_transition_autosave(manager: Node, save_path: String) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "start room should exist before transition autosave")
	if room == null:
		return

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "start room should contain player before transition autosave")
	if player == null:
		return

	room.call("collect_all_pending_drops", player)
	await process_frame
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats after autosave collection")
	if stats != null:
		_assert(int(stats.get("soul")) == EXPECTED_FULL_SOUL_REWARD, "player should have full reward before transition autosave")

	var exit_gate: Area2D = room.get_node_or_null("ExitGate") as Area2D
	_assert(exit_gate != null, "start room should contain exit gate before transition autosave")
	if player is Node2D and exit_gate != null:
		(player as Node2D).global_position = exit_gate.global_position
	await process_frame

	var before_transition_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	var before_transition_auto_count: int = int(before_transition_state.get("auto_save_count", 0))
	var activated: bool = bool(room.call("handle_exit_gate_interact"))
	_assert(activated, "start room exit should activate before transition autosave")
	await process_frame
	await process_frame

	var transition_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(String(transition_state.get("current_room_id", "")) == TARGET_ROOM_ID, "manager should be in target room after transition autosave")
	var save_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	_assert(int(save_state.get("auto_save_count", 0)) > before_transition_auto_count, "room transition should trigger another autosave")
	_assert(String(save_state.get("last_save_status", "")).contains("AUTO SAVE"), "save debug status should report autosave after transition")

	var saved_start_progress: Dictionary = _read_saved_room_progress(save_path, START_ROOM_ID)
	_assert(int(saved_start_progress.get("pending_drop_count", -1)) == 0, "transition autosave should persist collected drops")
	_assert(bool(saved_start_progress.get("exit_gate_unlocked", false)), "transition autosave should persist unlocked exit")


func _verify_manual_save_and_load_buttons(manager: Node) -> void:
	var save_button: Button = manager.get_node_or_null("DebugSaveLayer/DebugSavePanel/SaveProgressButton") as Button
	var load_button: Button = manager.get_node_or_null("DebugSaveLayer/DebugSavePanel/LoadProgressButton") as Button
	var status_label: Label = manager.get_node_or_null("DebugSaveLayer/DebugSavePanel/SaveStatusLabel") as Label
	_assert(save_button != null, "save button should exist before button press")
	_assert(load_button != null, "load button should exist before button press")
	if save_button == null or load_button == null:
		return

	var before_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	var before_manual_save_count: int = int(before_state.get("manual_save_count", 0))
	save_button.emit_signal("pressed")
	var after_save_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	_assert(int(after_save_state.get("manual_save_count", 0)) == before_manual_save_count + 1, "save button should increment manual save count")
	_assert(String(after_save_state.get("last_save_status", "")).contains("MANUAL SAVE"), "save button should update save debug status")
	_assert(status_label != null and status_label.text.contains("MANUAL SAVE"), "save status label should show manual save")

	var before_manual_load_count: int = int(after_save_state.get("manual_load_count", 0))
	manager.call("reset_room_progress", START_ROOM_ID)
	load_button.emit_signal("pressed")
	var after_load_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	_assert(int(after_load_state.get("manual_load_count", 0)) == before_manual_load_count + 1, "load button should increment manual load count")
	_assert(String(after_load_state.get("last_save_status", "")).contains("MANUAL LOAD"), "load button should update save debug status")


func _clear_room(room: Node, player: Node) -> void:
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before clearing autosave room")
	if stats != null:
		stats.set("attack_power", 999)

	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		enemies.append(node)
	_assert(enemies.size() == EXPECTED_ENEMY_COUNT, "autosave room should spawn five enemies before clearing")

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
		_assert(hit_ok, "active attack should defeat enemy before autosave: %s" % enemy.name)
		await process_frame


func _read_saved_room_progress(save_path: String, room_id: String) -> Dictionary:
	if save_path.is_empty() or not FileAccess.file_exists(save_path):
		return {}

	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return {}

	var parsed_value: Variant = JSON.parse_string(file.get_as_text())
	if not parsed_value is Dictionary:
		return {}

	var save_data: Dictionary = parsed_value as Dictionary
	var rooms: Dictionary = save_data.get("rooms", {}) as Dictionary
	var room_progress: Dictionary = rooms.get(room_id, {}) as Dictionary
	return room_progress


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
	Engine.time_scale = 1.0
	if _manager != null and is_instance_valid(_manager):
		_manager.free()
	if _failures.is_empty():
		print("[P0RoomProgressHudAutosaveSmoke] PASS")
		quit(0)
	else:
		print("[P0RoomProgressHudAutosaveSmoke] FAILURES: %s" % str(_failures))
		quit(1)
