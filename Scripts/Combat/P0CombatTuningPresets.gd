extends RefCounted
class_name P0CombatTuningPresets

const SAVE_PATH: String = "user://p0_combat_tuning_panel.json"
const SCHEMA_VERSION: int = 1


static func get_save_path() -> String:
	return SAVE_PATH


static func get_preset_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	entries.append({
		"id": "standard",
		"display_name": "标准",
		"description": "基准手感，用于回归默认 P0 数值。",
		"values": {
			"attack_damage": 20,
			"enemy_hp": 24,
			"hit_stop_duration": 0.06,
			"invulnerability_duration": 0.50,
			"knockback_force": 220.0,
		},
	})
	entries.append({
		"id": "fast_pace",
		"display_name": "快节奏",
		"description": "更快击杀、更短停顿和无敌，适合测试爽快连续进攻。",
		"values": {
			"attack_damage": 26,
			"enemy_hp": 18,
			"hit_stop_duration": 0.04,
			"invulnerability_duration": 0.35,
			"knockback_force": 155.0,
		},
	})
	entries.append({
		"id": "heavy_pressure",
		"display_name": "重击压迫",
		"description": "敌人更耐打、击退更强、停顿更重，适合测试压迫感。",
		"values": {
			"attack_damage": 18,
			"enemy_hp": 42,
			"hit_stop_duration": 0.10,
			"invulnerability_duration": 0.45,
			"knockback_force": 310.0,
		},
	})
	return entries


static func get_preset_values(preset_id: String) -> Dictionary:
	for entry: Dictionary in get_preset_entries():
		if String(entry.get("id", "")) == preset_id:
			var values: Dictionary = entry.get("values", {}) as Dictionary
			return sanitize_tuning(values)
	return {}


static func get_preset_display_name(preset_id: String) -> String:
	for entry: Dictionary in get_preset_entries():
		if String(entry.get("id", "")) == preset_id:
			return String(entry.get("display_name", preset_id))
	return preset_id


static func sanitize_tuning(values: Dictionary) -> Dictionary:
	var sanitized: Dictionary = {}
	sanitized["attack_damage"] = max(int(values.get("attack_damage", 20)), 1)
	sanitized["enemy_hp"] = max(int(values.get("enemy_hp", 24)), 1)
	sanitized["hit_stop_duration"] = clampf(float(values.get("hit_stop_duration", 0.06)), 0.0, 0.35)
	sanitized["invulnerability_duration"] = clampf(float(values.get("invulnerability_duration", 0.50)), 0.0, 2.0)
	sanitized["knockback_force"] = clampf(float(values.get("knockback_force", 220.0)), 0.0, 600.0)
	return sanitized


static func save_runtime_tuning(values: Dictionary, preset_id: String, save_path: String = SAVE_PATH) -> bool:
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false

	var payload: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"preset_id": preset_id,
		"values": sanitize_tuning(values),
	}
	file.store_string(JSON.stringify(payload, "\t"))
	return true


static func load_runtime_tuning(save_path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(save_path):
		return {}

	var file: FileAccess = FileAccess.open(save_path, FileAccess.READ)
	if file == null:
		return {}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return {}

	var payload: Dictionary = parsed as Dictionary
	var raw_values: Variant = payload.get("values", {})
	if not raw_values is Dictionary:
		return {}

	var loaded_values: Dictionary = sanitize_tuning(raw_values as Dictionary)
	loaded_values["preset_id"] = "saved"
	return loaded_values
