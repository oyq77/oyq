extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const RECAP_JSON_PATH: String = "user://p0_playtest_combat_recap.json"
const RECAP_MARKDOWN_PATH: String = "user://p0_playtest_combat_recap.md"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const BOSS_ROOM_ID: String = "p0_boss_001_test"
const EXPECTED_ENEMY_COUNT: int = 5
const EXPECTED_SEGMENT_TITLES: Array[String] = ["普通房间段", "Boss 房段", "返回段"]

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0BossCombatRecapSmoke] start")
	_remove_file(RECAP_JSON_PATH)
	_remove_file(RECAP_MARKDOWN_PATH)
	_remove_file(PACKAGE_EXPORT_PATH)

	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "playable manager scene should load")
	if packed == null:
		_finish()
		return

	_manager = packed.instantiate()
	root.add_child(_manager)
	await process_frame
	await process_frame

	_assert(_manager.has_method("get_playtest_combat_recap_state"), "manager should expose combat recap state")
	_assert(_manager.has_method("export_playtest_combat_recap_report"), "manager should export combat recap report")
	if not _manager.has_method("get_playtest_combat_recap_state") or not _manager.has_method("export_playtest_combat_recap_report"):
		_finish()
		return

	var save_path: String = String(_manager.call("get_room_progress_save_path"))
	_remove_file(save_path)
	await _run_boss_route()
	_assert(bool(_manager.call("export_playtest_combat_recap_report")), "combat recap export should succeed after Boss route")
	_verify_recap_files()
	_assert(bool(_manager.call("export_playtest_acceptance_package")), "acceptance package export should succeed after segment recap")
	_verify_package_file()
	_verify_segment_viewer()
	_finish()


func _run_boss_route() -> void:
	var room: Node = _manager.call("get_current_room") as Node
	_assert(room != null, "Boss recap route should start in P0 enemy room")
	if room == null:
		return
	_assert(room.has_method("get_boss_gate_state"), "P0 room should expose Boss Gate state")
	_assert(room.has_method("handle_boss_gate_interact"), "P0 room should expose Boss Gate interaction")
	if not room.has_method("get_boss_gate_state") or not room.has_method("handle_boss_gate_interact"):
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "P0 room should contain player before Boss recap route")
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before Boss recap route")
	if stats == null:
		return
	stats.set("attack_power", 999)

	for defeated_index: int in range(EXPECTED_ENEMY_COUNT):
		var enemy: Node2D = _first_alive_enemy()
		_assert(enemy != null, "Boss recap route should find enemy %d" % defeated_index)
		if enemy == null:
			return
		await _defeat_enemy_and_pickup_drop(room, player, enemy)

	var boss_gate_state: Dictionary = room.call("get_boss_gate_state") as Dictionary
	_assert(bool(boss_gate_state.get("unlocked", false)), "Boss recap route should unlock Boss Gate")
	var boss_gate: Area2D = room.get_node_or_null("BossGate") as Area2D
	_assert(boss_gate != null, "P0 room should contain Boss Gate for Boss recap route")
	if boss_gate == null:
		return
	player.global_position = boss_gate.global_position
	await process_frame
	_assert(bool(room.call("handle_boss_gate_interact")), "Boss recap route should enter Boss room")
	await process_frame
	await process_frame

	var boss_room: Node = _manager.call("get_current_room") as Node
	_assert(boss_room != null and boss_room.has_method("get_boss_encounter_state"), "Boss room should expose encounter state")
	_assert(boss_room != null and boss_room.has_method("get_exit_gate_state"), "Boss room should expose return gate state")
	_assert(boss_room != null and boss_room.has_method("handle_exit_gate_interact"), "Boss room should expose return gate interaction")
	if boss_room == null or not boss_room.has_method("get_boss_encounter_state") or not boss_room.has_method("get_exit_gate_state") or not boss_room.has_method("handle_exit_gate_interact"):
		return
	var boss_player: Node2D = boss_room.get_node_or_null("Player") as Node2D
	var boss: Node2D = boss_room.get_node_or_null("BossRoot/Boss001") as Node2D
	_assert(boss_player != null, "Boss room should contain player before recap export")
	_assert(boss != null, "Boss room should contain Boss_001 before recap export")
	if boss_player == null or boss == null:
		return
	if boss_player.has_method("set_facing_direction"):
		boss_player.call("set_facing_direction", 1.0)
	boss_player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	boss_player.call("play_action", "attack")
	_set_owner_frame(boss_player, _first_active_attack_frame(boss_player))
	_assert(bool(boss_player.call("try_attack_target", boss)), "Boss recap route should defeat Boss_001")
	await process_frame
	await process_frame

	var boss_state: Dictionary = boss_room.call("get_boss_encounter_state") as Dictionary
	_assert(bool(boss_state.get("boss_defeated", false)), "Boss recap route should mark Boss_001 defeated")
	boss_room.call("collect_all_pending_drops", boss_player)
	await process_frame
	var return_state: Dictionary = boss_room.call("get_exit_gate_state") as Dictionary
	_assert(bool(return_state.get("unlocked", false)), "Boss recap route should unlock return gate")
	var return_gate: Area2D = boss_room.get_node_or_null("ExitGate") as Area2D
	_assert(return_gate != null, "Boss room should contain return gate for recap route")
	if return_gate == null:
		return
	boss_player.global_position = return_gate.global_position
	await process_frame
	_assert(bool(boss_room.call("handle_exit_gate_interact")), "Boss recap route should return to P0 room")
	await process_frame
	await process_frame


func _verify_recap_files() -> void:
	_assert(FileAccess.file_exists(RECAP_JSON_PATH), "combat recap JSON should exist after Boss route")
	_assert(FileAccess.file_exists(RECAP_MARKDOWN_PATH), "combat recap markdown should exist after Boss route")

	var state: Dictionary = _manager.call("get_playtest_combat_recap_state") as Dictionary
	_assert(String(state.get("combat_outcome", "")) == "clear", "combat recap should report clear outcome after Boss route")
	_assert(int(state.get("timeline_event_count", -1)) >= 18, "combat recap should include timeline events from both rooms")
	_assert(int((state.get("timeline_segments", []) as Array).size()) == 3, "combat recap should include three timeline segments")
	var timeline_events: Array = state.get("timeline_events", []) as Array
	_assert(_event_count(timeline_events, "boss_defeated") == 1, "combat recap should include Boss defeat event")
	_assert(_event_count(timeline_events, "return_gate_unlocked") == 1, "combat recap should include Boss return gate unlock event")
	_assert(_event_count(timeline_events, "return_gate_activated") == 1, "combat recap should include Boss return gate activation event")
	_assert(_event_count(timeline_events, "boss_gate_unlocked") == 1, "combat recap should include Boss Gate unlock event")
	_assert(_segment_titles(state) == EXPECTED_SEGMENT_TITLES, "combat recap should expose ordered timeline segment titles")
	_assert(String(state.get("summary_text", "")).contains("RECAP"), "combat recap summary should still render")

	var file: FileAccess = FileAccess.open(RECAP_JSON_PATH, FileAccess.READ)
	_assert(file != null, "combat recap JSON should be readable")
	if file != null:
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		_assert(parsed is Dictionary, "combat recap JSON should parse as dictionary")
		if parsed is Dictionary:
			var payload: Dictionary = parsed as Dictionary
			var payload_events: Array = payload.get("timeline_events", []) as Array
			var payload_segments: Array = payload.get("timeline_segments", []) as Array
			_assert(_event_count(payload_events, "boss_defeated") == 1, "combat recap JSON should include Boss defeat event")
			_assert(_event_count(payload_events, "return_gate_unlocked") == 1, "combat recap JSON should include Boss return gate unlock event")
			_assert(_event_count(payload_events, "return_gate_activated") == 1, "combat recap JSON should include Boss return gate activation event")
			_assert(payload_segments.size() == 3, "combat recap JSON should include three timeline segments")

	var markdown: String = FileAccess.open(RECAP_MARKDOWN_PATH, FileAccess.READ).get_as_text()
	_assert(markdown.contains("boss_defeated"), "combat recap markdown should mention Boss defeat")
	_assert(markdown.contains("return_gate_unlocked"), "combat recap markdown should mention Boss return gate unlock")
	_assert(markdown.contains(BOSS_ROOM_ID), "combat recap markdown should mention Boss room id")
	_assert(markdown.contains("## Timeline Segments"), "combat recap markdown should include a timeline segments section")
	_assert(markdown.contains("普通房间段"), "combat recap markdown should mention the normal room segment")
	_assert(markdown.contains("Boss 房段"), "combat recap markdown should mention the boss room segment")
	_assert(markdown.contains("返回段"), "combat recap markdown should mention the return segment")


func _verify_package_file() -> void:
	_assert(FileAccess.file_exists(PACKAGE_EXPORT_PATH), "acceptance package JSON should exist after segment recap")
	var file: FileAccess = FileAccess.open(PACKAGE_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance package JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "acceptance package JSON should parse as dictionary")
	if not parsed is Dictionary:
		return
	var package: Dictionary = parsed as Dictionary
	var recap: Dictionary = package.get("combat_recap_record", {}) as Dictionary
	var package_segments: Array = recap.get("timeline_segments", []) as Array
	_assert(int(recap.get("timeline_segment_count", -1)) == 3, "acceptance package recap should include three timeline segments")
	_assert(package_segments.size() == 3, "acceptance package recap should include ordered segment data")


func _verify_segment_viewer() -> void:
	_assert(_manager.has_method("get_playtest_combat_segment_viewer_state"), "manager should expose combat segment viewer state")
	_assert(_manager.has_method("set_playtest_combat_segment_viewer_open"), "manager should expose combat segment viewer toggle API")
	if not _manager.has_method("get_playtest_combat_segment_viewer_state") \
			or not _manager.has_method("set_playtest_combat_segment_viewer_open"):
		return

	var viewer_button: Button = _manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/CombatSegmentsButton") as Button
	var viewer_panel: Panel = _manager.get_node_or_null("PlaytestShellLayer/CombatSegmentsPanel") as Panel
	var viewer_label: Label = _manager.get_node_or_null("PlaytestShellLayer/CombatSegmentsPanel/CombatSegmentsSummaryLabel") as Label
	_assert(viewer_button != null, "playtest toolbar should include combat segments button")
	_assert(viewer_panel != null, "combat segment viewer panel should exist")
	_assert(viewer_label != null, "combat segment viewer should include summary label")
	if viewer_button == null or viewer_panel == null or viewer_label == null:
		return

	var initial_state: Dictionary = _manager.call("get_playtest_combat_segment_viewer_state") as Dictionary
	_assert(not bool(initial_state.get("open", true)), "combat segment viewer should start closed")
	_assert(not viewer_panel.visible, "combat segment viewer panel should start hidden")

	viewer_button.emit_signal("pressed")
	var open_state: Dictionary = _manager.call("get_playtest_combat_segment_viewer_state") as Dictionary
	_assert(bool(open_state.get("open", false)), "combat segment viewer should open from toolbar")
	_assert(viewer_panel.visible, "combat segment viewer panel should be visible after opening")
	_assert(String(open_state.get("summary_text", "")).contains("Segments 3"), "combat segment viewer should summarize three segments")
	_assert(String(open_state.get("summary_text", "")).contains("普通房间段"), "combat segment viewer should mention normal room segment")
	_assert(String(open_state.get("summary_text", "")).contains("Boss 房段"), "combat segment viewer should mention boss room segment")
	_assert(String(open_state.get("summary_text", "")).contains("返回段"), "combat segment viewer should mention return segment")
	_assert(viewer_label.text == String(open_state.get("summary_text", "")), "combat segment viewer label should match state summary")


func _defeat_enemy_and_pickup_drop(room: Node, player: Node2D, enemy: Node2D) -> void:
	player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", enemy)), "Boss recap route active attack should defeat %s" % enemy.name)
	await process_frame

	var drop_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	var drop_position: Vector2 = drop_state.get("first_drop_position", enemy.global_position) as Vector2
	player.global_position = drop_position
	for frame_index: int in range(24):
		await process_frame
	var after_pickup_state: Dictionary = room.call("get_soul_drop_debug_state") as Dictionary
	_assert(int(after_pickup_state.get("pending_drop_count", -1)) == 0, "Boss recap route should auto-pickup defeated enemy drop")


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


func _event_count(events: Array, event_type: String) -> int:
	var count: int = 0
	for event_value: Variant in events:
		if not event_value is Dictionary:
			continue
		var event: Dictionary = event_value as Dictionary
		if String(event.get("event_type", "")) == event_type:
			count += 1
	return count


func _segment_titles(state: Dictionary) -> Array[String]:
	var titles: Array[String] = []
	var segments: Array = state.get("timeline_segments", []) as Array
	for segment_value: Variant in segments:
		if not segment_value is Dictionary:
			continue
		var segment: Dictionary = segment_value as Dictionary
		titles.append(String(segment.get("segment_title", "")))
	return titles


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
	_remove_file(RECAP_JSON_PATH)
	_remove_file(RECAP_MARKDOWN_PATH)
	_remove_file(PACKAGE_EXPORT_PATH)
	if _failures.is_empty():
		print("[P0BossCombatRecapSmoke] PASS")
		quit(0)
	else:
		print("[P0BossCombatRecapSmoke] FAILURES: %s" % str(_failures))
		quit(1)
