extends RefCounted
class_name EnemyCatalog

const P0CombatTuningScript: GDScript = preload("res://Scripts/Combat/P0CombatTuning.gd")


static func get_p0_enemy_definitions() -> Array[Dictionary]:
	var definitions: Array[Dictionary] = [
		{
			"id": "ash_crawler",
			"display_name": "AshCrawler",
			"soul_reward": 8,
			"ai_profile": "short_dash",
			"spawn_position": Vector2(360, 396),
			"body_size": Vector2(54, 34),
			"tint": Color(0.43, 0.31, 0.24),
			"visual_sheet": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_001_ash_crawler_idle_refined_8f.png",
			"visual_action_prefix": "res://Assets/Characters/P0/ActionSheets/ENM_NML_001_ash_crawler",
			"visual_frame_size": Vector2i(160, 128),
			"visual_frame_count": 8,
			"visual_offset": Vector2(0, -25),
			"visual_scale": Vector2(0.46, 0.46),
			"attack_active_frames": [2, 3],
		},
		{
			"id": "ash_moth",
			"display_name": "AshMoth",
			"soul_reward": 7,
			"ai_profile": "hover_dive",
			"spawn_position": Vector2(520, 280),
			"body_size": Vector2(48, 42),
			"tint": Color(0.62, 0.50, 0.35),
			"visual_sheet": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_002_ash_moth_idle_refined_8f.png",
			"visual_action_prefix": "res://Assets/Characters/P0/ActionSheets/ENM_NML_002_ash_moth",
			"visual_frame_size": Vector2i(160, 128),
			"visual_frame_count": 8,
			"visual_offset": Vector2(0, -28),
			"visual_scale": Vector2(0.48, 0.48),
			"attack_active_frames": [3],
		},
		{
			"id": "cave_bat",
			"display_name": "CaveBat",
			"soul_reward": 6,
			"ai_profile": "quick_turn",
			"spawn_position": Vector2(690, 252),
			"body_size": Vector2(46, 28),
			"tint": Color(0.34, 0.35, 0.42),
			"visual_sheet": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_003_cave_bat_idle_refined_8f.png",
			"visual_action_prefix": "res://Assets/Characters/P0/ActionSheets/ENM_NML_003_cave_bat",
			"visual_frame_size": Vector2i(160, 160),
			"visual_frame_count": 8,
			"visual_offset": Vector2(0, -30),
			"visual_scale": Vector2(0.44, 0.44),
			"attack_active_frames": [2, 3],
		},
		{
			"id": "crystal_spider",
			"display_name": "CrystalSpider",
			"soul_reward": 10,
			"ai_profile": "charged_pounce",
			"spawn_position": Vector2(850, 396),
			"body_size": Vector2(62, 50),
			"tint": Color(0.43, 0.37, 0.70),
			"visual_sheet": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_004_crystal_spider_idle_refined_8f.png",
			"visual_action_prefix": "res://Assets/Characters/P0/ActionSheets/ENM_NML_004_crystal_spider",
			"visual_frame_size": Vector2i(160, 160),
			"visual_frame_count": 8,
			"visual_offset": Vector2(0, -34),
			"visual_scale": Vector2(0.52, 0.52),
			"attack_active_frames": [3, 4],
		},
		{
			"id": "grave_gargoyle",
			"display_name": "GraveGargoyle",
			"soul_reward": 18,
			"ai_profile": "heavy_slam",
			"spawn_position": Vector2(1040, 396),
			"body_size": Vector2(66, 86),
			"tint": Color(0.38, 0.37, 0.34),
			"visual_sheet": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_ELT_001_grave_gargoyle_idle_refined_8f.png",
			"visual_action_prefix": "res://Assets/Characters/P0/ActionSheets/ENM_ELT_001_grave_gargoyle",
			"visual_frame_size": Vector2i(192, 192),
			"visual_frame_count": 8,
			"visual_offset": Vector2(0, -55),
			"visual_scale": Vector2(0.64, 0.64),
			"attack_active_frames": [4],
		},
	]

	var tuned_definitions: Array[Dictionary] = []
	for definition: Dictionary in definitions:
		tuned_definitions.append(_merge_combat_tuning(definition))
	return tuned_definitions


static func get_p0_boss_definitions() -> Array[Dictionary]:
	var definitions: Array[Dictionary] = [
		{
			"id": "boss_001",
			"display_name": "Crystal Guardian",
			"soul_reward": 45,
			"clear_reward": 35,
			"ai_profile": "heavy_slam",
			"spawn_position": Vector2(760, 402),
			"body_size": Vector2(112, 148),
			"max_hp": 160,
			"attack_damage": 18,
			"knockback_force": 360.0,
			"attack_windup": 0.62,
			"attack_active_time": 0.32,
			"attack_recovery": 0.82,
			"contact_damage_cooldown": 0.95,
			"tint": Color(0.52, 0.66, 0.88),
			"visual_sheet": "res://Assets/Characters/P0/SpritesheetsRefined/BOSS_001_crystal_guardian_idle_refined_8f.png",
			"visual_action_prefix": "res://Assets/Characters/P0/ActionSheets/BOSS_001_crystal_guardian",
			"visual_frame_size": Vector2i(256, 256),
			"visual_frame_count": 8,
			"visual_offset": Vector2(0, -88),
			"visual_scale": Vector2(0.82, 0.82),
			"attack_active_frames": [3, 4],
		},
	]
	return definitions


static func _merge_combat_tuning(definition: Dictionary) -> Dictionary:
	var tuned_definition: Dictionary = definition.duplicate(true)
	var enemy_id: String = String(tuned_definition.get("id", ""))
	var combat_tuning: Dictionary = P0CombatTuningScript.get_enemy_tuning(enemy_id)
	for key: Variant in combat_tuning.keys():
		tuned_definition[key] = combat_tuning[key]
	return tuned_definition
