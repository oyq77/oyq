extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const FEEDBACK_EXPORT_PATH: String = "user://p0_playtest_feedback.json"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0FeedbackTuningQuickActionSmoke] start")
	_remove_files()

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

	_assert(manager.has_method("record_p0_playtest_feedback"), "manager should record feedback")
	_assert(manager.has_method("get_p0_feedback_tuning_actions_state"), "manager should expose feedback tuning actions")
	_assert(manager.has_method("apply_p0_feedback_tuning_action"), "manager should expose feedback tuning quick action API")
	if not manager.has_method("record_p0_playtest_feedback") \
			or not manager.has_method("get_p0_feedback_tuning_actions_state") \
			or not manager.has_method("apply_p0_feedback_tuning_action"):
		_finish()
		return

	_record_actionable_feedback(manager)
	await _verify_quick_action_metadata_and_ui(manager)
	await _verify_quick_action_applies_preset_and_checks_action(manager)
	_finish()


func _verify_quick_action_metadata_and_ui(manager: Node) -> void:
	var action_state: Dictionary = manager.call("get_p0_feedback_tuning_actions_state") as Dictionary
	var pressure_action: Dictionary = _find_action(action_state, "tune_heavy_enemy_pressure")
	_assert(not pressure_action.is_empty(), "pressure action should exist")
	_assert(String(pressure_action.get("quick_action_operation", "")) == "apply_combat_tuning_preset", "pressure action should recommend combat preset operation")
	_assert(String(pressure_action.get("quick_action_preset_id", "")) == "fast_pace", "pressure action should recommend fast pace preset")
	_assert(String(pressure_action.get("quick_action_label", "")).contains("FAST"), "pressure action should expose quick action label")

	manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var button: Button = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel/FeedbackActionApply_tune_heavy_enemy_pressure") as Button
	_assert(button != null, "feedback tuning actions UI should include pressure quick action button")
	if button == null:
		return
	_assert(button.visible, "pressure quick action button should be visible")
	_assert(button.text.contains("FAST"), "pressure quick action button should show preset hint")
	_assert(not button.disabled, "pressure quick action button should start enabled")


func _verify_quick_action_applies_preset_and_checks_action(manager: Node) -> void:
	var button: Button = manager.get_node_or_null("PlaytestShellLayer/FeedbackTuningActionsPanel/FeedbackActionApply_tune_heavy_enemy_pressure") as Button
	_assert(button != null, "pressure quick action button should still exist before applying")
	if button == null:
		return

	button.emit_signal("pressed")
	await process_frame
	var result: Dictionary = manager.call("apply_p0_feedback_tuning_action", "tune_heavy_enemy_pressure") as Dictionary
	_assert(bool(result.get("applied", false)), "pressure quick action API should apply")
	_assert(String(result.get("action_id", "")) == "tune_heavy_enemy_pressure", "quick action result should include action id")
	_assert(String(result.get("operation", "")) == "apply_combat_tuning_preset", "quick action result should include operation")
	_assert(String(result.get("preset_id", "")) == "fast_pace", "quick action result should include applied preset")
	var tuning: Dictionary = result.get("combat_tuning", {}) as Dictionary
	_assert(String(tuning.get("preset_id", "")) == "fast_pace", "quick action should switch runtime combat tuning preset")
	_assert(int(tuning.get("attack_damage", 0)) == 26, "fast pace quick action should raise player attack damage")
	_assert(int(tuning.get("enemy_hp", 0)) == 18, "fast pace quick action should lower enemy HP")

	var action_state: Dictionary = manager.call("get_p0_feedback_tuning_actions_state") as Dictionary
	var pressure_action: Dictionary = _find_action(action_state, "tune_heavy_enemy_pressure")
	_assert(bool(pressure_action.get("checked", false)), "applied pressure quick action should mark action checked")
	_assert(int(action_state.get("checked_count", 0)) >= 1, "action queue should count the applied quick action")
	_assert(button.disabled, "applied quick action button should disable after checking action")

	_assert(bool(manager.call("export_playtest_acceptance_package")), "package export should succeed after quick action")
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_tuning: Dictionary = package.get("combat_tuning", {}) as Dictionary
	var package_actions: Dictionary = package.get("feedback_tuning_actions", {}) as Dictionary
	var package_pressure_action: Dictionary = _find_action(package_actions, "tune_heavy_enemy_pressure")
	_assert(String(package_tuning.get("preset_id", "")) == "fast_pace", "package should persist quick action tuning preset")
	_assert(bool(package_pressure_action.get("checked", false)), "package should persist quick action checked state")


func _record_actionable_feedback(manager: Node) -> void:
	manager.call("record_p0_playtest_feedback", {
		"tester": "QA_A",
		"completion_result": "completed",
		"clear_time_seconds": 120.0,
		"hit_count": 1,
		"death_count": 0,
		"stuck_point": "none",
		"combat_feel": "Readable",
		"bug_steps": "None",
		"severity": "low",
		"notes": "baseline",
	})
	manager.call("record_p0_playtest_feedback", {
		"tester": "QA_B",
		"completion_result": "partial",
		"clear_time_seconds": 180.0,
		"hit_count": 3,
		"death_count": 1,
		"stuck_point": "Top route unclear",
		"combat_feel": "Moth dive readable late",
		"bug_steps": "No blocker",
		"severity": "medium",
		"notes": "watch",
	})
	manager.call("record_p0_playtest_feedback", {
		"tester": "QA_C",
		"completion_result": "blocked",
		"clear_time_seconds": 0.0,
		"hit_count": 5,
		"death_count": 2,
		"stuck_point": "Top route unclear",
		"combat_feel": "Stone pressure too high",
		"bug_steps": "Could not find safe reset",
		"severity": "high",
		"notes": "needs action",
	})


func _find_action(state: Dictionary, action_id: String) -> Dictionary:
	var actions: Array = state.get("actions", []) as Array
	for action_value: Variant in actions:
		if not action_value is Dictionary:
			continue
		var action: Dictionary = action_value as Dictionary
		if String(action.get("id", "")) == action_id:
			return action
	return {}


func _read_json_dictionary(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	_assert(file != null, "%s should be readable" % path)
	if file == null:
		return {}
	var text: String = file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	_assert(parsed is Dictionary, "%s should parse as dictionary" % path)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func _remove_files() -> void:
	_remove_file(FEEDBACK_EXPORT_PATH)
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)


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
	_remove_files()
	if _failures.is_empty():
		print("[P0FeedbackTuningQuickActionSmoke] PASS")
		quit(0)
	else:
		print("[P0FeedbackTuningQuickActionSmoke] FAILURES: %s" % str(_failures))
		quit(1)
