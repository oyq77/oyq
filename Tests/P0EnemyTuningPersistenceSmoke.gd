extends SceneTree

const ROOM_SCENE: String = "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const SAVE_PATH: String = "user://p0_enemy_runtime_tuning.json"

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0EnemyTuningPersistenceSmoke] start")
	_remove_save_file()

	var room: Node = await _instantiate_room()
	if room == null:
		_finish()
		return

	_assert(room.has_method("get_enemy_runtime_tuning_save_path"), "room should expose per-enemy tuning save path")
	_assert(room.has_method("save_enemy_runtime_tuning"), "room should save per-enemy tuning to JSON")
	_assert(room.has_method("load_enemy_runtime_tuning"), "room should load per-enemy tuning from JSON")
	if not room.has_method("save_enemy_runtime_tuning") or not room.has_method("load_enemy_runtime_tuning"):
		_finish()
		return

	_verify_persistence_ui(room)
	_seed_enemy_overrides(room)
	_verify_save_file(room)

	room.free()
	_room = null
	await process_frame

	var reloaded_room: Node = await _instantiate_room()
	if reloaded_room == null:
		_finish()
		return

	_assert_enemy_values(_find_spawned_enemy(reloaded_room, "ash_moth"), 20, 7, 0.55, 0.62, 130.0, "fresh room should start from catalog values before loading")
	var loaded: bool = bool(reloaded_room.call("load_enemy_runtime_tuning"))
	_assert(loaded, "fresh room should load per-enemy tuning JSON")
	_assert(String(reloaded_room.call("get_enemy_runtime_tuning_save_path")) == SAVE_PATH, "room should report expected per-enemy JSON path")
	_assert_enemy_values(_find_spawned_enemy(reloaded_room, "ash_moth"), 61, 19, 0.77, 1.14, 215.0, "loaded JSON should restore ash_moth tuning")
	_assert_enemy_values(_find_spawned_enemy(reloaded_room, "grave_gargoyle"), 74, 26, 1.24, 1.44, 365.0, "loaded JSON should restore grave_gargoyle tuning")

	var state: Dictionary = reloaded_room.call("get_enemy_runtime_tuning_state") as Dictionary
	_assert(String(state.get("selected_enemy_id", "")) == "grave_gargoyle", "loaded JSON should restore selected enemy id")
	var status_label: Label = reloaded_room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/PersistEnemyTuningLabel") as Label
	_assert(status_label != null and status_label.text.contains("LOADED"), "enemy tuning panel should show loaded status")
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


func _verify_persistence_ui(room: Node) -> void:
	var save_button: Button = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/SaveEnemyTuningButton") as Button
	var load_button: Button = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/LoadEnemyTuningButton") as Button
	var status_label: Label = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/PersistEnemyTuningLabel") as Label
	_assert(save_button != null, "enemy tuning panel should include save JSON button")
	_assert(load_button != null, "enemy tuning panel should include load JSON button")
	_assert(status_label != null, "enemy tuning panel should include persistence status label")


func _seed_enemy_overrides(room: Node) -> void:
	var moth_tuning: Dictionary = {
		"max_hp": 61,
		"attack_damage": 19,
		"attack_windup": 0.77,
		"attack_recovery": 1.14,
		"knockback_force": 215.0,
	}
	var gargoyle_tuning: Dictionary = {
		"max_hp": 74,
		"attack_damage": 26,
		"attack_windup": 1.24,
		"attack_recovery": 1.44,
		"knockback_force": 365.0,
	}
	_assert(bool(room.call("apply_enemy_runtime_tuning", "ash_moth", moth_tuning)), "ash_moth tuning should apply before save")
	_assert(bool(room.call("apply_enemy_runtime_tuning", "grave_gargoyle", gargoyle_tuning)), "grave_gargoyle tuning should apply before save")


func _verify_save_file(room: Node) -> void:
	var save_button: Button = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/SaveEnemyTuningButton") as Button
	if save_button != null:
		save_button.emit_signal("pressed")
	else:
		room.call("save_enemy_runtime_tuning")

	_assert(FileAccess.file_exists(SAVE_PATH), "per-enemy tuning JSON should exist on disk")
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	_assert(file != null, "per-enemy tuning JSON should be readable")
	if file == null:
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "per-enemy tuning JSON should parse as dictionary")
	if not parsed is Dictionary:
		return

	var payload: Dictionary = parsed as Dictionary
	var enemy_tuning: Dictionary = payload.get("enemy_tuning", {}) as Dictionary
	var moth_entry: Dictionary = enemy_tuning.get("ash_moth", {}) as Dictionary
	var gargoyle_entry: Dictionary = enemy_tuning.get("grave_gargoyle", {}) as Dictionary
	_assert(String(payload.get("selected_enemy_id", "")) == "grave_gargoyle", "saved JSON should include selected enemy id")
	_assert(int(moth_entry.get("max_hp", -1)) == 61, "saved JSON should include ash_moth HP")
	_assert(int(moth_entry.get("attack_damage", -1)) == 19, "saved JSON should include ash_moth damage")
	_assert(bool(moth_entry.get("override_active", false)), "saved JSON should mark ash_moth override active")
	_assert(int(gargoyle_entry.get("max_hp", -1)) == 74, "saved JSON should include grave_gargoyle HP")


func _assert_enemy_values(enemy: Node, expected_hp: int, expected_damage: int, expected_windup: float, expected_recovery: float, expected_knockback: float, message: String) -> void:
	_assert(enemy != null, "%s: enemy should exist" % message)
	if enemy == null:
		return
	_assert(int(enemy.get("max_hp")) == expected_hp, "%s: max HP should match" % message)
	_assert(int(enemy.get("current_hp")) == expected_hp, "%s: current HP should match" % message)
	_assert(int(enemy.get("attack_damage")) == expected_damage, "%s: attack damage should match" % message)
	_assert(is_equal_approx(float(enemy.get("attack_windup")), expected_windup), "%s: windup should match" % message)
	_assert(is_equal_approx(float(enemy.get("attack_recovery")), expected_recovery), "%s: recovery should match" % message)
	_assert(is_equal_approx(float(enemy.get("knockback_force")), expected_knockback), "%s: knockback should match" % message)


func _find_spawned_enemy(room: Node, enemy_id: String) -> Node:
	var raw_enemies: Array = room.get("spawned_enemies") as Array
	for candidate: Variant in raw_enemies:
		var enemy: Node = candidate as Node
		if enemy != null and is_instance_valid(enemy) and String(enemy.get("enemy_id")) == enemy_id:
			return enemy
	return null


func _remove_save_file() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var error: Error = DirAccess.remove_absolute(SAVE_PATH)
		if error != OK:
			push_warning("Could not remove stale enemy tuning save file: %s" % error_string(error))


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
	_remove_save_file()
	if _failures.is_empty():
		print("[P0EnemyTuningPersistenceSmoke] PASS")
		quit(0)
	else:
		print("[P0EnemyTuningPersistenceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
