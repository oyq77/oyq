extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceAutorunPersistenceSmoke] start")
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

	_assert(manager.has_method("run_p0_acceptance_autorun"), "manager should expose P0 acceptance autorun")
	if not manager.has_method("run_p0_acceptance_autorun"):
		_finish()
		return

	var autorun_state: Dictionary = manager.call("run_p0_acceptance_autorun") as Dictionary
	_assert(String(autorun_state.get("status_text", "")) == "AUTORUN PASS", "autorun should pass before persistence checks")
	_verify_package_autorun()
	_verify_index_autorun()
	_verify_history_autorun()
	_finish()


func _verify_package_autorun() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var autorun: Dictionary = package.get("acceptance_autorun", {}) as Dictionary
	_assert(not autorun.is_empty(), "package should persist acceptance autorun state")
	_assert(String(autorun.get("status_text", "")) == "AUTORUN PASS", "package autorun should persist pass status")
	_assert(bool(autorun.get("gate_ready", false)), "package autorun should persist gate ready")
	_assert(bool(autorun.get("package_exported", false)), "package autorun should persist package exported")
	_assert(int(autorun.get("run_count", -1)) == 1, "package autorun should persist run count")
	_assert((autorun.get("errors", []) as Array).is_empty(), "package autorun should persist empty errors")


func _verify_index_autorun() -> void:
	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	_assert(text.contains("## Acceptance Autorun"), "index should include acceptance autorun section")
	_assert(text.contains("- Status: AUTORUN PASS"), "index should persist autorun pass status")
	_assert(text.contains("- Run count: 1"), "index should persist autorun run count")
	_assert(text.contains("- Gate ready: yes"), "index should persist autorun gate ready")
	_assert(text.contains("- Errors: none"), "index should persist empty autorun errors")


func _verify_history_autorun() -> void:
	var payload: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = payload.get("latest_record", {}) as Dictionary
	var autorun: Dictionary = latest.get("acceptance_autorun", {}) as Dictionary
	_assert(not autorun.is_empty(), "history latest record should persist acceptance autorun state")
	_assert(String(autorun.get("status_text", "")) == "AUTORUN PASS", "history autorun should persist pass status")
	_assert(int(autorun.get("run_count", -1)) == 1, "history autorun should persist run count")
	_assert(bool(autorun.get("gate_ready", false)), "history autorun should persist gate ready")


func _read_json_dictionary(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	_assert(file != null, "%s should be readable" % path)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "%s should parse as dictionary" % path)
	if not parsed is Dictionary:
		return {}
	return parsed as Dictionary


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
		print("[P0AcceptanceAutorunPersistenceSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceAutorunPersistenceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
