extends SceneTree

const BOSS_ROOM_SCENE: String = "res://Scenes/Debug/P0Boss001TestRoom.tscn"

var _failures: Array[String] = []
var _room: Node


func _initialize() -> void:
	print("[P0BossVictoryGuidanceSmoke] start")
	var packed: PackedScene = load(BOSS_ROOM_SCENE) as PackedScene
	_assert(packed != null, "Boss room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	_room = room
	root.add_child(room)
	await process_frame
	await process_frame

	_assert(room.has_method("get_victory_guidance_state"), "Boss room should expose victory guidance state")
	if not room.has_method("get_victory_guidance_state"):
		_finish()
		return

	_verify_initial_guidance(room)
	await _defeat_boss(room)
	_verify_defeated_guidance(room)
	_collect_boss_drop(room)
	await process_frame
	_verify_collected_guidance(room)
	_finish()


func _verify_initial_guidance(room: Node) -> void:
	var guidance_root: Node2D = room.get_node_or_null("VictoryGuidance") as Node2D
	var drop_arrow: Polygon2D = room.get_node_or_null("VictoryGuidance/BossDropGuideArrow") as Polygon2D
	var return_arrow: Polygon2D = room.get_node_or_null("VictoryGuidance/ReturnGateGuideArrow") as Polygon2D
	var hint_label: Label = room.get_node_or_null("HUDLayer/HUD/VictoryHintLabel") as Label
	var state: Dictionary = room.call("get_victory_guidance_state") as Dictionary
	_assert(guidance_root != null, "Boss room should include VictoryGuidance root")
	_assert(drop_arrow != null, "Boss room should include Boss drop guide arrow")
	_assert(return_arrow != null, "Boss room should include return gate guide arrow")
	_assert(hint_label != null, "Boss HUD should include victory hint label")
	_assert(not bool(state.get("active", true)), "victory guidance should start inactive")
	_assert(String(state.get("status_text", "")) == "VICTORY LOCKED", "victory guidance should start locked")
	_assert(int(state.get("target_count", -1)) == 0, "initial victory guidance should have no targets")
	_assert(guidance_root != null and not guidance_root.visible, "victory guidance root should start hidden")


func _defeat_boss(room: Node) -> void:
	var player: Node2D = room.get_node_or_null("Player") as Node2D
	var boss: Node2D = room.get_node_or_null("BossRoot/Boss001") as Node2D
	_assert(player != null, "Boss room should contain player before defeat")
	_assert(boss != null, "Boss room should contain Boss_001 before defeat")
	if player == null or boss == null:
		return
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats before Boss defeat")
	if stats != null:
		stats.set("attack_power", 999)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	_assert(bool(player.call("try_attack_target", boss)), "active attack should defeat Boss_001")
	await process_frame
	await process_frame


func _verify_defeated_guidance(room: Node) -> void:
	var guidance_root: Node2D = room.get_node_or_null("VictoryGuidance") as Node2D
	var drop_arrow: Polygon2D = room.get_node_or_null("VictoryGuidance/BossDropGuideArrow") as Polygon2D
	var return_arrow: Polygon2D = room.get_node_or_null("VictoryGuidance/ReturnGateGuideArrow") as Polygon2D
	var hint_label: Label = room.get_node_or_null("HUDLayer/HUD/VictoryHintLabel") as Label
	var state: Dictionary = room.call("get_victory_guidance_state") as Dictionary
	_assert(bool(state.get("active", false)), "victory guidance should activate after Boss defeat")
	_assert(String(state.get("status_text", "")) == "VICTORY COLLECT DROP", "victory guidance should prioritize drop collection after Boss defeat")
	_assert(int(state.get("target_count", 0)) == 2, "victory guidance should expose drop and return targets after Boss defeat")
	_assert(_has_target(state, "boss_drop"), "victory guidance should include Boss drop target")
	_assert(_has_target(state, "return_gate"), "victory guidance should include return gate target")
	_assert(guidance_root != null and guidance_root.visible, "victory guidance root should show after Boss defeat")
	_assert(drop_arrow != null and drop_arrow.visible, "Boss drop guide arrow should show while drop is pending")
	_assert(return_arrow != null and return_arrow.visible, "return gate guide arrow should show after Boss defeat")
	_assert(hint_label != null and hint_label.text.contains("COLLECT"), "Boss HUD should prompt drop collection first")


func _collect_boss_drop(room: Node) -> void:
	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "Boss room should contain player before drop collection")
	if player == null:
		return
	room.call("collect_all_pending_drops", player)


func _verify_collected_guidance(room: Node) -> void:
	var drop_arrow: Polygon2D = room.get_node_or_null("VictoryGuidance/BossDropGuideArrow") as Polygon2D
	var return_arrow: Polygon2D = room.get_node_or_null("VictoryGuidance/ReturnGateGuideArrow") as Polygon2D
	var hint_label: Label = room.get_node_or_null("HUDLayer/HUD/VictoryHintLabel") as Label
	var state: Dictionary = room.call("get_victory_guidance_state") as Dictionary
	_assert(bool(state.get("active", false)), "victory guidance should remain active after drop collection")
	_assert(String(state.get("status_text", "")) == "VICTORY RETURN READY", "victory guidance should point to return after drop collection")
	_assert(int(state.get("target_count", 0)) == 1, "victory guidance should expose only return target after drop collection")
	_assert(not _has_target(state, "boss_drop"), "victory guidance should remove drop target after collection")
	_assert(_has_target(state, "return_gate"), "victory guidance should keep return target after collection")
	_assert(drop_arrow != null and not drop_arrow.visible, "Boss drop guide arrow should hide after collection")
	_assert(return_arrow != null and return_arrow.visible, "return gate guide arrow should remain visible after collection")
	_assert(hint_label != null and hint_label.text.contains("RETURN"), "Boss HUD should prompt return after collection")


func _has_target(state: Dictionary, expected_id: String) -> bool:
	var targets: Array = state.get("targets", []) as Array
	for target_value: Variant in targets:
		if not target_value is Dictionary:
			continue
		var target: Dictionary = target_value as Dictionary
		if String(target.get("id", "")) == expected_id:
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
		print("[P0BossVictoryGuidanceSmoke] PASS")
		quit(0)
	else:
		print("[P0BossVictoryGuidanceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
