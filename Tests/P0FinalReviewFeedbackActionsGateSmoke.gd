extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const FEEDBACK_EXPORT_PATH: String = "user://p0_playtest_feedback.json"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0FinalReviewFeedbackActionsGateSmoke] start")
	_remove_acceptance_files()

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

	_assert(manager.has_method("run_p0_acceptance_autorun"), "manager should expose acceptance autorun")
	_assert(manager.has_method("record_p0_playtest_feedback"), "manager should record playtest feedback")
	_assert(manager.has_method("get_p0_feedback_tuning_actions_state"), "manager should expose feedback tuning actions")
	_assert(manager.has_method("set_p0_feedback_tuning_action_checked"), "manager should allow checking feedback actions")
	_assert(manager.has_method("get_p0_final_review_state"), "manager should expose final review state")
	_assert(manager.has_method("sign_off_p0_final_review"), "manager should expose final review signoff")
	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	if not manager.has_method("run_p0_acceptance_autorun") \
			or not manager.has_method("record_p0_playtest_feedback") \
			or not manager.has_method("get_p0_feedback_tuning_actions_state") \
			or not manager.has_method("set_p0_feedback_tuning_action_checked") \
			or not manager.has_method("get_p0_final_review_state") \
			or not manager.has_method("sign_off_p0_final_review") \
			or not manager.has_method("export_playtest_acceptance_package"):
		_finish()
		return

	await _verify_open_feedback_actions_block_final_review(manager)
	await _verify_completed_feedback_actions_release_final_review(manager)
	_finish()


func _verify_open_feedback_actions_block_final_review(manager: Node) -> void:
	var autorun_state: Dictionary = manager.call("run_p0_acceptance_autorun") as Dictionary
	_assert(String(autorun_state.get("status_text", "")) == "AUTORUN PASS", "autorun should pass before feedback action gate")
	_mark_manual_checklist_passed(manager)
	_record_actionable_feedback(manager)

	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame

	var final_state: Dictionary = manager.call("get_p0_final_review_state") as Dictionary
	var feedback_criterion: Dictionary = _find_criterion(final_state, "feedback_tuning_actions")
	_assert(String(final_state.get("status_text", "")) == "P0 FINAL REVIEW BLOCKED", "open feedback actions should block final review")
	_assert(not bool(final_state.get("ready_to_sign_off", true)), "open feedback actions should disable signoff readiness")
	_assert(int(final_state.get("total_criteria_count", 0)) == 3, "final review should include feedback action criterion")
	_assert(int(final_state.get("complete_criteria_count", 0)) == 2, "only automatic and manual criteria should pass while feedback actions remain open")
	_assert(not feedback_criterion.is_empty(), "final review should expose feedback action criterion")
	_assert(not bool(feedback_criterion.get("complete", true)), "feedback action criterion should be incomplete with open actions")
	_assert(String(feedback_criterion.get("evidence", "")).contains("0/4"), "feedback action criterion should show open action progress")

	var blocked_signoff: Dictionary = manager.call("sign_off_p0_final_review", "QA", "Should stay blocked") as Dictionary
	_assert(not bool(blocked_signoff.get("signed_off", true)), "final review signoff should not sign while feedback actions remain open")
	var sign_button: Button = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewSignButton") as Button
	_assert(sign_button != null and sign_button.disabled, "final review UI sign button should stay disabled while feedback actions remain open")


func _verify_completed_feedback_actions_release_final_review(manager: Node) -> void:
	var action_state: Dictionary = manager.call("get_p0_feedback_tuning_actions_state") as Dictionary
	var actions: Array = action_state.get("actions", []) as Array
	for action_value: Variant in actions:
		if not action_value is Dictionary:
			continue
		var action: Dictionary = action_value as Dictionary
		_assert(bool(manager.call("set_p0_feedback_tuning_action_checked", String(action.get("id", "")), true)), "feedback action should be checkable before final review release")
	await process_frame

	var ready_state: Dictionary = manager.call("get_p0_final_review_state") as Dictionary
	var feedback_criterion: Dictionary = _find_criterion(ready_state, "feedback_tuning_actions")
	_assert(String(ready_state.get("status_text", "")) == "P0 FINAL REVIEW READY", "completed feedback actions should release final review")
	_assert(bool(ready_state.get("ready_to_sign_off", false)), "completed feedback actions should allow signoff readiness")
	_assert(int(ready_state.get("complete_criteria_count", 0)) == 3, "all final review criteria should pass after feedback actions complete")
	_assert(bool(feedback_criterion.get("complete", false)), "feedback action criterion should pass after all actions are checked")
	_assert(String(feedback_criterion.get("evidence", "")).contains("4/4"), "feedback action criterion should show completed action progress")

	var signed_state: Dictionary = manager.call("sign_off_p0_final_review", "QA", "Feedback actions completed") as Dictionary
	_assert(String(signed_state.get("status_text", "")) == "P0 FINAL REVIEW SIGNED", "final review should sign after feedback actions complete")
	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed after feedback action gated signoff")
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_final_review: Dictionary = package.get("final_review", {}) as Dictionary
	var package_feedback_criterion: Dictionary = _find_criterion(package_final_review, "feedback_tuning_actions")
	_assert(bool(package_feedback_criterion.get("complete", false)), "package final review should persist completed feedback action criterion")

	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index should be readable after feedback action gated signoff")
	if file != null:
		var text: String = file.get_as_text()
		file.close()
		_assert(text.contains("- Feedback tuning actions: pass | 4/4"), "index should summarize completed feedback action criterion")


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


func _mark_manual_checklist_passed(manager: Node) -> void:
	var checklist: Dictionary = manager.call("get_p0_manual_checklist_state") as Dictionary
	var items: Array = checklist.get("items", []) as Array
	for item_value: Variant in items:
		if not item_value is Dictionary:
			continue
		var item: Dictionary = item_value as Dictionary
		manager.call("set_p0_manual_checklist_item_checked", String(item.get("id", "")), true)


func _find_criterion(state: Dictionary, criterion_id: String) -> Dictionary:
	var criteria: Array = state.get("criteria", []) as Array
	for criterion_value: Variant in criteria:
		if not criterion_value is Dictionary:
			continue
		var criterion: Dictionary = criterion_value as Dictionary
		if String(criterion.get("id", "")) == criterion_id:
			return criterion
	return {}


func _read_json_dictionary(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	_assert(file != null, "%s should be readable" % path)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	_assert(parsed is Dictionary, "%s should parse as dictionary" % path)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func _remove_acceptance_files() -> void:
	_remove_file(FEEDBACK_EXPORT_PATH)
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
		print("[P0FinalReviewFeedbackActionsGateSmoke] PASS")
		quit(0)
	else:
		print("[P0FinalReviewFeedbackActionsGateSmoke] FAILURES: %s" % str(_failures))
		quit(1)
