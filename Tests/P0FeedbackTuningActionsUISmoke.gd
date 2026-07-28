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
	print("[P0FeedbackTuningActionsUISmoke] start")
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
	_assert(_manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose viewer toggle")
	_assert(_manager.has_method("export_playtest_acceptance_package"), "manager should export package")
	if not _manager.has_method("record_p0_playtest_feedback") \
			or not _manager.has_method("get_p0_feedback_tuning_actions_state") \
			or not _manager.has_method("set_playtest_acceptance_viewer_open") \
			or not _manager.has_method("export_playtest_acceptance_package"):
		_finish()
		return

	_record_actionable_feedback(_manager)
	await _verify_feedback_action_checklist_ui(_manager)
	await _verify_feedback_action_checkbox_persists(_manager)
	_finish()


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


func _verify_feedback_action_checklist_ui(manager: Node) -> void:
	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame

	var panel: Panel = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel") as Panel
	var summary_label: Label = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel/FeedbackTuningActionsSummaryLabel") as Label
	var blocker_checkbox: CheckBox = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel/FeedbackAction_review_blocker_feedback") as CheckBox
	var stuck_checkbox: CheckBox = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel/FeedbackAction_clarify_repeated_stuck_point") as CheckBox
	var pressure_checkbox: CheckBox = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel/FeedbackAction_tune_heavy_enemy_pressure") as CheckBox
	var reset_checkbox: CheckBox = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel/FeedbackAction_verify_safe_reset_prompt") as CheckBox
	_assert(panel != null, "feedback tuning actions panel should exist")
	_assert(summary_label != null, "feedback tuning actions panel should include summary label")
	_assert(blocker_checkbox != null, "feedback tuning actions panel should include blocker checkbox")
	_assert(stuck_checkbox != null, "feedback tuning actions panel should include stuck point checkbox")
	_assert(pressure_checkbox != null, "feedback tuning actions panel should include pressure checkbox")
	_assert(reset_checkbox != null, "feedback tuning actions panel should include reset checkbox")
	if panel == null or summary_label == null or blocker_checkbox == null or stuck_checkbox == null or pressure_checkbox == null or reset_checkbox == null:
		return

	_assert(panel.visible, "feedback tuning actions panel should be visible with acceptance viewer")
	_assert(summary_label.text.contains("FEEDBACK ACTIONS OPEN | 0/4"), "feedback tuning actions UI should summarize open queue")
	_assert(blocker_checkbox.text.contains("Review blocker feedback"), "blocker checkbox should show action label")
	_assert(stuck_checkbox.text.contains("Top route unclear"), "stuck point checkbox should show target text")
	_assert(pressure_checkbox.text.contains("Stone pressure"), "pressure checkbox should show target text")
	_assert(reset_checkbox.text.contains("safe reset"), "reset checkbox should show target text")
	_assert(not blocker_checkbox.button_pressed, "blocker checkbox should start unchecked")

	manager.call("apply_runtime_ui_layout", Vector2(1280.0, 720.0))
	var layout_state: Dictionary = manager.call("get_runtime_ui_layout_state") as Dictionary
	var rects: Dictionary = layout_state.get("top_level_rects", {}) as Dictionary
	_assert(bool(layout_state.get("is_valid", false)), "feedback tuning actions UI layout should be valid at 720p")
	_assert(rects.has("feedback_tuning_actions_panel"), "layout state should include feedback tuning actions panel")


func _verify_feedback_action_checkbox_persists(manager: Node) -> void:
	var blocker_checkbox: CheckBox = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel/FeedbackAction_review_blocker_feedback") as CheckBox
	var summary_label: Label = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel/FeedbackTuningActionsSummaryLabel") as Label
	_assert(blocker_checkbox != null and summary_label != null, "feedback action UI should still exist before toggle")
	if blocker_checkbox == null or summary_label == null:
		return

	blocker_checkbox.emit_signal("toggled", true)
	await process_frame

	var state: Dictionary = manager.call("get_p0_feedback_tuning_actions_state") as Dictionary
	_assert(int(state.get("checked_count", 0)) == 1, "feedback action checkbox should update action checked count")
	_assert(int(state.get("open_count", 0)) == 3, "feedback action checkbox should update action open count")
	_assert(blocker_checkbox.button_pressed, "feedback action checkbox should stay checked after UI update")
	_assert(summary_label.text.contains("FEEDBACK ACTIONS OPEN | 1/4"), "feedback actions summary should update after checkbox toggle")

	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed after feedback action UI toggle")
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_actions: Dictionary = package.get("feedback_tuning_actions", {}) as Dictionary
	_assert(int(package_actions.get("checked_count", 0)) == 1, "package should persist feedback action UI toggle")

	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index should be readable")
	if file != null:
		var text: String = file.get_as_text()
		file.close()
		_assert(text.contains("- Progress: 1/4"), "index should persist feedback action UI progress")
		_assert(text.contains("- Action: [x] review_blocker_feedback"), "index should persist checked action from UI")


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
		print("[P0FeedbackTuningActionsUISmoke] PASS")
		quit(0)
	else:
		print("[P0FeedbackTuningActionsUISmoke] FAILURES: %s" % str(_failures))
		quit(1)
