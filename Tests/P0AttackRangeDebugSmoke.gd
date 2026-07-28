extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0AttackRangeDebugSmoke] start")
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "room should contain Player")
	var enemies: Array[Node2D] = []
	for enemy: Node in get_nodes_in_group("p0_enemy"):
		if enemy is Node2D:
			enemies.append(enemy as Node2D)
	_assert(enemies.size() == 5, "room should spawn five P0 enemies")
	if player == null or enemies.size() < 2:
		_finish()
		return

	_verify_debug_boxes(player, enemies)
	_verify_player_attack_requires_overlap(player, enemies[0])
	_verify_player_attack_uses_facing(player, enemies[0])
	_verify_enemy_attack_requires_overlap(enemies[1], player)
	_finish()


func _verify_debug_boxes(player: Node2D, enemies: Array[Node2D]) -> void:
	_assert(_owner_has_debug_boxes(player), "player should show combat debug hitbox/hurtbox nodes")
	for enemy: Node2D in enemies:
		_assert(_owner_has_debug_boxes(enemy), "enemy should show combat debug hitbox/hurtbox nodes: %s" % enemy.name)

	_set_owner_attack_frame(player)
	if player.has_method("update_combat_debug_view"):
		player.call("update_combat_debug_view")
	var player_hitbox: Polygon2D = player.get_node_or_null("CombatDebug/HitboxVisual") as Polygon2D
	_assert(player_hitbox != null and player_hitbox.visible and player_hitbox.polygon.size() == 4, "active player hitbox visual should be visible as a rectangle")


func _verify_player_attack_requires_overlap(player: Node2D, enemy: Node2D) -> void:
	_assert(_owner_supports_range_attack(player), "player should expose range-aware attack helpers")
	_assert(enemy.has_method("get_hurtbox_world_rect"), "enemy should expose world hurtbox rect")
	if not _owner_supports_range_attack(player) or not enemy.has_method("get_hurtbox_world_rect"):
		return

	var stats: Resource = player.get("stats") as Resource
	if stats != null:
		stats.set("attack_power", 4)

	player.global_position = Vector2(100, 396)
	enemy.global_position = Vector2(310, 396)
	player.call("set_facing_direction", 1.0)
	_set_owner_attack_frame(player)
	var hp_before_far: int = int(enemy.get("current_hp"))
	var far_hit: bool = bool(player.call("try_attack_target", enemy))
	_assert(not far_hit, "player active attack frame should miss when target hurtbox is outside hitbox")
	_assert(int(enemy.get("current_hp")) == hp_before_far, "out-of-range player attack should not change enemy HP")

	enemy.global_position = Vector2(168, 396)
	_set_owner_attack_frame(player)
	var hp_before_near: int = int(enemy.get("current_hp"))
	var near_hit: bool = bool(player.call("try_attack_target", enemy))
	_assert(near_hit, "player active attack frame should hit when hitbox overlaps target hurtbox")
	_assert(int(enemy.get("current_hp")) < hp_before_near, "overlapping player attack should damage enemy")


func _verify_player_attack_uses_facing(player: Node2D, enemy: Node2D) -> void:
	if not _owner_supports_range_attack(player):
		return

	player.global_position = Vector2(180, 396)
	enemy.global_position = Vector2(92, 396)
	player.call("set_facing_direction", 1.0)
	_set_owner_attack_frame(player)
	var hp_before_wrong_facing: int = int(enemy.get("current_hp"))
	var wrong_facing_hit: bool = bool(player.call("try_attack_target", enemy))
	_assert(not wrong_facing_hit, "player attack should miss target behind current facing direction")
	_assert(int(enemy.get("current_hp")) == hp_before_wrong_facing, "wrong-facing player attack should not damage enemy")

	player.call("set_facing_direction", -1.0)
	_set_owner_attack_frame(player)
	var hp_before_left_hit: int = int(enemy.get("current_hp"))
	var left_hit: bool = bool(player.call("try_attack_target", enemy))
	_assert(left_hit, "player attack should hit when facing the overlapping target")
	_assert(int(enemy.get("current_hp")) < hp_before_left_hit, "left-facing player attack should damage enemy")


func _verify_enemy_attack_requires_overlap(enemy: Node2D, player: Node2D) -> void:
	_assert(_owner_supports_range_attack(enemy), "enemy should expose range-aware attack helpers")
	_assert(player.has_method("get_hurtbox_world_rect"), "player should expose world hurtbox rect")
	if not _owner_supports_range_attack(enemy) or not player.has_method("get_hurtbox_world_rect"):
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats")
	if stats == null:
		return
	player.call("respawn_at", Vector2(96, 396))

	enemy.global_position = Vector2(320, 396)
	_set_owner_attack_frame(enemy)
	var hp_before_far: int = int(stats.get("current_hp"))
	var far_hit: bool = bool(enemy.call("try_attack_damage", player))
	_assert(not far_hit, "enemy active attack frame should miss when player hurtbox is outside hitbox")
	_assert(int(stats.get("current_hp")) == hp_before_far, "out-of-range enemy attack should not change player HP")

	enemy.global_position = Vector2(150, 396)
	_set_owner_attack_frame(enemy)
	var hp_before_near: int = int(stats.get("current_hp"))
	var near_hit: bool = bool(enemy.call("try_attack_damage", player))
	_assert(near_hit, "enemy active attack frame should hit when hitbox overlaps player hurtbox")
	_assert(int(stats.get("current_hp")) < hp_before_near, "overlapping enemy attack should damage player")


func _owner_has_debug_boxes(owner: Node2D) -> bool:
	var debug_root: Node = owner.get_node_or_null("CombatDebug")
	var hitbox: Polygon2D = owner.get_node_or_null("CombatDebug/HitboxVisual") as Polygon2D
	var hurtbox: Polygon2D = owner.get_node_or_null("CombatDebug/HurtboxVisual") as Polygon2D
	return debug_root != null and hitbox != null and hurtbox != null and hurtbox.visible and hurtbox.polygon.size() == 4


func _owner_supports_range_attack(owner: Node2D) -> bool:
	return owner.has_method("set_facing_direction") \
		and owner.has_method("get_attack_hitbox_world_rect") \
		and owner.has_method("get_hurtbox_world_rect") \
		and owner.has_method("get_attack_hitbox_rect") \
		and owner.has_method("play_action")


func _set_owner_attack_frame(owner: Node2D) -> void:
	owner.call("play_action", "attack")
	var sprite: AnimatedSprite2D = owner.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null:
		return
	var active_frame: int = _first_active_attack_frame(owner)
	sprite.frame = active_frame
	if owner.has_method("update_combat_debug_view"):
		owner.call("update_combat_debug_view")


func _first_active_attack_frame(owner: Node2D) -> int:
	if not owner.has_method("get_animation_combat_state"):
		return 0
	var state: Dictionary = owner.call("get_animation_combat_state") as Dictionary
	var active_frames: Array = state.get("attack_active_frames", []) as Array
	if active_frames.is_empty():
		return 0
	return int(active_frames[0])


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("[P0AttackRangeDebugSmoke] PASS")
		quit(0)
	else:
		print("[P0AttackRangeDebugSmoke] FAILURES: %s" % str(_failures))
		quit(1)
