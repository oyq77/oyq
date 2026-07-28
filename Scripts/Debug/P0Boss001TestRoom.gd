extends Node2D
class_name P0Boss001TestRoom

signal exit_gate_activated(target_room_id: String)
signal room_progress_changed(room_id: String, progress_state: Dictionary, reason: String)

const PLAYER_SCENE: PackedScene = preload("res://Scenes/Player.tscn")
const BOSS_SCENE: PackedScene = preload("res://Scenes/Enemies/P0Enemy.tscn")
const EnemyCatalogScript: GDScript = preload("res://Scripts/Enemies/EnemyCatalog.gd")
const ENTRY_SPAWN_POINTS: Dictionary = {
	"default": Vector2(156.0, 396.0),
	"from_p0_enemy_spawn_test": Vector2(150.0, 396.0),
}

@export var player_spawn_position: Vector2 = Vector2(156.0, 396.0)
@export var boss_reward_pickup_radius: float = 56.0
@export var return_target_room_id: String = "p0_enemy_spawn_test"
@export var return_gate_interaction_radius: float = 96.0

var previous_room_id: String = ""
var entry_reason: String = "initial_load"
var entry_spawn_id: String = "default"
var player: Node
var boss: Node
var boss_definition: Dictionary = {}
var pending_soul_drops: Array[Dictionary] = []
var boss_phase: int = 1
var boss_phase_warning_count: int = 0
var boss_attack_cycle_timer: float = 0.0
var boss_defeated: bool = false
var clear_reward_claimed: bool = false
var combat_timeline_events: Array[Dictionary] = []
var boss_root: Node2D
var soul_drop_root: Node2D
var boss_health_bar: ProgressBar
var boss_state_label: Label
var boss_phase_label: Label
var boss_warning_label: Label
var return_gate_label: Label
var victory_hint_label: Label
var soul_label: Label
var reset_button: Button

var _soul_drop_sequence: int = 0
var _combat_timeline_sequence: int = 0
var _combat_timeline_started_msec: int = 0
var return_gate: Area2D
var return_gate_body: Polygon2D
var victory_guidance_root: Node2D
var boss_drop_guide_arrow: Polygon2D
var return_gate_guide_arrow: Polygon2D
var _return_gate_unlocked: bool = false
var _return_gate_activated: bool = false


func _ready() -> void:
	add_to_group("p0_boss_test_room")
	_ensure_boss_definition()
	if _combat_timeline_started_msec <= 0 and combat_timeline_events.is_empty():
		_reset_combat_timeline()
	_build_room_visuals()
	_spawn_player()
	_build_hud()
	if not boss_defeated:
		_spawn_boss()
		_apply_boss_phase_tuning(1)
	_update_hud()


func _process(_delta: float) -> void:
	_process_boss_encounter(_delta)
	_process_return_gate_input()
	_update_hud()


func set_entry_context(previous_id: String, reason: String, spawn_id: String = "default") -> void:
	previous_room_id = previous_id
	entry_reason = reason
	entry_spawn_id = _normalize_entry_spawn_id(spawn_id)
	player_spawn_position = _get_entry_spawn_position(entry_spawn_id)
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


func get_room_progress_state() -> Dictionary:
	return {
		"schema_version": 1,
		"room_id": "p0_boss_001_test",
		"boss_defeated": boss_defeated,
		"clear_reward_claimed": clear_reward_claimed,
		"return_gate_unlocked": _return_gate_unlocked,
		"return_gate_activated": _return_gate_activated,
		"boss_phase": boss_phase,
		"boss_phase_warning_count": boss_phase_warning_count,
		"pending_soul_drops": pending_soul_drops.duplicate(true),
		"pending_drop_count": pending_soul_drops.size(),
		"player_soul": _get_player_soul(),
		"combat_timeline_state": get_combat_timeline_state(),
	}


func apply_room_progress_state(progress_state: Dictionary) -> void:
	if progress_state.is_empty():
		return

	boss_defeated = bool(progress_state.get("boss_defeated", boss_defeated))
	clear_reward_claimed = bool(progress_state.get("clear_reward_claimed", clear_reward_claimed))
	_return_gate_unlocked = bool(progress_state.get("return_gate_unlocked", _return_gate_unlocked))
	_return_gate_activated = bool(progress_state.get("return_gate_activated", _return_gate_activated))
	boss_phase = clampi(int(progress_state.get("boss_phase", boss_phase)), 1, 2)
	boss_phase_warning_count = max(int(progress_state.get("boss_phase_warning_count", boss_phase_warning_count)), 0)
	var combat_timeline_state_value: Variant = progress_state.get("combat_timeline_state", {})
	if combat_timeline_state_value is Dictionary:
		_restore_combat_timeline_state(combat_timeline_state_value as Dictionary)

	pending_soul_drops.clear()
	var pending_drops_value: Variant = progress_state.get("pending_soul_drops", [])
	if pending_drops_value is Array:
		for drop_value: Variant in pending_drops_value as Array:
			if drop_value is Dictionary:
				pending_soul_drops.append((drop_value as Dictionary).duplicate(true))
	_clear_soul_drop_nodes()
	for drop: Dictionary in pending_soul_drops:
		_spawn_soul_drop_node(drop)

	if boss_defeated:
		_kill_boss_actor()
		_unlock_return_gate(false)
	else:
		_return_gate_unlocked = false
		_return_gate_activated = false
	_update_victory_guidance_visuals()
	_update_hud()


func reset_room_progress_state() -> bool:
	reset_boss_encounter()
	return true


func get_boss_encounter_state() -> Dictionary:
	var max_hp_value: int = int(boss_definition.get("max_hp", 0))
	var current_hp_value: int = 0
	var boss_alive: bool = boss != null and is_instance_valid(boss) and not bool(boss.get("is_dead"))
	var boss_action_state: String = "NONE"
	var attack_windup_value: float = float(boss_definition.get("attack_windup", 0.0))
	var attack_active_time_value: float = float(boss_definition.get("attack_active_time", 0.0))
	var attack_recovery_value: float = float(boss_definition.get("attack_recovery", 0.0))
	if boss_alive:
		current_hp_value = int(boss.get("current_hp"))
		var ai_state: Dictionary = boss.call("get_ai_layer_state") as Dictionary
		boss_action_state = String(ai_state.get("action_state", boss_action_state))
		attack_windup_value = float(boss.get("attack_windup"))
		attack_active_time_value = float(boss.get("attack_active_time"))
		attack_recovery_value = float(boss.get("attack_recovery"))
	return {
		"boss_id": String(boss_definition.get("id", "boss_001")),
		"boss_name": String(boss_definition.get("display_name", "Crystal Guardian")),
		"boss_alive": boss_alive,
		"boss_defeated": boss_defeated,
		"boss_phase": boss_phase,
		"phase_name": _boss_phase_name(),
		"boss_action_state": boss_action_state,
		"phase_warning_count": boss_phase_warning_count,
		"current_hp": current_hp_value,
		"max_hp": max_hp_value,
		"attack_windup": attack_windup_value,
		"attack_active_time": attack_active_time_value,
		"attack_recovery": attack_recovery_value,
		"pending_drop_count": pending_soul_drops.size(),
		"clear_reward_claimed": clear_reward_claimed,
		"return_gate_unlocked": _return_gate_unlocked,
		"return_gate_activated": _return_gate_activated,
		"clear_reward": int(boss_definition.get("clear_reward", 0)),
		"soul_reward": int(boss_definition.get("soul_reward", 0)),
		"expected_total_reward": _expected_total_reward(),
		"player_soul": _get_player_soul(),
	}


func get_victory_guidance_state() -> Dictionary:
	var targets: Array[Dictionary] = []
	if boss_defeated and pending_soul_drops.size() > 0:
		targets.append(_build_victory_guidance_target(
			"boss_drop",
			"Boss Drop",
			_first_pending_drop_position(),
			"VictoryGuidance/BossDropGuideArrow",
			1,
			"collect"
		))
	if boss_defeated and _return_gate_unlocked and not _return_gate_activated:
		targets.append(_build_victory_guidance_target(
			"return_gate",
			"Return Gate",
			_return_gate_position(),
			"VictoryGuidance/ReturnGateGuideArrow",
			2,
			"return"
		))

	var active: bool = not targets.is_empty()
	var status_text: String = "VICTORY LOCKED"
	if boss_defeated and pending_soul_drops.size() > 0:
		status_text = "VICTORY COLLECT DROP"
	elif boss_defeated and _return_gate_unlocked and not _return_gate_activated:
		status_text = "VICTORY RETURN READY"
	elif boss_defeated and _return_gate_activated:
		status_text = "VICTORY RETURNED"
	return {
		"schema_version": 1,
		"status_text": status_text,
		"active": active,
		"target_count": targets.size(),
		"targets": targets,
		"boss_defeated": boss_defeated,
		"pending_drop_count": pending_soul_drops.size(),
		"return_gate_unlocked": _return_gate_unlocked,
		"return_gate_activated": _return_gate_activated,
		"hint_text": _build_victory_guidance_hint_text(status_text),
	}


func _build_victory_guidance_target(
		target_id: String,
		label_text: String,
		target_position: Vector2,
		arrow_node_path: String,
		priority: int,
		action_text: String
) -> Dictionary:
	var player_position: Vector2 = Vector2.ZERO
	if player is Node2D:
		player_position = (player as Node2D).global_position
	return {
		"id": target_id,
		"label": label_text,
		"priority": priority,
		"action": action_text,
		"node_path": arrow_node_path,
		"position": target_position,
		"distance_to_player": player_position.distance_to(target_position),
	}


func _first_pending_drop_position() -> Vector2:
	if pending_soul_drops.is_empty():
		return Vector2(760.0, 402.0)
	var drop: Dictionary = pending_soul_drops[0]
	return drop.get("position", Vector2(760.0, 402.0)) as Vector2


func _return_gate_position() -> Vector2:
	if return_gate != null:
		return return_gate.global_position
	return Vector2(1168.0, 360.0)


func _build_victory_guidance_hint_text(status_text: String) -> String:
	match status_text:
		"VICTORY COLLECT DROP":
			return "VICTORY | COLLECT BOSS DROP"
		"VICTORY RETURN READY":
			return "VICTORY | RETURN OPEN"
		"VICTORY RETURNED":
			return "VICTORY | RETURN USED"
		_:
			return "VICTORY | LOCKED"


func reset_boss_encounter() -> void:
	boss_phase = 1
	boss_phase_warning_count = 0
	boss_attack_cycle_timer = 0.0
	boss_defeated = false
	clear_reward_claimed = false
	_return_gate_unlocked = false
	_return_gate_activated = false
	pending_soul_drops.clear()
	_clear_soul_drop_nodes()
	_kill_boss_actor()
	_reset_combat_timeline()
	_spawn_boss()
	if player is Node2D:
		(player as Node2D).global_position = player_spawn_position
	_apply_boss_phase_tuning(1)
	_update_exit_gate_visuals()
	_update_victory_guidance_visuals()
	_update_hud()


func collect_all_pending_drops(player_node: Node = null) -> void:
	var collector: Node = player_node if player_node != null else player
	if collector == null:
		return
	var stats: Resource = collector.get("stats") as Resource
	if stats == null or not stats.has_method("add_soul"):
		return

	var total: int = 0
	var drop_count: int = pending_soul_drops.size()
	for drop: Dictionary in pending_soul_drops:
		total += int(drop.get("amount", 0))
	pending_soul_drops.clear()
	_clear_soul_drop_nodes()
	if total > 0:
		stats.call("add_soul", total)
		_record_combat_timeline_event("soul_drops_collected", {
			"drop_count": drop_count,
			"amount": total,
			"player_soul": _get_player_soul(),
			"collection_mode": "boss_batch",
		})
	_emit_room_progress_changed("boss_drops_collected")
	_update_victory_guidance_visuals()
	_update_hud()


func _spawn_player() -> void:
	player = PLAYER_SCENE.instantiate()
	player.name = "Player"
	(player as Node2D).global_position = player_spawn_position
	add_child(player)


func _spawn_boss() -> void:
	_ensure_boss_definition()
	var definitions: Array[Dictionary] = EnemyCatalogScript.get_p0_boss_definitions()
	if definitions.is_empty():
		return
	boss_definition = definitions[0].duplicate(true)

	boss = BOSS_SCENE.instantiate()
	boss.name = "Boss001"
	if boss.has_method("configure"):
		boss.call("configure", boss_definition)
	(boss as Node2D).global_position = boss_definition.get("spawn_position", Vector2(760.0, 402.0)) as Vector2
	boss.add_to_group("boss")
	boss.add_to_group("p0_boss")
	boss.connect("died", Callable(self, "_on_boss_died").bind(boss))
	boss_root.add_child(boss)
	boss_attack_cycle_timer = 0.18
	_return_gate_unlocked = false
	_return_gate_activated = false
	_record_combat_timeline_event("boss_spawned", {
		"boss_id": String(boss_definition.get("id", "boss_001")),
		"boss_name": String(boss_definition.get("display_name", "Crystal Guardian")),
		"boss_phase": boss_phase,
		"max_hp": int(boss_definition.get("max_hp", 0)),
	})


func _on_boss_died(boss_id: String, defeated_boss: Node) -> void:
	if boss_defeated:
		return
	boss_defeated = true
	var drop_position: Vector2 = Vector2(760.0, 402.0)
	if defeated_boss != null and is_instance_valid(defeated_boss):
		drop_position = (defeated_boss as Node2D).global_position
	_record_combat_timeline_event("boss_defeated", {
		"boss_id": boss_id,
		"boss_name": String(boss_definition.get("display_name", "Crystal Guardian")),
		"boss_phase": boss_phase,
		"phase_name": _boss_phase_name(),
		"position": _vector2_to_event_data(drop_position),
	})
	_spawn_boss_soul_drop(boss_id, int(boss_definition.get("soul_reward", 0)), drop_position)
	_claim_clear_reward()
	_unlock_return_gate()
	_emit_room_progress_changed("boss_defeated")
	_update_victory_guidance_visuals()
	_update_hud()


func _claim_clear_reward() -> void:
	if clear_reward_claimed:
		return
	clear_reward_claimed = true
	var stats: Resource = player.get("stats") as Resource if player != null else null
	if stats != null and stats.has_method("add_soul"):
		stats.call("add_soul", int(boss_definition.get("clear_reward", 0)))
	_record_combat_timeline_event("clear_reward_claimed", {
		"boss_id": String(boss_definition.get("id", "boss_001")),
		"amount": int(boss_definition.get("clear_reward", 0)),
		"player_soul": _get_player_soul(),
	})
	_emit_room_progress_changed("clear_reward_claimed")


func _spawn_boss_soul_drop(boss_id: String, amount: int, drop_position: Vector2) -> void:
	if amount <= 0:
		return
	_soul_drop_sequence += 1
	var node_name: String = "BossSoulDrop_%03d" % _soul_drop_sequence
	var drop: Dictionary = {
		"drop_id": "%s_%03d" % [boss_id, _soul_drop_sequence],
		"enemy_id": boss_id,
		"amount": amount,
		"position": drop_position,
		"node_name": node_name,
	}
	pending_soul_drops.append(drop)
	_spawn_soul_drop_node(drop)
	_record_combat_timeline_event("soul_drop_spawned", {
		"drop_id": String(drop.get("drop_id", "")),
		"boss_id": boss_id,
		"enemy_id": boss_id,
		"amount": amount,
		"position": _vector2_to_event_data(drop_position),
		"pending_drop_count": pending_soul_drops.size(),
	})
	_emit_room_progress_changed("boss_drop_spawned")


func _spawn_soul_drop_node(drop: Dictionary) -> void:
	if soul_drop_root == null:
		return
	var area: Area2D = Area2D.new()
	area.name = String(drop.get("node_name", "BossSoulDrop"))
	area.global_position = drop.get("position", Vector2.ZERO) as Vector2
	area.add_to_group("p0_soul_drop")
	soul_drop_root.add_child(area)

	var shape: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = boss_reward_pickup_radius
	shape.shape = circle
	area.add_child(shape)

	var body: Polygon2D = Polygon2D.new()
	body.name = "SoulDropVisual"
	body.polygon = PackedVector2Array([
		Vector2(0.0, -12.0),
		Vector2(11.0, -3.0),
		Vector2(7.0, 10.0),
		Vector2(-7.0, 10.0),
		Vector2(-11.0, -3.0),
	])
	body.color = Color(0.38, 0.72, 0.95, 0.92)
	area.add_child(body)


func _kill_boss_actor() -> void:
	if boss != null and is_instance_valid(boss):
		boss.queue_free()
	boss = null


func _unlock_return_gate(record_event: bool = true) -> void:
	_return_gate_unlocked = true
	_return_gate_activated = false
	if record_event:
		_record_combat_timeline_event("return_gate_unlocked", {
			"target_room_id": return_target_room_id,
			"boss_id": String(boss_definition.get("id", "boss_001")),
			"boss_defeated": boss_defeated,
		})
	_update_exit_gate_visuals()
	_update_victory_guidance_visuals()


func get_exit_gate_state() -> Dictionary:
	var gate_position: Vector2 = Vector2.ZERO
	if return_gate != null:
		gate_position = return_gate.global_position
	return {
		"unlocked": _return_gate_unlocked,
		"activated": _return_gate_activated,
		"target_room_id": return_target_room_id,
		"interaction_radius": return_gate_interaction_radius,
		"player_in_range": _is_actor_inside_exit_gate_range(player),
		"position": gate_position,
	}


func attempt_exit_gate(actor: Node = null) -> bool:
	if _return_gate_activated:
		_update_exit_gate_visuals()
		return false
	if not _return_gate_unlocked:
		_update_exit_gate_visuals()
		return false
	if not _is_actor_inside_exit_gate_range(actor):
		_update_exit_gate_visuals()
		return false

	_return_gate_activated = true
	_record_combat_timeline_event("return_gate_activated", {
		"target_room_id": return_target_room_id,
		"player_in_range": true,
	})
	_update_exit_gate_visuals()
	_update_victory_guidance_visuals()
	exit_gate_activated.emit(return_target_room_id)
	_emit_room_progress_changed("return_gate_activated")
	return true


func handle_exit_gate_interact() -> bool:
	return attempt_exit_gate(player)


func _is_actor_inside_exit_gate_range(actor: Node) -> bool:
	var actor_node: Node = actor
	if actor_node == null:
		actor_node = player
	if actor_node == null or return_gate == null:
		return false
	if not actor_node is Node2D:
		return false

	var actor_position: Vector2 = (actor_node as Node2D).global_position
	var distance_to_gate: float = actor_position.distance_to(return_gate.global_position)
	return distance_to_gate <= return_gate_interaction_radius


func _build_room_visuals() -> void:
	var camera: Camera2D = Camera2D.new()
	camera.name = "P0BossCamera"
	camera.position = Vector2(640.0, 330.0)
	camera.enabled = true
	add_child(camera)

	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.name = "BossArenaFloor"
	add_child(floor_body)

	var floor_shape: CollisionShape2D = CollisionShape2D.new()
	var floor_rect: RectangleShape2D = RectangleShape2D.new()
	floor_rect.size = Vector2(1180.0, 44.0)
	floor_shape.shape = floor_rect
	floor_shape.position = Vector2(640.0, 444.0)
	floor_body.add_child(floor_shape)

	var floor_visual: Polygon2D = Polygon2D.new()
	floor_visual.name = "FloorVisual"
	floor_visual.polygon = PackedVector2Array([
		Vector2(32.0, 422.0),
		Vector2(1248.0, 422.0),
		Vector2(1248.0, 476.0),
		Vector2(32.0, 476.0),
	])
	floor_visual.color = Color(0.12, 0.11, 0.10, 1.0)
	add_child(floor_visual)

	boss_root = Node2D.new()
	boss_root.name = "BossRoot"
	add_child(boss_root)

	soul_drop_root = Node2D.new()
	soul_drop_root.name = "BossSoulDrops"
	add_child(soul_drop_root)

	return_gate = Area2D.new()
	return_gate.name = "ExitGate"
	return_gate.global_position = Vector2(1168.0, 360.0)
	add_child(return_gate)

	var return_gate_shape: CollisionShape2D = CollisionShape2D.new()
	return_gate_shape.name = "ExitGateCollision"
	var return_gate_rectangle: RectangleShape2D = RectangleShape2D.new()
	return_gate_rectangle.size = Vector2(72.0, 136.0)
	return_gate_shape.shape = return_gate_rectangle
	return_gate.add_child(return_gate_shape)

	return_gate_body = Polygon2D.new()
	return_gate_body.name = "ExitGateBody"
	return_gate_body.polygon = PackedVector2Array([
		Vector2(-34.0, 68.0),
		Vector2(-34.0, -18.0),
		Vector2(-24.0, -48.0),
		Vector2(-2.0, -64.0),
		Vector2(22.0, -48.0),
		Vector2(34.0, -18.0),
		Vector2(34.0, 68.0),
	])
	return_gate_body.color = Color(0.14, 0.14, 0.12, 0.88)
	return_gate_body.z_index = -38
	return_gate.add_child(return_gate_body)
	_build_victory_guidance_nodes()
	_update_exit_gate_visuals()
	_update_victory_guidance_visuals()


func _build_victory_guidance_nodes() -> void:
	victory_guidance_root = get_node_or_null("VictoryGuidance") as Node2D
	if victory_guidance_root == null:
		victory_guidance_root = Node2D.new()
		victory_guidance_root.name = "VictoryGuidance"
		victory_guidance_root.visible = false
		add_child(victory_guidance_root)

	boss_drop_guide_arrow = victory_guidance_root.get_node_or_null("BossDropGuideArrow") as Polygon2D
	if boss_drop_guide_arrow == null:
		boss_drop_guide_arrow = Polygon2D.new()
		boss_drop_guide_arrow.name = "BossDropGuideArrow"
		boss_drop_guide_arrow.polygon = PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(-16.0, -24.0),
			Vector2(-5.0, -20.0),
			Vector2(-5.0, -42.0),
			Vector2(5.0, -42.0),
			Vector2(5.0, -20.0),
			Vector2(16.0, -24.0),
		])
		boss_drop_guide_arrow.color = Color(0.44, 0.78, 1.0, 0.88)
		boss_drop_guide_arrow.z_index = 140
		victory_guidance_root.add_child(boss_drop_guide_arrow)

	return_gate_guide_arrow = victory_guidance_root.get_node_or_null("ReturnGateGuideArrow") as Polygon2D
	if return_gate_guide_arrow == null:
		return_gate_guide_arrow = Polygon2D.new()
		return_gate_guide_arrow.name = "ReturnGateGuideArrow"
		return_gate_guide_arrow.polygon = PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(-18.0, -28.0),
			Vector2(-5.0, -22.0),
			Vector2(-5.0, -48.0),
			Vector2(5.0, -48.0),
			Vector2(5.0, -22.0),
			Vector2(18.0, -28.0),
		])
		return_gate_guide_arrow.color = Color(0.48, 0.88, 0.60, 0.82)
		return_gate_guide_arrow.z_index = 138
		victory_guidance_root.add_child(return_gate_guide_arrow)


func _build_hud() -> void:
	var hud_layer: CanvasLayer = CanvasLayer.new()
	hud_layer.name = "HUDLayer"
	add_child(hud_layer)

	var hud: Control = Control.new()
	hud.name = "HUD"
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(hud)

	boss_health_bar = ProgressBar.new()
	boss_health_bar.name = "BossHealthBar"
	boss_health_bar.position = Vector2(336.0, 30.0)
	boss_health_bar.size = Vector2(608.0, 24.0)
	boss_health_bar.show_percentage = false
	hud.add_child(boss_health_bar)

	boss_state_label = Label.new()
	boss_state_label.name = "BossStateLabel"
	boss_state_label.position = Vector2(336.0, 60.0)
	boss_state_label.size = Vector2(608.0, 28.0)
	hud.add_child(boss_state_label)

	boss_phase_label = Label.new()
	boss_phase_label.name = "BossPhaseLabel"
	boss_phase_label.position = Vector2(336.0, 92.0)
	boss_phase_label.size = Vector2(608.0, 28.0)
	hud.add_child(boss_phase_label)

	boss_warning_label = Label.new()
	boss_warning_label.name = "BossWarningLabel"
	boss_warning_label.position = Vector2(336.0, 124.0)
	boss_warning_label.size = Vector2(608.0, 28.0)
	hud.add_child(boss_warning_label)

	return_gate_label = Label.new()
	return_gate_label.name = "ReturnGateLabel"
	return_gate_label.position = Vector2(336.0, 156.0)
	return_gate_label.size = Vector2(608.0, 28.0)
	hud.add_child(return_gate_label)

	victory_hint_label = Label.new()
	victory_hint_label.name = "VictoryHintLabel"
	victory_hint_label.position = Vector2(336.0, 188.0)
	victory_hint_label.size = Vector2(608.0, 28.0)
	hud.add_child(victory_hint_label)

	soul_label = Label.new()
	soul_label.name = "SoulLabel"
	soul_label.position = Vector2(24.0, 24.0)
	soul_label.size = Vector2(160.0, 26.0)
	hud.add_child(soul_label)

	reset_button = Button.new()
	reset_button.name = "ResetBossButton"
	reset_button.text = "RESET"
	reset_button.position = Vector2(24.0, 58.0)
	reset_button.size = Vector2(108.0, 32.0)
	reset_button.pressed.connect(Callable(self, "reset_boss_encounter"))
	hud.add_child(reset_button)


func _update_hud() -> void:
	var state: Dictionary = get_boss_encounter_state()
	if boss_health_bar != null:
		boss_health_bar.max_value = max(float(state.get("max_hp", 1)), 1.0)
		boss_health_bar.value = clampf(float(state.get("current_hp", 0)), 0.0, boss_health_bar.max_value)
	if boss_state_label != null:
		var defeated_text: String = "YES" if bool(state.get("boss_defeated", false)) else "NO"
		boss_state_label.text = "BOSS_001 CRYSTAL GUARDIAN | HP %d/%d | %s | DEFEATED %s | DROPS %d" % [
			int(state.get("current_hp", 0)),
			int(state.get("max_hp", 0)),
			String(state.get("boss_action_state", "NONE")),
			defeated_text,
			int(state.get("pending_drop_count", 0)),
		]
	if boss_phase_label != null:
		var phase_name: String = String(state.get("phase_name", "PHASE 1"))
		boss_phase_label.text = "BOSS PHASE %s | WINDUP %.2f | ACTIVE %.2f | RECOVERY %.2f" % [
			phase_name,
			float(state.get("attack_windup", 0.0)),
			float(state.get("attack_active_time", 0.0)),
			float(state.get("attack_recovery", 0.0)),
		]
	if boss_warning_label != null:
		var action_state: String = String(state.get("boss_action_state", "NONE"))
		var warning_text: String = "WARNING: %s" % action_state if action_state == "WINDUP" else "READY"
		boss_warning_label.text = warning_text
		boss_warning_label.visible = action_state == "WINDUP"
	if return_gate_label != null:
		if _return_gate_activated:
			return_gate_label.text = "RETURN USED -> %s" % return_target_room_id
		elif _return_gate_unlocked:
			if _is_actor_inside_exit_gate_range(player):
				return_gate_label.text = "RETURN OPEN | PRESS ENTER"
			else:
				return_gate_label.text = "RETURN OPEN -> %s" % return_target_room_id
		else:
			return_gate_label.text = "RETURN LOCKED"
	if return_gate_body != null:
		if _return_gate_activated:
			return_gate_body.color = Color(0.22, 0.38, 0.62, 0.94)
		elif _return_gate_unlocked:
			return_gate_body.color = Color(0.24, 0.55, 0.42, 0.92)
		else:
			return_gate_body.color = Color(0.14, 0.14, 0.12, 0.88)
	if soul_label != null:
		soul_label.text = "SOUL %d" % _get_player_soul()
	_update_exit_gate_visuals()
	_update_victory_guidance_visuals()


func _clear_soul_drop_nodes() -> void:
	if soul_drop_root == null:
		return
	for child: Node in soul_drop_root.get_children():
		child.queue_free()


func _expected_total_reward() -> int:
	return int(boss_definition.get("soul_reward", 0)) + int(boss_definition.get("clear_reward", 0))


func _get_player_soul() -> int:
	if player == null:
		return 0
	var stats: Resource = player.get("stats") as Resource
	if stats == null:
		return 0
	return int(stats.get("soul"))


func _process_boss_encounter(delta: float) -> void:
	if boss == null or not is_instance_valid(boss) or boss_defeated:
		return

	var boss_hp: int = int(boss.get("current_hp"))
	var boss_max_hp: int = max(int(boss_definition.get("max_hp", 1)), 1)
	if boss_phase == 1 and boss_hp <= boss_max_hp / 2:
		_set_boss_phase(2)

	boss_attack_cycle_timer = max(boss_attack_cycle_timer - delta, 0.0)
	var ai_state: Dictionary = boss.call("get_ai_layer_state") as Dictionary
	var action_state: String = String(ai_state.get("action_state", "IDLE"))
	if action_state == "IDLE" and boss_attack_cycle_timer <= 0.0:
		if boss.has_method("force_ai_action") and player != null:
			boss.call("force_ai_action", player)
			boss_attack_cycle_timer = _boss_attack_cycle_duration()


func _set_boss_phase(phase: int) -> void:
	var previous_phase: int = boss_phase
	boss_phase = clampi(phase, 1, 2)
	if boss_phase == previous_phase:
		return
	boss_phase_warning_count += 1
	_apply_boss_phase_tuning(boss_phase)
	boss_attack_cycle_timer = min(boss_attack_cycle_timer, 0.12)
	_record_combat_timeline_event("boss_phase_shifted", {
		"boss_id": String(boss_definition.get("id", "boss_001")),
		"boss_phase": boss_phase,
		"phase_name": _boss_phase_name(),
		"warning_count": boss_phase_warning_count,
	})


func _apply_boss_phase_tuning(phase: int) -> void:
	if boss == null or not is_instance_valid(boss):
		return

	if phase <= 1:
		boss.set("attack_windup", float(boss_definition.get("attack_windup", 0.62)))
		boss.set("attack_active_time", float(boss_definition.get("attack_active_time", 0.32)))
		boss.set("attack_recovery", float(boss_definition.get("attack_recovery", 0.82)))
		boss.set("attack_damage", int(boss_definition.get("attack_damage", 18)))
		boss.set("contact_damage_cooldown", float(boss_definition.get("contact_damage_cooldown", 0.95)))
		boss.set("knockback_force", float(boss_definition.get("knockback_force", 360.0)))
	else:
		boss.set("attack_windup", 0.42)
		boss.set("attack_active_time", 0.36)
		boss.set("attack_recovery", 0.58)
		boss.set("attack_damage", 24)
		boss.set("contact_damage_cooldown", 0.72)
		boss.set("knockback_force", 420.0)


func _boss_phase_name() -> String:
	return "PHASE 2" if boss_phase >= 2 else "PHASE 1"


func _boss_attack_cycle_duration() -> float:
	return 1.05 if boss_phase >= 2 else 1.45


func _update_exit_gate_visuals() -> void:
	if return_gate_body != null:
		if _return_gate_activated:
			return_gate_body.color = Color(0.22, 0.38, 0.62, 0.94)
		elif _return_gate_unlocked:
			return_gate_body.color = Color(0.24, 0.55, 0.42, 0.92)
		else:
			return_gate_body.color = Color(0.14, 0.14, 0.12, 0.88)


func _update_victory_guidance_visuals() -> void:
	var state: Dictionary = get_victory_guidance_state()
	var active: bool = bool(state.get("active", false))
	if victory_guidance_root != null:
		victory_guidance_root.visible = active
	if boss_drop_guide_arrow != null:
		var show_drop: bool = _has_victory_guidance_target(state, "boss_drop")
		boss_drop_guide_arrow.visible = show_drop
		boss_drop_guide_arrow.position = _first_pending_drop_position() + Vector2(0.0, -52.0)
	if return_gate_guide_arrow != null:
		var show_return: bool = _has_victory_guidance_target(state, "return_gate")
		return_gate_guide_arrow.visible = show_return
		return_gate_guide_arrow.position = _return_gate_position() + Vector2(0.0, -88.0)
	if victory_hint_label != null:
		victory_hint_label.visible = boss_defeated
		victory_hint_label.text = String(state.get("hint_text", "VICTORY | LOCKED"))


func _has_victory_guidance_target(state: Dictionary, target_id: String) -> bool:
	var targets: Array = state.get("targets", []) as Array
	for target_value: Variant in targets:
		if not target_value is Dictionary:
			continue
		var target: Dictionary = target_value as Dictionary
		if String(target.get("id", "")) == target_id:
			return true
	return false


func _process_return_gate_input() -> void:
	if _return_gate_activated:
		return
	if not _return_gate_unlocked:
		return
	if Input.is_action_just_pressed("ui_accept"):
		handle_exit_gate_interact()


func _emit_room_progress_changed(progress_reason: String) -> void:
	room_progress_changed.emit("p0_boss_001_test", get_room_progress_state(), progress_reason)


func get_combat_timeline_state() -> Dictionary:
	return {
		"schema_version": 1,
		"room_id": "p0_boss_001_test",
		"started_at_msec": _combat_timeline_started_msec,
		"event_count": combat_timeline_events.size(),
		"events": combat_timeline_events.duplicate(true),
		"derived_metrics": _build_combat_timeline_metrics(),
	}


func _build_combat_timeline_metrics() -> Dictionary:
	var metrics: Dictionary = {
		"event_count": combat_timeline_events.size(),
		"boss_spawn_count": 0,
		"boss_phase_shift_count": 0,
		"boss_defeat_count": 0,
		"drop_spawn_count": 0,
		"drop_collection_count": 0,
		"clear_reward_count": 0,
		"return_gate_unlock_count": 0,
		"return_gate_activation_count": 0,
		"first_event_type": "",
		"last_event_type": "",
	}
	for event: Dictionary in combat_timeline_events:
		var event_type: String = String(event.get("event_type", ""))
		if String(metrics.get("first_event_type", "")).is_empty():
			metrics["first_event_type"] = event_type
		metrics["last_event_type"] = event_type
		match event_type:
			"boss_spawned":
				metrics["boss_spawn_count"] = int(metrics.get("boss_spawn_count", 0)) + 1
			"boss_phase_shifted":
				metrics["boss_phase_shift_count"] = int(metrics.get("boss_phase_shift_count", 0)) + 1
			"boss_defeated":
				metrics["boss_defeat_count"] = int(metrics.get("boss_defeat_count", 0)) + 1
			"soul_drop_spawned":
				metrics["drop_spawn_count"] = int(metrics.get("drop_spawn_count", 0)) + 1
			"soul_drops_collected":
				metrics["drop_collection_count"] = int(metrics.get("drop_collection_count", 0)) + 1
			"clear_reward_claimed":
				metrics["clear_reward_count"] = int(metrics.get("clear_reward_count", 0)) + 1
			"return_gate_unlocked":
				metrics["return_gate_unlock_count"] = int(metrics.get("return_gate_unlock_count", 0)) + 1
			"return_gate_activated":
				metrics["return_gate_activation_count"] = int(metrics.get("return_gate_activation_count", 0)) + 1
	return metrics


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
		"room_id": "p0_boss_001_test",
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


func _ensure_boss_definition() -> void:
	if not boss_definition.is_empty():
		return
	var definitions: Array[Dictionary] = EnemyCatalogScript.get_p0_boss_definitions()
	if definitions.is_empty():
		return
	boss_definition = definitions[0].duplicate(true)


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
	var spawn_value: Variant = ENTRY_SPAWN_POINTS.get(spawn_id, ENTRY_SPAWN_POINTS.get("default", Vector2(156.0, 396.0)))
	if spawn_value is Vector2:
		return spawn_value as Vector2
	return Vector2(156.0, 396.0)
