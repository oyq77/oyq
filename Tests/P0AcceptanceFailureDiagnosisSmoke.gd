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
	print("[P0AcceptanceFailureDiagnosisSmoke] start")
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

	_assert(manager.has_method("get_playtest_acceptance_failure_diagnosis_state"), "manager should expose acceptance failure diagnosis state")
	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	_assert(manager.has_method("run_playtest_acceptance_evidence_check"), "manager should run acceptance evidence check")
	_assert(manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose acceptance viewer toggle")
	if not manager.has_method("get_playtest_acceptance_failure_diagnosis_state") \
			or not manager.has_method("export_playtest_acceptance_package") \
			or not manager.has_method("run_playtest_acceptance_evidence_check") \
			or not manager.has_method("set_playtest_acceptance_viewer_open"):
		_finish()
		return

	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed before failure diagnosis")
	_verify_pass_diagnosis(manager)
	_remove_file(SCREENSHOT_720_PATH)
	_assert(not FileAccess.file_exists(SCREENSHOT_720_PATH), "720p screenshot should be missing for diagnosis test")
	manager.call("run_playtest_acceptance_evidence_check")
	await process_frame
	await _verify_failure_diagnosis(manager)
	_verify_failure_diagnosis_persistence()
	_finish()


func _verify_pass_diagnosis(manager: Node) -> void:
	var diagnosis: Dictionary = manager.call("get_playtest_acceptance_failure_diagnosis_state") as Dictionary
	_assert(String(diagnosis.get("status_text", "")) == "DIAGNOSIS PASS", "diagnosis should pass immediately after export")
	_assert(not bool(diagnosis.get("has_failures", true)), "pass diagnosis should have no failures")
	_assert(int(diagnosis.get("issue_count", -1)) == 0, "pass diagnosis should have zero issues")


func _verify_failure_diagnosis(manager: Node) -> void:
	var diagnosis: Dictionary = manager.call("get_playtest_acceptance_failure_diagnosis_state") as Dictionary
	_assert(String(diagnosis.get("status_text", "")) == "DIAGNOSIS ACTION REQUIRED", "diagnosis should require action after screenshot removal")
	_assert(bool(diagnosis.get("has_failures", false)), "failure diagnosis should mark failures")
	_assert(int(diagnosis.get("issue_count", 0)) > 0, "failure diagnosis should count issues")
	_assert(_array_contains_string(diagnosis.get("missing_paths", []) as Array, SCREENSHOT_720_PATH), "failure diagnosis should include missing 720p screenshot path")
	_assert(_array_contains_string(diagnosis.get("recommended_actions", []) as Array, "Run PACKAGE export to regenerate screenshots"), "failure diagnosis should recommend package export for missing screenshots")
	_assert(String(diagnosis.get("summary_text", "")).contains("DIAGNOSIS ACTION REQUIRED"), "failure diagnosis summary should show action required")

	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Diagnosis: DIAGNOSIS ACTION REQUIRED"), "viewer should summarize failure diagnosis")
	_assert(summary_text.contains(SCREENSHOT_720_PATH), "viewer should show missing screenshot path")
	_assert(summary_text.contains("Run PACKAGE export to regenerate screenshots"), "viewer should show recommended action")


func _verify_failure_diagnosis_persistence() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_diagnosis: Dictionary = package.get("acceptance_failure_diagnosis", {}) as Dictionary
	_assert(not package_diagnosis.is_empty(), "package should persist failure diagnosis")
	_assert(String(package_diagnosis.get("status_text", "")) == "DIAGNOSIS ACTION REQUIRED", "package should persist action required diagnosis")
	_assert(_array_contains_string(package_diagnosis.get("missing_paths", []) as Array, SCREENSHOT_720_PATH), "package diagnosis should persist missing screenshot path")

	var index_file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(index_file != null, "acceptance index markdown should be readable")
	if index_file != null:
		var index_text: String = index_file.get_as_text()
		_assert(index_text.contains("## Failure Diagnosis"), "index should include failure diagnosis section")
		_assert(index_text.contains("- Status: DIAGNOSIS ACTION REQUIRED"), "index should persist action required status")
		_assert(index_text.contains(SCREENSHOT_720_PATH), "index should persist missing screenshot path")
		_assert(index_text.contains("Run PACKAGE export to regenerate screenshots"), "index should persist recommended action")

	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var history_diagnosis: Dictionary = latest.get("acceptance_failure_diagnosis", {}) as Dictionary
	_assert(not history_diagnosis.is_empty(), "history should persist failure diagnosis")
	_assert(String(history_diagnosis.get("status_text", "")) == "DIAGNOSIS ACTION REQUIRED", "history should persist action required diagnosis")
	_assert(_array_contains_string(history_diagnosis.get("missing_paths", []) as Array, SCREENSHOT_720_PATH), "history diagnosis should persist missing screenshot path")


func _array_contains_string(values: Array, expected: String) -> bool:
	for value: Variant in values:
		if String(value) == expected:
			return true
	return false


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
		print("[P0AcceptanceFailureDiagnosisSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceFailureDiagnosisSmoke] FAILURES: %s" % str(_failures))
		quit(1)
