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
	print("[P0ReleaseChecklistSmoke] start")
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

	_assert(_manager.has_method("get_p0_release_checklist_state"), "manager should expose release checklist state")
	_assert(_manager.has_method("set_formal_playtest_mode_enabled"), "manager should expose formal toggle")
	_assert(_manager.has_method("start_formal_playtest_run"), "manager should expose formal start")
	_assert(_manager.has_method("run_p0_acceptance_autorun"), "manager should expose full-route autorun")
	if not _manager.has_method("get_p0_release_checklist_state") \
			or not _manager.has_method("set_formal_playtest_mode_enabled") \
			or not _manager.has_method("start_formal_playtest_run") \
			or not _manager.has_method("run_p0_acceptance_autorun"):
		_finish()
		return

	var initial_checklist: Dictionary = _manager.call("get_p0_release_checklist_state") as Dictionary
	_assert(String(initial_checklist.get("status_text", "")) == "P0 RELEASE CHECKLIST BLOCKED", "initial release checklist should be blocked")
	_assert(int(initial_checklist.get("item_count", 0)) == 8, "release checklist should expose eight items")

	_manager.call("set_formal_playtest_mode_enabled", true)
	_assert(bool(_manager.call("start_formal_playtest_run")), "formal run should start")
	await process_frame
	var autorun_state: Dictionary = _manager.call("run_p0_acceptance_autorun") as Dictionary
	_assert(String(autorun_state.get("status_text", "")) == "AUTORUN PASS", "autorun should complete full P0 route")
	await process_frame
	await process_frame

	var export_button: Button = _manager.get_node_or_null("FormalPlaytestLayer/FormalPlaytestPanel/FormalExportButton") as Button
	_assert(export_button != null, "formal overlay should expose export button")
	if export_button == null:
		_finish()
		return
	_assert(not export_button.disabled, "formal export button should enable after autorun completion")
	export_button.emit_signal("pressed")
	await process_frame

	var checklist: Dictionary = _manager.call("get_p0_release_checklist_state") as Dictionary
	_verify_checklist_pass(checklist, "runtime release checklist")
	_verify_package_checklist()
	_verify_index_checklist()
	_verify_history_checklist()
	_verify_viewer_checklist()
	_finish()


func _verify_checklist_pass(checklist: Dictionary, label: String) -> void:
	_assert(String(checklist.get("status_text", "")) == "P0 RELEASE CHECKLIST PASS", "%s should pass" % label)
	_assert(bool(checklist.get("is_ready_for_formal_review", false)), "%s should be ready for formal review" % label)
	_assert(int(checklist.get("complete_item_count", -1)) == 8, "%s should complete all items" % label)
	_assert(int(checklist.get("item_count", -1)) == 8, "%s should expose all items" % label)
	_assert((checklist.get("blocking_items", []) as Array).is_empty(), "%s should have no blocking items" % label)
	for item_id: String in [
		"formal_complete",
		"formal_evidence_exported",
		"walkthrough_ready",
		"boss_route_closed",
		"evidence_valid",
		"screenshots_captured",
		"layouts_valid",
		"acceptance_gate_ready",
	]:
		_assert(_checklist_item_complete(checklist, item_id), "%s should complete %s" % [label, item_id])
	_assert(String(checklist.get("summary_text", "")).contains("P0 RELEASE CHECKLIST PASS | 8/8"), "%s should summarize pass count" % label)


func _verify_package_checklist() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var checklist: Dictionary = package.get("release_checklist", {}) as Dictionary
	_verify_checklist_pass(checklist, "package release checklist")


func _verify_index_checklist() -> void:
	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	_assert(text.contains("## Release Checklist"), "index should include release checklist section")
	_assert(text.contains("- Status: P0 RELEASE CHECKLIST PASS"), "index should include release checklist pass")
	_assert(text.contains("- Items: 8/8"), "index should include release checklist progress")
	_assert(text.contains("- formal_evidence_exported: complete"), "index should list formal evidence exported item")


func _verify_history_checklist() -> void:
	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var checklist: Dictionary = latest.get("release_checklist", {}) as Dictionary
	_verify_checklist_pass(checklist, "history release checklist")


func _verify_viewer_checklist() -> void:
	var viewer_state: Dictionary = _manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var checklist: Dictionary = viewer_state.get("release_checklist", {}) as Dictionary
	_verify_checklist_pass(checklist, "viewer release checklist")
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Release: P0 RELEASE CHECKLIST PASS | 8/8"), "viewer should summarize release checklist pass")


func _checklist_item_complete(checklist: Dictionary, item_id: String) -> bool:
	var items: Array = checklist.get("items", []) as Array
	for item_value: Variant in items:
		if not item_value is Dictionary:
			continue
		var item: Dictionary = item_value as Dictionary
		if String(item.get("id", "")) == item_id:
			return bool(item.get("complete", false))
	return false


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
		print("[P0ReleaseChecklistSmoke] PASS")
		quit(0)
	else:
		print("[P0ReleaseChecklistSmoke] FAILURES: %s" % str(_failures))
		quit(1)
