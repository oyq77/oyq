extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const ARCHIVE_ROOT_PATH: String = "user://p0_acceptance_archive_smoke"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const HANDOFF_EXPORT_PATH: String = "user://p0_playtest_handoff.md"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceArchiveSmoke] start")
	_remove_acceptance_artifacts()
	_remove_directory_recursive(ARCHIVE_ROOT_PATH)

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

	_assert(manager.has_method("export_playtest_acceptance_archive"), "manager should export acceptance archive")
	_assert(manager.has_method("get_playtest_acceptance_archive_state"), "manager should expose acceptance archive state")
	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	_assert(manager.has_method("set_playtest_acceptance_viewer_open"), "manager should expose acceptance viewer toggle")
	if not manager.has_method("export_playtest_acceptance_archive") \
			or not manager.has_method("get_playtest_acceptance_archive_state") \
			or not manager.has_method("export_playtest_acceptance_package") \
			or not manager.has_method("set_playtest_acceptance_viewer_open"):
		_finish()
		return

	manager.set("playtest_acceptance_archive_root_path", ARCHIVE_ROOT_PATH)
	_assert(bool(manager.call("export_playtest_acceptance_package")), "baseline package export should succeed before archive")
	var archive_state: Dictionary = manager.call("export_playtest_acceptance_archive") as Dictionary
	await process_frame

	_assert(String(archive_state.get("status_text", "")) == "ARCHIVE EXPORTED", "archive should export")
	_assert(int(archive_state.get("export_count", 0)) == 1, "archive should count first export")
	_assert(int(archive_state.get("copied_count", 0)) == 6, "archive should copy six source artifacts")
	_assert(int(archive_state.get("source_artifact_count", 0)) == 6, "archive should track six source artifacts")
	var archive_dir: String = String(archive_state.get("archive_dir", ""))
	var manifest_path: String = String(archive_state.get("manifest_path", ""))
	_assert(not archive_dir.is_empty(), "archive should expose archive dir")
	_assert(not manifest_path.is_empty(), "archive should expose manifest path")
	_assert(DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(archive_dir)), "archive directory should exist")
	_assert(FileAccess.file_exists(manifest_path), "archive manifest should exist")
	_assert(FileAccess.file_exists("%s/p0_playtest_acceptance_package.json" % archive_dir), "archive should include package JSON")
	_assert(FileAccess.file_exists("%s/p0_playtest_acceptance_index.md" % archive_dir), "archive should include index markdown")
	_assert(FileAccess.file_exists("%s/p0_playtest_acceptance_history.json" % archive_dir), "archive should include history JSON")
	_assert(FileAccess.file_exists("%s/p0_playtest_handoff.md" % archive_dir), "archive should include handoff markdown")
	_assert(FileAccess.file_exists("%s/p0_acceptance_1280x720.png" % archive_dir), "archive should include 720p screenshot")
	_assert(FileAccess.file_exists("%s/p0_acceptance_1920x1080.png" % archive_dir), "archive should include 1080p screenshot")

	var manifest: Dictionary = _read_json_dictionary(manifest_path)
	_assert(String(manifest.get("status_text", "")) == "ARCHIVE EXPORTED", "manifest should persist archive status")
	_assert(String(manifest.get("archive_dir", "")) == archive_dir, "manifest should persist archive dir")
	_assert(int(manifest.get("copied_count", 0)) == 6, "manifest should persist copied count")

	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Archive: ARCHIVE EXPORTED"), "viewer should summarize archive export")
	_assert(summary_text.contains(archive_dir), "viewer should show archive dir")

	_verify_archive_persistence(archive_dir)
	_finish()


func _verify_archive_persistence(archive_dir: String) -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_archive: Dictionary = package.get("acceptance_archive", {}) as Dictionary
	_assert(not package_archive.is_empty(), "package should persist acceptance archive")
	_assert(String(package_archive.get("status_text", "")) == "ARCHIVE EXPORTED", "package should persist archive status")
	_assert(String(package_archive.get("archive_dir", "")) == archive_dir, "package should persist archive dir")

	var index_file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(index_file != null, "acceptance index markdown should be readable")
	if index_file != null:
		var index_text: String = index_file.get_as_text()
		_assert(index_text.contains("## Archive"), "index should include archive section")
		_assert(index_text.contains("- Status: ARCHIVE EXPORTED"), "index should persist archive status")
		_assert(index_text.contains(archive_dir), "index should persist archive dir")

	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var history_archive: Dictionary = latest.get("acceptance_archive", {}) as Dictionary
	_assert(not history_archive.is_empty(), "history should persist acceptance archive")
	_assert(String(history_archive.get("status_text", "")) == "ARCHIVE EXPORTED", "history should persist archive status")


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


func _remove_acceptance_artifacts() -> void:
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(HANDOFF_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)


func _remove_directory_recursive(path: String) -> void:
	var absolute_path: String = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(absolute_path):
		return
	var dir: DirAccess = DirAccess.open(absolute_path)
	if dir == null:
		return
	dir.list_dir_begin()
	var entry_name: String = dir.get_next()
	while not entry_name.is_empty():
		var child_path: String = "%s/%s" % [path, entry_name]
		if dir.current_is_dir():
			_remove_directory_recursive(child_path)
		else:
			_remove_file(child_path)
		entry_name = dir.get_next()
	dir.list_dir_end()
	DirAccess.remove_absolute(absolute_path)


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
	_remove_acceptance_artifacts()
	_remove_directory_recursive(ARCHIVE_ROOT_PATH)
	if _failures.is_empty():
		print("[P0AcceptanceArchiveSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceArchiveSmoke] FAILURES: %s" % str(_failures))
		quit(1)
