extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0AcceptanceGateSmoke] start")
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)

	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load")
	if packed == null:
		_finish()
		return

	var manager: Node = packed.instantiate()
	_manager = manager
	root.add_child(manager)
	await process_frame
	await process_frame

	_assert(manager.has_method("get_p0_acceptance_gate_state"), "manager should expose P0 acceptance gate state")
	_assert(manager.has_method("export_playtest_acceptance_package"), "manager should export acceptance package")
	_assert(manager.has_method("get_playtest_acceptance_viewer_state"), "manager should expose acceptance viewer state")
	if not manager.has_method("get_p0_acceptance_gate_state") \
			or not manager.has_method("export_playtest_acceptance_package") \
			or not manager.has_method("get_playtest_acceptance_viewer_state"):
		_finish()
		return

	_verify_initial_gate(manager)
	await _complete_p0_route(manager)
	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed after route completion")
	_verify_pass_gate(manager)
	_verify_package_gate()
	_verify_index_gate()
	_verify_history_gate()
	_verify_viewer_gate(manager)
	_finish()


func _verify_initial_gate(manager: Node) -> void:
	var gate: Dictionary = manager.call("get_p0_acceptance_gate_state") as Dictionary
	_assert(String(gate.get("status_text", "")) == "P0 ACCEPTANCE BLOCKED", "initial gate should be blocked")
	_assert(not bool(gate.get("is_ready_for_review", true)), "initial gate should not be ready for review")
	_assert(int(gate.get("total_criteria_count", 0)) == 4, "initial gate should expose four criteria")
	_assert(int(gate.get("complete_criteria_count", -1)) < 4, "initial gate should not complete every criterion")


func _verify_pass_gate(manager: Node) -> void:
	var gate: Dictionary = manager.call("get_p0_acceptance_gate_state") as Dictionary
	_assert(String(gate.get("status_text", "")) == "P0 ACCEPTANCE PASS", "completed gate should pass")
	_assert(bool(gate.get("is_ready_for_review", false)), "completed gate should be ready for review")
	_assert(int(gate.get("complete_criteria_count", -1)) == 4, "completed gate should complete every criterion")
	_assert(_criterion_complete(gate, "route_complete"), "gate should mark route criterion complete")
	_assert(_criterion_complete(gate, "combat_clear"), "gate should mark combat criterion complete")
	_assert(_criterion_complete(gate, "evidence_valid"), "gate should mark evidence criterion complete")
	_assert(_criterion_complete(gate, "layouts_valid"), "gate should mark layout criterion complete")
	_assert(String(gate.get("summary_text", "")).contains("P0 ACCEPTANCE PASS"), "gate summary should show pass")


func _verify_package_gate() -> void:
	var package: Dictionary = _read_json_dictionary(PACKAGE_EXPORT_PATH)
	var gate: Dictionary = package.get("acceptance_gate", {}) as Dictionary
	_assert(not gate.is_empty(), "package should persist acceptance gate")
	_assert(String(gate.get("status_text", "")) == "P0 ACCEPTANCE PASS", "package gate should persist pass status")
	_assert(bool(gate.get("is_ready_for_review", false)), "package gate should persist ready flag")
	_assert(int(gate.get("complete_criteria_count", -1)) == 4, "package gate should persist complete criteria count")


func _verify_index_gate() -> void:
	var file: FileAccess = FileAccess.open(INDEX_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance index markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	_assert(text.contains("## Acceptance Gate"), "index should include acceptance gate section")
	_assert(text.contains("- Status: P0 ACCEPTANCE PASS"), "index should persist gate pass status")
	_assert(text.contains("- Ready for review: yes"), "index should persist ready flag")
	_assert(text.contains("- Criteria: 4/4"), "index should persist criteria progress")


func _verify_history_gate() -> void:
	var payload: Dictionary = _read_json_dictionary(HISTORY_EXPORT_PATH)
	var latest: Dictionary = payload.get("latest_record", {}) as Dictionary
	var gate: Dictionary = latest.get("acceptance_gate", {}) as Dictionary
	_assert(not gate.is_empty(), "history latest record should persist acceptance gate")
	_assert(String(gate.get("status_text", "")) == "P0 ACCEPTANCE PASS", "history gate should persist pass status")
	_assert(int(gate.get("complete_criteria_count", -1)) == 4, "history gate should persist criteria progress")


func _verify_viewer_gate(manager: Node) -> void:
	var viewer_state: Dictionary = manager.call("get_playtest_acceptance_viewer_state") as Dictionary
	var summary_text: String = String(viewer_state.get("summary_text", ""))
	_assert(summary_text.contains("Gate: P0 ACCEPTANCE PASS | 4/4"), "viewer should summarize acceptance gate pass")


func _complete_p0_route(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "gate test should have current room")
	if room == null:
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "gate test should have player")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "gate test should expose player stats")
	if stats != null:
		stats.set("attack_power", 999)

	for enemy: Node in _alive_enemies():
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		player.global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		_assert(bool(player.call("try_attack_target", enemy)), "gate test should defeat enemy: %s" % enemy.name)
		await process_frame

	if room.has_method("collect_all_pending_drops"):
		room.call("collect_all_pending_drops", player)
	await process_frame


func _criterion_complete(gate: Dictionary, criterion_id: String) -> bool:
	var criteria: Array = gate.get("criteria", []) as Array
	for value: Variant in criteria:
		if not value is Dictionary:
			continue
		var criterion: Dictionary = value as Dictionary
		if String(criterion.get("id", "")) == criterion_id:
			return bool(criterion.get("complete", false))
	return false


func _alive_enemies() -> Array[Node]:
	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		if not is_instance_valid(node):
			continue
		if bool(node.get("is_dead")):
			continue
		enemies.append(node)
	return enemies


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
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0AcceptanceGateSmoke] PASS")
		quit(0)
	else:
		print("[P0AcceptanceGateSmoke] FAILURES: %s" % str(_failures))
		quit(1)
