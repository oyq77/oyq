extends SceneTree

const ROOM_SCENE: String = "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn"
const EXPECTED_ENEMY_COUNT: int = 5

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0RouteGuidanceSmoke] start")
	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "P0 room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	_room = room
	root.add_child(room)
	await process_frame
	await process_frame

	_assert(room.has_method("get_route_guidance_state"), "room should expose route guidance state")
	if not room.has_method("get_route_guidance_state"):
		_finish()
		return

	_verify_initial_guidance(room)
	await _clear_room(room)
	_verify_clear_guidance(room)
	_finish()


func _verify_initial_guidance(room: Node) -> void:
	var guidance_root: Node2D = room.get_node_or_null("RouteGuidance") as Node2D
	var boss_arrow: Polygon2D = room.get_node_or_null("RouteGuidance/BossGateGuideArrow") as Polygon2D
	var exit_arrow: Polygon2D = room.get_node_or_null("RouteGuidance/ExitGateGuideArrow") as Polygon2D
	var state: Dictionary = room.call("get_route_guidance_state") as Dictionary
	_assert(guidance_root != null, "room should include route guidance root")
	_assert(boss_arrow != null, "room should include Boss Gate guide arrow")
	_assert(exit_arrow != null, "room should include Exit Gate guide arrow")
	_assert(not bool(state.get("active", true)), "route guidance should start inactive")
	_assert(String(state.get("status_text", "")) == "GUIDANCE LOCKED", "route guidance should start locked")
	_assert(int(state.get("target_count", -1)) == 0, "initial route guidance should have no targets")
	_assert(guidance_root != null and not guidance_root.visible, "route guidance root should start hidden")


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
		_assert(bool(player.call("try_attack_target", enemy)), "active attack should defeat enemy for route guidance: %s" % enemy.name)
		await process_frame


func _verify_clear_guidance(room: Node) -> void:
	var guidance_root: Node2D = room.get_node_or_null("RouteGuidance") as Node2D
	var boss_arrow: Polygon2D = room.get_node_or_null("RouteGuidance/BossGateGuideArrow") as Polygon2D
	var exit_arrow: Polygon2D = room.get_node_or_null("RouteGuidance/ExitGateGuideArrow") as Polygon2D
	var state: Dictionary = room.call("get_route_guidance_state") as Dictionary
	_assert(bool(state.get("active", false)), "route guidance should activate after clear")
	_assert(String(state.get("status_text", "")) == "GUIDANCE ACTIVE", "route guidance should report active after clear")
	_assert(int(state.get("target_count", 0)) == 2, "route guidance should expose two targets after clear")
	_assert(_has_target(state, "boss_gate"), "route guidance should include Boss Gate target")
	_assert(_has_target(state, "exit_gate"), "route guidance should include Exit Gate target")
	_assert(guidance_root != null and guidance_root.visible, "route guidance root should show after clear")
	_assert(boss_arrow != null and boss_arrow.visible, "Boss Gate guide arrow should show after clear")
	_assert(exit_arrow != null and exit_arrow.visible, "Exit Gate guide arrow should show after clear")


func _has_target(state: Dictionary, expected_id: String) -> bool:
	var targets: Array = state.get("targets", []) as Array
	for target_value: Variant in targets:
		if not target_value is Dictionary:
			continue
		var target: Dictionary = target_value as Dictionary
		if String(target.get("id", "")) == expected_id and bool(target.get("unlocked", false)):
			return true
	return false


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
	if _room != null and is_instance_valid(_room):
		_room.free()
	if _failures.is_empty():
		print("[P0RouteGuidanceSmoke] PASS")
		quit(0)
	else:
		print("[P0RouteGuidanceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
