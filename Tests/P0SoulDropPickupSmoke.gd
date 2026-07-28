extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0SoulDropPickupSmoke] start")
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
	_assert(room != null, "start room should exist before soul drop pickup")
	if room == null:
		_finish()
		return

	_assert(room.has_method("get_soul_drop_debug_state"), "room should expose soul drop debug state")
	var drop_root: Node2D = room.get_node_or_null("SoulDrops") as Node2D
	_assert(drop_root != null, "room should include SoulDrops root")
	if not room.has_method("get_soul_drop_debug_state"):
		_finish()
		return

	await _kill_enemy_and_verify_visible_drop(manager, room, save_path)
	_remove_save_file(save_path)
	_finish()


func _kill_enemy_and_verify_visible_drop(manager: Node, room: Node, save_path: String) -> void:
	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "room should contain player before soul drop pickup")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before soul drop pickup")
	if stats == null:
		return
	stats.set("attack_power", 999)
	var soul_before: int = int(stats.get("soul"))

	var enemy: Node2D = null
	for node: Node in get_nodes_in_group("p0_enemy"):
		enemy = node as Node2D
		if enemy != null:
			break
	_assert(enemy != null, "soul drop test should find one enemy")
	if enemy == null:
		return

	var expected_reward: int = int(enemy.get("soul_reward"))
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	var hit_ok: bool = bool(player.call("try_attack_target", enemy))
	_assert(hit_ok, "active attack should defeat one enemy before soul drop pickup")
	await process_frame

	var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(loop_state.get("pending_drop_count", -1)) == 1, "enemy death should create one pending soul drop before pickup")
	var drop_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	_assert(int(drop_state.get("pending_drop_count", -1)) == 1, "drop debug state should track one pending drop")
	_assert(int(drop_state.get("visible_drop_count", -1)) == 1, "drop debug state should track one visible drop node")
	_assert(float(drop_state.get("pickup_radius", 0.0)) > 0.0, "drop debug state should expose pickup radius")
	_assert(float(drop_state.get("pickup_arm_delay", 0.0)) > 0.0, "drop debug state should expose pickup delay")

	var drop_root: Node2D = room.get_node_or_null("SoulDrops") as Node2D
	_assert(drop_root != null and drop_root.get_child_count() == 1, "SoulDrops root should contain one visible drop")
	var drop_position: Vector2 = drop_state.get("first_drop_position", Vector2.ZERO) as Vector2
	var save_state_before_pickup: Dictionary = manager.call("get_save_debug_state") as Dictionary
	var auto_save_count_before_pickup: int = int(save_state_before_pickup.get("auto_save_count", 0))

	player.global_position = drop_position
	for frame_index: int in range(24):
		await process_frame

	var post_loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	var post_drop_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	_assert(int(stats.get("soul")) == soul_before + expected_reward, "auto pickup should add the enemy soul reward")
	_assert(int(post_loop_state.get("pending_drop_count", -1)) == 0, "auto pickup should clear pending drop progress")
	_assert(int(post_drop_state.get("visible_drop_count", -1)) == 0, "auto pickup should remove visible drop node")

	var save_state_after_pickup: Dictionary = manager.call("get_save_debug_state") as Dictionary
	_assert(int(save_state_after_pickup.get("auto_save_count", 0)) > auto_save_count_before_pickup, "auto pickup should trigger room progress autosave")
	var saved_progress: Dictionary = _read_saved_room_progress(save_path, START_ROOM_ID)
	_assert(int(saved_progress.get("pending_drop_count", -1)) == 0, "pickup autosave should persist collected drop")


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
		print("[P0SoulDropPickupSmoke] PASS")
		quit(0)
	else:
		print("[P0SoulDropPickupSmoke] FAILURES: %s" % str(_failures))
		quit(1)
