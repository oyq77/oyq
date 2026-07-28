extends SceneTree

const ROOM_SCENE: String = "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const EXPECTED_ENEMY_COUNT: int = 5

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0ClearExitGateSmoke] start")
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame

	_assert(room.has_method("get_exit_gate_state"), "room should expose exit gate state")
	_assert(room.has_method("attempt_exit_gate"), "room should expose exit gate activation")
	_assert(room.has_method("handle_exit_gate_interact"), "room should expose exit gate input handler")
	if not room.has_method("get_exit_gate_state") or not room.has_method("attempt_exit_gate") or not room.has_method("handle_exit_gate_interact"):
		_finish()
		return

	_verify_exit_gate_nodes(room)
	_verify_initial_locked_state(room)
	await _clear_room(room)
	await _verify_unlocked_state(room)
	_finish()


func _verify_exit_gate_nodes(room: Node) -> void:
	var exit_gate: Area2D = room.get_node_or_null("ExitGate") as Area2D
	var exit_label: Label = room.get_node_or_null("HUDLayer/HUD/ExitGateLabel") as Label
	_assert(exit_gate != null, "room should include an ExitGate Area2D")
	_assert(exit_label != null, "HUD should include exit gate label")


func _verify_initial_locked_state(room: Node) -> void:
	var player: Node = room.get_node_or_null("Player")
	var state: Dictionary = room.call("get_exit_gate_state") as Dictionary
	var exit_label: Label = room.get_node_or_null("HUDLayer/HUD/ExitGateLabel") as Label
	_assert(not bool(state.get("unlocked", true)), "exit gate should start locked")
	_assert(not bool(state.get("activated", true)), "exit gate should start inactive")
	_assert(String(state.get("target_room_id", "")) == "p0_next_room_stub", "exit gate should expose target room id")
	_assert(not bool(room.call("attempt_exit_gate", player)), "locked exit gate should reject activation")
	_assert(exit_label != null and exit_label.text.contains("LOCKED"), "HUD should show locked exit")


func _clear_room(room: Node) -> void:
	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "room should contain player before clearing")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before clearing")
	if stats != null:
		stats.set("attack_power", 999)

	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		enemies.append(node)
	_assert(enemies.size() == EXPECTED_ENEMY_COUNT, "room should spawn five P0 enemies")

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
		_assert(hit_ok, "active attack should defeat enemy before unlocking exit: %s" % enemy.name)
		await process_frame


func _verify_unlocked_state(room: Node) -> void:
	var player: Node = room.get_node_or_null("Player")
	var state: Dictionary = room.call("get_exit_gate_state") as Dictionary
	var exit_label: Label = room.get_node_or_null("HUDLayer/HUD/ExitGateLabel") as Label
	var exit_gate: Area2D = room.get_node_or_null("ExitGate") as Area2D
	_assert(bool(state.get("unlocked", false)), "exit gate should unlock after room clear")
	_assert(not bool(state.get("activated", true)), "exit gate should stay inactive until used")
	_assert(exit_label != null and exit_label.text.contains("OPEN"), "HUD should show open exit")
	if player is Node2D:
		(player as Node2D).global_position = Vector2(96.0, 396.0)
	await process_frame
	var far_state: Dictionary = room.call("get_exit_gate_state") as Dictionary
	_assert(not bool(far_state.get("player_in_range", true)), "exit gate state should report player outside range")
	_assert(not bool(room.call("handle_exit_gate_interact")), "exit input handler should reject activation outside interaction range")
	var rejected_state: Dictionary = room.call("get_exit_gate_state") as Dictionary
	_assert(not bool(rejected_state.get("activated", true)), "rejected exit activation should keep gate inactive")
	if player is Node2D and exit_gate != null:
		(player as Node2D).global_position = exit_gate.global_position
	await process_frame
	var near_state: Dictionary = room.call("get_exit_gate_state") as Dictionary
	_assert(bool(near_state.get("player_in_range", false)), "exit gate state should report player inside range")
	_assert(exit_label != null and exit_label.text.contains("PRESS"), "HUD should prompt for exit input when player is in range")
	_assert(bool(room.call("handle_exit_gate_interact")), "exit input handler should activate when player is in range")

	var activated_state: Dictionary = room.call("get_exit_gate_state") as Dictionary
	_assert(bool(activated_state.get("activated", false)), "exit gate should report activated after use")
	_assert(exit_label != null and exit_label.text.contains("USED"), "HUD should show used exit")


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
	Engine.time_scale = 1.0
	if _failures.is_empty():
		print("[P0ClearExitGateSmoke] PASS")
		quit(0)
	else:
		print("[P0ClearExitGateSmoke] FAILURES: %s" % str(_failures))
		quit(1)
