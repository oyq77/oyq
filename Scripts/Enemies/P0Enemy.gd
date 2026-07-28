extends "res://Scripts/Enemies/EnemyBase.gd"
class_name P0Enemy

const SpriteSheetFramesScript: GDScript = preload("res://Scripts/Visual/SpriteSheetFrames.gd")
const CombatBoxDebugViewScript: GDScript = preload("res://Scripts/Combat/CombatBoxDebugView.gd")

enum ActionState {
	IDLE,
	WINDUP,
	ACTIVE,
	RECOVERY,
}

@export var ai_profile: String = "short_dash"
@export var attack_windup: float = 0.35
@export var attack_active_time: float = 0.22
@export var attack_recovery: float = 0.55
@export var contact_damage_cooldown: float = 0.72

var action_state: ActionState = ActionState.IDLE
var warning_count: int = 0
var attack_attempt_count: int = 0
var contact_hit_count: int = 0
var drop_feedback_count: int = 0
var last_attack_label: String = ""
var body_size: Vector2 = Vector2(48, 48)

var _contact_timer: float = 0.0
var _action_timer: float = 0.0
var _home_position: Vector2 = Vector2.ZERO
var _target: Node2D
var _warning_node: Node2D
var _visual_sheet: String = ""
var _visual_action_prefix: String = ""
var _visual_frame_size: Vector2i = Vector2i(48, 48)
var _visual_frame_count: int = 8
var _visual_offset: Vector2 = Vector2(0, -24)
var _visual_scale: Vector2 = Vector2.ONE
var _visual_sprite: AnimatedSprite2D
var _attack_active_frames: Array[int] = [2, 3]
var _facing_direction: float = 1.0
var _combat_debug: Node


func _ready() -> void:
	super._ready()
	add_to_group("p0_enemy")
	_home_position = global_position
	_warning_node = get_node_or_null("Warning") as Node2D
	_visual_sprite = get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	_setup_combat_debug_view()
	_update_warning_visibility(false)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return

	_contact_timer = max(_contact_timer - delta, 0.0)
	_process_ai(delta)
	if abs(velocity.x) > 1.0:
		set_facing_direction(sign(velocity.x))
	move_and_slide()
	update_combat_debug_view()


func configure(definition: Dictionary) -> void:
	super.configure(definition)
	ai_profile = String(definition.get("ai_profile", ai_profile))
	attack_windup = float(definition.get("attack_windup", attack_windup))
	attack_active_time = float(definition.get("attack_active_time", attack_active_time))
	attack_recovery = float(definition.get("attack_recovery", attack_recovery))
	contact_damage_cooldown = float(definition.get("contact_damage_cooldown", contact_damage_cooldown))
	body_size = definition.get("body_size", body_size) as Vector2
	_visual_sheet = String(definition.get("visual_sheet", _visual_sheet))
	_visual_action_prefix = String(definition.get("visual_action_prefix", _visual_action_prefix))
	_visual_frame_size = definition.get("visual_frame_size", _visual_frame_size) as Vector2i
	_visual_frame_count = int(definition.get("visual_frame_count", _visual_frame_count))
	_visual_offset = definition.get("visual_offset", _visual_offset) as Vector2
	_visual_scale = definition.get("visual_scale", _visual_scale) as Vector2
	_attack_active_frames.clear()
	var active_frames: Array = definition.get("attack_active_frames", [2, 3]) as Array
	for frame_number: int in active_frames:
		_attack_active_frames.append(frame_number)

	var tint: Color = definition.get("tint", Color.WHITE) as Color
	if _visual_sheet.is_empty():
		modulate = tint
	else:
		modulate = Color.WHITE
	_resize_collision(body_size)
	_setup_visual()


func force_ai_action(target: Node2D = null) -> void:
	if target != null:
		_target = target
	if action_state != ActionState.IDLE:
		return

	action_state = ActionState.WINDUP
	_action_timer = attack_windup
	warning_count += 1
	attack_attempt_count += 1
	last_attack_label = _attack_label_for_profile()
	play_action("attack")
	_update_warning_visibility(true)


func try_contact_damage(player: Node) -> bool:
	if is_dead or _contact_timer > 0.0:
		return false
	if player == null or not player.has_method("receive_hit"):
		return false

	var accepted: bool = bool(player.call("receive_hit", attack_damage, global_position, knockback_force))
	if accepted:
		_contact_timer = contact_damage_cooldown
		contact_hit_count += 1
	return accepted


func receive_hit(damage: int, source_position: Vector2) -> bool:
	var accepted: bool = super.receive_hit(damage, source_position)
	if accepted and not is_dead:
		play_action("hurt")
	return accepted


func try_attack_damage(player: Node) -> bool:
	if not is_attack_hitbox_active():
		return false
	if player == null or not player.has_method("receive_hit"):
		return false
	if player is Node2D:
		set_facing_direction(sign((player as Node2D).global_position.x - global_position.x))
	if not player.has_method("get_hurtbox_world_rect"):
		return false
	var attack_rect: Rect2 = get_attack_hitbox_world_rect()
	var hurtbox_rect: Rect2 = player.call("get_hurtbox_world_rect") as Rect2
	if attack_rect.size.x <= 0.0 or attack_rect.size.y <= 0.0:
		return false
	if hurtbox_rect.size.x <= 0.0 or hurtbox_rect.size.y <= 0.0:
		return false
	if not attack_rect.intersects(hurtbox_rect, true):
		return false
	return bool(player.call("receive_hit", attack_damage, global_position, knockback_force))


func _die() -> void:
	if death_cleanup_started:
		return

	drop_feedback_count += 1
	is_dead = true
	death_cleanup_started = true
	_update_warning_visibility(false)
	_disable_collision_shapes(self)
	died.emit(enemy_id)
	play_action("death")

	var tree: SceneTree = get_tree()
	if tree == null:
		call_deferred("queue_free")
	else:
		tree.create_timer(0.34).timeout.connect(Callable(self, "queue_free"))


func _process_ai(delta: float) -> void:
	if action_state == ActionState.IDLE:
		velocity = velocity.move_toward(Vector2.ZERO, 240.0 * delta)
		return

	_action_timer = max(_action_timer - delta, 0.0)
	match action_state:
		ActionState.WINDUP:
			velocity = velocity.move_toward(Vector2.ZERO, 520.0 * delta)
			if is_zero_approx(_action_timer):
				action_state = ActionState.ACTIVE
				_action_timer = attack_active_time
				velocity = _active_velocity_for_profile()
				_update_warning_visibility(false)
		ActionState.ACTIVE:
			if is_zero_approx(_action_timer):
				action_state = ActionState.RECOVERY
				_action_timer = attack_recovery
		ActionState.RECOVERY:
			velocity = velocity.move_toward(Vector2.ZERO, 380.0 * delta)
			if is_zero_approx(_action_timer):
				action_state = ActionState.IDLE
				_action_timer = 0.0
				play_action("idle")
		_:
			action_state = ActionState.IDLE


func _active_velocity_for_profile() -> Vector2:
	var direction: float = 1.0
	if _target != null:
		direction = sign(_target.global_position.x - global_position.x)
		if is_zero_approx(direction):
			direction = 1.0
	set_facing_direction(direction)

	match ai_profile:
		"short_dash":
			return Vector2(direction * 430.0, 0.0)
		"hover_dive":
			return Vector2(direction * 210.0, 260.0)
		"quick_turn":
			return Vector2(direction * 520.0, -40.0)
		"charged_pounce":
			return Vector2(direction * 360.0, -180.0)
		"heavy_slam":
			return Vector2(direction * 120.0, 420.0)
		_:
			return Vector2(direction * 220.0, 0.0)


func _attack_label_for_profile() -> String:
	match ai_profile:
		"short_dash":
			return "short_dash"
		"hover_dive":
			return "hover_dive"
		"quick_turn":
			return "quick_turn"
		"charged_pounce":
			return "charged_pounce"
		"heavy_slam":
			return "heavy_slam"
		_:
			return "basic_attack"


func _resize_collision(size: Vector2) -> void:
	var collision: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null:
		return
	var rectangle: RectangleShape2D = collision.shape as RectangleShape2D
	if rectangle == null:
		return
	rectangle = rectangle.duplicate() as RectangleShape2D
	collision.shape = rectangle
	rectangle.size = size
	collision.position = Vector2(0.0, -size.y * 0.5)


func _update_warning_visibility(visible: bool) -> void:
	if _warning_node != null:
		_warning_node.visible = visible


func get_ai_layer_state() -> Dictionary:
	return {
		"enemy_id": enemy_id,
		"ai_profile": ai_profile,
		"action_state": ActionState.keys()[action_state],
		"warning_count": warning_count,
		"attack_attempt_count": attack_attempt_count,
		"last_attack_label": last_attack_label,
	}


func get_attack_tempo_state() -> Dictionary:
	return {
		"windup": attack_windup,
		"active": attack_active_time,
		"recovery": attack_recovery,
		"contact_damage_cooldown": contact_damage_cooldown,
		"contact_hit_count": contact_hit_count,
		"drop_feedback_count": drop_feedback_count,
	}


func _setup_visual() -> void:
	if _visual_sprite == null:
		_visual_sprite = get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if _visual_sprite == null:
		return

	var frames: SpriteFrames = null
	if not _visual_action_prefix.is_empty():
		frames = SpriteSheetFramesScript.build_action_frames(_build_enemy_action_specs(), _visual_frame_size) as SpriteFrames
	elif not _visual_sheet.is_empty():
		frames = SpriteSheetFramesScript.build_idle_frames(_visual_sheet, _visual_frame_size, _visual_frame_count, 1.0) as SpriteFrames
	if frames == null:
		return

	_visual_sprite.sprite_frames = frames
	_visual_sprite.animation = "idle"
	_visual_sprite.position = _visual_offset
	_visual_sprite.scale = _visual_scale
	_visual_sprite.play("idle")


func _build_enemy_action_specs() -> Dictionary:
	return {
		"idle": {
			"path": "%s_idle_refined_8f.png" % _visual_action_prefix,
			"frame_count": 8,
			"fps": 7.0,
			"loop": true,
		},
		"move": {
			"path": "%s_move_refined_8f.png" % _visual_action_prefix,
			"frame_count": 8,
			"fps": 9.0,
			"loop": true,
		},
		"attack": {
			"path": "%s_attack_refined_6f.png" % _visual_action_prefix,
			"frame_count": 6,
			"fps": 12.0,
			"loop": false,
		},
		"hurt": {
			"path": "%s_hurt_refined_4f.png" % _visual_action_prefix,
			"frame_count": 4,
			"fps": 10.0,
			"loop": false,
		},
		"death": {
			"path": "%s_death_refined_6f.png" % _visual_action_prefix,
			"frame_count": 6,
			"fps": 8.0,
			"loop": false,
		},
	}


func play_action(action_name: String) -> void:
	if _visual_sprite == null or _visual_sprite.sprite_frames == null:
		return
	if not _visual_sprite.sprite_frames.has_animation(action_name):
		return
	if _visual_sprite.animation == action_name and _visual_sprite.is_playing():
		return
	_visual_sprite.play(action_name)
	update_combat_debug_view()


func is_attack_hitbox_active() -> bool:
	if _visual_sprite == null:
		return false
	if _visual_sprite.animation != "attack":
		return false
	return _attack_active_frames.has(_visual_sprite.frame)


func get_attack_hitbox_rect(frame_number: int = -1) -> Rect2:
	var checked_frame: int = frame_number
	if checked_frame < 0 and _visual_sprite != null:
		checked_frame = _visual_sprite.frame
	if not _attack_active_frames.has(checked_frame):
		return Rect2()

	var width: float = max(body_size.x * 0.82, 24.0)
	var height: float = max(body_size.y * 0.62, 20.0)
	var forward_offset: float = body_size.x * 0.36
	return _orient_local_rect(Rect2(Vector2(forward_offset, -body_size.y * 0.82), Vector2(width, height)))


func get_attack_hitbox_world_rect(frame_number: int = -1) -> Rect2:
	var local_rect: Rect2 = get_attack_hitbox_rect(frame_number)
	if local_rect.size.x <= 0.0 or local_rect.size.y <= 0.0:
		return Rect2()
	return Rect2(global_position + local_rect.position, local_rect.size)


func get_hurtbox_world_rect() -> Rect2:
	var collision: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null:
		return Rect2(global_position + Vector2(-body_size.x * 0.5, -body_size.y), body_size)
	return _rectangle_shape_world_rect(collision)


func set_facing_direction(direction: float) -> void:
	if direction < 0.0:
		_facing_direction = -1.0
	else:
		_facing_direction = 1.0
	if _visual_sprite != null:
		_visual_sprite.flip_h = _facing_direction < 0.0
	update_combat_debug_view()


func get_animation_combat_state() -> Dictionary:
	return {
		"animation": String(_visual_sprite.animation) if _visual_sprite != null else "",
		"frame": _visual_sprite.frame if _visual_sprite != null else -1,
		"attack_active_frames": _attack_active_frames.duplicate(),
		"attack_hitbox_active": is_attack_hitbox_active(),
		"attack_hitbox_rect": get_attack_hitbox_rect(),
		"attack_hitbox_world_rect": get_attack_hitbox_world_rect(),
		"hurtbox_world_rect": get_hurtbox_world_rect(),
		"facing_direction": _facing_direction,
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


func _orient_local_rect(rect: Rect2) -> Rect2:
	if _facing_direction >= 0.0:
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
