extends Area2D
class_name HurtboxComponent

signal hit_accepted(damage: int, source_position: Vector2, knockback_force: float)
signal invulnerability_started(duration: float)
signal invulnerability_finished

@export var invulnerability_duration: float = 0.5
@export var knockback_force: float = 220.0

var is_invulnerable: bool = false
var accepted_hit_count: int = 0
var rejected_hit_count: int = 0

var _invulnerability_time_left: float = 0.0


func _process(delta: float) -> void:
	if not is_invulnerable:
		return

	_invulnerability_time_left = max(_invulnerability_time_left - delta, 0.0)
	if is_zero_approx(_invulnerability_time_left):
		is_invulnerable = false
		invulnerability_finished.emit()


func receive_hit(damage: int, source_position: Vector2, force: float = -1.0) -> bool:
	if is_invulnerable:
		rejected_hit_count += 1
		return false

	var effective_force: float = knockback_force
	if force >= 0.0:
		effective_force = force

	accepted_hit_count += 1
	set_invulnerable_for(invulnerability_duration)
	hit_accepted.emit(damage, source_position, effective_force)
	return true


func set_invulnerable_for(duration: float) -> void:
	is_invulnerable = true
	_invulnerability_time_left = max(duration, 0.0)
	invulnerability_started.emit(_invulnerability_time_left)


func clear_invulnerability() -> void:
	is_invulnerable = false
	_invulnerability_time_left = 0.0
	invulnerability_finished.emit()


func get_feedback_state() -> Dictionary:
	return {
		"is_invulnerable": is_invulnerable,
		"accepted_hit_count": accepted_hit_count,
		"rejected_hit_count": rejected_hit_count,
		"time_left": _invulnerability_time_left,
	}
