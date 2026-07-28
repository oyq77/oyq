extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0PlaytestMetricsSmoke] start")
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

	_assert(manager.has_method("get_playtest_metrics_state"), "manager should expose playtest metrics state")
	_assert(manager.has_method("export_playtest_report"), "manager should export playtest report JSON")
	_assert(manager.has_method("get_playtest_report_export_path"), "manager should expose playtest report path")
	if not manager.has_method("get_playtest_metrics_state") \
			or not manager.has_method("export_playtest_report") \
			or not manager.has_method("get_playtest_report_export_path"):
		_finish()
		return

	_verify_metrics_nodes(manager)
	_verify_initial_metrics(manager)
	await _verify_combat_metrics_and_export(manager)
	_finish()


func _verify_metrics_nodes(manager: Node) -> void:
	var export_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/ExportReportButton") as Button
	_assert(export_button != null, "playtest toolbar should include export report button")


func _verify_initial_metrics(manager: Node) -> void:
	var metrics: Dictionary = manager.call("get_playtest_metrics_state") as Dictionary
	_assert(String(metrics.get("current_room_id", "")) == START_ROOM_ID, "metrics should start in P0 room")
	_assert(int(metrics.get("enemy_count", -1)) == 5, "metrics should report all five enemies at start")
	_assert(int(metrics.get("defeated_count", -1)) == 0, "metrics should start with no defeated enemies")
	_assert(int(metrics.get("pending_drop_count", -1)) == 0, "metrics should start with no pending drops")
	_assert(not bool(metrics.get("clear_reward_claimed", true)), "metrics should start before clear reward")
	_assert(not bool(metrics.get("exit_unlocked", true)), "metrics should start with exit locked")
	_assert(int(metrics.get("respawn_count", -1)) == 0, "metrics should start with no respawns")
	_assert(int(metrics.get("player_hit_count", -1)) == 0, "metrics should start with no player hits")
	_assert(int(metrics.get("player_death_count", -1)) == 0, "metrics should start with no player deaths")
	_assert(int(metrics.get("player_hp", 0)) > 0, "metrics should expose current player HP")
	_assert(int(metrics.get("player_soul", -1)) == 0, "metrics should expose player soul")
	_assert(int(metrics.get("report_export_count", -1)) == 0, "metrics should start with no report exports")


func _verify_combat_metrics_and_export(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "metrics test should have current room")
	if room == null:
		return
	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "metrics test should have player")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "metrics test should expose player stats")
	if stats != null:
		stats.set("attack_power", 999)

	var enemy: Node2D = _first_alive_enemy()
	_assert(enemy != null, "metrics test should find first P0 enemy")
	if enemy == null:
		return
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "metrics test should defeat one enemy")
	await process_frame

	var after_kill_metrics: Dictionary = manager.call("get_playtest_metrics_state") as Dictionary
	_assert(int(after_kill_metrics.get("defeated_count", -1)) == 1, "metrics should report defeated enemy count")
	_assert(int(after_kill_metrics.get("pending_drop_count", -1)) == 1, "metrics should report pending soul drop")

	var death_position: Vector2 = Vector2(688.0, 396.0)
	_assert(bool(player.call("receive_hit", 999, death_position + Vector2(64.0, 0.0), 0.0)), "metrics test should apply a fatal player hit")
	await process_frame
	await process_frame
	await process_frame

	var after_death_metrics: Dictionary = manager.call("get_playtest_metrics_state") as Dictionary
	_assert(int(after_death_metrics.get("respawn_count", -1)) == 1, "metrics should report room respawn count")
	_assert(int(after_death_metrics.get("player_hit_count", -1)) == 1, "metrics should count player hit events")
	_assert(int(after_death_metrics.get("player_death_count", -1)) == 1, "metrics should count player death events")
	_assert(int(after_death_metrics.get("player_hp", 0)) > 0, "metrics should show respawned player HP")

	var report_path: String = String(manager.call("get_playtest_report_export_path"))
	_remove_file(report_path)
	_assert(bool(manager.call("export_playtest_report")), "playtest report export should succeed")
	_assert(FileAccess.file_exists(report_path), "playtest report JSON should be written")
	var exported_metrics_state: Dictionary = manager.call("get_playtest_metrics_state") as Dictionary
	_assert(int(exported_metrics_state.get("report_export_count", 0)) == 1, "metrics should count report exports")
	_assert(String(exported_metrics_state.get("status_text", "")).contains("REPORT EXPORTED"), "metrics should report export status")
	_verify_report_file(report_path)
	_remove_file(report_path)


func _verify_report_file(report_path: String) -> void:
	var file: FileAccess = FileAccess.open(report_path, FileAccess.READ)
	_assert(file != null, "playtest report JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "playtest report JSON should parse as dictionary")
	if not parsed is Dictionary:
		return
	var report: Dictionary = parsed as Dictionary
	_assert(int(report.get("schema_version", 0)) == 1, "playtest report should include schema version")
	_assert(report.has("exported_at_msec"), "playtest report should include export timestamp")
	var metrics: Dictionary = report.get("metrics", {}) as Dictionary
	_assert(String(metrics.get("current_room_id", "")) == START_ROOM_ID, "playtest report should include current room")
	_assert(int(metrics.get("defeated_count", -1)) == 1, "playtest report should include defeated count")
	_assert(int(metrics.get("player_hit_count", -1)) == 1, "playtest report should include player hit count")
	_assert(int(metrics.get("player_death_count", -1)) == 1, "playtest report should include player death count")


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
	if _failures.is_empty():
		print("[P0PlaytestMetricsSmoke] PASS")
		quit(0)
	else:
		print("[P0PlaytestMetricsSmoke] FAILURES: %s" % str(_failures))
		quit(1)
