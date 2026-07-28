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
	print("[P0AcceptanceEvidencePersistenceSmoke] start")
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

	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	if not manager.has_method("export_playtest_acceptance_package"):
		_finish()
		return

	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed")
	_verify_package_evidence_check()
	_verify_index_evidence_check()
	_verify_history_evidence_check()
	_finish()


func _verify_package_evidence_check() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var evidence_check: Dictionary = package.get("acceptance_evidence_check", {}) as Dictionary
	_assert(not evidence_check.is_empty(), "package should persist acceptance evidence check")
	_assert(bool(evidence_check.get("is_valid", false)), "package evidence check should be valid")
	_assert(String(evidence_check.get("status_text", "")) == "EVIDENCE PASS", "package evidence check should persist pass status")
	_assert(int(evidence_check.get("valid_screenshot_count", 0)) == 2, "package evidence check should persist screenshot pass count")
	_assert((evidence_check.get("missing_paths", []) as Array).is_empty(), "package evidence check should persist empty missing paths")
	_assert((evidence_check.get("errors", []) as Array).is_empty(), "package evidence check should persist empty errors")


func _verify_index_evidence_check() -> void:
	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	_assert(text.contains("## Evidence Check"), "index should include evidence check section")
	_assert(text.contains("- Status: EVIDENCE PASS"), "index should persist evidence pass status")
	_assert(text.contains("- Valid screenshots: 2/2"), "index should persist evidence screenshot pass count")
	_assert(text.contains("- Missing paths: none"), "index should persist empty missing paths")
	_assert(text.contains("- Errors: none"), "index should persist empty errors")


func _verify_history_evidence_check() -> void:
	var payload: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = payload.get("latest_record", {}) as Dictionary
	var records: Array = payload.get("history_records", []) as Array
	_assert(records.size() == 1, "history should contain one persisted record")
	var record: Dictionary = records[0] as Dictionary if records.size() > 0 and records[0] is Dictionary else {}
	var latest_check: Dictionary = latest.get("acceptance_evidence_check", {}) as Dictionary
	var record_check: Dictionary = record.get("acceptance_evidence_check", {}) as Dictionary
	_assert(not latest_check.is_empty(), "history latest record should persist evidence check")
	_assert(not record_check.is_empty(), "history record list should persist evidence check")
	_assert(String(latest_check.get("status_text", "")) == "EVIDENCE PASS", "history latest record should persist pass status")
	_assert(int(latest_check.get("valid_screenshot_count", 0)) == 2, "history latest record should persist screenshot pass count")
	_assert(String(record_check.get("status_text", "")) == "EVIDENCE PASS", "history record list should persist pass status")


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
		print("[P0AcceptanceEvidencePersistenceSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceEvidencePersistenceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
