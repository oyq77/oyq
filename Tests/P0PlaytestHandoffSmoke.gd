extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const HANDOFF_EXPORT_PATH: String = "user://p0_playtest_handoff.md"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0PlaytestHandoffSmoke] start")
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

	_assert(_manager.has_method("get_p0_playtest_handoff_export_path"), "manager should expose handoff export path")
	_assert(_manager.has_method("get_p0_playtest_handoff_state"), "manager should expose handoff state")
	_assert(_manager.has_method("set_formal_playtest_mode_enabled"), "manager should expose formal toggle")
	_assert(_manager.has_method("start_formal_playtest_run"), "manager should expose formal start")
	_assert(_manager.has_method("run_p0_acceptance_autorun"), "manager should expose full-route autorun")
	if not _manager.has_method("get_p0_playtest_handoff_export_path") \
			or not _manager.has_method("get_p0_playtest_handoff_state") \
			or not _manager.has_method("set_formal_playtest_mode_enabled") \
			or not _manager.has_method("start_formal_playtest_run") \
			or not _manager.has_method("run_p0_acceptance_autorun"):
		_finish()
		return

	_assert(String(_manager.call("get_p0_playtest_handoff_export_path")) == HANDOFF_EXPORT_PATH, "handoff path should match expected user file")
	var initial_handoff: Dictionary = _manager.call("get_p0_playtest_handoff_state") as Dictionary
	_assert(String(initial_handoff.get("status_text", "")) == "HANDOFF PENDING", "handoff should start pending")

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
	_assert(not export_button.disabled, "formal export button should enable before handoff export")
	export_button.emit_signal("pressed")
	await process_frame

	_verify_runtime_handoff()
	_verify_handoff_markdown()
	_verify_package_handoff()
	_verify_index_handoff()
	_verify_history_handoff()
	_verify_viewer_handoff()
	_verify_artifacts_handoff()
	_finish()


func _verify_runtime_handoff() -> void:
	var handoff: Dictionary = _manager.call("get_p0_playtest_handoff_state") as Dictionary
	_verify_handoff_state(handoff, "runtime handoff")


func _verify_handoff_markdown() -> void:
	_assert(FileAccess.file_exists(HANDOFF_EXPORT_PATH), "handoff markdown should be written")
	var file: FileAccess = FileAccess.open(HANDOFF_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "handoff markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	_assert(text.contains("# P0 Playtest Handoff"), "handoff should include title")
	_assert(text.contains("## Launch"), "handoff should include launch section")
	_assert(text.contains("## Playtest Goal"), "handoff should include playtest goal")
	_assert(text.contains("## Pass Criteria"), "handoff should include pass criteria")
	_assert(text.contains("## Evidence Paths"), "handoff should include evidence paths")
	_assert(text.contains("## Feedback Record"), "handoff should include feedback record section")
	_assert(text.contains("P0 RELEASE CHECKLIST PASS"), "handoff should include release checklist pass status")
	_assert(text.contains(PACKAGE_EXPORT_PATH), "handoff should reference package path")
	_assert(text.contains(INDEX_EXPORT_PATH), "handoff should reference index path")


func _verify_package_handoff() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var handoff: Dictionary = package.get("playtest_handoff", {}) as Dictionary
	_verify_handoff_state(handoff, "package handoff")


func _verify_index_handoff() -> void:
	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	_assert(text.contains("## Playtest Handoff"), "index should include handoff section")
	_assert(text.contains("- Status: HANDOFF EXPORTED"), "index should include handoff export status")
	_assert(text.contains("- Path: %s" % HANDOFF_EXPORT_PATH), "index should include handoff path")


func _verify_history_handoff() -> void:
	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var handoff: Dictionary = latest.get("playtest_handoff", {}) as Dictionary
	_verify_handoff_state(handoff, "history handoff")


func _verify_viewer_handoff() -> void:
	var viewer_state: Dictionary = _manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var handoff: Dictionary = viewer_state.get("playtest_handoff", {}) as Dictionary
	_verify_handoff_state(handoff, "viewer handoff")
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Handoff: HANDOFF EXPORTED"), "viewer should summarize handoff export")


func _verify_artifacts_handoff() -> void:
	var artifacts_state: Dictionary = _manager.call("get_playtest_acceptance_artifacts_state") as Dictionary
	var artifacts: Array = artifacts_state.get("artifacts", []) as Array
	_assert(_has_ready_artifact(artifacts, "handoff_markdown"), "acceptance artifacts should include ready handoff markdown")


func _verify_handoff_state(handoff: Dictionary, label: String) -> void:
	_assert(String(handoff.get("status_text", "")) == "HANDOFF EXPORTED", "%s should be exported" % label)
	_assert(String(handoff.get("export_path", "")) == HANDOFF_EXPORT_PATH, "%s should expose export path" % label)
	_assert(bool(handoff.get("file_exists", false)), "%s should mark file exists" % label)
	_assert(int(handoff.get("size_bytes", 0)) > 0, "%s should include file size" % label)
	_assert(String(handoff.get("release_status", "")) == "P0 RELEASE CHECKLIST PASS", "%s should include release pass status" % label)
	_assert((handoff.get("pass_criteria", []) as Array).size() >= 5, "%s should include pass criteria" % label)
	_assert((handoff.get("feedback_fields", []) as Array).size() >= 5, "%s should include feedback fields" % label)


func _has_ready_artifact(artifacts: Array, artifact_id: String) -> bool:
	for artifact_value: Variant in artifacts:
		if not artifact_value is Dictionary:
			continue
		var artifact: Dictionary = artifact_value as Dictionary
		if String(artifact.get("id", "")) == artifact_id:
			return String(artifact.get("status", "")) == "ready" and int(artifact.get("size_bytes", 0)) > 0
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
	_remove_file(HANDOFF_EXPORT_PATH)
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
		print("[P0PlaytestHandoffSmoke] PASS")
		quit(0)
	else:
		print("[P0PlaytestHandoffSmoke] FAILURES: %s" % str(_failures))
		quit(1)
