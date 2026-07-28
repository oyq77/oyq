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
	print("[P0AcceptanceManifestSmoke] start")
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

	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	if not manager.has_method("export_playtest_acceptance_package"):
		_finish()
		return

	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed before manifest checks")
	_verify_package_manifest()
	_verify_index_manifest()
	_verify_history_manifest()
	_finish()


func _verify_package_manifest() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var manifest: Dictionary = package.get("acceptance_manifest", {}) as Dictionary
	_assert(not manifest.is_empty(), "package should persist acceptance manifest")
	_verify_manifest_ready(manifest, "package")


func _verify_index_manifest() -> void:
	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	_assert(text.contains("## Acceptance Manifest"), "index should include acceptance manifest section")
	_assert(text.contains("- Status: ARTIFACTS READY"), "index should persist manifest ready status")
	_assert(text.contains("- Artifacts: 5/5"), "index should persist manifest artifact count")
	for artifact_id: String in _required_artifact_ids():
		_assert(text.contains(artifact_id), "index manifest should list artifact: %s" % artifact_id)


func _verify_history_manifest() -> void:
	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var manifest: Dictionary = latest.get("acceptance_manifest", {}) as Dictionary
	_assert(not manifest.is_empty(), "history latest record should persist acceptance manifest")
	_verify_manifest_ready(manifest, "history")


func _verify_manifest_ready(manifest: Dictionary, label: String) -> void:
	_assert(String(manifest.get("status_text", "")) == "ARTIFACTS READY", "%s manifest should be ready" % label)
	_assert(int(manifest.get("ready_count", -1)) == 5, "%s manifest should count five ready artifacts" % label)
	_assert(int(manifest.get("total_count", -1)) == 5, "%s manifest should count five required artifacts" % label)
	_assert(bool(manifest.get("all_ready", false)), "%s manifest should mark all artifacts ready" % label)
	for artifact_id: String in _required_artifact_ids():
		_assert(_artifact_ready(manifest, artifact_id), "%s manifest artifact should be ready: %s" % [label, artifact_id])


func _artifact_ready(manifest: Dictionary, artifact_id: String) -> bool:
	var artifacts: Array = manifest.get("artifacts", []) as Array
	for artifact_value: Variant in artifacts:
		if not artifact_value is Dictionary:
			continue
		var artifact: Dictionary = artifact_value as Dictionary
		if String(artifact.get("id", "")) == artifact_id:
			return bool(artifact.get("file_exists", false)) \
				and int(artifact.get("size_bytes", 0)) > 0 \
				and String(artifact.get("path", "")).begins_with("user://")
	return false


func _required_artifact_ids() -> Array[String]:
	return [
		"package_json",
		"index_markdown",
		"history_json",
		"screenshot_1280x720",
		"screenshot_1920x1080",
	]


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
		print("[P0AcceptanceManifestSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceManifestSmoke] FAILURES: %s" % str(_failures))
		quit(1)
