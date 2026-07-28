extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceEvidenceFailureSmoke] start")
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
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
	_assert(manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose acceptance viewer state")
	_assert(manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose acceptance viewer open API")
	if not manager.has_method("export_playtest_acceptance_package") \
			or not manager.has_method("get_playtest_acceptance_viewer_state") \
			or not manager.has_method("set_playtest_acceptance_viewer_open"):
		_finish()
		return

	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed before failure simulation")
	_assert(FileAccess.file_exists(SCREENSHOT_720_PATH), "720p screenshot should exist before failure simulation")
	_remove_file(SCREENSHOT_720_PATH)
	_assert(not FileAccess.file_exists(SCREENSHOT_720_PATH), "720p screenshot should be removed for failure simulation")

	manager.call("set_playtest_acceptance_viewer_open", true)
	var evidence_check_button: Button = manager.get_node_or_null("PlaytestShellLayer/AcceptanceViewerPanel/AcceptanceEvidenceCheckButton") as Button
	var summary_label: Label = manager.get_node_or_null("PlaytestShellLayer/AcceptanceViewerPanel/AcceptanceViewerSummaryLabel") as Label
	_assert(evidence_check_button != null, "acceptance viewer should include evidence check button")
	_assert(summary_label != null, "acceptance viewer should include summary label")
	if evidence_check_button == null or summary_label == null:
		_finish()
		return

	evidence_check_button.emit_signal("pressed")
	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var evidence_state: Dictionary = viewer_state.get("evidence_check", {}) as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	var missing_paths: Array = evidence_state.get("missing_paths", []) as Array
	var errors: Array = evidence_state.get("errors", []) as Array

	_assert(not bool(evidence_state.get("is_valid", true)), "evidence self-check should fail after screenshot removal")
	_assert(String(evidence_state.get("status_text", "")) == "EVIDENCE FAIL", "evidence self-check should report fail status")
	_assert(missing_paths.has(SCREENSHOT_720_PATH), "evidence self-check should record missing 720p screenshot path")
	_assert(_array_contains_text(errors, "missing screenshot"), "evidence self-check should record missing screenshot error")
	_assert(summary_text.contains("EVIDENCE FAIL"), "viewer should show evidence fail status")
	_assert(summary_text.contains("Missing: %s" % SCREENSHOT_720_PATH), "viewer should show missing screenshot path")
	_assert(summary_text.contains("Error: missing screenshot"), "viewer should show missing screenshot error")
	_assert(summary_label.text == summary_text, "viewer label should match failed evidence summary")
	_finish()


func _array_contains_text(values: Array, text: String) -> bool:
	for value: Variant in values:
		if String(value).contains(text):
			return true
	return false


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
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0AcceptanceEvidenceFailureSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceEvidenceFailureSmoke] FAILURES: %s" % str(_failures))
		quit(1)
