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
	print("[P0PlaytestFeedbackFormUISmoke] start")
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

	_assert(_manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose viewer toggle")
	_assert(_manager.has_method("get_p0_playtest_feedback_form_state"), "manager should expose feedback form state")
	_assert(_manager.has_method("get_p0_playtest_feedback_state"), "manager should expose feedback state")
	_assert(_manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	if not _manager.has_method("set_playtest_acceptance_viewer_open") \
			or not _manager.has_method("get_p0_playtest_feedback_form_state") \
			or not _manager.has_method("get_p0_playtest_feedback_state") \
			or not _manager.has_method("export_playtest_acceptance_package"):
		_finish()
		return

	await _verify_initial_feedback_form(_manager)
	await _verify_feedback_save_from_ui(_manager)
	_finish()


func _verify_initial_feedback_form(manager: Node) -> void:
	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame

	var panel: Panel = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel") as Panel
	var status_label: Label = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackStatusLabel") as Label
	var tester_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackTesterInput") as LineEdit
	var result_option: OptionButton = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackResultOption") as OptionButton
	var severity_option: OptionButton = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackSeverityOption") as OptionButton
	var stuck_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackStuckPointInput") as LineEdit
	var feel_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackCombatFeelInput") as LineEdit
	var bug_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackBugStepsInput") as LineEdit
	var save_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackSaveButton") as Button
	_assert(panel != null, "feedback form panel should exist")
	_assert(status_label != null, "feedback form should include status label")
	_assert(tester_input != null, "feedback form should include tester input")
	_assert(result_option != null, "feedback form should include result option")
	_assert(severity_option != null, "feedback form should include severity option")
	_assert(stuck_input != null, "feedback form should include stuck point input")
	_assert(feel_input != null, "feedback form should include combat feel input")
	_assert(bug_input != null, "feedback form should include bug steps input")
	_assert(save_button != null, "feedback form should include save button")
	if panel == null or status_label == null or tester_input == null or result_option == null or severity_option == null or stuck_input == null or feel_input == null or bug_input == null or save_button == null:
		return

	_assert(panel.visible, "feedback form panel should be visible with acceptance viewer")
	_assert(status_label.text.contains("FEEDBACK EMPTY"), "feedback form status should start empty")
	_assert(_option_contains_metadata(result_option, "completed"), "feedback result option should include completed")
	_assert(_option_contains_metadata(result_option, "partial"), "feedback result option should include partial")
	_assert(_option_contains_metadata(result_option, "blocked"), "feedback result option should include blocked")
	_assert(_option_contains_metadata(severity_option, "low"), "feedback severity option should include low")
	_assert(_option_contains_metadata(severity_option, "medium"), "feedback severity option should include medium")
	_assert(_option_contains_metadata(severity_option, "high"), "feedback severity option should include high")

	manager.call("apply_runtime_ui_layout", Vector2(1280.0, 720.0))
	var layout_state: Dictionary = manager.call("get_runtime_ui_layout_state") as Dictionary
	var rects: Dictionary = layout_state.get("top_level_rects", {}) as Dictionary
	_assert(bool(layout_state.get("is_valid", false)), "feedback form layout should be valid at 720p")
	_assert(rects.has("playtest_feedback_panel"), "layout state should include feedback panel rect")


func _verify_feedback_save_from_ui(manager: Node) -> void:
	var tester_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackTesterInput") as LineEdit
	var result_option: OptionButton = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackResultOption") as OptionButton
	var severity_option: OptionButton = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackSeverityOption") as OptionButton
	var stuck_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackStuckPointInput") as LineEdit
	var feel_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackCombatFeelInput") as LineEdit
	var bug_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackBugStepsInput") as LineEdit
	var save_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackSaveButton") as Button
	var status_label: Label = manager.get_node_or_null("PlaytestShellLayer/PlaytestFeedbackPanel/FeedbackStatusLabel") as Label
	var summary_label: Label = manager.get_node_or_null("PlaytestShellLayer/AcceptanceViewerPanel/AcceptanceViewerSummaryLabel") as Label
	_assert(tester_input != null and result_option != null and severity_option != null and stuck_input != null and feel_input != null and bug_input != null and save_button != null and status_label != null and summary_label != null, "feedback form controls should still exist before save")
	if tester_input == null or result_option == null or severity_option == null or stuck_input == null or feel_input == null or bug_input == null or save_button == null or status_label == null or summary_label == null:
		return

	tester_input.text = "UI_QA"
	_select_option_by_metadata(result_option, "partial")
	_select_option_by_metadata(severity_option, "medium")
	stuck_input.text = "Lost once at top route"
	feel_input.text = "Moth dive readable after second run"
	bug_input.text = "No blocking bug"
	save_button.emit_signal("pressed")
	await process_frame

	var feedback_state: Dictionary = manager.call("get_p0_playtest_feedback_state") as Dictionary
	var latest_record: Dictionary = feedback_state.get("latest_record", {}) as Dictionary
	_assert(String(feedback_state.get("status_text", "")) == "FEEDBACK RECORDED", "feedback UI save should record feedback")
	_assert(int(feedback_state.get("record_count", 0)) == 1, "feedback UI save should create one record")
	_assert(String(latest_record.get("tester", "")) == "UI_QA", "feedback UI save should persist tester")
	_assert(String(latest_record.get("completion_result", "")) == "partial", "feedback UI save should persist result option")
	_assert(String(latest_record.get("severity", "")) == "medium", "feedback UI save should persist severity option")
	_assert(String(latest_record.get("stuck_point", "")) == "Lost once at top route", "feedback UI save should persist stuck point")
	_assert(String(latest_record.get("combat_feel", "")).contains("Moth dive"), "feedback UI save should persist combat feel")
	_assert(String(latest_record.get("bug_steps", "")) == "No blocking bug", "feedback UI save should persist bug steps")
	_assert(FileAccess.file_exists(FEEDBACK_EXPORT_PATH), "feedback UI save should write feedback JSON")
	_assert(status_label.text.contains("FEEDBACK RECORDED"), "feedback form status should update after save")
	_assert(summary_label.text.contains("Feedback: FEEDBACK RECORDED | records 1 | UI_QA | partial"), "viewer summary should update after feedback UI save")

	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed after feedback UI save")
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_feedback: Dictionary = package.get("playtest_feedback", {}) as Dictionary
	var package_latest: Dictionary = package_feedback.get("latest_record", {}) as Dictionary
	_assert(String(package_latest.get("tester", "")) == "UI_QA", "package should include feedback saved from UI")
	_assert(String(package_latest.get("completion_result", "")) == "partial", "package should include UI result")


func _option_contains_metadata(option_button: OptionButton, metadata: String) -> bool:
	for index: int in range(option_button.item_count):
		if String(option_button.get_item_metadata(index)) == metadata:
			return true
	return false


func _select_option_by_metadata(option_button: OptionButton, metadata: String) -> void:
	for index: int in range(option_button.item_count):
		if String(option_button.get_item_metadata(index)) == metadata:
			option_button.select(index)
			return
	_failures.append("missing option metadata before select: %s" % metadata)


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
		print("[P0PlaytestFeedbackFormUISmoke] PASS")
		quit(0)
	else:
		print("[P0PlaytestFeedbackFormUISmoke] FAILURES: %s" % str(_failures))
		quit(1)
