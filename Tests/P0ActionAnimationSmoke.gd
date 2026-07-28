extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"

const ACTIONS: Dictionary = {
	"idle": 8,
	"move": 8,
	"attack": 6,
	"hurt": 4,
	"death": 6,
}

const ACTION_ASSETS: Dictionary = {
	"CHR_PLR_001": {
		"frame_size": Vector2i(192, 288),
		"prefix": "res://Assets/Characters/P0/ActionSheets/CHR_PLR_001",
	},
	"ENM_NML_001": {
		"frame_size": Vector2i(160, 128),
		"prefix": "res://Assets/Characters/P0/ActionSheets/ENM_NML_001_ash_crawler",
	},
	"ENM_NML_002": {
		"frame_size": Vector2i(160, 128),
		"prefix": "res://Assets/Characters/P0/ActionSheets/ENM_NML_002_ash_moth",
	},
	"ENM_NML_003": {
		"frame_size": Vector2i(160, 160),
		"prefix": "res://Assets/Characters/P0/ActionSheets/ENM_NML_003_cave_bat",
	},
	"ENM_NML_004": {
		"frame_size": Vector2i(160, 160),
		"prefix": "res://Assets/Characters/P0/ActionSheets/ENM_NML_004_crystal_spider",
	},
	"ENM_ELT_001": {
		"frame_size": Vector2i(192, 192),
		"prefix": "res://Assets/Characters/P0/ActionSheets/ENM_ELT_001_grave_gargoyle",
	},
}

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0ActionAnimationSmoke] start")
	_verify_action_assets()
	await _verify_runtime_actions_and_hit_frames()
	_finish()


func _verify_action_assets() -> void:
	for actor_id: String in ACTION_ASSETS:
		var spec: Dictionary = ACTION_ASSETS[actor_id] as Dictionary
		var frame_size: Vector2i = spec["frame_size"] as Vector2i
		var prefix: String = String(spec["prefix"])
		for action: String in ACTIONS:
			var frame_count: int = int(ACTIONS[action])
			var sheet_path: String = "%s_%s_refined_%df.png" % [prefix, action, frame_count]
			_assert(FileAccess.file_exists(sheet_path), "%s %s action sheet exists" % [actor_id, action])
			if not FileAccess.file_exists(sheet_path):
				continue

			var image: Image = Image.new()
			var error: Error = image.load(ProjectSettings.globalize_path(sheet_path))
			_assert(error == OK, "%s %s action sheet should load" % [actor_id, action])
			if error != OK:
				continue

			_assert(image.get_width() == frame_size.x * frame_count, "%s %s width should match frame count" % [actor_id, action])
			_assert(image.get_height() == frame_size.y, "%s %s height should match frame size" % [actor_id, action])
			_assert(_sheet_has_content(image), "%s %s should contain visible pixels" % [actor_id, action])


func _verify_runtime_actions_and_hit_frames() -> void:
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 room scene should load")
	if packed == null:
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "room should contain Player")
	if player == null:
		return
	_assert(_owner_has_action_set(player), "player should expose idle/move/attack/hurt/death animations")
	_assert(_owner_has_concrete_attack_frames(player), "player should bind attack hitbox to concrete attack frames")

	var enemies: Array[Node] = []
	for enemy: Node in get_nodes_in_group("p0_enemy"):
		enemies.append(enemy)
		_assert(_owner_has_action_set(enemy), "enemy should expose idle/move/attack/hurt/death animations: %s" % enemy.name)
		_assert(_owner_has_concrete_attack_frames(enemy), "enemy should bind attack hitbox to concrete attack frames: %s" % enemy.name)
	_assert(enemies.size() == 5, "room should spawn five P0 enemies")

	if enemies.is_empty():
		return
	_verify_player_hit_requires_active_attack_frame(player, enemies[0])
	_verify_enemy_hit_requires_active_attack_frame(enemies[1], player)


func _owner_has_action_set(owner: Node) -> bool:
	var sprite: AnimatedSprite2D = owner.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return false
	for action: String in ACTIONS:
		if not sprite.sprite_frames.has_animation(action):
			return false
		if sprite.sprite_frames.get_frame_count(action) != int(ACTIONS[action]):
			return false
	return true


func _owner_has_concrete_attack_frames(owner: Node) -> bool:
	if not owner.has_method("get_animation_combat_state"):
		return false
	var state: Dictionary = owner.call("get_animation_combat_state") as Dictionary
	var active_frames: Array = state.get("attack_active_frames", []) as Array
	if active_frames.is_empty():
		return false
	if not owner.has_method("get_attack_hitbox_rect"):
		return false
	for frame_number: int in active_frames:
		var rect: Rect2 = owner.call("get_attack_hitbox_rect", frame_number) as Rect2
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			return false
	var inactive_rect: Rect2 = owner.call("get_attack_hitbox_rect", 0) as Rect2
	return inactive_rect.size == Vector2.ZERO


func _verify_player_hit_requires_active_attack_frame(player: Node, enemy: Node) -> void:
	if player is Node2D and enemy is Node2D:
		(player as Node2D).global_position = Vector2(100.0, 396.0)
		(enemy as Node2D).global_position = Vector2(168.0, 396.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0)

	var enemy_hp_before: int = int(enemy.get("current_hp"))
	player.call("play_action", "attack")
	_set_owner_frame(player, 0)
	var inactive_hit: bool = bool(player.call("try_attack_target", enemy))
	_assert(not inactive_hit, "player attack should not hit on inactive attack frame")
	_assert(int(enemy.get("current_hp")) == enemy_hp_before, "inactive player attack frame should not change enemy HP")

	var active_frame: int = _first_active_frame(player)
	_set_owner_frame(player, active_frame)
	var active_hit: bool = bool(player.call("try_attack_target", enemy))
	_assert(active_hit, "player attack should hit on active attack frame")
	_assert(int(enemy.get("current_hp")) < enemy_hp_before, "active player attack frame should damage enemy")


func _verify_enemy_hit_requires_active_attack_frame(enemy: Node, player: Node) -> void:
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats for enemy attack frame test")
	if stats == null:
		return
	if enemy is Node2D and player is Node2D:
		(player as Node2D).global_position = Vector2(96.0, 396.0)
		(enemy as Node2D).global_position = Vector2(150.0, 396.0)

	var hp_before: int = int(stats.get("current_hp"))
	enemy.call("play_action", "attack")
	_set_owner_frame(enemy, 0)
	var inactive_hit: bool = bool(enemy.call("try_attack_damage", player))
	_assert(not inactive_hit, "enemy attack should not hit on inactive attack frame")
	_assert(int(stats.get("current_hp")) == hp_before, "inactive enemy attack frame should not change player HP")

	var active_frame: int = _first_active_frame(enemy)
	_set_owner_frame(enemy, active_frame)
	var active_hit: bool = bool(enemy.call("try_attack_damage", player))
	_assert(active_hit, "enemy attack should hit on active attack frame")
	_assert(int(stats.get("current_hp")) < hp_before, "active enemy attack frame should damage player")


func _set_owner_frame(owner: Node, frame_number: int) -> void:
	var sprite: AnimatedSprite2D = owner.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.frame = frame_number


func _first_active_frame(owner: Node) -> int:
	var state: Dictionary = owner.call("get_animation_combat_state") as Dictionary
	var active_frames: Array = state.get("attack_active_frames", []) as Array
	if active_frames.is_empty():
		return 0
	return int(active_frames[0])


func _sheet_has_content(image: Image) -> bool:
	var content_pixels: int = 0
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			if image.get_pixel(x, y).a > 0.06:
				content_pixels += 1
				if content_pixels > 64:
					return true
	return false


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("[P0ActionAnimationSmoke] PASS")
		quit(0)
	else:
		print("[P0ActionAnimationSmoke] FAILURES: %s" % str(_failures))
		quit(1)
