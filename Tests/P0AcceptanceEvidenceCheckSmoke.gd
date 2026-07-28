extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceEvidenceCheckSmoke] start")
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

	_assert(manager.has_method("run_playtest_acceptance_evidence_check"), "manager should run acceptance evidence self-check")
	_assert(manager.has_method("get_playtest_acceptance_evidence_check_state"), "manager should expose acceptance evidence self-check state")
	if not manager.has_method("run_playtest_acceptance_evidence_check") \
			or not manager.has_method("get_playtest_acceptance_evidence_check_state"):
		_finish()
		return

	var precheck: Dictionary = manager.call("get_playtest_acceptance_evidence_check_state") as Dictionary
	_assert(String(precheck.get("status_text", "")).contains("NOT CHECKED"), "evidence self-check should start unchecked")
	_assert(not bool(precheck.get("is_valid", true)), "unchecked evidence state should not be valid")

	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed before evidence check")
	var check: Dictionary = manager.call("run_playtest_acceptance_evidence_check") as Dictionary
	_assert(bool(check.get("is_valid", false)), "evidence self-check should pass after package export")
	_assert(String(check.get("status_text", "")) == "EVIDENCE PASS", "evidence self-check should report pass status")
	_assert(String(check.get("package_path", "")) == PACKAGE_EXPORT_PATH, "evidence self-check should include package path")
	_assert(String(check.get("index_path", "")) == INDEX_EXPORT_PATH, "evidence self-check should include index path")
	_assert(bool(check.get("package_exists", false)), "evidence self-check should confirm package exists")
	_assert(bool(check.get("index_exists", false)), "evidence self-check should confirm index exists")
	_assert(int(check.get("screenshot_count", -1)) == 2, "evidence self-check should count two screenshot records")
	_assert(int(check.get("valid_screenshot_count", -1)) == 2, "evidence self-check should count two valid screenshots")
	_assert((check.get("missing_paths", []) as Array).is_empty(), "evidence self-check should have no missing paths")
	_assert((check.get("errors", []) as Array).is_empty(), "evidence self-check should have no errors")

	var screenshot_paths: Array = check.get("screenshot_paths", []) as Array
	_assert(screenshot_paths.has(SCREENSHOT_720_PATH), "evidence self-check should include 720p screenshot path")
	_assert(screenshot_paths.has(SCREENSHOT_1080_PATH), "evidence self-check should include 1080p screenshot path")
	var summary_text: String = String(check.get("summary_text", ""))
	_assert(summary_text.contains("EVIDENCE PASS"), "evidence self-check summary should show pass")
	_assert(summary_text.contains("Screenshots 2/2"), "evidence self-check summary should show screenshot pass count")

	var state_after_check: Dictionary = manager.call("get_playtest_acceptance_evidence_check_state") as Dictionary
	_assert(bool(state_after_check.get("is_valid", false)), "evidence self-check state should retain latest pass")
	_assert(String(state_after_check.get("summary_text", "")) == summary_text, "evidence self-check state summary should match latest check")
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
		print("[P0AcceptanceEvidenceCheckSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceEvidenceCheckSmoke] FAILURES: %s" % str(_failures))
		quit(1)
