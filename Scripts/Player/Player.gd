extends CharacterBody2D
class_name Player

const PlayerStatsScript: GDScript = preload("res://Scripts/Player/PlayerStats.gd")
const SpriteSheetFramesScript: GDScript = preload("res://Scripts/Visual/SpriteSheetFrames.gd")
const CombatBoxDebugViewScript: GDScript = preload("res://Scripts/Combat/CombatBoxDebugView.gd")
const P0CombatTuningScript: GDScript = preload("res://Scripts/Combat/P0CombatTuning.gd")
const PLAYER_ACTION_PREFIX := "res://Assets/Characters/P0/ActionSheets/CHR_PLR_001"
const PLAYER_ACTION_FRAME_SIZE := Vector2i(192, 288)
const PLAYER_ATTACK_ACTIVE_FRAMES := [2, 3]
const INPUT_ATTACK := "attack"
const INPUT_MOVE_LEFT := "move_left"
const INPUT_MOVE_RIGHT := "move_right"

enum AttackPhase {
	READY,
	WINDUP,
	ACTIVE,
	RECOVERY,
}

signal damaged(current_hp: int, amount: int)
signal died
signal respawned(position: Vector2)
signal attack_hit_confirmed(feedback: Dictionary)
signal player_hurt_received(feedback: Dictionary)

@export var stats: Resource
@export var move_speed: float = 220.0
@export var knockback_y: float = -120.0

var is_dead: bool = false
var last_damage_taken: int = 0
var last_knockback: Vector2 = Vector2.ZERO
var facing_direction: float = 1.0
var _combat_debug: Node
var _attack_phase: AttackPhase = AttackPhase.READY
var _attack_timer: float = 0.0
var _combo_step: int = 0
var _combo_buffered: bool = false
var _attack_input_count: int = 0
var _combo_started_count: int = 0
var _hit_confirmed: bool = false
var _hit_confirm_count: int = 0
var _last_hit_target_id: String = ""
var _last_hit_damage: int = 0
var _last_hit_stop_duration: float = 0.0
var _last_hit_position: Vector2 = Vector2.ZERO
var _last_hit_combo_step: int = 0
var _hurt_received: bool = false
var _hurt_received_count: int = 0
var _hurt_flash_time: float = 0.0
var _last_hurt_damage: int = 0
var _last_hurt_stop_duration: float = 0.0
var _last_hurt_source_position: Vector2 = Vector2.ZERO
var _knockback_landing_position: Vector2 = Vector2.ZERO
var _last_knockback_controlled: bool = false
var attack_windup_duration: float = 0.10
var attack_active_duration: float = 0.12
var attack_recovery_duration: float = 0.24
var combo_link_recovery_delay: float = 0.12
var attack_move_multiplier: float = 0.35
var hurt_flash_duration: float = 0.16
var hurt_stop_duration: float = 0.055
var knockback_recovery_window: float = 0.18
var knockback_safe_min_x: float = 48.0
var knockback_safe_max_x: float = 1232.0

@onready var hurtbox: Node = $Hurtbox
@onready var hitbox_manager: Node = $HitboxManager
@onready var visual_sprite: AnimatedSprite2D = $VisualRoot/AnimatedSprite2D as AnimatedSprite2D


func _ready() -> void:
	add_to_group("player")
	if stats == null:
		stats = PlayerStatsScript.new() as Resource
	elif stats.has_method("duplicate_runtime"):
		stats = stats.call("duplicate_runtime") as Resource

	_apply_p0_combat_tuning()
	if hurtbox != null:
		hurtbox.connect("hit_accepted", Callable(self, "_on_hurtbox_hit_accepted"))
	_setup_player_visual()
	_setup_combat_debug_view()


func _physics_process(delta: float) -> void:
	_process_hurt_feedback(delta)
	if is_dead:
		velocity = Vector2.ZERO
		return

	_process_player_input()
	_process_attack_flow(delta)
	_process_movement(delta)
	move_and_slide()
	update_combat_debug_view()


func _unhandled_input(event: InputEvent) -> void:
	var action_event: InputEventAction = event as InputEventAction
	if action_event == null:
		return
	if action_event.action != INPUT_ATTACK or not action_event.pressed:
		return
	_request_attack()


func _process_player_input() -> void:
	if InputMap.has_action(INPUT_ATTACK) and Input.is_action_just_pressed(INPUT_ATTACK):
		_request_attack()


func _process_movement(delta: float) -> void:
	var axis: float = _get_movement_axis()
	if not is_zero_approx(axis) and not _is_turn_locked():
		set_facing_direction(axis)

	var movement_multiplier: float = _get_current_movement_multiplier()
	var target_x: float = axis * move_speed * movement_multiplier
	var acceleration: float = move_speed * 8.0 * movement_multiplier
	if is_zero_approx(axis):
		acceleration = move_speed * 5.5
	velocity.x = move_toward(velocity.x, target_x, acceleration * delta)
	velocity.y = move_toward(velocity.y, 0.0, move_speed * 2.0 * delta)


func _get_movement_axis() -> float:
	var left_strength: float = 0.0
	var right_strength: float = 0.0
	if InputMap.has_action(INPUT_MOVE_LEFT):
		left_strength = Input.get_action_strength(INPUT_MOVE_LEFT)
	if InputMap.has_action(INPUT_MOVE_RIGHT):
		right_strength = Input.get_action_strength(INPUT_MOVE_RIGHT)
	return right_strength - left_strength


func _request_attack() -> void:
	_attack_input_count += 1
	if _attack_phase == AttackPhase.READY:
		_start_attack(1)
	elif _is_combo_window_open() and not _combo_buffered and _combo_step < 2:
		_combo_buffered = true


func _start_attack(step: int) -> void:
	_attack_phase = AttackPhase.WINDUP
	_attack_timer = attack_windup_duration
	_combo_step = clampi(step, 1, 2)
	_combo_buffered = false
	_hit_confirmed = false
	_combo_started_count += 1
	play_action("attack")
	if visual_sprite != null:
		visual_sprite.frame = 0 if _combo_step == 1 else 1
	update_combat_debug_view()


func _process_attack_flow(delta: float) -> void:
	if _attack_phase == AttackPhase.READY:
		return

	_attack_timer = max(_attack_timer - delta, 0.0)
	match _attack_phase:
		AttackPhase.WINDUP:
			if is_zero_approx(_attack_timer):
				_enter_attack_active()
		AttackPhase.ACTIVE:
			if is_zero_approx(_attack_timer):
				_enter_attack_recovery()
		AttackPhase.RECOVERY:
			if _combo_buffered and _combo_step < 2 and _attack_timer <= attack_recovery_duration - combo_link_recovery_delay:
				_start_attack(_combo_step + 1)
				return
			if is_zero_approx(_attack_timer):
				if _combo_buffered and _combo_step < 2:
					_start_attack(_combo_step + 1)
				else:
					_finish_attack_flow()
		_:
			_finish_attack_flow()


func _enter_attack_active() -> void:
	_attack_phase = AttackPhase.ACTIVE
	_attack_timer = attack_active_duration
	play_action("attack")
	if visual_sprite != null:
		visual_sprite.frame = 2 if _combo_step == 1 else 3
	update_combat_debug_view()


func _enter_attack_recovery() -> void:
	_attack_phase = AttackPhase.RECOVERY
	_attack_timer = attack_recovery_duration
	play_action("attack")
	if visual_sprite != null:
		visual_sprite.frame = 4
	update_combat_debug_view()


func _finish_attack_flow() -> void:
	_attack_phase = AttackPhase.READY
	_attack_timer = 0.0
	_combo_step = 0
	_combo_buffered = false
	play_action("idle")
	update_combat_debug_view()


func get_attack_power() -> int:
	if stats == null:
		return 0
	return int(stats.get("attack_power"))


func receive_hit(damage: int, source_position: Vector2, knockback_force: float = 220.0) -> bool:
	if is_dead:
		return false

	if hurtbox != null:
		return bool(hurtbox.call("receive_hit", damage, source_position, knockback_force))

	_apply_damage(damage, source_position, knockback_force)
	return true


func respawn_at(spawn_position: Vector2) -> void:
	global_position = spawn_position
	velocity = Vector2.ZERO
	last_knockback = Vector2.ZERO
	last_damage_taken = 0
	is_dead = false
	_reset_player_hurt_feedback()
	_finish_attack_flow()
	if stats != null:
		stats.call("heal_full")
	if hurtbox != null:
		hurtbox.call("clear_invulnerability")
	play_action("idle")
	respawned.emit(global_position)


func _on_hurtbox_hit_accepted(damage: int, source_position: Vector2, knockback_force: float) -> void:
	_apply_damage(damage, source_position, knockback_force)


func _apply_damage(damage: int, source_position: Vector2, knockback_force: float) -> void:
	if stats == null:
		return

	var direction: float = sign(global_position.x - source_position.x)
	if is_zero_approx(direction):
		direction = 1.0

	last_damage_taken = max(damage, 0)
	last_knockback = _controlled_knockback_vector(direction, knockback_force)
	velocity = last_knockback
	stats.call("apply_damage", last_damage_taken)
	var current_hp: int = int(stats.get("current_hp"))
	_register_player_hurt_feedback(last_damage_taken, source_position)
	damaged.emit(current_hp, last_damage_taken)

	if current_hp <= 0:
		is_dead = true
		play_action("death")
		died.emit()
	else:
		play_action("hurt")


func get_combat_state() -> Dictionary:
	return {
		"hp": int(stats.get("current_hp")) if stats != null else 0,
		"soul": int(stats.get("soul")) if stats != null else 0,
		"is_dead": is_dead,
		"last_damage_taken": last_damage_taken,
		"last_knockback": last_knockback,
	}


func get_input_action_names() -> Array[String]:
	return [
		INPUT_MOVE_LEFT,
		INPUT_MOVE_RIGHT,
		INPUT_ATTACK,
	]


func _setup_player_visual() -> void:
	if visual_sprite == null:
		return

	var frames: SpriteFrames = SpriteSheetFramesScript.build_action_frames(_build_player_action_specs(), PLAYER_ACTION_FRAME_SIZE) as SpriteFrames
	if frames == null:
		return

	visual_sprite.sprite_frames = frames
	visual_sprite.animation = "idle"
	visual_sprite.position = Vector2(0.0, -58.0)
	visual_sprite.scale = Vector2(0.43, 0.43)
	visual_sprite.play("idle")


func _build_player_action_specs() -> Dictionary:
	return {
		"idle": {
			"path": "%s_idle_refined_8f.png" % PLAYER_ACTION_PREFIX,
			"frame_count": 8,
			"fps": 7.0,
			"loop": true,
		},
		"move": {
			"path": "%s_move_refined_8f.png" % PLAYER_ACTION_PREFIX,
			"frame_count": 8,
			"fps": 10.0,
			"loop": true,
		},
		"attack": {
			"path": "%s_attack_refined_6f.png" % PLAYER_ACTION_PREFIX,
			"frame_count": 6,
			"fps": 12.0,
			"loop": false,
		},
		"hurt": {
			"path": "%s_hurt_refined_4f.png" % PLAYER_ACTION_PREFIX,
			"frame_count": 4,
			"fps": 10.0,
			"loop": false,
		},
		"death": {
			"path": "%s_death_refined_6f.png" % PLAYER_ACTION_PREFIX,
			"frame_count": 6,
			"fps": 8.0,
			"loop": false,
		},
	}


func play_action(action_name: String) -> void:
	if visual_sprite == null or visual_sprite.sprite_frames == null:
		return
	if not visual_sprite.sprite_frames.has_animation(action_name):
		return
	if visual_sprite.animation == action_name and visual_sprite.is_playing():
		return
	visual_sprite.play(action_name)
	update_combat_debug_view()


func try_attack_target(target: Node) -> bool:
	if hitbox_manager == null:
		return false
	update_combat_debug_view()
	var hit_accepted: bool = bool(hitbox_manager.call("try_apply_hit", target, null))
	if hit_accepted:
		_register_attack_hit(target)
	return hit_accepted


func is_attack_hitbox_active() -> bool:
	if visual_sprite == null:
		return false
	if _attack_phase != AttackPhase.READY and _attack_phase != AttackPhase.ACTIVE:
		return false
	if visual_sprite.animation != "attack":
		return false
	return PLAYER_ATTACK_ACTIVE_FRAMES.has(visual_sprite.frame)


func get_attack_hitbox_rect(frame_number: int = -1) -> Rect2:
	var checked_frame: int = frame_number
	if checked_frame < 0 and visual_sprite != null:
		checked_frame = visual_sprite.frame

	var base_rect: Rect2 = Rect2()
	match checked_frame:
		2:
			base_rect = Rect2(Vector2(18.0, -58.0), Vector2(62.0, 46.0))
		3:
			base_rect = Rect2(Vector2(24.0, -56.0), Vector2(70.0, 44.0))
		_:
			return Rect2()
	return _orient_local_rect(base_rect)


func get_attack_hitbox_world_rect(frame_number: int = -1) -> Rect2:
	var local_rect: Rect2 = get_attack_hitbox_rect(frame_number)
	if local_rect.size.x <= 0.0 or local_rect.size.y <= 0.0:
		return Rect2()
	return Rect2(global_position + local_rect.position, local_rect.size)


func get_hurtbox_world_rect() -> Rect2:
	var hurtbox_collision: CollisionShape2D = null
	if hurtbox != null:
		hurtbox_collision = hurtbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if hurtbox_collision == null:
		return Rect2(global_position + Vector2(-18.0, -72.0), Vector2(36.0, 72.0))
	return _rectangle_shape_world_rect(hurtbox_collision)


func set_facing_direction(direction: float, force: bool = false) -> void:
	if _is_turn_locked() and not force:
		return
	if direction < 0.0:
		facing_direction = -1.0
	else:
		facing_direction = 1.0
	if visual_sprite != null:
		visual_sprite.flip_h = facing_direction < 0.0
	update_combat_debug_view()


func get_animation_combat_state() -> Dictionary:
	return {
		"animation": String(visual_sprite.animation) if visual_sprite != null else "",
		"frame": visual_sprite.frame if visual_sprite != null else -1,
		"attack_active_frames": PLAYER_ATTACK_ACTIVE_FRAMES.duplicate(),
		"attack_hitbox_active": is_attack_hitbox_active(),
		"attack_hitbox_rect": get_attack_hitbox_rect(),
		"attack_hitbox_world_rect": get_attack_hitbox_world_rect(),
		"hurtbox_world_rect": get_hurtbox_world_rect(),
		"facing_direction": facing_direction,
	}


func get_player_attack_flow_state() -> Dictionary:
	return {
		"phase": _attack_phase_name(),
		"timer": _attack_timer,
		"combo_step": _combo_step,
		"combo_buffered": _combo_buffered,
		"combo_window_open": _is_combo_window_open(),
		"turn_locked": _is_turn_locked(),
		"movement_multiplier": _get_current_movement_multiplier(),
		"facing_direction": facing_direction,
		"attack_input_count": _attack_input_count,
		"combo_started_count": _combo_started_count,
		"attack_hitbox_active": is_attack_hitbox_active(),
	}


func get_player_hit_feel_state() -> Dictionary:
	return {
		"hit_confirmed": _hit_confirmed,
		"hit_confirm_count": _hit_confirm_count,
		"last_hit_target_id": _last_hit_target_id,
		"last_hit_damage": _last_hit_damage,
		"last_hit_stop_duration": _last_hit_stop_duration,
		"last_hit_position": _last_hit_position,
		"last_hit_combo_step": _last_hit_combo_step,
	}


func get_player_hurt_feel_state() -> Dictionary:
	return {
		"hurt_received": _hurt_received,
		"hurt_received_count": _hurt_received_count,
		"last_hurt_damage": _last_hurt_damage,
		"last_hurt_stop_duration": _last_hurt_stop_duration,
		"last_hurt_source_position": _last_hurt_source_position,
		"last_knockback": last_knockback,
		"knockback_landing_position": _knockback_landing_position,
		"last_knockback_controlled": _last_knockback_controlled,
		"hurt_flash_time": _hurt_flash_time,
		"hurt_flash_active": _hurt_flash_time > 0.0,
		"invulnerability_flicker_active": _is_invulnerability_flicker_active(),
	}


func get_combat_tuning_state() -> Dictionary:
	var hit_stop_duration: float = 0.0
	if hitbox_manager != null:
		hit_stop_duration = float(hitbox_manager.get("hit_stop_duration"))
	var invulnerability_duration: float = 0.0
	var hurtbox_knockback_force: float = 0.0
	if hurtbox != null:
		invulnerability_duration = float(hurtbox.get("invulnerability_duration"))
		hurtbox_knockback_force = float(hurtbox.get("knockback_force"))

	return {
		"attack_windup": attack_windup_duration,
		"attack_active": attack_active_duration,
		"attack_recovery": attack_recovery_duration,
		"combo_link_recovery_delay": combo_link_recovery_delay,
		"attack_move_multiplier": attack_move_multiplier,
		"attack_hit_stop_duration": hit_stop_duration,
		"invulnerability_duration": invulnerability_duration,
		"hurtbox_knockback_force": hurtbox_knockback_force,
		"hurt_flash_duration": hurt_flash_duration,
		"hurt_stop_duration": hurt_stop_duration,
		"knockback_y": knockback_y,
		"knockback_recovery_window": knockback_recovery_window,
		"knockback_safe_min_x": knockback_safe_min_x,
		"knockback_safe_max_x": knockback_safe_max_x,
	}


func update_combat_debug_view() -> void:
	if _combat_debug == null:
		return
	var attack_rect: Rect2 = get_attack_hitbox_rect()
	var hurtbox_rect: Rect2 = _world_rect_to_local(get_hurtbox_world_rect())
	_combat_debug.call("set_boxes", attack_rect, hurtbox_rect, is_attack_hitbox_active())


func _setup_combat_debug_view() -> void:
	_combat_debug = get_node_or_null("CombatDebug")
	if _combat_debug == null:
		_combat_debug = CombatBoxDebugViewScript.new()
		_combat_debug.name = "CombatDebug"
		add_child(_combat_debug)
	update_combat_debug_view()


func _apply_p0_combat_tuning() -> void:
	var tuning: Dictionary = P0CombatTuningScript.get_player_tuning()
	var tuned_max_hp: int = int(tuning.get("max_hp", 100))
	var tuned_attack_power: int = int(tuning.get("attack_power", 20))
	attack_windup_duration = float(tuning.get("attack_windup", attack_windup_duration))
	attack_active_duration = float(tuning.get("attack_active", attack_active_duration))
	attack_recovery_duration = float(tuning.get("attack_recovery", attack_recovery_duration))
	combo_link_recovery_delay = float(tuning.get("combo_link_recovery_delay", combo_link_recovery_delay))
	attack_move_multiplier = float(tuning.get("attack_move_multiplier", attack_move_multiplier))
	hurt_flash_duration = float(tuning.get("hurt_flash_duration", hurt_flash_duration))
	hurt_stop_duration = float(tuning.get("hurt_stop_duration", hurt_stop_duration))
	knockback_y = float(tuning.get("knockback_y", knockback_y))
	knockback_recovery_window = float(tuning.get("knockback_recovery_window", knockback_recovery_window))
	knockback_safe_min_x = float(tuning.get("knockback_safe_min_x", knockback_safe_min_x))
	knockback_safe_max_x = float(tuning.get("knockback_safe_max_x", knockback_safe_max_x))

	if stats != null:
		stats.set("max_hp", tuned_max_hp)
		stats.set("current_hp", tuned_max_hp)
		stats.set("attack_power", tuned_attack_power)

	if hurtbox != null:
		hurtbox.set("invulnerability_duration", float(tuning.get("invulnerability_duration", 0.5)))
		hurtbox.set("knockback_force", float(tuning.get("hurtbox_knockback_force", 220.0)))

	if hitbox_manager != null:
		hitbox_manager.set("default_damage", tuned_attack_power)
		hitbox_manager.set("hit_stop_duration", float(tuning.get("attack_hit_stop_duration", 0.06)))


func _register_attack_hit(target: Node) -> void:
	var hit_feedback: Dictionary = {}
	if hitbox_manager != null and hitbox_manager.has_method("get_hit_feedback_state"):
		hit_feedback = hitbox_manager.call("get_hit_feedback_state") as Dictionary

	var target_id: String = String(hit_feedback.get("last_hit_target_id", ""))
	if target_id.is_empty() and target != null:
		target_id = String(target.get("enemy_id"))

	var hit_position: Vector2 = global_position + Vector2(facing_direction * 52.0, -42.0)
	if target is Node2D:
		hit_position = (target as Node2D).global_position + Vector2(0.0, -34.0)

	_hit_confirmed = true
	_hit_confirm_count += 1
	_last_hit_target_id = target_id
	_last_hit_damage = int(hit_feedback.get("last_hit_damage", get_attack_power()))
	_last_hit_stop_duration = float(hit_feedback.get("last_hit_stop_duration", 0.06))
	_last_hit_position = hit_position
	_last_hit_combo_step = _combo_step
	attack_hit_confirmed.emit(get_player_hit_feel_state())


func _register_player_hurt_feedback(damage: int, source_position: Vector2) -> void:
	_hurt_received = true
	_hurt_received_count += 1
	_hurt_flash_time = hurt_flash_duration
	_last_hurt_damage = damage
	_last_hurt_stop_duration = hurt_stop_duration
	_last_hurt_source_position = source_position
	_update_hurt_visual()
	player_hurt_received.emit(get_player_hurt_feel_state())


func _process_hurt_feedback(delta: float) -> void:
	if _hurt_flash_time > 0.0:
		_hurt_flash_time = max(_hurt_flash_time - delta, 0.0)
	_update_hurt_visual()


func _update_hurt_visual() -> void:
	if visual_sprite == null:
		return
	if _hurt_flash_time > 0.0:
		visual_sprite.self_modulate = Color(1.0, 0.34, 0.30, 1.0)
	elif _is_invulnerability_flicker_active():
		var flicker_bucket: int = int(Time.get_ticks_msec() / 75)
		var alpha: float = 0.45 if flicker_bucket % 2 == 0 else 0.92
		visual_sprite.self_modulate = Color(1.0, 1.0, 1.0, alpha)
	else:
		visual_sprite.self_modulate = Color.WHITE


func _reset_player_hurt_feedback() -> void:
	_hurt_received = false
	_hurt_received_count = 0
	_hurt_flash_time = 0.0
	_last_hurt_damage = 0
	_last_hurt_stop_duration = 0.0
	_last_hurt_source_position = Vector2.ZERO
	_knockback_landing_position = global_position
	_last_knockback_controlled = false
	if visual_sprite != null:
		visual_sprite.self_modulate = Color.WHITE


func _controlled_knockback_vector(direction: float, knockback_force: float) -> Vector2:
	var raw_knockback: Vector2 = Vector2(direction * knockback_force, knockback_y)
	var projected_x: float = global_position.x + raw_knockback.x * knockback_recovery_window
	var clamped_x: float = clampf(projected_x, knockback_safe_min_x, knockback_safe_max_x)
	_knockback_landing_position = Vector2(clamped_x, global_position.y)
	_last_knockback_controlled = not is_equal_approx(projected_x, clamped_x)
	if _last_knockback_controlled:
		raw_knockback.x = (clamped_x - global_position.x) / knockback_recovery_window
	return raw_knockback


func _orient_local_rect(rect: Rect2) -> Rect2:
	if facing_direction >= 0.0:
		return rect
	return Rect2(Vector2(-rect.position.x - rect.size.x, rect.position.y), rect.size)


func _rectangle_shape_world_rect(collision: CollisionShape2D) -> Rect2:
	var rectangle: RectangleShape2D = collision.shape as RectangleShape2D
	if rectangle == null:
		return Rect2()
	return Rect2(collision.global_position - rectangle.size * 0.5, rectangle.size)


func _world_rect_to_local(rect: Rect2) -> Rect2:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return Rect2()
	return Rect2(rect.position - global_position, rect.size)


func _is_combo_window_open() -> bool:
	if _combo_step >= 2:
		return false
	return _attack_phase == AttackPhase.ACTIVE or _attack_phase == AttackPhase.RECOVERY


func _is_turn_locked() -> bool:
	return _attack_phase != AttackPhase.READY


func _get_current_movement_multiplier() -> float:
	if _attack_phase == AttackPhase.READY:
		return 1.0
	return attack_move_multiplier


func _is_invulnerability_flicker_active() -> bool:
	if hurtbox == null:
		return false
	return bool(hurtbox.get("is_invulnerable"))


func _attack_phase_name() -> String:
	match _attack_phase:
		AttackPhase.READY:
			return "ready"
		AttackPhase.WINDUP:
			return "windup"
		AttackPhase.ACTIVE:
			return "active"
		AttackPhase.RECOVERY:
			return "recovery"
		_:
			return "unknown"
