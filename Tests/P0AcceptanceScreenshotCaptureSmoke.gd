extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceScreenshotCaptureSmoke] start")
	_remove_file(PACKAGE_EXPORT_PATH)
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

	_assert(manager.has_method("capture_playtest_acceptance_screenshots"), "manager should capture acceptance screenshots")
	_assert(manager.has_method("get_playtest_acceptance_screenshot_state"), "manager should expose acceptance screenshot state")
	if not manager.has_method("capture_playtest_acceptance_screenshots") \
			or not manager.has_method("get_playtest_acceptance_screenshot_state"):
		_finish()
		return

	var records: Array = manager.call("capture_playtest_acceptance_screenshots") as Array
	_assert(records.size() == 2, "screenshot capture should return two viewport records")
	_verify_screenshot_record(records, "1280x720", SCREENSHOT_720_PATH, Vector2i(1280, 720))
	_verify_screenshot_record(records, "1920x1080", SCREENSHOT_1080_PATH, Vector2i(1920, 1080))

	var state: Dictionary = manager.call("get_playtest_acceptance_screenshot_state") as Dictionary
	_assert(int(state.get("capture_count", -1)) == 1, "screenshot state should count capture runs")
	_assert((state.get("records", []) as Array).size() == 2, "screenshot state should retain latest records")

	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed after screenshot capture")
	_verify_package_screenshot_evidence()
	_finish()


func _verify_screenshot_record(records: Array, viewport_label: String, path: String, expected_size: Vector2i) -> void:
	var record: Dictionary = _find_record(records, viewport_label)
	_assert(not record.is_empty(), "screenshot record should exist for %s" % viewport_label)
	if record.is_empty():
		return

	_assert(String(record.get("capture_status", "")) == "captured", "screenshot should be captured for %s" % viewport_label)
	_assert(String(record.get("path", "")) == path, "screenshot path should match for %s" % viewport_label)
	_assert(bool(record.get("layout_valid", false)), "screenshot layout should be valid for %s" % viewport_label)
	_assert(FileAccess.file_exists(path), "screenshot PNG should exist for %s" % viewport_label)
	var image: Image = Image.new()
	var load_error: Error = image.load(ProjectSettings.globalize_path(path))
	_assert(load_error == OK, "screenshot PNG should load for %s" % viewport_label)
	if load_error != OK:
		return
	_assert(image.get_width() == expected_size.x, "screenshot width should match %s" % viewport_label)
	_assert(image.get_height() == expected_size.y, "screenshot height should match %s" % viewport_label)
	_assert(_has_non_background_pixels(image), "screenshot should contain evidence marks for %s" % viewport_label)


func _verify_package_screenshot_evidence() -> void:
	_assert(FileAccess.file_exists(PACKAGE_EXPORT_PATH), "acceptance package JSON should exist")
	var file: FileAccess = FileAccess.open(PACKAGE_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance package JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "acceptance package JSON should parse as dictionary")
	if not parsed is Dictionary:
		return

	var package: Dictionary = parsed as Dictionary
	var evidence_records: Array = package.get("screenshot_evidence", []) as Array
	_assert(evidence_records.size() == 2, "acceptance package should include two screenshot evidence records")
	_assert(String(_find_record(evidence_records, "1280x720").get("capture_status", "")) == "captured", "package should include captured 720p screenshot evidence")
	_assert(String(_find_record(evidence_records, "1920x1080").get("capture_status", "")) == "captured", "package should include captured 1080p screenshot evidence")


func _find_record(records: Array, viewport_label: String) -> Dictionary:
	for record_value: Variant in records:
		if not record_value is Dictionary:
			continue
		var record: Dictionary = record_value as Dictionary
		if String(record.get("viewport_label", "")) == viewport_label:
			return record
	return {}


func _has_non_background_pixels(image: Image) -> bool:
	var background: Color = image.get_pixel(0, 0)
	var sample_step_x: int = maxi(image.get_width() / 24, 1)
	var sample_step_y: int = maxi(image.get_height() / 16, 1)
	var changed_count: int = 0
	for y: int in range(0, image.get_height(), sample_step_y):
		for x: int in range(0, image.get_width(), sample_step_x):
			if image.get_pixel(x, y) != background:
				changed_count += 1
	return changed_count >= 3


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
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0AcceptanceScreenshotCaptureSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceScreenshotCaptureSmoke] FAILURES: %s" % str(_failures))
		quit(1)
