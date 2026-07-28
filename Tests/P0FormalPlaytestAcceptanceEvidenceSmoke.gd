extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const BOSS_ROOM_ID: String = "p0_boss_001_test"
const EXPECTED_ENEMY_COUNT: int = 5
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0FormalPlaytestAcceptanceEvidenceSmoke] start")
	_remove_acceptance_files()
	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load")
	if packed == null:
		_finish()
		return

	_manager = packed.instantiate()
	root.add_child(_manager)
	await process_frame
	await process_frame

	_assert(_manager.has_method("set_formal_playtest_mode_enabled"), "manager should expose formal toggle")
	_assert(_manager.has_method("start_formal_playtest_run"), "manager should expose formal start")
	_assert(_manager.has_method("get_formal_playtest_mode_state"), "manager should expose formal runtime state")
	_assert(_manager.has_method("get_formal_playtest_acceptance_state"), "manager should expose formal acceptance evidence state")
	_assert(_manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	_assert(_manager.has_method("get_playtest_acceptance_history_state"), "manager should expose acceptance history")
	_assert(_manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose acceptance viewer")
	if not _manager.has_method("set_formal_playtest_mode_enabled") \
			or not _manager.has_method("start_formal_playtest_run") \
			or not _manager.has_method("get_formal_playtest_mode_state") \
			or not _manager.has_method("get_formal_playtest_acceptance_state") \
			or not _manager.has_method("export_playtest_acceptance_package") \
			or not _manager.has_method("get_playtest_acceptance_history_state") \
			or not _manager.has_method("get_playtest_acceptance_viewer_state"):
		_finish()
		return

	_manager.call("set_formal_playtest_mode_enabled", true)
	_assert(bool(_manager.call("start_formal_playtest_run")), "formal run should start")
	await process_frame
	await _complete_formal_route()
	await process_frame
	await process_frame

	var complete_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	_assert(String(complete_state.get("status_text", "")) == "FORMAL COMPLETE", "formal run should complete before export")
	_assert(String(complete_state.get("current_room_id", "")) == START_ROOM_ID, "formal route should finish in start room")

	var formal_state: Dictionary = _manager.call("get_formal_playtest_acceptance_state") as Dictionary
	_verify_formal_state(formal_state, "direct formal acceptance state")

	_assert(bool(_manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed after formal completion")
	_verify_package()
	_verify_index()
	_verify_history()
	_verify_viewer()
	_finish()


func _verify_formal_state(formal_state: Dictionary, label: String) -> void:
	_assert(String(formal_state.get("status_text", "")) == "FORMAL COMPLETE", "%s should record complete status" % label)
	_assert(bool(formal_state.get("formal_complete", false)), "%s should mark formal complete" % label)
	_assert(bool(formal_state.get("enabled", false)), "%s should record formal mode enabled" % label)
	_assert(not bool(formal_state.get("run_active", true)), "%s should record inactive run after completion" % label)
	_assert(String(formal_state.get("current_room_id", "")) == START_ROOM_ID, "%s should record final room" % label)
	_assert(String(formal_state.get("walkthrough_status", "")) == "WALKTHROUGH READY", "%s should include ready walkthrough" % label)
	_assert(int(formal_state.get("walkthrough_complete_step_count", 0)) == 7, "%s should include complete walkthrough count" % label)
	_assert(int(formal_state.get("walkthrough_step_count", 0)) == 7, "%s should include total walkthrough count" % label)
	_assert(String(formal_state.get("summary_text", "")).contains("FORMAL COMPLETE"), "%s should expose readable summary" % label)
	_assert(String(formal_state.get("summary_text", "")).contains("walkthrough 7/7"), "%s should summarize walkthrough count" % label)


func _verify_package() -> void:
	_assert(FileAccess.file_exists(PACKAGE_EXPORT_PATH), "acceptance package JSON should be written")
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	_assert(not package.is_empty(), "acceptance package JSON should parse")
	var formal_state: Dictionary = package.get("formal_playtest", {}) as Dictionary
	_verify_formal_state(formal_state, "package formal_playtest")


func _verify_index() -> void:
	_assert(FileAccess.file_exists(INDEX_EXPORT_PATH), "acceptance index markdown should be written")
	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	file.close()
	_assert(text.contains("## Formal Playtest"), "index should include formal playtest section")
	_assert(text.contains("- Status: FORMAL COMPLETE"), "index should include formal completion status")
	_assert(text.contains("- Walkthrough: WALKTHROUGH READY 7/7"), "index should include formal walkthrough count")
	_assert(text.contains("- Final room: %s" % START_ROOM_ID), "index should include formal final room")


func _verify_history() -> void:
	_assert(FileAccess.file_exists(HISTORY_EXPORT_PATH), "acceptance history JSON should be written")
	var history_state: Dictionary = _manager.call("get_playtest_acceptance_history_state") as Dictionary
	var latest_record: Dictionary = history_state.get("latest_record", {}) as Dictionary
	var formal_state: Dictionary = latest_record.get("formal_playtest", {}) as Dictionary
	_verify_formal_state(formal_state, "history formal_playtest")


func _verify_viewer() -> void:
	var viewer_state: Dictionary = _manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var formal_state: Dictionary = viewer_state.get("formal_playtest", {}) as Dictionary
	_verify_formal_state(formal_state, "viewer formal_playtest")
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Formal: FORMAL COMPLETE | walkthrough 7/7"), "viewer summary should include formal completion line")


func _complete_formal_route() -> void:
	var room: Node = _manager.call("get_current_room") as Node
	_assert(room != null, "formal acceptance should start in P0 room")
	if room == null:
		return
	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "P0 room should contain player")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	if stats != null:
		stats.set("attack_power", 999)

	for defeated_index: int in range(EXPECTED_ENEMY_COUNT):
		var enemy: Node2D = _first_alive_enemy()
		_assert(enemy != null, "formal route should find alive enemy %d" % defeated_index)
		if enemy == null:
			return
		await _defeat_enemy_and_pickup_drop(room, player, enemy)

	var boss_gate: Area2D = room.get_node_or_null("BossGate") as Area2D
	_assert(boss_gate != null, "P0 room should contain Boss Gate")
	if boss_gate == null:
		return
	player.global_position = boss_gate.global_position
	await process_frame
	_assert(bool(room.call("handle_boss_gate_interact")), "formal route should enter Boss room")
	await process_frame
	await process_frame

	var boss_room: Node = _manager.call("get_current_room") as Node
	_assert(boss_room != null, "formal route should have Boss room")
	if boss_room == null:
		return
	var boss_player: Node2D = boss_room.get_node_or_null("Player") as Node2D
	var boss: Node2D = boss_room.get_node_or_null("BossRoot/Boss001") as Node2D
	_assert(boss_player != null, "Boss room should contain player")
	_assert(boss != null, "Boss room should contain Boss_001")
	if boss_player == null or boss == null:
		return
	var boss_stats: Resource = boss_player.get("stats") as Resource
	if boss_stats != null:
		boss_stats.set("attack_power", 999)
	if boss_player.has_method("set_facing_direction"):
		boss_player.call("set_facing_direction", 1.0)
	boss_player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	boss_player.call("play_action", "attack")
	_set_owner_frame(boss_player, _first_active_attack_frame(boss_player))
	_assert(bool(boss_player.call("try_attack_target", boss)), "formal route should defeat Boss_001")
	await process_frame
	await process_frame

	boss_room.call("collect_all_pending_drops", boss_player)
	await process_frame
	var return_gate: Area2D = boss_room.get_node_or_null("ExitGate") as Area2D
	_assert(return_gate != null, "Boss room should contain return gate")
	if return_gate == null:
		return
	boss_player.global_position = return_gate.global_position
	await process_frame
	_assert(bool(boss_room.call("handle_exit_gate_interact")), "formal route should activate return gate")
	await process_frame
	await process_frame
	var transition_state: Dictionary = _manager.call("get_transition_state") as Dictionary
	_assert(String(transition_state.get("current_room_id", "")) == START_ROOM_ID, "formal route should return to P0 room")


func _defeat_enemy_and_pickup_drop(room: Node, player: Node2D, enemy: Node2D) -> void:
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "formal route active attack should defeat %s" % enemy.name)
	await process_frame

	var drop_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	var drop_position: Vector2 = drop_state.get("first_drop_position", enemy.global_position) as Vector2
	player.global_position = drop_position
	for frame_index: int in range(24):
		await process_frame


func _first_alive_enemy() -> Node2D:
	for node: Node in get_nodes_in_group("p0_enemy"):
		if not is_instance_valid(node):
			continue
		if bool(node.get("is_dead")):
			continue
		var enemy: Node2D = node as Node2D
		if enemy != null:
			return enemy
	return null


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


func _read_json_dictionary(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	_assert(file != null, "%s should be readable" % path)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	_assert(parsed is Dictionary, "%s should parse as dictionary" % path)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}


func _remove_acceptance_files() -> void:
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)


func _remove_file(path: String) -> void:
	if path.is_empty() or not FileAccess.file_exists(path):
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _assert(condition: bool, message: String) -> void:
	if condition:
		print("[PASS] ", message)
	else:
		_failures.append(message)
		push_error("[FAIL] %s" % message)


func _finish() -> void:
	paused = false
	Engine.time_scale = 1.0
	if _manager != null and is_instance_valid(_manager):
		_manager.free()
	_remove_acceptance_files()
	if _failures.is_empty():
		print("[P0FormalPlaytestAcceptanceEvidenceSmoke] PASS")
		quit(0)
	else:
		print("[P0FormalPlaytestAcceptanceEvidenceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
