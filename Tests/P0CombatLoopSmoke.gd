extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const EXPECTED_ENEMY_COUNT := 5
const EXPECTED_SOUL_REWARD := 74

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0CombatLoopSmoke] start")
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 room scene must exist: %s" % ROOM_SCENE)
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "room must contain Player")
	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		enemies.append(node)
	_assert(enemies.size() == EXPECTED_ENEMY_COUNT, "room must spawn five P0 enemies")

	if player == null or enemies.is_empty():
		_finish()
		return

	_verify_enemy_contact_damage(player, enemies[0])
	await _verify_player_attack_and_rewards(player, enemies, room)
	_finish()


func _verify_enemy_contact_damage(player: Node, enemy: Node) -> void:
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player must expose stats")
	if stats == null:
		return

	var hp_before: int = int(stats.get("current_hp"))
	var hit_ok: bool = bool(enemy.call("try_contact_damage", player))
	var hp_after: int = int(stats.get("current_hp"))
	var hurtbox: Node = player.get_node_or_null("Hurtbox")

	_assert(hit_ok, "enemy contact damage should hit player once")
	_assert(hp_after < hp_before, "player HP should decrease after enemy contact")
	_assert((player.get("velocity") as Vector2).length() > 0.0, "player should receive knockback")
	_assert(hurtbox != null and bool(hurtbox.get("is_invulnerable")), "player hurtbox should enter invulnerability")

	var hp_after_second_try: int = int(stats.get("current_hp"))
	var second_hit_ok: bool = bool(enemy.call("try_contact_damage", player))
	_assert(not second_hit_ok, "second contact hit during cooldown/invulnerability should be rejected")
	_assert(int(stats.get("current_hp")) == hp_after_second_try, "second rejected hit should not change HP")
	player.call("respawn_at", Vector2(96, 396))


func _verify_player_attack_and_rewards(player: Node, enemies: Array[Node], room: Node) -> void:
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player stats must exist before reward verification")
	if stats == null:
		return
	stats.set("attack_power", 999)
	var hitbox_manager: Node = player.get_node_or_null("HitboxManager")
	_assert(hitbox_manager != null, "player must contain HitboxManager")
	if hitbox_manager == null:
		return

	for enemy: Node in enemies:
		if not is_instance_valid(enemy):
			continue
		if enemy is Node2D and player is Node2D:
			(player as Node2D).global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
			if player.has_method("set_facing_direction"):
				player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		var hit_ok: bool = bool(player.call("try_attack_target", enemy))
		_assert(hit_ok, "player active attack frame should defeat P0 enemy: %s" % enemy.name)
		await process_frame

	var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(loop_state.get("defeated_count", 0)) == EXPECTED_ENEMY_COUNT, "all P0 enemies should be defeated")
	_assert(int(loop_state.get("pending_drop_count", 0)) == EXPECTED_ENEMY_COUNT, "each defeated enemy should create one soul drop")
	_assert(bool(loop_state.get("clear_reward_claimed", false)), "room clear reward should be claimed")

	room.call("collect_all_pending_drops", player)
	await process_frame
	var final_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
	_assert(int(final_state.get("pending_drop_count", -1)) == 0, "all soul drops should be collectible")
	_assert(int(stats.get("soul")) == EXPECTED_SOUL_REWARD, "player should receive enemy drops plus clear reward")


func _set_owner_frame(owner: Node, frame_number: int) -> void:
	var sprite: AnimatedSprite2D = owner.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.frame = frame_number


func _first_active_attack_frame(owner: Node) -> int:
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
		print("[P0CombatLoopSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatLoopSmoke] FAILURES: %s" % str(_failures))
		quit(1)
