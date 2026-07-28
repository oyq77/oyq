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
	print("[P0PlaytestFeedbackAnalysisSmoke] start")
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

	_assert(_manager.has_method("record_p0_playtest_feedback"), "manager should record feedback")
	_assert(_manager.has_method("get_p0_playtest_feedback_analysis_state"), "manager should expose feedback analysis")
	_assert(_manager.has_method("export_playtest_acceptance_package"), "manager should export package")
	_assert(_manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose viewer state")
	if not _manager.has_method("record_p0_playtest_feedback") \
			or not _manager.has_method("get_p0_playtest_feedback_analysis_state") \
			or not _manager.has_method("export_playtest_acceptance_package") \
			or not _manager.has_method("get_playtest_acceptance_viewer_state"):
		_finish()
		return

	await _verify_empty_analysis(_manager)
	await _verify_recorded_analysis(_manager)
	_finish()


func _verify_empty_analysis(manager: Node) -> void:
	var analysis: Dictionary = manager.call("get_p0_playtest_feedback_analysis_state") as Dictionary
	_assert(String(analysis.get("status_text", "")) == "FEEDBACK ANALYSIS EMPTY", "feedback analysis should start empty")
	_assert(int(analysis.get("record_count", -1)) == 0, "empty feedback analysis should have zero records")
	_assert(String(analysis.get("recommended_action", "")).contains("Collect"), "empty feedback analysis should ask for records")


func _verify_recorded_analysis(manager: Node) -> void:
	manager.call("record_p0_playtest_feedback", {
		"tester": "QA_A",
		"completion_result": "completed",
		"clear_time_seconds": 120.0,
		"hit_count": 1,
		"death_count": 0,
		"stuck_point": "none",
		"combat_feel": "Readable",
		"bug_steps": "None",
		"severity": "low",
		"notes": "baseline",
	})
	manager.call("record_p0_playtest_feedback", {
		"tester": "QA_B",
		"completion_result": "partial",
		"clear_time_seconds": 180.0,
		"hit_count": 3,
		"death_count": 1,
		"stuck_point": "Top route unclear",
		"combat_feel": "Moth dive readable late",
		"bug_steps": "No blocker",
		"severity": "medium",
		"notes": "watch",
	})
	manager.call("record_p0_playtest_feedback", {
		"tester": "QA_C",
		"completion_result": "blocked",
		"clear_time_seconds": 0.0,
		"hit_count": 5,
		"death_count": 2,
		"stuck_point": "Top route unclear",
		"combat_feel": "Stone pressure too high",
		"bug_steps": "Could not find safe reset",
		"severity": "high",
		"notes": "needs action",
	})

	var analysis: Dictionary = manager.call("get_p0_playtest_feedback_analysis_state") as Dictionary
	_verify_analysis_state(analysis, "runtime feedback analysis")

	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed after feedback analysis")
	_verify_package_analysis()
	_verify_index_analysis()
	_verify_history_analysis()
	_verify_viewer_analysis(manager)


func _verify_analysis_state(analysis: Dictionary, label: String) -> void:
	_assert(String(analysis.get("status_text", "")) == "FEEDBACK NEEDS ACTION", "%s should require action" % label)
	_assert(int(analysis.get("record_count", 0)) == 3, "%s should count all records" % label)
	_assert(int(analysis.get("blocker_count", 0)) == 1, "%s should count one blocker" % label)
	_assert(is_equal_approx(float(analysis.get("average_clear_time_seconds", 0.0)), 150.0), "%s should average completed clear times" % label)
	_assert(is_equal_approx(float(analysis.get("average_hit_count", 0.0)), 3.0), "%s should average hit count" % label)
	_assert(is_equal_approx(float(analysis.get("average_death_count", 0.0)), 1.0), "%s should average death count" % label)
	var completion_counts: Dictionary = analysis.get("completion_counts", {}) as Dictionary
	_assert(int(completion_counts.get("completed", 0)) == 1, "%s should count completed results" % label)
	_assert(int(completion_counts.get("partial", 0)) == 1, "%s should count partial results" % label)
	_assert(int(completion_counts.get("blocked", 0)) == 1, "%s should count blocked results" % label)
	var severity_counts: Dictionary = analysis.get("severity_counts", {}) as Dictionary
	_assert(int(severity_counts.get("low", 0)) == 1, "%s should count low severity" % label)
	_assert(int(severity_counts.get("medium", 0)) == 1, "%s should count medium severity" % label)
	_assert(int(severity_counts.get("high", 0)) == 1, "%s should count high severity" % label)
	_assert(String(analysis.get("top_stuck_point", "")) == "Top route unclear", "%s should find repeated stuck point" % label)
	_assert(String(analysis.get("recommended_action", "")).contains("blocker"), "%s should recommend blocker review" % label)
	_assert(String(analysis.get("summary_text", "")).contains("FEEDBACK NEEDS ACTION"), "%s should include summary text" % label)


func _verify_package_analysis() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var analysis: Dictionary = package.get("playtest_feedback_analysis", {}) as Dictionary
	_verify_analysis_state(analysis, "package feedback analysis")


func _verify_index_analysis() -> void:
	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	_assert(text.contains("## Playtest Feedback Analysis"), "index should include feedback analysis section")
	_assert(text.contains("- Status: FEEDBACK NEEDS ACTION"), "index should include analysis status")
	_assert(text.contains("- Top stuck point: Top route unclear"), "index should include repeated stuck point")
	_assert(text.contains("- Blockers: 1"), "index should include blocker count")


func _verify_history_analysis() -> void:
	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var analysis: Dictionary = latest.get("playtest_feedback_analysis", {}) as Dictionary
	_verify_analysis_state(analysis, "history feedback analysis")


func _verify_viewer_analysis(manager: Node) -> void:
	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var analysis: Dictionary = viewer_state.get("playtest_feedback_analysis", {}) as Dictionary
	_verify_analysis_state(analysis, "viewer feedback analysis")
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Feedback Analysis: FEEDBACK NEEDS ACTION | blockers 1 | avg clear 150.0s"), "viewer should summarize feedback analysis")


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
		print("[P0PlaytestFeedbackAnalysisSmoke] PASS")
		quit(0)
	else:
		print("[P0PlaytestFeedbackAnalysisSmoke] FAILURES: %s" % str(_failures))
		quit(1)
