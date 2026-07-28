extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const RECAP_EXPORT_PATH: String = "user://p0_playtest_combat_recap.json"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const ROUTE_EXPORT_PATH: String = "user://p0_playtest_route_record.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"
const EXPECTED_ENEMY_COUNT: int = 5

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0CombatRecapSmoke] start")
	_remove_file(RECAP_EXPORT_PATH)
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(ROUTE_EXPORT_PATH)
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

	_assert(manager.has_method("get_playtest_combat_recap_export_path"), "manager should expose combat recap export path")
	_assert(manager.has_method("get_playtest_combat_recap_state"), "manager should expose combat recap state")
	_assert(manager.has_method("export_playtest_combat_recap_report"), "manager should export combat recap report")
	if not manager.has_method("get_playtest_combat_recap_export_path") \
			or not manager.has_method("get_playtest_combat_recap_state") \
			or not manager.has_method("export_playtest_combat_recap_report"):
		_finish()
		return

	_assert(String(manager.call("get_playtest_combat_recap_export_path")) == RECAP_EXPORT_PATH, "combat recap export path should match")
	_verify_initial_state(manager)
	await _clear_room(manager)
	_assert(bool(manager.call("export_playtest_combat_recap_report")), "combat recap export should succeed")
	_verify_exported_state(manager)
	_verify_export_file()
	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed after combat recap")
	_verify_package_and_viewer(manager)
	_finish()


func _verify_initial_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_combat_recap_state") as Dictionary
	_assert(int(state.get("export_count", -1)) == 0, "combat recap should start with zero exports")
	_assert(String(state.get("status_text", "")).contains("READY"), "combat recap should start ready")
	_assert(String(state.get("combat_outcome", "")) == "in_progress", "combat recap should start in progress")
	_assert(int(state.get("defeated_count", -1)) == 0, "combat recap should start with zero defeated enemies")
	_assert(int(state.get("pending_drop_count", -1)) == 0, "combat recap should start with zero pending drops")
	_assert(String(state.get("summary_text", "")).contains("RECAP"), "combat recap summary should mention recap")


func _clear_room(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "combat recap should have current room")
	if room == null:
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "combat recap should have player")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "combat recap should expose player stats")
	if stats != null:
		stats.set("attack_power", 999)

	for enemy: Node in _alive_enemies():
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		player.global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		_assert(bool(player.call("try_attack_target", enemy)), "combat recap should defeat enemy: %s" % enemy.name)
		await process_frame

	if room.has_method("collect_all_pending_drops"):
		room.call("collect_all_pending_drops", player)
	await process_frame
	await process_frame


func _verify_exported_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_combat_recap_state") as Dictionary
	_assert(int(state.get("export_count", -1)) == 1, "combat recap should count one export")
	_assert(String(state.get("status_text", "")).contains("RECAP EXPORTED"), "combat recap should report exported status")
	_assert(String(state.get("combat_outcome", "")) == "clear", "combat recap should report clear outcome")
	_assert(int(state.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "combat recap should record defeated enemies")
	_assert(int(state.get("player_hit_count", -1)) >= 0, "combat recap should record player hits")
	_assert(int(state.get("pending_drop_count", -1)) == 0, "combat recap should clear pending drops after collection")
	_assert(bool(state.get("clear_reward_claimed", false)), "combat recap should note clear reward")
	_assert(bool(state.get("exit_unlocked", false)), "combat recap should note exit unlocked")
	_assert(String(state.get("summary_text", "")).contains("CLEAR"), "combat recap summary should mention clear outcome")
	_assert(String(state.get("summary_text", "")).contains("EXIT"), "combat recap summary should mention exit state")


func _verify_export_file() -> void:
	_assert(FileAccess.file_exists(RECAP_EXPORT_PATH), "combat recap JSON should exist")
	var file: FileAccess = FileAccess.open(RECAP_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "combat recap JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "combat recap JSON should parse as dictionary")
	if not parsed is Dictionary:
		return
	var payload: Dictionary = parsed as Dictionary
	_assert(int(payload.get("schema_version", -1)) == 1, "combat recap JSON should include schema version")
	_assert(String(payload.get("report_type", "")) == "p0_playtest_combat_recap", "combat recap JSON should include report type")
	_assert(String(payload.get("combat_outcome", "")) == "clear", "combat recap JSON should include clear outcome")
	_assert(int(payload.get("defeated_count", -1)) == EXPECTED_ENEMY_COUNT, "combat recap JSON should include defeated count")
	_assert(String(payload.get("summary_text", "")).contains("CLEAR"), "combat recap JSON should include readable summary")
	_assert((payload.get("sections", []) as Array).size() >= 4, "combat recap JSON should include multiple sections")


func _verify_package_and_viewer(manager: Node) -> void:
	var file: FileAccess = FileAccess.open(PACKAGE_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance package JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "acceptance package JSON should parse as dictionary")
	if not parsed is Dictionary:
		return
	var package: Dictionary = parsed as Dictionary
	var references: Dictionary = package.get("referenced_reports", {}) as Dictionary
	_assert(String(references.get("combat_recap_report_path", "")) == RECAP_EXPORT_PATH, "package should reference combat recap report path")
	_assert(bool(references.get("combat_recap_report_exported", false)), "package should note combat recap export")

	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("RECAP"), "viewer should mention combat recap")
	_assert(summary_text.contains("clear"), "viewer should mention clear outcome")
	_assert(summary_text.contains(RECAP_EXPORT_PATH), "viewer should show combat recap export path")


func _alive_enemies() -> Array[Node]:
	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		if not is_instance_valid(node):
			continue
		if bool(node.get("is_dead")):
			continue
		enemies.append(node)
	return enemies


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
	_remove_file(RECAP_EXPORT_PATH)
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(ROUTE_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0CombatRecapSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatRecapSmoke] FAILURES: %s" % str(_failures))
		quit(1)
