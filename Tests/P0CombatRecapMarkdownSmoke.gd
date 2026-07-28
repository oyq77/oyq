extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const RECAP_JSON_PATH: String = "user://p0_playtest_combat_recap.json"
const RECAP_MARKDOWN_PATH: String = "user://p0_playtest_combat_recap.md"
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
	print("[P0CombatRecapMarkdownSmoke] start")
	_remove_file(RECAP_JSON_PATH)
	_remove_file(RECAP_MARKDOWN_PATH)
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

	_assert(manager.has_method("get_playtest_combat_recap_markdown_export_path"), "manager should expose combat recap markdown export path")
	_assert(manager.has_method("get_playtest_combat_recap_state"), "manager should expose combat recap state")
	_assert(manager.has_method("export_playtest_combat_recap_report"), "manager should export combat recap report")
	if not manager.has_method("get_playtest_combat_recap_markdown_export_path") \
			or not manager.has_method("get_playtest_combat_recap_state") \
			or not manager.has_method("export_playtest_combat_recap_report"):
		_finish()
		return

	_assert(String(manager.call("get_playtest_combat_recap_markdown_export_path")) == RECAP_MARKDOWN_PATH, "combat recap markdown export path should match")
	var initial_state: Dictionary = manager.call("get_playtest_combat_recap_state") as Dictionary
	_assert(String(initial_state.get("markdown_export_path", "")) == RECAP_MARKDOWN_PATH, "combat recap state should expose markdown path")

	await _clear_room(manager)
	_assert(bool(manager.call("export_playtest_combat_recap_report")), "combat recap export should write JSON and markdown")
	_verify_markdown_file()
	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package should export after recap markdown")
	_verify_package_and_index()
	_finish()


func _clear_room(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "markdown recap should have current room")
	if room == null:
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "markdown recap should have player")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "markdown recap should expose player stats")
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
		_assert(bool(player.call("try_attack_target", enemy)), "markdown recap should defeat enemy: %s" % enemy.name)
		await process_frame

	if room.has_method("collect_all_pending_drops"):
		room.call("collect_all_pending_drops", player)
	await process_frame
	await process_frame


func _verify_markdown_file() -> void:
	_assert(FileAccess.file_exists(RECAP_JSON_PATH), "combat recap JSON should exist")
	_assert(FileAccess.file_exists(RECAP_MARKDOWN_PATH), "combat recap markdown should exist")
	var file: FileAccess = FileAccess.open(RECAP_MARKDOWN_PATH, FileAccess.READ)
	_assert(file != null, "combat recap markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	_assert(text.contains("# P0 Combat Recap"), "markdown recap should include title")
	_assert(text.contains("Report JSON: %s" % RECAP_JSON_PATH), "markdown recap should reference JSON report")
	_assert(text.contains("Outcome: CLEAR"), "markdown recap should include clear outcome")
	_assert(text.contains("Defeated enemies: %d" % EXPECTED_ENEMY_COUNT), "markdown recap should include defeated count")
	_assert(text.contains("Drops spawned: %d" % EXPECTED_ENEMY_COUNT), "markdown recap should include drop count")
	_assert(text.contains("EXIT unlocked: yes"), "markdown recap should include exit unlocked")


func _verify_package_and_index() -> void:
	var package_file: FileAccess = FileAccess.open(PACKAGE_EXPORT_PATH, FileAccess.READ)
	_assert(package_file != null, "acceptance package should be readable")
	if package_file == null:
		return
	var parsed: Variant = JSON.parse_string(package_file.get_as_text())
	_assert(parsed is Dictionary, "acceptance package should parse as dictionary")
	if not parsed is Dictionary:
		return
	var package: Dictionary = parsed as Dictionary
	var references: Dictionary = package.get("referenced_reports", {}) as Dictionary
	_assert(String(references.get("combat_recap_report_path", "")) == RECAP_JSON_PATH, "package should reference recap JSON")
	_assert(String(references.get("combat_recap_markdown_path", "")) == RECAP_MARKDOWN_PATH, "package should reference recap markdown")
	_assert(bool(references.get("combat_recap_markdown_exported", false)), "package should mark recap markdown exported")

	var index_file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(index_file != null, "acceptance index should be readable")
	if index_file == null:
		return
	var index_text: String = index_file.get_as_text()
	_assert(index_text.contains("Combat Recap"), "index should include combat recap section")
	_assert(index_text.contains(RECAP_JSON_PATH), "index should reference recap JSON")
	_assert(index_text.contains(RECAP_MARKDOWN_PATH), "index should reference recap markdown")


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
	_remove_file(RECAP_JSON_PATH)
	_remove_file(RECAP_MARKDOWN_PATH)
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(ROUTE_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0CombatRecapMarkdownSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatRecapMarkdownSmoke] FAILURES: %s" % str(_failures))
		quit(1)
