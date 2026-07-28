extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const SAFE_MARGIN: float = 24.0

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0RuntimeUILayoutSmoke] start")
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

	_assert(manager.has_method("apply_runtime_ui_layout"), "manager should expose runtime UI layout apply API")
	_assert(manager.has_method("get_runtime_ui_layout_state"), "manager should expose runtime UI layout state")
	if not manager.has_method("apply_runtime_ui_layout") or not manager.has_method("get_runtime_ui_layout_state"):
		_finish()
		return

	for viewport_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(1920.0, 1080.0)]:
		_verify_viewport_layout(manager, viewport_size)
	_finish()


func _verify_viewport_layout(manager: Node, viewport_size: Vector2) -> void:
	_assert(bool(manager.call("set_debug_hud_expanded", true)), "debug HUD should expand before layout check")
	manager.call("set_playtest_guide_open", true)
	manager.call("apply_runtime_ui_layout", viewport_size)
	var state: Dictionary = manager.call("get_runtime_ui_layout_state") as Dictionary
	_assert(_almost_equal_vec2(state.get("viewport_size", Vector2.ZERO) as Vector2, viewport_size), "layout state should report viewport %s" % str(viewport_size))
	_assert(bool(state.get("is_valid", false)), "expanded layout should be valid for viewport %s" % str(viewport_size))
	_assert((state.get("violations", []) as Array).is_empty(), "expanded layout should not report violations for viewport %s" % str(viewport_size))
	_verify_named_rects_inside_safe_area(state, viewport_size, "expanded")
	_verify_named_rects_do_not_overlap(state, "expanded")

	manager.call("start_playtest_run")
	manager.call("apply_runtime_ui_layout", viewport_size)
	var active_state: Dictionary = manager.call("get_runtime_ui_layout_state") as Dictionary
	_assert(bool(active_state.get("is_valid", false)), "active play layout should be valid for viewport %s" % str(viewport_size))
	_verify_named_rects_inside_safe_area(active_state, viewport_size, "active")
	_verify_named_rects_do_not_overlap(active_state, "active")
	_verify_active_play_keeps_combat_focus_clear(active_state, viewport_size)

	manager.call("set_debug_hud_expanded", false)
	manager.call("apply_runtime_ui_layout", viewport_size)
	var collapsed_state: Dictionary = manager.call("get_runtime_ui_layout_state") as Dictionary
	_assert(bool(collapsed_state.get("is_valid", false)), "collapsed debug layout should be valid for viewport %s" % str(viewport_size))
	_assert(int(collapsed_state.get("debug_rect_count", -1)) == 1, "collapsed debug layout should only keep the debug toggle visible")


func _verify_named_rects_inside_safe_area(state: Dictionary, viewport_size: Vector2, label: String) -> void:
	var rects: Dictionary = state.get("top_level_rects", {}) as Dictionary
	for name_value: Variant in rects.keys():
		var rect_name: String = String(name_value)
		var rect: Rect2 = rects[rect_name] as Rect2
		_assert(rect.position.x >= SAFE_MARGIN, "%s layout rect should stay inside left safe area: %s" % [label, rect_name])
		_assert(rect.position.y >= SAFE_MARGIN, "%s layout rect should stay inside top safe area: %s" % [label, rect_name])
		_assert(rect.end.x <= viewport_size.x - SAFE_MARGIN, "%s layout rect should stay inside right safe area: %s" % [label, rect_name])
		_assert(rect.end.y <= viewport_size.y - SAFE_MARGIN, "%s layout rect should stay inside bottom safe area: %s" % [label, rect_name])


func _verify_named_rects_do_not_overlap(state: Dictionary, label: String) -> void:
	var rects: Dictionary = state.get("top_level_rects", {}) as Dictionary
	var names: Array = rects.keys()
	for first_index: int in range(names.size()):
		for second_index: int in range(first_index + 1, names.size()):
			var first_name: String = String(names[first_index])
			var second_name: String = String(names[second_index])
			var first_rect: Rect2 = rects[first_name] as Rect2
			var second_rect: Rect2 = rects[second_name] as Rect2
			_assert(not first_rect.intersects(second_rect), "%s layout should not overlap %s and %s" % [label, first_name, second_name])


func _verify_active_play_keeps_combat_focus_clear(state: Dictionary, viewport_size: Vector2) -> void:
	var combat_focus_rect: Rect2 = _combat_focus_rect(viewport_size)
	var rects: Dictionary = state.get("top_level_rects", {}) as Dictionary
	for name_value: Variant in rects.keys():
		var rect_name: String = String(name_value)
		if rect_name == "playtest_guide_panel":
			continue
		var rect: Rect2 = rects[rect_name] as Rect2
		_assert(not rect.intersects(combat_focus_rect), "active layout should keep combat focus clear of %s" % rect_name)


func _combat_focus_rect(viewport_size: Vector2) -> Rect2:
	var focus_left: float = 486.0
	var focus_right: float = viewport_size.x - 414.0
	var width: float = maxf(focus_right - focus_left, 360.0)
	var height: float = minf(300.0, viewport_size.y * 0.38)
	return Rect2(
		Vector2(focus_left, (viewport_size.y - height) * 0.5),
		Vector2(width, height)
	)


func _almost_equal_vec2(first: Vector2, second: Vector2) -> bool:
	return first.distance_to(second) < 0.01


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
	if _failures.is_empty():
		print("[P0RuntimeUILayoutSmoke] PASS")
		quit(0)
	else:
		print("[P0RuntimeUILayoutSmoke] FAILURES: %s" % str(_failures))
		quit(1)
