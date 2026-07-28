extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const RECAP_JSON_PATH: String = "user://p0_playtest_combat_recap.json"
const RECAP_MARKDOWN_PATH: String = "user://p0_playtest_combat_recap.md"
const PACKAGE_EXPORT_PATH: String = "user://p0_playtest_acceptance_package.json"
const INDEX_EXPORT_PATH: String = "user://p0_playtest_acceptance_index.md"
const HISTORY_EXPORT_PATH: String = "user://p0_playtest_acceptance_history.json"
const ROUTE_EXPORT_PATH: String = "user://p0_playtest_route_record.json"
const SCREENSHOT_720_PATH: String = "user://p0_acceptance_1280x720.png"
const SCREENSHOT_1080_PATH: String = "user://p0_acceptance_1920x1080.png"
const EXPECTED_ENEMY_COUNT: int = 5
const EXPECTED_MIN_TIMELINE_EVENTS: int = 14

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0CombatTimelineSmoke] start")
	_remove_file(RECAP_JSON_PATH)
	_remove_file(RECAP_MARKDOWN_PATH)
	_remove_file(PACKAGE_EXPORT_PATH)
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(ROUTE_EXPORT_PATH)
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

	_assert(manager.has_method("get_playtest_combat_timeline_state"), "manager should expose combat timeline state")
	_assert(manager.has_method("export_playtest_combat_recap_report"), "manager should export recap with timeline")
	if not manager.has_method("get_playtest_combat_timeline_state") \
			or not manager.has_method("export_playtest_combat_recap_report"):
		_finish()
		return

	var initial_timeline: Dictionary = manager.call("get_playtest_combat_timeline_state") as Dictionary
	_assert(int(initial_timeline.get("event_count", -1)) == 0, "timeline should start empty before combat")

	await _play_full_combat_sequence(manager)
	var timeline_state: Dictionary = manager.call("get_playtest_combat_timeline_state") as Dictionary
	_verify_timeline_state(timeline_state)

	_assert(bool(manager.call("export_playtest_combat_recap_report")), "recap export should include timeline")
	_verify_recap_json()
	_verify_recap_markdown()
	_assert(bool(manager.call("export_playtest_acceptance_package")), "acceptance package should include timeline recap")
	_verify_acceptance_package()
	_finish()


func _play_full_combat_sequence(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "timeline test should have current room")
	if room == null:
		return

	var player: Node2D = room.get_node_or_null("Player") as Node2D
	_assert(player != null, "timeline test should have player")
	if player == null:
		return

	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "timeline test should expose player stats")
	if stats != null:
		stats.set("attack_power", 999)

	var first_enemy: Node = _first_alive_enemy()
	_assert(first_enemy != null, "timeline test should find an enemy for player hit")
	if first_enemy != null and first_enemy.has_method("try_contact_damage"):
		_assert(bool(first_enemy.call("try_contact_damage", player)), "timeline should record real player hit source")
		await process_frame

	for enemy: Node in _alive_enemies():
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		player.global_position = (enemy as Node2D).global_position + Vector2(-68.0, 0.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0)
		player.call("play_action", "attack")
		_set_owner_frame(player, _first_active_attack_frame(player))
		_assert(bool(player.call("try_attack_target", enemy)), "timeline should record defeated enemy: %s" % enemy.name)
		await process_frame

	if room.has_method("collect_all_pending_drops"):
		var collected_total: int = int(room.call("collect_all_pending_drops", player))
		_assert(collected_total > 0, "timeline should collect pending soul drops")
	await process_frame
	await process_frame


func _verify_timeline_state(timeline_state: Dictionary) -> void:
	var events: Array = timeline_state.get("events", []) as Array
	_assert(int(timeline_state.get("event_count", -1)) == events.size(), "timeline event count should match event array")
	_assert(events.size() >= EXPECTED_MIN_TIMELINE_EVENTS, "timeline should include hit, kills, drops, clear, and exit events")
	_assert(_event_count(events, "player_hit") == 1, "timeline should record one player hit")
	_assert(_event_count(events, "enemy_defeated") == EXPECTED_ENEMY_COUNT, "timeline should record every enemy defeat")
	_assert(_event_count(events, "soul_drop_spawned") == EXPECTED_ENEMY_COUNT, "timeline should record every soul drop spawn")
	_assert(_event_count(events, "soul_drops_collected") == 1, "timeline should record batched soul drop collection")
	_assert(_event_count(events, "clear_reward_claimed") == 1, "timeline should record clear reward")
	_assert(_event_count(events, "exit_unlocked") == 1, "timeline should record exit unlock")
	_assert(_first_event_type(events) == "player_hit", "player hit should be first timeline event in this scripted run")
	_assert(_event_index(events, "clear_reward_claimed") < _event_index(events, "exit_unlocked"), "clear reward should appear before exit unlock")
	_assert(_event_index(events, "soul_drops_collected") > _event_index(events, "exit_unlocked"), "drop collection should appear after exit unlock")
	_assert(_events_are_strictly_ordered(events), "timeline events should have strictly increasing sequence numbers")

	var hit_event: Dictionary = _first_event(events, "player_hit")
	_assert(int(hit_event.get("damage", 0)) > 0, "player hit event should record damage")
	_assert(String(hit_event.get("source_id", "")).is_empty() == false, "player hit event should record source id")

	var defeated_event: Dictionary = _first_event(events, "enemy_defeated")
	_assert(String(defeated_event.get("enemy_id", "")).is_empty() == false, "enemy defeat event should record enemy id")
	_assert(int(defeated_event.get("defeated_count", 0)) == 1, "first defeat event should record defeated count")

	var collected_event: Dictionary = _first_event(events, "soul_drops_collected")
	_assert(int(collected_event.get("drop_count", 0)) == EXPECTED_ENEMY_COUNT, "drop collection event should record drop count")
	_assert(int(collected_event.get("amount", 0)) > 0, "drop collection event should record collected soul amount")


func _verify_recap_json() -> void:
	_assert(FileAccess.file_exists(RECAP_JSON_PATH), "combat recap JSON should exist")
	var file: FileAccess = FileAccess.open(RECAP_JSON_PATH, FileAccess.READ)
	_assert(file != null, "combat recap JSON should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "combat recap JSON should parse as dictionary")
	if not parsed is Dictionary:
		return
	var payload: Dictionary = parsed as Dictionary
	var timeline_events: Array = payload.get("timeline_events", []) as Array
	_assert(int(payload.get("timeline_event_count", -1)) == timeline_events.size(), "recap JSON should include timeline count")
	_assert(_event_count(timeline_events, "player_hit") == 1, "recap JSON should include player hit event")
	_assert(_event_count(timeline_events, "enemy_defeated") == EXPECTED_ENEMY_COUNT, "recap JSON should include enemy defeat events")
	_assert(_event_count(timeline_events, "soul_drops_collected") == 1, "recap JSON should include drop collection event")
	_assert(_event_count(timeline_events, "exit_unlocked") == 1, "recap JSON should include exit unlock event")


func _verify_recap_markdown() -> void:
	_assert(FileAccess.file_exists(RECAP_MARKDOWN_PATH), "combat recap markdown should exist")
	var file: FileAccess = FileAccess.open(RECAP_MARKDOWN_PATH, FileAccess.READ)
	_assert(file != null, "combat recap markdown should be readable")
	if file == null:
		return
	var text: String = file.get_as_text()
	_assert(text.contains("## Timeline"), "combat recap markdown should include timeline section")
	_assert(text.contains("player_hit"), "combat recap markdown should mention player hit")
	_assert(text.contains("enemy_defeated"), "combat recap markdown should mention enemy defeat")
	_assert(text.contains("soul_drops_collected"), "combat recap markdown should mention drop collection")
	_assert(text.contains("exit_unlocked"), "combat recap markdown should mention exit unlock")


func _verify_acceptance_package() -> void:
	var file: FileAccess = FileAccess.open(PACKAGE_EXPORT_PATH, FileAccess.READ)
	_assert(file != null, "acceptance package should be readable")
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_assert(parsed is Dictionary, "acceptance package should parse as dictionary")
	if not parsed is Dictionary:
		return
	var package: Dictionary = parsed as Dictionary
	var recap: Dictionary = package.get("combat_recap_record", {}) as Dictionary
	_assert(int(recap.get("timeline_event_count", 0)) >= EXPECTED_MIN_TIMELINE_EVENTS, "acceptance package recap should include timeline count")
	var timeline_events: Array = recap.get("timeline_events", []) as Array
	_assert(_event_count(timeline_events, "clear_reward_claimed") == 1, "acceptance package recap should include clear event")


func _alive_enemies() -> Array[Node]:
	var enemies: Array[Node] = []
	for node: Node in get_nodes_in_group("p0_enemy"):
		if not is_instance_valid(node):
			continue
		if bool(node.get("is_dead")):
			continue
		enemies.append(node)
	return enemies


func _first_alive_enemy() -> Node:
	var enemies: Array[Node] = _alive_enemies()
	if enemies.is_empty():
		return null
	return enemies[0]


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


func _event_index(events: Array, event_type: String) -> int:
	for index: int in range(events.size()):
		var event_value: Variant = events[index]
		if not event_value is Dictionary:
			continue
		var event: Dictionary = event_value as Dictionary
		if String(event.get("event_type", "")) == event_type:
			return index
	return -1


func _first_event_type(events: Array) -> String:
	if events.is_empty() or not events[0] is Dictionary:
		return ""
	var event: Dictionary = events[0] as Dictionary
	return String(event.get("event_type", ""))


func _first_event(events: Array, event_type: String) -> Dictionary:
	for event_value: Variant in events:
		if not event_value is Dictionary:
			continue
		var event: Dictionary = event_value as Dictionary
		if String(event.get("event_type", "")) == event_type:
			return event
	return {}


func _events_are_strictly_ordered(events: Array) -> bool:
	var previous_sequence: int = 0
	for event_value: Variant in events:
		if not event_value is Dictionary:
			return false
		var event: Dictionary = event_value as Dictionary
		var sequence: int = int(event.get("sequence", 0))
		if sequence <= previous_sequence:
			return false
		previous_sequence = sequence
	return true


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
	_remove_file(INDEX_EXPORT_PATH)
	_remove_file(HISTORY_EXPORT_PATH)
	_remove_file(ROUTE_EXPORT_PATH)
	_remove_file(SCREENSHOT_720_PATH)
	_remove_file(SCREENSHOT_1080_PATH)
	if _failures.is_empty():
		print("[P0CombatTimelineSmoke] PASS")
		quit(0)
	else:
		print("[P0CombatTimelineSmoke] FAILURES: %s" % str(_failures))
		quit(1)
