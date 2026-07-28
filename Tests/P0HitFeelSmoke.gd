extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0HitFeelSmoke] start")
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

	await _verify_player_hit_confirms_feedback(room, player, enemy)
	_finish()


func _verify_player_hit_confirms_feedback(room: Node, player: Node2D, enemy: Node2D) -> void:
	_assert(player.has_method("get_player_hit_feel_state"), "player should expose hit feel state")
	_assert(room.has_method("get_hit_feel_debug_state"), "room should expose hit feel debug state")
	if not player.has_method("get_player_hit_feel_state") or not room.has_method("get_hit_feel_debug_state"):
		return

	var stats: Resource = player.get("stats") as Resource
	if stats != null:
		stats.set("attack_power", 4)

	player.global_position = Vector2(100.0, 396.0)
	enemy.global_position = Vector2(168.0, 396.0)
	player.call("set_facing_direction", 1.0)
	_send_attack_event(player)
	await _wait_physics_frames(8)

	var active_flow: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(String(active_flow.get("phase", "")) == "active", "real input should put player in active attack phase before hit")
	_assert(int(active_flow.get("combo_step", 0)) == 1, "first hit should happen on combo step 1")

	var hp_before: int = int(enemy.get("current_hp"))
	var hit_ok: bool = bool(player.call("try_attack_target", enemy))
	await process_frame
	var hp_after: int = int(enemy.get("current_hp"))
	_assert(hit_ok, "overlapping active attack should confirm a hit")
	_assert(hp_after < hp_before, "confirmed hit should damage enemy")

	var player_feel: Dictionary = player.call("get_player_hit_feel_state") as Dictionary
	_assert(bool(player_feel.get("hit_confirmed", false)), "player hit feel should mark last hit as confirmed")
	_assert(int(player_feel.get("hit_confirm_count", 0)) == 1, "player hit confirm count should increase once")
	_assert(float(player_feel.get("last_hit_stop_duration", 0.0)) > 0.0, "player should request hit stop duration")

	var enemy_feedback: Dictionary = enemy.call("get_combat_feedback_state") as Dictionary
	_assert(bool(enemy_feedback.get("hurt_flash_active", false)), "enemy should enter visible hurt flash after hit")

	var room_feedback: Dictionary = room.call("get_hit_feel_debug_state") as Dictionary
	_assert(bool(room_feedback.get("hit_confirmed", false)), "room debug state should show hit confirmed")
	_assert(String(room_feedback.get("attack_phase", "")) == "active", "room debug state should show current attack phase")
	_assert(int(room_feedback.get("combo_step", 0)) == 1, "room debug state should show current combo step")
	_assert(int(room_feedback.get("hit_stop_pulse_count", 0)) >= 1, "confirmed hit should trigger hit stop")
	_assert(int(room_feedback.get("shake_pulse_count", 0)) >= 1, "confirmed hit should trigger camera shake")
	_assert(int(room_feedback.get("slash_particle_count", 0)) >= 1, "confirmed hit should trigger slash particles")
	_assert(int(room_feedback.get("hit_sound_count", 0)) >= 1, "confirmed hit should trigger hit sound")

	var camera: Camera2D = room.get_node_or_null("P0CombatCamera") as Camera2D
	var particles: CPUParticles2D = room.get_node_or_null("HitSlashParticles") as CPUParticles2D
	var audio: AudioStreamPlayer = room.get_node_or_null("HitSound") as AudioStreamPlayer
	var feel_label: Label = room.get_node_or_null("HUDLayer/HUD/FeelLabel") as Label
	_assert(camera != null, "test room should include combat feedback camera")
	_assert(particles != null, "test room should include slash particle emitter")
	_assert(audio != null and audio.stream != null, "test room should include generated hit sound stream")
	_assert(feel_label != null and feel_label.text.contains("PHASE active"), "HUD should show attack phase")
	_assert(feel_label != null and feel_label.text.contains("COMBO 1"), "HUD should show combo step")
	_assert(feel_label != null and feel_label.text.contains("HIT yes"), "HUD should show hit confirmed")


func _first_p0_enemy() -> Node2D:
	for enemy: Node in get_nodes_in_group("p0_enemy"):
		if enemy is Node2D:
			return enemy as Node2D
	return null


func _send_attack_event(player: Node2D) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "attack"
	event.pressed = true
	player.call("_unhandled_input", event)


func _wait_physics_frames(count: int) -> void:
	for _index: int in range(count):
		await physics_frame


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
		print("[P0HitFeelSmoke] PASS")
		quit(0)
	else:
		print("[P0HitFeelSmoke] FAILURES: %s" % str(_failures))
		quit(1)
