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
	print("[P0ManualChecklistSmoke] start")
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

	_assert(manager.has_method("get_p0_manual_checklist_state"), "manager should expose manual checklist state")
	_assert(manager.has_method("set_p0_manual_checklist_item_checked"), "manager should expose manual checklist setter")
	_assert(manager.has_method("reset_p0_manual_checklist"), "manager should expose manual checklist reset")
	_assert(manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose acceptance viewer toggle")
	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	if not manager.has_method("get_p0_manual_checklist_state") \
			or not manager.has_method("set_p0_manual_checklist_item_checked") \
			or not manager.has_method("reset_p0_manual_checklist") \
			or not manager.has_method("set_playtest_acceptance_viewer_open") \
			or not manager.has_method("export_playtest_acceptance_package"):
		_finish()
		return

	_verify_initial_checklist(manager)
	await _verify_checklist_ui(manager)
	_verify_checklist_completion(manager)
	_verify_checklist_persistence(manager)
	_finish()


func _verify_initial_checklist(manager: Node) -> void:
	var state: Dictionary = manager.call("get_p0_manual_checklist_state") as Dictionary
	_assert(String(state.get("status_text", "")) == "MANUAL CHECKLIST PENDING", "manual checklist should start pending")
	_assert(int(state.get("passed_count", -1)) == 0, "manual checklist should start with zero passed items")
	_assert(int(state.get("total_count", -1)) == 5, "manual checklist should expose five P0 items")
	_assert(not bool(state.get("all_passed", true)), "manual checklist should not initially pass")
	var items: Array = state.get("items", []) as Array
	_assert(items.size() == 5, "manual checklist item array should include five items")
	for item_value: Variant in items:
		if not item_value is Dictionary:
			_failures.append("manual checklist item should be dictionary")
			continue
		var item: Dictionary = item_value as Dictionary
		_assert(not bool(item.get("checked", true)), "manual checklist item should start unchecked: %s" % String(item.get("id", "")))


func _verify_checklist_ui(manager: Node) -> void:
	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var panel: Panel = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel") as Panel
	var summary_label: Label = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/ManualChecklistSummaryLabel") as Label
	_assert(panel != null, "manual checklist panel should exist")
	_assert(summary_label != null, "manual checklist summary label should exist")
	if panel == null or summary_label == null:
		return
	_assert(panel.visible, "manual checklist panel should be visible with acceptance viewer")
	_assert(summary_label.text.contains("MANUAL CHECKLIST PENDING"), "manual checklist UI should show pending status")

	var state: Dictionary = manager.call("get_p0_manual_checklist_state") as Dictionary
	var items: Array = state.get("items", []) as Array
	for item_value: Variant in items:
		if not item_value is Dictionary:
			continue
		var item: Dictionary = item_value as Dictionary
		var item_id: String = String(item.get("id", ""))
		var checkbox: CheckBox = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/ManualCheck_%s" % item_id) as CheckBox
		_assert(checkbox != null, "manual checklist checkbox should exist: %s" % item_id)
		if checkbox != null:
			_assert(not checkbox.button_pressed, "manual checklist checkbox should start unchecked: %s" % item_id)

	manager.call("apply_runtime_ui_layout", Vector2(1280.0, 720.0))
	var layout_state: Dictionary = manager.call("get_runtime_ui_layout_state") as Dictionary
	var rects: Dictionary = layout_state.get("top_level_rects", {}) as Dictionary
	_assert(bool(layout_state.get("is_valid", false)), "manual checklist layout should be valid at 720p")
	_assert(rects.has("manual_checklist_panel"), "runtime layout should include manual checklist panel rect")


func _verify_checklist_completion(manager: Node) -> void:
	var state: Dictionary = manager.call("get_p0_manual_checklist_state") as Dictionary
	var items: Array = state.get("items", []) as Array
	for item_value: Variant in items:
		if not item_value is Dictionary:
			continue
		var item: Dictionary = item_value as Dictionary
		var item_id: String = String(item.get("id", ""))
		_assert(bool(manager.call("set_p0_manual_checklist_item_checked", item_id, true)), "manual checklist setter should accept item: %s" % item_id)

	var completed_state: Dictionary = manager.call("get_p0_manual_checklist_state") as Dictionary
	_assert(String(completed_state.get("status_text", "")) == "MANUAL CHECKLIST PASS", "completed checklist should pass")
	_assert(int(completed_state.get("passed_count", -1)) == 5, "completed checklist should count five passed items")
	_assert(bool(completed_state.get("all_passed", false)), "completed checklist should mark all passed")

	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Manual: MANUAL CHECKLIST PASS | 5/5"), "acceptance viewer should summarize manual checklist pass")
	var summary_label: Label = manager.get_node_or_null("PlaytestShellLayer/ManualChecklistPanel/ManualChecklistSummaryLabel") as Label
	if summary_label != null:
		_assert(summary_label.text.contains("MANUAL CHECKLIST PASS"), "manual checklist UI should show pass status")


func _verify_checklist_persistence(manager: Node) -> void:
	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed with manual checklist")

	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var checklist: Dictionary = package.get("manual_checklist", {}) as Dictionary
	_assert(not checklist.is_empty(), "package should persist manual checklist")
	_assert(String(checklist.get("status_text", "")) == "MANUAL CHECKLIST PASS", "package should persist checklist pass")
	_assert(int(checklist.get("passed_count", -1)) == 5, "package should persist checklist passed count")

	var index_file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(index_file != null, "acceptance index should be readable")
	if index_file != null:
		var index_text: String = index_file.get_as_text()
		_assert(index_text.contains("## Manual Checklist"), "index should include manual checklist section")
		_assert(index_text.contains("- Status: MANUAL CHECKLIST PASS"), "index should persist checklist status")
		_assert(index_text.contains("- Items: 5/5"), "index should persist checklist progress")

	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var history_checklist: Dictionary = latest.get("manual_checklist", {}) as Dictionary
	_assert(not history_checklist.is_empty(), "history should persist manual checklist")
	_assert(String(history_checklist.get("status_text", "")) == "MANUAL CHECKLIST PASS", "history should persist checklist status")
	_assert(int(history_checklist.get("passed_count", -1)) == 5, "history should persist checklist progress")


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
		print("[P0ManualChecklistSmoke] PASS")
		quit(0)
	else:
		print("[P0ManualChecklistSmoke] FAILURES: %s" % str(_failures))
		quit(1)
