extends SceneTree

const ROOM_SCENE: String = "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0EnemyTuningPanelSmoke] start")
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

	_assert(room.has_method("get_enemy_runtime_tuning_state"), "room should expose per-enemy runtime tuning state")
	_assert(room.has_method("select_enemy_runtime_tuning"), "room should select a per-enemy tuning target")
	_assert(room.has_method("apply_enemy_runtime_tuning"), "room should apply per-enemy tuning values")
	_assert(room.has_method("reset_enemy_runtime_tuning"), "room should reset a per-enemy tuning override")
	if not room.has_method("get_enemy_runtime_tuning_state") or not room.has_method("apply_enemy_runtime_tuning"):
		_finish()
		return

	_verify_enemy_tuning_ui(room)
	_verify_direct_enemy_tuning(room)
	await process_frame
	_verify_ui_enemy_tuning(room)
	await process_frame
	await _verify_enemy_reset_keeps_per_enemy_tuning(room)
	_finish()


func _verify_enemy_tuning_ui(room: Node) -> void:
	var panel: Node = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel")
	var option_button: OptionButton = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/EnemyTuningOptionButton") as OptionButton
	var hp_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyHpSpinBox")
	var damage_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyDamageSpinBox")
	var windup_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyWindupSpinBox")
	var recovery_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyRecoverySpinBox")
	var knockback_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyKnockbackSpinBox")
	var apply_button: Button = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/ApplyEnemyTuningButton") as Button
	var reset_button: Button = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/ResetEnemyTuningButton") as Button
	var summary_label: Label = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/EnemyTuningSummaryLabel") as Label
	_assert(panel != null, "HUD should include a per-enemy tuning panel")
	_assert(option_button != null, "enemy tuning panel should include enemy selector")
	_assert(hp_spin != null, "enemy tuning panel should include enemy HP SpinBox")
	_assert(damage_spin != null, "enemy tuning panel should include enemy damage SpinBox")
	_assert(windup_spin != null, "enemy tuning panel should include enemy windup SpinBox")
	_assert(recovery_spin != null, "enemy tuning panel should include enemy recovery SpinBox")
	_assert(knockback_spin != null, "enemy tuning panel should include enemy knockback SpinBox")
	_assert(apply_button != null, "enemy tuning panel should include apply button")
	_assert(reset_button != null, "enemy tuning panel should include reset button")
	_assert(summary_label != null, "enemy tuning panel should include summary label")
	if option_button == null:
		return

	_assert(option_button.item_count == 5, "enemy selector should list five P0 enemy types")
	_assert(_option_contains_metadata(option_button, "ash_crawler"), "enemy selector should include ash_crawler")
	_assert(_option_contains_metadata(option_button, "ash_moth"), "enemy selector should include ash_moth")
	_assert(_option_contains_metadata(option_button, "cave_bat"), "enemy selector should include cave_bat")
	_assert(_option_contains_metadata(option_button, "crystal_spider"), "enemy selector should include crystal_spider")
	_assert(_option_contains_metadata(option_button, "grave_gargoyle"), "enemy selector should include grave_gargoyle")

	var state: Dictionary = room.call("get_enemy_runtime_tuning_state") as Dictionary
	_assert(String(state.get("selected_enemy_id", "")) == "ash_crawler", "enemy tuning should default to ash_crawler")
	_assert((state.get("enemy_tuning", {}) as Dictionary).size() == 5, "enemy tuning state should include five enemy entries")


func _verify_direct_enemy_tuning(room: Node) -> void:
	var tuning: Dictionary = {
		"max_hp": 55,
		"attack_damage": 17,
		"attack_windup": 0.81,
		"attack_recovery": 1.09,
		"knockback_force": 205.0,
	}
	var applied: bool = bool(room.call("apply_enemy_runtime_tuning", "ash_moth", tuning))
	_assert(applied, "direct per-enemy tuning should apply to ash_moth")
	_assert_enemy_values(_find_spawned_enemy(room, "ash_moth"), 55, 17, 0.81, 1.09, 205.0, "ash_moth should use direct per-enemy tuning")
	_assert(int(_find_spawned_enemy(room, "ash_crawler").get("max_hp")) == 24, "per-enemy tuning should not change ash_crawler HP")

	var state: Dictionary = room.call("get_enemy_runtime_tuning_state") as Dictionary
	var enemy_tuning: Dictionary = state.get("enemy_tuning", {}) as Dictionary
	var moth_tuning: Dictionary = enemy_tuning.get("ash_moth", {}) as Dictionary
	_assert(bool(moth_tuning.get("override_active", false)), "ash_moth tuning state should mark override active")
	_assert(int(moth_tuning.get("max_hp", -1)) == 55, "ash_moth tuning state should store max HP")


func _verify_ui_enemy_tuning(room: Node) -> void:
	var selected: bool = bool(room.call("select_enemy_runtime_tuning", "grave_gargoyle"))
	_assert(selected, "grave_gargoyle should be selectable for enemy tuning")
	var hp_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyHpSpinBox")
	var damage_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyDamageSpinBox")
	var windup_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyWindupSpinBox")
	var recovery_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyRecoverySpinBox")
	var knockback_spin: SpinBox = _enemy_spinbox(room, "SelectedEnemyKnockbackSpinBox")
	var apply_button: Button = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/ApplyEnemyTuningButton") as Button
	_assert(hp_spin != null and damage_spin != null and windup_spin != null and recovery_spin != null and knockback_spin != null and apply_button != null, "enemy tuning controls should exist for UI apply")
	if hp_spin == null or damage_spin == null or windup_spin == null or recovery_spin == null or knockback_spin == null or apply_button == null:
		return

	hp_spin.value = 70.0
	damage_spin.value = 22.0
	windup_spin.value = 1.18
	recovery_spin.value = 1.31
	knockback_spin.value = 355.0
	apply_button.emit_signal("pressed")

	_assert_enemy_values(_find_spawned_enemy(room, "grave_gargoyle"), 70, 22, 1.18, 1.31, 355.0, "grave_gargoyle should use UI per-enemy tuning")
	var summary_label: Label = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/EnemyTuningSummaryLabel") as Label
	_assert(summary_label != null and summary_label.text.contains("grave_gargoyle") and summary_label.text.contains("HP 70") and summary_label.text.contains("DMG 22"), "enemy tuning summary should show selected enemy values")


func _verify_enemy_reset_keeps_per_enemy_tuning(room: Node) -> void:
	room.call("reset_enemies_for_tuning")
	await process_frame
	await physics_frame
	_assert_enemy_values(_find_spawned_enemy(room, "ash_moth"), 55, 17, 0.81, 1.09, 205.0, "ash_moth per-enemy tuning should persist after enemy reset")
	_assert_enemy_values(_find_spawned_enemy(room, "grave_gargoyle"), 70, 22, 1.18, 1.31, 355.0, "grave_gargoyle per-enemy tuning should persist after enemy reset")

	var reset_button: Button = room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/ResetEnemyTuningButton") as Button
	_assert(reset_button != null, "enemy tuning reset button should exist")
	var selected: bool = bool(room.call("select_enemy_runtime_tuning", "grave_gargoyle"))
	_assert(selected, "grave_gargoyle should be selectable before reset")
	if reset_button != null:
		reset_button.emit_signal("pressed")
	else:
		room.call("reset_enemy_runtime_tuning", "grave_gargoyle")
	await process_frame
	_assert_enemy_values(_find_spawned_enemy(room, "grave_gargoyle"), 48, 16, 0.95, 0.95, 240.0, "grave_gargoyle reset should restore catalog combat tuning")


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


func _enemy_spinbox(room: Node, node_name: String) -> SpinBox:
	return room.get_node_or_null("HUDLayer/HUD/EnemyTuningPanel/%s" % node_name) as SpinBox


func _option_contains_metadata(option_button: OptionButton, enemy_id: String) -> bool:
	for index: int in range(option_button.item_count):
		if String(option_button.get_item_metadata(index)) == enemy_id:
			return true
	return false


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
	if _failures.is_empty():
		print("[P0EnemyTuningPanelSmoke] PASS")
		quit(0)
	else:
		print("[P0EnemyTuningPanelSmoke] FAILURES: %s" % str(_failures))
		quit(1)
