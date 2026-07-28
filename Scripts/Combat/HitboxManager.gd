extends Node2D
class_name HitboxManager

@export var default_damage: int = 20
@export var hit_stop_duration: float = 0.06

var successful_hits: int = 0
var rejected_hits: int = 0
var last_hit_target_id: String = ""
var last_hit_damage: int = 0
var last_hit_stop_duration: float = 0.0


func try_apply_hit(target: Node, _hitbox: Node = null) -> bool:
	var attacker: Node = get_parent()
	if attacker != null and attacker.has_method("is_attack_hitbox_active"):
		if not bool(attacker.call("is_attack_hitbox_active")):
			rejected_hits += 1
			return false

	if target == null or not is_instance_valid(target):
		rejected_hits += 1
		return false
	if not _attack_overlaps_target(attacker, target):
		rejected_hits += 1
		return false

	if not target.has_method("receive_hit"):
		rejected_hits += 1
		return false

	var damage: int = default_damage
	if attacker != null and attacker.has_method("get_attack_power"):
		damage = int(attacker.call("get_attack_power"))

	var origin: Vector2 = global_position
	if attacker is Node2D:
		origin = (attacker as Node2D).global_position

	var accepted: bool = bool(target.call("receive_hit", damage, origin))
	if accepted:
		successful_hits += 1
		last_hit_target_id = String(target.get("enemy_id"))
		last_hit_damage = damage
		last_hit_stop_duration = hit_stop_duration
	else:
		rejected_hits += 1

	return accepted


func _try_apply_hit(target: Node, _hitbox: Node = null) -> bool:
	return try_apply_hit(target, _hitbox)


func _attack_overlaps_target(attacker: Node, target: Node) -> bool:
	if attacker == null or target == null:
		return false
	if not attacker.has_method("get_attack_hitbox_world_rect") or not target.has_method("get_hurtbox_world_rect"):
		return true

	var attack_rect: Rect2 = attacker.call("get_attack_hitbox_world_rect") as Rect2
	var hurtbox_rect: Rect2 = target.call("get_hurtbox_world_rect") as Rect2
	if attack_rect.size.x <= 0.0 or attack_rect.size.y <= 0.0:
		return false
	if hurtbox_rect.size.x <= 0.0 or hurtbox_rect.size.y <= 0.0:
		return false
	return attack_rect.intersects(hurtbox_rect, true)


func get_hit_feedback_state() -> Dictionary:
	return {
		"successful_hits": successful_hits,
		"rejected_hits": rejected_hits,
		"last_hit_target_id": last_hit_target_id,
		"last_hit_damage": last_hit_damage,
		"last_hit_stop_duration": last_hit_stop_duration,
	}
