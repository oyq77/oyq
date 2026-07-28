extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const HANDOFF_EXPORT_PATH: String = "user://p0_playtest_handoff.md"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceArtifactsSmoke] start")
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(HANDOFF_EXPORT_PATH)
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

	_assert(manager.has_method("get_playtest_acceptance_artifacts_state"), "manager should expose acceptance artifacts state")
	_assert(manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose acceptance viewer toggle")
	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	if not manager.has_method("get_playtest_acceptance_artifacts_state") \
			or not manager.has_method("set_playtest_acceptance_viewer_open") \
			or not manager.has_method("export_playtest_acceptance_package"):
		_finish()
		return

	await _verify_initial_artifacts_ui(manager)
	await _verify_exported_artifacts_ui(manager)
	_finish()


func _verify_initial_artifacts_ui(manager: Node) -> void:
	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var artifacts_label: Label = manager.get_node_or_null("PlaytestShellLayer/AcceptanceViewerPanel/AcceptanceArtifactsLabel") as Label
	_assert(artifacts_label != null, "acceptance viewer should include artifacts label")
	if artifacts_label == null:
		return

	var state: Dictionary = manager.call("get_playtest_acceptance_artifacts_state") as Dictionary
	_assert(String(state.get("status_text", "")) == "ARTIFACTS PENDING", "artifacts should start pending before export")
	_assert(int(state.get("ready_count", -1)) == 0, "artifacts should start with zero ready files")
	_assert(int(state.get("total_count", -1)) == 6, "artifacts should track six required files")
	_assert(not bool(state.get("all_ready", true)), "artifacts should not initially be ready")
	_assert(artifacts_label.text.contains("ARTIFACTS PENDING"), "artifacts label should show pending status")


func _verify_exported_artifacts_ui(manager: Node) -> void:
	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed before artifacts check")
	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame

	var state: Dictionary = manager.call("get_playtest_acceptance_artifacts_state") as Dictionary
	_assert(String(state.get("status_text", "")) == "ARTIFACTS READY", "artifacts should be ready after export")
	_assert(int(state.get("ready_count", -1)) == 6, "artifacts should report six ready files")
	_assert(int(state.get("total_count", -1)) == 6, "artifacts should still track six files")
	_assert(bool(state.get("all_ready", false)), "artifacts should mark all files ready")
	_assert(_artifact_ready(state, "package_json"), "package JSON artifact should be ready")
	_assert(_artifact_ready(state, "index_markdown"), "index markdown artifact should be ready")
	_assert(_artifact_ready(state, "history_json"), "history JSON artifact should be ready")
	_assert(_artifact_ready(state, "handoff_markdown"), "handoff markdown artifact should be ready")
	_assert(_artifact_ready(state, "screenshot_1280x720"), "720p screenshot artifact should be ready")
	_assert(_artifact_ready(state, "screenshot_1920x1080"), "1080p screenshot artifact should be ready")

	var artifacts_label: Label = manager.get_node_or_null("PlaytestShellLayer/AcceptanceViewerPanel/AcceptanceArtifactsLabel") as Label
	_assert(artifacts_label != null, "acceptance artifacts label should still exist after export")
	if artifacts_label != null:
		_assert(artifacts_label.text.contains("ARTIFACTS READY"), "artifacts label should show ready status")
		_assert(artifacts_label.text.contains("6/6"), "artifacts label should show ready count")
		_assert(artifacts_label.text.contains("package_json"), "artifacts label should include package artifact")
		_assert(artifacts_label.text.contains("index_markdown"), "artifacts label should include index artifact")
		_assert(artifacts_label.text.contains("history_json"), "artifacts label should include history artifact")
		_assert(artifacts_label.text.contains("handoff_markdown"), "artifacts label should include handoff artifact")
		_assert(artifacts_label.text.contains("screenshot_1280x720"), "artifacts label should include 720p screenshot artifact")
		_assert(artifacts_label.text.contains("screenshot_1920x1080"), "artifacts label should include 1080p screenshot artifact")

	manager.call("apply_runtime_ui_layout", Vector2(1280.0, 720.0))
	var layout_state: Dictionary = manager.call("get_runtime_ui_layout_state") as Dictionary
	_assert(bool(layout_state.get("is_valid", false)), "acceptance artifacts UI layout should be valid at 720p")


func _artifact_ready(state: Dictionary, artifact_id: String) -> bool:
	var artifacts: Array = state.get("artifacts", []) as Array
	for artifact_value: Variant in artifacts:
		if not artifact_value is Dictionary:
			continue
		var artifact: Dictionary = artifact_value as Dictionary
		if String(artifact.get("id", "")) == artifact_id:
			return bool(artifact.get("file_exists", false)) and int(artifact.get("size_bytes", 0)) > 0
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
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(HANDOFF_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0AcceptanceArtifactsSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceArtifactsSmoke] FAILURES: %s" % str(_failures))
		quit(1)
