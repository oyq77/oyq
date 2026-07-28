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
	print("[P0AcceptanceAutorunFullRouteSmoke] start")
	_remove_acceptance_artifacts()

	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load")
	if packed == null:
		_finish()
		return

	_manager = packed.instantiate()
	root.add_child(_manager)
	await process_frame
	await process_frame

	_assert(_manager.has_method("run_p0_acceptance_autorun"), "manager should expose P0 acceptance autorun")
	_assert(_manager.has_method("get_p0_acceptance_autorun_state"), "manager should expose P0 acceptance autorun state")
	_assert(_manager.has_method("get_p0_acceptance_walkthrough_state"), "manager should expose walkthrough state")
	if not _manager.has_method("run_p0_acceptance_autorun") \
			or not _manager.has_method("get_p0_acceptance_autorun_state") \
			or not _manager.has_method("get_p0_acceptance_walkthrough_state"):
		_finish()
		return

	var autorun_state: Dictionary = _manager.call("run_p0_acceptance_autorun") as Dictionary
	_assert(String(autorun_state.get("status_text", "")) == "AUTORUN PASS", "full route autorun should pass")
	_assert(bool(autorun_state.get("boss_defeated", false)), "full route autorun should defeat Boss_001")
	_assert(bool(autorun_state.get("returned_start_room", false)), "full route autorun should return to the start room")
	_assert(String(autorun_state.get("current_room_id", "")) == START_ROOM_ID, "full route autorun should finish in start room")
	_assert(String(autorun_state.get("walkthrough_status", "")) == "WALKTHROUGH READY", "full route autorun should create ready walkthrough")
	_assert(int(autorun_state.get("walkthrough_complete_step_count", 0)) == 7, "full route autorun should complete all walkthrough steps")
	_assert(int(autorun_state.get("walkthrough_step_count", 0)) == 7, "full route autorun should expose all walkthrough steps")

	var walkthrough_state: Dictionary = _manager.call("get_p0_acceptance_walkthrough_state") as Dictionary
	_assert(String(walkthrough_state.get("status_text", "")) == "WALKTHROUGH READY", "walkthrough state should remain ready after autorun")
	_assert(int(walkthrough_state.get("complete_step_count", 0)) == 7, "walkthrough state should complete seven steps after autorun")

	await _verify_autorun_package_and_viewer()
	_finish()


func _verify_autorun_package_and_viewer() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_autorun: Dictionary = package.get("acceptance_autorun", {}) as Dictionary
	var package_walkthrough: Dictionary = package.get("acceptance_walkthrough", {}) as Dictionary
	_assert(not package_autorun.is_empty(), "package should persist autorun full route state")
	_assert(bool(package_autorun.get("boss_defeated", false)), "package autorun should persist Boss defeat")
	_assert(bool(package_autorun.get("returned_start_room", false)), "package autorun should persist return state")
	_assert(String(package_autorun.get("walkthrough_status", "")) == "WALKTHROUGH READY", "package autorun should persist walkthrough ready status")
	_assert(String(package_walkthrough.get("status_text", "")) == "WALKTHROUGH READY", "package should persist ready walkthrough")

	var index_file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(index_file != null, "acceptance index markdown should be readable")
	if index_file != null:
		var index_text: String = index_file.get_as_text()
		_assert(index_text.contains("## Acceptance Autorun"), "index should include acceptance autorun section")
		_assert(index_text.contains("- Boss defeated: yes"), "index should persist autorun Boss defeat")
		_assert(index_text.contains("- Returned start room: yes"), "index should persist autorun return")
		_assert(index_text.contains("- Walkthrough: WALKTHROUGH READY 7/7"), "index should summarize autorun walkthrough")

	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var history_autorun: Dictionary = latest.get("acceptance_autorun", {}) as Dictionary
	_assert(bool(history_autorun.get("boss_defeated", false)), "history should persist autorun Boss defeat")
	_assert(String(history_autorun.get("walkthrough_status", "")) == "WALKTHROUGH READY", "history should persist autorun walkthrough status")

	_manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var viewer_state: Dictionary = _manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Walkthrough: WALKTHROUGH READY | 7/7"), "viewer should summarize full route walkthrough")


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


func _remove_acceptance_artifacts() -> void:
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
	_remove_acceptance_artifacts()
	if _failures.is_empty():
		print("[P0AcceptanceAutorunFullRouteSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceAutorunFullRouteSmoke] FAILURES: %s" % str(_failures))
		quit(1)
