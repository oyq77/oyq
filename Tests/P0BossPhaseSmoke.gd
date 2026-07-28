extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0Boss001TestRoom.tscn"
const PHASE_2_DAMAGE := 88

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0BossPhaseSmoke] start")
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "Boss room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await physics_frame

	_assert(room.has_method("get_boss_encounter_state"), "Boss room should expose encounter state")
	_assert(room.has_method("collect_all_pending_drops"), "Boss room should expose drop collection")
	if not room.has_method("get_boss_encounter_state"):
		_finish()
		return

	var player: Node = room.get_node_or_null("Player")
	var boss: Node = room.get_node_or_null("BossRoot/Boss001")
	var boss_phase_label: Label = room.get_node_or_null("HUDLayer/HUD/BossPhaseLabel") as Label
	var boss_warning_label: Label = room.get_node_or_null("HUDLayer/HUD/BossWarningLabel") as Label
	_assert(player != null, "Boss room should contain Player")
	_assert(boss != null, "Boss room should contain Boss001")
	_assert(boss_phase_label != null, "Boss room HUD should include phase label")
	_assert(boss_warning_label != null, "Boss room HUD should include warning label")
	if player == null or boss == null or boss_phase_label == null or boss_warning_label == null:
		_finish()
		return

	var initial_state: Dictionary = room.call("get_boss_encounter_state") as Dictionary
	_assert(int(initial_state.get("boss_phase", -1)) == 1, "Boss should start in phase 1")
	_assert(String(initial_state.get("phase_name", "")) == "PHASE 1", "Boss phase name should start at phase 1")
	_assert(boss_phase_label.text.contains("PHASE 1"), "Boss HUD should show phase 1 initially")

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "Player should expose stats for boss phase test")
	if stats == null:
		_finish()
		return
	stats.set("attack_power", PHASE_2_DAMAGE)
	if player is Node2D and boss is Node2D:
		(player as Node2D).global_position = (boss as Node2D).global_position + Vector2(-96.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	var hit_ok: bool = bool(player.call("try_attack_target", boss))
	_assert(hit_ok, "Player attack should damage Boss_001 without killing it")
	await process_frame
	await process_frame

	var phase_state: Dictionary = room.call("get_boss_encounter_state") as Dictionary
	_assert(int(phase_state.get("boss_phase", -1)) == 2, "Boss should enter phase 2 at half HP")
	_assert(String(phase_state.get("phase_name", "")) == "PHASE 2", "Boss phase name should update to phase 2")
	_assert(int(phase_state.get("current_hp", 0)) > 0, "Boss should still be alive after phase transition")
	_assert(int(phase_state.get("current_hp", 0)) < int(phase_state.get("max_hp", 0)) / 2, "Boss HP should be below half after the trigger hit")
	_assert(boss_phase_label.text.contains("PHASE 2"), "Boss HUD should show phase 2 after threshold")
	_assert(int(phase_state.get("phase_warning_count", 0)) >= 1, "Boss should record at least one phase warning")
	_assert(float(phase_state.get("attack_windup", 0.0)) < 0.62, "Phase 2 should shorten boss windup")

	if boss.has_method("force_ai_action"):
		boss.call("force_ai_action", player)
	await process_frame
	var warning_state: Dictionary = room.call("get_boss_encounter_state") as Dictionary
	_assert(String(warning_state.get("boss_action_state", "")) == "WINDUP", "Boss should enter windup after forced action")
	_assert(boss_warning_label.text.contains("WARNING"), "Boss HUD should show warning during windup")
	_assert(boss_phase_label.text.contains("PHASE 2"), "Boss HUD should keep phase 2 visible during windup")

	room.call("reset_boss_encounter")
	await process_frame
	var reset_state: Dictionary = room.call("get_boss_encounter_state") as Dictionary
	_assert(int(reset_state.get("boss_phase", -1)) == 1, "Reset should restore phase 1")
	_assert(String(reset_state.get("phase_name", "")) == "PHASE 1", "Reset should restore phase name")
	_assert(int(reset_state.get("current_hp", 0)) == int(reset_state.get("max_hp", 0)), "Reset should restore boss HP")
	_finish()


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
		print("[P0BossPhaseSmoke] PASS")
		quit(0)
	else:
		print("[P0BossPhaseSmoke] FAILURES: %s" % str(_failures))
		quit(1)
