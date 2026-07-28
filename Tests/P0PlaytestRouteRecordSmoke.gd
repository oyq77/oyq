extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const ROUTE_EXPORT_PATH: String = "user://p0_playtest_route_record.json"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"
const EXPECTED_STEP_COUNT: int = 5

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0PlaytestRouteRecordSmoke] start")
	_remove_file(ROUTE_EXPORT_PATH)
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

	_assert(manager.has_method("get_playtest_route_export_path"), "manager should expose route export path")
	_assert(manager.has_method("get_playtest_route_state"), "manager should expose route state")
	_assert(manager.has_method("export_playtest_route_record"), "manager should export route record JSON")
	if not manager.has_method("get_playtest_route_export_path") \
			or not manager.has_method("get_playtest_route_state") \
			or not manager.has_method("export_playtest_route_record"):
		_finish()
		return

	_assert(String(manager.call("get_playtest_route_export_path")) == ROUTE_EXPORT_PATH, "route export path should match")
	_verify_initial_route_state(manager)
	_assert(bool(manager.call("export_playtest_route_record")), "initial route export should succeed")
	_verify_initial_route_file()
	await _complete_p0_route(manager)
	_assert(bool(manager.call("export_playtest_route_record")), "completed route export should succeed")
	_verify_completed_route_state(manager)
	_verify_completed_route_file()
	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package export should include route record")
	_verify_acceptance_package_route(manager)
	_finish()


func _verify_initial_route_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_route_state") as Dictionary
	_assert(int(state.get("export_count", -1)) == 0, "route state should start with zero exports")
	_assert(String(state.get("status_text", "")).contains("READY"), "route state should start ready")
	_assert(String(state.get("route_id", "")) == "p0_vertical_slice_route", "route state should expose route id")
	_assert(int(state.get("total_step_count", -1)) == EXPECTED_STEP_COUNT, "route state should expose total step count")
	_assert(int(state.get("complete_step_count", -1)) == 1, "route state should start with only spawn complete")
	_assert(String(state.get("route_status", "")) == "in_progress", "route state should start in progress")
	var steps: Array = state.get("steps", []) as Array
	_assert(steps.size() == EXPECTED_STEP_COUNT, "route state should expose route steps")
	_assert(_step_status(steps, "spawn_player") == "complete", "spawn step should start complete")
	_assert(_step_status(steps, "defeat_first_enemy") == "pending", "first enemy step should start pending")
	_assert(_step_status(steps, "clear_room") == "pending", "clear step should start pending")


func _verify_initial_route_file() -> void:
	_assert(FileAccess.file_exists(ROUTE_EXPORT_PATH), "initial route JSON should exist")
	var payload: Dictionary = _read_route_payload()
	_assert(int(payload.get("schema_version", -1)) == 1, "route JSON should include schema version")
	_assert(String(payload.get("route_type", "")) == "p0_playtest_route_record", "route JSON should include type")
	_assert(String(payload.get("route_status", "")) == "in_progress", "initial route JSON should be in progress")
	_assert(int(payload.get("complete_step_count", -1)) == 1, "initial route JSON should record one complete step")


func _complete_p0_route(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "route test should have current room")
	if room == null:
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "route test should have player")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "route test should expose player stats")
	if stats != null:
		stats.set("attack_power", 999)

	for enemy: Node in _alive_enemies():
		if not is_instance_valid(enemy):
			continue
		if not enemy is Node2D:
			continue
		player.global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		_assert(bool(player.call("try_attack_target", enemy)), "route test should defeat enemy: %s" % enemy.name)
		await process_frame

	if room.has_method("collect_all_pending_drops"):
		room.call("collect_all_pending_drops", player)
	await process_frame


func _verify_completed_route_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_route_state") as Dictionary
	_assert(int(state.get("export_count", -1)) == 2, "route state should count both exports")
	_assert(String(state.get("status_text", "")).contains("ROUTE EXPORTED"), "route state should report exported status")
	_assert(int(state.get("complete_step_count", -1)) == EXPECTED_STEP_COUNT, "route state should complete all steps")
	_assert(String(state.get("route_status", "")) == "complete", "route state should be complete")
	_assert(float(state.get("completion_ratio", 0.0)) >= 1.0, "route state should report full completion ratio")
	var steps: Array = state.get("steps", []) as Array
	_assert(_step_status(steps, "defeat_first_enemy") == "complete", "first enemy step should complete")
	_assert(_step_status(steps, "collect_drop_feedback") == "complete", "drop feedback step should complete")
	_assert(_step_status(steps, "clear_room") == "complete", "clear room step should complete")
	_assert(_step_status(steps, "unlock_exit_gate") == "complete", "exit gate step should complete")
	var summary_text: String = String(state.get("summary_text", ""))
	_assert(summary_text.contains("ROUTE 5/5 complete"), "route summary should show full completion")
	_assert(summary_text.contains("p0_playtest_route_record.json"), "route summary should mention export file")


func _verify_completed_route_file() -> void:
	var payload: Dictionary = _read_route_payload()
	_assert(String(payload.get("route_status", "")) == "complete", "completed route JSON should be complete")
	_assert(int(payload.get("complete_step_count", -1)) == EXPECTED_STEP_COUNT, "completed route JSON should record all steps")
	var metrics: Dictionary = payload.get("metrics", {}) as Dictionary
	_assert(int(metrics.get("defeated_count", -1)) == 5, "completed route JSON should record defeated enemies")
	var steps: Array = payload.get("steps", []) as Array
	_assert(_step_status(steps, "unlock_exit_gate") == "complete", "completed route JSON should include exit step")


func _verify_acceptance_package_route(manager: Node) -> void:
	_assert(FileAccess.file_exists(PACKAGE_EXPORT_PATH), "acceptance package JSON should exist")
	var file: FileAccess = FileAccess.open(PACKAGE_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance package JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "acceptance package JSON should parse as dictionary")
	if not parsed is Dictionary:
		return
	var package: Dictionary = parsed as Dictionary
	var route_record: Dictionary = package.get("playtest_route_record", {}) as Dictionary
	_assert(String(route_record.get("route_id", "")) == "p0_vertical_slice_route", "package should include route id")
	_assert(String(route_record.get("route_status", "")) == "complete", "package should include completed route status")
	_assert(int(route_record.get("complete_step_count", -1)) == EXPECTED_STEP_COUNT, "package should include route completion count")

	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Route 5/5 complete"), "viewer should summarize route completion")
	_assert(summary_text.contains("Route: %s" % ROUTE_EXPORT_PATH), "viewer should show route export path")


func _read_route_payload() -> Dictionary:
	var file: FileAccess = FileAccess.open(ROUTE_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "route JSON should be readable")
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "route JSON should parse as dictionary")
	if not parsed is Dictionary:
		return {}
	return parsed as Dictionary


func _alive_enemies() -> Array[Node]:
	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		if not is_instance_valid(node):
			continue
		if bool(node.get("is_dead")):
			continue
		enemies.append(node)
	return enemies


func _step_status(steps: Array, step_id: String) -> String:
	for value: Variant in steps:
		if not value is Dictionary:
			continue
		var step: Dictionary = value as Dictionary
		if String(step.get("id", "")) == step_id:
			return String(step.get("status", ""))
	return ""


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
	_remove_file(ROUTE_EXPORT_PATH)
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0PlaytestRouteRecordSmoke] PASS")
		quit(0)
	else:
		print("[P0PlaytestRouteRecordSmoke] FAILURES: %s" % str(_failures))
		quit(1)
