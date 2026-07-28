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
	print("[P0FinalReviewUISmoke] start")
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

	_assert(manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose acceptance viewer toggle")
	_assert(manager.has_method("get_p0_final_review_state"), "manager should expose final review state")
	_assert(manager.has_method("run_p0_acceptance_autorun"), "manager should expose P0 acceptance autorun")
	if not manager.has_method("set_playtest_acceptance_viewer_open") \
			or not manager.has_method("get_p0_final_review_state") \
			or not manager.has_method("run_p0_acceptance_autorun"):
		_finish()
		return

	await _verify_initial_final_review_ui(manager)
	await _verify_final_review_sign_and_clear_from_ui(manager)
	_finish()


func _verify_initial_final_review_ui(manager: Node) -> void:
	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var panel: Panel = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel") as Panel
	var status_label: Label = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewStatusLabel") as Label
	var reviewer_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewReviewerInput") as LineEdit
	var notes_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewNotesInput") as LineEdit
	var sign_button: Button = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewSignButton") as Button
	var clear_button: Button = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewClearButton") as Button
	_assert(panel != null, "manual checklist panel should host final review UI")
	_assert(status_label != null, "final review UI should include status label")
	_assert(reviewer_input != null, "final review UI should include reviewer input")
	_assert(notes_input != null, "final review UI should include notes input")
	_assert(sign_button != null, "final review UI should include sign button")
	_assert(clear_button != null, "final review UI should include clear button")
	if panel == null or status_label == null or reviewer_input == null or notes_input == null or sign_button == null or clear_button == null:
		return
	_assert(panel.visible, "final review UI should be visible with acceptance viewer")
	_assert(status_label.text.contains("P0 FINAL REVIEW BLOCKED"), "final review UI should show blocked status initially")
	_assert(sign_button.disabled, "final review sign button should be disabled before criteria pass")
	_assert(clear_button.disabled, "final review clear button should be disabled before signoff")

	manager.call("apply_runtime_ui_layout", Vector2(1280.0, 720.0))
	var layout_state: Dictionary = manager.call("get_runtime_ui_layout_state") as Dictionary
	_assert(bool(layout_state.get("is_valid", false)), "final review UI layout should be valid at 720p")


func _verify_final_review_sign_and_clear_from_ui(manager: Node) -> void:
	var autorun_state: Dictionary = manager.call("run_p0_acceptance_autorun") as Dictionary
	_assert(String(autorun_state.get("status_text", "")) == "AUTORUN PASS", "autorun should pass before UI signoff")
	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	_toggle_all_manual_checkboxes(manager)
	await process_frame

	var reviewer_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewReviewerInput") as LineEdit
	var notes_input: LineEdit = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewNotesInput") as LineEdit
	var sign_button: Button = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewSignButton") as Button
	var clear_button: Button = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewClearButton") as Button
	var status_label: Label = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/FinalReviewStatusLabel") as Label
	_assert(reviewer_input != null and notes_input != null and sign_button != null and clear_button != null and status_label != null, "final review UI controls should still exist before signoff")
	if reviewer_input == null or notes_input == null or sign_button == null or clear_button == null or status_label == null:
		return

	_assert(not sign_button.disabled, "final review sign button should enable when criteria pass")
	reviewer_input.text = "UI QA"
	notes_input.text = "Signed from final review UI"
	sign_button.emit_signal("pressed")
	await process_frame

	var signed_state: Dictionary = manager.call("get_p0_final_review_state") as Dictionary
	_assert(String(signed_state.get("status_text", "")) == "P0 FINAL REVIEW SIGNED", "final review UI sign button should sign off")
	_assert(String(signed_state.get("reviewer", "")) == "UI QA", "final review UI should store reviewer")
	_assert(String(signed_state.get("notes", "")) == "Signed from final review UI", "final review UI should store notes")
	_assert(status_label.text.contains("P0 FINAL REVIEW SIGNED"), "final review UI status label should show signed state")
	_assert(sign_button.disabled, "final review sign button should disable after signoff")
	_assert(not clear_button.disabled, "final review clear button should enable after signoff")

	clear_button.emit_signal("pressed")
	await process_frame
	var cleared_state: Dictionary = manager.call("get_p0_final_review_state") as Dictionary
	_assert(String(cleared_state.get("status_text", "")) == "P0 FINAL REVIEW READY", "final review clear button should return to ready state")
	_assert(not bool(cleared_state.get("signed_off", true)), "final review clear button should remove signoff")
	_assert(not sign_button.disabled, "final review sign button should re-enable after clearing signoff")
	_assert(clear_button.disabled, "final review clear button should disable after clearing signoff")


func _toggle_all_manual_checkboxes(manager: Node) -> void:
	var checklist: Dictionary = manager.call("get_p0_manual_checklist_state") as Dictionary
	var items: Array = checklist.get("items", []) as Array
	for item_value: Variant in items:
		if not item_value is Dictionary:
			continue
		var item: Dictionary = item_value as Dictionary
		var item_id: String = String(item.get("id", ""))
		var checkbox: CheckBox = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/ManualCheck_%s" % item_id) as CheckBox
		if checkbox == null:
			_failures.append("manual checkbox missing before final review signoff: %s" % item_id)
			continue
		checkbox.emit_signal("toggled", true)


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
		print("[P0FinalReviewUISmoke] PASS")
		quit(0)
	else:
		print("[P0FinalReviewUISmoke] FAILURES: %s" % str(_failures))
		quit(1)
