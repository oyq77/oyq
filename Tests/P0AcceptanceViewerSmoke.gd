extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceViewerSmoke] start")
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

	_assert(manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose acceptance viewer state")
	_assert(manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose acceptance viewer toggle API")
	if not manager.has_method("get_playtest_acceptance_viewer_state") \
			or not manager.has_method("set_playtest_acceptance_viewer_open"):
		_finish()
		return

	var viewer_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/AcceptanceViewerButton") as Button
	var viewer_panel: Panel = manager.get_node_or_null("PlaytestShellLayer/AcceptanceViewerPanel") as Panel
	var summary_label: Label = manager.get_node_or_null("PlaytestShellLayer/AcceptanceViewerPanel/AcceptanceViewerSummaryLabel") as Label
	var evidence_check_button: Button = manager.get_node_or_null("PlaytestShellLayer/AcceptanceViewerPanel/AcceptanceEvidenceCheckButton") as Button
	_assert(viewer_button != null, "playtest toolbar should include acceptance viewer button")
	_assert(viewer_panel != null, "acceptance viewer panel should exist")
	_assert(summary_label != null, "acceptance viewer should include summary label")
	_assert(evidence_check_button != null, "acceptance viewer should include evidence check button")
	if viewer_button == null or viewer_panel == null or summary_label == null or evidence_check_button == null:
		_finish()
		return

	var initial_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	_assert(not bool(initial_state.get("open", true)), "acceptance viewer should start closed")
	_assert(not viewer_panel.visible, "acceptance viewer panel should start hidden")

	viewer_button.emit_signal("pressed")
	var open_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	_assert(bool(open_state.get("open", false)), "acceptance viewer should open from toolbar")
	_assert(viewer_panel.visible, "acceptance viewer panel should be visible after opening")
	_assert(String(open_state.get("summary_text", "")).contains("PACKAGE READY"), "acceptance viewer should show ready package status before export")

	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed for viewer")
	var exported_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(exported_state.get("summary_text", ""))
	_assert(summary_text.contains("PACKAGE EXPORTED"), "viewer should show package exported status")
	_assert(summary_text.contains("INDEX EXPORTED"), "viewer should show index exported status")
	_assert(summary_text.contains(PACKAGE_EXPORT_PATH), "viewer should show package path")
	_assert(summary_text.contains(INDEX_EXPORT_PATH), "viewer should show index path")
	_assert(summary_text.contains(SCREENSHOT_720_PATH), "viewer should show 720p screenshot path")
	_assert(summary_text.contains(SCREENSHOT_1080_PATH), "viewer should show 1080p screenshot path")
	_assert(summary_text.contains("Screenshots 2"), "viewer should summarize screenshot count")
	_assert(summary_text.contains("Layouts valid 2/2"), "viewer should summarize valid layout count")
	_assert(summary_text.contains("EVIDENCE PASS"), "viewer should show evidence pass immediately after package export")
	_assert(summary_text.contains("Defeated"), "viewer should include key metric labels")
	_assert(summary_label.text == summary_text, "viewer label text should match exported state summary")

	evidence_check_button.emit_signal("pressed")
	var checked_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var checked_summary_text: String = String(checked_state.get("summary_text", ""))
	_assert(checked_summary_text.contains("EVIDENCE PASS"), "viewer should show evidence pass after check")
	_assert(checked_summary_text.contains("Screenshots 2/2"), "viewer should show evidence screenshot pass count")
	_assert(summary_label.text == checked_summary_text, "viewer label text should match evidence check summary")

	manager.call("apply_runtime_ui_layout", Vector2(1280.0, 720.0))
	var layout_state: Dictionary = manager.call("get_runtime_ui_layout_state") as Dictionary
	var rects: Dictionary = layout_state.get("top_level_rects", {}) as Dictionary
	_assert(bool(layout_state.get("is_valid", false)), "open acceptance viewer layout should stay valid at 720p")
	_assert(rects.has("acceptance_viewer_panel"), "runtime UI layout should include open acceptance viewer rect")
	_finish()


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
		print("[P0AcceptanceViewerSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceViewerSmoke] FAILURES: %s" % str(_failures))
		quit(1)
