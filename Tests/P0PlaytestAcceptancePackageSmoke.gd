extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0PlaytestAcceptancePackageSmoke] start")
	_remove_file(PACKAGE_EXPORT_PATH)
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

	_assert(manager.has_method("get_playtest_acceptance_package_export_path"), "manager should expose acceptance package export path")
	_assert(manager.has_method("get_playtest_acceptance_package_state"), "manager should expose acceptance package state")
	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package JSON")
	if not manager.has_method("get_playtest_acceptance_package_export_path") \
			or not manager.has_method("get_playtest_acceptance_package_state") \
			or not manager.has_method("export_playtest_acceptance_package"):
		_finish()
		return

	_verify_package_ui(manager)
	await _seed_package_state(manager)
	_verify_state_preview(manager)
	_verify_export_file(manager)
	_finish()


func _verify_package_ui(manager: Node) -> void:
	var package_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/AcceptancePackageButton") as Button
	_assert(package_button != null, "playtest toolbar should include acceptance package button")


func _seed_package_state(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "package test should have current room")
	if room == null:
		return
	if room.has_method("apply_runtime_combat_tuning"):
		room.call("apply_runtime_combat_tuning", {
			"attack_damage": 37,
			"enemy_hp": 45,
			"hit_stop_duration": 0.09,
			"invulnerability_duration": 0.75,
			"knockback_force": 285.0,
		})

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "package test should have player")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	if stats != null:
		stats.set("attack_power", 999)
	var enemy: Node2D = _first_alive_enemy()
	_assert(enemy != null, "package test should find enemy before export")
	if enemy == null:
		return
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "package test should defeat one enemy before export")
	await process_frame


func _verify_state_preview(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_acceptance_package_state") as Dictionary
	_assert(String(state.get("export_path", "")) == PACKAGE_EXPORT_PATH, "acceptance package state should expose export path")
	_assert(int(state.get("export_count", -1)) == 0, "acceptance package state should start with zero exports")
	_assert(String(state.get("status_text", "")).contains("READY"), "acceptance package state should start ready")
	var screenshot_records: Array = state.get("screenshot_placeholders", []) as Array
	_assert(screenshot_records.size() == 2, "acceptance package state should include two screenshot placeholder records")
	_assert(_has_screenshot_placeholder(screenshot_records, "1280x720"), "acceptance package state should include 720p screenshot placeholder")
	_assert(_has_screenshot_placeholder(screenshot_records, "1920x1080"), "acceptance package state should include 1080p screenshot placeholder")


func _verify_export_file(manager: Node) -> void:
	var package_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/AcceptancePackageButton") as Button
	if package_button != null:
		package_button.emit_signal("pressed")
	else:
		manager.call("export_playtest_acceptance_package")

	_assert(FileAccess.file_exists(PACKAGE_EXPORT_PATH), "acceptance package JSON should be written")
	var state_after_export: Dictionary = manager.call("get_playtest_acceptance_package_state") as Dictionary
	_assert(int(state_after_export.get("export_count", 0)) == 1, "acceptance package export should increment export count")
	_assert(String(state_after_export.get("status_text", "")).contains("PACKAGE EXPORTED"), "acceptance package state should report export status")

	var file: FileAccess = FileAccess.open(PACKAGE_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance package JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "acceptance package JSON should parse as dictionary")
	if not parsed is Dictionary:
		return

	var package: Dictionary = parsed as Dictionary
	var metrics: Dictionary = package.get("metrics", {}) as Dictionary
	var tuning: Dictionary = package.get("combat_tuning", {}) as Dictionary
	var layout_checks: Dictionary = package.get("runtime_ui_layout_checks", {}) as Dictionary
	var layout_720: Dictionary = layout_checks.get("1280x720", {}) as Dictionary
	var layout_1080: Dictionary = layout_checks.get("1920x1080", {}) as Dictionary
	var references: Dictionary = package.get("referenced_reports", {}) as Dictionary
	var screenshot_records: Array = package.get("screenshot_placeholders", []) as Array
	var screenshot_evidence: Array = package.get("screenshot_evidence", []) as Array

	_assert(int(package.get("schema_version", -1)) == 1, "acceptance package should include schema version")
	_assert(String(package.get("package_type", "")) == "p0_playtest_acceptance", "acceptance package should include package type")
	_assert(package.has("exported_at_msec"), "acceptance package should include export timestamp")
	_assert(String(package.get("current_room_id", "")) == START_ROOM_ID, "acceptance package should include current room")
	_assert(int(metrics.get("defeated_count", -1)) == 1, "acceptance package should include latest defeated count")
	_assert(int(tuning.get("attack_damage", -1)) == 37, "acceptance package should include current attack damage tuning")
	_assert(int(tuning.get("enemy_hp", -1)) == 45, "acceptance package should include current enemy HP tuning")
	_assert(bool(layout_720.get("is_valid", false)), "acceptance package should include valid 720p layout check")
	_assert(bool(layout_1080.get("is_valid", false)), "acceptance package should include valid 1080p layout check")
	_assert(_has_screenshot_record(screenshot_records, "1280x720", "captured"), "acceptance package should upgrade 720p screenshot placeholder to captured evidence")
	_assert(_has_screenshot_record(screenshot_records, "1920x1080", "captured"), "acceptance package should upgrade 1080p screenshot placeholder to captured evidence")
	_verify_screenshot_file_record(screenshot_records, "1280x720", SCREENSHOT_720_PATH, Vector2i(1280, 720))
	_verify_screenshot_file_record(screenshot_records, "1920x1080", SCREENSHOT_1080_PATH, Vector2i(1920, 1080))
	_assert(screenshot_evidence.size() == 2, "acceptance package should include two concrete screenshot evidence records")
	_verify_screenshot_file_record(screenshot_evidence, "1280x720", SCREENSHOT_720_PATH, Vector2i(1280, 720))
	_verify_screenshot_file_record(screenshot_evidence, "1920x1080", SCREENSHOT_1080_PATH, Vector2i(1920, 1080))
	_assert(String(references.get("playtest_report_path", "")) == "user://p0_playtest_report.json", "acceptance package should reference playtest report")
	_assert(String(references.get("combat_tuning_report_path", "")) == "user://p0_combat_tuning_report.json", "acceptance package should reference tuning report")


func _has_screenshot_placeholder(records: Array, viewport_label: String) -> bool:
	return _has_screenshot_record(records, viewport_label, "pending_manual_capture")


func _has_screenshot_record(records: Array, viewport_label: String, capture_status: String) -> bool:
	for record_value: Variant in records:
		if not record_value is Dictionary:
			continue
		var record: Dictionary = record_value as Dictionary
		if String(record.get("viewport_label", "")) == viewport_label and String(record.get("capture_status", "")) == capture_status:
			return true
	return false


func _verify_screenshot_file_record(records: Array, viewport_label: String, expected_path: String, expected_size: Vector2i) -> void:
	var record: Dictionary = _find_screenshot_record(records, viewport_label)
	_assert(not record.is_empty(), "screenshot file record should exist for %s" % viewport_label)
	if record.is_empty():
		return
	_assert(String(record.get("capture_status", "")) == "captured", "screenshot record should be captured for %s" % viewport_label)
	_assert(String(record.get("path", "")) == expected_path, "screenshot record path should match for %s" % viewport_label)
	_assert(bool(record.get("file_exists", false)), "screenshot record should mark file exists for %s" % viewport_label)
	_assert(int(record.get("size_bytes", 0)) > 0, "screenshot record should include file size for %s" % viewport_label)
	_assert(FileAccess.file_exists(expected_path), "screenshot PNG should exist for %s" % viewport_label)
	var image: Image = Image.new()
	var load_error: Error = image.load(ProjectSettings.globalize_path(expected_path))
	_assert(load_error == OK, "screenshot PNG should load for %s" % viewport_label)
	if load_error != OK:
		return
	_assert(image.get_width() == expected_size.x, "screenshot PNG width should match for %s" % viewport_label)
	_assert(image.get_height() == expected_size.y, "screenshot PNG height should match for %s" % viewport_label)


func _find_screenshot_record(records: Array, viewport_label: String) -> Dictionary:
	for record_value: Variant in records:
		if not record_value is Dictionary:
			continue
		var record: Dictionary = record_value as Dictionary
		if String(record.get("viewport_label", "")) == viewport_label:
			return record
	return {}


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
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0PlaytestAcceptancePackageSmoke] PASS")
		quit(0)
	else:
		print("[P0PlaytestAcceptancePackageSmoke] FAILURES: %s" % str(_failures))
		quit(1)
