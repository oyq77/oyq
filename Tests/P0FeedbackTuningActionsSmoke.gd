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
	print("[P0FeedbackTuningActionsSmoke] start")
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
	_assert(_manager.has_method("get_p0_feedback_tuning_actions_state"), "manager should expose feedback tuning actions")
	_assert(_manager.has_method("set_p0_feedback_tuning_action_checked"), "manager should set feedback tuning action checked")
	_assert(_manager.has_method("reset_p0_feedback_tuning_actions"), "manager should reset feedback tuning actions")
	_assert(_manager.has_method("export_playtest_acceptance_package"), "manager should export package")
	_assert(_manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose viewer state")
	if not _manager.has_method("record_p0_playtest_feedback") \
			or not _manager.has_method("get_p0_feedback_tuning_actions_state") \
			or not _manager.has_method("set_p0_feedback_tuning_action_checked") \
			or not _manager.has_method("reset_p0_feedback_tuning_actions") \
			or not _manager.has_method("export_playtest_acceptance_package") \
			or not _manager.has_method("get_playtest_acceptance_viewer_state"):
		_finish()
		return

	_verify_empty_actions(_manager)
	_record_actionable_feedback(_manager)
	_verify_action_queue_before_check(_manager)
	_verify_action_queue_after_check(_manager)
	_verify_action_queue_export(_manager)
	_finish()


func _verify_empty_actions(manager: Node) -> void:
	var state: Dictionary = manager.call("get_p0_feedback_tuning_actions_state") as Dictionary
	_assert(String(state.get("status_text", "")) == "FEEDBACK ACTIONS EMPTY", "feedback tuning actions should start empty")
	_assert(int(state.get("action_count", -1)) == 0, "empty feedback tuning actions should have zero items")
	_assert(int(state.get("checked_count", -1)) == 0, "empty feedback tuning actions should have zero checked items")
	_assert(String(state.get("summary_text", "")).contains("0/0"), "empty feedback tuning actions should summarize zero progress")


func _record_actionable_feedback(manager: Node) -> void:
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


func _verify_action_queue_before_check(manager: Node) -> void:
	var state: Dictionary = manager.call("get_p0_feedback_tuning_actions_state") as Dictionary
	_verify_action_state(state, 0, "runtime feedback tuning actions")
	_assert(not bool(manager.call("set_p0_feedback_tuning_action_checked", "missing_action", true)), "invalid feedback tuning action id should not be checkable")


func _verify_action_queue_after_check(manager: Node) -> void:
	var checked: bool = bool(manager.call("set_p0_feedback_tuning_action_checked", "review_blocker_feedback", true))
	_assert(checked, "feedback tuning action should be checkable")
	var state: Dictionary = manager.call("get_p0_feedback_tuning_actions_state") as Dictionary
	_verify_action_state(state, 1, "checked feedback tuning actions")

	_assert(bool(manager.call("reset_p0_feedback_tuning_actions")), "feedback tuning actions should reset")
	var reset_state: Dictionary = manager.call("get_p0_feedback_tuning_actions_state") as Dictionary
	_verify_action_state(reset_state, 0, "reset feedback tuning actions")
	_assert(bool(manager.call("set_p0_feedback_tuning_action_checked", "review_blocker_feedback", true)), "feedback tuning action should be checkable after reset")


func _verify_action_queue_export(manager: Node) -> void:
	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed with feedback tuning actions")
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_actions: Dictionary = package.get("feedback_tuning_actions", {}) as Dictionary
	_verify_action_state(package_actions, 1, "package feedback tuning actions")

	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index should be readable")
	if file != null:
		var text: String = file.get_as_text()
		file.close()
		_assert(text.contains("## Feedback Tuning Actions"), "index should include feedback tuning actions section")
		_assert(text.contains("- Status: FEEDBACK ACTIONS OPEN"), "index should include action queue status")
		_assert(text.contains("- Progress: 1/4"), "index should include action queue progress")
		_assert(text.contains("- Action: [x] review_blocker_feedback"), "index should include checked blocker action")
		_assert(text.contains("- Action: [ ] clarify_repeated_stuck_point"), "index should include unchecked stuck point action")

	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var history_actions: Dictionary = latest.get("feedback_tuning_actions", {}) as Dictionary
	_verify_action_state(history_actions, 1, "history feedback tuning actions")

	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var viewer_actions: Dictionary = viewer_state.get("feedback_tuning_actions", {}) as Dictionary
	_verify_action_state(viewer_actions, 1, "viewer feedback tuning actions")
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Feedback Actions: FEEDBACK ACTIONS OPEN | 1/4 | P0 4"), "viewer should summarize feedback tuning actions")


func _verify_action_state(state: Dictionary, expected_checked_count: int, label: String) -> void:
	_assert(String(state.get("status_text", "")) == "FEEDBACK ACTIONS OPEN", "%s should be open" % label)
	_assert(int(state.get("action_count", -1)) == 4, "%s should have four actions" % label)
	_assert(int(state.get("checked_count", -1)) == expected_checked_count, "%s should track checked count" % label)
	_assert(int(state.get("open_count", -1)) == 4 - expected_checked_count, "%s should track open count" % label)
	_assert(String(state.get("summary_text", "")).contains("%d/4" % expected_checked_count), "%s should summarize progress" % label)

	var actions: Array = state.get("actions", []) as Array
	var blocker: Dictionary = _find_action(actions, "review_blocker_feedback")
	var stuck: Dictionary = _find_action(actions, "clarify_repeated_stuck_point")
	var pressure: Dictionary = _find_action(actions, "tune_heavy_enemy_pressure")
	var reset: Dictionary = _find_action(actions, "verify_safe_reset_prompt")
	_assert(not blocker.is_empty(), "%s should include blocker review action" % label)
	_assert(not stuck.is_empty(), "%s should include repeated stuck point action" % label)
	_assert(not pressure.is_empty(), "%s should include heavy pressure tuning action" % label)
	_assert(not reset.is_empty(), "%s should include safe reset prompt action" % label)
	if blocker.is_empty() or stuck.is_empty() or pressure.is_empty() or reset.is_empty():
		return

	_assert(bool(blocker.get("checked", false)) == (expected_checked_count == 1), "%s should persist blocker checked state" % label)
	_assert(String(blocker.get("priority", "")) == "P0", "%s blocker action should be P0 priority" % label)
	_assert(String(stuck.get("target_text", "")) == "Top route unclear", "%s stuck action should capture repeated stuck point" % label)
	_assert(String(pressure.get("target_text", "")).contains("Stone pressure"), "%s pressure action should capture combat feel" % label)
	_assert(String(reset.get("target_text", "")).contains("safe reset"), "%s reset action should capture bug steps" % label)


func _find_action(actions: Array, action_id: String) -> Dictionary:
	for action_value: Variant in actions:
		if not action_value is Dictionary:
			continue
		var action: Dictionary = action_value as Dictionary
		if String(action.get("id", "")) == action_id:
			return action
	return {}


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
		print("[P0FeedbackTuningActionsSmoke] PASS")
		quit(0)
	else:
		print("[P0FeedbackTuningActionsSmoke] FAILURES: %s" % str(_failures))
		quit(1)
