extends SceneTree

const ROOM_SCENE: String = "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0CombatTuningPanelSmoke] start")
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 tuning test room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	_room = room
	root.add_child(room)
	await process_frame
	await physics_frame

	_assert(room.has_method("get_runtime_combat_tuning_state"), "room should expose runtime combat tuning state")
	_assert(room.has_method("apply_runtime_combat_tuning"), "room should apply runtime combat tuning")
	_assert(room.has_method("reset_enemies_for_tuning"), "room should reset enemies without resetting the whole room")
	if not room.has_method("get_runtime_combat_tuning_state") or not room.has_method("apply_runtime_combat_tuning") or not room.has_method("reset_enemies_for_tuning"):
		_finish()
		return

	_verify_panel_nodes(room)
	_verify_runtime_api_updates_combat(room)
	await process_frame
	_verify_spinbox_live_update(room)
	await process_frame
	await _verify_enemy_reset_keeps_tuning(room)
	_finish()


func _verify_panel_nodes(room: Node) -> void:
	var panel: Node = room.get_node_or_null("HUDLayer/HUD/TuningPanel")
	var attack_spin: SpinBox = _spinbox(room, "AttackDamageSpinBox")
	var enemy_hp_spin: SpinBox = _spinbox(room, "EnemyHpSpinBox")
	var hit_stop_spin: SpinBox = _spinbox(room, "HitStopSpinBox")
	var invulnerability_spin: SpinBox = _spinbox(room, "InvulnerabilitySpinBox")
	var knockback_spin: SpinBox = _spinbox(room, "KnockbackSpinBox")
	var reset_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ResetEnemiesButton") as Button
	var summary_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/TuningSummaryLabel") as Label
	_assert(panel != null, "HUD should include a compact tuning panel")
	_assert(attack_spin != null, "tuning panel should include attack damage SpinBox")
	_assert(enemy_hp_spin != null, "tuning panel should include enemy HP SpinBox")
	_assert(hit_stop_spin != null, "tuning panel should include hit-stop SpinBox")
	_assert(invulnerability_spin != null, "tuning panel should include invulnerability SpinBox")
	_assert(knockback_spin != null, "tuning panel should include knockback SpinBox")
	_assert(reset_button != null, "tuning panel should include enemy reset button")
	_assert(summary_label != null, "tuning panel should include summary label")
	if attack_spin == null or enemy_hp_spin == null or hit_stop_spin == null or invulnerability_spin == null or knockback_spin == null:
		return

	var state: Dictionary = room.call("get_runtime_combat_tuning_state") as Dictionary
	_assert(is_equal_approx(attack_spin.value, float(state.get("attack_damage", -1.0))), "attack damage SpinBox should mirror runtime state")
	_assert(is_equal_approx(enemy_hp_spin.value, float(state.get("enemy_hp", -1.0))), "enemy HP SpinBox should mirror runtime state")
	_assert(is_equal_approx(hit_stop_spin.value, float(state.get("hit_stop_duration", -1.0))), "hit-stop SpinBox should mirror runtime state")
	_assert(is_equal_approx(invulnerability_spin.value, float(state.get("invulnerability_duration", -1.0))), "invulnerability SpinBox should mirror runtime state")
	_assert(is_equal_approx(knockback_spin.value, float(state.get("knockback_force", -1.0))), "knockback SpinBox should mirror runtime state")


func _verify_runtime_api_updates_combat(room: Node) -> void:
	var overrides: Dictionary = {
		"attack_damage": 31,
		"enemy_hp": 17,
		"hit_stop_duration": 0.09,
		"invulnerability_duration": 0.42,
		"knockback_force": 180.0,
	}
	room.call("apply_runtime_combat_tuning", overrides)

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "room should still contain player after tuning update")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	var hitbox_manager: Node = player.get_node_or_null("HitboxManager")
	var hurtbox: Node = player.get_node_or_null("Hurtbox")
	_assert(stats != null, "player stats should be available for tuning")
	_assert(hitbox_manager != null, "player hitbox manager should be available for tuning")
	_assert(hurtbox != null, "player hurtbox should be available for tuning")
	if stats == null or hitbox_manager == null or hurtbox == null:
		return

	_assert(int(stats.get("attack_power")) == 31, "runtime attack damage should update player attack power")
	_assert(int(hitbox_manager.get("default_damage")) == 31, "runtime attack damage should update hitbox default damage")
	_assert(is_equal_approx(float(hitbox_manager.get("hit_stop_duration")), 0.09), "runtime hit-stop should update hitbox manager")
	_assert(is_equal_approx(float(hurtbox.get("invulnerability_duration")), 0.42), "runtime invulnerability should update hurtbox")
	_assert(is_equal_approx(float(hurtbox.get("knockback_force")), 180.0), "runtime knockback should update player hurtbox fallback")
	_verify_spawned_enemy_tuning(room, 17, 180.0)

	var summary_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/TuningSummaryLabel") as Label
	_assert(summary_label != null, "summary label should exist after runtime update")
	if summary_label != null:
		_assert(summary_label.text.contains("DMG 31"), "summary label should show attack damage")
		_assert(summary_label.text.contains("HP 17"), "summary label should show enemy HP")


func _verify_spinbox_live_update(room: Node) -> void:
	var attack_spin: SpinBox = _spinbox(room, "AttackDamageSpinBox")
	_assert(attack_spin != null, "attack damage SpinBox should exist for live update")
	if attack_spin == null:
		return

	attack_spin.value = 28.0
	attack_spin.emit_signal("value_changed", 28.0)
	var state: Dictionary = room.call("get_runtime_combat_tuning_state") as Dictionary
	var player: Node = room.get_node_or_null("Player")
	var stats: Resource = null
	if player != null:
		stats = player.get("stats") as Resource
	_assert(int(state.get("attack_damage", -1)) == 28, "SpinBox edits should update runtime tuning state")
	_assert(stats != null and int(stats.get("attack_power")) == 28, "SpinBox edits should update player attack power immediately")


func _verify_enemy_reset_keeps_tuning(room: Node) -> void:
	var first_enemy: Node = _first_spawned_enemy(room)
	_assert(first_enemy != null, "room should have an enemy to defeat before reset")
	if first_enemy != null and first_enemy.has_method("receive_hit"):
		first_enemy.call("receive_hit", 999, Vector2.ZERO)
	await process_frame

	var before_reset: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(before_reset.get("defeated_count", 0)) >= 1, "enemy defeat should be registered before reset")
	_assert(int(before_reset.get("pending_drop_count", 0)) >= 1, "enemy defeat should create a drop before reset")

	var reset_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ResetEnemiesButton") as Button
	_assert(reset_button != null, "enemy reset button should exist for fast tuning")
	if reset_button != null:
		reset_button.emit_signal("pressed")
	else:
		room.call("reset_enemies_for_tuning")
	await process_frame
	await physics_frame

	var after_reset: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(after_reset.get("enemy_count", 0)) == 5, "enemy reset should respawn all five P0 enemies")
	_assert(int(after_reset.get("defeated_count", -1)) == 0, "enemy reset should clear defeated state")
	_assert(int(after_reset.get("pending_drop_count", -1)) == 0, "enemy reset should clear pending drops")
	_assert(not bool(after_reset.get("clear_reward_claimed", true)), "enemy reset should clear room reward state")
	_verify_spawned_enemy_tuning(room, 17, 180.0)

	var state: Dictionary = room.call("get_runtime_combat_tuning_state") as Dictionary
	_assert(int(state.get("enemy_hp", -1)) == 17, "enemy reset should keep tuned enemy HP")
	_assert(is_equal_approx(float(state.get("knockback_force", -1.0)), 180.0), "enemy reset should keep tuned knockback")


func _verify_spawned_enemy_tuning(room: Node, expected_hp: int, expected_knockback: float) -> void:
	var enemies: Array[Node] = _spawned_enemies(room)
	_assert(enemies.size() == 5, "room should track five spawned P0 enemies")
	for enemy: Node in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		_assert(int(enemy.get("max_hp")) == expected_hp, "runtime enemy HP should update max HP")
		_assert(int(enemy.get("current_hp")) == expected_hp, "runtime enemy HP should update current HP")
		_assert(is_equal_approx(float(enemy.get("knockback_force")), expected_knockback), "runtime knockback should update enemies")


func _spawned_enemies(room: Node) -> Array[Node]:
	var raw_enemies: Array = room.get("spawned_enemies") as Array
	var enemies: Array[Node] = []
	for candidate: Variant in raw_enemies:
		var enemy: Node = candidate as Node
		if enemy != null and is_instance_valid(enemy):
			enemies.append(enemy)
	return enemies


func _first_spawned_enemy(room: Node) -> Node:
	var enemies: Array[Node] = _spawned_enemies(room)
	if enemies.is_empty():
		return null
	return enemies[0]


func _spinbox(room: Node, node_name: String) -> SpinBox:
	return room.get_node_or_null("HUDLayer/HUD/TuningPanel/%s" % node_name) as SpinBox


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
		print("[P0CombatTuningPanelSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatTuningPanelSmoke] FAILURES: %s" % str(_failures))
		quit(1)
