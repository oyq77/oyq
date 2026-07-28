extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const EXPECTED_ASSETS: Array[String] = [
	"res://Assets/Characters/P0/SpritesheetsRefined/CHR_PLR_001_idle_refined_8f.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_001_ash_crawler_idle_refined_8f.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_002_ash_moth_idle_refined_8f.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_003_cave_bat_idle_refined_8f.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_004_crystal_spider_idle_refined_8f.png",
	"res://Assets/Characters/P0/SpritesheetsRefined/ENM_ELT_001_grave_gargoyle_idle_refined_8f.png",
]

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0VisualRoomSmoke] start")
	for asset_path: String in EXPECTED_ASSETS:
		_assert(FileAccess.file_exists(asset_path), "visual asset exists: %s" % asset_path)

	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 visual room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "room should contain Player")
	if player != null:
		_assert(_has_playing_idle_sprite(player), "player should have a playing idle AnimatedSprite2D")

	var visualized_enemy_count: int = 0
	for enemy: Node in get_nodes_in_group("p0_enemy"):
		if _has_playing_idle_sprite(enemy):
			visualized_enemy_count += 1
	_assert(visualized_enemy_count == 5, "all five P0 enemies should have playing idle AnimatedSprite2D")

	var hud: Node = room.get_node_or_null("HUDLayer/HUD")
	_assert(hud != null, "visual room should include HUD")
	if hud != null:
		_assert(hud.get_node_or_null("HealthBar") != null, "HUD should include HealthBar")
		_assert(hud.get_node_or_null("SoulLabel") != null, "HUD should include SoulLabel")
		_assert(hud.get_node_or_null("ClearLabel") != null, "HUD should include ClearLabel")
		_assert(hud.get_node_or_null("ResetButton") != null, "HUD should include ResetButton")

	if room.has_method("reset_test_room"):
		room.call("reset_test_room")
		await process_frame
		var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
		_assert(int(loop_state.get("defeated_count", -1)) == 0, "reset should clear defeated count")
		_assert(int(loop_state.get("pending_drop_count", -1)) == 0, "reset should clear pending drops")

	_finish()


func _has_playing_idle_sprite(owner: Node) -> bool:
	var sprite: AnimatedSprite2D = owner.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		sprite = owner.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		return false
	if sprite.sprite_frames == null:
		return false
	if not sprite.sprite_frames.has_animation("idle"):
		return false
	if sprite.sprite_frames.get_frame_count("idle") <= 0:
		return false
	return sprite.is_playing()


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("[P0VisualRoomSmoke] PASS")
		quit(0)
	else:
		print("[P0VisualRoomSmoke] FAILURES: %s" % str(_failures))
		quit(1)
