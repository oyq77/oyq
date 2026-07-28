extends Resource
class_name PlayerStats

@export var max_hp: int = 100
@export var current_hp: int = 100
@export var attack_power: int = 20
@export var soul: int = 0


func duplicate_runtime() -> Resource:
	var copy: Resource = duplicate(false)
	return copy


func heal_full() -> void:
	current_hp = max_hp


func apply_damage(amount: int) -> int:
	var safe_amount: int = max(amount, 0)
	current_hp = max(current_hp - safe_amount, 0)
	return current_hp


func add_soul(amount: int) -> void:
	soul += max(amount, 0)


func reset_combat_state() -> void:
	current_hp = max_hp
	soul = 0
