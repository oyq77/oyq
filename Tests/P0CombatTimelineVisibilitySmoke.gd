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
	print("[P0CombatTimelineVisibilitySmoke] start")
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
	_assert(manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose acceptance viewer state")
	if not manager.has_method("get_playtest_combat_timeline_state") \
			or not manager.has_method("get_playtest_acceptance_viewer_state"):
		_finish()
		return

	await _play_full_combat_sequence(manager)
	_verify_room_timeline_visibility(manager)
	_assert(bool(manager.call("export_playtest_combat_recap_report")), "timeline visibility recap export should succeed")
	_assert(bool(manager.call("export_playtest_acceptance_package")), "timeline visibility package export should succeed")
	_verify_viewer_visibility(manager)
	_finish()


func _play_full_combat_sequence(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "timeline visibility test should have current room")
	if room == null:
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "timeline visibility test should have player")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "timeline visibility test should expose player stats")
	if stats != null:
		stats.set("attack_power", 999)

	var first_enemy: Node = _first_alive_enemy()
	_assert(first_enemy != null, "timeline visibility test should find an enemy for player hit")
	if first_enemy != null and first_enemy.has_method("try_contact_damage"):
		_assert(bool(first_enemy.call("try_contact_damage", player)), "timeline visibility should start from a real player hit")
		await process_frame

	for enemy: Node in _alive_enemies():
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		player.global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		_assert(bool(player.call("try_attack_target", enemy)), "timeline visibility should defeat enemy: %s" % enemy.name)
		await process_frame

	if room.has_method("collect_all_pending_drops"):
		room.call("collect_all_pending_drops", player)
	await process_frame
	await process_frame


func _verify_room_timeline_visibility(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "timeline visibility should still have room")
	if room == null:
		return

	var timeline_state: Dictionary = room.call("get_combat_timeline_state") as Dictionary
	var metrics: Dictionary = timeline_state.get("derived_metrics", {}) as Dictionary
	_assert(bool(metrics.get("timeline_complete", false)), "room timeline state should be complete after combat")
	_assert(int(metrics.get("enemy_defeat_count", -1)) == EXPECTED_ENEMY_COUNT, "room timeline state should count enemy defeats")

	var timeline_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/TimelineMetricsLabel") as Label
	_assert(timeline_label != null, "test room should include timeline metrics label")
	if timeline_label == null:
		return

	var timeline_text: String = timeline_label.text
	_assert(timeline_text.contains("TIMELINE COMPLETE YES"), "timeline label should show completed combat")
	_assert(timeline_text.contains("FIRST HIT"), "timeline label should show first hit timing")
	_assert(timeline_text.contains("FIRST KILL"), "timeline label should show first kill timing")
	_assert(timeline_text.contains("CLEAR"), "timeline label should show clear timing")
	_assert(timeline_text.contains("EXIT"), "timeline label should show exit timing")
	_assert(timeline_text.contains("PICKUP"), "timeline label should show pickup timing")


func _verify_viewer_visibility(manager: Node) -> void:
	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Timeline"), "viewer summary should mention timeline")
	_assert(summary_text.contains("FIRST HIT"), "viewer summary should show first hit timing")
	_assert(summary_text.contains("FIRST KILL"), "viewer summary should show first kill timing")
	_assert(summary_text.contains("PICKUP"), "viewer summary should show pickup timing")
	_assert(summary_text.contains("EXIT"), "viewer summary should show exit timing")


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
		print("[P0CombatTimelineVisibilitySmoke] PASS")
		quit(0)
	else:
		print("[P0CombatTimelineVisibilitySmoke] FAILURES: %s" % str(_failures))
		quit(1)
