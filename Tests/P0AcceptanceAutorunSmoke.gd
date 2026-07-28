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
	print("[P0AcceptanceAutorunSmoke] start")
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

	_assert(manager.has_method("run_p0_acceptance_autorun"), "manager should expose P0 acceptance autorun")
	_assert(manager.has_method("get_p0_acceptance_autorun_state"), "manager should expose P0 acceptance autorun state")
	_assert(manager.has_method("get_p0_acceptance_gate_state"), "manager should expose P0 acceptance gate state")
	_assert(manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose acceptance viewer state")
	var run_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/RunAcceptanceButton") as Button
	_assert(run_button != null, "playtest toolbar should include run acceptance button")
	if not manager.has_method("run_p0_acceptance_autorun") \
			or not manager.has_method("get_p0_acceptance_autorun_state") \
			or run_button == null:
		_finish()
		return

	var initial_state: Dictionary = manager.call("get_p0_acceptance_autorun_state") as Dictionary
	_assert(String(initial_state.get("status_text", "")) == "AUTORUN READY", "autorun state should start ready")
	_assert(not bool(initial_state.get("running", true)), "autorun should not start running")
	_assert(int(initial_state.get("run_count", -1)) == 0, "autorun state should start with zero runs")

	run_button.emit_signal("pressed")
	await process_frame
	await process_frame

	var autorun_state: Dictionary = manager.call("get_p0_acceptance_autorun_state") as Dictionary
	_assert(String(autorun_state.get("status_text", "")) == "AUTORUN PASS", "autorun should report pass status")
	_assert(not bool(autorun_state.get("running", true)), "autorun should finish running")
	_assert(bool(autorun_state.get("package_exported", false)), "autorun should export acceptance package")
	_assert(bool(autorun_state.get("gate_ready", false)), "autorun should mark gate ready")
	_assert(int(autorun_state.get("defeated_count", -1)) == 5, "autorun should clear five P0 enemies")
	_assert(int(autorun_state.get("run_count", -1)) == 1, "autorun should count one run")
	_assert((autorun_state.get("errors", []) as Array).is_empty(), "autorun should finish with no errors")

	var route_state: Dictionary = manager.call("get_playtest_route_state") as Dictionary
	_assert(String(route_state.get("route_status", "")) == "complete", "autorun should complete playtest route")
	_assert(int(route_state.get("complete_step_count", -1)) == 5, "autorun should complete all route steps")

	var gate_state: Dictionary = manager.call("get_p0_acceptance_gate_state") as Dictionary
	_assert(String(gate_state.get("status_text", "")) == "P0 ACCEPTANCE PASS", "autorun should produce gate pass")
	_assert(bool(gate_state.get("is_ready_for_review", false)), "autorun should produce ready gate")

	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Gate: P0 ACCEPTANCE PASS | 4/4"), "viewer should summarize autorun gate pass")
	_assert(summary_text.contains("Evidence: EVIDENCE PASS | Screenshots 2/2"), "viewer should summarize autorun evidence pass")
	_assert(FileAccess.file_exists(PACKAGE_EXPORT_PATH), "autorun should write acceptance package JSON")
	_assert(FileAccess.file_exists(INDEX_EXPORT_PATH), "autorun should write acceptance index markdown")
	_assert(FileAccess.file_exists(HISTORY_EXPORT_PATH), "autorun should write acceptance history JSON")
	_assert(FileAccess.file_exists(SCREENSHOT_720_PATH), "autorun should write 720p screenshot")
	_assert(FileAccess.file_exists(SCREENSHOT_1080_PATH), "autorun should write 1080p screenshot")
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
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0AcceptanceAutorunSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceAutorunSmoke] FAILURES: %s" % str(_failures))
		quit(1)
