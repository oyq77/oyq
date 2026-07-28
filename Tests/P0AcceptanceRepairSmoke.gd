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
	print("[P0AcceptanceRepairSmoke] start")
	_remove_acceptance_artifacts()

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

	_assert(manager.has_method("repair_playtest_acceptance_evidence"), "manager should expose acceptance repair API")
	_assert(manager.has_method("get_playtest_acceptance_repair_state"), "manager should expose acceptance repair state")
	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	_assert(manager.has_method("run_playtest_acceptance_evidence_check"), "manager should run acceptance evidence check")
	_assert(manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose acceptance viewer toggle")
	if not manager.has_method("repair_playtest_acceptance_evidence") \
			or not manager.has_method("get_playtest_acceptance_repair_state") \
			or not manager.has_method("export_playtest_acceptance_package") \
			or not manager.has_method("run_playtest_acceptance_evidence_check") \
			or not manager.has_method("set_playtest_acceptance_viewer_open"):
		_finish()
		return

	_assert(bool(manager.call("export_playtest_acceptance_package")), "baseline package export should succeed")
	_remove_file(SCREENSHOT_720_PATH)
	manager.call("run_playtest_acceptance_evidence_check")
	await process_frame

	var failed_diagnosis: Dictionary = manager.call("get_playtest_acceptance_failure_diagnosis_state") as Dictionary
	_assert(String(failed_diagnosis.get("status_text", "")) == "DIAGNOSIS ACTION REQUIRED", "diagnosis should require action before repair")

	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var viewer_before: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	_assert(bool(viewer_before.get("repair_button_visible", false)), "viewer should expose repair button")
	_assert(not bool(viewer_before.get("repair_button_disabled", true)), "repair button should enable when diagnosis fails")

	var repair_state: Dictionary = manager.call("repair_playtest_acceptance_evidence") as Dictionary
	await process_frame
	_assert(String(repair_state.get("status_text", "")) == "REPAIR PASS", "repair should pass after re-export")
	_assert(bool(repair_state.get("package_exported", false)), "repair should re-export acceptance package")
	_assert(String((repair_state.get("failure_diagnosis", {}) as Dictionary).get("status_text", "")) == "DIAGNOSIS PASS", "repair state should include passing diagnosis")
	_assert(FileAccess.file_exists(SCREENSHOT_720_PATH), "repair should regenerate 720p screenshot")

	var diagnosis_after: Dictionary = manager.call("get_playtest_acceptance_failure_diagnosis_state") as Dictionary
	_assert(String(diagnosis_after.get("status_text", "")) == "DIAGNOSIS PASS", "diagnosis should pass after repair")
	_assert(not bool(diagnosis_after.get("has_failures", true)), "diagnosis should have no failures after repair")

	var viewer_after: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_after.get("summary_text", ""))
	_assert(summary_text.contains("Repair: REPAIR PASS"), "viewer should summarize repair pass")
	_assert(summary_text.contains("Diagnosis: DIAGNOSIS PASS"), "viewer should summarize passing diagnosis after repair")
	_assert(bool(viewer_after.get("repair_button_visible", false)), "repair button should remain visible")
	_assert(bool(viewer_after.get("repair_button_disabled", false)), "repair button should disable when diagnosis passes")

	_verify_repair_persistence()
	_finish()


func _verify_repair_persistence() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var repair_state: Dictionary = package.get("acceptance_repair", {}) as Dictionary
	_assert(not repair_state.is_empty(), "package should persist acceptance repair")
	_assert(String(repair_state.get("status_text", "")) == "REPAIR PASS", "package should persist repair pass")
	_assert(String((repair_state.get("failure_diagnosis", {}) as Dictionary).get("status_text", "")) == "DIAGNOSIS PASS", "package repair should persist passing diagnosis")

	var index_file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(index_file != null, "acceptance index markdown should be readable")
	if index_file != null:
		var index_text: String = index_file.get_as_text()
		_assert(index_text.contains("## Repair"), "index should include repair section")
		_assert(index_text.contains("- Status: REPAIR PASS"), "index should persist repair pass")

	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var history_repair: Dictionary = latest.get("acceptance_repair", {}) as Dictionary
	_assert(not history_repair.is_empty(), "history should persist acceptance repair")
	_assert(String(history_repair.get("status_text", "")) == "REPAIR PASS", "history should persist repair pass")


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
		print("[P0AcceptanceRepairSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceRepairSmoke] FAILURES: %s" % str(_failures))
		quit(1)
