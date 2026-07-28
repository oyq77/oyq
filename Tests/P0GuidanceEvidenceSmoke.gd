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
	print("[P0GuidanceEvidenceSmoke] start")
	_remove_acceptance_artifacts()

	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load")
	if packed == null:
		_finish()
		return

	_manager = packed.instantiate()
	root.add_child(_manager)
	await process_frame
	await process_frame

	_assert(_manager.has_method("get_playtest_guidance_evidence_state"), "manager should expose guidance evidence state")
	_assert(_manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	_assert(_manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose acceptance viewer state")
	if not _manager.has_method("get_playtest_guidance_evidence_state") \
			or not _manager.has_method("export_playtest_acceptance_package") \
			or not _manager.has_method("get_playtest_acceptance_viewer_state"):
		_finish()
		return

	await _clear_start_room_and_enter_boss()
	await _defeat_boss_for_guidance()

	var guidance_state: Dictionary = _manager.call("get_playtest_guidance_evidence_state") as Dictionary
	_assert(String(guidance_state.get("status_text", "")) == "GUIDANCE READY", "guidance evidence should be ready after route and boss guidance")
	_assert(int(guidance_state.get("room_count", 0)) >= 2, "guidance evidence should capture at least two rooms")
	_assert(int(guidance_state.get("active_guidance_count", 0)) >= 2, "guidance evidence should capture active route and victory guidance")
	_assert(_has_room_guidance(guidance_state, START_ROOM_ID, "route_guidance", "GUIDANCE ACTIVE"), "guidance evidence should include active start room route guidance")
	_assert(_has_room_guidance(guidance_state, BOSS_ROOM_ID, "victory_guidance", "VICTORY COLLECT DROP"), "guidance evidence should include boss victory guidance")

	_assert(bool(_manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed with guidance evidence")
	await _verify_guidance_package_persistence()
	_finish()


func _clear_start_room_and_enter_boss() -> void:
	var room: Node = _manager.call("get_current_room") as Node
	_assert(room != null, "manager should start in P0 enemy room")
	if room == null:
		return
	_assert(room.has_method("get_route_guidance_state"), "start room should expose route guidance")
	_assert(room.has_method("handle_boss_gate_interact"), "start room should expose boss gate interaction")
	if not room.has_method("get_route_guidance_state") or not room.has_method("handle_boss_gate_interact"):
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "start room should contain player")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before clearing start room")
	if stats != null:
		stats.set("attack_power", 999)

	for defeated_index: int in range(EXPECTED_ENEMY_COUNT):
		var enemy: Node2D = _first_alive_enemy()
		_assert(enemy != null, "guidance route should find alive P0 enemy %d" % defeated_index)
		if enemy == null:
			return
		await _defeat_enemy(room, player, enemy)

	var route_guidance: Dictionary = room.call("get_route_guidance_state") as Dictionary
	_assert(String(route_guidance.get("status_text", "")) == "GUIDANCE ACTIVE", "start room route guidance should activate after clear")
	_assert(int(route_guidance.get("target_count", 0)) == 2, "start room route guidance should expose two targets")

	var boss_gate: Area2D = room.get_node_or_null("BossGate") as Area2D
	_assert(boss_gate != null, "start room should contain boss gate")
	if boss_gate == null:
		return
	player.global_position = boss_gate.global_position
	await process_frame
	_assert(bool(room.call("handle_boss_gate_interact")), "boss gate should transition toward Boss room")
	await process_frame
	await process_frame

	var transition_state: Dictionary = _manager.call("get_transition_state") as Dictionary
	_assert(String(transition_state.get("current_room_id", "")) == BOSS_ROOM_ID, "manager should enter Boss room")


func _defeat_boss_for_guidance() -> void:
	var boss_room: Node = _manager.call("get_current_room") as Node
	_assert(boss_room != null, "manager should expose Boss room after transition")
	if boss_room == null:
		return
	_assert(boss_room.has_method("get_victory_guidance_state"), "Boss room should expose victory guidance")
	if not boss_room.has_method("get_victory_guidance_state"):
		return

	var player: Node2D = boss_room.get_node_or_null("Player") as Node2D
	var boss: Node2D = boss_room.get_node_or_null("BossRoot/Boss001") as Node2D
	_assert(player != null, "Boss room should contain player")
	_assert(boss != null, "Boss room should contain Boss_001")
	if player == null or boss == null:
		return
	var stats: Resource = player.get("stats") as Resource
	if stats != null:
		stats.set("attack_power", 999)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", boss)), "active attack should defeat Boss_001 for guidance evidence")
	await process_frame
	await process_frame

	var victory_guidance: Dictionary = boss_room.call("get_victory_guidance_state") as Dictionary
	_assert(String(victory_guidance.get("status_text", "")) == "VICTORY COLLECT DROP", "Boss victory guidance should prioritize pending drop")
	_assert(int(victory_guidance.get("target_count", 0)) == 2, "Boss victory guidance should expose drop and return targets")


func _verify_guidance_package_persistence() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_guidance: Dictionary = package.get("guidance_evidence", {}) as Dictionary
	_assert(not package_guidance.is_empty(), "package should persist guidance evidence")
	_assert(_has_room_guidance(package_guidance, START_ROOM_ID, "route_guidance", "GUIDANCE ACTIVE"), "package should persist route guidance record")
	_assert(_has_room_guidance(package_guidance, BOSS_ROOM_ID, "victory_guidance", "VICTORY COLLECT DROP"), "package should persist victory guidance record")

	var index_file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(index_file != null, "acceptance index markdown should be readable")
	if index_file != null:
		var index_text: String = index_file.get_as_text()
		_assert(index_text.contains("## Guidance Evidence"), "index should include guidance evidence section")
		_assert(index_text.contains(START_ROOM_ID), "index should mention start room guidance")
		_assert(index_text.contains(BOSS_ROOM_ID), "index should mention Boss room guidance")
		_assert(index_text.contains("GUIDANCE ACTIVE"), "index should persist route guidance status")
		_assert(index_text.contains("VICTORY COLLECT DROP"), "index should persist victory guidance status")

	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var history_guidance: Dictionary = latest.get("guidance_evidence", {}) as Dictionary
	_assert(not history_guidance.is_empty(), "history should persist guidance evidence")
	_assert(_has_room_guidance(history_guidance, START_ROOM_ID, "route_guidance", "GUIDANCE ACTIVE"), "history should persist route guidance")
	_assert(_has_room_guidance(history_guidance, BOSS_ROOM_ID, "victory_guidance", "VICTORY COLLECT DROP"), "history should persist victory guidance")

	_manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var viewer_state: Dictionary = _manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Guidance: GUIDANCE READY"), "viewer should summarize guidance evidence")
	_assert(summary_text.contains("route 1"), "viewer should summarize one route guidance room")
	_assert(summary_text.contains("victory 1"), "viewer should summarize one victory guidance room")


func _has_room_guidance(state: Dictionary, room_id: String, guidance_key: String, expected_status: String) -> bool:
	var records_by_room: Dictionary = state.get("records_by_room", {}) as Dictionary
	if not records_by_room.has(room_id):
		return false
	var room_record: Dictionary = records_by_room.get(room_id, {}) as Dictionary
	var guidance: Dictionary = room_record.get(guidance_key, {}) as Dictionary
	return String(guidance.get("status_text", "")) == expected_status and bool(guidance.get("active", false))


func _defeat_enemy(room: Node, player: Node2D, enemy: Node2D) -> void:
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "guidance evidence active attack should defeat %s" % enemy.name)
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
	_assert(parsed is Dictionary, "%s should parse as dictionary" % path)
	if not parsed is Dictionary:
		return {}
	return parsed as Dictionary


func _remove_acceptance_artifacts() -> void:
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
	_remove_acceptance_artifacts()
	if _failures.is_empty():
		print("[P0GuidanceEvidenceSmoke] PASS")
		quit(0)
	else:
		print("[P0GuidanceEvidenceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
