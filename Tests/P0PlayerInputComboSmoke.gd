extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0PlayerInputComboSmoke] start")
	_verify_input_map()

	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 room scene should load")
	if packed == null:
		_cleanup_inputs()
		_finish()
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await physics_frame

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "room should contain Player")
	if player == null:
		_cleanup_inputs()
		_finish()
		return

	await _verify_attack_input_starts_windup(player)
	await _verify_attack_flow_reaches_active_and_recovers(player)
	await _verify_combo_buffer_starts_second_attack(player)
	await _verify_turn_lock_and_movement_slowdown(player)

	_cleanup_inputs()
	_finish()


func _verify_input_map() -> void:
	_assert(InputMap.has_action("attack"), "InputMap should define attack action")
	_assert(InputMap.has_action("move_left"), "InputMap should define move_left action")
	_assert(InputMap.has_action("move_right"), "InputMap should define move_right action")


func _verify_attack_input_starts_windup(player: Node2D) -> void:
	_assert(player.has_method("get_player_attack_flow_state"), "player should expose attack flow state")
	_assert(player.has_method("_unhandled_input"), "player should receive attack input events")
	if not player.has_method("get_player_attack_flow_state"):
		return

	_send_attack_event(player)
	await physics_frame
	var state: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(String(state.get("phase", "")) == "windup", "attack input should start windup before active frames")
	_assert(bool(state.get("turn_locked", false)), "windup should lock facing direction")
	_assert(not bool(state.get("attack_hitbox_active", true)), "windup should keep attack hitbox inactive")
	_assert(float(state.get("movement_multiplier", 1.0)) < 1.0, "windup should reduce movement speed")


func _verify_attack_flow_reaches_active_and_recovers(player: Node2D) -> void:
	if not player.has_method("get_player_attack_flow_state"):
		return

	await _wait_physics_frames(8)
	var active_state: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(String(active_state.get("phase", "")) == "active", "windup should advance into active phase")
	_assert(bool(active_state.get("attack_hitbox_active", false)), "active phase should enable attack hitbox")
	_assert(bool(active_state.get("combo_window_open", false)), "active phase should open combo input window")

	await _wait_physics_frames(9)
	var recovery_state: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(String(recovery_state.get("phase", "")) == "recovery", "active phase should advance into recovery")
	_assert(not bool(recovery_state.get("attack_hitbox_active", true)), "recovery should disable attack hitbox")

	await _wait_physics_frames(18)
	var ready_state: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(String(ready_state.get("phase", "")) == "ready", "recovery should end back in ready phase")
	_assert(not bool(ready_state.get("turn_locked", true)), "ready phase should release turn lock")
	_assert(is_equal_approx(float(ready_state.get("movement_multiplier", 0.0)), 1.0), "ready phase should restore full movement speed")


func _verify_combo_buffer_starts_second_attack(player: Node2D) -> void:
	if not player.has_method("get_player_attack_flow_state"):
		return

	_send_attack_event(player)
	await _wait_physics_frames(8)
	var first_active: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(String(first_active.get("phase", "")) == "active", "first combo strike should reach active phase")
	_send_attack_event(player)
	await physics_frame
	var buffered_state: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(bool(buffered_state.get("combo_buffered", false)), "attack input during combo window should buffer next strike")

	await _wait_physics_frames(16)
	var second_state: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(int(second_state.get("combo_step", 0)) == 2, "buffered input should start combo step 2")
	_assert(["windup", "active"].has(String(second_state.get("phase", ""))), "combo step 2 should start immediately after step 1 recovery")

	await _wait_physics_frames(34)


func _verify_turn_lock_and_movement_slowdown(player: Node2D) -> void:
	if not player.has_method("get_player_attack_flow_state"):
		return

	player.global_position = Vector2(96, 396)
	player.set("velocity", Vector2.ZERO)
	player.call("set_facing_direction", 1.0)

	Input.action_press("move_right")
	await physics_frame
	Input.action_release("move_right")
	var ready_velocity_x: float = abs((player.get("velocity") as Vector2).x)
	_assert(ready_velocity_x > 0.0, "move_right input should accelerate player when ready")

	player.set("velocity", Vector2.ZERO)
	player.call("set_facing_direction", 1.0)
	_send_attack_event(player)
	await physics_frame
	Input.action_press("move_right")
	await physics_frame
	Input.action_release("move_right")
	var attacking_velocity_x: float = abs((player.get("velocity") as Vector2).x)
	_assert(attacking_velocity_x > 0.0, "move_right should still allow some movement during attack")
	_assert(attacking_velocity_x < ready_velocity_x * 0.65, "attack movement should be significantly slower than ready movement")

	Input.action_press("move_left")
	await physics_frame
	Input.action_release("move_left")
	var locked_state: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(float(locked_state.get("facing_direction", 0.0)) > 0.0, "opposite movement during attack should not turn the player")

	await _wait_physics_frames(30)
	Input.action_press("move_left")
	await physics_frame
	Input.action_release("move_left")
	var released_state: Dictionary = player.call("get_player_attack_flow_state") as Dictionary
	_assert(String(released_state.get("phase", "")) == "ready", "turn lock test should return to ready phase")
	_assert(float(released_state.get("facing_direction", 0.0)) < 0.0, "movement after recovery should allow turning left")


func _send_attack_event(player: Node2D) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = "attack"
	event.pressed = true
	player.call("_unhandled_input", event)


func _wait_physics_frames(count: int) -> void:
	for _index: int in range(count):
		await physics_frame


func _cleanup_inputs() -> void:
	if InputMap.has_action("attack"):
		Input.action_release("attack")
	if InputMap.has_action("move_left"):
		Input.action_release("move_left")
	if InputMap.has_action("move_right"):
		Input.action_release("move_right")


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	if _failures.is_empty():
		print("[P0PlayerInputComboSmoke] PASS")
		quit(0)
	else:
		print("[P0PlayerInputComboSmoke] FAILURES: %s" % str(_failures))
		quit(1)
