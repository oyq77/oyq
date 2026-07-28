extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const SAFE_MIN_X := 48.0
const SAFE_MAX_X := 1232.0

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0PlayerHurtFeelSmoke] start")
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	_room = room
	root.add_child(room)
	await process_frame
	await physics_frame

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	var enemy: Node2D = _first_p0_enemy()
	_assert(player != null, "room should contain Player")
	_assert(enemy != null, "room should contain at least one P0 enemy")
	if player == null or enemy == null:
		_finish()
		return

	await _verify_enemy_hit_triggers_player_hurt_feedback(room, player, enemy)
	_finish()


func _verify_enemy_hit_triggers_player_hurt_feedback(room: Node, player: Node2D, enemy: Node2D) -> void:
	_assert(player.has_method("get_player_hurt_feel_state"), "player should expose hurt feel state")
	_assert(room.has_method("get_player_hurt_debug_state"), "room should expose player hurt debug state")
	if not player.has_method("get_player_hurt_feel_state") or not room.has_method("get_player_hurt_debug_state"):
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats")
	if stats == null:
		return

	player.global_position = Vector2(58.0, 396.0)
	enemy.global_position = Vector2(120.0, 396.0)
	player.set("velocity", Vector2.ZERO)
	var hp_before: int = int(stats.get("current_hp"))
	var hit_ok: bool = bool(enemy.call("try_contact_damage", player))
	await process_frame
	var hp_after: int = int(stats.get("current_hp"))
	_assert(hit_ok, "enemy contact damage should be accepted once")
	_assert(hp_after < hp_before, "accepted enemy hit should reduce player HP")

	var player_hurt: Dictionary = player.call("get_player_hurt_feel_state") as Dictionary
	_assert(bool(player_hurt.get("hurt_received", false)), "player hurt state should mark the last hit as received")
	_assert(int(player_hurt.get("hurt_received_count", 0)) == 1, "player hurt received count should increase once")
	_assert(int(player_hurt.get("last_hurt_damage", 0)) == int(enemy.get("attack_damage")), "player hurt state should record enemy damage")
	_assert(bool(player_hurt.get("hurt_flash_active", false)), "player should enter red hurt flash after damage")
	_assert(bool(player_hurt.get("invulnerability_flicker_active", false)), "player should flicker during invulnerability")
	_assert(float(player_hurt.get("last_hurt_stop_duration", 0.0)) > 0.0, "player should request hurt hit-stop duration")
	_assert(bool(player_hurt.get("last_knockback_controlled", false)), "edge hit should clamp knockback landing inside room")
	var landing_position: Vector2 = player_hurt.get("knockback_landing_position", Vector2.ZERO) as Vector2
	_assert(landing_position.x >= SAFE_MIN_X and landing_position.x <= SAFE_MAX_X, "controlled knockback landing should stay inside safe room bounds")

	var visual_sprite: AnimatedSprite2D = player.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	_assert(visual_sprite != null and visual_sprite.self_modulate != Color.WHITE, "player visual should tint during hurt flash/flicker")

	var room_hurt: Dictionary = room.call("get_player_hurt_debug_state") as Dictionary
	_assert(bool(room_hurt.get("hurt_received", false)), "room debug state should show player hurt received")
	_assert(int(room_hurt.get("hurt_stop_pulse_count", 0)) >= 1, "player hurt should trigger hurt stop")
	_assert(int(room_hurt.get("hurt_sound_count", 0)) >= 1, "player hurt should trigger hurt sound")
	_assert(int(room_hurt.get("health_bar_shake_count", 0)) >= 1, "player hurt should trigger health bar shake")
	_assert(float(room_hurt.get("health_bar_shake_time_left", 0.0)) > 0.0, "health bar shake should remain active after hit")

	var hurt_sound: AudioStreamPlayer = room.get_node_or_null("PlayerHurtSound") as AudioStreamPlayer
	var health_bar: ProgressBar = room.get_node_or_null("HUDLayer/HUD/HealthBar") as ProgressBar
	var hurt_label: Label = room.get_node_or_null("HUDLayer/HUD/HurtLabel") as Label
	_assert(hurt_sound != null and hurt_sound.stream != null, "test room should include generated player hurt sound stream")
	_assert(health_bar != null and health_bar.position != Vector2(24.0, 24.0), "health bar should visibly shake away from its base position")
	_assert(hurt_label != null and hurt_label.text.contains("HURT yes"), "HUD should show player hurt state")
	_assert(hurt_label != null and hurt_label.text.contains("INV yes"), "HUD should show invulnerability flicker state")

	var hp_after_second_try: int = int(stats.get("current_hp"))
	var second_hit_ok: bool = bool(enemy.call("try_contact_damage", player))
	var player_hurt_after_second: Dictionary = player.call("get_player_hurt_feel_state") as Dictionary
	_assert(not second_hit_ok, "second enemy contact during cooldown/invulnerability should be rejected")
	_assert(int(stats.get("current_hp")) == hp_after_second_try, "rejected second hit should not change player HP")
	_assert(int(player_hurt_after_second.get("hurt_received_count", 0)) == 1, "rejected second hit should not create another hurt feedback pulse")


func _first_p0_enemy() -> Node2D:
	for enemy: Node in get_nodes_in_group("p0_enemy"):
		if enemy is Node2D:
			return enemy as Node2D
	return null


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	Engine.time_scale = 1.0
	if _room != null and is_instance_valid(_room):
		_room.free()
	if _failures.is_empty():
		print("[P0PlayerHurtFeelSmoke] PASS")
		quit(0)
	else:
		print("[P0PlayerHurtFeelSmoke] FAILURES: %s" % str(_failures))
		quit(1)
