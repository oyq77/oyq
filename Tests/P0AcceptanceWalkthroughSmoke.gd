extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const BOSS_ROOM_ID: String = "p0_boss_001_test"
const EXPECTED_ENEMY_COUNT: int = 5
const EXPECTED_WALKTHROUGH_STEP_COUNT: int = 7
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceWalkthroughSmoke] start")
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

	_assert(_manager.has_method("get_p0_acceptance_walkthrough_state"), "manager should expose acceptance walkthrough state")
	_assert(_manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	_assert(_manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose acceptance viewer state")
	if not _manager.has_method("get_p0_acceptance_walkthrough_state") \
			or not _manager.has_method("export_playtest_acceptance_package") \
			or not _manager.has_method("get_playtest_acceptance_viewer_state"):
		_finish()
		return

	await _run_full_p0_walkthrough()

	var walkthrough_state: Dictionary = _manager.call("get_p0_acceptance_walkthrough_state") as Dictionary
	_assert(String(walkthrough_state.get("status_text", "")) == "WALKTHROUGH READY", "walkthrough should be ready after full P0 route")
	_assert(int(walkthrough_state.get("step_count", 0)) == EXPECTED_WALKTHROUGH_STEP_COUNT, "walkthrough should expose seven review steps")
	_assert(int(walkthrough_state.get("complete_step_count", 0)) == EXPECTED_WALKTHROUGH_STEP_COUNT, "walkthrough should complete all review steps")
	_assert(_step_complete(walkthrough_state, "spawn_start_room"), "walkthrough should include start spawn")
	_assert(_step_complete(walkthrough_state, "clear_start_room"), "walkthrough should include start room clear")
	_assert(_step_complete(walkthrough_state, "route_guidance_visible"), "walkthrough should include route guidance")
	_assert(_step_complete(walkthrough_state, "enter_boss_room"), "walkthrough should include Boss entry")
	_assert(_step_complete(walkthrough_state, "defeat_boss_001"), "walkthrough should include Boss defeat")
	_assert(_step_complete(walkthrough_state, "victory_guidance_visible"), "walkthrough should include Boss victory guidance")
	_assert(_step_complete(walkthrough_state, "return_start_room"), "walkthrough should include return to start room")
	_assert(String(walkthrough_state.get("summary_text", "")).contains("WALKTHROUGH 7/7 READY"), "walkthrough summary should show full readiness")

	_assert(bool(_manager.call("export_playtest_acceptance_package")), "acceptance package export should include walkthrough")
	await _verify_walkthrough_persistence()
	_finish()


func _run_full_p0_walkthrough() -> void:
	var room: Node = _manager.call("get_current_room") as Node
	_assert(room != null, "walkthrough should start in P0 enemy room")
	if room == null:
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "start room should contain player for walkthrough")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats for walkthrough")
	if stats != null:
		stats.set("attack_power", 999)

	for defeated_index: int in range(EXPECTED_ENEMY_COUNT):
		var enemy: Node2D = _first_alive_enemy()
		_assert(enemy != null, "walkthrough should find alive P0 enemy %d" % defeated_index)
		if enemy == null:
			return
		await _defeat_enemy_and_pickup_drop(room, player, enemy)

	var boss_gate: Area2D = room.get_node_or_null("BossGate") as Area2D
	_assert(boss_gate != null, "start room should contain Boss Gate for walkthrough")
	if boss_gate == null:
		return
	player.global_position = boss_gate.global_position
	await process_frame
	_assert(bool(room.call("handle_boss_gate_interact")), "walkthrough should activate Boss Gate")
	await process_frame
	await process_frame

	var boss_room: Node = _manager.call("get_current_room") as Node
	_assert(boss_room != null, "walkthrough should enter Boss room")
	if boss_room == null:
		return
	var boss_player: Node2D = boss_room.get_node_or_null("Player") as Node2D
	var boss: Node2D = boss_room.get_node_or_null("BossRoot/Boss001") as Node2D
	_assert(boss_player != null, "Boss room should contain player for walkthrough")
	_assert(boss != null, "Boss room should contain Boss_001 for walkthrough")
	if boss_player == null or boss == null:
		return
	if boss_player.has_method("set_facing_direction"):
		boss_player.call("set_facing_direction", 1.0)
	boss_player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	boss_player.call("play_action", "attack")
	_set_owner_frame(boss_player, _first_active_attack_frame(boss_player))
	_assert(bool(boss_player.call("try_attack_target", boss)), "walkthrough should defeat Boss_001")
	await process_frame
	await process_frame

	boss_room.call("collect_all_pending_drops", boss_player)
	await process_frame
	var return_gate: Area2D = boss_room.get_node_or_null("ExitGate") as Area2D
	_assert(return_gate != null, "Boss room should contain return gate for walkthrough")
	if return_gate == null:
		return
	boss_player.global_position = return_gate.global_position
	await process_frame
	_assert(bool(boss_room.call("handle_exit_gate_interact")), "walkthrough should activate return gate")
	await process_frame
	await process_frame

	var returned_state: Dictionary = _manager.call("get_transition_state") as Dictionary
	_assert(String(returned_state.get("current_room_id", "")) == START_ROOM_ID, "walkthrough should return to start room")


func _verify_walkthrough_persistence() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var package_walkthrough: Dictionary = package.get("acceptance_walkthrough", {}) as Dictionary
	_assert(not package_walkthrough.is_empty(), "package should persist acceptance walkthrough")
	_assert(String(package_walkthrough.get("status_text", "")) == "WALKTHROUGH READY", "package should persist walkthrough readiness")
	_assert(int(package_walkthrough.get("complete_step_count", 0)) == EXPECTED_WALKTHROUGH_STEP_COUNT, "package should persist completed walkthrough count")

	var index_file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(index_file != null, "acceptance index markdown should be readable")
	if index_file != null:
		var index_text: String = index_file.get_as_text()
		_assert(index_text.contains("## Walkthrough"), "index should include walkthrough section")
		_assert(index_text.contains("WALKTHROUGH READY"), "index should persist walkthrough status")
		_assert(index_text.contains("defeat_boss_001"), "index should list Boss defeat step")
		_assert(index_text.contains("victory_guidance_visible"), "index should list victory guidance step")

	var history: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = history.get("latest_record", {}) as Dictionary
	var history_walkthrough: Dictionary = latest.get("acceptance_walkthrough", {}) as Dictionary
	_assert(not history_walkthrough.is_empty(), "history should persist acceptance walkthrough")
	_assert(String(history_walkthrough.get("status_text", "")) == "WALKTHROUGH READY", "history should persist walkthrough status")

	_manager.call("set_playtest_acceptance_viewer_open", true)
	await process_frame
	var viewer_state: Dictionary = _manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var viewer_walkthrough: Dictionary = viewer_state.get("walkthrough", {}) as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(String(viewer_walkthrough.get("status_text", "")) == "WALKTHROUGH READY", "viewer state should expose walkthrough status")
	_assert(summary_text.contains("Walkthrough: WALKTHROUGH READY | 7/7"), "viewer should summarize walkthrough readiness")


func _step_complete(walkthrough_state: Dictionary, step_id: String) -> bool:
	var steps: Array = walkthrough_state.get("steps", []) as Array
	for step_value: Variant in steps:
		if not step_value is Dictionary:
			continue
		var step: Dictionary = step_value as Dictionary
		if String(step.get("id", "")) == step_id:
			return bool(step.get("complete", false))
	return false


func _defeat_enemy_and_pickup_drop(room: Node, player: Node2D, enemy: Node2D) -> void:
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "walkthrough active attack should defeat %s" % enemy.name)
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
		print("[P0AcceptanceWalkthroughSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceWalkthroughSmoke] FAILURES: %s" % str(_failures))
		quit(1)
