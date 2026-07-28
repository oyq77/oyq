extends SceneTree

const ROOM_SCENE: String = "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0CombatTuningComparisonSmoke] start")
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

	_assert(room.has_method("save_combat_tuning_snapshot"), "room should save current tuning into an A/B slot")
	_assert(room.has_method("apply_combat_tuning_snapshot"), "room should apply an A/B tuning slot")
	_assert(room.has_method("get_combat_tuning_comparison_state"), "room should expose comparison snapshots and metrics")
	_assert(room.has_method("reset_comparison_run_metrics"), "room should reset comparison run metrics")
	if not room.has_method("save_combat_tuning_snapshot") or not room.has_method("apply_combat_tuning_snapshot") or not room.has_method("get_combat_tuning_comparison_state"):
		_finish()
		return

	_verify_comparison_ui(room)
	await _verify_ab_snapshot_workflow(room)
	await _verify_combat_metrics(room)
	_finish()


func _verify_comparison_ui(room: Node) -> void:
	var save_a_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/SaveSnapshotAButton") as Button
	var apply_a_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ApplySnapshotAButton") as Button
	var save_b_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/SaveSnapshotBButton") as Button
	var apply_b_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ApplySnapshotBButton") as Button
	var snapshot_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/SnapshotSummaryLabel") as Label
	var metrics_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ComparisonMetricsLabel") as Label
	_assert(save_a_button != null, "tuning panel should include save snapshot A button")
	_assert(apply_a_button != null, "tuning panel should include apply snapshot A button")
	_assert(save_b_button != null, "tuning panel should include save snapshot B button")
	_assert(apply_b_button != null, "tuning panel should include apply snapshot B button")
	_assert(snapshot_label != null, "tuning panel should include snapshot summary label")
	_assert(metrics_label != null, "tuning panel should include comparison metrics label")


func _verify_ab_snapshot_workflow(room: Node) -> void:
	var snapshot_a: Dictionary = {
		"attack_damage": 14,
		"enemy_hp": 46,
		"hit_stop_duration": 0.09,
		"invulnerability_duration": 0.65,
		"knockback_force": 260.0,
	}
	var snapshot_b: Dictionary = {
		"attack_damage": 34,
		"enemy_hp": 15,
		"hit_stop_duration": 0.03,
		"invulnerability_duration": 0.30,
		"knockback_force": 135.0,
	}

	room.call("apply_runtime_combat_tuning", snapshot_a)
	var save_a_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/SaveSnapshotAButton") as Button
	_assert(save_a_button != null, "save snapshot A button should exist")
	if save_a_button != null:
		save_a_button.emit_signal("pressed")
	else:
		room.call("save_combat_tuning_snapshot", "A")

	room.call("apply_runtime_combat_tuning", snapshot_b)
	var saved_b: bool = bool(room.call("save_combat_tuning_snapshot", "B"))
	_assert(saved_b, "snapshot B should save from runtime tuning")

	var comparison_state: Dictionary = room.call("get_combat_tuning_comparison_state") as Dictionary
	var snapshots: Dictionary = comparison_state.get("snapshots", {}) as Dictionary
	_assert(_slot_has_value(snapshots, "A", "attack_damage", 14), "snapshot A should remember attack damage")
	_assert(_slot_has_value(snapshots, "A", "enemy_hp", 46), "snapshot A should remember enemy HP")
	_assert(_slot_has_value(snapshots, "B", "attack_damage", 34), "snapshot B should remember attack damage")
	_assert(_slot_has_value(snapshots, "B", "enemy_hp", 15), "snapshot B should remember enemy HP")

	var applied_a: bool = bool(room.call("apply_combat_tuning_snapshot", "A"))
	_assert(applied_a, "snapshot A should apply")
	await process_frame
	await physics_frame
	_assert_runtime_values(room, "snapshot_A", 14, 46, 0.09, 0.65, 260.0)
	_verify_spawned_enemy_tuning(room, 46, 260.0)
	_assert(String((room.call("get_combat_tuning_comparison_state") as Dictionary).get("active_slot", "")) == "A", "comparison state should mark slot A active")

	var apply_b_button: Button = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ApplySnapshotBButton") as Button
	_assert(apply_b_button != null, "apply snapshot B button should exist")
	if apply_b_button != null:
		apply_b_button.emit_signal("pressed")
	else:
		room.call("apply_combat_tuning_snapshot", "B")
	await process_frame
	await physics_frame
	_assert_runtime_values(room, "snapshot_B", 34, 15, 0.03, 0.30, 135.0)
	_verify_spawned_enemy_tuning(room, 15, 135.0)
	_assert(String((room.call("get_combat_tuning_comparison_state") as Dictionary).get("active_slot", "")) == "B", "comparison state should mark slot B active")

	var snapshot_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/SnapshotSummaryLabel") as Label
	_assert(snapshot_label != null and snapshot_label.text.contains("A DMG 14") and snapshot_label.text.contains("B DMG 34"), "snapshot summary should show A/B damage values")


func _verify_combat_metrics(room: Node) -> void:
	room.call("reset_comparison_run_metrics")
	await process_frame
	var initial_state: Dictionary = room.call("get_combat_tuning_comparison_state") as Dictionary
	var initial_metrics: Dictionary = initial_state.get("metrics", {}) as Dictionary
	_assert(int(initial_metrics.get("kill_count", -1)) == 0, "metrics should start with zero kills")
	_assert(int(initial_metrics.get("hit_taken_count", -1)) == 0, "metrics should start with zero player hits")
	_assert(is_equal_approx(float(initial_metrics.get("first_kill_time_sec", 99.0)), -1.0), "metrics should start without a first kill time")
	_assert(is_equal_approx(float(initial_metrics.get("clear_time_sec", 99.0)), -1.0), "metrics should start without a clear time")

	var player: Node = room.get_node_or_null("Player")
	var first_enemy: Node = _first_spawned_enemy(room)
	_assert(player != null, "room should contain player for metrics")
	_assert(first_enemy != null, "room should contain an enemy for metrics")
	if player != null and first_enemy != null and first_enemy.has_method("try_contact_damage"):
		first_enemy.call("try_contact_damage", player)
	await process_frame

	var after_hit_metrics: Dictionary = (room.call("get_combat_tuning_comparison_state") as Dictionary).get("metrics", {}) as Dictionary
	_assert(int(after_hit_metrics.get("hit_taken_count", -1)) == 1, "metrics should count player hits taken")

	if first_enemy != null and is_instance_valid(first_enemy) and first_enemy.has_method("receive_hit"):
		first_enemy.call("receive_hit", 999, Vector2.ZERO)
	await process_frame

	var after_first_kill_metrics: Dictionary = (room.call("get_combat_tuning_comparison_state") as Dictionary).get("metrics", {}) as Dictionary
	_assert(int(after_first_kill_metrics.get("kill_count", -1)) == 1, "metrics should count first kill")
	_assert(float(after_first_kill_metrics.get("first_kill_time_sec", -1.0)) >= 0.0, "metrics should record first kill time")

	for enemy: Node in _spawned_enemies(room):
		if enemy != null and is_instance_valid(enemy) and not bool(enemy.get("is_dead")) and enemy.has_method("receive_hit"):
			enemy.call("receive_hit", 999, Vector2.ZERO)
	await process_frame
	await physics_frame

	var clear_metrics: Dictionary = (room.call("get_combat_tuning_comparison_state") as Dictionary).get("metrics", {}) as Dictionary
	_assert(int(clear_metrics.get("kill_count", -1)) == 5, "metrics should count all five kills")
	_assert(float(clear_metrics.get("clear_time_sec", -1.0)) >= float(clear_metrics.get("first_kill_time_sec", 999.0)), "metrics should record clear time after first kill")

	var metrics_label: Label = room.get_node_or_null("HUDLayer/HUD/TuningPanel/ComparisonMetricsLabel") as Label
	_assert(metrics_label != null and metrics_label.text.contains("KILLS 5") and metrics_label.text.contains("HITS 1") and metrics_label.text.contains("CLEAR"), "metrics label should show kills, hits, and clear time")


func _assert_runtime_values(room: Node, expected_preset_id: String, expected_attack: int, expected_hp: int, expected_hit_stop: float, expected_invulnerability: float, expected_knockback: float) -> void:
	var state: Dictionary = room.call("get_runtime_combat_tuning_state") as Dictionary
	_assert(String(state.get("preset_id", "")) == expected_preset_id, "runtime tuning should report expected snapshot preset id")
	_assert(int(state.get("attack_damage", -1)) == expected_attack, "runtime attack damage should match snapshot")
	_assert(int(state.get("enemy_hp", -1)) == expected_hp, "runtime enemy HP should match snapshot")
	_assert(is_equal_approx(float(state.get("hit_stop_duration", -1.0)), expected_hit_stop), "runtime hit-stop should match snapshot")
	_assert(is_equal_approx(float(state.get("invulnerability_duration", -1.0)), expected_invulnerability), "runtime invulnerability should match snapshot")
	_assert(is_equal_approx(float(state.get("knockback_force", -1.0)), expected_knockback), "runtime knockback should match snapshot")


func _verify_spawned_enemy_tuning(room: Node, expected_hp: int, expected_knockback: float) -> void:
	var enemies: Array[Node] = _spawned_enemies(room)
	_assert(enemies.size() == 5, "room should track five spawned enemies")
	for enemy: Node in enemies:
		if enemy == null or not is_instance_valid(enemy):
			continue
		_assert(int(enemy.get("max_hp")) == expected_hp, "snapshot should update enemy max HP")
		_assert(int(enemy.get("current_hp")) == expected_hp, "snapshot should update enemy current HP")
		_assert(is_equal_approx(float(enemy.get("knockback_force")), expected_knockback), "snapshot should update enemy knockback")


func _slot_has_value(snapshots: Dictionary, slot_id: String, key: String, expected_value: Variant) -> bool:
	var snapshot: Dictionary = snapshots.get(slot_id, {}) as Dictionary
	var values: Dictionary = snapshot.get("values", {}) as Dictionary
	if expected_value is float:
		return is_equal_approx(float(values.get(key, -999.0)), float(expected_value))
	return values.get(key, null) == expected_value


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
		print("[P0CombatTuningComparisonSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatTuningComparisonSmoke] FAILURES: %s" % str(_failures))
		quit(1)
