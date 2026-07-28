extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const TARGET_ROOM_ID: String = "p0_next_room_stub"
const EXPECTED_ENEMY_COUNT: int = 5
const EXPECTED_FULL_SOUL_REWARD: int = 74

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0RoomProgressSaveLoadSmoke] start")
	var save_manager: Node = await _create_manager()
	if save_manager == null:
		_finish()
		return

	_assert(save_manager.has_method("get_room_progress_save_path"), "manager should expose room progress save path")
	_assert(save_manager.has_method("save_room_progress_to_disk"), "manager should save room progress to disk")
	_assert(save_manager.has_method("load_room_progress_from_disk"), "manager should load room progress from disk")
	if not save_manager.has_method("get_room_progress_save_path") or not save_manager.has_method("save_room_progress_to_disk") or not save_manager.has_method("load_room_progress_from_disk"):
		_finish()
		return

	var save_path: String = String(save_manager.call("get_room_progress_save_path"))
	_remove_save_file(save_path)

	await _clear_collect_leave_and_save(save_manager)
	_verify_saved_json(save_manager, save_path)
	save_manager.free()
	_manager = null
	await process_frame
	await process_frame

	var load_manager: Node = await _create_manager()
	if load_manager == null:
		_finish()
		return

	var loaded: bool = bool(load_manager.call("load_room_progress_from_disk"))
	_assert(loaded, "fresh manager should load saved room progress JSON")
	await process_frame
	await process_frame
	_verify_loaded_current_room(load_manager)
	_remove_save_file(save_path)
	_finish()


func _create_manager() -> Node:
	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load")
	if packed == null:
		return null

	var manager: Node = packed.instantiate()
	_manager = manager
	root.add_child(manager)
	await process_frame
	await process_frame
	return manager


func _clear_collect_leave_and_save(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "start room should exist before save")
	if room == null:
		return

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "start room should contain player before save")
	if player == null:
		return

	await _clear_room(room, player)
	room.call("collect_all_pending_drops", player)
	await process_frame

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before save")
	if stats != null:
		_assert(int(stats.get("soul")) == EXPECTED_FULL_SOUL_REWARD, "player should have one completed room reward before save")

	var exit_gate: Area2D = room.get_node_or_null("ExitGate") as Area2D
	_assert(exit_gate != null, "start room should contain exit gate before save")
	if player is Node2D and exit_gate != null:
		(player as Node2D).global_position = exit_gate.global_position
	await process_frame

	var activated: bool = bool(room.call("handle_exit_gate_interact"))
	_assert(activated, "start room exit should activate before save")
	await process_frame
	await process_frame

	var transition_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(String(transition_state.get("current_room_id", "")) == TARGET_ROOM_ID, "manager should be in target room before save")
	var saved: bool = bool(manager.call("save_room_progress_to_disk"))
	_assert(saved, "manager should save room progress JSON")


func _verify_saved_json(manager: Node, save_path: String) -> void:
	_assert(FileAccess.file_exists(save_path), "room progress JSON should exist after save")
	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	_assert(file != null, "room progress JSON should be readable")
	if file == null:
		return

	var raw_text: String = file.get_as_text()
	var parsed_value: Variant = JSON.parse_string(raw_text)
	_assert(parsed_value is Dictionary, "room progress JSON should parse as dictionary")
	if not parsed_value is Dictionary:
		return

	var saved_data: Dictionary = parsed_value as Dictionary
	var rooms: Dictionary = saved_data.get("rooms", {}) as Dictionary
	_assert(int(saved_data.get("schema_version", -1)) == 1, "room progress JSON should include schema version")
	_assert(String(saved_data.get("save_path", "")) == save_path, "room progress JSON should include save path")
	_assert(rooms.has(START_ROOM_ID), "room progress JSON should include completed start room")
	if rooms.has(START_ROOM_ID):
		var start_progress: Dictionary = rooms.get(START_ROOM_ID, {}) as Dictionary
		_assert(bool(start_progress.get("clear_reward_claimed", false)), "room progress JSON should remember clear reward")
		_assert(int(start_progress.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "room progress JSON should remember defeated count")
		_assert(int(start_progress.get("pending_drop_count", -1)) == 0, "room progress JSON should remember collected drops")


func _verify_loaded_current_room(manager: Node) -> void:
	var progress_state: Dictionary = manager.call("get_room_progress_state") as Dictionary
	var rooms: Dictionary = progress_state.get("rooms", {}) as Dictionary
	_assert(rooms.has(START_ROOM_ID), "fresh manager should hold loaded start room progress")

	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "fresh manager current room should exist after load")
	if room == null:
		return

	var transition_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(String(transition_state.get("current_room_id", "")) == START_ROOM_ID, "fresh manager should still be in start room after load")

	var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(loop_state.get("enemy_count", -1)) == 0, "loaded start room should not respawn defeated enemies")
	_assert(int(loop_state.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "loaded start room should restore defeated count")
	_assert(int(loop_state.get("pending_drop_count", -1)) == 0, "loaded start room should not restore collected drops")
	_assert(bool(loop_state.get("clear_reward_claimed", false)), "loaded start room should restore clear reward state")

	var exit_state: Dictionary = room.call("get_exit_gate_state") as Dictionary
	_assert(bool(exit_state.get("unlocked", false)), "loaded start room should keep exit unlocked")


func _clear_room(room: Node, player: Node) -> void:
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before clearing save room")
	if stats != null:
		stats.set("attack_power", 999)

	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		enemies.append(node)
	_assert(enemies.size() == EXPECTED_ENEMY_COUNT, "save room should spawn five enemies before clearing")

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
		_assert(hit_ok, "active attack should defeat enemy before progress JSON save: %s" % enemy.name)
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
	Engine.time_scale = 1.0
	if _manager != null and is_instance_valid(_manager):
		_manager.free()
	if _failures.is_empty():
		print("[P0RoomProgressSaveLoadSmoke] PASS")
		quit(0)
	else:
		print("[P0RoomProgressSaveLoadSmoke] FAILURES: %s" % str(_failures))
		quit(1)
