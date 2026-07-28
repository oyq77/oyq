extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const START_ROOM_ID: String = "p0_enemy_spawn_test"

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0FormalPlaytestModeSmoke] start")
	var packed: PackedScene = load(MANAGER_SCENE) as PackedScene
	_assert(packed != null, "room transition manager scene should load")
	if packed == null:
		_finish()
		return

	_manager = packed.instantiate()
	root.add_child(_manager)
	await process_frame
	await process_frame

	_assert(_manager.has_method("get_formal_playtest_mode_state"), "manager should expose formal playtest mode state")
	_assert(_manager.has_method("set_formal_playtest_mode_enabled"), "manager should expose formal playtest mode toggle")
	_assert(_manager.has_method("start_formal_playtest_run"), "manager should expose formal playtest start")
	_assert(_manager.has_method("restart_formal_playtest_run"), "manager should expose formal playtest restart")
	var formal_button: Button = _manager.get_node_or_null("PlaytestShellLayer/PlaytestToolbar/FormalModeButton") as Button
	_assert(formal_button != null, "developer toolbar should expose formal mode button")
	if not _manager.has_method("get_formal_playtest_mode_state") \
			or not _manager.has_method("set_formal_playtest_mode_enabled") \
			or not _manager.has_method("start_formal_playtest_run") \
			or not _manager.has_method("restart_formal_playtest_run") \
			or formal_button == null:
		_finish()
		return

	_verify_default_developer_mode()
	formal_button.emit_signal("pressed")
	await process_frame
	var enabled_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	_assert(bool(enabled_state.get("enabled", false)), "formal mode button should enable formal mode")
	_verify_formal_mode_enabled()

	_assert(bool(_manager.call("start_formal_playtest_run")), "formal playtest start should succeed")
	await process_frame
	_verify_formal_run_started()

	_assert(bool(_manager.call("restart_formal_playtest_run")), "formal playtest restart should succeed")
	await process_frame
	await process_frame
	_verify_formal_restart()

	_assert(not bool(_manager.call("set_formal_playtest_mode_enabled", false)), "formal playtest mode should disable")
	await process_frame
	_verify_developer_ui_restored()
	_finish()


func _verify_default_developer_mode() -> void:
	var formal_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	var shell_state: Dictionary = _manager.call("get_playtest_shell_state") as Dictionary
	var debug_state: Dictionary = _manager.call("get_debug_hud_state") as Dictionary
	_assert(not bool(formal_state.get("enabled", true)), "formal mode should start disabled")
	_assert(bool(shell_state.get("toolbar_visible", false)), "developer toolbar should start visible")
	_assert(bool(shell_state.get("goals_panel_visible", false)), "developer goals should start visible")
	_assert(bool(debug_state.get("save_panel_visible", false)), "debug save panel should start visible")
	_assert(int(debug_state.get("room_debug_visible_count", 0)) > 0, "room debug panels should start visible")


func _verify_formal_mode_enabled() -> void:
	var formal_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	var shell_state: Dictionary = _manager.call("get_playtest_shell_state") as Dictionary
	var debug_state: Dictionary = _manager.call("get_debug_hud_state") as Dictionary
	_assert(bool(formal_state.get("enabled", false)), "formal mode state should report enabled")
	_assert(String(formal_state.get("status_text", "")) == "FORMAL READY", "formal mode should enter ready state")
	_assert(not bool(shell_state.get("toolbar_visible", true)), "formal mode should hide developer toolbar")
	_assert(not bool(shell_state.get("guide_panel_visible", true)), "formal mode should hide guide panel")
	_assert(not bool(shell_state.get("goals_panel_visible", true)), "formal mode should hide goals panel")
	_assert(not bool(debug_state.get("save_panel_visible", true)), "formal mode should hide manager debug save panel")
	_assert(int(debug_state.get("room_debug_visible_count", -1)) == 0, "formal mode should hide room debug panels")
	_assert(_formal_overlay_visible(), "formal mode should show clean formal status overlay")
	_assert(_formal_restart_button_visible(), "formal mode should expose clean restart button")
	_assert(_current_room_has_player_hud(), "formal mode should keep player HUD visible")


func _verify_formal_run_started() -> void:
	var formal_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	_assert(String(formal_state.get("status_text", "")) == "FORMAL RUNNING", "formal start should set running status")
	_assert(bool(formal_state.get("run_active", false)), "formal start should mark run active")
	_assert(String(formal_state.get("current_room_id", "")) == START_ROOM_ID, "formal run should start in P0 room")
	_assert(_formal_status_text().contains("FORMAL RUNNING"), "formal overlay should show running status")
	_assert(_current_room_has_player_hud(), "formal run should keep player HUD visible")


func _verify_formal_restart() -> void:
	var formal_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	var shell_state: Dictionary = _manager.call("get_playtest_shell_state") as Dictionary
	var debug_state: Dictionary = _manager.call("get_debug_hud_state") as Dictionary
	_assert(String(formal_state.get("status_text", "")) == "FORMAL RESTARTED", "formal restart should set restarted status")
	_assert(int(formal_state.get("restart_count", 0)) == 1, "formal restart should count first restart")
	_assert(String(formal_state.get("current_room_id", "")) == START_ROOM_ID, "formal restart should return to start room")
	_assert(not bool(shell_state.get("toolbar_visible", true)), "formal restart should keep developer toolbar hidden")
	_assert(not bool(debug_state.get("save_panel_visible", true)), "formal restart should keep debug panel hidden")
	_assert(_formal_status_text().contains("FORMAL RESTARTED"), "formal overlay should show restart status")
	_assert(_current_room_has_player_hud(), "formal restart should keep player HUD visible")


func _verify_developer_ui_restored() -> void:
	var formal_state: Dictionary = _manager.call("get_formal_playtest_mode_state") as Dictionary
	var shell_state: Dictionary = _manager.call("get_playtest_shell_state") as Dictionary
	var debug_state: Dictionary = _manager.call("get_debug_hud_state") as Dictionary
	_assert(not bool(formal_state.get("enabled", true)), "formal state should report disabled")
	_assert(bool(shell_state.get("toolbar_visible", false)), "developer toolbar should restore after disabling formal mode")
	_assert(bool(debug_state.get("save_panel_visible", false)), "debug save panel should restore after disabling formal mode")
	_assert(int(debug_state.get("room_debug_visible_count", 0)) > 0, "room debug panels should restore after disabling formal mode")
	_assert(not _formal_overlay_visible(), "formal overlay should hide after disabling formal mode")


func _current_room_has_player_hud() -> bool:
	var current_room: Node = _manager.call("get_current_room") as Node
	if current_room == null:
		return false
	var hud: Control = current_room.get_node_or_null("HUDLayer/HUD") as Control
	if hud == null:
		return false
	return hud.visible


func _formal_overlay_visible() -> bool:
	var panel: Panel = _manager.get_node_or_null("FormalPlaytestLayer/FormalPlaytestPanel") as Panel
	return panel != null and panel.visible


func _formal_restart_button_visible() -> bool:
	var button: Button = _manager.get_node_or_null("FormalPlaytestLayer/FormalPlaytestPanel/FormalRestartButton") as Button
	return button != null and button.visible


func _formal_status_text() -> String:
	var label: Label = _manager.get_node_or_null("FormalPlaytestLayer/FormalPlaytestPanel/FormalStatusLabel") as Label
	if label == null:
		return ""
	return label.text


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
		print("[P0FormalPlaytestModeSmoke] PASS")
		quit(0)
	else:
		print("[P0FormalPlaytestModeSmoke] FAILURES: %s" % str(_failures))
		quit(1)
