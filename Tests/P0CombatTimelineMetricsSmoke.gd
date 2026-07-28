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
const EXPECTED_MIN_TIMELINE_EVENTS: int = 14

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0CombatTimelineMetricsSmoke] start")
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

	_assert(manager.has_method("get_playtest_combat_timeline_state"), "manager should expose combat timeline state")
	_assert(manager.has_method("export_playtest_combat_recap_report"), "manager should export recap metrics")
	if not manager.has_method("get_playtest_combat_timeline_state") \
			or not manager.has_method("export_playtest_combat_recap_report"):
		_finish()
		return

	var initial_timeline: Dictionary = manager.call("get_playtest_combat_timeline_state") as Dictionary
	var initial_metrics: Dictionary = initial_timeline.get("derived_metrics", {}) as Dictionary
	_assert(int(initial_metrics.get("event_count", -1)) == 0, "timeline metrics should start with zero events")
	_assert(not bool(initial_metrics.get("timeline_complete", true)), "timeline metrics should start incomplete")

	await _play_full_combat_sequence(manager)
	var timeline_state: Dictionary = manager.call("get_playtest_combat_timeline_state") as Dictionary
	_verify_live_metrics(timeline_state)

	_assert(bool(manager.call("export_playtest_combat_recap_report")), "recap export should include timeline metrics")
	_verify_recap_json()
	_verify_recap_markdown()
	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package should include timeline metrics")
	_verify_acceptance_package()
	_finish()


func _play_full_combat_sequence(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "metrics timeline test should have current room")
	if room == null:
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "metrics timeline test should have player")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "metrics timeline test should expose player stats")
	if stats != null:
		stats.set("attack_power", 999)

	var first_enemy: Node = _first_alive_enemy()
	_assert(first_enemy != null, "metrics timeline test should find enemy for player hit")
	if first_enemy != null and first_enemy.has_method("try_contact_damage"):
		_assert(bool(first_enemy.call("try_contact_damage", player)), "timeline metrics should start from real player hit")
		await process_frame

	for enemy: Node in _alive_enemies():
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		player.global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		_assert(bool(player.call("try_attack_target", enemy)), "timeline metrics should defeat enemy: %s" % enemy.name)
		await process_frame

	if room.has_method("collect_all_pending_drops"):
		var collected_total: int = int(room.call("collect_all_pending_drops", player))
		_assert(collected_total > 0, "timeline metrics should collect drops")
	await process_frame
	await process_frame


func _verify_live_metrics(timeline_state: Dictionary) -> void:
	var events: Array = timeline_state.get("events", []) as Array
	var metrics: Dictionary = timeline_state.get("derived_metrics", {}) as Dictionary
	_assert(events.size() >= EXPECTED_MIN_TIMELINE_EVENTS, "timeline metrics should have enough source events")
	_assert(int(metrics.get("event_count", -1)) == events.size(), "timeline metrics event count should match events")
	_assert(bool(metrics.get("timeline_complete", false)), "timeline metrics should mark completed combat")
	_assert(String(metrics.get("first_event_type", "")) == "player_hit", "timeline metrics should record first event type")
	_assert(String(metrics.get("last_event_type", "")) == "soul_drops_collected", "timeline metrics should record last event type")
	_assert(int(metrics.get("player_hit_count", -1)) == 1, "timeline metrics should count player hits")
	_assert(int(metrics.get("enemy_defeat_count", -1)) == EXPECTED_ENEMY_COUNT, "timeline metrics should count enemy defeats")
	_assert(int(metrics.get("drop_spawn_count", -1)) == EXPECTED_ENEMY_COUNT, "timeline metrics should count drop spawns")
	_assert(int(metrics.get("first_player_hit_msec", -1)) >= 0, "timeline metrics should expose first player hit time")
	_assert(int(metrics.get("first_enemy_defeat_msec", -1)) >= 0, "timeline metrics should expose first enemy defeat time")
	_assert(int(metrics.get("clear_reward_msec", -1)) >= 0, "timeline metrics should expose clear reward time")
	_assert(int(metrics.get("exit_unlock_msec", -1)) >= 0, "timeline metrics should expose exit unlock time")
	_assert(int(metrics.get("drop_collection_msec", -1)) >= 0, "timeline metrics should expose drop collection time")
	_assert(int(metrics.get("time_to_first_defeat_after_hit_msec", -1)) >= 0, "timeline metrics should expose first defeat after hit delta")
	_assert(int(metrics.get("drop_collection_after_exit_unlock_msec", -1)) >= 0, "timeline metrics should expose drop collection after exit delta")


func _verify_recap_json() -> void:
	_assert(FileAccess.file_exists(RECAP_JSON_PATH), "combat recap JSON should exist")
	var file: FileAccess = FileAccess.open(RECAP_JSON_PATH, FileAccess.READ)
	_assert(file != null, "combat recap JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "combat recap JSON should parse as dictionary")
	if not parsed is Dictionary:
		return
	var payload: Dictionary = parsed as Dictionary
	var metrics: Dictionary = payload.get("timeline_metrics", {}) as Dictionary
	_assert(bool(metrics.get("timeline_complete", false)), "recap JSON should include complete timeline metrics")
	_assert(int(metrics.get("enemy_defeat_count", -1)) == EXPECTED_ENEMY_COUNT, "recap JSON should include defeat count metric")
	_assert(int(metrics.get("drop_spawn_count", -1)) == EXPECTED_ENEMY_COUNT, "recap JSON should include drop spawn metric")


func _verify_recap_markdown() -> void:
	_assert(FileAccess.file_exists(RECAP_MARKDOWN_PATH), "combat recap markdown should exist")
	var file: FileAccess = FileAccess.open(RECAP_MARKDOWN_PATH, FileAccess.READ)
	_assert(file != null, "combat recap markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	_assert(text.contains("## Timeline Metrics"), "combat recap markdown should include timeline metrics section")
	_assert(text.contains("Timeline complete: yes"), "combat recap markdown should show completed timeline")
	_assert(text.contains("First player hit"), "combat recap markdown should show first player hit time")
	_assert(text.contains("First enemy defeat"), "combat recap markdown should show first enemy defeat time")
	_assert(text.contains("Drop collection after exit"), "combat recap markdown should show drop collection delay")


func _verify_acceptance_package() -> void:
	var file: FileAccess = FileAccess.open(PACKAGE_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance package should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "acceptance package should parse as dictionary")
	if not parsed is Dictionary:
		return
	var package: Dictionary = parsed as Dictionary
	var recap: Dictionary = package.get("combat_recap_record", {}) as Dictionary
	var metrics: Dictionary = recap.get("timeline_metrics", {}) as Dictionary
	_assert(bool(metrics.get("timeline_complete", false)), "acceptance package should include completed timeline metrics")
	_assert(int(metrics.get("event_count", 0)) >= EXPECTED_MIN_TIMELINE_EVENTS, "acceptance package should include metric event count")


func _alive_enemies() -> Array[Node]:
	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		if not is_instance_valid(node):
			continue
		if bool(node.get("is_dead")):
			continue
		enemies.append(node)
	return enemies


func _first_alive_enemy() -> Node:
	var enemies: Array[Node] = _alive_enemies()
	if enemies.is_empty():
		return null
	return enemies[0]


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
		print("[P0CombatTimelineMetricsSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatTimelineMetricsSmoke] FAILURES: %s" % str(_failures))
		quit(1)
