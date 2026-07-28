extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceHistorySmoke] start")
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)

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

	_assert(manager.has_method("get_playtest_acceptance_history_export_path"), "manager should expose acceptance history export path")
	_assert(manager.has_method("get_playtest_acceptance_history_state"), "manager should expose acceptance history state")
	if not manager.has_method("get_playtest_acceptance_history_export_path") \
			or not manager.has_method("get_playtest_acceptance_history_state"):
		_finish()
		return

	_assert(String(manager.call("get_playtest_acceptance_history_export_path")) == HISTORY_EXPORT_PATH, "history export path should match")
	_verify_initial_state(manager)
	_export_baseline(manager)
	await process_frame
	_verify_baseline_state(manager)
	await _defeat_one_enemy(manager)
	_assert(bool(manager.call("export_playtest_acceptance_package")), "second package export should succeed")
	_verify_compare_state(manager)
	_verify_history_file()
	_finish()


func _verify_initial_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_acceptance_history_state") as Dictionary
	_assert(int(state.get("export_count", -1)) == 0, "history state should start with zero exports")
	_assert(String(state.get("status_text", "")).contains("READY"), "history state should start ready")
	_assert((state.get("history_records", []) as Array).is_empty(), "history state should start empty")


func _export_baseline(manager: Node) -> void:
	_assert(bool(manager.call("export_playtest_acceptance_package")), "baseline package export should succeed")
	_assert(FileAccess.file_exists(HISTORY_EXPORT_PATH), "history file should exist after first export")


func _verify_baseline_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_acceptance_history_state") as Dictionary
	_assert(int(state.get("export_count", -1)) == 1, "history state should count the first export")
	_assert(String(state.get("status_text", "")).contains("HISTORY EXPORTED"), "history state should report exported status")
	var records: Array = state.get("history_records", []) as Array
	_assert(records.size() == 1, "history state should contain one record after first export")
	var summary_text: String = String(state.get("summary_text", ""))
	_assert(summary_text.contains("HISTORY 1"), "history summary should mention one record")
	_assert(summary_text.contains("LATEST #1"), "history summary should identify the latest record")


func _defeat_one_enemy(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "history test should have current room")
	if room == null:
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "history test should have player")
	if player == null:
		return

	var enemy: Node2D = _first_alive_enemy()
	_assert(enemy != null, "history test should find an enemy to defeat")
	if enemy == null:
		return

	var hit_count: int = 0
	while hit_count < 4 and is_instance_valid(enemy) and not bool(enemy.get("is_dead")):
		player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		var hit_ok: bool = bool(player.call("try_attack_target", enemy))
		_assert(hit_ok, "history test attack should connect before second export")
		if not hit_ok:
			break
		hit_count += 1
		await process_frame
	_assert(is_instance_valid(enemy) and bool(enemy.get("is_dead")), "history test should defeat one enemy before second export")
	await process_frame


func _verify_compare_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_acceptance_history_state") as Dictionary
	_assert(int(state.get("export_count", -1)) == 2, "history state should count both exports")
	_assert(FileAccess.file_exists(HISTORY_EXPORT_PATH), "history JSON should exist")
	var records: Array = state.get("history_records", []) as Array
	_assert(records.size() == 2, "history state should keep two records")
	var latest: Dictionary = state.get("latest_record", {}) as Dictionary
	var previous: Dictionary = state.get("previous_record", {}) as Dictionary
	_assert(int(latest.get("sequence", -1)) == 2, "latest history record should be sequence 2")
	_assert(int(previous.get("sequence", -1)) == 1, "previous history record should be sequence 1")
	_assert(int((latest.get("metrics", {}) as Dictionary).get("defeated_count", -1)) == 1, "latest history record should capture defeated count 1")
	_assert(int((previous.get("metrics", {}) as Dictionary).get("defeated_count", -1)) == 0, "previous history record should capture defeated count 0")
	var delta: Dictionary = latest.get("delta_from_previous", {}) as Dictionary
	_assert(int(delta.get("defeated_count", 0)) == 1, "history delta should show one additional defeated enemy")
	_assert(int(delta.get("player_hit_count", 0)) == 0, "history delta should show no new player hits")
	_assert(int(delta.get("player_death_count", 0)) == 0, "history delta should show no new player deaths")

	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("HISTORY 2"), "viewer summary should mention two history records")
	_assert(summary_text.contains("LATEST #2"), "viewer summary should identify the second export")
	_assert(summary_text.contains("PREVIOUS #1"), "viewer summary should identify the first export")
	_assert(summary_text.contains("Δ defeated +1"), "viewer summary should show the defeated delta")
	_assert(summary_text.contains("Package: %s" % PACKAGE_EXPORT_PATH), "viewer summary should still show package path")
	_assert(summary_text.contains("Index: %s" % INDEX_EXPORT_PATH), "viewer summary should still show index path")


func _verify_history_file() -> void:
	var file: FileAccess = FileAccess.open(HISTORY_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "history JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "history JSON should parse as dictionary")
	if not parsed is Dictionary:
		return
	var payload: Dictionary = parsed as Dictionary
	_assert(int(payload.get("schema_version", -1)) == 1, "history JSON should include schema version")
	_assert(String(payload.get("history_type", "")) == "p0_playtest_acceptance_history", "history JSON should include type")
	var records: Array = payload.get("history_records", []) as Array
	_assert(records.size() == 2, "history JSON should keep two records")
	var first_record: Dictionary = records[0] as Dictionary
	var second_record: Dictionary = records[1] as Dictionary
	_assert(int(first_record.get("sequence", -1)) == 1, "history payload should store the first sequence")
	_assert(int(second_record.get("sequence", -1)) == 2, "history payload should store the latest sequence")
	_assert(int((second_record.get("delta_from_previous", {}) as Dictionary).get("defeated_count", 0)) == 1, "history payload should store defeated delta")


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


func _remove_file(path: String) -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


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
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0AcceptanceHistorySmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceHistorySmoke] FAILURES: %s" % str(_failures))
		quit(1)
