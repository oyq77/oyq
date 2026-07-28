extends SceneTree

const ROOM_SCENE: String = "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const SAVE_PATH: String = "user://p0_combat_tuning_panel.json"

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0CombatTuningPresetSmoke] start")
	_remove_save_file()

	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 tuning room should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	_room = room
	root.add_child(room)
	await process_frame
	await physics_frame

	_assert(room.has_method("get_available_combat_tuning_presets"), "room should expose available combat tuning presets")
	_assert(room.has_method("apply_combat_tuning_preset"), "room should apply a named combat tuning preset")
	_assert(room.has_method("save_runtime_combat_tuning"), "room should save current tuning to JSON")
	_assert(room.has_method("load_saved_runtime_combat_tuning"), "room should load saved tuning from JSON")
	_assert(room.has_method("get_runtime_tuning_save_path"), "room should expose tuning save path")
	if not room.has_method("get_available_combat_tuning_presets") or not room.has_method("apply_combat_tuning_preset"):
		_finish()
		return

	_verify_preset_catalog(room)
	_verify_preset_ui(room)
	_verify_apply_presets(room)
	_verify_save_and_load(room)
	_finish()


func _verify_preset_catalog(room: Node) -> void:
	var presets: Array = room.call("get_available_combat_tuning_presets") as Array
	_assert(presets.size() == 3, "room should provide exactly three P0 tuning presets")
	_assert(_has_preset(presets, "standard", "标准"), "presets should include 标准")
	_assert(_has_preset(presets, "fast_pace", "快节奏"), "presets should include 快节奏")
	_assert(_has_preset(presets, "heavy_pressure", "重击压迫"), "presets should include 重击压迫")


func _verify_preset_ui(room: Node) -> void:
	var option_button: OptionButton = room.get_node_or_null("HUDLayer/HUD/TuningPanel/PresetOptionButton") as OptionButton
	var apply_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ApplyPresetButton") as Button
	var save_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/SaveTuningButton") as Button
	var load_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/LoadSavedTuningButton") as Button
	var status_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/PersistStatusLabel") as Label
	_assert(option_button != null, "tuning panel should include preset OptionButton")
	_assert(apply_button != null, "tuning panel should include apply preset button")
	_assert(save_button != null, "tuning panel should include save tuning button")
	_assert(load_button != null, "tuning panel should include load saved tuning button")
	_assert(status_label != null, "tuning panel should include persistence status label")
	if option_button == null:
		return

	_assert(option_button.item_count == 3, "preset OptionButton should show three presets")
	_assert(_option_contains_text(option_button, "标准"), "preset OptionButton should show 标准")
	_assert(_option_contains_text(option_button, "快节奏"), "preset OptionButton should show 快节奏")
	_assert(_option_contains_text(option_button, "重击压迫"), "preset OptionButton should show 重击压迫")


func _verify_apply_presets(room: Node) -> void:
	var applied_fast: bool = bool(room.call("apply_combat_tuning_preset", "fast_pace"))
	_assert(applied_fast, "fast pace preset should apply")
	_assert_tuning_state(room, "fast_pace", 26, 18, 0.04, 0.35, 155.0)
	_verify_spawned_enemy_tuning(room, 18, 155.0)

	var applied_heavy: bool = bool(room.call("apply_combat_tuning_preset", "heavy_pressure"))
	_assert(applied_heavy, "heavy pressure preset should apply")
	_assert_tuning_state(room, "heavy_pressure", 18, 42, 0.10, 0.45, 310.0)
	_verify_spawned_enemy_tuning(room, 42, 310.0)

	var applied_standard_from_ui: bool = _apply_option_text(room, "标准")
	_assert(applied_standard_from_ui, "standard preset should apply from the UI option")
	_assert_tuning_state(room, "standard", 20, 24, 0.06, 0.50, 220.0)


func _verify_save_and_load(room: Node) -> void:
	var custom_tuning: Dictionary = {
		"attack_damage": 33,
		"enemy_hp": 21,
		"hit_stop_duration": 0.08,
		"invulnerability_duration": 0.60,
		"knockback_force": 275.0,
	}
	room.call("apply_runtime_combat_tuning", custom_tuning)
	var saved: bool = bool(room.call("save_runtime_combat_tuning"))
	_assert(saved, "current tuning should save to JSON")
	_assert(String(room.call("get_runtime_tuning_save_path")) == SAVE_PATH, "room should save tuning to the expected JSON path")
	_assert(FileAccess.file_exists(SAVE_PATH), "saved tuning JSON should exist on disk")

	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	_assert(file != null, "saved tuning JSON should be readable")
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		_assert(parsed is Dictionary, "saved tuning JSON should parse as a dictionary")
		if parsed is Dictionary:
			var saved_data: Dictionary = parsed as Dictionary
			var saved_values: Dictionary = saved_data.get("values", {}) as Dictionary
			_assert(int(saved_values.get("attack_damage", -1)) == 33, "saved JSON should include current attack damage")
			_assert(int(saved_values.get("enemy_hp", -1)) == 21, "saved JSON should include current enemy HP")

	var standard_applied: bool = bool(room.call("apply_combat_tuning_preset", "standard"))
	_assert(standard_applied, "standard preset should apply before load check")
	_assert_tuning_state(room, "standard", 20, 24, 0.06, 0.50, 220.0)

	var loaded: bool = bool(room.call("load_saved_runtime_combat_tuning"))
	_assert(loaded, "saved tuning should load from JSON")
	_assert_tuning_state(room, "saved", 33, 21, 0.08, 0.60, 275.0)
	_verify_spawned_enemy_tuning(room, 21, 275.0)


func _assert_tuning_state(room: Node, expected_preset_id: String, expected_attack_damage: int, expected_enemy_hp: int, expected_hit_stop: float, expected_invulnerability: float, expected_knockback: float) -> void:
	var state: Dictionary = room.call("get_runtime_combat_tuning_state") as Dictionary
	_assert(String(state.get("preset_id", "")) == expected_preset_id, "runtime tuning should report preset id %s" % expected_preset_id)
	_assert(int(state.get("attack_damage", -1)) == expected_attack_damage, "runtime tuning should update attack damage")
	_assert(int(state.get("enemy_hp", -1)) == expected_enemy_hp, "runtime tuning should update enemy HP")
	_assert(is_equal_approx(float(state.get("hit_stop_duration", -1.0)), expected_hit_stop), "runtime tuning should update hit-stop")
	_assert(is_equal_approx(float(state.get("invulnerability_duration", -1.0)), expected_invulnerability), "runtime tuning should update invulnerability")
	_assert(is_equal_approx(float(state.get("knockback_force", -1.0)), expected_knockback), "runtime tuning should update knockback")

	var player: Node = room.get_node_or_null("Player")
	var stats: Resource = null
	var hitbox_manager: Node = null
	var hurtbox: Node = null
	if player != null:
		stats = player.get("stats") as Resource
		hitbox_manager = player.get_node_or_null("HitboxManager")
		hurtbox = player.get_node_or_null("Hurtbox")
	_assert(stats != null and int(stats.get("attack_power")) == expected_attack_damage, "preset should update player attack power")
	_assert(hitbox_manager != null and is_equal_approx(float(hitbox_manager.get("hit_stop_duration")), expected_hit_stop), "preset should update player hit-stop")
	_assert(hurtbox != null and is_equal_approx(float(hurtbox.get("invulnerability_duration")), expected_invulnerability), "preset should update player invulnerability")
	_assert(hurtbox != null and is_equal_approx(float(hurtbox.get("knockback_force")), expected_knockback), "preset should update player fallback knockback")

	var summary_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/TuningSummaryLabel") as Label
	_assert(summary_label != null and summary_label.text.contains("DMG %d" % expected_attack_damage), "summary label should reflect current attack damage")


func _verify_spawned_enemy_tuning(room: Node, expected_hp: int, expected_knockback: float) -> void:
	var raw_enemies: Array = room.get("spawned_enemies") as Array
	_assert(raw_enemies.size() == 5, "room should track five spawned enemies")
	for candidate: Variant in raw_enemies:
		var enemy: Node = candidate as Node
		if enemy == null or not is_instance_valid(enemy):
			continue
		_assert(int(enemy.get("max_hp")) == expected_hp, "preset should update enemy max HP")
		_assert(int(enemy.get("current_hp")) == expected_hp, "preset should update enemy current HP")
		_assert(is_equal_approx(float(enemy.get("knockback_force")), expected_knockback), "preset should update enemy knockback")


func _apply_option_text(room: Node, text: String) -> bool:
	var option_button: OptionButton = room.get_node_or_null("HUDLayer/HUD/TuningPanel/PresetOptionButton") as OptionButton
	var apply_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ApplyPresetButton") as Button
	if option_button == null or apply_button == null:
		return false
	for index: int in range(option_button.item_count):
		if option_button.get_item_text(index) == text:
			option_button.select(index)
			apply_button.emit_signal("pressed")
			return true
	return false


func _has_preset(presets: Array, preset_id: String, display_name: String) -> bool:
	for candidate: Variant in presets:
		var preset: Dictionary = candidate as Dictionary
		if String(preset.get("id", "")) == preset_id and String(preset.get("display_name", "")) == display_name:
			return true
	return false


func _option_contains_text(option_button: OptionButton, text: String) -> bool:
	for index: int in range(option_button.item_count):
		if option_button.get_item_text(index) == text:
			return true
	return false


func _remove_save_file() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var error: Error = DirAccess.remove_absolute(SAVE_PATH)
		if error != OK:
			push_warning("Could not remove stale tuning save file: %s" % error_string(error))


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
		print("[P0CombatTuningPresetSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatTuningPresetSmoke] FAILURES: %s" % str(_failures))
		quit(1)
