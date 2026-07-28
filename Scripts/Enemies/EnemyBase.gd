extends CharacterBody2D
class_name EnemyBase

signal damaged(enemy_id: String, current_hp: int, amount: int)
signal died(enemy_id: String)

@export var enemy_id: String = "enemy"
@export var display_name: String = "Enemy"
@export var max_hp: int = 20
@export var current_hp: int = 20
@export var attack_damage: int = 8
@export var soul_reward: int = 1
@export var knockback_force: float = 160.0

var is_dead: bool = false
var hurt_flash_time: float = 0.0
var death_cleanup_started: bool = false
var damage_taken_count: int = 0


func _ready() -> void:
	add_to_group("enemy")


func _physics_process(delta: float) -> void:
	if hurt_flash_time > 0.0:
		hurt_flash_time = max(hurt_flash_time - delta, 0.0)
	_update_hurt_flash_visual()


func configure(definition: Dictionary) -> void:
	enemy_id = String(definition.get("id", enemy_id))
	display_name = String(definition.get("display_name", display_name))
	max_hp = int(definition.get("max_hp", max_hp))
	current_hp = max_hp
	attack_damage = int(definition.get("attack_damage", attack_damage))
	soul_reward = int(definition.get("soul_reward", soul_reward))
	knockback_force = float(definition.get("knockback_force", knockback_force))


func receive_hit(damage: int, source_position: Vector2) -> bool:
	if is_dead:
		return false

	var safe_damage: int = max(damage, 0)
	current_hp = max(current_hp - safe_damage, 0)
	damage_taken_count += 1
	hurt_flash_time = 0.12
	_update_hurt_flash_visual()

	var direction: float = sign(global_position.x - source_position.x)
	if is_zero_approx(direction):
		direction = 1.0
	velocity = Vector2(direction * knockback_force, -90.0)
	damaged.emit(enemy_id, current_hp, safe_damage)

	if current_hp <= 0:
		_die()

	return true


func _die() -> void:
	if death_cleanup_started:
		return

	is_dead = true
	death_cleanup_started = true
	_disable_collision_shapes(self)
	died.emit(enemy_id)
	call_deferred("queue_free")


func _disable_collision_shapes(node: Node) -> void:
	for child: Node in node.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = true
		_disable_collision_shapes(child)


func get_combat_feedback_state() -> Dictionary:
	return {
		"enemy_id": enemy_id,
		"hp": current_hp,
		"is_dead": is_dead,
		"hurt_flash_time": hurt_flash_time,
		"hurt_flash_active": hurt_flash_time > 0.0,
		"damage_taken_count": damage_taken_count,
		"soul_reward": soul_reward,
	}


func _update_hurt_flash_visual() -> void:
	var sprite: AnimatedSprite2D = get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		return
	if hurt_flash_time > 0.0:
		sprite.self_modulate = Color(1.0, 0.78, 0.58, 1.0)
	else:
		sprite.self_modulate = Color.WHITE
