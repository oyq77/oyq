extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const EXPECTED_FRAME_COUNT := 8
const EXPECTED_GENERATED_ASSETS: Dictionary = {
	"res://Assets/Characters/P0/SpritesheetsRefined/CHR_PLR_001_idle_refined_8f.png": "res://prd/character_handdrawn_crops/model_only/001_CHR_PLR_001_model.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_001_ash_crawler_idle_refined_8f.png": "res://prd/character_handdrawn_crops/model_only/002_ENM_NML_001_model.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_002_ash_moth_idle_refined_8f.png": "res://prd/character_handdrawn_crops/model_only/003_ENM_NML_002_model.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_003_cave_bat_idle_refined_8f.png": "res://prd/character_handdrawn_crops/model_only/004_ENM_NML_003_model.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_004_crystal_spider_idle_refined_8f.png": "res://prd/character_handdrawn_crops/model_only/005_ENM_NML_004_model.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_ELT_001_grave_gargoyle_idle_refined_8f.png": "res://prd/character_handdrawn_crops/model_only/029_ENM_ELT_001_model.png",
}
const DISALLOWED_DIRECT_CROPS: Array[String] = [
	"res://Assets/Characters/P0/Handdrawn/CHR_PLR_001_model.png",
	"res://Assets/Characters/P0/Handdrawn/ENM_NML_001_ash_crawler_model.png",
	"res://Assets/Characters/P0/Handdrawn/ENM_NML_002_ash_moth_model.png",
	"res://Assets/Characters/P0/Handdrawn/ENM_NML_003_cave_bat_model.png",
	"res://Assets/Characters/P0/Handdrawn/ENM_NML_004_crystal_spider_model.png",
	"res://Assets/Characters/P0/Handdrawn/ENM_ELT_001_grave_gargoyle_model.png",
]

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0HanddrawnSpritesheetSmoke] start")
	for direct_crop_path: String in DISALLOWED_DIRECT_CROPS:
		_assert(not FileAccess.file_exists(direct_crop_path), "direct crop should not be a Godot runtime asset: %s" % direct_crop_path)

	for target_path: String in EXPECTED_GENERATED_ASSETS:
		var source_path: String = String(EXPECTED_GENERATED_ASSETS[target_path])
		_assert(FileAccess.file_exists(source_path), "handdrawn source exists: %s" % source_path)
		_assert(FileAccess.file_exists(target_path), "generated spritesheet exists: %s" % target_path)
		if FileAccess.file_exists(target_path) and FileAccess.file_exists(source_path):
			_assert(FileAccess.get_md5(target_path) != FileAccess.get_md5(source_path), "spritesheet must be generated, not copied: %s" % target_path)
			_assert(_is_wide_spritesheet(target_path), "spritesheet should be wider than source model: %s" % target_path)

	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null and _uses_generated_idle_sheet(player), "player should use generated 8-frame handdrawn spritesheet")

	var checked_enemies: int = 0
	for enemy: Node in get_nodes_in_group("p0_enemy"):
		if _uses_generated_idle_sheet(enemy):
			checked_enemies += 1
	_assert(checked_enemies == 5, "all P0 enemies should use generated 8-frame handdrawn spritesheets")

	_finish()


func _is_wide_spritesheet(target_path: String) -> bool:
	var image: Image = Image.new()
	if image.load(ProjectSettings.globalize_path(target_path)) != OK:
		return false
	return image.get_width() >= image.get_height() * 2


func _uses_generated_idle_sheet(owner: Node) -> bool:
	var sprite: AnimatedSprite2D = owner.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return false
	if not sprite.sprite_frames.has_animation("idle"):
		return false
	return sprite.sprite_frames.get_frame_count("idle") == EXPECTED_FRAME_COUNT


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("[P0HanddrawnSpritesheetSmoke] PASS")
		quit(0)
	else:
		print("[P0HanddrawnSpritesheetSmoke] FAILURES: %s" % str(_failures))
		quit(1)
