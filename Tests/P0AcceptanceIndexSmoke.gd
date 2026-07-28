extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceIndexSmoke] start")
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

	_assert(manager.has_method("get_playtest_acceptance_index_export_path"), "manager should expose acceptance index export path")
	_assert(manager.has_method("get_playtest_acceptance_index_state"), "manager should expose acceptance index state")
	if not manager.has_method("get_playtest_acceptance_index_export_path") \
			or not manager.has_method("get_playtest_acceptance_index_state"):
		_finish()
		return

	_assert(String(manager.call("get_playtest_acceptance_index_export_path")) == INDEX_EXPORT_PATH, "acceptance index path should match")
	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should write index")
	_assert(FileAccess.file_exists(INDEX_EXPORT_PATH), "acceptance index markdown should exist")

	var state: Dictionary = manager.call("get_playtest_acceptance_index_state") as Dictionary
	_assert(int(state.get("export_count", -1)) == 1, "acceptance index state should count export")
	_assert(String(state.get("status_text", "")).contains("INDEX EXPORTED"), "acceptance index state should report exported status")

	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index markdown should be readable")
	if file == null:
		_finish()
		return

	var text: String = file.get_as_text()
	_assert(text.contains("# P0 Playtest Acceptance Index"), "index should include title")
	_assert(text.contains("Package: user://p0_playtest_acceptance_package.json"), "index should reference package JSON")
	_assert(text.contains("Playtest report: user://p0_playtest_report.json"), "index should reference playtest report")
	_assert(text.contains("Combat tuning report: user://p0_combat_tuning_report.json"), "index should reference tuning report")
	_assert(text.contains("Screenshots"), "index should include screenshot section")
	_assert(text.contains(SCREENSHOT_720_PATH), "index should reference 720p screenshot")
	_assert(text.contains(SCREENSHOT_1080_PATH), "index should reference 1080p screenshot")
	_assert(text.contains("1280x720 | captured | 1280x720 | valid |"), "index should summarize captured 720p screenshot dimensions and layout")
	_assert(text.contains("1920x1080 | captured | 1920x1080 | valid |"), "index should summarize captured 1080p screenshot dimensions and layout")
	_assert(text.contains("bytes | %s" % SCREENSHOT_720_PATH), "index should show 720p screenshot file size")
	_assert(text.contains("bytes | %s" % SCREENSHOT_1080_PATH), "index should show 1080p screenshot file size")
	_assert(text.contains("Layout 1280x720: valid"), "index should summarize 720p layout")
	_assert(text.contains("Layout 1920x1080: valid"), "index should summarize 1080p layout")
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
		print("[P0AcceptanceIndexSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceIndexSmoke] FAILURES: %s" % str(_failures))
		quit(1)
