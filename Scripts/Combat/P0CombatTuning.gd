extends RefCounted
class_name P0CombatTuning


static func get_player_tuning() -> Dictionary:
	return {
		"max_hp": 100,
		"attack_power": 20,
		"attack_windup": 0.10,
		"attack_active": 0.12,
		"attack_recovery": 0.24,
		"combo_link_recovery_delay": 0.12,
		"attack_move_multiplier": 0.35,
		"invulnerability_duration": 0.50,
		"hurtbox_knockback_force": 220.0,
		"knockback_y": -120.0,
		"attack_hit_stop_duration": 0.06,
		"hurt_stop_duration": 0.055,
		"hurt_flash_duration": 0.16,
		"knockback_recovery_window": 0.18,
		"knockback_safe_min_x": 48.0,
		"knockback_safe_max_x": 1232.0,
	}


static func get_room_feedback_tuning() -> Dictionary:
	return {
		"hit_stop_time_scale": 0.18,
		"hit_shake_duration": 0.18,
		"hit_shake_strength": 4.0,
		"health_bar_shake_duration": 0.22,
		"health_bar_shake_strength_x": 5.5,
		"health_bar_shake_strength_y": 2.0,
	}


static func get_enemy_tuning(enemy_id: String) -> Dictionary:
	var tuning_map: Dictionary = _get_enemy_tuning_map()
	if not tuning_map.has(enemy_id):
		return {}
	var enemy_tuning: Dictionary = tuning_map.get(enemy_id, {}) as Dictionary
	return enemy_tuning.duplicate(true)


static func _get_enemy_tuning_map() -> Dictionary:
	return {
		"ash_crawler": {
			"max_hp": 24,
			"attack_damage": 8,
			"attack_windup": 0.35,
			"attack_active_time": 0.22,
			"attack_recovery": 0.55,
			"contact_damage_cooldown": 0.72,
			"knockback_force": 150.0,
		},
		"ash_moth": {
			"max_hp": 20,
			"attack_damage": 7,
			"attack_windup": 0.55,
			"attack_active_time": 0.26,
			"attack_recovery": 0.62,
			"contact_damage_cooldown": 0.78,
			"knockback_force": 130.0,
		},
		"cave_bat": {
			"max_hp": 16,
			"attack_damage": 6,
			"attack_windup": 0.25,
			"attack_active_time": 0.18,
			"attack_recovery": 0.42,
			"contact_damage_cooldown": 0.58,
			"knockback_force": 120.0,
		},
		"crystal_spider": {
			"max_hp": 34,
			"attack_damage": 12,
			"attack_windup": 0.75,
			"attack_active_time": 0.28,
			"attack_recovery": 0.74,
			"contact_damage_cooldown": 0.90,
			"knockback_force": 190.0,
		},
		"grave_gargoyle": {
			"max_hp": 48,
			"attack_damage": 16,
			"attack_windup": 0.95,
			"attack_active_time": 0.32,
			"attack_recovery": 0.95,
			"contact_damage_cooldown": 1.08,
			"knockback_force": 240.0,
		},
	}
