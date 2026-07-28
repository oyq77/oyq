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
	print("[P0FormalPlaytestExportButtonSmoke] start")
	_remove_acceptance_files()
	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load")
	if packed == null:
		_finish()
		return

	_manager = packed.instantiate()
	root.add_child(_manager)
	await process_frame
	await process_frame

	_assert(_manager.has_method("set_formal_playtest_mode_enabled"), "manager should expose formal toggle")
	_assert(_manager.has_method("start_formal_playtest_run"), "manager should expose formal start")
	_assert(_manager.has_method("run_p0_acceptance_autorun"), "manager should expose full-route autorun")
	_assert(_manager.has_method("get_formal_playtest_mode_state"), "manager should expose formal state")
	_assert(_manager.has_method("get_playtest_acceptance_package_state"), "manager should expose package state")
	if not _manager.has_method("set_formal_playtest_mode_enabled") \
			or not _manager.has_method("start_formal_playtest_run") \
			or not _manager.has_method("run_p0_acceptance_autorun") \
			or not _manager.has_method("get_formal_playtest_mode_state") \
			or not _manager.has_method("get_playtest_acceptance_package_state"):
		_finish()
		return

	_manager.call("set_formal_playtest_mode_enabled", true)
	await process_frame
	var export_button: Button = _manager.get_node_or_null("FormalPlaytestLayer/FormalPlaytestPanel/FormalExportButton") as Button
	_assert(export_button != null, "formal overlay should include evidence export button")
	if export_button == null:
		_finish()
		return
	_assert(export_button.visible, "formal evidence export button should be visible in formal mode")
	_assert(export_button.disabled, "formal evidence export button should stay disabled before completion")

	_assert(bool(_manager.call("start_formal_playtest_run")), "formal run should start")
	await process_frame
	_assert(export_button.disabled, "formal evidence export button should stay disabled while running")

	var autorun_state: Dictionary = _manager.call("run_p0_acceptance_autorun") as Dictionary
	_assert(String(autorun_state.get("status_text", "")) == "AUTORUN PASS", "full-route autorun should pass inside formal mode")
	await process_frame
	await process_frame

	var complete_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	_assert(String(complete_state.get("status_text", "")) == "FORMAL COMPLETE", "formal mode should complete before clean export")
	_assert(String(complete_state.get("current_room_id", "")) == START_ROOM_ID, "formal mode should finish in start room")
	_assert(not export_button.disabled, "formal evidence export button should enable after completion")
	_assert(export_button.visible, "formal evidence export button should stay visible after completion")

	var before_export_state: Dictionary = _manager.call("get_playtest_acceptance_package_state") as Dictionary
	var before_export_count: int = int(before_export_state.get("export_count", 0))
	export_button.emit_signal("pressed")
	await process_frame

	var after_export_state: Dictionary = _manager.call("get_playtest_acceptance_package_state") as Dictionary
	_assert(int(after_export_state.get("export_count", 0)) == before_export_count + 1, "formal evidence export button should export one new package")
	_assert(String(after_export_state.get("status_text", "")).contains("PACKAGE EXPORTED"), "formal evidence export should report package exported")
	var formal_after_export: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	_assert(String(formal_after_export.get("evidence_status_text", "")).contains("EVIDENCE EXPORTED"), "formal state should report evidence exported")
	_assert(_formal_status_text().contains("EVIDENCE EXPORTED"), "formal overlay should show evidence exported status")
	_verify_package_formal_state()
	_finish()


func _verify_package_formal_state() -> void:
	_assert(FileAccess.file_exists(PACKAGE_EXPORT_PATH), "formal evidence package should be written")
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var formal_state: Dictionary = package.get("formal_playtest", {}) as Dictionary
	_assert(String(formal_state.get("status_text", "")) == "FORMAL COMPLETE", "formal evidence package should keep complete status")
	_assert(bool(formal_state.get("formal_complete", false)), "formal evidence package should mark formal complete")
	_assert(String(formal_state.get("current_room_id", "")) == START_ROOM_ID, "formal evidence package should keep final room")


func _formal_status_text() -> String:
	var label: Label = _manager.get_node_or_null("FormalPlaytestLayer/FormalPlaytestPanel/FormalStatusLabel") as Label
	if label == null:
		return ""
	return label.text


func _read_json_dictionary(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	_assert(file != null, "%s should be readable" % path)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	_assert(parsed is Dictionary, "%s should parse as dictionary" % path)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func _remove_acceptance_files() -> void:
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)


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
	_remove_acceptance_files()
	if _failures.is_empty():
		print("[P0FormalPlaytestExportButtonSmoke] PASS")
		quit(0)
	else:
		print("[P0FormalPlaytestExportButtonSmoke] FAILURES: %s" % str(_failures))
		quit(1)
