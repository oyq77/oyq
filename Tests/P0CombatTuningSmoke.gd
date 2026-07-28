extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const TUNING_SCRIPT := "res://Scripts/Combat/P0CombatTuning.gd"

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0CombatTuningSmoke] start")
	var tuning: GDScript = load(TUNING_SCRIPT) as GDScript
	_assert(tuning != null, "P0 combat tuning config should load")
	if tuning == null:
		_finish()
		return

	_assert(tuning.has_method("get_player_tuning"), "tuning should expose player combat values")
	_assert(tuning.has_method("get_enemy_tuning"), "tuning should expose enemy combat values")
	_assert(tuning.has_method("get_room_feedback_tuning"), "tuning should expose room feedback values")
	if not tuning.has_method("get_player_tuning") or not tuning.has_method("get_enemy_tuning") or not tuning.has_method("get_room_feedback_tuning"):
		_finish()
		return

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

	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "room should contain Player")
	if player == null:
		_finish()
		return

	_verify_player_uses_tuning(tuning, player)
	_verify_room_uses_tuning(tuning, room)
	_verify_enemy_catalog_uses_tuning(tuning)
	_verify_spawned_enemies_use_tuning(tuning)
	_finish()


func _verify_player_uses_tuning(tuning: GDScript, player: Node) -> void:
	var player_tuning: Dictionary = tuning.call("get_player_tuning") as Dictionary
	_assert(not player_tuning.is_empty(), "player tuning should not be empty")
	_assert(player.has_method("get_combat_tuning_state"), "player should expose applied combat tuning state")
	if player_tuning.is_empty() or not player.has_method("get_combat_tuning_state"):
		return

	var stats: Resource = player.get("stats") as Resource
	var hurtbox: Node = player.get_node_or_null("Hurtbox")
	var hitbox_manager: Node = player.get_node_or_null("HitboxManager")
	var applied: Dictionary = player.call("get_combat_tuning_state") as Dictionary
	_assert(stats != null, "player should expose stats")
	_assert(hurtbox != null, "player should expose hurtbox")
	_assert(hitbox_manager != null, "player should expose hitbox manager")
	if stats == null or hurtbox == null or hitbox_manager == null:
		return

	_assert(int(stats.get("max_hp")) == int(player_tuning.get("max_hp", -1)), "player max HP should come from tuning")
	_assert(int(stats.get("attack_power")) == int(player_tuning.get("attack_power", -1)), "player attack power should come from tuning")
	_assert(is_equal_approx(float(hurtbox.get("invulnerability_duration")), float(player_tuning.get("invulnerability_duration", -1.0))), "player invulnerability duration should come from tuning")
	_assert(is_equal_approx(float(hurtbox.get("knockback_force")), float(player_tuning.get("hurtbox_knockback_force", -1.0))), "player fallback hurtbox knockback should come from tuning")
	_assert(is_equal_approx(float(hitbox_manager.get("hit_stop_duration")), float(player_tuning.get("attack_hit_stop_duration", -1.0))), "player attack hit-stop should come from tuning")
	_assert(is_equal_approx(float(applied.get("attack_windup", -1.0)), float(player_tuning.get("attack_windup", -2.0))), "player attack windup should come from tuning")
	_assert(is_equal_approx(float(applied.get("attack_recovery", -1.0)), float(player_tuning.get("attack_recovery", -2.0))), "player attack recovery should come from tuning")
	_assert(is_equal_approx(float(applied.get("hurt_stop_duration", -1.0)), float(player_tuning.get("hurt_stop_duration", -2.0))), "player hurt hit-stop should come from tuning")
	_assert(is_equal_approx(float(applied.get("knockback_safe_min_x", -1.0)), float(player_tuning.get("knockback_safe_min_x", -2.0))), "player knockback safe min should come from tuning")


func _verify_room_uses_tuning(tuning: GDScript, room: Node) -> void:
	var room_tuning: Dictionary = tuning.call("get_room_feedback_tuning") as Dictionary
	_assert(not room_tuning.is_empty(), "room feedback tuning should not be empty")
	_assert(room.has_method("get_combat_tuning_state"), "room should expose applied combat tuning state")
	if room_tuning.is_empty() or not room.has_method("get_combat_tuning_state"):
		return

	var applied: Dictionary = room.call("get_combat_tuning_state") as Dictionary
	_assert(is_equal_approx(float(applied.get("hit_stop_time_scale", -1.0)), float(room_tuning.get("hit_stop_time_scale", -2.0))), "room hit-stop time scale should come from tuning")
	_assert(is_equal_approx(float(applied.get("hit_shake_duration", -1.0)), float(room_tuning.get("hit_shake_duration", -2.0))), "room camera shake duration should come from tuning")
	_assert(is_equal_approx(float(applied.get("health_bar_shake_duration", -1.0)), float(room_tuning.get("health_bar_shake_duration", -2.0))), "room health bar shake duration should come from tuning")


func _verify_enemy_catalog_uses_tuning(tuning: GDScript) -> void:
	var catalog: GDScript = load("res://Scripts/Enemies/EnemyCatalog.gd") as GDScript
	_assert(catalog != null, "enemy catalog should load")
	if catalog == null:
		return

	var definitions: Array[Dictionary] = catalog.call("get_p0_enemy_definitions") as Array[Dictionary]
	_assert(definitions.size() == 5, "enemy catalog should still expose five P0 enemies")
	for definition: Dictionary in definitions:
		var enemy_id: String = String(definition.get("id", ""))
		var enemy_tuning: Dictionary = tuning.call("get_enemy_tuning", enemy_id) as Dictionary
		_assert(not enemy_tuning.is_empty(), "tuning should include enemy id: %s" % enemy_id)
		if enemy_tuning.is_empty():
			continue
		_assert(int(definition.get("max_hp", -1)) == int(enemy_tuning.get("max_hp", -2)), "%s max HP should come from tuning" % enemy_id)
		_assert(int(definition.get("attack_damage", -1)) == int(enemy_tuning.get("attack_damage", -2)), "%s contact damage should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(definition.get("knockback_force", -1.0)), float(enemy_tuning.get("knockback_force", -2.0))), "%s knockback force should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(definition.get("attack_windup", -1.0)), float(enemy_tuning.get("attack_windup", -2.0))), "%s windup should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(definition.get("attack_active_time", -1.0)), float(enemy_tuning.get("attack_active_time", -2.0))), "%s active time should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(definition.get("attack_recovery", -1.0)), float(enemy_tuning.get("attack_recovery", -2.0))), "%s recovery should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(definition.get("contact_damage_cooldown", -1.0)), float(enemy_tuning.get("contact_damage_cooldown", -2.0))), "%s contact cooldown should come from tuning" % enemy_id)


func _verify_spawned_enemies_use_tuning(tuning: GDScript) -> void:
	for enemy: Node in get_nodes_in_group("p0_enemy"):
		var enemy_id: String = String(enemy.get("enemy_id"))
		var enemy_tuning: Dictionary = tuning.call("get_enemy_tuning", enemy_id) as Dictionary
		_assert(not enemy_tuning.is_empty(), "spawned enemy should have tuning: %s" % enemy_id)
		if enemy_tuning.is_empty():
			continue
		_assert(int(enemy.get("max_hp")) == int(enemy_tuning.get("max_hp", -1)), "spawned %s max HP should come from tuning" % enemy_id)
		_assert(int(enemy.get("attack_damage")) == int(enemy_tuning.get("attack_damage", -1)), "spawned %s attack damage should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(enemy.get("knockback_force")), float(enemy_tuning.get("knockback_force", -1.0))), "spawned %s knockback should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(enemy.get("attack_windup")), float(enemy_tuning.get("attack_windup", -1.0))), "spawned %s windup should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(enemy.get("attack_active_time")), float(enemy_tuning.get("attack_active_time", -1.0))), "spawned %s active time should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(enemy.get("attack_recovery")), float(enemy_tuning.get("attack_recovery", -1.0))), "spawned %s recovery should come from tuning" % enemy_id)
		_assert(is_equal_approx(float(enemy.get("contact_damage_cooldown")), float(enemy_tuning.get("contact_damage_cooldown", -1.0))), "spawned %s contact cooldown should come from tuning" % enemy_id)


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
		print("[P0CombatTuningSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatTuningSmoke] FAILURES: %s" % str(_failures))
		quit(1)
