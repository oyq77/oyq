extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const FEEDBACK_EXPORT_PATH: String = "user://p0_playtest_feedback.json"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const HANDOFF_EXPORT_PATH: String = "user://p0_playtest_handoff.md"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0PlaytestFeedbackSmoke] start")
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

	_assert(_manager.has_method("get_p0_playtest_feedback_export_path"), "manager should expose feedback export path")
	_assert(_manager.has_method("get_p0_playtest_feedback_state"), "manager should expose feedback state")
	_assert(_manager.has_method("record_p0_playtest_feedback"), "manager should record feedback")
	_assert(_manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	_assert(_manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose viewer state")
	if not _manager.has_method("get_p0_playtest_feedback_export_path") \
			or not _manager.has_method("get_p0_playtest_feedback_state") \
			or not _manager.has_method("record_p0_playtest_feedback") \
			or not _manager.has_method("export_playtest_acceptance_package") \
			or not _manager.has_method("get_playtest_acceptance_viewer_state"):
		_finish()
		return

	_assert(String(_manager.call("get_p0_playtest_feedback_export_path")) == FEEDBACK_EXPORT_PATH, "feedback path should match expected user file")
	var initial_feedback: Dictionary = _manager.call("get_p0_playtest_feedback_state") as Dictionary
	_assert(String(initial_feedback.get("status_text", "")) == "FEEDBACK EMPTY", "feedback should start empty")
	_assert(int(initial_feedback.get("record_count", -1)) == 0, "feedback should start with zero records")

	var feedback_payload: Dictionary = {
		"tester": "QA_ALMA",
		"completion_result": "completed",
		"clear_time_seconds": 184.5,
		"hit_count": 2,
		"death_count": 0,
		"stuck_point": "Boss return gate was clear",
		"combat_feel": "Crawler rush readable; gargoyle heavy",
		"bug_steps": "No blocking bug",
		"severity": "low",
		"notes": "Ready for external P0 pass",
	}
	var feedback_state: Dictionary = _manager.call("record_p0_playtest_feedback", feedback_payload) as Dictionary
	_verify_feedback_state(feedback_state, "runtime feedback")
	_verify_feedback_json()

	_assert(bool(_manager.call("export_playtest_acceptance_package")), "package export should succeed after feedback")
	_verify_package_feedback()
	_verify_index_feedback()
	_verify_history_feedback()
	_verify_viewer_feedback()
	_finish()


func _verify_feedback_state(state: Dictionary, label: String) -> void:
	_assert(String(state.get("status_text", "")) == "FEEDBACK RECORDED", "%s should be recorded" % label)
	_assert(String(state.get("export_path", "")) == FEEDBACK_EXPORT_PATH, "%s should expose export path" % label)
	_assert(int(state.get("record_count", -1)) == 1, "%s should contain one record" % label)
	_assert(bool(state.get("file_exists", false)), "%s should mark file exists" % label)
	_assert(int(state.get("size_bytes", 0)) > 0, "%s should include file size" % label)
	var latest_record: Dictionary = state.get("latest_record", {}) as Dictionary
	_assert(String(latest_record.get("tester", "")) == "QA_ALMA", "%s should persist tester" % label)
	_assert(String(latest_record.get("completion_result", "")) == "completed", "%s should persist completion result" % label)
	_assert(is_equal_approx(float(latest_record.get("clear_time_seconds", 0.0)), 184.5), "%s should persist clear time" % label)
	_assert(int(latest_record.get("hit_count", -1)) == 2, "%s should persist hit count" % label)
	_assert(int(latest_record.get("death_count", -1)) == 0, "%s should persist death count" % label)
	_assert(String(latest_record.get("stuck_point", "")) == "Boss return gate was clear", "%s should persist stuck point" % label)
	_assert(String(latest_record.get("combat_feel", "")).contains("Crawler rush"), "%s should persist combat feel" % label)
	_assert(String(latest_record.get("bug_steps", "")) == "No blocking bug", "%s should persist bug steps" % label)
	_assert(String(latest_record.get("severity", "")) == "low", "%s should persist severity" % label)
	_assert(String(state.get("summary_text", "")).contains("QA_ALMA"), "%s should summarize tester" % label)


func _verify_feedback_json() -> void:
	_assert(FileAccess.file_exists(FEEDBACK_EXPORT_PATH), "feedback JSON should be written")
	var payload: Dictionary = _read_json_dictionary(FEEDBACK_EXPORT_PATH)
	_verify_feedback_state(payload, "feedback JSON")


func _verify_package_feedback() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var feedback: Dictionary = package.get("playtest_feedback", {}) as Dictionary
	_verify_feedback_state(feedback, "package feedback")


func _verify_index_feedback() -> void:
	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	_assert(text.contains("## Playtest Feedback"), "index should include feedback section")
	_assert(text.contains("- Status: FEEDBACK RECORDED"), "index should include feedback status")
	_assert(text.contains("- Records: 1"), "index should include feedback count")
	_assert(text.contains("- Tester: QA_ALMA"), "index should include latest tester")
	_assert(text.contains("- Result: completed"), "index should include completion result")


func _verify_history_feedback() -> void:
	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var feedback: Dictionary = latest.get("playtest_feedback", {}) as Dictionary
	_verify_feedback_state(feedback, "history feedback")


func _verify_viewer_feedback() -> void:
	var viewer_state: Dictionary = _manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var feedback: Dictionary = viewer_state.get("playtest_feedback", {}) as Dictionary
	_verify_feedback_state(feedback, "viewer feedback")
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Feedback: FEEDBACK RECORDED | records 1 | QA_ALMA | completed"), "viewer should summarize latest feedback")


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
	_remove_file(FEEDBACK_EXPORT_PATH)
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(HANDOFF_EXPORT_PATH)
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
		print("[P0PlaytestFeedbackSmoke] PASS")
		quit(0)
	else:
		print("[P0PlaytestFeedbackSmoke] FAILURES: %s" % str(_failures))
		quit(1)
