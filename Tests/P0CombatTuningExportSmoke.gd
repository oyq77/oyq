extends SceneTree

const ROOM_SCENE: String = "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const EXPORT_PATH: String = "user://p0_combat_tuning_report.json"

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0CombatTuningExportSmoke] start")
	_remove_export_file()

	var room: Node = await _instantiate_room()
	if room == null:
		_finish()
		return

	_assert(room.has_method("get_combat_tuning_export_path"), "room should expose combat tuning report export path")
	_assert(room.has_method("export_combat_tuning_report"), "room should export combat tuning report JSON")
	if not room.has_method("export_combat_tuning_report"):
		_finish()
		return

	_verify_export_ui(room)
	_seed_report_state(room)
	_verify_export_file(room)
	_finish()


func _instantiate_room() -> Node:
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 tuning room should load")
	if packed == null:
		return null
	var room: Node = packed.instantiate()
	_room = room
	root.add_child(room)
	await process_frame
	await physics_frame
	return room


func _verify_export_ui(room: Node) -> void:
	var export_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ExportTuningReportButton") as Button
	var export_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ExportTuningReportLabel") as Label
	_assert(export_button != null, "tuning panel should include export report button")
	_assert(export_label != null, "tuning panel should include export report status label")


func _seed_report_state(room: Node) -> void:
	var global_tuning: Dictionary = {
		"attack_damage": 33,
		"enemy_hp": 44,
		"hit_stop_duration": 0.08,
		"invulnerability_duration": 0.7,
		"knockback_force": 265.0,
	}
	var crawler_tuning: Dictionary = {
		"max_hp": 57,
		"attack_damage": 13,
		"attack_windup": 0.48,
		"attack_recovery": 0.86,
		"knockback_force": 175.0,
	}
	var gargoyle_tuning: Dictionary = {
		"max_hp": 88,
		"attack_damage": 31,
		"attack_windup": 1.32,
		"attack_recovery": 1.52,
		"knockback_force": 395.0,
	}

	room.call("apply_runtime_combat_tuning", global_tuning)
	_assert(bool(room.call("apply_enemy_runtime_tuning", "ash_crawler", crawler_tuning)), "ash_crawler tuning should apply before report export")
	_assert(bool(room.call("apply_enemy_runtime_tuning", "grave_gargoyle", gargoyle_tuning)), "grave_gargoyle tuning should apply before report export")
	_assert(bool(room.call("save_combat_tuning_snapshot", "A")), "snapshot A should save before report export")

	room.call("apply_runtime_combat_tuning", {
		"attack_damage": 41,
		"enemy_hp": 66,
		"hit_stop_duration": 0.11,
		"invulnerability_duration": 0.9,
		"knockback_force": 310.0,
	})
	_assert(bool(room.call("save_combat_tuning_snapshot", "B")), "snapshot B should save before report export")


func _verify_export_file(room: Node) -> void:
	var export_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ExportTuningReportButton") as Button
	if export_button != null:
		export_button.emit_signal("pressed")
	else:
		room.call("export_combat_tuning_report")

	_assert(FileAccess.file_exists(EXPORT_PATH), "combat tuning report JSON should exist on disk")
	var file: FileAccess = FileAccess.open(EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "combat tuning report JSON should be readable")
	if file == null:
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "combat tuning report JSON should parse as dictionary")
	if not parsed is Dictionary:
		return

	var payload: Dictionary = parsed as Dictionary
	var runtime_tuning: Dictionary = payload.get("runtime_tuning", {}) as Dictionary
	var enemy_state: Dictionary = payload.get("enemy_runtime_tuning", {}) as Dictionary
	var enemy_tuning: Dictionary = enemy_state.get("enemy_tuning", {}) as Dictionary
	var crawler_entry: Dictionary = enemy_tuning.get("ash_crawler", {}) as Dictionary
	var gargoyle_entry: Dictionary = enemy_tuning.get("grave_gargoyle", {}) as Dictionary
	var comparison_state: Dictionary = payload.get("comparison", {}) as Dictionary
	var snapshots: Dictionary = comparison_state.get("snapshots", {}) as Dictionary
	var snapshot_a: Dictionary = snapshots.get("A", {}) as Dictionary
	var snapshot_b: Dictionary = snapshots.get("B", {}) as Dictionary
	var metrics: Dictionary = comparison_state.get("metrics", {}) as Dictionary
	var export_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ExportTuningReportLabel") as Label

	_assert(int(payload.get("schema_version", -1)) == 1, "report should include schema version")
	_assert(String(payload.get("export_path", "")) == EXPORT_PATH, "report should include export path")
	_assert(int(runtime_tuning.get("attack_damage", -1)) == 41, "report should include current attack damage")
	_assert(int(runtime_tuning.get("enemy_hp", -1)) == 66, "report should include current enemy HP")
	_assert(is_equal_approx(float(runtime_tuning.get("hit_stop_duration", -1.0)), 0.11), "report should include current hit-stop")
	_assert(String(enemy_state.get("selected_enemy_id", "")) == "grave_gargoyle", "report should include selected enemy tuning id")
	_assert(int(crawler_entry.get("max_hp", -1)) == 57, "report should include ash_crawler HP override")
	_assert(bool(crawler_entry.get("override_active", false)), "report should mark ash_crawler override active")
	_assert(int(gargoyle_entry.get("attack_damage", -1)) == 31, "report should include grave_gargoyle damage override")
	_assert(not (snapshot_a.get("values", {}) as Dictionary).is_empty(), "report should include snapshot A values")
	_assert(not (snapshot_b.get("values", {}) as Dictionary).is_empty(), "report should include snapshot B values")
	_assert(metrics.has("elapsed_time_sec"), "report should include comparison metrics")
	_assert(export_label != null and export_label.text.contains("EXPORTED"), "tuning panel should show exported report status")


func _remove_export_file() -> void:
	if FileAccess.file_exists(EXPORT_PATH):
		var error: Error = DirAccess.remove_absolute(EXPORT_PATH)
		if error != OK:
			push_warning("Could not remove stale combat tuning report: %s" % error_string(error))


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	Engine.time_scale = 1.0
	if _room != null and is_instance_valid(_room):
		_room.free()
	_remove_export_file()
	if _failures.is_empty():
		print("[P0CombatTuningExportSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatTuningExportSmoke] FAILURES: %s" % str(_failures))
		quit(1)
