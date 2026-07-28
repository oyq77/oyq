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
	print("[P0FinalReviewSmoke] start")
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

	_assert(manager.has_method("get_p0_final_review_state"), "manager should expose final review state")
	_assert(manager.has_method("sign_off_p0_final_review"), "manager should expose final review signoff")
	_assert(manager.has_method("clear_p0_final_review_signoff"), "manager should expose final review signoff reset")
	_assert(manager.has_method("run_p0_acceptance_autorun"), "manager should expose P0 acceptance autorun")
	_assert(manager.has_method("get_p0_manual_checklist_state"), "manager should expose manual checklist state")
	_assert(manager.has_method("set_p0_manual_checklist_item_checked"), "manager should expose manual checklist setter")
	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	if not manager.has_method("get_p0_final_review_state") \
			or not manager.has_method("sign_off_p0_final_review") \
			or not manager.has_method("clear_p0_final_review_signoff") \
			or not manager.has_method("run_p0_acceptance_autorun") \
			or not manager.has_method("get_p0_manual_checklist_state") \
			or not manager.has_method("set_p0_manual_checklist_item_checked") \
			or not manager.has_method("export_playtest_acceptance_package"):
		_finish()
		return

	_verify_initial_review(manager)
	_verify_blocked_signoff(manager)
	await _verify_ready_and_signed_review(manager)
	_verify_final_review_persistence(manager)
	_finish()


func _verify_initial_review(manager: Node) -> void:
	var state: Dictionary = manager.call("get_p0_final_review_state") as Dictionary
	_assert(String(state.get("status_text", "")) == "P0 FINAL REVIEW BLOCKED", "initial final review should be blocked")
	_assert(not bool(state.get("ready_to_sign_off", true)), "initial final review should not be ready")
	_assert(not bool(state.get("signed_off", true)), "initial final review should not be signed")
	_assert(int(state.get("complete_criteria_count", -1)) < int(state.get("total_criteria_count", 0)), "initial final review should not complete all criteria")


func _verify_blocked_signoff(manager: Node) -> void:
	var blocked_signoff: Dictionary = manager.call("sign_off_p0_final_review", "QA Smoke", "too early") as Dictionary
	_assert(String(blocked_signoff.get("status_text", "")) == "P0 FINAL REVIEW BLOCKED", "blocked final review should stay blocked after signoff attempt")
	_assert(not bool(blocked_signoff.get("signed_off", true)), "blocked final review should reject signoff")


func _verify_ready_and_signed_review(manager: Node) -> void:
	var autorun_state: Dictionary = manager.call("run_p0_acceptance_autorun") as Dictionary
	_assert(String(autorun_state.get("status_text", "")) == "AUTORUN PASS", "autorun should pass before final review")

	var blocked_by_manual: Dictionary = manager.call("get_p0_final_review_state") as Dictionary
	_assert(String(blocked_by_manual.get("status_text", "")) == "P0 FINAL REVIEW BLOCKED", "final review should remain blocked before manual checklist")
	_assert(_criterion_complete(blocked_by_manual, "automatic_acceptance_gate"), "final review should complete automatic gate criterion")
	_assert(not _criterion_complete(blocked_by_manual, "manual_checklist"), "final review should wait for manual checklist")

	_complete_manual_checklist(manager)
	var ready_state: Dictionary = manager.call("get_p0_final_review_state") as Dictionary
	_assert(String(ready_state.get("status_text", "")) == "P0 FINAL REVIEW READY", "final review should be ready after manual checklist")
	_assert(bool(ready_state.get("ready_to_sign_off", false)), "ready final review should allow signoff")
	_assert(not bool(ready_state.get("signed_off", true)), "ready final review should not be signed yet")

	var signed_state: Dictionary = manager.call("sign_off_p0_final_review", "QA Smoke", "P0 manual pass") as Dictionary
	_assert(String(signed_state.get("status_text", "")) == "P0 FINAL REVIEW SIGNED", "final review should sign after all criteria pass")
	_assert(bool(signed_state.get("signed_off", false)), "signed final review should mark signed_off")
	_assert(String(signed_state.get("reviewer", "")) == "QA Smoke", "signed final review should store reviewer")
	_assert(String(signed_state.get("notes", "")) == "P0 manual pass", "signed final review should store notes")
	_assert(int(signed_state.get("signed_at_msec", 0)) > 0, "signed final review should store timestamp")

	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Final: P0 FINAL REVIEW SIGNED | QA Smoke"), "acceptance viewer should summarize signed final review")


func _verify_final_review_persistence(manager: Node) -> void:
	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed with final review")

	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var final_review: Dictionary = package.get("final_review", {}) as Dictionary
	_assert(not final_review.is_empty(), "package should persist final review")
	_assert(String(final_review.get("status_text", "")) == "P0 FINAL REVIEW SIGNED", "package should persist signed final review")
	_assert(String(final_review.get("reviewer", "")) == "QA Smoke", "package should persist final reviewer")
	_assert(String(final_review.get("notes", "")) == "P0 manual pass", "package should persist final notes")

	var index_file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(index_file != null, "acceptance index should be readable")
	if index_file != null:
		var index_text: String = index_file.get_as_text()
		_assert(index_text.contains("## Final Review"), "index should include final review section")
		_assert(index_text.contains("- Status: P0 FINAL REVIEW SIGNED"), "index should persist final review status")
		_assert(index_text.contains("- Reviewer: QA Smoke"), "index should persist final reviewer")
		_assert(index_text.contains("- Notes: P0 manual pass"), "index should persist final notes")

	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var history_review: Dictionary = latest.get("final_review", {}) as Dictionary
	_assert(not history_review.is_empty(), "history should persist final review")
	_assert(String(history_review.get("status_text", "")) == "P0 FINAL REVIEW SIGNED", "history should persist final review status")
	_assert(String(history_review.get("reviewer", "")) == "QA Smoke", "history should persist final reviewer")


func _complete_manual_checklist(manager: Node) -> void:
	var checklist: Dictionary = manager.call("get_p0_manual_checklist_state") as Dictionary
	var items: Array = checklist.get("items", []) as Array
	for item_value: Variant in items:
		if not item_value is Dictionary:
			continue
		var item: Dictionary = item_value as Dictionary
		manager.call("set_p0_manual_checklist_item_checked", String(item.get("id", "")), true)


func _criterion_complete(state: Dictionary, criterion_id: String) -> bool:
	var criteria: Array = state.get("criteria", []) as Array
	for value: Variant in criteria:
		if not value is Dictionary:
			continue
		var criterion: Dictionary = value as Dictionary
		if String(criterion.get("id", "")) == criterion_id:
			return bool(criterion.get("complete", false))
	return false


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
		print("[P0FinalReviewSmoke] PASS")
		quit(0)
	else:
		print("[P0FinalReviewSmoke] FAILURES: %s" % str(_failures))
		quit(1)
