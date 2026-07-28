extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"
const TARGET_ROOM_ID: String = "p0_next_room_stub"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0PlaytestShellSmoke] start")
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

	_assert(manager.has_method("get_playtest_shell_state"), "manager should expose playtest shell state")
	_assert(manager.has_method("set_playtest_guide_open"), "manager should expose guide open API")
	_assert(manager.has_method("start_playtest_run"), "manager should expose start playtest API")
	_assert(manager.has_method("toggle_playtest_goals"), "manager should expose goals toggle API")
	_assert(manager.has_method("restart_playtest_run"), "manager should expose restart playtest API")
	if not manager.has_method("get_playtest_shell_state") \
			or not manager.has_method("set_playtest_guide_open") \
			or not manager.has_method("start_playtest_run") \
			or not manager.has_method("toggle_playtest_goals") \
			or not manager.has_method("restart_playtest_run"):
		_finish()
		return

	_verify_shell_nodes(manager)
	_verify_initial_shell_state(manager)
	await _verify_shell_actions(manager)
	_finish()


func _verify_shell_nodes(manager: Node) -> void:
	var toolbar: Panel = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar") as Panel
	var guide_panel: Panel = manager.get_node_or_null("PlaytestShellLayer/PlaytestGuidePanel") as Panel
	var guide_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/GuideButton") as Button
	var restart_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/RestartRunButton") as Button
	var goals_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/GoalsToggleButton") as Button
	var goals_panel: Panel = manager.get_node_or_null("PlaytestShellLayer/GoalsPanel") as Panel
	var goals_label: Label = manager.get_node_or_null("PlaytestShellLayer/GoalsPanel/GoalsTextLabel") as Label
	var status_label: Label = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/PlaytestStatusLabel") as Label
	_assert(toolbar != null, "playtest shell should include an always-visible toolbar")
	_assert(guide_panel != null, "playtest shell should include a guide panel")
	_assert(guide_button != null, "toolbar should include guide button")
	_assert(restart_button != null, "toolbar should include restart run button")
	_assert(goals_button != null, "toolbar should include goals toggle button")
	_assert(goals_panel != null, "playtest shell should include goals panel")
	_assert(goals_label != null and not goals_label.text.is_empty(), "goals panel should explain the P0 playable loop")
	_assert(status_label != null, "toolbar should include playtest status label")


func _verify_initial_shell_state(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_shell_state") as Dictionary
	_assert(bool(state.get("guide_open", false)), "playtest guide should start open for first-time testers")
	_assert(bool(state.get("goals_visible", false)), "playtest goals should start visible")
	_assert(bool(state.get("toolbar_visible", false)), "playtest toolbar should start visible")
	_assert(not bool(state.get("tree_paused", true)), "playtest shell should not pause the P0 room on launch")
	_assert(String(state.get("current_room_id", "")) == START_ROOM_ID, "playtest shell should start in the P0 test room")
	_assert(String(state.get("status_text", "")).contains("READY"), "playtest shell should start with ready status")


func _verify_shell_actions(manager: Node) -> void:
	_assert(bool(manager.call("start_playtest_run")), "start playtest API should close the guide")
	await process_frame
	var started_state: Dictionary = manager.call("get_playtest_shell_state") as Dictionary
	_assert(not bool(started_state.get("guide_open", true)), "start playtest should hide guide panel")
	_assert(bool(started_state.get("toolbar_visible", false)), "start playtest should keep toolbar visible")
	_assert(bool(started_state.get("goals_visible", false)), "start playtest should keep goals visible")

	var guide_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/GuideButton") as Button
	_assert(guide_button != null, "guide button should exist before reopening guide")
	if guide_button != null:
		guide_button.emit_signal("pressed")
	await process_frame
	var reopened_state: Dictionary = manager.call("get_playtest_shell_state") as Dictionary
	_assert(bool(reopened_state.get("guide_open", false)), "guide button should reopen the guide panel")

	var hidden_goals: bool = bool(manager.call("toggle_playtest_goals"))
	_assert(not hidden_goals, "first goals toggle should hide goals")
	var goals_hidden_state: Dictionary = manager.call("get_playtest_shell_state") as Dictionary
	_assert(not bool(goals_hidden_state.get("goals_visible", true)), "goals panel should be hidden after toggle")
	var goals_button: Button = manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/GoalsToggleButton") as Button
	if goals_button != null:
		goals_button.emit_signal("pressed")
	await process_frame
	var goals_restored_state: Dictionary = manager.call("get_playtest_shell_state") as Dictionary
	_assert(bool(goals_restored_state.get("goals_visible", false)), "goals button should restore goals panel")

	_assert(bool(manager.call("transition_to_room", TARGET_ROOM_ID, "playtest_shell_test")), "test setup should transition to target room")
	await process_frame
	await process_frame
	var target_state: Dictionary = manager.call("get_transition_state") as Dictionary
	_assert(String(target_state.get("current_room_id", "")) == TARGET_ROOM_ID, "test setup should reach target room before restart")

	manager.call("set_pause_menu_open", true)
	await process_frame
	var before_restart_state: Dictionary = manager.call("get_playtest_shell_state") as Dictionary
	var before_restart_count: int = int(before_restart_state.get("restart_count", 0))
	_assert(bool(before_restart_state.get("tree_paused", false)), "restart setup should verify pause is open")
	_assert(bool(manager.call("restart_playtest_run")), "restart playtest should reset to the start room")
	await process_frame
	await process_frame

	var restarted_state: Dictionary = manager.call("get_playtest_shell_state") as Dictionary
	_assert(String(restarted_state.get("current_room_id", "")) == START_ROOM_ID, "restart playtest should return to the P0 start room")
	_assert(int(restarted_state.get("restart_count", 0)) == before_restart_count + 1, "restart playtest should count the restart")
	_assert(not bool(restarted_state.get("tree_paused", true)), "restart playtest should unpause the SceneTree")
	_assert(not bool(restarted_state.get("pause_menu_open", true)), "restart playtest should close pause menu")
	_assert(String(restarted_state.get("status_text", "")).contains("RUN RESET"), "restart playtest should report reset status")
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null and room.has_method("get_combat_loop_state"), "restart playtest should leave a playable combat room")
	if room != null and room.has_method("get_combat_loop_state"):
		var loop_state: Dictionary = room.call("get_combat_loop_state") as Dictionary
		_assert(int(loop_state.get("enemy_count", -1)) == 5, "restart playtest should spawn all five P0 enemies")
		_assert(int(loop_state.get("defeated_count", -1)) == 0, "restart playtest should clear defeated progress")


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
		print("[P0PlaytestShellSmoke] PASS")
		quit(0)
	else:
		print("[P0PlaytestShellSmoke] FAILURES: %s" % str(_failures))
		quit(1)
