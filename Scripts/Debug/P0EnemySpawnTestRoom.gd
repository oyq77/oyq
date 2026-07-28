extends Node2D
class_name P0EnemySpawnTestRoom

signal exit_gate_activated(target_room_id: String)
signal room_progress_changed(room_id: String, progress_state: Dictionary, reason: String)

const PLAYER_SCENE: PackedScene = preload("res://Scenes/Player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://Scenes/Enemies/P0Enemy.tscn")
const EnemyCatalogScript: GDScript = preload("res://Scripts/Enemies/EnemyCatalog.gd")
const P0CombatTuningScript: GDScript = preload("res://Scripts/Combat/P0CombatTuning.gd")
const P0CombatTuningPresetsScript: GDScript = preload("res://Scripts/Combat/P0CombatTuningPresets.gd")
const ENEMY_RUNTIME_TUNING_SAVE_PATH: String = "user://p0_enemy_runtime_tuning.json"
const COMBAT_TUNING_REPORT_EXPORT_PATH: String = "user://p0_combat_tuning_report.json"
const UI_SAFE_MARGIN: float = 24.0
const UI_PLAYTEST_LEFT_WIDTH: float = 438.0
const UI_DEBUG_PANEL_WIDTH: float = 366.0
const UI_BASE_VIEWPORT_SIZE: Vector2 = Vector2(1280.0, 720.0)
const ENTRY_SPAWN_POINTS: Dictionary = {
	"default": Vector2(96.0, 396.0),
	"from_p0_next_room_stub": Vector2(1168.0, 396.0),
}

@export var clear_reward: int = 25
@export var exit_target_room_id: String = "p0_next_room_stub"
@export var boss_gate_target_room_id: String = "p0_boss_001_test"
@export var exit_gate_interaction_radius: float = 96.0
@export var boss_gate_interaction_radius: float = 96.0
@export var soul_pickup_radius: float = 48.0
@export var soul_pickup_arm_delay_sec: float = 0.20

var previous_room_id: String = ""
var entry_reason: String = "initial_load"
var entry_spawn_id: String = "default"
var player_spawn_position: Vector2 = Vector2(96.0, 396.0)
var player: Node
var spawned_enemies: Array[Node] = []
var defeated_enemy_ids: Array[String] = []
var pending_soul_drops: Array[Dictionary] = []
var combat_timeline_events: Array[Dictionary] = []
var clear_reward_claimed: bool = false
var health_bar: ProgressBar
var soul_label: Label
var clear_label: Label
var drop_label: Label
var feel_label: Label
var hurt_label: Label
var exit_gate_label: Label
var boss_gate_label: Label
var respawn_label: Label
var reset_button: Button
var tuning_panel: Panel
var tuning_summary_label: Label
var attack_damage_spinbox: SpinBox
var enemy_hp_spinbox: SpinBox
var hit_stop_spinbox: SpinBox
var invulnerability_spinbox: SpinBox
var knockback_spinbox: SpinBox
var preset_option_button: OptionButton
var apply_preset_button: Button
var save_tuning_button: Button
var load_saved_tuning_button: Button
var persist_status_label: Label
var save_snapshot_a_button: Button
var apply_snapshot_a_button: Button
var save_snapshot_b_button: Button
var apply_snapshot_b_button: Button
var snapshot_summary_label: Label
var comparison_metrics_label: Label
var timeline_metrics_label: Label
var export_tuning_report_button: Button
var export_tuning_report_label: Label
var reset_enemies_button: Button
var enemy_tuning_panel: Panel
var enemy_tuning_option_button: OptionButton
var selected_enemy_hp_spinbox: SpinBox
var selected_enemy_damage_spinbox: SpinBox
var selected_enemy_windup_spinbox: SpinBox
var selected_enemy_recovery_spinbox: SpinBox
var selected_enemy_knockback_spinbox: SpinBox
var apply_enemy_tuning_button: Button
var reset_enemy_tuning_button: Button
var save_enemy_tuning_button: Button
var load_enemy_tuning_button: Button
var enemy_tuning_summary_label: Label
var persist_enemy_tuning_label: Label
var combat_camera: Camera2D
var checkpoint: Area2D
var checkpoint_body: Polygon2D
var soul_drop_root: Node2D
var exit_gate: Area2D
var exit_gate_body: Polygon2D
var boss_gate: Area2D
var boss_gate_body: Polygon2D
var route_guidance_root: Node2D
var exit_gate_guide_arrow: Polygon2D
var boss_gate_guide_arrow: Polygon2D
var hit_slash_particles: CPUParticles2D
var hit_sound: AudioStreamPlayer
var player_hurt_sound: AudioStreamPlayer
var hit_stop_time_left: float = 0.0
var shake_time_left: float = 0.0
var health_bar_shake_time_left: float = 0.0
var runtime_ui_viewport_size: Vector2 = UI_BASE_VIEWPORT_SIZE
var hit_stop_pulse_count: int = 0
var shake_pulse_count: int = 0
var slash_particle_count: int = 0
var hit_sound_count: int = 0
var hurt_stop_pulse_count: int = 0
var hurt_sound_count: int = 0
var health_bar_shake_count: int = 0
var last_hit_confirmed: bool = false
var last_hit_target_id: String = ""
var last_hit_damage: int = 0
var last_hit_position: Vector2 = Vector2.ZERO
var player_hurt_received: bool = false
var last_player_hurt_damage: int = 0
var player_invulnerability_flicker_active: bool = false

var _camera_base_offset: Vector2 = Vector2.ZERO
var _health_bar_base_position: Vector2 = Vector2(24.0, 24.0)
var _hit_stop_previous_time_scale: float = 1.0
var hit_stop_time_scale: float = 0.18
var hit_shake_duration: float = 0.18
var hit_shake_strength: float = 4.0
var health_bar_shake_duration: float = 0.22
var health_bar_shake_strength_x: float = 5.5
var health_bar_shake_strength_y: float = 2.0
var _runtime_combat_tuning: Dictionary = {}
var _runtime_tuning_has_overrides: bool = false
var _is_syncing_tuning_controls: bool = false
var _current_tuning_preset_id: String = "standard"
var _persist_status_text: String = "NO SAVE"
var _combat_tuning_export_status_text: String = "NO EXPORT"
var _comparison_snapshots: Dictionary = {
	"A": {},
	"B": {},
}
var _active_snapshot_slot: String = ""
var _comparison_run_started_at_msec: int = 0
var _first_kill_time_sec: float = -1.0
var _clear_time_sec: float = -1.0
var _comparison_player_hit_count: int = 0
var _selected_enemy_tuning_id: String = "ash_crawler"
var _enemy_runtime_tuning: Dictionary = {}
var _is_syncing_enemy_tuning_controls: bool = false
var _enemy_tuning_persist_status_text: String = "NO SAVE"
var _exit_gate_unlocked: bool = false
var _exit_gate_activated: bool = false
var _boss_gate_unlocked: bool = false
var _boss_gate_activated: bool = false
var _checkpoint_position: Vector2 = Vector2(96.0, 396.0)
var _respawn_count: int = 0
var _last_respawn_reason: String = "initial"
var _pending_respawn: bool = false
var _last_death_position: Vector2 = Vector2.ZERO
var _last_respawn_position: Vector2 = Vector2(96.0, 396.0)
var _soul_drop_sequence: int = 0
var _combat_timeline_sequence: int = 0
var _combat_timeline_started_msec: int = 0
var _debug_hud_expanded: bool = true


func _ready() -> void:
	add_to_group("p0_enemy_spawn_test_room")
	if _combat_timeline_started_msec <= 0 and combat_timeline_events.is_empty():
		_reset_combat_timeline()
	_apply_p0_combat_tuning()
	_initialize_runtime_combat_tuning()
	_initialize_enemy_runtime_tuning()
	_build_room_visuals()
	_build_hit_feel_feedback_nodes()
	_spawn_player()
	_spawn_p0_enemies()
	_rebuild_soul_drop_nodes()
	reset_comparison_run_metrics()
	_build_hud()
	_update_hud()


func _process(delta: float) -> void:
	_process_hit_feel(delta)
	_process_player_hurt_feedback(delta)
	_process_soul_drop_pickups()
	_process_exit_gate_input()
	_update_hud()


func set_entry_context(previous_id: String, reason: String, spawn_id: String = "default") -> void:
	previous_room_id = previous_id
	entry_reason = reason
	entry_spawn_id = _normalize_entry_spawn_id(spawn_id)
	player_spawn_position = _get_entry_spawn_position(entry_spawn_id)
	_set_checkpoint_position(player_spawn_position)
	if player is Node2D:
		(player as Node2D).global_position = player_spawn_position


func get_entry_spawn_state() -> Dictionary:
	return {
		"previous_room_id": previous_room_id,
		"entry_reason": entry_reason,
		"entry_spawn_id": entry_spawn_id,
		"spawn_position": player_spawn_position,
		"available_spawn_ids": _get_entry_spawn_ids(),
	}


func _get_entry_spawn_ids() -> Array[String]:
	var spawn_ids: Array[String] = []
	for spawn_key: Variant in ENTRY_SPAWN_POINTS.keys():
		spawn_ids.append(String(spawn_key))
	spawn_ids.sort()
	return spawn_ids


func _normalize_entry_spawn_id(spawn_id: String) -> String:
	if ENTRY_SPAWN_POINTS.has(spawn_id):
		return spawn_id
	return "default"


func _get_entry_spawn_position(spawn_id: String) -> Vector2:
	var spawn_value: Variant = ENTRY_SPAWN_POINTS.get(spawn_id, ENTRY_SPAWN_POINTS.get("default", Vector2(96.0, 396.0)))
	if spawn_value is Vector2:
		return spawn_value as Vector2
	return Vector2(96.0, 396.0)


func get_room_progress_state() -> Dictionary:
	return {
		"schema_version": 1,
		"room_id": "p0_enemy_spawn_test",
		"defeated_enemy_ids": defeated_enemy_ids.duplicate(),
		"defeated_count": defeated_enemy_ids.size(),
		"pending_soul_drops": pending_soul_drops.duplicate(true),
		"pending_drop_count": pending_soul_drops.size(),
		"clear_reward_claimed": clear_reward_claimed,
		"exit_gate_unlocked": _exit_gate_unlocked,
		"boss_gate_unlocked": _boss_gate_unlocked,
		"checkpoint_spawn_id": entry_spawn_id,
		"respawn_count": _respawn_count,
		"last_respawn_reason": _last_respawn_reason,
		"combat_timeline_state": get_combat_timeline_state(),
	}


func apply_room_progress_state(progress_state: Dictionary) -> void:
	if progress_state.is_empty():
		return

	defeated_enemy_ids.clear()
	var defeated_value: Variant = progress_state.get("defeated_enemy_ids", [])
	if defeated_value is Array:
		var defeated_array: Array = defeated_value as Array
		for defeated_id_value: Variant in defeated_array:
			var defeated_id: String = String(defeated_id_value)
			if not defeated_id.is_empty() and not defeated_enemy_ids.has(defeated_id):
				defeated_enemy_ids.append(defeated_id)

	pending_soul_drops.clear()
	var pending_drops_value: Variant = progress_state.get("pending_soul_drops", [])
	if pending_drops_value is Array:
		var pending_drops_array: Array = pending_drops_value as Array
		for drop_value: Variant in pending_drops_array:
			if drop_value is Dictionary:
				pending_soul_drops.append(_normalize_soul_drop_progress((drop_value as Dictionary).duplicate(true)))

	clear_reward_claimed = bool(progress_state.get("clear_reward_claimed", false))
	_exit_gate_unlocked = bool(progress_state.get("exit_gate_unlocked", clear_reward_claimed))
	_boss_gate_unlocked = bool(progress_state.get("boss_gate_unlocked", clear_reward_claimed))
	if clear_reward_claimed:
		_exit_gate_unlocked = true
		_boss_gate_unlocked = true
	_respawn_count = max(int(progress_state.get("respawn_count", _respawn_count)), 0)
	_last_respawn_reason = String(progress_state.get("last_respawn_reason", _last_respawn_reason))
	_exit_gate_activated = false
	_boss_gate_activated = false
	var combat_timeline_state_value: Variant = progress_state.get("combat_timeline_state", {})
	if combat_timeline_state_value is Dictionary:
		_restore_combat_timeline_state(combat_timeline_state_value as Dictionary)
	_remove_defeated_spawned_enemies()
	_rebuild_soul_drop_nodes()
	_update_exit_gate_visuals()
	_update_boss_gate_visuals()
	_update_route_guidance_visuals()
	_update_hud()


func reset_room_progress_state() -> bool:
	reset_test_room()
	return true


func _exit_tree() -> void:
	if hit_stop_time_left > 0.0:
		Engine.time_scale = _hit_stop_previous_time_scale
	if hit_sound != null:
		hit_sound.stop()
		hit_sound.stream = null
	if player_hurt_sound != null:
		player_hurt_sound.stop()
		player_hurt_sound.stream = null


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.name = "Player"
	(player as Node2D).global_position = player_spawn_position
	add_child(player)
	if player.has_signal("attack_hit_confirmed"):
		player.connect("attack_hit_confirmed", Callable(self, "_on_player_attack_hit_confirmed"))
	if player.has_signal("player_hurt_received"):
		player.connect("player_hurt_received", Callable(self, "_on_player_hurt_received"))
	if player.has_signal("died"):
		player.connect("died", Callable(self, "_on_player_died"))
	_apply_runtime_tuning_to_player()


func _spawn_p0_enemies() -> void:
	var definitions: Array[Dictionary] = EnemyCatalogScript.get_p0_enemy_definitions()
	for definition: Dictionary in definitions:
		var enemy_id: String = String(definition.get("id", ""))
		if defeated_enemy_ids.has(enemy_id):
			continue

		var enemy: Node = ENEMY_SCENE.instantiate()
		if enemy.has_method("configure"):
			enemy.call("configure", definition)
		(enemy as Node2D).global_position = definition.get("spawn_position", Vector2.ZERO) as Vector2
		enemy.name = String(definition.get("display_name", "P0Enemy"))
		enemy.connect("died", Callable(self, "_on_enemy_died").bind(enemy))
		if _runtime_tuning_has_overrides:
			_apply_runtime_tuning_to_enemy(enemy)
		_apply_enemy_runtime_tuning_to_enemy(enemy)
		add_child(enemy)
		spawned_enemies.append(enemy)


func _remove_defeated_spawned_enemies() -> void:
	if spawned_enemies.is_empty():
		return

	var survivors: Array[Node] = []
	for enemy: Node in spawned_enemies:
		if not is_instance_valid(enemy):
			continue

		var enemy_id: String = String(enemy.get("enemy_id"))
		if defeated_enemy_ids.has(enemy_id):
			enemy.queue_free()
		else:
			survivors.append(enemy)
	spawned_enemies = survivors


func _on_enemy_died(enemy_id: String, enemy: Node) -> void:
	if defeated_enemy_ids.has(enemy_id):
		return

	defeated_enemy_ids.append(enemy_id)
	var reward: int = 0
	var drop_position: Vector2 = Vector2.ZERO
	if enemy != null and is_instance_valid(enemy):
		reward = int(enemy.get("soul_reward"))
		drop_position = (enemy as Node2D).global_position

	_record_combat_timeline_event("enemy_defeated", {
		"enemy_id": enemy_id,
		"enemy_name": enemy.name if enemy != null else enemy_id,
		"defeated_count": defeated_enemy_ids.size(),
		"reward": reward,
		"position": _vector2_to_event_data(drop_position),
	})
	_spawn_soul_drop(enemy_id, reward, drop_position)
	_record_enemy_kill_metric()
	_check_room_clear()


func _spawn_soul_drop(enemy_id: String, amount: int, drop_position: Vector2) -> void:
	var node_name: String = _next_soul_drop_node_name(enemy_id)
	var drop: Dictionary = {
		"drop_id": "%s_%03d" % [enemy_id, _soul_drop_sequence],
		"enemy_id": enemy_id,
		"amount": amount,
		"position": drop_position,
		"collected": false,
		"spawned_msec": Time.get_ticks_msec(),
		"spawned_frame": Engine.get_process_frames(),
		"node_name": node_name,
	}
	pending_soul_drops.append(drop)
	_spawn_soul_drop_node(drop)
	_record_combat_timeline_event("soul_drop_spawned", {
		"drop_id": String(drop.get("drop_id", "")),
		"enemy_id": enemy_id,
		"amount": amount,
		"position": _vector2_to_event_data(drop_position),
		"pending_drop_count": pending_soul_drops.size(),
	})


func collect_all_pending_drops(player_node: Node) -> int:
	var stats: Resource = player_node.get("stats") as Resource
	var drop_count: int = pending_soul_drops.size()
	var total: int = 0
	for drop: Dictionary in pending_soul_drops:
		total += int(drop.get("amount", 0))

	pending_soul_drops.clear()
	_clear_soul_drop_nodes()
	if stats != null and stats.has_method("add_soul"):
		stats.call("add_soul", total)

	if drop_count > 0:
		_record_combat_timeline_event("soul_drops_collected", {
			"drop_count": drop_count,
			"amount": total,
			"player_soul": _get_player_soul(player_node),
			"collection_mode": "batch",
		})
	_update_hud()
	_emit_room_progress_changed("drops_collected")
	return total


func _process_soul_drop_pickups() -> void:
	if pending_soul_drops.is_empty():
		return
	if player == null or not is_instance_valid(player) or not (player is Node2D):
		return

	var stats: Resource = player.get("stats") as Resource
	if stats == null or not stats.has_method("add_soul"):
		return

	var current_frame: int = Engine.get_process_frames()
	var player_position: Vector2 = (player as Node2D).global_position
	var survivors: Array[Dictionary] = []
	var collected_total: int = 0
	var collected_drop_count: int = 0
	var collected_any: bool = false
	for drop: Dictionary in pending_soul_drops:
		if bool(drop.get("collected", false)):
			_remove_soul_drop_node(drop)
			collected_drop_count += 1
			collected_any = true
			continue

		var spawned_frame: int = int(drop.get("spawned_frame", current_frame))
		var drop_age_frames: int = current_frame - spawned_frame
		var drop_position: Vector2 = drop.get("position", Vector2.ZERO) as Vector2
		if drop_age_frames >= _soul_pickup_arm_delay_frames() and player_position.distance_to(drop_position) <= soul_pickup_radius:
			collected_total += int(drop.get("amount", 0))
			_remove_soul_drop_node(drop)
			collected_drop_count += 1
			collected_any = true
		else:
			survivors.append(drop)

	if not collected_any:
		return

	pending_soul_drops = survivors
	if collected_total > 0:
		stats.call("add_soul", collected_total)
	if collected_drop_count > 0:
		_record_combat_timeline_event("soul_drops_collected", {
			"drop_count": collected_drop_count,
			"amount": collected_total,
			"player_soul": _get_player_soul(player),
			"collection_mode": "auto",
		})
	_update_hud()
	_emit_room_progress_changed("drops_picked_up")


func _normalize_soul_drop_progress(drop: Dictionary) -> Dictionary:
	var enemy_id: String = String(drop.get("enemy_id", "unknown"))
	if not drop.has("node_name") or String(drop.get("node_name", "")).is_empty():
		drop["node_name"] = _next_soul_drop_node_name(enemy_id)
	if not drop.has("drop_id") or String(drop.get("drop_id", "")).is_empty():
		drop["drop_id"] = String(drop.get("node_name", ""))
	if not drop.has("spawned_msec"):
		drop["spawned_msec"] = Time.get_ticks_msec()
	if not drop.has("spawned_frame"):
		drop["spawned_frame"] = Engine.get_process_frames()
	if not drop.has("collected"):
		drop["collected"] = false
	var position_value: Variant = drop.get("position", Vector2.ZERO)
	if position_value is Dictionary:
		var position_data: Dictionary = position_value as Dictionary
		drop["position"] = Vector2(float(position_data.get("x", 0.0)), float(position_data.get("y", 0.0)))
	elif not position_value is Vector2:
		drop["position"] = Vector2.ZERO
	return drop


func _next_soul_drop_node_name(enemy_id: String) -> String:
	_soul_drop_sequence += 1
	return "SoulDrop_%s_%03d" % [enemy_id, _soul_drop_sequence]


func _soul_pickup_arm_delay_frames() -> int:
	return max(1, ceili(soul_pickup_arm_delay_sec * 60.0))


func _rebuild_soul_drop_nodes() -> void:
	_clear_soul_drop_nodes()
	for drop: Dictionary in pending_soul_drops:
		if not bool(drop.get("collected", false)):
			_spawn_soul_drop_node(drop)


func _spawn_soul_drop_node(drop: Dictionary) -> void:
	if soul_drop_root == null:
		return

	var node_name: String = String(drop.get("node_name", ""))
	if node_name.is_empty():
		return
	if soul_drop_root.get_node_or_null(node_name) != null:
		return

	var drop_area: Area2D = Area2D.new()
	drop_area.name = node_name
	drop_area.global_position = drop.get("position", Vector2.ZERO) as Vector2
	drop_area.add_to_group("p0_soul_drop")
	soul_drop_root.add_child(drop_area)

	var drop_shape: CollisionShape2D = CollisionShape2D.new()
	drop_shape.name = "PickupCollision"
	var circle_shape: CircleShape2D = CircleShape2D.new()
	circle_shape.radius = soul_pickup_radius
	drop_shape.shape = circle_shape
	drop_area.add_child(drop_shape)

	var shard: Polygon2D = Polygon2D.new()
	shard.name = "SoulShard"
	shard.polygon = PackedVector2Array([
		Vector2(0.0, -14.0),
		Vector2(10.0, -2.0),
		Vector2(6.0, 13.0),
		Vector2(-7.0, 12.0),
		Vector2(-11.0, -3.0),
	])
	shard.color = Color(0.32, 0.68, 0.92, 0.88)
	drop_area.add_child(shard)

	var core: Polygon2D = Polygon2D.new()
	core.name = "SoulCore"
	core.polygon = PackedVector2Array([
		Vector2(0.0, -6.0),
		Vector2(5.0, -1.0),
		Vector2(2.0, 6.0),
		Vector2(-4.0, 5.0),
		Vector2(-5.0, -1.0),
	])
	core.color = Color(0.85, 0.95, 1.0, 0.95)
	core.z_index = 1
	drop_area.add_child(core)


func _remove_soul_drop_node(drop: Dictionary) -> void:
	if soul_drop_root == null:
		return
	var node_name: String = String(drop.get("node_name", ""))
	if node_name.is_empty():
		return
	var drop_node: Node = soul_drop_root.get_node_or_null(node_name)
	if drop_node != null:
		drop_node.queue_free()


func _clear_soul_drop_nodes() -> void:
	if soul_drop_root == null:
		return
	for child: Node in soul_drop_root.get_children():
		child.queue_free()


func reset_test_room() -> void:
	for enemy: Node in spawned_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()

	spawned_enemies.clear()
	defeated_enemy_ids.clear()
	pending_soul_drops.clear()
	_reset_combat_timeline()
	_clear_soul_drop_nodes()
	clear_reward_claimed = false
	_exit_gate_unlocked = false
	_exit_gate_activated = false
	_boss_gate_unlocked = false
	_boss_gate_activated = false
	_reset_respawn_state()
	_reset_hit_feel_feedback()
	reset_comparison_run_metrics()
	if player != null and is_instance_valid(player):
		if player.has_method("respawn_at"):
			player.call("respawn_at", player_spawn_position)
		var player_stats: Resource = player.get("stats") as Resource
		if player_stats != null:
			player_stats.call("reset_combat_state")
		_apply_runtime_tuning_to_player()
	_spawn_p0_enemies()
	_update_exit_gate_visuals()
	_update_boss_gate_visuals()
	_update_route_guidance_visuals()
	_update_hud()


func reset_enemies_for_tuning() -> void:
	for enemy: Node in spawned_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()

	spawned_enemies.clear()
	defeated_enemy_ids.clear()
	pending_soul_drops.clear()
	_reset_combat_timeline()
	_clear_soul_drop_nodes()
	clear_reward_claimed = false
	_exit_gate_unlocked = false
	_exit_gate_activated = false
	_boss_gate_unlocked = false
	_boss_gate_activated = false
	_reset_hit_feel_feedback()
	reset_comparison_run_metrics()
	_spawn_p0_enemies()
	_update_exit_gate_visuals()
	_update_boss_gate_visuals()
	_update_route_guidance_visuals()
	_update_hud()


func _check_room_clear() -> void:
	if clear_reward_claimed:
		return

	var expected_count: int = EnemyCatalogScript.get_p0_enemy_definitions().size()
	if defeated_enemy_ids.size() < expected_count:
		return

	clear_reward_claimed = true
	_record_room_clear_metric()
	if player != null:
		var player_stats: Resource = player.get("stats") as Resource
		if player_stats != null:
			player_stats.call("add_soul", clear_reward)
	_record_combat_timeline_event("clear_reward_claimed", {
		"amount": clear_reward,
		"defeated_count": defeated_enemy_ids.size(),
		"player_soul": _get_player_soul(player),
	})
	_unlock_exit_gate()
	_unlock_boss_gate()
	_update_hud()
	_emit_room_progress_changed("room_cleared")


func _unlock_exit_gate() -> void:
	_exit_gate_unlocked = true
	_exit_gate_activated = false
	_record_combat_timeline_event("exit_unlocked", {
		"target_room_id": exit_target_room_id,
		"defeated_count": defeated_enemy_ids.size(),
	})
	_update_exit_gate_visuals()
	_update_route_guidance_visuals()


func _unlock_boss_gate() -> void:
	_boss_gate_unlocked = true
	_boss_gate_activated = false
	_record_combat_timeline_event("boss_gate_unlocked", {
		"target_room_id": boss_gate_target_room_id,
		"defeated_count": defeated_enemy_ids.size(),
	})
	_update_boss_gate_visuals()
	_update_route_guidance_visuals()


func _emit_room_progress_changed(progress_reason: String) -> void:
	room_progress_changed.emit("p0_enemy_spawn_test", get_room_progress_state(), progress_reason)


func get_respawn_debug_state() -> Dictionary:
	return {
		"checkpoint_position": _checkpoint_position,
		"respawn_count": _respawn_count,
		"last_respawn_reason": _last_respawn_reason,
		"pending_respawn": _pending_respawn,
		"last_death_position": _last_death_position,
		"last_respawn_position": _last_respawn_position,
	}


func get_combat_loop_state() -> Dictionary:
	var player_soul: int = 0
	if player != null:
		var player_stats: Resource = player.get("stats") as Resource
		if player_stats != null:
			player_soul = int(player_stats.get("soul"))

	return {
		"enemy_count": spawned_enemies.size(),
		"defeated_count": defeated_enemy_ids.size(),
		"pending_drop_count": pending_soul_drops.size(),
		"clear_reward": clear_reward,
		"clear_reward_claimed": clear_reward_claimed,
		"boss_gate_unlocked": _boss_gate_unlocked,
		"boss_gate_activated": _boss_gate_activated,
		"player_soul": player_soul,
	}


func get_soul_drop_debug_state() -> Dictionary:
	var drop_node_names: Array[String] = []
	if soul_drop_root != null:
		for child: Node in soul_drop_root.get_children():
			drop_node_names.append(child.name)

	var first_drop_position: Vector2 = Vector2.ZERO
	if not pending_soul_drops.is_empty():
		var first_drop: Dictionary = pending_soul_drops[0]
		first_drop_position = first_drop.get("position", Vector2.ZERO) as Vector2

	return {
		"pending_drop_count": pending_soul_drops.size(),
		"visible_drop_count": drop_node_names.size(),
		"pickup_radius": soul_pickup_radius,
		"pickup_arm_delay": soul_pickup_arm_delay_sec,
		"first_drop_position": first_drop_position,
		"drop_node_names": drop_node_names,
	}


func get_combat_timeline_state() -> Dictionary:
	var derived_metrics: Dictionary = _build_combat_timeline_metrics()
	return {
		"schema_version": 1,
		"room_id": "p0_enemy_spawn_test",
		"started_at_msec": _combat_timeline_started_msec,
		"event_count": combat_timeline_events.size(),
		"events": combat_timeline_events.duplicate(true),
		"derived_metrics": derived_metrics,
	}


func _build_combat_timeline_metrics() -> Dictionary:
	var metrics: Dictionary = {
		"event_count": combat_timeline_events.size(),
		"player_hit_count": 0,
		"enemy_defeat_count": 0,
		"drop_spawn_count": 0,
		"drop_collection_count": 0,
		"clear_reward_count": 0,
		"exit_unlock_count": 0,
		"first_event_type": "",
		"last_event_type": "",
		"first_player_hit_msec": -1,
		"first_enemy_defeat_msec": -1,
		"clear_reward_msec": -1,
		"exit_unlock_msec": -1,
		"drop_collection_msec": -1,
		"time_to_first_defeat_after_hit_msec": -1,
		"drop_collection_after_exit_unlock_msec": -1,
		"timeline_complete": false,
	}
	var first_player_hit_msec: int = -1
	var first_enemy_defeat_msec: int = -1
	var clear_reward_msec: int = -1
	var exit_unlock_msec: int = -1
	var drop_collection_msec: int = -1
	for event: Dictionary in combat_timeline_events:
		var event_type: String = String(event.get("event_type", ""))
		var elapsed_msec: int = int(event.get("elapsed_msec", -1))
		if String(metrics.get("first_event_type", "")).is_empty():
			metrics["first_event_type"] = event_type
		metrics["last_event_type"] = event_type
		match event_type:
			"player_hit":
				metrics["player_hit_count"] = int(metrics.get("player_hit_count", 0)) + 1
				if first_player_hit_msec < 0:
					first_player_hit_msec = elapsed_msec
			"enemy_defeated":
				metrics["enemy_defeat_count"] = int(metrics.get("enemy_defeat_count", 0)) + 1
				if first_enemy_defeat_msec < 0:
					first_enemy_defeat_msec = elapsed_msec
			"soul_drop_spawned":
				metrics["drop_spawn_count"] = int(metrics.get("drop_spawn_count", 0)) + 1
			"soul_drops_collected":
				metrics["drop_collection_count"] = int(metrics.get("drop_collection_count", 0)) + 1
				if drop_collection_msec < 0:
					drop_collection_msec = elapsed_msec
			"clear_reward_claimed":
				metrics["clear_reward_count"] = int(metrics.get("clear_reward_count", 0)) + 1
				if clear_reward_msec < 0:
					clear_reward_msec = elapsed_msec
			"exit_unlocked":
				metrics["exit_unlock_count"] = int(metrics.get("exit_unlock_count", 0)) + 1
				if exit_unlock_msec < 0:
					exit_unlock_msec = elapsed_msec

	metrics["first_player_hit_msec"] = first_player_hit_msec
	metrics["first_enemy_defeat_msec"] = first_enemy_defeat_msec
	metrics["clear_reward_msec"] = clear_reward_msec
	metrics["exit_unlock_msec"] = exit_unlock_msec
	metrics["drop_collection_msec"] = drop_collection_msec
	if first_player_hit_msec >= 0 and first_enemy_defeat_msec >= 0:
		metrics["time_to_first_defeat_after_hit_msec"] = first_enemy_defeat_msec - first_player_hit_msec
	if exit_unlock_msec >= 0 and drop_collection_msec >= 0:
		metrics["drop_collection_after_exit_unlock_msec"] = drop_collection_msec - exit_unlock_msec
	metrics["timeline_complete"] = (
		int(metrics.get("player_hit_count", 0)) > 0
		and int(metrics.get("enemy_defeat_count", 0)) > 0
		and int(metrics.get("drop_spawn_count", 0)) > 0
		and int(metrics.get("drop_collection_count", 0)) > 0
		and int(metrics.get("clear_reward_count", 0)) > 0
		and int(metrics.get("exit_unlock_count", 0)) > 0
	)
	return metrics


func _build_combat_timeline_summary_text(metrics: Dictionary) -> String:
	if metrics.is_empty():
		return "TIMELINE COMPLETE NO | FIRST HIT -- | FIRST KILL -- | CLEAR -- | EXIT -- | PICKUP --"
	return "TIMELINE COMPLETE %s | FIRST HIT %s | FIRST KILL %s | CLEAR %s | EXIT %s | PICKUP %s" % [
		"YES" if bool(metrics.get("timeline_complete", false)) else "NO",
		_timeline_metric_value_text(metrics.get("first_player_hit_msec", -1)),
		_timeline_metric_value_text(metrics.get("first_enemy_defeat_msec", -1)),
		_timeline_metric_value_text(metrics.get("clear_reward_msec", -1)),
		_timeline_metric_value_text(metrics.get("exit_unlock_msec", -1)),
		_timeline_metric_value_text(metrics.get("drop_collection_msec", -1)),
	]


func _timeline_metric_value_text(value: Variant) -> String:
	var metric_value: int = int(value)
	if metric_value < 0:
		return "--"
	return "%.0fMS" % float(metric_value)


func _update_timeline_metrics_label() -> void:
	if timeline_metrics_label == null:
		return
	var timeline_state: Dictionary = get_combat_timeline_state()
	var metrics: Dictionary = timeline_state.get("derived_metrics", {}) as Dictionary
	timeline_metrics_label.text = _build_combat_timeline_summary_text(metrics)


func _reset_combat_timeline() -> void:
	combat_timeline_events.clear()
	_combat_timeline_sequence = 0
	_combat_timeline_started_msec = Time.get_ticks_msec()


func _restore_combat_timeline_state(timeline_state: Dictionary) -> void:
	combat_timeline_events.clear()
	_combat_timeline_sequence = 0
	_combat_timeline_started_msec = int(timeline_state.get("started_at_msec", 0))
	var raw_events: Array = timeline_state.get("events", []) as Array
	for event_value: Variant in raw_events:
		if not event_value is Dictionary:
			continue
		var event: Dictionary = (event_value as Dictionary).duplicate(true)
		combat_timeline_events.append(event)
		_combat_timeline_sequence = max(_combat_timeline_sequence, int(event.get("sequence", 0)))
	if _combat_timeline_started_msec <= 0:
		_combat_timeline_started_msec = Time.get_ticks_msec()


func _record_combat_timeline_event(event_type: String, details: Dictionary = {}) -> Dictionary:
	if event_type.is_empty():
		return {}
	if _combat_timeline_started_msec <= 0:
		_combat_timeline_started_msec = Time.get_ticks_msec()

	_combat_timeline_sequence += 1
	var now_msec: int = Time.get_ticks_msec()
	var event: Dictionary = {
		"sequence": _combat_timeline_sequence,
		"event_type": event_type,
		"room_id": "p0_enemy_spawn_test",
		"elapsed_msec": max(now_msec - _combat_timeline_started_msec, 0),
		"frame": Engine.get_process_frames(),
	}
	for key: Variant in details.keys():
		event[String(key)] = details[key]
	combat_timeline_events.append(event)
	return event


func _vector2_to_event_data(value: Vector2) -> Dictionary:
	return {
		"x": value.x,
		"y": value.y,
	}


func _nearest_enemy_id_to_position(source_position: Vector2) -> String:
	var nearest_id: String = ""
	var nearest_distance: float = INF
	for enemy: Node in spawned_enemies:
		if enemy == null or not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var distance: float = (enemy as Node2D).global_position.distance_to(source_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_id = String(enemy.get("enemy_id"))
	return nearest_id


func _get_player_soul(player_node: Node = null) -> int:
	var checked_player: Node = player_node
	if checked_player == null:
		checked_player = player
	if checked_player == null:
		return 0
	var stats: Resource = checked_player.get("stats") as Resource
	if stats == null:
		return 0
	return int(stats.get("soul"))


func _get_player_current_hp(player_node: Node = null) -> int:
	var checked_player: Node = player_node
	if checked_player == null:
		checked_player = player
	if checked_player == null:
		return 0
	var stats: Resource = checked_player.get("stats") as Resource
	if stats == null:
		return 0
	return int(stats.get("current_hp"))


func set_debug_hud_expanded(expanded: bool) -> bool:
	_debug_hud_expanded = expanded
	_update_debug_hud_visibility()
	return _debug_hud_expanded


func get_debug_hud_state() -> Dictionary:
	var visible_count: int = 0
	if tuning_panel != null and tuning_panel.visible:
		visible_count += 1
	if enemy_tuning_panel != null and enemy_tuning_panel.visible:
		visible_count += 1
	return {
		"expanded": _debug_hud_expanded,
		"visible_count": visible_count,
		"tuning_panel_visible": tuning_panel != null and tuning_panel.visible,
		"enemy_tuning_panel_visible": enemy_tuning_panel != null and enemy_tuning_panel.visible,
	}


func apply_runtime_ui_layout(viewport_size: Vector2 = Vector2.ZERO) -> Dictionary:
	runtime_ui_viewport_size = _sanitize_runtime_ui_viewport_size(viewport_size)
	_apply_runtime_ui_layout()
	return get_runtime_ui_layout_state()


func get_runtime_ui_layout_state() -> Dictionary:
	var rects: Dictionary = {}
	var combat_hud_rect: Rect2 = _get_combat_hud_rect()
	if combat_hud_rect.size.x > 0.0 and combat_hud_rect.size.y > 0.0:
		rects["combat_hud"] = combat_hud_rect
	_add_visible_runtime_ui_rect(rects, "tuning_panel", tuning_panel)
	_add_visible_runtime_ui_rect(rects, "enemy_tuning_panel", enemy_tuning_panel)
	return {
		"viewport_size": runtime_ui_viewport_size,
		"top_level_rects": rects,
	}


func get_exit_gate_state() -> Dictionary:
	var gate_position: Vector2 = Vector2.ZERO
	if exit_gate != null:
		gate_position = exit_gate.global_position

	return {
		"unlocked": _exit_gate_unlocked,
		"activated": _exit_gate_activated,
		"target_room_id": exit_target_room_id,
		"interaction_radius": exit_gate_interaction_radius,
		"player_in_range": _is_actor_inside_exit_gate_range(player),
		"position": gate_position,
	}


func attempt_exit_gate(actor: Node = null) -> bool:
	if _exit_gate_activated:
		_update_exit_gate_visuals()
		return false
	if not _exit_gate_unlocked:
		_update_exit_gate_visuals()
		return false
	if not _is_actor_inside_exit_gate_range(actor):
		_update_exit_gate_visuals()
		return false

	_exit_gate_activated = true
	_record_combat_timeline_event("exit_activated", {
		"target_room_id": exit_target_room_id,
		"player_in_range": true,
	})
	_update_exit_gate_visuals()
	_update_route_guidance_visuals()
	exit_gate_activated.emit(exit_target_room_id)
	return true


func handle_exit_gate_interact() -> bool:
	return attempt_exit_gate(player)


func get_boss_gate_state() -> Dictionary:
	var gate_position: Vector2 = Vector2.ZERO
	if boss_gate != null:
		gate_position = boss_gate.global_position

	return {
		"unlocked": _boss_gate_unlocked,
		"activated": _boss_gate_activated,
		"target_room_id": boss_gate_target_room_id,
		"interaction_radius": boss_gate_interaction_radius,
		"player_in_range": _is_actor_inside_boss_gate_range(player),
		"position": gate_position,
	}


func get_route_guidance_state() -> Dictionary:
	var targets: Array[Dictionary] = []
	if _boss_gate_unlocked and not _boss_gate_activated:
		targets.append(_build_route_guidance_target(
			"boss_gate",
			"Boss Gate",
			boss_gate,
			"RouteGuidance/BossGateGuideArrow",
			boss_gate_target_room_id,
			_is_actor_inside_boss_gate_range(player),
			1
		))
	if _exit_gate_unlocked and not _exit_gate_activated:
		targets.append(_build_route_guidance_target(
			"exit_gate",
			"Exit Gate",
			exit_gate,
			"RouteGuidance/ExitGateGuideArrow",
			exit_target_room_id,
			_is_actor_inside_exit_gate_range(player),
			2
		))
	var active: bool = not targets.is_empty()
	var status_text: String = "GUIDANCE ACTIVE" if active else "GUIDANCE LOCKED"
	if clear_reward_claimed and not active:
		status_text = "GUIDANCE COMPLETE"
	return {
		"schema_version": 1,
		"status_text": status_text,
		"active": active,
		"target_count": targets.size(),
		"targets": targets,
		"clear_reward_claimed": clear_reward_claimed,
		"boss_gate_unlocked": _boss_gate_unlocked,
		"exit_gate_unlocked": _exit_gate_unlocked,
		"boss_gate_activated": _boss_gate_activated,
		"exit_gate_activated": _exit_gate_activated,
	}


func _build_route_guidance_target(
		target_id: String,
		label_text: String,
		gate: Area2D,
		arrow_node_path: String,
		target_room_id: String,
		player_in_range: bool,
		priority: int
) -> Dictionary:
	var target_position: Vector2 = Vector2.ZERO
	if gate != null:
		target_position = gate.global_position
	var player_position: Vector2 = Vector2.ZERO
	if player is Node2D:
		player_position = (player as Node2D).global_position
	return {
		"id": target_id,
		"label": label_text,
		"unlocked": true,
		"activated": false,
		"priority": priority,
		"target_room_id": target_room_id,
		"node_path": arrow_node_path,
		"position": target_position,
		"player_in_range": player_in_range,
		"distance_to_player": player_position.distance_to(target_position),
	}


func attempt_boss_gate(actor: Node = null) -> bool:
	if _boss_gate_activated:
		_update_boss_gate_visuals()
		return false
	if not _boss_gate_unlocked:
		_update_boss_gate_visuals()
		return false
	if not _is_actor_inside_boss_gate_range(actor):
		_update_boss_gate_visuals()
		return false

	_boss_gate_activated = true
	_record_combat_timeline_event("boss_gate_activated", {
		"target_room_id": boss_gate_target_room_id,
		"player_in_range": true,
	})
	_update_boss_gate_visuals()
	_update_route_guidance_visuals()
	exit_gate_activated.emit(boss_gate_target_room_id)
	return true


func handle_boss_gate_interact() -> bool:
	return attempt_boss_gate(player)


func get_combat_tuning_state() -> Dictionary:
	return {
		"hit_stop_time_scale": hit_stop_time_scale,
		"hit_shake_duration": hit_shake_duration,
		"hit_shake_strength": hit_shake_strength,
		"health_bar_shake_duration": health_bar_shake_duration,
		"health_bar_shake_strength_x": health_bar_shake_strength_x,
		"health_bar_shake_strength_y": health_bar_shake_strength_y,
	}


func get_runtime_combat_tuning_state() -> Dictionary:
	var state: Dictionary = _runtime_combat_tuning.duplicate(true)
	state["overrides_active"] = _runtime_tuning_has_overrides
	state["preset_id"] = _current_tuning_preset_id
	state["save_path"] = get_runtime_tuning_save_path()
	state["persist_status"] = _persist_status_text
	return state


func get_available_combat_tuning_presets() -> Array[Dictionary]:
	return P0CombatTuningPresetsScript.get_preset_entries()


func get_runtime_tuning_save_path() -> String:
	return String(P0CombatTuningPresetsScript.get_save_path())


func get_combat_tuning_export_path() -> String:
	return COMBAT_TUNING_REPORT_EXPORT_PATH


func export_combat_tuning_report() -> bool:
	var file: FileAccess = FileAccess.open(get_combat_tuning_export_path(), FileAccess.WRITE)
	if file == null:
		_combat_tuning_export_status_text = "EXPORT FAIL"
		_update_combat_tuning_export_status_label()
		return false

	var payload: Dictionary = {
		"schema_version": 1,
		"export_path": get_combat_tuning_export_path(),
		"exported_at_msec": Time.get_ticks_msec(),
		"runtime_tuning": get_runtime_combat_tuning_state(),
		"enemy_runtime_tuning": get_enemy_runtime_tuning_state(),
		"comparison": get_combat_tuning_comparison_state(),
	}
	file.store_string(JSON.stringify(payload, "\t"))
	_combat_tuning_export_status_text = "EXPORTED"
	_update_combat_tuning_export_status_label()
	return true


func apply_combat_tuning_preset(preset_id: String) -> bool:
	var preset_values: Dictionary = P0CombatTuningPresetsScript.get_preset_values(preset_id)
	if preset_values.is_empty():
		_persist_status_text = "UNKNOWN PRESET"
		_update_persist_status_label()
		return false

	preset_values["preset_id"] = preset_id
	apply_runtime_combat_tuning(preset_values)
	_select_preset_option(preset_id)
	_persist_status_text = "PRESET %s" % P0CombatTuningPresetsScript.get_preset_display_name(preset_id)
	_update_persist_status_label()
	return true


func save_runtime_combat_tuning() -> bool:
	var saved: bool = bool(P0CombatTuningPresetsScript.save_runtime_tuning(_runtime_combat_tuning, _current_tuning_preset_id))
	_persist_status_text = "SAVED" if saved else "SAVE FAIL"
	_update_persist_status_label()
	_update_tuning_summary_label()
	return saved


func load_saved_runtime_combat_tuning() -> bool:
	var loaded_values: Dictionary = P0CombatTuningPresetsScript.load_runtime_tuning()
	if loaded_values.is_empty():
		_persist_status_text = "NO SAVE"
		_update_persist_status_label()
		return false

	apply_runtime_combat_tuning(loaded_values)
	_persist_status_text = "LOADED"
	_update_persist_status_label()
	_update_tuning_summary_label()
	return true


func save_combat_tuning_snapshot(slot_id: String) -> bool:
	var normalized_slot: String = _normalize_snapshot_slot(slot_id)
	if normalized_slot.is_empty():
		_update_snapshot_summary_label()
		return false

	_comparison_snapshots[normalized_slot] = {
		"slot_id": normalized_slot,
		"source_preset_id": _current_tuning_preset_id,
		"values": _runtime_combat_tuning.duplicate(true),
		"saved_at_msec": Time.get_ticks_msec(),
	}
	_update_snapshot_summary_label()
	return true


func apply_combat_tuning_snapshot(slot_id: String) -> bool:
	var normalized_slot: String = _normalize_snapshot_slot(slot_id)
	if normalized_slot.is_empty():
		_update_snapshot_summary_label()
		return false

	var snapshot: Dictionary = _comparison_snapshots.get(normalized_slot, {}) as Dictionary
	var values: Dictionary = snapshot.get("values", {}) as Dictionary
	if values.is_empty():
		_update_snapshot_summary_label()
		return false

	var tuning_values: Dictionary = values.duplicate(true)
	tuning_values["preset_id"] = "snapshot_%s" % normalized_slot
	tuning_values["snapshot_slot"] = normalized_slot
	apply_runtime_combat_tuning(tuning_values)
	_active_snapshot_slot = normalized_slot
	reset_test_room()
	_update_snapshot_summary_label()
	_update_comparison_metrics_label()
	return true


func get_combat_tuning_comparison_state() -> Dictionary:
	return {
		"active_slot": _active_snapshot_slot,
		"snapshots": _comparison_snapshots.duplicate(true),
		"metrics": _build_comparison_metrics_state(),
	}


func get_enemy_runtime_tuning_state() -> Dictionary:
	var enemy_ids: Array[String] = []
	for enemy_id: Variant in _enemy_runtime_tuning.keys():
		enemy_ids.append(String(enemy_id))
	enemy_ids.sort()
	return {
		"selected_enemy_id": _selected_enemy_tuning_id,
		"enemy_ids": enemy_ids,
		"enemy_tuning": _enemy_runtime_tuning.duplicate(true),
	}


func get_enemy_runtime_tuning_save_path() -> String:
	return ENEMY_RUNTIME_TUNING_SAVE_PATH


func save_enemy_runtime_tuning() -> bool:
	var file: FileAccess = FileAccess.open(get_enemy_runtime_tuning_save_path(), FileAccess.WRITE)
	if file == null:
		_enemy_tuning_persist_status_text = "SAVE FAIL"
		_update_enemy_tuning_persist_status_label()
		return false

	var payload: Dictionary = {
		"schema_version": 1,
		"selected_enemy_id": _selected_enemy_tuning_id,
		"enemy_tuning": _serialize_enemy_runtime_tuning(),
	}
	file.store_string(JSON.stringify(payload, "\t"))
	_enemy_tuning_persist_status_text = "SAVED"
	_update_enemy_tuning_persist_status_label()
	_update_enemy_tuning_summary_label()
	return true


func load_enemy_runtime_tuning() -> bool:
	var save_path: String = get_enemy_runtime_tuning_save_path()
	if not FileAccess.file_exists(save_path):
		_enemy_tuning_persist_status_text = "NO SAVE"
		_update_enemy_tuning_persist_status_label()
		return false

	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		_enemy_tuning_persist_status_text = "LOAD FAIL"
		_update_enemy_tuning_persist_status_label()
		return false

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		_enemy_tuning_persist_status_text = "BAD SAVE"
		_update_enemy_tuning_persist_status_label()
		return false

	var payload: Dictionary = parsed as Dictionary
	var raw_tuning_variant: Variant = payload.get("enemy_tuning", {})
	if not raw_tuning_variant is Dictionary:
		_enemy_tuning_persist_status_text = "BAD SAVE"
		_update_enemy_tuning_persist_status_label()
		return false

	var raw_tuning: Dictionary = raw_tuning_variant as Dictionary
	var restored_count: int = 0
	for raw_enemy_id: Variant in raw_tuning.keys():
		var enemy_id: String = String(raw_enemy_id)
		if not _enemy_runtime_tuning.has(enemy_id):
			continue

		var raw_entry_variant: Variant = raw_tuning.get(raw_enemy_id, {})
		if not raw_entry_variant is Dictionary:
			continue

		var current_entry: Dictionary = _enemy_runtime_tuning.get(enemy_id, {}) as Dictionary
		var loaded_entry: Dictionary = raw_entry_variant as Dictionary
		var sanitized: Dictionary = _sanitize_enemy_tuning_values(loaded_entry, current_entry)
		sanitized["display_name"] = String(current_entry.get("display_name", enemy_id))
		sanitized["base_values"] = (current_entry.get("base_values", {}) as Dictionary).duplicate(true)
		sanitized["override_active"] = bool(loaded_entry.get("override_active", true))
		_enemy_runtime_tuning[enemy_id] = sanitized
		restored_count += 1

	if restored_count <= 0:
		_enemy_tuning_persist_status_text = "NO MATCH"
		_update_enemy_tuning_persist_status_label()
		return false

	var selected_enemy_id: String = String(payload.get("selected_enemy_id", _selected_enemy_tuning_id))
	if _enemy_runtime_tuning.has(selected_enemy_id):
		_selected_enemy_tuning_id = selected_enemy_id

	_apply_enemy_runtime_tuning_to_spawned_enemies(true)
	_select_enemy_tuning_option(_selected_enemy_tuning_id)
	_sync_enemy_tuning_controls()
	_enemy_tuning_persist_status_text = "LOADED"
	_update_enemy_tuning_persist_status_label()
	_update_enemy_tuning_summary_label()
	_update_hud()
	return true


func select_enemy_runtime_tuning(enemy_id: String) -> bool:
	if not _enemy_runtime_tuning.has(enemy_id):
		return false

	_selected_enemy_tuning_id = enemy_id
	_select_enemy_tuning_option(enemy_id)
	_sync_enemy_tuning_controls()
	_update_enemy_tuning_summary_label()
	return true


func apply_enemy_runtime_tuning(enemy_id: String, values: Dictionary) -> bool:
	if not _enemy_runtime_tuning.has(enemy_id):
		return false

	var current_entry: Dictionary = _enemy_runtime_tuning.get(enemy_id, {}) as Dictionary
	var sanitized: Dictionary = _sanitize_enemy_tuning_values(values, current_entry)
	sanitized["display_name"] = String(current_entry.get("display_name", enemy_id))
	sanitized["base_values"] = (current_entry.get("base_values", {}) as Dictionary).duplicate(true)
	sanitized["override_active"] = true
	_enemy_runtime_tuning[enemy_id] = sanitized
	_selected_enemy_tuning_id = enemy_id
	_apply_enemy_runtime_tuning_to_spawned_enemies()
	_select_enemy_tuning_option(enemy_id)
	_sync_enemy_tuning_controls()
	_enemy_tuning_persist_status_text = "UNSAVED"
	_update_enemy_tuning_persist_status_label()
	_update_enemy_tuning_summary_label()
	return true


func reset_enemy_runtime_tuning(enemy_id: String) -> bool:
	if not _enemy_runtime_tuning.has(enemy_id):
		return false

	var current_entry: Dictionary = _enemy_runtime_tuning.get(enemy_id, {}) as Dictionary
	var base_values: Dictionary = current_entry.get("base_values", {}) as Dictionary
	if base_values.is_empty():
		return false

	var reset_entry: Dictionary = base_values.duplicate(true)
	reset_entry["display_name"] = String(current_entry.get("display_name", enemy_id))
	reset_entry["base_values"] = base_values.duplicate(true)
	reset_entry["override_active"] = false
	_enemy_runtime_tuning[enemy_id] = reset_entry
	_selected_enemy_tuning_id = enemy_id
	_apply_enemy_runtime_tuning_to_spawned_enemies(true)
	_select_enemy_tuning_option(enemy_id)
	_sync_enemy_tuning_controls()
	_enemy_tuning_persist_status_text = "UNSAVED"
	_update_enemy_tuning_persist_status_label()
	_update_enemy_tuning_summary_label()
	return true


func reset_comparison_run_metrics() -> void:
	_comparison_run_started_at_msec = Time.get_ticks_msec()
	_first_kill_time_sec = -1.0
	_clear_time_sec = -1.0
	_comparison_player_hit_count = 0
	_update_comparison_metrics_label()


func apply_runtime_combat_tuning(overrides: Dictionary) -> void:
	if overrides.has("preset_id"):
		_current_tuning_preset_id = String(overrides.get("preset_id", "custom"))
	else:
		_current_tuning_preset_id = "custom"
		_persist_status_text = "UNSAVED"
	if overrides.has("snapshot_slot"):
		_active_snapshot_slot = String(overrides.get("snapshot_slot", ""))
	elif not overrides.has("preserve_snapshot"):
		_active_snapshot_slot = ""

	if overrides.has("attack_damage"):
		_runtime_combat_tuning["attack_damage"] = max(int(overrides.get("attack_damage", 1)), 1)
	if overrides.has("enemy_hp"):
		_runtime_combat_tuning["enemy_hp"] = max(int(overrides.get("enemy_hp", 1)), 1)
	if overrides.has("hit_stop_duration"):
		_runtime_combat_tuning["hit_stop_duration"] = clampf(float(overrides.get("hit_stop_duration", 0.0)), 0.0, 0.35)
	if overrides.has("invulnerability_duration"):
		_runtime_combat_tuning["invulnerability_duration"] = clampf(float(overrides.get("invulnerability_duration", 0.0)), 0.0, 2.0)
	if overrides.has("knockback_force"):
		_runtime_combat_tuning["knockback_force"] = clampf(float(overrides.get("knockback_force", 0.0)), 0.0, 600.0)

	_runtime_tuning_has_overrides = true
	_apply_runtime_tuning_to_player()
	_apply_runtime_tuning_to_spawned_enemies()
	_apply_enemy_runtime_tuning_to_spawned_enemies()
	_sync_tuning_controls()
	_select_preset_option(_current_tuning_preset_id)
	_update_tuning_summary_label()
	_update_persist_status_label()
	_update_snapshot_summary_label()
	_update_hud()


func _apply_p0_combat_tuning() -> void:
	var tuning: Dictionary = P0CombatTuningScript.get_room_feedback_tuning()
	hit_stop_time_scale = float(tuning.get("hit_stop_time_scale", hit_stop_time_scale))
	hit_shake_duration = float(tuning.get("hit_shake_duration", hit_shake_duration))
	hit_shake_strength = float(tuning.get("hit_shake_strength", hit_shake_strength))
	health_bar_shake_duration = float(tuning.get("health_bar_shake_duration", health_bar_shake_duration))
	health_bar_shake_strength_x = float(tuning.get("health_bar_shake_strength_x", health_bar_shake_strength_x))
	health_bar_shake_strength_y = float(tuning.get("health_bar_shake_strength_y", health_bar_shake_strength_y))


func _initialize_runtime_combat_tuning() -> void:
	_current_tuning_preset_id = "standard"
	_runtime_combat_tuning = P0CombatTuningPresetsScript.get_preset_values(_current_tuning_preset_id)


func _initialize_enemy_runtime_tuning() -> void:
	_enemy_runtime_tuning.clear()
	var definitions: Array[Dictionary] = EnemyCatalogScript.get_p0_enemy_definitions()
	for definition: Dictionary in definitions:
		var enemy_id: String = String(definition.get("id", ""))
		if enemy_id.is_empty():
			continue
		var entry: Dictionary = {
			"display_name": String(definition.get("display_name", enemy_id)),
			"max_hp": int(definition.get("max_hp", 1)),
			"attack_damage": int(definition.get("attack_damage", 1)),
			"attack_windup": float(definition.get("attack_windup", 0.0)),
			"attack_recovery": float(definition.get("attack_recovery", 0.0)),
			"knockback_force": float(definition.get("knockback_force", 0.0)),
			"override_active": false,
		}
		entry["base_values"] = entry.duplicate(true)
		(entry["base_values"] as Dictionary).erase("base_values")
		_enemy_runtime_tuning[enemy_id] = entry

	if _enemy_runtime_tuning.has("ash_crawler"):
		_selected_enemy_tuning_id = "ash_crawler"
	elif not _enemy_runtime_tuning.is_empty():
		_selected_enemy_tuning_id = String(_enemy_runtime_tuning.keys()[0])


func _build_room_visuals() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(0.035, 0.04, 0.045, 1.0)
	backdrop.position = Vector2.ZERO
	backdrop.size = Vector2(1280, 720)
	backdrop.z_index = -200
	add_child(backdrop)

	var floor_band: ColorRect = ColorRect.new()
	floor_band.name = "FloorBand"
	floor_band.color = Color(0.12, 0.105, 0.085, 1.0)
	floor_band.position = Vector2(0, 424)
	floor_band.size = Vector2(1280, 132)
	floor_band.z_index = -150
	add_child(floor_band)

	var ground_line: Line2D = Line2D.new()
	ground_line.name = "GroundLine"
	ground_line.width = 3.0
	ground_line.default_color = Color(0.78, 0.46, 0.22, 0.9)
	ground_line.points = PackedVector2Array([Vector2(48, 424), Vector2(1210, 424)])
	ground_line.z_index = -120
	add_child(ground_line)

	var lane_line: Line2D = Line2D.new()
	lane_line.name = "AirLaneLine"
	lane_line.width = 1.0
	lane_line.default_color = Color(0.25, 0.48, 0.72, 0.45)
	lane_line.points = PackedVector2Array([Vector2(420, 274), Vector2(760, 274)])
	lane_line.z_index = -120
	add_child(lane_line)

	checkpoint = Area2D.new()
	checkpoint.name = "Checkpoint"
	checkpoint.global_position = _checkpoint_position
	add_child(checkpoint)

	var checkpoint_shape: CollisionShape2D = CollisionShape2D.new()
	checkpoint_shape.name = "CheckpointCollision"
	var checkpoint_rectangle: RectangleShape2D = RectangleShape2D.new()
	checkpoint_rectangle.size = Vector2(56.0, 86.0)
	checkpoint_shape.shape = checkpoint_rectangle
	checkpoint.add_child(checkpoint_shape)

	checkpoint_body = Polygon2D.new()
	checkpoint_body.name = "CheckpointBody"
	checkpoint_body.polygon = PackedVector2Array([
		Vector2(-24.0, 28.0),
		Vector2(-18.0, -20.0),
		Vector2(0.0, -42.0),
		Vector2(18.0, -20.0),
		Vector2(24.0, 28.0),
		Vector2(12.0, 42.0),
		Vector2(-12.0, 42.0),
	])
	checkpoint_body.color = Color(0.10, 0.24, 0.34, 0.74)
	checkpoint_body.z_index = -55
	checkpoint.add_child(checkpoint_body)

	soul_drop_root = Node2D.new()
	soul_drop_root.name = "SoulDrops"
	add_child(soul_drop_root)

	exit_gate = Area2D.new()
	exit_gate.name = "ExitGate"
	exit_gate.global_position = Vector2(1190.0, 360.0)
	add_child(exit_gate)

	var exit_shape: CollisionShape2D = CollisionShape2D.new()
	exit_shape.name = "ExitGateCollision"
	var rectangle_shape: RectangleShape2D = RectangleShape2D.new()
	rectangle_shape.size = Vector2(64.0, 128.0)
	exit_shape.shape = rectangle_shape
	exit_gate.add_child(exit_shape)

	exit_gate_body = Polygon2D.new()
	exit_gate_body.name = "ExitGateBody"
	exit_gate_body.polygon = PackedVector2Array([
		Vector2(-32.0, 64.0),
		Vector2(-32.0, -18.0),
		Vector2(-22.0, -48.0),
		Vector2(0.0, -64.0),
		Vector2(22.0, -48.0),
		Vector2(32.0, -18.0),
		Vector2(32.0, 64.0),
	])
	exit_gate_body.color = Color(0.16, 0.14, 0.12, 0.88)
	exit_gate_body.z_index = -40
	exit_gate.add_child(exit_gate_body)

	boss_gate = Area2D.new()
	boss_gate.name = "BossGate"
	boss_gate.global_position = Vector2(910.0, 360.0)
	add_child(boss_gate)

	var boss_gate_shape: CollisionShape2D = CollisionShape2D.new()
	boss_gate_shape.name = "BossGateCollision"
	var boss_gate_rectangle: RectangleShape2D = RectangleShape2D.new()
	boss_gate_rectangle.size = Vector2(72.0, 136.0)
	boss_gate_shape.shape = boss_gate_rectangle
	boss_gate.add_child(boss_gate_shape)

	boss_gate_body = Polygon2D.new()
	boss_gate_body.name = "BossGateBody"
	boss_gate_body.polygon = PackedVector2Array([
		Vector2(-34.0, 68.0),
		Vector2(-28.0, -28.0),
		Vector2(-12.0, -58.0),
		Vector2(0.0, -70.0),
		Vector2(16.0, -56.0),
		Vector2(30.0, -24.0),
		Vector2(34.0, 68.0),
	])
	boss_gate_body.color = Color(0.10, 0.12, 0.18, 0.88)
	boss_gate_body.z_index = -38
	boss_gate.add_child(boss_gate_body)

	_build_route_guidance_nodes()
	_update_exit_gate_visuals()
	_update_boss_gate_visuals()
	_update_route_guidance_visuals()


func _build_hit_feel_feedback_nodes() -> void:
	combat_camera = get_node_or_null("P0CombatCamera") as Camera2D
	if combat_camera == null:
		combat_camera = Camera2D.new()
		combat_camera.name = "P0CombatCamera"
		combat_camera.position = Vector2(640.0, 360.0)
		combat_camera.enabled = true
		add_child(combat_camera)
		combat_camera.make_current()
	_camera_base_offset = combat_camera.offset

	hit_slash_particles = get_node_or_null("HitSlashParticles") as CPUParticles2D
	if hit_slash_particles == null:
		hit_slash_particles = CPUParticles2D.new()
		hit_slash_particles.name = "HitSlashParticles"
		hit_slash_particles.amount = 18
		hit_slash_particles.lifetime = 0.18
		hit_slash_particles.one_shot = true
		hit_slash_particles.explosiveness = 0.9
		hit_slash_particles.randomness = 0.35
		hit_slash_particles.direction = Vector2(1.0, -0.18)
		hit_slash_particles.spread = 46.0
		hit_slash_particles.gravity = Vector2(0.0, 120.0)
		hit_slash_particles.initial_velocity_min = 70.0
		hit_slash_particles.initial_velocity_max = 155.0
		hit_slash_particles.scale_amount_min = 0.8
		hit_slash_particles.scale_amount_max = 1.8
		hit_slash_particles.color = Color(0.92, 0.78, 0.48, 0.94)
		hit_slash_particles.z_index = 380
		hit_slash_particles.emitting = false
		add_child(hit_slash_particles)

	hit_sound = get_node_or_null("HitSound") as AudioStreamPlayer
	if hit_sound == null:
		hit_sound = AudioStreamPlayer.new()
		hit_sound.name = "HitSound"
		hit_sound.volume_db = -7.0
		hit_sound.stream = _build_hit_sound_stream()
		add_child(hit_sound)

	player_hurt_sound = get_node_or_null("PlayerHurtSound") as AudioStreamPlayer
	if player_hurt_sound == null:
		player_hurt_sound = AudioStreamPlayer.new()
		player_hurt_sound.name = "PlayerHurtSound"
		player_hurt_sound.volume_db = -6.0
		player_hurt_sound.stream = _build_player_hurt_sound_stream()
		add_child(player_hurt_sound)


func _build_route_guidance_nodes() -> void:
	route_guidance_root = get_node_or_null("RouteGuidance") as Node2D
	if route_guidance_root == null:
		route_guidance_root = Node2D.new()
		route_guidance_root.name = "RouteGuidance"
		route_guidance_root.visible = false
		add_child(route_guidance_root)

	boss_gate_guide_arrow = route_guidance_root.get_node_or_null("BossGateGuideArrow") as Polygon2D
	if boss_gate_guide_arrow == null:
		boss_gate_guide_arrow = Polygon2D.new()
		boss_gate_guide_arrow.name = "BossGateGuideArrow"
		boss_gate_guide_arrow.polygon = PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(-18.0, -28.0),
			Vector2(-5.0, -22.0),
			Vector2(-5.0, -48.0),
			Vector2(5.0, -48.0),
			Vector2(5.0, -22.0),
			Vector2(18.0, -28.0),
		])
		boss_gate_guide_arrow.color = Color(0.35, 0.68, 1.0, 0.84)
		boss_gate_guide_arrow.z_index = 120
		route_guidance_root.add_child(boss_gate_guide_arrow)

	exit_gate_guide_arrow = route_guidance_root.get_node_or_null("ExitGateGuideArrow") as Polygon2D
	if exit_gate_guide_arrow == null:
		exit_gate_guide_arrow = Polygon2D.new()
		exit_gate_guide_arrow.name = "ExitGateGuideArrow"
		exit_gate_guide_arrow.polygon = PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(-18.0, -28.0),
			Vector2(-5.0, -22.0),
			Vector2(-5.0, -48.0),
			Vector2(5.0, -48.0),
			Vector2(5.0, -22.0),
			Vector2(18.0, -28.0),
		])
		exit_gate_guide_arrow.color = Color(0.44, 0.88, 0.58, 0.78)
		exit_gate_guide_arrow.z_index = 118
		route_guidance_root.add_child(exit_gate_guide_arrow)


func _build_hud() -> void:
	var hud_layer: CanvasLayer = CanvasLayer.new()
	hud_layer.name = "HUDLayer"
	add_child(hud_layer)

	var hud: Control = Control.new()
	hud.name = "HUD"
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(hud)

	health_bar = ProgressBar.new()
	health_bar.name = "HealthBar"
	health_bar.position = Vector2(24, 24)
	_health_bar_base_position = health_bar.position
	health_bar.size = Vector2(240, 18)
	health_bar.min_value = 0.0
	health_bar.max_value = 100.0
	health_bar.value = 100.0
	health_bar.show_percentage = false
	hud.add_child(health_bar)

	soul_label = Label.new()
	soul_label.name = "SoulLabel"
	soul_label.position = Vector2(24, 50)
	soul_label.text = "SOUL 0"
	hud.add_child(soul_label)

	clear_label = Label.new()
	clear_label.name = "ClearLabel"
	clear_label.position = Vector2(24, 76)
	clear_label.text = "CLEAR 0/5"
	hud.add_child(clear_label)

	drop_label = Label.new()
	drop_label.name = "DropLabel"
	drop_label.position = Vector2(24, 102)
	drop_label.text = "DROPS 0"
	hud.add_child(drop_label)

	feel_label = Label.new()
	feel_label.name = "FeelLabel"
	feel_label.position = Vector2(24, 128)
	feel_label.text = "PHASE ready | COMBO 0 | HIT no"
	hud.add_child(feel_label)

	hurt_label = Label.new()
	hurt_label.name = "HurtLabel"
	hurt_label.position = Vector2(24, 154)
	hurt_label.text = "HURT no | INV no"
	hud.add_child(hurt_label)

	exit_gate_label = Label.new()
	exit_gate_label.name = "ExitGateLabel"
	exit_gate_label.position = Vector2(24, 180)
	exit_gate_label.text = "EXIT LOCKED"
	hud.add_child(exit_gate_label)

	boss_gate_label = Label.new()
	boss_gate_label.name = "BossGateLabel"
	boss_gate_label.position = Vector2(24, 206)
	boss_gate_label.text = "BOSS GATE LOCKED"
	hud.add_child(boss_gate_label)

	respawn_label = Label.new()
	respawn_label.name = "RespawnLabel"
	respawn_label.position = Vector2(24, 232)
	respawn_label.text = "RESPAWN 0 | READY"
	hud.add_child(respawn_label)

	reset_button = Button.new()
	reset_button.name = "ResetButton"
	reset_button.position = Vector2(1138, 24)
	reset_button.size = Vector2(118, 34)
	reset_button.text = "RESET"
	reset_button.pressed.connect(reset_test_room)
	hud.add_child(reset_button)

	_build_tuning_panel(hud)
	_build_enemy_tuning_panel(hud)
	_apply_runtime_ui_layout()
	_update_debug_hud_visibility()
	_update_exit_gate_visuals()
	_update_boss_gate_visuals()


func _build_tuning_panel(hud: Control) -> void:
	tuning_panel = Panel.new()
	tuning_panel.name = "TuningPanel"
	tuning_panel.position = Vector2(890.0, 72.0)
	tuning_panel.size = Vector2(366.0, 584.0)
	hud.add_child(tuning_panel)

	var title_label: Label = Label.new()
	title_label.name = "TuningTitleLabel"
	title_label.position = Vector2(14.0, 8.0)
	title_label.size = Vector2(230.0, 20.0)
	title_label.text = "P0 COMBAT TUNING"
	tuning_panel.add_child(title_label)

	preset_option_button = OptionButton.new()
	preset_option_button.name = "PresetOptionButton"
	preset_option_button.position = Vector2(14.0, 34.0)
	preset_option_button.size = Vector2(198.0, 28.0)
	tuning_panel.add_child(preset_option_button)
	_populate_preset_options()

	apply_preset_button = Button.new()
	apply_preset_button.name = "ApplyPresetButton"
	apply_preset_button.position = Vector2(220.0, 34.0)
	apply_preset_button.size = Vector2(132.0, 28.0)
	apply_preset_button.text = "APPLY"
	apply_preset_button.pressed.connect(_on_apply_preset_pressed)
	tuning_panel.add_child(apply_preset_button)

	attack_damage_spinbox = _add_tuning_spinbox(tuning_panel, "ATK DMG", "AttackDamageSpinBox", 72.0, 1.0, 200.0, 1.0)
	enemy_hp_spinbox = _add_tuning_spinbox(tuning_panel, "ENEMY HP", "EnemyHpSpinBox", 104.0, 1.0, 300.0, 1.0)
	hit_stop_spinbox = _add_tuning_spinbox(tuning_panel, "HIT STOP", "HitStopSpinBox", 136.0, 0.0, 0.35, 0.01)
	invulnerability_spinbox = _add_tuning_spinbox(tuning_panel, "INV TIME", "InvulnerabilitySpinBox", 168.0, 0.0, 2.0, 0.05)
	knockback_spinbox = _add_tuning_spinbox(tuning_panel, "KNOCKBACK", "KnockbackSpinBox", 200.0, 0.0, 600.0, 5.0)

	reset_enemies_button = Button.new()
	reset_enemies_button.name = "ResetEnemiesButton"
	reset_enemies_button.position = Vector2(14.0, 234.0)
	reset_enemies_button.size = Vector2(338.0, 26.0)
	reset_enemies_button.text = "RESET ENEMIES"
	reset_enemies_button.pressed.connect(reset_enemies_for_tuning)
	tuning_panel.add_child(reset_enemies_button)

	save_tuning_button = Button.new()
	save_tuning_button.name = "SaveTuningButton"
	save_tuning_button.position = Vector2(14.0, 266.0)
	save_tuning_button.size = Vector2(164.0, 26.0)
	save_tuning_button.text = "SAVE JSON"
	save_tuning_button.pressed.connect(_on_save_tuning_pressed)
	tuning_panel.add_child(save_tuning_button)

	load_saved_tuning_button = Button.new()
	load_saved_tuning_button.name = "LoadSavedTuningButton"
	load_saved_tuning_button.position = Vector2(188.0, 266.0)
	load_saved_tuning_button.size = Vector2(164.0, 26.0)
	load_saved_tuning_button.text = "LOAD JSON"
	load_saved_tuning_button.pressed.connect(_on_load_saved_tuning_pressed)
	tuning_panel.add_child(load_saved_tuning_button)

	save_snapshot_a_button = Button.new()
	save_snapshot_a_button.name = "SaveSnapshotAButton"
	save_snapshot_a_button.position = Vector2(14.0, 298.0)
	save_snapshot_a_button.size = Vector2(78.0, 26.0)
	save_snapshot_a_button.text = "SAVE A"
	save_snapshot_a_button.pressed.connect(_on_save_snapshot_a_pressed)
	tuning_panel.add_child(save_snapshot_a_button)

	apply_snapshot_a_button = Button.new()
	apply_snapshot_a_button.name = "ApplySnapshotAButton"
	apply_snapshot_a_button.position = Vector2(100.0, 298.0)
	apply_snapshot_a_button.size = Vector2(78.0, 26.0)
	apply_snapshot_a_button.text = "APPLY A"
	apply_snapshot_a_button.pressed.connect(_on_apply_snapshot_a_pressed)
	tuning_panel.add_child(apply_snapshot_a_button)

	save_snapshot_b_button = Button.new()
	save_snapshot_b_button.name = "SaveSnapshotBButton"
	save_snapshot_b_button.position = Vector2(188.0, 298.0)
	save_snapshot_b_button.size = Vector2(78.0, 26.0)
	save_snapshot_b_button.text = "SAVE B"
	save_snapshot_b_button.pressed.connect(_on_save_snapshot_b_pressed)
	tuning_panel.add_child(save_snapshot_b_button)

	apply_snapshot_b_button = Button.new()
	apply_snapshot_b_button.name = "ApplySnapshotBButton"
	apply_snapshot_b_button.position = Vector2(274.0, 298.0)
	apply_snapshot_b_button.size = Vector2(78.0, 26.0)
	apply_snapshot_b_button.text = "APPLY B"
	apply_snapshot_b_button.pressed.connect(_on_apply_snapshot_b_pressed)
	tuning_panel.add_child(apply_snapshot_b_button)

	snapshot_summary_label = Label.new()
	snapshot_summary_label.name = "SnapshotSummaryLabel"
	snapshot_summary_label.position = Vector2(14.0, 330.0)
	snapshot_summary_label.size = Vector2(338.0, 20.0)
	tuning_panel.add_child(snapshot_summary_label)

	comparison_metrics_label = Label.new()
	comparison_metrics_label.name = "ComparisonMetricsLabel"
	comparison_metrics_label.position = Vector2(14.0, 354.0)
	comparison_metrics_label.size = Vector2(338.0, 42.0)
	tuning_panel.add_child(comparison_metrics_label)

	timeline_metrics_label = Label.new()
	timeline_metrics_label.name = "TimelineMetricsLabel"
	timeline_metrics_label.position = Vector2(14.0, 404.0)
	timeline_metrics_label.size = Vector2(338.0, 54.0)
	timeline_metrics_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tuning_panel.add_child(timeline_metrics_label)

	export_tuning_report_button = Button.new()
	export_tuning_report_button.name = "ExportTuningReportButton"
	export_tuning_report_button.position = Vector2(14.0, 466.0)
	export_tuning_report_button.size = Vector2(164.0, 24.0)
	export_tuning_report_button.text = "EXPORT REPORT"
	export_tuning_report_button.pressed.connect(_on_export_tuning_report_pressed)
	tuning_panel.add_child(export_tuning_report_button)

	export_tuning_report_label = Label.new()
	export_tuning_report_label.name = "ExportTuningReportLabel"
	export_tuning_report_label.position = Vector2(188.0, 466.0)
	export_tuning_report_label.size = Vector2(164.0, 24.0)
	tuning_panel.add_child(export_tuning_report_label)

	tuning_summary_label = Label.new()
	tuning_summary_label.name = "TuningSummaryLabel"
	tuning_summary_label.position = Vector2(14.0, 524.0)
	tuning_summary_label.size = Vector2(338.0, 20.0)
	tuning_panel.add_child(tuning_summary_label)

	persist_status_label = Label.new()
	persist_status_label.name = "PersistStatusLabel"
	persist_status_label.position = Vector2(244.0, 8.0)
	persist_status_label.size = Vector2(108.0, 20.0)
	persist_status_label.text = _persist_status_text
	tuning_panel.add_child(persist_status_label)

	_sync_tuning_controls()
	_update_tuning_summary_label()
	_update_persist_status_label()
	_update_snapshot_summary_label()
	_update_comparison_metrics_label()
	_update_timeline_metrics_label()
	_update_combat_tuning_export_status_label()


func _build_enemy_tuning_panel(hud: Control) -> void:
	enemy_tuning_panel = Panel.new()
	enemy_tuning_panel.name = "EnemyTuningPanel"
	enemy_tuning_panel.position = Vector2(24.0, 270.0)
	enemy_tuning_panel.size = Vector2(414.0, 192.0)
	hud.add_child(enemy_tuning_panel)

	var title_label: Label = Label.new()
	title_label.name = "EnemyTuningTitleLabel"
	title_label.position = Vector2(12.0, 8.0)
	title_label.size = Vector2(188.0, 20.0)
	title_label.text = "P0 ENEMY TUNING"
	enemy_tuning_panel.add_child(title_label)

	enemy_tuning_option_button = OptionButton.new()
	enemy_tuning_option_button.name = "EnemyTuningOptionButton"
	enemy_tuning_option_button.position = Vector2(12.0, 34.0)
	enemy_tuning_option_button.size = Vector2(390.0, 28.0)
	enemy_tuning_option_button.item_selected.connect(_on_enemy_tuning_option_selected)
	enemy_tuning_panel.add_child(enemy_tuning_option_button)
	_populate_enemy_tuning_options()

	selected_enemy_hp_spinbox = _add_enemy_tuning_spinbox(enemy_tuning_panel, "HP", "SelectedEnemyHpSpinBox", 70.0, 1.0, 300.0, 1.0, 12.0, 72.0, 100.0)
	selected_enemy_damage_spinbox = _add_enemy_tuning_spinbox(enemy_tuning_panel, "DMG", "SelectedEnemyDamageSpinBox", 70.0, 1.0, 80.0, 1.0, 214.0, 70.0, 118.0)
	selected_enemy_windup_spinbox = _add_enemy_tuning_spinbox(enemy_tuning_panel, "WIND", "SelectedEnemyWindupSpinBox", 102.0, 0.0, 2.0, 0.01, 12.0, 72.0, 100.0)
	selected_enemy_recovery_spinbox = _add_enemy_tuning_spinbox(enemy_tuning_panel, "REC", "SelectedEnemyRecoverySpinBox", 102.0, 0.0, 2.5, 0.01, 214.0, 70.0, 118.0)
	selected_enemy_knockback_spinbox = _add_enemy_tuning_spinbox(enemy_tuning_panel, "KB", "SelectedEnemyKnockbackSpinBox", 134.0, 0.0, 600.0, 5.0, 12.0, 72.0, 100.0)

	apply_enemy_tuning_button = Button.new()
	apply_enemy_tuning_button.name = "ApplyEnemyTuningButton"
	apply_enemy_tuning_button.position = Vector2(214.0, 134.0)
	apply_enemy_tuning_button.size = Vector2(88.0, 24.0)
	apply_enemy_tuning_button.text = "APPLY"
	apply_enemy_tuning_button.pressed.connect(_on_apply_enemy_tuning_pressed)
	enemy_tuning_panel.add_child(apply_enemy_tuning_button)

	reset_enemy_tuning_button = Button.new()
	reset_enemy_tuning_button.name = "ResetEnemyTuningButton"
	reset_enemy_tuning_button.position = Vector2(310.0, 134.0)
	reset_enemy_tuning_button.size = Vector2(92.0, 24.0)
	reset_enemy_tuning_button.text = "RESET"
	reset_enemy_tuning_button.pressed.connect(_on_reset_enemy_tuning_pressed)
	enemy_tuning_panel.add_child(reset_enemy_tuning_button)

	enemy_tuning_summary_label = Label.new()
	enemy_tuning_summary_label.name = "EnemyTuningSummaryLabel"
	enemy_tuning_summary_label.position = Vector2(206.0, 8.0)
	enemy_tuning_summary_label.size = Vector2(196.0, 20.0)
	enemy_tuning_panel.add_child(enemy_tuning_summary_label)

	save_enemy_tuning_button = Button.new()
	save_enemy_tuning_button.name = "SaveEnemyTuningButton"
	save_enemy_tuning_button.position = Vector2(12.0, 162.0)
	save_enemy_tuning_button.size = Vector2(96.0, 24.0)
	save_enemy_tuning_button.text = "SAVE JSON"
	save_enemy_tuning_button.pressed.connect(_on_save_enemy_tuning_pressed)
	enemy_tuning_panel.add_child(save_enemy_tuning_button)

	load_enemy_tuning_button = Button.new()
	load_enemy_tuning_button.name = "LoadEnemyTuningButton"
	load_enemy_tuning_button.position = Vector2(116.0, 162.0)
	load_enemy_tuning_button.size = Vector2(92.0, 24.0)
	load_enemy_tuning_button.text = "LOAD JSON"
	load_enemy_tuning_button.pressed.connect(_on_load_enemy_tuning_pressed)
	enemy_tuning_panel.add_child(load_enemy_tuning_button)

	persist_enemy_tuning_label = Label.new()
	persist_enemy_tuning_label.name = "PersistEnemyTuningLabel"
	persist_enemy_tuning_label.position = Vector2(216.0, 162.0)
	persist_enemy_tuning_label.size = Vector2(186.0, 24.0)
	enemy_tuning_panel.add_child(persist_enemy_tuning_label)

	_sync_enemy_tuning_controls()
	_update_enemy_tuning_summary_label()
	_update_enemy_tuning_persist_status_label()


func _add_enemy_tuning_spinbox(parent: Control, label_text: String, spinbox_name: String, row_y: float, min_value: float, max_value: float, step_value: float, column_x: float = 12.0, label_width: float = 104.0, spinbox_width: float = 212.0) -> SpinBox:
	var row_label: Label = Label.new()
	row_label.name = "%sLabel" % spinbox_name
	row_label.position = Vector2(column_x, row_y + 4.0)
	row_label.size = Vector2(label_width, 22.0)
	row_label.text = label_text
	parent.add_child(row_label)

	var spinbox: SpinBox = SpinBox.new()
	spinbox.name = spinbox_name
	spinbox.position = Vector2(column_x + label_width + 6.0, row_y)
	spinbox.size = Vector2(spinbox_width, 28.0)
	spinbox.min_value = min_value
	spinbox.max_value = max_value
	spinbox.step = step_value
	spinbox.allow_lesser = false
	spinbox.allow_greater = true
	parent.add_child(spinbox)
	return spinbox


func _populate_enemy_tuning_options() -> void:
	if enemy_tuning_option_button == null:
		return

	enemy_tuning_option_button.clear()
	var definitions: Array[Dictionary] = EnemyCatalogScript.get_p0_enemy_definitions()
	for definition: Dictionary in definitions:
		var enemy_id: String = String(definition.get("id", ""))
		var display_name: String = String(definition.get("display_name", enemy_id))
		enemy_tuning_option_button.add_item(display_name)
		var item_index: int = enemy_tuning_option_button.item_count - 1
		enemy_tuning_option_button.set_item_metadata(item_index, enemy_id)
	_select_enemy_tuning_option(_selected_enemy_tuning_id)


func _select_enemy_tuning_option(enemy_id: String) -> void:
	if enemy_tuning_option_button == null:
		return

	for index: int in range(enemy_tuning_option_button.item_count):
		if String(enemy_tuning_option_button.get_item_metadata(index)) == enemy_id:
			enemy_tuning_option_button.select(index)
			return


func _on_enemy_tuning_option_selected(index: int) -> void:
	if enemy_tuning_option_button == null:
		return
	if index < 0 or index >= enemy_tuning_option_button.item_count:
		return
	var enemy_id: String = String(enemy_tuning_option_button.get_item_metadata(index))
	select_enemy_runtime_tuning(enemy_id)


func _on_apply_enemy_tuning_pressed() -> void:
	if selected_enemy_hp_spinbox == null or selected_enemy_damage_spinbox == null or selected_enemy_windup_spinbox == null or selected_enemy_recovery_spinbox == null or selected_enemy_knockback_spinbox == null:
		return

	var values: Dictionary = {
		"max_hp": int(selected_enemy_hp_spinbox.value),
		"attack_damage": int(selected_enemy_damage_spinbox.value),
		"attack_windup": float(selected_enemy_windup_spinbox.value),
		"attack_recovery": float(selected_enemy_recovery_spinbox.value),
		"knockback_force": float(selected_enemy_knockback_spinbox.value),
	}
	apply_enemy_runtime_tuning(_selected_enemy_tuning_id, values)


func _on_reset_enemy_tuning_pressed() -> void:
	reset_enemy_runtime_tuning(_selected_enemy_tuning_id)


func _on_save_enemy_tuning_pressed() -> void:
	save_enemy_runtime_tuning()


func _on_load_enemy_tuning_pressed() -> void:
	load_enemy_runtime_tuning()


func _populate_preset_options() -> void:
	if preset_option_button == null:
		return

	preset_option_button.clear()
	var presets: Array[Dictionary] = get_available_combat_tuning_presets()
	for entry: Dictionary in presets:
		var display_name: String = String(entry.get("display_name", "Preset"))
		var preset_id: String = String(entry.get("id", ""))
		preset_option_button.add_item(display_name)
		var item_index: int = preset_option_button.item_count - 1
		preset_option_button.set_item_metadata(item_index, preset_id)
	_select_preset_option(_current_tuning_preset_id)


func _select_preset_option(preset_id: String) -> void:
	if preset_option_button == null:
		return

	for index: int in range(preset_option_button.item_count):
		var metadata: Variant = preset_option_button.get_item_metadata(index)
		if String(metadata) == preset_id:
			preset_option_button.select(index)
			return


func _on_apply_preset_pressed() -> void:
	if preset_option_button == null:
		return

	var selected_index: int = preset_option_button.selected
	if selected_index < 0:
		return
	var metadata: Variant = preset_option_button.get_item_metadata(selected_index)
	apply_combat_tuning_preset(String(metadata))


func _on_save_tuning_pressed() -> void:
	save_runtime_combat_tuning()


func _on_load_saved_tuning_pressed() -> void:
	load_saved_runtime_combat_tuning()


func _on_save_snapshot_a_pressed() -> void:
	save_combat_tuning_snapshot("A")


func _on_apply_snapshot_a_pressed() -> void:
	apply_combat_tuning_snapshot("A")


func _on_save_snapshot_b_pressed() -> void:
	save_combat_tuning_snapshot("B")


func _on_apply_snapshot_b_pressed() -> void:
	apply_combat_tuning_snapshot("B")


func _on_export_tuning_report_pressed() -> void:
	export_combat_tuning_report()


func _add_tuning_spinbox(parent: Control, label_text: String, spinbox_name: String, row_y: float, min_value: float, max_value: float, step_value: float) -> SpinBox:
	var row_label: Label = Label.new()
	row_label.name = "%sLabel" % spinbox_name
	row_label.position = Vector2(14.0, row_y + 4.0)
	row_label.size = Vector2(132.0, 22.0)
	row_label.text = label_text
	parent.add_child(row_label)

	var spinbox: SpinBox = SpinBox.new()
	spinbox.name = spinbox_name
	spinbox.position = Vector2(156.0, row_y)
	spinbox.size = Vector2(196.0, 28.0)
	spinbox.min_value = min_value
	spinbox.max_value = max_value
	spinbox.step = step_value
	spinbox.allow_lesser = false
	spinbox.allow_greater = true
	spinbox.value_changed.connect(Callable(self, "_on_tuning_value_changed"))
	parent.add_child(spinbox)
	return spinbox


func _on_tuning_value_changed(_value: float) -> void:
	if _is_syncing_tuning_controls:
		return
	if attack_damage_spinbox == null or enemy_hp_spinbox == null or hit_stop_spinbox == null or invulnerability_spinbox == null or knockback_spinbox == null:
		return

	var overrides: Dictionary = {
		"attack_damage": int(attack_damage_spinbox.value),
		"enemy_hp": int(enemy_hp_spinbox.value),
		"hit_stop_duration": float(hit_stop_spinbox.value),
		"invulnerability_duration": float(invulnerability_spinbox.value),
		"knockback_force": float(knockback_spinbox.value),
	}
	apply_runtime_combat_tuning(overrides)


func _apply_runtime_tuning_to_player() -> void:
	if player == null or not is_instance_valid(player):
		return

	var attack_damage: int = int(_runtime_combat_tuning.get("attack_damage", 20))
	var hit_stop_duration_value: float = float(_runtime_combat_tuning.get("hit_stop_duration", 0.06))
	var invulnerability_duration_value: float = float(_runtime_combat_tuning.get("invulnerability_duration", 0.5))
	var knockback_force_value: float = float(_runtime_combat_tuning.get("knockback_force", 220.0))
	var stats: Resource = player.get("stats") as Resource
	if stats != null:
		stats.set("attack_power", attack_damage)

	var hitbox_manager: Node = player.get_node_or_null("HitboxManager")
	if hitbox_manager != null:
		hitbox_manager.set("default_damage", attack_damage)
		hitbox_manager.set("hit_stop_duration", hit_stop_duration_value)

	var hurtbox: Node = player.get_node_or_null("Hurtbox")
	if hurtbox != null:
		hurtbox.set("invulnerability_duration", invulnerability_duration_value)
		hurtbox.set("knockback_force", knockback_force_value)


func _apply_runtime_tuning_to_spawned_enemies() -> void:
	for enemy: Node in spawned_enemies:
		if enemy != null and is_instance_valid(enemy):
			_apply_runtime_tuning_to_enemy(enemy)


func _apply_enemy_runtime_tuning_to_spawned_enemies(force_apply_all: bool = false) -> void:
	for enemy: Node in spawned_enemies:
		if enemy != null and is_instance_valid(enemy):
			_apply_enemy_runtime_tuning_to_enemy(enemy, force_apply_all)


func _apply_runtime_tuning_to_enemy(enemy: Node) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	if bool(enemy.get("is_dead")):
		return

	var enemy_hp: int = int(_runtime_combat_tuning.get("enemy_hp", 24))
	var knockback_force_value: float = float(_runtime_combat_tuning.get("knockback_force", 220.0))
	enemy.set("max_hp", enemy_hp)
	enemy.set("current_hp", enemy_hp)
	enemy.set("knockback_force", knockback_force_value)


func _apply_enemy_runtime_tuning_to_enemy(enemy: Node, force_apply: bool = false) -> void:
	if enemy == null or not is_instance_valid(enemy):
		return
	if bool(enemy.get("is_dead")):
		return

	var enemy_id: String = String(enemy.get("enemy_id"))
	if not _enemy_runtime_tuning.has(enemy_id):
		return

	var entry: Dictionary = _enemy_runtime_tuning.get(enemy_id, {}) as Dictionary
	if not force_apply and not bool(entry.get("override_active", false)):
		return

	enemy.set("max_hp", int(entry.get("max_hp", int(enemy.get("max_hp")))))
	enemy.set("current_hp", int(entry.get("max_hp", int(enemy.get("max_hp")))))
	enemy.set("attack_damage", int(entry.get("attack_damage", int(enemy.get("attack_damage")))))
	enemy.set("attack_windup", float(entry.get("attack_windup", float(enemy.get("attack_windup")))))
	enemy.set("attack_recovery", float(entry.get("attack_recovery", float(enemy.get("attack_recovery")))))
	enemy.set("knockback_force", float(entry.get("knockback_force", float(enemy.get("knockback_force")))))


func _sync_tuning_controls() -> void:
	_is_syncing_tuning_controls = true
	if attack_damage_spinbox != null:
		attack_damage_spinbox.value = float(_runtime_combat_tuning.get("attack_damage", 20))
	if enemy_hp_spinbox != null:
		enemy_hp_spinbox.value = float(_runtime_combat_tuning.get("enemy_hp", 24))
	if hit_stop_spinbox != null:
		hit_stop_spinbox.value = float(_runtime_combat_tuning.get("hit_stop_duration", 0.06))
	if invulnerability_spinbox != null:
		invulnerability_spinbox.value = float(_runtime_combat_tuning.get("invulnerability_duration", 0.5))
	if knockback_spinbox != null:
		knockback_spinbox.value = float(_runtime_combat_tuning.get("knockback_force", 220.0))
	_is_syncing_tuning_controls = false


func _sync_enemy_tuning_controls() -> void:
	if not _enemy_runtime_tuning.has(_selected_enemy_tuning_id):
		return

	_is_syncing_enemy_tuning_controls = true
	var entry: Dictionary = _enemy_runtime_tuning.get(_selected_enemy_tuning_id, {}) as Dictionary
	if selected_enemy_hp_spinbox != null:
		selected_enemy_hp_spinbox.value = float(entry.get("max_hp", 1))
	if selected_enemy_damage_spinbox != null:
		selected_enemy_damage_spinbox.value = float(entry.get("attack_damage", 1))
	if selected_enemy_windup_spinbox != null:
		selected_enemy_windup_spinbox.value = float(entry.get("attack_windup", 0.0))
	if selected_enemy_recovery_spinbox != null:
		selected_enemy_recovery_spinbox.value = float(entry.get("attack_recovery", 0.0))
	if selected_enemy_knockback_spinbox != null:
		selected_enemy_knockback_spinbox.value = float(entry.get("knockback_force", 0.0))
	_is_syncing_enemy_tuning_controls = false


func _sanitize_enemy_tuning_values(values: Dictionary, fallback: Dictionary) -> Dictionary:
	return {
		"max_hp": max(int(values.get("max_hp", fallback.get("max_hp", 1))), 1),
		"attack_damage": max(int(values.get("attack_damage", fallback.get("attack_damage", 1))), 1),
		"attack_windup": clampf(float(values.get("attack_windup", fallback.get("attack_windup", 0.0))), 0.0, 2.0),
		"attack_recovery": clampf(float(values.get("attack_recovery", fallback.get("attack_recovery", 0.0))), 0.0, 2.5),
		"knockback_force": clampf(float(values.get("knockback_force", fallback.get("knockback_force", 0.0))), 0.0, 600.0),
	}


func _serialize_enemy_runtime_tuning() -> Dictionary:
	var serialized: Dictionary = {}
	var enemy_ids: Array[String] = []
	for raw_enemy_id: Variant in _enemy_runtime_tuning.keys():
		enemy_ids.append(String(raw_enemy_id))
	enemy_ids.sort()

	for enemy_id: String in enemy_ids:
		var entry: Dictionary = _enemy_runtime_tuning.get(enemy_id, {}) as Dictionary
		serialized[enemy_id] = {
			"max_hp": int(entry.get("max_hp", 1)),
			"attack_damage": int(entry.get("attack_damage", 1)),
			"attack_windup": float(entry.get("attack_windup", 0.0)),
			"attack_recovery": float(entry.get("attack_recovery", 0.0)),
			"knockback_force": float(entry.get("knockback_force", 0.0)),
			"override_active": bool(entry.get("override_active", false)),
		}

	return serialized


func _update_tuning_summary_label() -> void:
	if tuning_summary_label == null:
		return
	var preset_name: String = _display_name_for_current_tuning()
	tuning_summary_label.text = "%s | DMG %d | HP %d | STOP %.2f | INV %.2f | KB %.0f" % [
		preset_name,
		int(_runtime_combat_tuning.get("attack_damage", 20)),
		int(_runtime_combat_tuning.get("enemy_hp", 24)),
		float(_runtime_combat_tuning.get("hit_stop_duration", 0.06)),
		float(_runtime_combat_tuning.get("invulnerability_duration", 0.5)),
		float(_runtime_combat_tuning.get("knockback_force", 220.0)),
	]


func _update_enemy_tuning_summary_label() -> void:
	if enemy_tuning_summary_label == null:
		return
	if not _enemy_runtime_tuning.has(_selected_enemy_tuning_id):
		enemy_tuning_summary_label.text = "NO ENEMY"
		return

	var entry: Dictionary = _enemy_runtime_tuning.get(_selected_enemy_tuning_id, {}) as Dictionary
	var suffix: String = "*" if bool(entry.get("override_active", false)) else ""
	enemy_tuning_summary_label.text = "%s%s HP %d DMG %d" % [
		_selected_enemy_tuning_id,
		suffix,
		int(entry.get("max_hp", 0)),
		int(entry.get("attack_damage", 0)),
	]


func _display_name_for_current_tuning() -> String:
	match _current_tuning_preset_id:
		"custom":
			return "自定义"
		"saved":
			return "已读取"
		"snapshot_A":
			return "快照 A"
		"snapshot_B":
			return "快照 B"
		_:
			return P0CombatTuningPresetsScript.get_preset_display_name(_current_tuning_preset_id)


func _update_persist_status_label() -> void:
	if persist_status_label != null:
		persist_status_label.text = _persist_status_text


func _update_combat_tuning_export_status_label() -> void:
	if export_tuning_report_label != null:
		export_tuning_report_label.text = _combat_tuning_export_status_text


func _update_enemy_tuning_persist_status_label() -> void:
	if persist_enemy_tuning_label != null:
		persist_enemy_tuning_label.text = _enemy_tuning_persist_status_text


func _normalize_snapshot_slot(slot_id: String) -> String:
	var normalized_slot: String = slot_id.strip_edges().to_upper()
	if normalized_slot == "A" or normalized_slot == "B":
		return normalized_slot
	return ""


func _record_enemy_kill_metric() -> void:
	if _first_kill_time_sec < 0.0:
		_first_kill_time_sec = _current_comparison_elapsed_sec()
	_update_comparison_metrics_label()


func _record_room_clear_metric() -> void:
	if _clear_time_sec < 0.0:
		_clear_time_sec = _current_comparison_elapsed_sec()
	_update_comparison_metrics_label()


func _current_comparison_elapsed_sec() -> float:
	if _comparison_run_started_at_msec <= 0:
		return 0.0
	var elapsed_msec: int = Time.get_ticks_msec() - _comparison_run_started_at_msec
	return max(float(elapsed_msec) / 1000.0, 0.0)


func _build_comparison_metrics_state() -> Dictionary:
	return {
		"elapsed_time_sec": _current_comparison_elapsed_sec(),
		"first_kill_time_sec": _first_kill_time_sec,
		"clear_time_sec": _clear_time_sec,
		"kill_count": defeated_enemy_ids.size(),
		"hit_taken_count": _comparison_player_hit_count,
		"run_active": _clear_time_sec < 0.0,
	}


func _update_snapshot_summary_label() -> void:
	if snapshot_summary_label == null:
		return

	var active_text: String = "-" if _active_snapshot_slot.is_empty() else _active_snapshot_slot
	snapshot_summary_label.text = "A %s | B %s | ACTIVE %s" % [
		_snapshot_slot_summary("A"),
		_snapshot_slot_summary("B"),
		active_text,
	]


func _snapshot_slot_summary(slot_id: String) -> String:
	var snapshot: Dictionary = _comparison_snapshots.get(slot_id, {}) as Dictionary
	var values: Dictionary = snapshot.get("values", {}) as Dictionary
	if values.is_empty():
		return "EMPTY"
	return "DMG %d HP %d" % [
		int(values.get("attack_damage", 0)),
		int(values.get("enemy_hp", 0)),
	]


func _update_comparison_metrics_label() -> void:
	if comparison_metrics_label == null:
		return

	var first_text: String = "--" if _first_kill_time_sec < 0.0 else "%.2fs" % _first_kill_time_sec
	var clear_text: String = "--" if _clear_time_sec < 0.0 else "%.2fs" % _clear_time_sec
	comparison_metrics_label.text = "KILLS %d | HITS %d | FIRST %s\nCLEAR %s | RUN %.2fs" % [
		defeated_enemy_ids.size(),
		_comparison_player_hit_count,
		first_text,
		clear_text,
		_current_comparison_elapsed_sec(),
	]


func _update_hud() -> void:
	var stats: Resource = null
	if player != null and is_instance_valid(player):
		stats = player.get("stats") as Resource

	if stats != null and health_bar != null:
		health_bar.max_value = float(stats.get("max_hp"))
		health_bar.value = float(stats.get("current_hp"))

	if stats != null and soul_label != null:
		soul_label.text = "SOUL %d" % int(stats.get("soul"))

	if clear_label != null:
		var expected_count: int = EnemyCatalogScript.get_p0_enemy_definitions().size()
		if clear_reward_claimed:
			clear_label.text = "CLEARED +%d" % clear_reward
		else:
			clear_label.text = "CLEAR %d/%d" % [defeated_enemy_ids.size(), expected_count]

	if drop_label != null:
		drop_label.text = "DROPS %d" % pending_soul_drops.size()

	if feel_label != null:
		var feel_state: Dictionary = get_hit_feel_debug_state()
		var hit_text: String = "yes" if bool(feel_state.get("hit_confirmed", false)) else "no"
		feel_label.text = "PHASE %s | COMBO %d | HIT %s" % [
			String(feel_state.get("attack_phase", "ready")),
			int(feel_state.get("combo_step", 0)),
			hit_text,
		]

	if hurt_label != null:
		var hurt_state: Dictionary = get_player_hurt_debug_state()
		var hurt_text: String = "yes" if bool(hurt_state.get("hurt_received", false)) else "no"
		var inv_text: String = "yes" if bool(hurt_state.get("invulnerability_flicker_active", false)) else "no"
		hurt_label.text = "HURT %s | INV %s" % [hurt_text, inv_text]

	_update_respawn_visuals()
	_update_exit_gate_visuals()
	_update_boss_gate_visuals()
	_update_route_guidance_visuals()
	_update_comparison_metrics_label()
	_update_timeline_metrics_label()


func _update_debug_hud_visibility() -> void:
	if tuning_panel != null:
		tuning_panel.visible = _debug_hud_expanded
	if enemy_tuning_panel != null:
		enemy_tuning_panel.visible = _debug_hud_expanded


func _sanitize_runtime_ui_viewport_size(viewport_size: Vector2) -> Vector2:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return UI_BASE_VIEWPORT_SIZE
	return Vector2(maxf(viewport_size.x, UI_BASE_VIEWPORT_SIZE.x), maxf(viewport_size.y, UI_BASE_VIEWPORT_SIZE.y))


func _apply_runtime_ui_layout() -> void:
	var viewport_size: Vector2 = runtime_ui_viewport_size
	var right_column_x: float = viewport_size.x - UI_SAFE_MARGIN - UI_DEBUG_PANEL_WIDTH
	var combat_hud_x: float = UI_SAFE_MARGIN
	var combat_hud_width: float = 364.0
	var combat_hud_y: float = viewport_size.y - UI_SAFE_MARGIN - 222.0

	if health_bar != null:
		health_bar.position = Vector2(combat_hud_x, combat_hud_y)
		_health_bar_base_position = health_bar.position
		health_bar.size = Vector2(240.0, 18.0)
	_position_hud_label(soul_label, combat_hud_x, combat_hud_y + 26.0, combat_hud_width)
	_position_hud_label(clear_label, combat_hud_x, combat_hud_y + 50.0, combat_hud_width)
	_position_hud_label(drop_label, combat_hud_x, combat_hud_y + 74.0, combat_hud_width)
	_position_hud_label(feel_label, combat_hud_x, combat_hud_y + 98.0, combat_hud_width)
	_position_hud_label(hurt_label, combat_hud_x, combat_hud_y + 122.0, combat_hud_width)
	_position_hud_label(exit_gate_label, combat_hud_x, combat_hud_y + 146.0, combat_hud_width)
	_position_hud_label(boss_gate_label, combat_hud_x, combat_hud_y + 170.0, combat_hud_width)
	_position_hud_label(respawn_label, combat_hud_x, combat_hud_y + 194.0, combat_hud_width)
	if reset_button != null:
		reset_button.position = Vector2(combat_hud_x + combat_hud_width - 118.0, combat_hud_y)
		reset_button.size = Vector2(118.0, 30.0)

	if tuning_panel != null:
		tuning_panel.position = Vector2(right_column_x, UI_SAFE_MARGIN + 48.0)
		tuning_panel.size = Vector2(UI_DEBUG_PANEL_WIDTH, 488.0)

	if enemy_tuning_panel != null:
		enemy_tuning_panel.position = Vector2(UI_SAFE_MARGIN, UI_SAFE_MARGIN + 246.0)
		enemy_tuning_panel.size = Vector2(414.0, 192.0)


func _position_hud_label(label: Label, x_position: float, y_position: float, width: float) -> void:
	if label == null:
		return
	label.position = Vector2(x_position, y_position)
	label.size = Vector2(width, 20.0)


func _get_combat_hud_rect() -> Rect2:
	var has_rect: bool = false
	var result: Rect2 = Rect2()
	for control: Control in [
		health_bar,
		soul_label,
		clear_label,
		drop_label,
		feel_label,
		hurt_label,
		exit_gate_label,
		boss_gate_label,
		respawn_label,
		reset_button,
	]:
		if control == null or not control.visible:
			continue
		var rect: Rect2 = control.get_global_rect()
		if not has_rect:
			result = rect
			has_rect = true
		else:
			result = _merge_rects(result, rect)
	return result if has_rect else Rect2()


func _merge_rects(first: Rect2, second: Rect2) -> Rect2:
	var left: float = minf(first.position.x, second.position.x)
	var top: float = minf(first.position.y, second.position.y)
	var right: float = maxf(first.end.x, second.end.x)
	var bottom: float = maxf(first.end.y, second.end.y)
	return Rect2(Vector2(left, top), Vector2(right - left, bottom - top))


func _add_visible_runtime_ui_rect(rects: Dictionary, rect_name: String, control: Control) -> void:
	if control == null or not control.visible:
		return
	rects[rect_name] = control.get_global_rect()


func _set_checkpoint_position(next_position: Vector2) -> void:
	_checkpoint_position = next_position
	if checkpoint != null:
		checkpoint.global_position = _checkpoint_position
	if _respawn_count == 0:
		_last_respawn_position = _checkpoint_position
	_update_respawn_visuals()


func _reset_respawn_state() -> void:
	_pending_respawn = false
	_respawn_count = 0
	_last_respawn_reason = "initial"
	_last_death_position = Vector2.ZERO
	_last_respawn_position = _checkpoint_position
	_update_respawn_visuals()


func _update_respawn_visuals() -> void:
	if checkpoint != null:
		checkpoint.global_position = _checkpoint_position
	if checkpoint_body != null:
		if _pending_respawn:
			checkpoint_body.color = Color(0.28, 0.46, 0.68, 0.88)
		elif _respawn_count > 0:
			checkpoint_body.color = Color(0.14, 0.36, 0.48, 0.82)
		else:
			checkpoint_body.color = Color(0.10, 0.24, 0.34, 0.74)
	if respawn_label != null:
		var respawn_text: String = "PENDING" if _pending_respawn else _last_respawn_reason.to_upper()
		respawn_label.text = "RESPAWN %d | %s" % [_respawn_count, respawn_text]


func _on_player_died() -> void:
	if _pending_respawn:
		return
	_pending_respawn = true
	if player is Node2D:
		_last_death_position = (player as Node2D).global_position
	_record_combat_timeline_event("player_death", {
		"death_position": _vector2_to_event_data(_last_death_position),
		"respawn_position": _vector2_to_event_data(_checkpoint_position),
	})
	_update_respawn_visuals()
	call_deferred("_respawn_player_from_checkpoint")


func _respawn_player_from_checkpoint() -> void:
	if player == null or not is_instance_valid(player):
		_pending_respawn = false
		_update_respawn_visuals()
		return

	_remove_defeated_spawned_enemies()
	if player.has_method("respawn_at"):
		player.call("respawn_at", _checkpoint_position)
	elif player is Node2D:
		(player as Node2D).global_position = _checkpoint_position

	_pending_respawn = false
	_respawn_count += 1
	_last_respawn_reason = "player_died"
	_last_respawn_position = _checkpoint_position
	_record_combat_timeline_event("player_respawned", {
		"respawn_count": _respawn_count,
		"respawn_position": _vector2_to_event_data(_last_respawn_position),
	})
	_reset_hit_feel_feedback()
	_update_hud()
	_emit_room_progress_changed("player_respawned")


func _update_exit_gate_visuals() -> void:
	if exit_gate_body != null:
		if _exit_gate_activated:
			exit_gate_body.color = Color(0.22, 0.38, 0.62, 0.94)
		elif _exit_gate_unlocked:
			exit_gate_body.color = Color(0.24, 0.55, 0.42, 0.92)
		else:
			exit_gate_body.color = Color(0.16, 0.14, 0.12, 0.88)

	if exit_gate_label != null:
		if _exit_gate_activated:
			exit_gate_label.text = "EXIT USED -> %s" % exit_target_room_id
		elif _exit_gate_unlocked:
			if _is_actor_inside_exit_gate_range(player):
				exit_gate_label.text = "EXIT OPEN | PRESS ENTER"
			else:
				exit_gate_label.text = "EXIT OPEN -> %s" % exit_target_room_id
		else:
			exit_gate_label.text = "EXIT LOCKED"


func _update_boss_gate_visuals() -> void:
	if boss_gate_body != null:
		if _boss_gate_activated:
			boss_gate_body.color = Color(0.22, 0.32, 0.58, 0.94)
		elif _boss_gate_unlocked:
			boss_gate_body.color = Color(0.18, 0.42, 0.72, 0.92)
		else:
			boss_gate_body.color = Color(0.10, 0.12, 0.18, 0.88)

	if boss_gate_label != null:
		if _boss_gate_activated:
			boss_gate_label.text = "BOSS GATE USED -> %s" % boss_gate_target_room_id
		elif _boss_gate_unlocked:
			if _is_actor_inside_boss_gate_range(player):
				boss_gate_label.text = "BOSS GATE OPEN | PRESS ENTER"
			else:
				boss_gate_label.text = "BOSS GATE OPEN -> %s" % boss_gate_target_room_id
		else:
			boss_gate_label.text = "BOSS GATE LOCKED"


func _update_route_guidance_visuals() -> void:
	if route_guidance_root == null:
		return
	var boss_arrow_visible: bool = _boss_gate_unlocked and not _boss_gate_activated
	var exit_arrow_visible: bool = _exit_gate_unlocked and not _exit_gate_activated
	route_guidance_root.visible = boss_arrow_visible or exit_arrow_visible
	if boss_gate_guide_arrow != null:
		boss_gate_guide_arrow.visible = boss_arrow_visible
		if boss_gate != null:
			boss_gate_guide_arrow.position = boss_gate.global_position + Vector2(0.0, -92.0)
		boss_gate_guide_arrow.color = Color(0.35, 0.68, 1.0, 0.84) if boss_arrow_visible else Color(0.20, 0.24, 0.30, 0.30)
	if exit_gate_guide_arrow != null:
		exit_gate_guide_arrow.visible = exit_arrow_visible
		if exit_gate != null:
			exit_gate_guide_arrow.position = exit_gate.global_position + Vector2(0.0, -86.0)
		exit_gate_guide_arrow.color = Color(0.44, 0.88, 0.58, 0.78) if exit_arrow_visible else Color(0.20, 0.24, 0.30, 0.30)


func _is_actor_inside_exit_gate_range(actor: Node) -> bool:
	var actor_node: Node = actor
	if actor_node == null:
		actor_node = player
	if actor_node == null or exit_gate == null:
		return false
	if not actor_node is Node2D:
		return false

	var actor_position: Vector2 = (actor_node as Node2D).global_position
	var distance_to_gate: float = actor_position.distance_to(exit_gate.global_position)
	return distance_to_gate <= exit_gate_interaction_radius


func _is_actor_inside_boss_gate_range(actor: Node) -> bool:
	var actor_node: Node = actor
	if actor_node == null:
		actor_node = player
	if actor_node == null or boss_gate == null:
		return false
	if not actor_node is Node2D:
		return false

	var actor_position: Vector2 = (actor_node as Node2D).global_position
	var distance_to_gate: float = actor_position.distance_to(boss_gate.global_position)
	return distance_to_gate <= boss_gate_interaction_radius


func _on_player_attack_hit_confirmed(feedback: Dictionary) -> void:
	last_hit_confirmed = true
	last_hit_target_id = String(feedback.get("last_hit_target_id", ""))
	last_hit_damage = int(feedback.get("last_hit_damage", 0))
	last_hit_position = feedback.get("last_hit_position", Vector2.ZERO) as Vector2
	_trigger_hit_stop(float(feedback.get("last_hit_stop_duration", 0.06)))
	_trigger_camera_shake()
	_trigger_slash_particles(last_hit_position)
	_play_hit_sound()
	_update_hud()


func _on_player_hurt_received(feedback: Dictionary) -> void:
	player_hurt_received = true
	_comparison_player_hit_count += 1
	last_player_hurt_damage = int(feedback.get("last_hurt_damage", 0))
	player_invulnerability_flicker_active = bool(feedback.get("invulnerability_flicker_active", false))
	var source_position: Vector2 = feedback.get("last_hurt_source_position", Vector2.ZERO) as Vector2
	_record_combat_timeline_event("player_hit", {
		"damage": last_player_hurt_damage,
		"source_id": _nearest_enemy_id_to_position(source_position),
		"source_position": _vector2_to_event_data(source_position),
		"current_hp": _get_player_current_hp(player),
		"hit_count": _comparison_player_hit_count,
	})
	_trigger_player_hurt_stop(float(feedback.get("last_hurt_stop_duration", 0.055)))
	_play_player_hurt_sound()
	_trigger_health_bar_shake()
	_update_comparison_metrics_label()
	_update_hud()


func _trigger_hit_stop(duration: float) -> void:
	if hit_stop_time_left <= 0.0:
		_hit_stop_previous_time_scale = Engine.time_scale
	hit_stop_time_left = max(hit_stop_time_left, max(duration, 0.0))
	if hit_stop_time_left > 0.0:
		Engine.time_scale = min(Engine.time_scale, hit_stop_time_scale)
		hit_stop_pulse_count += 1


func _trigger_player_hurt_stop(duration: float) -> void:
	_trigger_hit_stop(duration)
	hurt_stop_pulse_count += 1


func _trigger_camera_shake() -> void:
	shake_time_left = max(shake_time_left, hit_shake_duration)
	shake_pulse_count += 1


func _trigger_slash_particles(hit_position: Vector2) -> void:
	if hit_slash_particles == null:
		return
	hit_slash_particles.global_position = hit_position
	hit_slash_particles.emitting = false
	hit_slash_particles.restart()
	hit_slash_particles.emitting = true
	slash_particle_count += 1


func _play_hit_sound() -> void:
	if hit_sound == null:
		return
	hit_sound.stop()
	if DisplayServer.get_name() != "headless":
		hit_sound.play()
	hit_sound_count += 1


func _play_player_hurt_sound() -> void:
	if player_hurt_sound == null:
		return
	player_hurt_sound.stop()
	if DisplayServer.get_name() != "headless":
		player_hurt_sound.play()
	hurt_sound_count += 1


func _trigger_health_bar_shake() -> void:
	health_bar_shake_time_left = max(health_bar_shake_time_left, health_bar_shake_duration)
	health_bar_shake_count += 1
	_update_health_bar_shake()


func _process_hit_feel(delta: float) -> void:
	var unscaled_delta: float = delta
	if Engine.time_scale > 0.001:
		unscaled_delta = delta / Engine.time_scale

	if hit_stop_time_left > 0.0:
		hit_stop_time_left = max(hit_stop_time_left - unscaled_delta, 0.0)
		if is_zero_approx(hit_stop_time_left):
			Engine.time_scale = _hit_stop_previous_time_scale

	if shake_time_left > 0.0:
		shake_time_left = max(shake_time_left - unscaled_delta, 0.0)
		_update_camera_shake()
	else:
		_reset_camera_offset()


func _process_player_hurt_feedback(delta: float) -> void:
	var unscaled_delta: float = delta
	if Engine.time_scale > 0.001:
		unscaled_delta = delta / Engine.time_scale

	if health_bar_shake_time_left > 0.0:
		health_bar_shake_time_left = max(health_bar_shake_time_left - unscaled_delta, 0.0)
		_update_health_bar_shake()
	else:
		_reset_health_bar_position()

	if player != null and is_instance_valid(player) and player.has_method("get_player_hurt_feel_state"):
		var hurt_state: Dictionary = player.call("get_player_hurt_feel_state") as Dictionary
		player_invulnerability_flicker_active = bool(hurt_state.get("invulnerability_flicker_active", false))


func _process_exit_gate_input() -> void:
	if Input.is_action_just_pressed("ui_accept"):
		if _boss_gate_unlocked and not _boss_gate_activated and _is_actor_inside_boss_gate_range(player):
			handle_boss_gate_interact()
			return
		handle_exit_gate_interact()


func _update_camera_shake() -> void:
	if combat_camera == null:
		return
	var strength_alpha: float = 0.0
	if hit_shake_duration > 0.001:
		strength_alpha = shake_time_left / hit_shake_duration
	var tick: float = float(Time.get_ticks_msec())
	var shake_offset: Vector2 = Vector2(
		sin(tick * 0.075) * hit_shake_strength * strength_alpha,
		cos(tick * 0.097) * hit_shake_strength * strength_alpha
	)
	combat_camera.offset = _camera_base_offset + shake_offset


func _reset_camera_offset() -> void:
	if combat_camera != null:
		combat_camera.offset = _camera_base_offset


func _update_health_bar_shake() -> void:
	if health_bar == null:
		return
	var strength_alpha: float = 1.0
	if health_bar_shake_time_left > 0.0:
		if health_bar_shake_duration > 0.001:
			strength_alpha = health_bar_shake_time_left / health_bar_shake_duration
	var tick: float = float(Time.get_ticks_msec())
	var shake_offset: Vector2 = Vector2(
		cos(tick * 0.11) * health_bar_shake_strength_x * strength_alpha,
		sin(tick * 0.17) * health_bar_shake_strength_y * strength_alpha
	)
	if shake_offset.length() <= 0.01:
		shake_offset = Vector2(health_bar_shake_strength_x * strength_alpha, 0.0)
	health_bar.position = _health_bar_base_position + shake_offset


func _reset_health_bar_position() -> void:
	if health_bar != null:
		health_bar.position = _health_bar_base_position


func _reset_hit_feel_feedback() -> void:
	last_hit_confirmed = false
	last_hit_target_id = ""
	last_hit_damage = 0
	last_hit_position = Vector2.ZERO
	hit_stop_time_left = 0.0
	shake_time_left = 0.0
	health_bar_shake_time_left = 0.0
	hit_stop_pulse_count = 0
	shake_pulse_count = 0
	slash_particle_count = 0
	hit_sound_count = 0
	hurt_stop_pulse_count = 0
	hurt_sound_count = 0
	health_bar_shake_count = 0
	player_hurt_received = false
	last_player_hurt_damage = 0
	player_invulnerability_flicker_active = false
	Engine.time_scale = _hit_stop_previous_time_scale
	_reset_camera_offset()
	_reset_health_bar_position()
	if hit_slash_particles != null:
		hit_slash_particles.emitting = false


func get_hit_feel_debug_state() -> Dictionary:
	var attack_phase: String = "ready"
	var combo_step: int = 0
	var player_hit_confirmed: bool = last_hit_confirmed
	var player_hit_count: int = 0
	if player != null and is_instance_valid(player):
		if player.has_method("get_player_attack_flow_state"):
			var flow_state: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
			attack_phase = String(flow_state.get("phase", attack_phase))
			combo_step = int(flow_state.get("combo_step", combo_step))
		if player.has_method("get_player_hit_feel_state"):
			var player_feel: Dictionary = player.call("get_player_hit_feel_state") as Dictionary
			player_hit_confirmed = bool(player_feel.get("hit_confirmed", player_hit_confirmed))
			player_hit_count = int(player_feel.get("hit_confirm_count", 0))

	return {
		"attack_phase": attack_phase,
		"combo_step": combo_step,
		"hit_confirmed": player_hit_confirmed,
		"hit_confirm_count": player_hit_count,
		"last_hit_target_id": last_hit_target_id,
		"last_hit_damage": last_hit_damage,
		"last_hit_position": last_hit_position,
		"hit_stop_time_left": hit_stop_time_left,
		"shake_time_left": shake_time_left,
		"hit_stop_pulse_count": hit_stop_pulse_count,
		"shake_pulse_count": shake_pulse_count,
		"slash_particle_count": slash_particle_count,
		"hit_sound_count": hit_sound_count,
	}


func get_player_hurt_debug_state() -> Dictionary:
	var hurt_received_state: bool = player_hurt_received
	var hurt_count: int = 0
	var hurt_flash_active: bool = false
	var invulnerability_flicker: bool = player_invulnerability_flicker_active
	if player != null and is_instance_valid(player) and player.has_method("get_player_hurt_feel_state"):
		var player_hurt: Dictionary = player.call("get_player_hurt_feel_state") as Dictionary
		hurt_received_state = bool(player_hurt.get("hurt_received", hurt_received_state))
		hurt_count = int(player_hurt.get("hurt_received_count", 0))
		hurt_flash_active = bool(player_hurt.get("hurt_flash_active", false))
		invulnerability_flicker = bool(player_hurt.get("invulnerability_flicker_active", invulnerability_flicker))

	return {
		"hurt_received": hurt_received_state,
		"hurt_received_count": hurt_count,
		"last_player_hurt_damage": last_player_hurt_damage,
		"hurt_flash_active": hurt_flash_active,
		"invulnerability_flicker_active": invulnerability_flicker,
		"hurt_stop_pulse_count": hurt_stop_pulse_count,
		"hurt_sound_count": hurt_sound_count,
		"health_bar_shake_count": health_bar_shake_count,
		"health_bar_shake_time_left": health_bar_shake_time_left,
	}


func _build_hit_sound_stream() -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 22050
	stream.stereo = false

	var sample_count: int = 1323
	var data: PackedByteArray = PackedByteArray()
	for index: int in range(sample_count):
		var progress: float = float(index) / float(sample_count)
		var time: float = float(index) / float(stream.mix_rate)
		var envelope: float = 1.0 - progress
		var tone: float = sin(time * TAU * 180.0) * 42.0
		var click: float = sin(time * TAU * 920.0) * 28.0
		var sample: int = int(clampf(128.0 + (tone + click) * envelope, 0.0, 255.0))
		data.append(sample)
	stream.data = data
	return stream


func _build_player_hurt_sound_stream() -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = 22050
	stream.stereo = false

	var sample_count: int = 1764
	var data: PackedByteArray = PackedByteArray()
	for index: int in range(sample_count):
		var progress: float = float(index) / float(sample_count)
		var time: float = float(index) / float(stream.mix_rate)
		var envelope: float = pow(1.0 - progress, 1.6)
		var thud: float = sin(time * TAU * 115.0) * 48.0
		var grit: float = sin(time * TAU * 310.0) * 18.0
		var sample: int = int(clampf(128.0 + (thud + grit) * envelope, 0.0, 255.0))
		data.append(sample)
	stream.data = data
	return stream
