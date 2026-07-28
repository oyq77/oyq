extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const EXPECTED_ENEMY_COUNT: int = 5
const EXPECTED_DEFEATED_BEFORE_DEATH: int = 2
const EXPECTED_CHECKPOINT_POSITION: Vector2 = Vector2(96.0, 396.0)

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0CheckpointRespawnSmoke] start")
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
	_assert(manager.has_method("get_save_debug_state"), "manager should expose save debug state")
	_assert(manager.has_method("get_room_progress_save_path"), "manager should expose room progress save path")
	if not manager.has_method("get_current_room") or not manager.has_method("get_save_debug_state") or not manager.has_method("get_room_progress_save_path"):
		_finish()
		return

	var save_path: String = String(manager.call("get_room_progress_save_path"))
	_remove_save_file(save_path)

	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "start room should exist before checkpoint respawn")
	if room == null:
		_finish()
		return

	_verify_respawn_contract(room)
	await _defeat_two_enemies(room)
	await _kill_player_and_verify_respawn(manager, room, save_path)
	_remove_save_file(save_path)
	_finish()


func _verify_respawn_contract(room: Node) -> void:
	_assert(room.has_method("get_respawn_debug_state"), "room should expose respawn debug state")
	var checkpoint: Area2D = room.get_node_or_null("Checkpoint") as Area2D
	var respawn_label: Label = room.get_node_or_null("HUDLayer/HUD/RespawnLabel") as Label
	_assert(checkpoint != null, "room should include a Checkpoint Area2D")
	_assert(respawn_label != null, "HUD should include respawn status label")
	if not room.has_method("get_respawn_debug_state"):
		return

	var respawn_state: Dictionary = room.call("get_respawn_debug_state") as Dictionary
	_assert_vector2_close(respawn_state.get("checkpoint_position", Vector2.ZERO) as Vector2, EXPECTED_CHECKPOINT_POSITION, "checkpoint should start at the entry spawn")
	_assert(int(respawn_state.get("respawn_count", -1)) == 0, "respawn count should start at zero")
	_assert(String(respawn_state.get("last_respawn_reason", "")) == "initial", "respawn state should start from initial reason")
	_assert(not bool(respawn_state.get("pending_respawn", true)), "room should not start with a pending respawn")


func _defeat_two_enemies(room: Node) -> void:
	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "room should contain player before partial clear")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before partial clear")
	if stats != null:
		stats.set("attack_power", 999)

	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		enemies.append(node)
	_assert(enemies.size() == EXPECTED_ENEMY_COUNT, "checkpoint room should spawn five enemies before death")

	var defeated: int = 0
	for enemy: Node in enemies:
		if defeated >= EXPECTED_DEFEATED_BEFORE_DEATH:
			break
		if not is_instance_valid(enemy):
			continue
		if enemy is Node2D and player is Node2D:
			(player as Node2D).global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
			if player.has_method("set_facing_direction"):
				player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		var hit_ok: bool = bool(player.call("try_attack_target", enemy))
		_assert(hit_ok, "active attack should defeat enemy before checkpoint death: %s" % enemy.name)
		defeated += 1
		await process_frame

	var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(loop_state.get("defeated_count", -1)) == EXPECTED_DEFEATED_BEFORE_DEATH, "partial clear should remember defeated enemies before death")
	_assert(int(loop_state.get("pending_drop_count", -1)) == EXPECTED_DEFEATED_BEFORE_DEATH, "partial clear should keep pending drops before death")
	_assert(int(loop_state.get("enemy_count", -1)) == EXPECTED_ENEMY_COUNT, "partial clear keeps defeated enemies in cleanup window before death")


func _kill_player_and_verify_respawn(manager: Node, room: Node, save_path: String) -> void:
	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "room should contain player before death")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before death")
	if stats == null:
		return

	var death_position: Vector2 = Vector2(688.0, 396.0)
	player.global_position = death_position
	var before_save_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	var before_autosave_count: int = int(before_save_state.get("auto_save_count", 0))
	var hit_accepted: bool = bool(player.call("receive_hit", 999, death_position + Vector2(72.0, 0.0), 0.0))
	_assert(hit_accepted, "fatal hit should be accepted before checkpoint respawn")
	await process_frame
	await process_frame
	await process_frame

	var combat_state: Dictionary = player.call("get_combat_state") as Dictionary
	_assert(not bool(combat_state.get("is_dead", true)), "player should be alive after checkpoint respawn")
	_assert(int(stats.get("current_hp")) == int(stats.get("max_hp")), "checkpoint respawn should restore player HP")
	_assert_vector2_close(player.global_position, EXPECTED_CHECKPOINT_POSITION, "checkpoint respawn should place player at checkpoint")
	if not room.has_method("get_respawn_debug_state"):
		return

	var respawn_state: Dictionary = room.call("get_respawn_debug_state") as Dictionary
	_assert(int(respawn_state.get("respawn_count", -1)) == 1, "fatal death should increment respawn count once")
	_assert(String(respawn_state.get("last_respawn_reason", "")) == "player_died", "respawn state should record player death reason")
	_assert_vector2_close(respawn_state.get("last_death_position", Vector2.ZERO) as Vector2, death_position, "respawn state should remember death position")
	_assert_vector2_close(respawn_state.get("last_respawn_position", Vector2.ZERO) as Vector2, EXPECTED_CHECKPOINT_POSITION, "respawn state should remember checkpoint position")

	var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(loop_state.get("defeated_count", -1)) == EXPECTED_DEFEATED_BEFORE_DEATH, "checkpoint respawn should preserve defeated enemies")
	_assert(int(loop_state.get("pending_drop_count", -1)) == EXPECTED_DEFEATED_BEFORE_DEATH, "checkpoint respawn should preserve pending drops")
	_assert(int(loop_state.get("enemy_count", -1)) == EXPECTED_ENEMY_COUNT - EXPECTED_DEFEATED_BEFORE_DEATH, "checkpoint respawn should remove defeated bodies and keep surviving enemies")
	_assert(not bool(loop_state.get("clear_reward_claimed", true)), "checkpoint respawn should not claim clear reward early")

	var save_state: Dictionary = manager.call("get_save_debug_state") as Dictionary
	_assert(int(save_state.get("auto_save_count", 0)) > before_autosave_count, "checkpoint respawn should trigger autosave")
	_assert(String(save_state.get("last_save_status", "")).contains("AUTO SAVE"), "save debug state should report respawn autosave")
	_assert(FileAccess.file_exists(save_path), "checkpoint respawn should create save file")

	var saved_progress: Dictionary = _read_saved_room_progress(save_path, START_ROOM_ID)
	_assert(int(saved_progress.get("defeated_count", -1)) == EXPECTED_DEFEATED_BEFORE_DEATH, "respawn autosave should persist defeated count")
	_assert(int(saved_progress.get("pending_drop_count", -1)) == EXPECTED_DEFEATED_BEFORE_DEATH, "respawn autosave should persist pending drops")
	_assert(int(saved_progress.get("respawn_count", -1)) == 1, "respawn autosave should persist respawn count")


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


func _assert_vector2_close(actual: Vector2, expected: Vector2, message: String) -> void:
	var close_enough: bool = actual.distance_to(expected) <= 0.5
	_assert(close_enough, "%s (actual=%s expected=%s)" % [message, actual, expected])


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
		print("[P0CheckpointRespawnSmoke] PASS")
		quit(0)
	else:
		print("[P0CheckpointRespawnSmoke] FAILURES: %s" % str(_failures))
		quit(1)
