extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const FRAME_COUNT := 8
const MIN_FRAME_PADDING := 4
const MAX_ROOT_DRIFT_PX := 3
const MIN_DIFF_RATIO := 0.0015
const MAX_DIFF_RATIO := 0.18

const REFINED_ASSETS: Dictionary = {
	"CHR_PLR_001": {
		"path": "res://Assets/Characters/P0/SpritesheetsRefined/CHR_PLR_001_idle_refined_8f.png",
		"frame_size": Vector2i(192, 288),
	},
	"ENM_NML_001": {
		"path": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_001_ash_crawler_idle_refined_8f.png",
		"frame_size": Vector2i(160, 128),
	},
	"ENM_NML_002": {
		"path": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_002_ash_moth_idle_refined_8f.png",
		"frame_size": Vector2i(160, 128),
	},
	"ENM_NML_003": {
		"path": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_003_cave_bat_idle_refined_8f.png",
		"frame_size": Vector2i(160, 160),
	},
	"ENM_NML_004": {
		"path": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_NML_004_crystal_spider_idle_refined_8f.png",
		"frame_size": Vector2i(160, 160),
	},
	"ENM_ELT_001": {
		"path": "res://Assets/Characters/P0/SpritesheetsRefined/ENM_ELT_001_grave_gargoyle_idle_refined_8f.png",
		"frame_size": Vector2i(192, 192),
	},
}

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0SpriteRefinementSmoke] start")
	_verify_refined_assets()
	await _verify_runtime_visual_alignment()
	_finish()


func _verify_refined_assets() -> void:
	for asset_id: String in REFINED_ASSETS:
		var spec: Dictionary = REFINED_ASSETS[asset_id] as Dictionary
		var asset_path: String = String(spec["path"])
		var frame_size: Vector2i = spec["frame_size"] as Vector2i
		_assert(FileAccess.file_exists(asset_path), "refined spritesheet exists: %s" % asset_path)
		if not FileAccess.file_exists(asset_path):
			continue

		var image: Image = Image.new()
		var error: Error = image.load(ProjectSettings.globalize_path(asset_path))
		_assert(error == OK, "refined spritesheet should load: %s" % asset_path)
		if error != OK:
			continue

		_assert(image.get_width() == frame_size.x * FRAME_COUNT, "%s width should be frame_width * 8" % asset_id)
		_assert(image.get_height() == frame_size.y, "%s height should equal frame_height" % asset_id)
		_assert(_has_clean_frame_padding(image, frame_size), "%s should keep transparent padding around every frame" % asset_id)
		_assert(_has_soft_nonwhite_edges(image), "%s should have softened non-white transparent edges" % asset_id)
		_assert(_has_controlled_motion(image, frame_size), "%s should have visible but controlled frame motion" % asset_id)


func _verify_runtime_visual_alignment() -> void:
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 room scene should load")
	if packed == null:
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null and _node_visual_is_aligned(player, 0.95, 2.05), "player visual should align with collision body")

	var aligned_enemy_count: int = 0
	for enemy: Node in get_nodes_in_group("p0_enemy"):
		var enemy_aligned: bool = _node_visual_is_aligned(enemy, 0.85, 2.25)
		_assert(enemy_aligned, "P0 enemy visual should align with collision body: %s" % enemy.name)
		if enemy_aligned:
			aligned_enemy_count += 1
	_assert(aligned_enemy_count == 5, "all P0 enemy visuals should align with collision bodies")


func _has_clean_frame_padding(image: Image, frame_size: Vector2i) -> bool:
	for frame_index: int in range(FRAME_COUNT):
		var box: Rect2i = _alpha_box(image, frame_size, frame_index)
		if box.size == Vector2i.ZERO:
			return false
		if box.position.x < MIN_FRAME_PADDING:
			return false
		if box.position.y < MIN_FRAME_PADDING:
			return false
		if box.position.x + box.size.x > frame_size.x - MIN_FRAME_PADDING:
			return false
		if box.position.y + box.size.y > frame_size.y - MIN_FRAME_PADDING:
			return false
	return true


func _has_soft_nonwhite_edges(image: Image) -> bool:
	var soft_edge_pixels: int = 0
	var white_edge_pixels: int = 0
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			var color: Color = image.get_pixel(x, y)
			if color.a <= 0.01 or color.a >= 0.98:
				continue
			soft_edge_pixels += 1
			if color.r > 0.88 and color.g > 0.88 and color.b > 0.88:
				white_edge_pixels += 1
	return soft_edge_pixels > 64 and white_edge_pixels == 0


func _has_controlled_motion(image: Image, frame_size: Vector2i) -> bool:
	var first_box: Rect2i = _alpha_box(image, frame_size, 0)
	if first_box.size == Vector2i.ZERO:
		return false

	var min_bottom: int = first_box.position.y + first_box.size.y
	var max_bottom: int = min_bottom
	var motionful_frames: int = 0
	for frame_index: int in range(1, FRAME_COUNT):
		var box: Rect2i = _alpha_box(image, frame_size, frame_index)
		if box.size == Vector2i.ZERO:
			return false

		var bottom: int = box.position.y + box.size.y
		min_bottom = min(min_bottom, bottom)
		max_bottom = max(max_bottom, bottom)

		var diff_ratio: float = _frame_diff_ratio(image, frame_size, 0, frame_index)
		if diff_ratio > MIN_DIFF_RATIO:
			motionful_frames += 1
		if diff_ratio > MAX_DIFF_RATIO:
			return false

	return max_bottom - min_bottom <= MAX_ROOT_DRIFT_PX and motionful_frames >= 4


func _node_visual_is_aligned(owner: Node, min_ratio: float, max_ratio: float) -> bool:
	var sprite: AnimatedSprite2D = owner.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	var collision: CollisionShape2D = owner.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if sprite == null or collision == null:
		return false
	if sprite.sprite_frames == null or not sprite.sprite_frames.has_animation("idle"):
		return false
	if sprite.sprite_frames.get_frame_count("idle") != FRAME_COUNT:
		return false

	var texture: AtlasTexture = sprite.sprite_frames.get_frame_texture("idle", 0) as AtlasTexture
	if texture == null:
		return false
	var image: Image = (texture.atlas as Texture2D).get_image()
	if image == null:
		return false
	var frame_size: Vector2i = Vector2i(int(texture.region.size.x), int(texture.region.size.y))
	var box: Rect2i = _alpha_box(image, frame_size, 0)
	if box.size == Vector2i.ZERO:
		return false

	var rectangle: RectangleShape2D = collision.shape as RectangleShape2D
	if rectangle == null:
		return false
	var visual_height: float = float(box.size.y) * abs(sprite.scale.y)
	var body_height: float = rectangle.size.y
	var ratio: float = visual_height / body_height
	if ratio < min_ratio or ratio > max_ratio:
		return false

	var visual_bottom: float = sprite.position.y + (float(box.position.y + box.size.y) - float(frame_size.y) * 0.5) * sprite.scale.y
	var collision_bottom: float = collision.position.y + rectangle.size.y * 0.5
	return abs(visual_bottom - collision_bottom) <= 8.0


func _alpha_box(image: Image, frame_size: Vector2i, frame_index: int) -> Rect2i:
	var min_x: int = frame_size.x
	var min_y: int = frame_size.y
	var max_x: int = -1
	var max_y: int = -1
	var x0: int = frame_index * frame_size.x
	for y: int in range(frame_size.y):
		for x: int in range(frame_size.x):
			if image.get_pixel(x0 + x, y).a <= 0.06:
				continue
			min_x = min(min_x, x)
			min_y = min(min_y, y)
			max_x = max(max_x, x)
			max_y = max(max_y, y)
	if max_x < min_x or max_y < min_y:
		return Rect2i(0, 0, 0, 0)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _frame_diff_ratio(image: Image, frame_size: Vector2i, a: int, b: int) -> float:
	var changed: int = 0
	var total: int = frame_size.x * frame_size.y
	var ax: int = a * frame_size.x
	var bx: int = b * frame_size.x
	for y: int in range(frame_size.y):
		for x: int in range(frame_size.x):
			var ca: Color = image.get_pixel(ax + x, y)
			var cb: Color = image.get_pixel(bx + x, y)
			if abs(ca.a - cb.a) > 0.05:
				changed += 1
	return float(changed) / float(total)


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("[P0SpriteRefinementSmoke] PASS")
		quit(0)
	else:
		print("[P0SpriteRefinementSmoke] FAILURES: %s" % str(_failures))
		quit(1)
