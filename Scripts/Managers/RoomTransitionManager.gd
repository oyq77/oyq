extends Node2D
class_name RoomTransitionManager

const INPUT_PAUSE: String = "pause"
const ROOM_SCENES: Dictionary = {
	"p0_enemy_spawn_test": "res://Scenes/Debug/P0EnemySpawnTestRoom.tscn",
	"p0_boss_001_test": "res://Scenes/Debug/P0Boss001TestRoom.tscn",
	"p0_next_room_stub": "res://Scenes/Debug/P0NextRoomStub.tscn",
}
const ROOM_CONNECTIONS: Dictionary = {
	"p0_enemy_spawn_test": {
		"p0_boss_001_test": {
			"entry_spawn_id": "from_p0_enemy_spawn_test",
		},
		"p0_next_room_stub": {
			"entry_spawn_id": "from_p0_enemy_spawn_test",
		},
	},
	"p0_boss_001_test": {
		"p0_enemy_spawn_test": {
			"entry_spawn_id": "default",
		},
	},
	"p0_next_room_stub": {
		"p0_enemy_spawn_test": {
			"entry_spawn_id": "from_p0_next_room_stub",
		},
	},
}
const P0_WALKTHROUGH_START_ROOM_ID: String = "p0_enemy_spawn_test"
const P0_WALKTHROUGH_BOSS_ROOM_ID: String = "p0_boss_001_test"
const UI_SAFE_MARGIN: float = 24.0
const UI_GAP: float = 12.0
const UI_BASE_VIEWPORT_SIZE: Vector2 = Vector2(1280.0, 720.0)
const UI_PLAYTEST_LEFT_WIDTH: float = 438.0
const UI_DEBUG_PANEL_WIDTH: float = 366.0
const PLAYTEST_INPUT_HINTS: Dictionary = {
	"move_left": {
		"label": "Move left",
		"binding_text": "A / Left",
	},
	"move_right": {
		"label": "Move right",
		"binding_text": "D / Right",
	},
	"attack": {
		"label": "Attack",
		"binding_text": "J / Mouse Left",
	},
	"pause": {
		"label": "Pause",
		"binding_text": "Esc / P",
	},
}
const P0_MANUAL_CHECKLIST_ITEMS: Array[Dictionary] = [
	{
		"id": "game_feel_readability",
		"label": "Game feel readable",
		"evidence": "Player attack, hit stop, camera shake, and enemy reactions are readable.",
	},
	{
		"id": "enemy_windup",
		"label": "Enemy windup readable",
		"evidence": "All five P0 enemies show clear windup and dodge windows.",
	},
	{
		"id": "drop_feedback",
		"label": "Drop feedback clear",
		"evidence": "Death cleanup, drops, collection, and clear reward are visible.",
	},
	{
		"id": "ui_overlap",
		"label": "No UI overlap",
		"evidence": "Viewer, debug panels, hitbox HUD, and checklist stay within safe layout.",
	},
	{
		"id": "boss_route_return",
		"label": "Boss route return",
		"evidence": "Boss entry, return path, and next-room unlock are manually confirmed.",
	},
]
const P0_PLAYTEST_FEEDBACK_RESULT_OPTIONS: Array[Dictionary] = [
	{
		"id": "completed",
		"label": "Done",
	},
	{
		"id": "partial",
		"label": "Partial",
	},
	{
		"id": "blocked",
		"label": "Blocked",
	},
]
const P0_PLAYTEST_FEEDBACK_SEVERITY_OPTIONS: Array[Dictionary] = [
	{
		"id": "low",
		"label": "Low",
	},
	{
		"id": "medium",
		"label": "Medium",
	},
	{
		"id": "high",
		"label": "High",
	},
]

@export var initial_room_id: String = "p0_enemy_spawn_test"
@export var room_registry_path: String = "res://Data/Rooms/p0_room_registry.json"
@export var room_progress_save_path: String = "user://p0_room_progress.json"
@export var playtest_report_export_path: String = "user://p0_playtest_report.json"
@export var playtest_acceptance_package_export_path: String = "user://p0_playtest_acceptance_package.json"
@export var playtest_acceptance_index_export_path: String = "user://p0_playtest_acceptance_index.md"
@export var playtest_acceptance_history_export_path: String = "user://p0_playtest_acceptance_history.json"
@export var playtest_acceptance_archive_root_path: String = "user://p0_acceptance_archives"
@export var p0_playtest_handoff_export_path: String = "user://p0_playtest_handoff.md"
@export var p0_playtest_feedback_export_path: String = "user://p0_playtest_feedback.json"
@export var playtest_route_export_path: String = "user://p0_playtest_route_record.json"
@export var playtest_combat_recap_export_path: String = "user://p0_playtest_combat_recap.json"
@export var playtest_combat_recap_markdown_export_path: String = "user://p0_playtest_combat_recap.md"
@export var autosave_room_progress: bool = true
@export var transition_fade_target_alpha: float = 0.82

var current_room: Node
var current_room_id: String = ""
var previous_room_id: String = ""
var transition_count: int = 0
var last_error: String = ""
var is_transitioning: bool = false
var pending_room_id: String = ""
var pending_entry_spawn_id: String = ""
var last_entry_spawn_id: String = "default"
var transition_reason: String = ""
var fade_alpha: float = 0.0
var room_registry_loaded: bool = false
var room_registry_error: String = ""
var auto_save_count: int = 0
var manual_save_count: int = 0
var manual_load_count: int = 0
var last_save_status: String = "READY"
var last_save_reason: String = "initial"
var last_save_path: String = ""
var pause_menu_open: bool = false
var runtime_shell_status: String = "READY"
var debug_hud_expanded: bool = true
var playtest_guide_open: bool = true
var playtest_goals_visible: bool = true
var playtest_restart_count: int = 0
var playtest_shell_status: String = "READY"
var formal_playtest_mode_enabled: bool = false
var formal_playtest_run_active: bool = false
var formal_playtest_restart_count: int = 0
var formal_playtest_status_text: String = "FORMAL DISABLED"
var formal_playtest_evidence_status_text: String = "EVIDENCE DISABLED"
var playtest_player_hit_count: int = 0
var playtest_player_death_count: int = 0
var playtest_last_damage_taken: int = 0
var playtest_report_export_count: int = 0
var playtest_acceptance_package_export_count: int = 0
var playtest_acceptance_package_status_text: String = "READY"
var playtest_acceptance_screenshot_capture_count: int = 0
var playtest_acceptance_screenshot_records: Array[Dictionary] = []
var playtest_acceptance_index_export_count: int = 0
var playtest_acceptance_index_status_text: String = "READY"
var playtest_acceptance_evidence_check_state: Dictionary = {}
var playtest_acceptance_history_export_count: int = 0
var playtest_acceptance_history_status_text: String = "READY"
var playtest_acceptance_history_records: Array[Dictionary] = []
var p0_playtest_handoff_export_count: int = 0
var p0_playtest_handoff_status_text: String = "HANDOFF PENDING"
var p0_playtest_feedback_export_count: int = 0
var p0_playtest_feedback_status_text: String = "FEEDBACK EMPTY"
var p0_playtest_feedback_records: Array[Dictionary] = []
var p0_playtest_feedback_form_status_text: String = "FEEDBACK EMPTY"
var p0_feedback_tuning_action_checked: Dictionary = {}
var playtest_acceptance_autorun_count: int = 0
var playtest_acceptance_autorun_state: Dictionary = {}
var playtest_acceptance_repair_state: Dictionary = {}
var playtest_acceptance_archive_export_count: int = 0
var playtest_acceptance_archive_status_text: String = "READY"
var playtest_acceptance_archive_state: Dictionary = {}
var playtest_guidance_evidence_records: Dictionary = {}
var p0_manual_checklist_checked: Dictionary = {}
var p0_final_review_reviewer: String = ""
var p0_final_review_notes: String = ""
var p0_final_review_signed_at_msec: int = 0
var playtest_route_export_count: int = 0
var playtest_route_status_text: String = "READY"
var playtest_latest_route_record: Dictionary = {}
var playtest_combat_recap_export_count: int = 0
var playtest_combat_recap_status_text: String = "READY"
var playtest_latest_combat_recap_record: Dictionary = {}
var playtest_acceptance_viewer_open: bool = false
var playtest_combat_segment_viewer_open: bool = false
var runtime_ui_viewport_size: Vector2 = UI_BASE_VIEWPORT_SIZE

var _room_root: Node2D
var _transition_fade_layer: CanvasLayer
var _transition_fade_overlay: ColorRect
var _debug_hud_layer: CanvasLayer
var _debug_hud_toggle_button: Button
var _playtest_shell_layer: CanvasLayer
var _playtest_toolbar: Panel
var _playtest_guide_panel: Panel
var _playtest_goals_panel: Panel
var _playtest_status_label: Label
var _playtest_goals_text_label: Label
var _playtest_guide_button: Button
var _playtest_start_button: Button
var _playtest_restart_button: Button
var _playtest_goals_button: Button
var _playtest_export_button: Button
var _playtest_acceptance_package_button: Button
var _playtest_acceptance_viewer_button: Button
var _playtest_formal_mode_button: Button
var _playtest_acceptance_viewer_panel: Panel
var _playtest_acceptance_viewer_summary_label: Label
var _playtest_acceptance_artifacts_label: Label
var _playtest_acceptance_evidence_check_button: Button
var _playtest_acceptance_repair_button: Button
var _playtest_manual_checklist_panel: Panel
var _playtest_manual_checklist_summary_label: Label
var _playtest_manual_checklist_checkboxes: Dictionary = {}
var _updating_manual_checklist_ui: bool = false
var _playtest_final_review_status_label: Label
var _playtest_final_review_reviewer_input: LineEdit
var _playtest_final_review_notes_input: LineEdit
var _playtest_final_review_sign_button: Button
var _playtest_final_review_clear_button: Button
var _playtest_feedback_panel: Panel
var _playtest_feedback_status_label: Label
var _playtest_feedback_tester_input: LineEdit
var _playtest_feedback_result_option: OptionButton
var _playtest_feedback_severity_option: OptionButton
var _playtest_feedback_stuck_point_input: LineEdit
var _playtest_feedback_combat_feel_input: LineEdit
var _playtest_feedback_bug_steps_input: LineEdit
var _playtest_feedback_save_button: Button
var _playtest_feedback_tuning_actions_panel: Panel
var _playtest_feedback_tuning_actions_summary_label: Label
var _playtest_feedback_tuning_action_checkboxes: Dictionary = {}
var _playtest_feedback_tuning_action_buttons: Dictionary = {}
var _updating_feedback_tuning_actions_ui: bool = false
var _playtest_combat_segment_viewer_button: Button
var _playtest_run_acceptance_button: Button
var _playtest_combat_segment_viewer_panel: Panel
var _playtest_combat_segment_viewer_summary_label: Label
var _pause_layer: CanvasLayer
var _pause_panel: Panel
var _pause_status_label: Label
var _pause_resume_button: Button
var _pause_save_button: Button
var _pause_load_button: Button
var _pause_restart_room_button: Button
var _formal_playtest_layer: CanvasLayer
var _formal_playtest_panel: Panel
var _formal_playtest_status_label: Label
var _formal_playtest_restart_button: Button
var _formal_playtest_export_button: Button
var _formal_playtest_developer_button: Button
var _save_debug_layer: CanvasLayer
var _save_debug_panel: Panel
var _save_status_label: Label
var _autosave_status_label: Label
var _save_progress_button: Button
var _load_progress_button: Button
var _room_scenes: Dictionary = {}
var _room_connections: Dictionary = {}
var _room_progress: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_room_registry()

	_room_root = get_node_or_null("CurrentRoomRoot") as Node2D
	if _room_root == null:
		_room_root = Node2D.new()
		_room_root.name = "CurrentRoomRoot"
		add_child(_room_root)

	_ensure_transition_overlay()
	_set_fade_alpha(0.0)
	_build_save_debug_hud()
	_build_debug_hud_toggle()
	_build_playtest_shell()
	_build_formal_playtest_overlay()
	_build_pause_menu()
	_load_room(initial_room_id, false, "initial_load", "default")
	apply_runtime_ui_layout(_get_viewport_size_for_layout())
	_update_save_debug_hud()
	_update_debug_hud_visibility()
	_update_playtest_shell()
	_update_pause_menu()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(INPUT_PAUSE):
		toggle_pause_menu()


func _exit_tree() -> void:
	if get_tree() != null and get_tree().paused:
		get_tree().paused = false


func get_current_room() -> Node:
	return current_room


func get_playtest_guidance_evidence_state() -> Dictionary:
	_capture_current_room_guidance_evidence()
	return _build_playtest_guidance_evidence_state()


func get_p0_acceptance_walkthrough_state() -> Dictionary:
	_capture_current_room_guidance_evidence()
	return _build_p0_acceptance_walkthrough_state()


func get_available_room_ids() -> Array[String]:
	var room_ids: Array[String] = []
	for room_id: Variant in _room_scenes.keys():
		room_ids.append(String(room_id))
	room_ids.sort()
	return room_ids


func get_transition_state() -> Dictionary:
	return {
		"current_room_id": current_room_id,
		"previous_room_id": previous_room_id,
		"transition_count": transition_count,
		"last_error": last_error,
		"available_room_ids": get_available_room_ids(),
		"is_transitioning": is_transitioning,
		"pending_room_id": pending_room_id,
		"pending_entry_spawn_id": pending_entry_spawn_id,
		"last_entry_spawn_id": last_entry_spawn_id,
		"transition_reason": transition_reason,
		"fade_alpha": fade_alpha,
	}


func get_room_connection_state() -> Dictionary:
	return {
		"registry_loaded": room_registry_loaded,
		"registry_path": room_registry_path,
		"registry_error": room_registry_error,
		"room_ids": get_available_room_ids(),
		"connection_count": _count_room_connections(),
		"connections": _room_connections.duplicate(true),
		"start_to_target_spawn_id": _get_entry_spawn_id_for_route("p0_enemy_spawn_test", "p0_next_room_stub"),
		"target_to_start_spawn_id": _get_entry_spawn_id_for_route("p0_next_room_stub", "p0_enemy_spawn_test"),
	}


func get_room_registry_validation_state() -> Dictionary:
	var missing_scene_paths: Array[String] = _find_missing_room_scene_paths()
	var unknown_connection_rooms: Array[String] = _find_unknown_connection_rooms()
	var missing_target_spawn_ids: Array[String] = _find_missing_target_spawn_ids()
	var registry_ok: bool = room_registry_loaded and room_registry_error.is_empty()
	return {
		"is_valid": registry_ok and missing_scene_paths.is_empty() and unknown_connection_rooms.is_empty() and missing_target_spawn_ids.is_empty(),
		"registry_loaded": room_registry_loaded,
		"registry_error": room_registry_error,
		"room_count": _room_scenes.size(),
		"connection_count": _count_room_connections(),
		"missing_scene_paths": missing_scene_paths,
		"unknown_connection_rooms": unknown_connection_rooms,
		"missing_target_spawn_ids": missing_target_spawn_ids,
	}


func get_room_progress_state() -> Dictionary:
	return {
		"saved_room_count": _room_progress.size(),
		"rooms": _room_progress.duplicate(true),
	}


func get_room_progress_save_path() -> String:
	return room_progress_save_path


func get_runtime_shell_state() -> Dictionary:
	return {
		"pause_menu_open": pause_menu_open,
		"tree_paused": get_tree().paused if get_tree() != null else false,
		"current_room_id": current_room_id,
		"has_current_room": current_room != null and is_instance_valid(current_room),
		"runtime_shell_status": runtime_shell_status,
	}


func apply_runtime_ui_layout(viewport_size: Vector2 = Vector2.ZERO) -> Dictionary:
	runtime_ui_viewport_size = _sanitize_runtime_ui_viewport_size(viewport_size)
	_apply_manager_runtime_ui_layout()
	if current_room != null and is_instance_valid(current_room) and current_room.has_method("apply_runtime_ui_layout"):
		current_room.call("apply_runtime_ui_layout", runtime_ui_viewport_size)
	_update_playtest_shell()
	_update_pause_menu()
	_update_debug_hud_visibility()
	_update_save_debug_hud()
	return get_runtime_ui_layout_state()


func get_runtime_ui_layout_state() -> Dictionary:
	var top_level_rects: Dictionary = _collect_manager_runtime_ui_rects()
	var room_state: Dictionary = _get_current_room_runtime_ui_layout_state()
	var room_rects: Dictionary = room_state.get("top_level_rects", {}) as Dictionary
	for room_rect_key: Variant in room_rects.keys():
		top_level_rects["room_%s" % String(room_rect_key)] = room_rects[room_rect_key]

	var violations: Array[String] = _find_runtime_ui_layout_violations(top_level_rects, runtime_ui_viewport_size)
	return {
		"viewport_size": runtime_ui_viewport_size,
		"top_level_rects": top_level_rects,
		"room_state": room_state,
		"violations": violations,
		"is_valid": violations.is_empty(),
		"debug_rect_count": _count_debug_runtime_ui_rects(top_level_rects),
	}


func set_pause_menu_open(open: bool) -> bool:
	pause_menu_open = open
	if get_tree() != null:
		get_tree().paused = pause_menu_open
	runtime_shell_status = "PAUSED" if pause_menu_open else "RUNNING"
	_update_pause_menu()
	return pause_menu_open


func toggle_pause_menu() -> bool:
	return set_pause_menu_open(not pause_menu_open)


func get_playtest_shell_state() -> Dictionary:
	return {
		"guide_open": playtest_guide_open,
		"goals_visible": playtest_goals_visible,
		"toolbar_visible": _playtest_toolbar != null and _playtest_toolbar.visible,
		"guide_panel_visible": _playtest_guide_panel != null and _playtest_guide_panel.visible,
		"goals_panel_visible": _playtest_goals_panel != null and _playtest_goals_panel.visible,
		"feedback_tuning_actions_panel_visible": _playtest_feedback_tuning_actions_panel != null and _playtest_feedback_tuning_actions_panel.visible,
		"feedback_panel_visible": _playtest_feedback_panel != null and _playtest_feedback_panel.visible,
		"combat_segment_viewer_open": playtest_combat_segment_viewer_open,
		"combat_segment_viewer_panel_visible": _playtest_combat_segment_viewer_panel != null and _playtest_combat_segment_viewer_panel.visible,
		"restart_count": playtest_restart_count,
		"status_text": playtest_shell_status,
		"current_room_id": current_room_id,
		"pause_menu_open": pause_menu_open,
		"tree_paused": get_tree().paused if get_tree() != null else false,
	}


func get_formal_playtest_mode_state() -> Dictionary:
	_update_formal_playtest_completion_state()
	var walkthrough_state: Dictionary = get_p0_acceptance_walkthrough_state()
	return {
		"schema_version": 1,
		"enabled": formal_playtest_mode_enabled,
		"run_active": formal_playtest_run_active,
		"restart_count": formal_playtest_restart_count,
		"status_text": formal_playtest_status_text,
		"evidence_status_text": formal_playtest_evidence_status_text,
		"current_room_id": current_room_id,
		"walkthrough_status": String(walkthrough_state.get("status_text", "WALKTHROUGH IN PROGRESS")),
		"walkthrough_complete_step_count": int(walkthrough_state.get("complete_step_count", 0)),
		"walkthrough_step_count": int(walkthrough_state.get("step_count", 0)),
		"developer_toolbar_visible": _playtest_toolbar != null and _playtest_toolbar.visible,
		"formal_overlay_visible": _formal_playtest_panel != null and _formal_playtest_panel.visible,
		"formal_export_button_visible": _formal_playtest_export_button != null and _formal_playtest_export_button.visible,
		"formal_export_button_disabled": _formal_playtest_export_button == null or _formal_playtest_export_button.disabled,
		"player_hud_visible": _current_room_player_hud_visible(),
		"debug_hidden": _debug_hud_is_hidden_for_formal_mode(),
	}


func get_formal_playtest_acceptance_state() -> Dictionary:
	var runtime_state: Dictionary = get_formal_playtest_mode_state()
	var status_text: String = String(runtime_state.get("status_text", "FORMAL DISABLED"))
	var walkthrough_status: String = String(runtime_state.get("walkthrough_status", "WALKTHROUGH IN PROGRESS"))
	var complete_step_count: int = int(runtime_state.get("walkthrough_complete_step_count", 0))
	var step_count: int = int(runtime_state.get("walkthrough_step_count", 0))
	var restart_count: int = int(runtime_state.get("restart_count", 0))
	var room_id: String = String(runtime_state.get("current_room_id", current_room_id))
	var formal_complete: bool = status_text == "FORMAL COMPLETE"
	var summary_text: String = "%s | walkthrough %d/%d | restarts %d | room %s" % [
		status_text,
		complete_step_count,
		step_count,
		restart_count,
		room_id,
	]
	return {
		"schema_version": 1,
		"evidence_type": "p0_formal_playtest",
		"enabled": bool(runtime_state.get("enabled", false)),
		"run_active": bool(runtime_state.get("run_active", false)),
		"formal_complete": formal_complete,
		"restart_count": restart_count,
		"status_text": status_text,
		"evidence_status_text": String(runtime_state.get("evidence_status_text", "EVIDENCE DISABLED")),
		"current_room_id": room_id,
		"walkthrough_status": walkthrough_status,
		"walkthrough_complete_step_count": complete_step_count,
		"walkthrough_step_count": step_count,
		"developer_toolbar_visible": bool(runtime_state.get("developer_toolbar_visible", false)),
		"formal_overlay_visible": bool(runtime_state.get("formal_overlay_visible", false)),
		"player_hud_visible": bool(runtime_state.get("player_hud_visible", false)),
		"debug_hidden": bool(runtime_state.get("debug_hidden", false)),
		"summary_text": summary_text,
	}


func set_formal_playtest_mode_enabled(enabled: bool) -> bool:
	formal_playtest_mode_enabled = enabled
	if formal_playtest_mode_enabled:
		formal_playtest_status_text = "FORMAL READY"
		formal_playtest_evidence_status_text = "EVIDENCE LOCKED"
		formal_playtest_run_active = false
		playtest_guide_open = false
		playtest_goals_visible = false
		playtest_acceptance_viewer_open = false
		playtest_combat_segment_viewer_open = false
		playtest_shell_status = formal_playtest_status_text
	else:
		formal_playtest_status_text = "FORMAL DISABLED"
		formal_playtest_evidence_status_text = "EVIDENCE DISABLED"
		formal_playtest_run_active = false
		playtest_goals_visible = true
		playtest_guide_open = false
		playtest_shell_status = "READY"
	set_pause_menu_open(false)
	_update_debug_hud_visibility()
	_update_playtest_shell()
	_update_formal_playtest_overlay()
	_apply_manager_runtime_ui_layout()
	return formal_playtest_mode_enabled


func start_formal_playtest_run() -> bool:
	if not formal_playtest_mode_enabled:
		set_formal_playtest_mode_enabled(true)
	formal_playtest_run_active = true
	formal_playtest_status_text = "FORMAL RUNNING"
	formal_playtest_evidence_status_text = "EVIDENCE LOCKED"
	playtest_guide_open = false
	playtest_goals_visible = false
	playtest_acceptance_viewer_open = false
	playtest_combat_segment_viewer_open = false
	playtest_shell_status = formal_playtest_status_text
	runtime_shell_status = "RUNNING"
	_update_playtest_shell()
	_update_formal_playtest_overlay()
	_update_pause_menu()
	return true


func restart_formal_playtest_run() -> bool:
	if not formal_playtest_mode_enabled:
		set_formal_playtest_mode_enabled(true)
	var restarted: bool = restart_playtest_run()
	if restarted:
		formal_playtest_restart_count += 1
		formal_playtest_run_active = true
		formal_playtest_status_text = "FORMAL RESTARTED"
		formal_playtest_evidence_status_text = "EVIDENCE LOCKED"
		playtest_guide_open = false
		playtest_goals_visible = false
		playtest_acceptance_viewer_open = false
		playtest_combat_segment_viewer_open = false
		playtest_shell_status = formal_playtest_status_text
	else:
		formal_playtest_status_text = "FORMAL RESTART FAILED"
		formal_playtest_evidence_status_text = "EVIDENCE LOCKED"
		playtest_shell_status = formal_playtest_status_text
	_update_debug_hud_visibility()
	_update_playtest_shell()
	_update_formal_playtest_overlay()
	_apply_manager_runtime_ui_layout()
	return restarted


func _update_formal_playtest_completion_state() -> void:
	if not formal_playtest_mode_enabled or not formal_playtest_run_active:
		return
	if current_room_id != P0_WALKTHROUGH_START_ROOM_ID or previous_room_id != P0_WALKTHROUGH_BOSS_ROOM_ID:
		return
	var walkthrough_state: Dictionary = get_p0_acceptance_walkthrough_state()
	if String(walkthrough_state.get("status_text", "WALKTHROUGH IN PROGRESS")) != "WALKTHROUGH READY":
		return
	formal_playtest_run_active = false
	formal_playtest_status_text = "FORMAL COMPLETE"
	formal_playtest_evidence_status_text = "EVIDENCE READY"
	playtest_shell_status = formal_playtest_status_text
	_update_formal_playtest_overlay()


func get_playtest_report_export_path() -> String:
	return playtest_report_export_path


func get_playtest_acceptance_package_export_path() -> String:
	return playtest_acceptance_package_export_path


func get_playtest_acceptance_index_export_path() -> String:
	return playtest_acceptance_index_export_path


func get_playtest_acceptance_history_export_path() -> String:
	return playtest_acceptance_history_export_path


func get_p0_playtest_handoff_export_path() -> String:
	return p0_playtest_handoff_export_path


func get_p0_playtest_feedback_export_path() -> String:
	return p0_playtest_feedback_export_path


func get_playtest_route_export_path() -> String:
	return playtest_route_export_path


func get_playtest_acceptance_package_state() -> Dictionary:
	return {
		"export_path": playtest_acceptance_package_export_path,
		"export_count": playtest_acceptance_package_export_count,
		"status_text": playtest_acceptance_package_status_text,
		"screenshot_placeholders": _build_screenshot_placeholder_records(),
		"screenshot_evidence": playtest_acceptance_screenshot_records.duplicate(true),
		"referenced_reports": _build_acceptance_referenced_reports(),
	}


func get_playtest_acceptance_index_state() -> Dictionary:
	return {
		"export_path": playtest_acceptance_index_export_path,
		"export_count": playtest_acceptance_index_export_count,
		"status_text": playtest_acceptance_index_status_text,
	}


func get_p0_playtest_handoff_state() -> Dictionary:
	var package: Dictionary = _read_json_dictionary_file(playtest_acceptance_package_export_path)
	if not package.is_empty():
		var packaged_handoff: Dictionary = package.get("playtest_handoff", {}) as Dictionary
		if not packaged_handoff.is_empty():
			return _with_p0_playtest_handoff_file_status(packaged_handoff.duplicate(true), String(packaged_handoff.get("status_text", p0_playtest_handoff_status_text)))
	var state: Dictionary = _build_p0_playtest_handoff_state_from_package(package)
	return _with_p0_playtest_handoff_file_status(state, "HANDOFF EXPORTED" if FileAccess.file_exists(p0_playtest_handoff_export_path) else "HANDOFF PENDING")


func get_p0_playtest_feedback_state() -> Dictionary:
	if p0_playtest_feedback_records.is_empty() and FileAccess.file_exists(p0_playtest_feedback_export_path):
		var persisted_state: Dictionary = _read_json_dictionary_file(p0_playtest_feedback_export_path)
		if not persisted_state.is_empty():
			p0_playtest_feedback_records = _extract_p0_playtest_feedback_records(persisted_state.get("records", []) as Array)
			p0_playtest_feedback_export_count = int(persisted_state.get("export_count", p0_playtest_feedback_export_count))
			p0_playtest_feedback_status_text = String(persisted_state.get("status_text", "FEEDBACK RECORDED"))
	var state: Dictionary = _build_p0_playtest_feedback_state_from_records(p0_playtest_feedback_records, p0_playtest_feedback_status_text)
	var status_text: String = "FEEDBACK RECORDED" if p0_playtest_feedback_records.size() > 0 else "FEEDBACK EMPTY"
	return _with_p0_playtest_feedback_file_status(state, status_text)


func get_p0_playtest_feedback_form_state() -> Dictionary:
	var feedback_state: Dictionary = get_p0_playtest_feedback_state()
	return {
		"schema_version": 1,
		"panel_visible": _playtest_feedback_panel != null and _playtest_feedback_panel.visible,
		"status_text": p0_playtest_feedback_form_status_text,
		"feedback_status_text": String(feedback_state.get("status_text", "FEEDBACK EMPTY")),
		"record_count": int(feedback_state.get("record_count", 0)),
		"tester": _playtest_feedback_tester_input.text if _playtest_feedback_tester_input != null else "",
		"completion_result": _get_selected_option_metadata(_playtest_feedback_result_option, "completed"),
		"severity": _get_selected_option_metadata(_playtest_feedback_severity_option, "low"),
		"stuck_point": _playtest_feedback_stuck_point_input.text if _playtest_feedback_stuck_point_input != null else "",
		"combat_feel": _playtest_feedback_combat_feel_input.text if _playtest_feedback_combat_feel_input != null else "",
		"bug_steps": _playtest_feedback_bug_steps_input.text if _playtest_feedback_bug_steps_input != null else "",
		"summary_text": String(feedback_state.get("summary_text", "FEEDBACK EMPTY | records 0")),
	}


func get_p0_playtest_feedback_analysis_state() -> Dictionary:
	return _build_p0_playtest_feedback_analysis_state(get_p0_playtest_feedback_state())


func get_p0_feedback_tuning_actions_state() -> Dictionary:
	var feedback_state: Dictionary = get_p0_playtest_feedback_state()
	var analysis_state: Dictionary = _build_p0_playtest_feedback_analysis_state(feedback_state)
	return _build_p0_feedback_tuning_actions_state(feedback_state, analysis_state)


func set_p0_feedback_tuning_action_checked(action_id: String, checked: bool) -> bool:
	var action_state: Dictionary = get_p0_feedback_tuning_actions_state()
	if not _p0_feedback_tuning_action_state_has_id(action_state, action_id):
		return false
	p0_feedback_tuning_action_checked[action_id] = checked
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	_persist_p0_feedback_tuning_actions_state(get_p0_feedback_tuning_actions_state())
	return true


func apply_p0_feedback_tuning_action(action_id: String) -> Dictionary:
	var action_state: Dictionary = get_p0_feedback_tuning_actions_state()
	var action: Dictionary = _get_p0_feedback_tuning_action_from_state(action_state, action_id)
	if action.is_empty():
		return {
			"applied": false,
			"action_id": action_id,
			"status_text": "ACTION MISSING",
			"reason": "unknown_action",
		}

	var operation: String = String(action.get("quick_action_operation", "")).strip_edges()
	if operation != "apply_combat_tuning_preset":
		return {
			"applied": false,
			"action_id": action_id,
			"operation": operation,
			"status_text": "NO QUICK ACTION",
			"reason": "unsupported_operation",
		}

	var preset_id: String = String(action.get("quick_action_preset_id", "")).strip_edges()
	if preset_id.is_empty() or current_room == null or not is_instance_valid(current_room) or not current_room.has_method("apply_combat_tuning_preset"):
		return {
			"applied": false,
			"action_id": action_id,
			"operation": operation,
			"preset_id": preset_id,
			"status_text": "QUICK ACTION UNAVAILABLE",
			"reason": "missing_room_preset_api",
		}

	var applied: bool = bool(current_room.call("apply_combat_tuning_preset", preset_id))
	if applied:
		p0_feedback_tuning_action_checked[action_id] = true
		_persist_p0_feedback_tuning_actions_state(get_p0_feedback_tuning_actions_state())
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	return {
		"applied": applied,
		"action_id": action_id,
		"operation": operation,
		"preset_id": preset_id,
		"status_text": "QUICK ACTION APPLIED" if applied else "QUICK ACTION FAILED",
		"combat_tuning": _get_current_room_runtime_combat_tuning_state(),
	}


func reset_p0_feedback_tuning_actions() -> bool:
	p0_feedback_tuning_action_checked.clear()
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	_persist_p0_feedback_tuning_actions_state(get_p0_feedback_tuning_actions_state())
	return true


func record_p0_playtest_feedback(feedback: Dictionary) -> Dictionary:
	var records: Array[Dictionary] = _extract_p0_playtest_feedback_records((get_p0_playtest_feedback_state().get("records", []) as Array))
	var record: Dictionary = _normalize_p0_playtest_feedback_record(feedback)
	records.append(record)
	while records.size() > 20:
		records.remove_at(0)
	p0_playtest_feedback_records = records
	p0_playtest_feedback_status_text = "FEEDBACK RECORDED"
	var state: Dictionary = _build_p0_playtest_feedback_state_from_records(records, p0_playtest_feedback_status_text)
	state = _write_p0_playtest_feedback_state_file(state)
	_persist_p0_playtest_feedback_state(state)
	_update_playtest_shell()
	return state


func get_playtest_acceptance_evidence_check_state() -> Dictionary:
	if playtest_acceptance_evidence_check_state.is_empty():
		return _build_default_acceptance_evidence_check_state()
	return playtest_acceptance_evidence_check_state.duplicate(true)


func run_playtest_acceptance_evidence_check(persist_diagnosis: bool = true) -> Dictionary:
	playtest_acceptance_evidence_check_state = _build_playtest_acceptance_evidence_check_state()
	if persist_diagnosis:
		_persist_playtest_acceptance_failure_diagnosis()
	return playtest_acceptance_evidence_check_state.duplicate(true)


func get_playtest_acceptance_repair_state() -> Dictionary:
	if playtest_acceptance_repair_state.is_empty():
		return _build_default_playtest_acceptance_repair_state()
	return playtest_acceptance_repair_state.duplicate(true)


func repair_playtest_acceptance_evidence() -> Dictionary:
	playtest_acceptance_repair_state = _build_default_playtest_acceptance_repair_state()
	playtest_acceptance_repair_state["status_text"] = "REPAIR RUNNING"
	playtest_acceptance_repair_state["running"] = true
	playtest_shell_status = "REPAIR RUNNING"
	_update_playtest_shell()

	var package_exported: bool = export_playtest_acceptance_package()
	var evidence_check: Dictionary = get_playtest_acceptance_evidence_check_state()
	var failure_diagnosis: Dictionary = get_playtest_acceptance_failure_diagnosis_state()
	var errors: Array[String] = []
	if not package_exported:
		errors.append("package export failed")
	if not bool(evidence_check.get("is_valid", false)):
		errors.append("evidence check failed")
	if bool(failure_diagnosis.get("has_failures", false)):
		errors.append("failure diagnosis still requires action")

	var passed: bool = package_exported and errors.is_empty() and not bool(failure_diagnosis.get("has_failures", false))
	playtest_acceptance_repair_state = {
		"schema_version": 1,
		"status_text": "REPAIR PASS" if passed else "REPAIR FAIL",
		"running": false,
		"package_exported": package_exported,
		"evidence_valid": bool(evidence_check.get("is_valid", false)),
		"failure_diagnosis": failure_diagnosis.duplicate(true),
		"errors": errors,
		"repaired_at_msec": Time.get_ticks_msec(),
		"summary_text": "%s | Diagnosis %s" % [
			"REPAIR PASS" if passed else "REPAIR FAIL",
			String(failure_diagnosis.get("status_text", "DIAGNOSIS ACTION REQUIRED")),
		],
	}
	if package_exported and not _persist_playtest_acceptance_repair_state(playtest_acceptance_repair_state):
		var persistence_errors: Array = playtest_acceptance_repair_state.get("errors", []) as Array
		persistence_errors.append("repair persistence failed")
		playtest_acceptance_repair_state["errors"] = persistence_errors
		playtest_acceptance_repair_state["status_text"] = "REPAIR FAIL"
	playtest_acceptance_viewer_open = true
	playtest_shell_status = String(playtest_acceptance_repair_state.get("status_text", "REPAIR FAIL"))
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	return playtest_acceptance_repair_state.duplicate(true)


func get_playtest_acceptance_archive_state() -> Dictionary:
	if playtest_acceptance_archive_state.is_empty():
		return _build_default_playtest_acceptance_archive_state()
	return playtest_acceptance_archive_state.duplicate(true)


func export_playtest_acceptance_archive() -> Dictionary:
	playtest_acceptance_archive_status_text = "ARCHIVE EXPORTING"
	playtest_shell_status = playtest_acceptance_archive_status_text
	_update_playtest_shell()

	var errors: Array[String] = []
	var artifacts_state: Dictionary = get_playtest_acceptance_artifacts_state()
	if not bool(artifacts_state.get("all_ready", false)):
		if not export_playtest_acceptance_package():
			errors.append("package export failed")
		artifacts_state = get_playtest_acceptance_artifacts_state()

	var archive_id: String = "archive_%03d" % (playtest_acceptance_archive_export_count + 1)
	var archive_dir: String = _join_resource_path(playtest_acceptance_archive_root_path, archive_id)
	var manifest_path: String = _join_resource_path(archive_dir, "archive_manifest.json")
	if not _ensure_resource_directory(archive_dir):
		errors.append("archive directory create failed")

	var archive_artifacts: Array[Dictionary] = []
	var copied_count: int = 0
	var source_artifacts: Array = artifacts_state.get("artifacts", []) as Array
	for artifact_value: Variant in source_artifacts:
		if not artifact_value is Dictionary:
			continue
		var source_artifact: Dictionary = artifact_value as Dictionary
		var source_path: String = String(source_artifact.get("path", ""))
		var target_path: String = _join_resource_path(archive_dir, _archive_file_name_for_artifact(source_artifact))
		var copied: bool = false
		if bool(source_artifact.get("file_exists", false)) and int(source_artifact.get("size_bytes", 0)) > 0:
			copied = _copy_resource_file(source_path, target_path)
		if copied:
			copied_count += 1
		else:
			errors.append("archive copy failed %s" % source_path)
		archive_artifacts.append({
			"id": String(source_artifact.get("id", "")),
			"label": String(source_artifact.get("label", "")),
			"source_path": source_path,
			"target_path": target_path,
			"absolute_target_path": ProjectSettings.globalize_path(target_path),
			"copied": copied,
			"size_bytes": _get_file_size_bytes(target_path) if copied else 0,
		})

	var passed: bool = errors.is_empty() and copied_count == source_artifacts.size()
	var archive_state: Dictionary = {
		"schema_version": 1,
		"archive_type": "p0_playtest_acceptance_archive",
		"status_text": "ARCHIVE EXPORTED" if passed else "ARCHIVE FAILED",
		"archive_id": archive_id,
		"archive_dir": archive_dir,
		"manifest_path": manifest_path,
		"export_count": playtest_acceptance_archive_export_count + (1 if passed else 0),
		"source_artifact_count": source_artifacts.size(),
		"copied_count": copied_count,
		"artifacts": archive_artifacts,
		"acceptance_gate": get_p0_acceptance_gate_state(),
		"failure_diagnosis": get_playtest_acceptance_failure_diagnosis_state(),
		"repair": get_playtest_acceptance_repair_state(),
		"errors": errors,
		"exported_at_msec": Time.get_ticks_msec(),
	}
	archive_state["summary_text"] = "%s | %d/%d | %s" % [
		String(archive_state.get("status_text", "ARCHIVE FAILED")),
		copied_count,
		source_artifacts.size(),
		archive_dir,
	]
	if not _write_json_dictionary_file(manifest_path, archive_state):
		errors.append("archive manifest write failed")
		archive_state["errors"] = errors
		archive_state["status_text"] = "ARCHIVE FAILED"
		archive_state["summary_text"] = "ARCHIVE FAILED | %d/%d | %s" % [copied_count, source_artifacts.size(), archive_dir]
	if String(archive_state.get("status_text", "")) == "ARCHIVE EXPORTED":
		playtest_acceptance_archive_export_count += 1
	playtest_acceptance_archive_status_text = String(archive_state.get("status_text", "ARCHIVE FAILED"))
	playtest_acceptance_archive_state = archive_state.duplicate(true)
	_persist_playtest_acceptance_archive_state(playtest_acceptance_archive_state)
	playtest_acceptance_viewer_open = true
	playtest_shell_status = playtest_acceptance_archive_status_text
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	return playtest_acceptance_archive_state.duplicate(true)


func get_p0_acceptance_gate_state() -> Dictionary:
	var recap_record: Dictionary = playtest_latest_combat_recap_record.duplicate(true)
	if recap_record.is_empty():
		recap_record = _build_playtest_combat_recap_record()
	return _build_p0_acceptance_gate_state(
		_build_playtest_route_record(),
		recap_record,
		get_playtest_acceptance_evidence_check_state(),
		playtest_acceptance_screenshot_records
	)


func get_p0_release_checklist_state() -> Dictionary:
	var exported_package: Dictionary = _read_json_dictionary_file(playtest_acceptance_package_export_path)
	if not exported_package.is_empty():
		var exported_checklist: Dictionary = exported_package.get("release_checklist", {}) as Dictionary
		if not exported_checklist.is_empty():
			return exported_checklist.duplicate(true)
	var autorun_state: Dictionary = {}
	if not playtest_acceptance_autorun_state.is_empty():
		autorun_state = playtest_acceptance_autorun_state.duplicate(true)
	var snapshot: Dictionary = {
		"current_room_id": current_room_id,
		"formal_playtest": get_formal_playtest_acceptance_state(),
		"acceptance_walkthrough": get_p0_acceptance_walkthrough_state(),
		"acceptance_autorun": autorun_state,
		"acceptance_evidence_check": get_playtest_acceptance_evidence_check_state(),
		"acceptance_gate": {},
		"runtime_ui_layout_checks": {},
		"screenshot_evidence": [],
	}
	return _build_p0_release_checklist_state_from_package(snapshot)


func get_p0_acceptance_autorun_state() -> Dictionary:
	if playtest_acceptance_autorun_state.is_empty():
		return _build_default_p0_acceptance_autorun_state()
	return playtest_acceptance_autorun_state.duplicate(true)


func run_p0_acceptance_autorun() -> Dictionary:
	var running_state: Dictionary = _build_default_p0_acceptance_autorun_state()
	running_state["running"] = true
	running_state["status_text"] = "AUTORUN RUNNING"
	running_state["run_count"] = playtest_acceptance_autorun_count
	playtest_acceptance_autorun_state = running_state
	playtest_shell_status = "AUTORUN RUNNING"
	_update_playtest_shell()

	var errors: Array[String] = []
	var boss_route_state: Dictionary = {}
	_run_p0_acceptance_autorun_clear_room(errors)
	if errors.is_empty():
		boss_route_state = _run_p0_acceptance_autorun_boss_route(errors)
	var package_exported: bool = false
	if errors.is_empty():
		package_exported = export_playtest_acceptance_package()
		if not package_exported:
			errors.append("package export failed")

	var route_state: Dictionary = get_playtest_route_state()
	var gate_state: Dictionary = get_p0_acceptance_gate_state()
	var walkthrough_state: Dictionary = get_p0_acceptance_walkthrough_state()
	var walkthrough_ready: bool = String(walkthrough_state.get("status_text", "WALKTHROUGH IN PROGRESS")) == "WALKTHROUGH READY"
	if not walkthrough_ready:
		errors.append("walkthrough incomplete %d/%d" % [
			int(walkthrough_state.get("complete_step_count", 0)),
			int(walkthrough_state.get("step_count", 0)),
		])
	var gate_ready: bool = bool(gate_state.get("is_ready_for_review", false))
	if not gate_ready:
		errors.append("acceptance gate blocked")

	var combat_metrics: Dictionary = route_state.get("metrics", {}) as Dictionary
	var boss_defeated: bool = bool(boss_route_state.get("boss_defeated", false))
	var returned_start_room: bool = bool(boss_route_state.get("returned_start_room", false))
	var passed: bool = package_exported and gate_ready and walkthrough_ready and boss_defeated and returned_start_room and errors.is_empty()
	playtest_acceptance_autorun_count += 1
	playtest_acceptance_autorun_state = {
		"schema_version": 1,
		"status_text": "AUTORUN PASS" if passed else "AUTORUN FAIL",
		"running": false,
		"run_count": playtest_acceptance_autorun_count,
		"package_exported": package_exported,
		"gate_ready": gate_ready,
		"gate_status": String(gate_state.get("status_text", "P0 ACCEPTANCE BLOCKED")),
		"route_status": String(route_state.get("route_status", "in_progress")),
		"complete_step_count": int(route_state.get("complete_step_count", 0)),
		"total_step_count": int(route_state.get("total_step_count", 0)),
		"defeated_count": int(combat_metrics.get("defeated_count", 0)),
		"boss_defeated": boss_defeated,
		"returned_start_room": returned_start_room,
		"current_room_id": current_room_id,
		"walkthrough_status": String(walkthrough_state.get("status_text", "WALKTHROUGH IN PROGRESS")),
		"walkthrough_complete_step_count": int(walkthrough_state.get("complete_step_count", 0)),
		"walkthrough_step_count": int(walkthrough_state.get("step_count", 0)),
		"errors": errors.duplicate(),
		"summary_text": "%s | Route %d/%d | Boss %s | Return %s | Walkthrough %d/%d | Gate %s" % [
			"AUTORUN PASS" if passed else "AUTORUN FAIL",
			int(route_state.get("complete_step_count", 0)),
			int(route_state.get("total_step_count", 0)),
			"yes" if boss_defeated else "no",
			"yes" if returned_start_room else "no",
			int(walkthrough_state.get("complete_step_count", 0)),
			int(walkthrough_state.get("step_count", 0)),
			String(gate_state.get("status_text", "P0 ACCEPTANCE BLOCKED")),
		],
	}
	if package_exported and not _persist_p0_acceptance_autorun_state(playtest_acceptance_autorun_state):
		var persistence_errors: Array = playtest_acceptance_autorun_state.get("errors", []) as Array
		persistence_errors.append("autorun persistence failed")
		playtest_acceptance_autorun_state["errors"] = persistence_errors
		playtest_acceptance_autorun_state["status_text"] = "AUTORUN FAIL"
	playtest_acceptance_viewer_open = true
	playtest_shell_status = String(playtest_acceptance_autorun_state.get("status_text", "AUTORUN FAIL"))
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	return playtest_acceptance_autorun_state.duplicate(true)


func get_p0_manual_checklist_state() -> Dictionary:
	return _build_p0_manual_checklist_state()


func set_p0_manual_checklist_item_checked(item_id: String, checked: bool) -> bool:
	if not _is_p0_manual_checklist_item_id(item_id):
		return false
	p0_manual_checklist_checked[item_id] = checked
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	return true


func reset_p0_manual_checklist() -> bool:
	p0_manual_checklist_checked.clear()
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	return true


func get_p0_final_review_state() -> Dictionary:
	return _build_p0_final_review_state()


func sign_off_p0_final_review(reviewer: String = "LOCAL QA", notes: String = "") -> Dictionary:
	var current_state: Dictionary = _build_p0_final_review_state()
	if not bool(current_state.get("ready_to_sign_off", false)):
		_update_playtest_shell()
		return current_state
	var normalized_reviewer: String = reviewer.strip_edges()
	if normalized_reviewer.is_empty():
		normalized_reviewer = "LOCAL QA"
	p0_final_review_reviewer = normalized_reviewer
	p0_final_review_notes = notes.strip_edges()
	p0_final_review_signed_at_msec = Time.get_ticks_msec()
	var signed_state: Dictionary = _build_p0_final_review_state()
	playtest_shell_status = String(signed_state.get("status_text", "P0 FINAL REVIEW SIGNED"))
	_update_playtest_shell()
	return signed_state


func clear_p0_final_review_signoff() -> Dictionary:
	p0_final_review_reviewer = ""
	p0_final_review_notes = ""
	p0_final_review_signed_at_msec = 0
	var state: Dictionary = _build_p0_final_review_state()
	_update_playtest_shell()
	return state


func get_playtest_acceptance_history_state() -> Dictionary:
	return {
		"export_path": playtest_acceptance_history_export_path,
		"export_count": playtest_acceptance_history_export_count,
		"status_text": playtest_acceptance_history_status_text,
		"record_count": playtest_acceptance_history_records.size(),
		"history_records": playtest_acceptance_history_records.duplicate(true),
		"latest_record": _get_acceptance_history_record_at(-1),
		"previous_record": _get_acceptance_history_record_at(-2),
		"summary_text": _build_acceptance_history_summary_text(),
	}


func get_playtest_route_state() -> Dictionary:
	var route_record: Dictionary = _build_playtest_route_record()
	route_record["export_path"] = playtest_route_export_path
	route_record["export_count"] = playtest_route_export_count
	route_record["status_text"] = playtest_route_status_text
	route_record["summary_text"] = _build_playtest_route_summary_text(route_record)
	return route_record


func export_playtest_route_record() -> bool:
	var route_record: Dictionary = _build_playtest_route_record()
	var file: FileAccess = FileAccess.open(playtest_route_export_path, FileAccess.WRITE)
	if file == null:
		playtest_route_status_text = "ROUTE EXPORT FAILED"
		playtest_shell_status = playtest_route_status_text
		_update_playtest_shell()
		return false

	file.store_string(JSON.stringify(route_record, "\t"))
	playtest_latest_route_record = route_record.duplicate(true)
	playtest_route_export_count += 1
	playtest_route_status_text = "ROUTE EXPORTED"
	playtest_shell_status = playtest_route_status_text
	_update_playtest_shell()
	return true


func get_playtest_combat_recap_export_path() -> String:
	return playtest_combat_recap_export_path


func get_playtest_combat_recap_markdown_export_path() -> String:
	return playtest_combat_recap_markdown_export_path


func get_playtest_combat_timeline_state() -> Dictionary:
	var timeline_state: Dictionary = _get_aggregate_combat_timeline_state()
	var events: Array[Dictionary] = _extract_combat_timeline_events(timeline_state)
	var state: Dictionary = {
		"schema_version": 1,
		"room_id": String(timeline_state.get("room_id", current_room_id)),
		"timeline_scope": String(timeline_state.get("timeline_scope", "current_room")),
		"source_room_ids": (timeline_state.get("source_room_ids", []) as Array).duplicate(),
		"started_at_msec": int(timeline_state.get("started_at_msec", 0)),
		"event_count": events.size(),
		"events": events,
		"derived_metrics": _build_combat_timeline_metrics(events),
	}
	return state


func get_playtest_combat_recap_state() -> Dictionary:
	var recap_record: Dictionary = playtest_latest_combat_recap_record.duplicate(true)
	if recap_record.is_empty():
		recap_record = _build_playtest_combat_recap_record_with_summary()
	recap_record["export_path"] = playtest_combat_recap_export_path
	recap_record["markdown_export_path"] = playtest_combat_recap_markdown_export_path
	recap_record["export_count"] = playtest_combat_recap_export_count
	recap_record["status_text"] = playtest_combat_recap_status_text
	recap_record["summary_text"] = _build_playtest_combat_recap_summary_text(recap_record)
	return recap_record


func export_playtest_combat_recap_report() -> bool:
	var recap_record: Dictionary = _build_playtest_combat_recap_record_with_summary()
	var file: FileAccess = FileAccess.open(playtest_combat_recap_export_path, FileAccess.WRITE)
	if file == null:
		playtest_combat_recap_status_text = "RECAP EXPORT FAILED"
		playtest_shell_status = playtest_combat_recap_status_text
		_update_playtest_shell()
		return false

	file.store_string(JSON.stringify(recap_record, "\t"))
	if not _export_playtest_combat_recap_markdown(recap_record):
		playtest_combat_recap_status_text = "RECAP EXPORT FAILED"
		playtest_shell_status = playtest_combat_recap_status_text
		_update_playtest_shell()
		return false
	playtest_latest_combat_recap_record = recap_record.duplicate(true)
	playtest_combat_recap_export_count += 1
	playtest_combat_recap_status_text = "RECAP EXPORTED"
	playtest_shell_status = playtest_combat_recap_status_text
	_update_playtest_shell()
	return true


func set_playtest_acceptance_viewer_open(open: bool) -> bool:
	playtest_acceptance_viewer_open = open
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	return playtest_acceptance_viewer_open


func get_playtest_acceptance_viewer_state() -> Dictionary:
	var screenshot_paths: Array[String] = []
	for record: Dictionary in playtest_acceptance_screenshot_records:
		screenshot_paths.append(String(record.get("path", "")))
	var artifacts_state: Dictionary = get_playtest_acceptance_artifacts_state()
	var failure_diagnosis: Dictionary = get_playtest_acceptance_failure_diagnosis_state()
	var repair_state: Dictionary = get_playtest_acceptance_repair_state()
	var archive_state: Dictionary = get_playtest_acceptance_archive_state()
	var guidance_evidence: Dictionary = get_playtest_guidance_evidence_state()
	var walkthrough_state: Dictionary = get_p0_acceptance_walkthrough_state()
	var formal_playtest: Dictionary = get_formal_playtest_acceptance_state()
	var release_checklist: Dictionary = get_p0_release_checklist_state()
	var playtest_handoff: Dictionary = get_p0_playtest_handoff_state()
	var playtest_feedback: Dictionary = get_p0_playtest_feedback_state()
	var playtest_feedback_analysis: Dictionary = get_p0_playtest_feedback_analysis_state()
	var feedback_tuning_actions: Dictionary = get_p0_feedback_tuning_actions_state()
	return {
		"open": playtest_acceptance_viewer_open,
		"panel_visible": _playtest_acceptance_viewer_panel != null and _playtest_acceptance_viewer_panel.visible,
		"summary_text": _build_acceptance_viewer_summary_text(),
		"evidence_check": get_playtest_acceptance_evidence_check_state(),
		"artifacts": artifacts_state,
		"failure_diagnosis": failure_diagnosis,
		"repair": repair_state,
		"archive": archive_state,
		"guidance_evidence": guidance_evidence,
		"walkthrough": walkthrough_state,
		"formal_playtest": formal_playtest,
		"release_checklist": release_checklist,
		"playtest_handoff": playtest_handoff,
		"playtest_feedback": playtest_feedback,
		"playtest_feedback_analysis": playtest_feedback_analysis,
		"feedback_tuning_actions": feedback_tuning_actions,
		"artifacts_label_text": _build_acceptance_artifacts_label_text(artifacts_state),
		"evidence_check_button_visible": _playtest_acceptance_evidence_check_button != null and _playtest_acceptance_evidence_check_button.visible,
		"repair_button_visible": _playtest_acceptance_repair_button != null and _playtest_acceptance_repair_button.visible,
		"repair_button_disabled": _playtest_acceptance_repair_button == null or _playtest_acceptance_repair_button.disabled,
		"package_export_count": playtest_acceptance_package_export_count,
		"index_export_count": playtest_acceptance_index_export_count,
		"history_record_count": playtest_acceptance_history_records.size(),
		"screenshot_capture_count": playtest_acceptance_screenshot_capture_count,
		"screenshot_record_count": playtest_acceptance_screenshot_records.size(),
		"package_path": playtest_acceptance_package_export_path,
		"index_path": playtest_acceptance_index_export_path,
		"screenshot_paths": screenshot_paths,
	}


func get_playtest_acceptance_artifacts_state() -> Dictionary:
	return _build_playtest_acceptance_artifacts_state()


func get_playtest_acceptance_failure_diagnosis_state() -> Dictionary:
	return _build_playtest_acceptance_failure_diagnosis_state(
		get_playtest_acceptance_evidence_check_state(),
		get_playtest_acceptance_artifacts_state()
	)


func set_playtest_combat_segment_viewer_open(open: bool) -> bool:
	playtest_combat_segment_viewer_open = open
	_update_playtest_shell()
	_apply_manager_runtime_ui_layout()
	return playtest_combat_segment_viewer_open


func get_playtest_combat_segment_viewer_state() -> Dictionary:
	var recap_record: Dictionary = playtest_latest_combat_recap_record.duplicate(true)
	if recap_record.is_empty():
		recap_record = _build_playtest_combat_recap_record_with_summary()
	var timeline_segments: Array = recap_record.get("timeline_segments", []) as Array
	var segment_titles: Array[String] = []
	for segment_value: Variant in timeline_segments:
		if not segment_value is Dictionary:
			continue
		segment_titles.append(String((segment_value as Dictionary).get("segment_title", "")))
	return {
		"open": playtest_combat_segment_viewer_open,
		"panel_visible": _playtest_combat_segment_viewer_panel != null and _playtest_combat_segment_viewer_panel.visible,
		"summary_text": _build_combat_segment_viewer_summary_text(recap_record),
		"segment_count": timeline_segments.size(),
		"segment_titles": segment_titles,
		"segment_record_count": timeline_segments.size(),
	}


func get_playtest_acceptance_screenshot_state() -> Dictionary:
	return {
		"capture_count": playtest_acceptance_screenshot_capture_count,
		"records": playtest_acceptance_screenshot_records.duplicate(true),
	}


func capture_playtest_acceptance_screenshots() -> Array[Dictionary]:
	playtest_acceptance_screenshot_records = _capture_acceptance_screenshot_records()
	playtest_acceptance_screenshot_capture_count += 1
	return playtest_acceptance_screenshot_records.duplicate(true)


func export_playtest_acceptance_package() -> bool:
	var playtest_report_ok: bool = export_playtest_report()
	var combat_tuning_report_ok: bool = _export_current_room_combat_tuning_report()
	var combat_recap_report_ok: bool = export_playtest_combat_recap_report()
	var screenshot_records: Array[Dictionary] = capture_playtest_acceptance_screenshots()
	_capture_current_room_guidance_evidence()
	var package: Dictionary = _build_playtest_acceptance_package_payload(playtest_report_ok, combat_tuning_report_ok, combat_recap_report_ok, screenshot_records)
	if not _write_playtest_acceptance_package_file(package):
		playtest_acceptance_package_status_text = "PACKAGE EXPORT FAILED"
		playtest_shell_status = playtest_acceptance_package_status_text
		_update_playtest_shell()
		return false

	_write_playtest_acceptance_index_file(package)
	var evidence_check: Dictionary = run_playtest_acceptance_evidence_check(false)
	package["acceptance_evidence_check"] = evidence_check.duplicate(true)
	package["acceptance_gate"] = _build_p0_acceptance_gate_state_from_package(package, evidence_check)
	package["final_review"] = get_p0_final_review_state()
	package["release_checklist"] = _build_p0_release_checklist_state_from_package(package)
	package["playtest_handoff"] = _export_p0_playtest_handoff_from_package(package)
	if not _write_playtest_acceptance_package_file(package):
		playtest_acceptance_package_status_text = "PACKAGE EXPORT FAILED"
		playtest_shell_status = playtest_acceptance_package_status_text
		_update_playtest_shell()
		return false

	var index_ok: bool = _export_playtest_acceptance_index(package)
	var history_ok: bool = _record_playtest_acceptance_history(package, screenshot_records)
	var manifest_ok: bool = _persist_playtest_acceptance_manifest(package)
	var diagnosis_ok: bool = _persist_playtest_acceptance_failure_diagnosis(package)
	playtest_acceptance_package_export_count += 1
	playtest_acceptance_package_status_text = "PACKAGE EXPORTED"
	playtest_shell_status = playtest_acceptance_package_status_text
	_update_playtest_shell()
	return index_ok and history_ok and manifest_ok and diagnosis_ok


func get_playtest_input_hint_state() -> Dictionary:
	var actions: Dictionary = {}
	var missing_actions: Array[String] = []
	for action_key: Variant in PLAYTEST_INPUT_HINTS.keys():
		var action_name: String = String(action_key)
		var hint: Dictionary = PLAYTEST_INPUT_HINTS[action_name] as Dictionary
		var available: bool = InputMap.has_action(action_name)
		if not available:
			missing_actions.append(action_name)
		actions[action_name] = {
			"label": String(hint.get("label", action_name)),
			"binding_text": String(hint.get("binding_text", "")),
			"available": available,
		}
	return {
		"actions": actions,
		"missing_actions": missing_actions,
		"all_actions_available": missing_actions.is_empty(),
		"hint_text": _build_playtest_input_hint_text(),
	}


func get_playtest_metrics_state() -> Dictionary:
	var combat_state: Dictionary = _get_current_room_combat_loop_state()
	var respawn_state: Dictionary = _get_current_room_respawn_state()
	var exit_state: Dictionary = _get_current_room_exit_state()
	var player_state: Dictionary = _get_current_player_combat_state()
	return {
		"current_room_id": current_room_id,
		"transition_count": transition_count,
		"restart_count": playtest_restart_count,
		"status_text": playtest_shell_status,
		"guide_open": playtest_guide_open,
		"goals_visible": playtest_goals_visible,
		"enemy_count": int(combat_state.get("enemy_count", 0)),
		"defeated_count": int(combat_state.get("defeated_count", 0)),
		"pending_drop_count": int(combat_state.get("pending_drop_count", 0)),
		"clear_reward_claimed": bool(combat_state.get("clear_reward_claimed", false)),
		"player_soul": int(player_state.get("soul", combat_state.get("player_soul", 0))),
		"player_hp": int(player_state.get("hp", 0)),
		"player_is_dead": bool(player_state.get("is_dead", false)),
		"player_hit_count": playtest_player_hit_count,
		"player_death_count": playtest_player_death_count,
		"player_last_damage_taken": playtest_last_damage_taken,
		"respawn_count": int(respawn_state.get("respawn_count", 0)),
		"exit_unlocked": bool(exit_state.get("unlocked", false)),
		"exit_activated": bool(exit_state.get("activated", false)),
		"report_export_count": playtest_report_export_count,
		"report_export_path": playtest_report_export_path,
	}


func export_playtest_report() -> bool:
	var report: Dictionary = {
		"schema_version": 1,
		"exported_at_msec": Time.get_ticks_msec(),
		"metrics": get_playtest_metrics_state(),
	}
	var file: FileAccess = FileAccess.open(playtest_report_export_path, FileAccess.WRITE)
	if file == null:
		playtest_shell_status = "REPORT EXPORT FAILED"
		_update_playtest_shell()
		return false

	file.store_string(JSON.stringify(report, "\t"))
	playtest_report_export_count += 1
	playtest_shell_status = "REPORT EXPORTED"
	_update_playtest_shell()
	return true


func set_playtest_guide_open(open: bool) -> bool:
	playtest_guide_open = open
	playtest_shell_status = "GUIDE OPEN" if playtest_guide_open else "RUNNING"
	_update_playtest_shell()
	return playtest_guide_open


func start_playtest_run() -> bool:
	playtest_guide_open = false
	playtest_shell_status = "RUNNING"
	runtime_shell_status = "RUNNING"
	_update_playtest_shell()
	_update_pause_menu()
	return true


func toggle_playtest_goals() -> bool:
	playtest_goals_visible = not playtest_goals_visible
	playtest_shell_status = "GOALS ON" if playtest_goals_visible else "GOALS OFF"
	_update_playtest_shell()
	return playtest_goals_visible


func restart_playtest_run() -> bool:
	set_pause_menu_open(false)
	is_transitioning = false
	pending_room_id = ""
	pending_entry_spawn_id = ""
	transition_reason = ""
	_set_fade_alpha(0.0)
	reset_room_progress("")
	playtest_player_hit_count = 0
	playtest_player_death_count = 0
	playtest_last_damage_taken = 0
	var loaded: bool = _load_room(initial_room_id, false, "playtest_restart", "default")
	if loaded:
		playtest_restart_count += 1
		playtest_guide_open = false
		playtest_goals_visible = true
		playtest_shell_status = "RUN RESET"
		runtime_shell_status = "RUNNING"
	else:
		playtest_shell_status = "RUN RESET FAILED"
		runtime_shell_status = "RUN RESET FAILED"
	_update_playtest_shell()
	_update_pause_menu()
	return loaded


func get_debug_hud_state() -> Dictionary:
	var room_debug_state: Dictionary = _get_current_room_debug_hud_state()
	return {
		"expanded": debug_hud_expanded,
		"save_panel_visible": _save_debug_panel != null and _save_debug_panel.visible,
		"toggle_button_visible": _debug_hud_toggle_button != null and _debug_hud_toggle_button.visible,
		"room_debug_visible_count": int(room_debug_state.get("visible_count", 0)),
		"room_debug_state": room_debug_state,
		"current_room_id": current_room_id,
	}


func set_debug_hud_expanded(expanded: bool) -> bool:
	debug_hud_expanded = expanded
	_update_debug_hud_visibility()
	return debug_hud_expanded


func toggle_debug_hud() -> bool:
	return set_debug_hud_expanded(not debug_hud_expanded)


func get_save_debug_state() -> Dictionary:
	return {
		"autosave_enabled": autosave_room_progress,
		"auto_save_count": auto_save_count,
		"manual_save_count": manual_save_count,
		"manual_load_count": manual_load_count,
		"last_save_status": last_save_status,
		"last_save_reason": last_save_reason,
		"save_path": room_progress_save_path,
		"last_save_path": last_save_path,
		"save_file_exists": FileAccess.file_exists(room_progress_save_path),
	}


func manual_save_room_progress() -> bool:
	var saved: bool = save_room_progress_to_disk("manual_save")
	if saved:
		manual_save_count += 1
		_set_save_status("MANUAL SAVE", "button")
	else:
		_set_save_status("MANUAL SAVE FAILED", "button")
	return saved


func manual_load_room_progress() -> bool:
	var loaded: bool = load_room_progress_from_disk("manual_load")
	if loaded:
		manual_load_count += 1
		_set_save_status("MANUAL LOAD", "button")
	else:
		_set_save_status("MANUAL LOAD FAILED", "button")
	return loaded


func save_room_progress_to_disk(save_reason: String = "manual_api") -> bool:
	_save_progress_from_current_room()
	var save_data: Dictionary = {
		"schema_version": 1,
		"save_path": room_progress_save_path,
		"save_reason": save_reason,
		"current_room_id": current_room_id,
		"auto_save_count": auto_save_count,
		"manual_save_count": manual_save_count,
		"rooms": _serialize_room_progress_for_json(),
	}
	var file: FileAccess = FileAccess.open(room_progress_save_path, FileAccess.WRITE)
	if file == null:
		var open_error: int = FileAccess.get_open_error()
		last_error = "failed to write room progress: %s" % str(open_error)
		_set_save_status("SAVE FAILED", save_reason)
		return false

	file.store_string(JSON.stringify(save_data, "\t"))
	last_save_path = room_progress_save_path
	last_error = ""
	_set_save_status("SAVED", save_reason)
	return true


func load_room_progress_from_disk(load_reason: String = "manual_api") -> bool:
	if not FileAccess.file_exists(room_progress_save_path):
		last_error = "missing room progress save: %s" % room_progress_save_path
		_set_save_status("LOAD FAILED", load_reason)
		return false

	var file: FileAccess = FileAccess.open(room_progress_save_path, FileAccess.READ)
	if file == null:
		var open_error: int = FileAccess.get_open_error()
		last_error = "failed to read room progress: %s" % str(open_error)
		_set_save_status("LOAD FAILED", load_reason)
		return false

	var raw_text: String = file.get_as_text()
	var parsed_value: Variant = JSON.parse_string(raw_text)
	if not parsed_value is Dictionary:
		last_error = "room progress save root must be a dictionary"
		_set_save_status("LOAD FAILED", load_reason)
		return false

	var save_data: Dictionary = parsed_value as Dictionary
	var rooms_value: Variant = save_data.get("rooms", {})
	if not rooms_value is Dictionary:
		last_error = "room progress save rooms must be a dictionary"
		_set_save_status("LOAD FAILED", load_reason)
		return false

	_room_progress = _deserialize_room_progress_from_json(rooms_value as Dictionary)
	_apply_progress_to_current_room()
	last_save_path = room_progress_save_path
	last_error = ""
	_set_save_status("LOADED", load_reason)
	return true


func reset_room_progress(room_id: String = "") -> bool:
	if room_id.is_empty():
		_room_progress.clear()
		if current_room != null and is_instance_valid(current_room) and current_room.has_method("reset_room_progress_state"):
			current_room.call("reset_room_progress_state")
		return true

	if not _room_scenes.has(room_id) and not _room_progress.has(room_id):
		return false

	_room_progress.erase(room_id)
	if current_room_id == room_id and current_room != null and is_instance_valid(current_room) and current_room.has_method("reset_room_progress_state"):
		current_room.call("reset_room_progress_state")
	return true


func transition_to_room(room_id: String, entry_reason: String = "manual") -> bool:
	if is_transitioning:
		last_error = "transition already pending: %s" % pending_room_id
		return false
	if not _validate_room_request(room_id):
		return false

	var entry_spawn_id: String = _get_entry_spawn_id_for_route(current_room_id, room_id)
	is_transitioning = true
	pending_room_id = room_id
	pending_entry_spawn_id = entry_spawn_id
	transition_reason = entry_reason
	last_error = ""
	_set_fade_alpha(transition_fade_target_alpha)
	call_deferred("_finish_transition_to_room", room_id, entry_reason, entry_spawn_id)
	return true


func _finish_transition_to_room(room_id: String, entry_reason: String, entry_spawn_id: String) -> void:
	if not is_transitioning:
		return
	if pending_room_id != room_id:
		return

	_load_room(room_id, true, entry_reason, entry_spawn_id)
	is_transitioning = false
	pending_room_id = ""
	pending_entry_spawn_id = ""
	transition_reason = ""
	_set_fade_alpha(0.0)


func _validate_room_request(room_id: String) -> bool:
	if _room_root == null:
		_room_root = get_node_or_null("CurrentRoomRoot") as Node2D
	if _room_root == null:
		last_error = "missing room root"
		return false
	if not _room_scenes.has(room_id):
		last_error = "unknown room id: %s" % room_id
		return false

	var scene_path: String = String(_room_scenes.get(room_id, ""))
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		last_error = "failed to load room scene: %s" % scene_path
		return false
	return true


func _load_room(room_id: String, count_transition: bool, entry_reason: String, entry_spawn_id: String = "default") -> bool:
	if _room_root == null:
		_room_root = get_node_or_null("CurrentRoomRoot") as Node2D
	if _room_root == null:
		last_error = "missing room root"
		return false
	if not _room_scenes.has(room_id):
		last_error = "unknown room id: %s" % room_id
		return false

	var scene_path: String = String(_room_scenes.get(room_id, ""))
	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		last_error = "failed to load room scene: %s" % scene_path
		return false

	var carried_player_state: Dictionary = {}
	if count_transition:
		_save_progress_from_current_room()
		_capture_current_room_guidance_evidence()
		carried_player_state = _capture_player_state_from_room(current_room)
	var next_room: Node = packed.instantiate()
	var old_room_id: String = current_room_id
	if next_room.has_method("set_entry_context"):
		next_room.call("set_entry_context", old_room_id, entry_reason, entry_spawn_id)
	if _room_progress.has(room_id) and next_room.has_method("apply_room_progress_state"):
		var saved_progress: Dictionary = _room_progress.get(room_id, {}) as Dictionary
		next_room.call("apply_room_progress_state", saved_progress)
	if current_room != null and is_instance_valid(current_room):
		current_room.queue_free()

	current_room = next_room
	previous_room_id = old_room_id
	current_room_id = room_id
	last_entry_spawn_id = entry_spawn_id
	last_error = ""
	_room_root.add_child(current_room)
	_connect_room_exit_gate(current_room)
	_connect_room_progress_changed(current_room)
	_connect_playtest_player_metrics(current_room)
	_apply_debug_hud_state_to_room(current_room)
	if current_room.has_method("apply_runtime_ui_layout"):
		current_room.call("apply_runtime_ui_layout", runtime_ui_viewport_size)
	_update_playtest_shell()
	_update_formal_playtest_completion_state()
	if not carried_player_state.is_empty():
		_apply_player_state_to_room(current_room, carried_player_state)
	if count_transition:
		transition_count += 1
		_auto_save_room_progress("transition")
	return true


func _connect_room_exit_gate(room: Node) -> void:
	if room == null:
		return
	if not room.has_signal("exit_gate_activated"):
		return

	var handler: Callable = Callable(self, "_on_room_exit_gate_activated")
	if not room.is_connected("exit_gate_activated", handler):
		room.connect("exit_gate_activated", handler)


func _connect_room_progress_changed(room: Node) -> void:
	if room == null:
		return
	if not room.has_signal("room_progress_changed"):
		return

	var handler: Callable = Callable(self, "_on_room_progress_changed")
	if not room.is_connected("room_progress_changed", handler):
		room.connect("room_progress_changed", handler)


func _on_room_exit_gate_activated(target_room_id: String) -> void:
	_capture_current_room_guidance_evidence()
	transition_to_room(target_room_id, "p0_exit_gate")


func _on_room_progress_changed(room_id: String, progress_state: Dictionary, progress_reason: String) -> void:
	if room_id.is_empty():
		return

	_room_progress[room_id] = progress_state.duplicate(true)
	_auto_save_room_progress(progress_reason)


func _transition_from_exit_gate(target_room_id: String) -> void:
	transition_to_room(target_room_id, "p0_exit_gate")


func _load_room_registry() -> void:
	_room_scenes = ROOM_SCENES.duplicate(true)
	_room_connections = ROOM_CONNECTIONS.duplicate(true)
	room_registry_loaded = false
	room_registry_error = ""

	if not FileAccess.file_exists(room_registry_path):
		room_registry_error = "missing room registry: %s" % room_registry_path
		return

	var file: FileAccess = FileAccess.open(room_registry_path, FileAccess.READ)
	if file == null:
		var open_error: int = FileAccess.get_open_error()
		room_registry_error = "failed to open room registry: %s" % str(open_error)
		return

	var raw_text: String = file.get_as_text()
	var parsed_value: Variant = JSON.parse_string(raw_text)
	if not parsed_value is Dictionary:
		room_registry_error = "room registry root must be a dictionary"
		return

	var registry: Dictionary = parsed_value as Dictionary
	var loaded_scenes: Dictionary = _parse_room_scenes_from_registry(registry)
	var loaded_connections: Dictionary = _parse_room_connections_from_registry(registry)
	if loaded_scenes.is_empty():
		room_registry_error = "room registry contains no valid rooms"
		return
	if loaded_connections.is_empty():
		room_registry_error = "room registry contains no valid connections"
		return

	_room_scenes = loaded_scenes
	_room_connections = loaded_connections
	room_registry_loaded = true
	room_registry_error = ""


func _parse_room_scenes_from_registry(registry: Dictionary) -> Dictionary:
	var loaded_scenes: Dictionary = {}
	var rooms_value: Variant = registry.get("rooms", {})
	if not rooms_value is Dictionary:
		return loaded_scenes

	var rooms: Dictionary = rooms_value as Dictionary
	for room_key: Variant in rooms.keys():
		var room_id: String = String(room_key)
		var room_definition_value: Variant = rooms.get(room_id, {})
		if not room_definition_value is Dictionary:
			continue

		var room_definition: Dictionary = room_definition_value as Dictionary
		var scene_path: String = String(room_definition.get("scene", ""))
		if scene_path.is_empty():
			continue
		loaded_scenes[room_id] = scene_path
	return loaded_scenes


func _parse_room_connections_from_registry(registry: Dictionary) -> Dictionary:
	var loaded_connections: Dictionary = {}
	var connections_value: Variant = registry.get("connections", [])
	if not connections_value is Array:
		return loaded_connections

	var connections: Array = connections_value as Array
	for connection_value: Variant in connections:
		if not connection_value is Dictionary:
			continue

		var connection: Dictionary = connection_value as Dictionary
		var source_room_id: String = String(connection.get("from", ""))
		var target_room_id: String = String(connection.get("to", ""))
		var entry_spawn_id: String = String(connection.get("entry_spawn_id", "default"))
		if source_room_id.is_empty() or target_room_id.is_empty():
			continue

		var source_routes: Dictionary = loaded_connections.get(source_room_id, {}) as Dictionary
		source_routes[target_room_id] = {
			"entry_spawn_id": entry_spawn_id,
		}
		loaded_connections[source_room_id] = source_routes
	return loaded_connections


func _count_room_connections() -> int:
	var connection_count: int = 0
	for source_id: Variant in _room_connections.keys():
		var source_routes: Dictionary = _room_connections.get(String(source_id), {}) as Dictionary
		connection_count += source_routes.size()
	return connection_count


func _get_entry_spawn_id_for_route(source_room_id: String, target_room_id: String) -> String:
	var source_routes: Dictionary = _room_connections.get(source_room_id, {}) as Dictionary
	var route_definition: Dictionary = source_routes.get(target_room_id, {}) as Dictionary
	return String(route_definition.get("entry_spawn_id", "default"))


func _find_missing_room_scene_paths() -> Array[String]:
	var missing_scene_paths: Array[String] = []
	for room_key: Variant in _room_scenes.keys():
		var room_id: String = String(room_key)
		var scene_path: String = String(_room_scenes.get(room_id, ""))
		if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
			missing_scene_paths.append("%s:%s" % [room_id, scene_path])
	return missing_scene_paths


func _find_unknown_connection_rooms() -> Array[String]:
	var unknown_connection_rooms: Array[String] = []
	for source_key: Variant in _room_connections.keys():
		var source_room_id: String = String(source_key)
		var source_routes: Dictionary = _room_connections.get(source_room_id, {}) as Dictionary
		if not _room_scenes.has(source_room_id):
			unknown_connection_rooms.append("%s:*" % source_room_id)

		for target_key: Variant in source_routes.keys():
			var target_room_id: String = String(target_key)
			if not _room_scenes.has(target_room_id):
				unknown_connection_rooms.append("%s:%s" % [source_room_id, target_room_id])
	return unknown_connection_rooms


func _find_missing_target_spawn_ids() -> Array[String]:
	var missing_target_spawn_ids: Array[String] = []
	for source_key: Variant in _room_connections.keys():
		var source_room_id: String = String(source_key)
		var source_routes: Dictionary = _room_connections.get(source_room_id, {}) as Dictionary
		for target_key: Variant in source_routes.keys():
			var target_room_id: String = String(target_key)
			if not _room_scenes.has(target_room_id):
				continue

			var route_definition: Dictionary = source_routes.get(target_room_id, {}) as Dictionary
			var entry_spawn_id: String = String(route_definition.get("entry_spawn_id", "default"))
			if not _target_room_accepts_entry_spawn(target_room_id, source_room_id, entry_spawn_id):
				missing_target_spawn_ids.append("%s:%s:%s" % [source_room_id, target_room_id, entry_spawn_id])
	return missing_target_spawn_ids


func _target_room_accepts_entry_spawn(target_room_id: String, source_room_id: String, entry_spawn_id: String) -> bool:
	var scene_path: String = String(_room_scenes.get(target_room_id, ""))
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return false

	var packed: PackedScene = load(scene_path) as PackedScene
	if packed == null:
		return false

	var room: Node = packed.instantiate()
	if room == null:
		return false

	var accepted: bool = false
	if room.has_method("set_entry_context"):
		room.call("set_entry_context", source_room_id, "registry_validation", entry_spawn_id)
	if room.has_method("get_entry_spawn_state"):
		var spawn_state: Dictionary = room.call("get_entry_spawn_state") as Dictionary
		var available_spawn_ids: Array = spawn_state.get("available_spawn_ids", []) as Array
		var resolved_spawn_id: String = String(spawn_state.get("entry_spawn_id", ""))
		accepted = available_spawn_ids.has(entry_spawn_id) and resolved_spawn_id == entry_spawn_id
	room.free()
	return accepted


func _save_progress_from_current_room() -> void:
	if current_room == null or not is_instance_valid(current_room):
		return
	if current_room_id.is_empty():
		return
	if not current_room.has_method("get_room_progress_state"):
		return

	var progress_state: Dictionary = current_room.call("get_room_progress_state") as Dictionary
	_room_progress[current_room_id] = progress_state.duplicate(true)


func _auto_save_room_progress(progress_reason: String) -> bool:
	if not autosave_room_progress:
		_set_save_status("AUTOSAVE OFF", progress_reason)
		return false

	auto_save_count += 1
	var saved: bool = save_room_progress_to_disk("auto_%s" % progress_reason)
	if saved:
		_set_save_status("AUTO SAVE", progress_reason)
	else:
		auto_save_count = max(auto_save_count - 1, 0)
		_set_save_status("AUTO SAVE FAILED", progress_reason)
	return saved


func _apply_progress_to_current_room() -> void:
	if current_room == null or not is_instance_valid(current_room):
		return
	if current_room_id.is_empty():
		return
	if not _room_progress.has(current_room_id):
		return
	if not current_room.has_method("apply_room_progress_state"):
		return

	var saved_progress: Dictionary = _room_progress.get(current_room_id, {}) as Dictionary
	current_room.call("apply_room_progress_state", saved_progress)


func _serialize_room_progress_for_json() -> Dictionary:
	var rooms: Dictionary = {}
	for room_key: Variant in _room_progress.keys():
		var room_id: String = String(room_key)
		var progress_value: Variant = _room_progress.get(room_id, {})
		if not progress_value is Dictionary:
			continue

		var progress: Dictionary = (progress_value as Dictionary).duplicate(true)
		progress["pending_soul_drops"] = _serialize_pending_soul_drops(progress.get("pending_soul_drops", []) as Array)
		progress["pending_drop_count"] = (progress.get("pending_soul_drops", []) as Array).size()
		rooms[room_id] = progress
	return rooms


func _deserialize_room_progress_from_json(rooms_value: Dictionary) -> Dictionary:
	var rooms: Dictionary = {}
	for room_key: Variant in rooms_value.keys():
		var room_id: String = String(room_key)
		var progress_value: Variant = rooms_value.get(room_id, {})
		if not progress_value is Dictionary:
			continue

		var progress: Dictionary = (progress_value as Dictionary).duplicate(true)
		var pending_drops_value: Variant = progress.get("pending_soul_drops", [])
		if pending_drops_value is Array:
			progress["pending_soul_drops"] = _deserialize_pending_soul_drops(pending_drops_value as Array)
			progress["pending_drop_count"] = (progress["pending_soul_drops"] as Array).size()
		rooms[room_id] = progress
	return rooms


func _serialize_pending_soul_drops(pending_drops: Array) -> Array[Dictionary]:
	var serialized_drops: Array[Dictionary] = []
	for drop_value: Variant in pending_drops:
		if not drop_value is Dictionary:
			continue

		var drop: Dictionary = (drop_value as Dictionary).duplicate(true)
		var position_value: Variant = drop.get("position", Vector2.ZERO)
		if position_value is Vector2:
			var position: Vector2 = position_value as Vector2
			drop["position"] = {
				"x": position.x,
				"y": position.y,
			}
		serialized_drops.append(drop)
	return serialized_drops


func _deserialize_pending_soul_drops(saved_drops: Array) -> Array[Dictionary]:
	var pending_drops: Array[Dictionary] = []
	for drop_value: Variant in saved_drops:
		if not drop_value is Dictionary:
			continue

		var drop: Dictionary = (drop_value as Dictionary).duplicate(true)
		var position_value: Variant = drop.get("position", Vector2.ZERO)
		if position_value is Dictionary:
			var position_data: Dictionary = position_value as Dictionary
			drop["position"] = Vector2(float(position_data.get("x", 0.0)), float(position_data.get("y", 0.0)))
		pending_drops.append(drop)
	return pending_drops


func _ensure_transition_overlay() -> void:
	_transition_fade_layer = get_node_or_null("TransitionFadeLayer") as CanvasLayer
	if _transition_fade_layer == null:
		_transition_fade_layer = CanvasLayer.new()
		_transition_fade_layer.name = "TransitionFadeLayer"
		_transition_fade_layer.layer = 100
		add_child(_transition_fade_layer)

	_transition_fade_overlay = _transition_fade_layer.get_node_or_null("TransitionFadeOverlay") as ColorRect
	if _transition_fade_overlay == null:
		_transition_fade_overlay = ColorRect.new()
		_transition_fade_overlay.name = "TransitionFadeOverlay"
		_transition_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_transition_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		_transition_fade_overlay.offset_left = 0.0
		_transition_fade_overlay.offset_top = 0.0
		_transition_fade_overlay.offset_right = 0.0
		_transition_fade_overlay.offset_bottom = 0.0
		_transition_fade_layer.add_child(_transition_fade_overlay)


func _set_fade_alpha(next_alpha: float) -> void:
	fade_alpha = clampf(next_alpha, 0.0, 1.0)
	if _transition_fade_overlay == null:
		_ensure_transition_overlay()
	if _transition_fade_overlay == null:
		return

	_transition_fade_overlay.color = Color(0.015, 0.014, 0.012, fade_alpha)
	_transition_fade_overlay.visible = fade_alpha > 0.001


func _build_debug_hud_toggle() -> void:
	_debug_hud_layer = get_node_or_null("DebugHudLayer") as CanvasLayer
	if _debug_hud_layer == null:
		_debug_hud_layer = CanvasLayer.new()
		_debug_hud_layer.name = "DebugHudLayer"
		_debug_hud_layer.layer = 108
		_debug_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_debug_hud_layer)

	_debug_hud_toggle_button = _debug_hud_layer.get_node_or_null("DebugHudToggleButton") as Button
	if _debug_hud_toggle_button == null:
		_debug_hud_toggle_button = Button.new()
		_debug_hud_toggle_button.name = "DebugHudToggleButton"
		_debug_hud_toggle_button.position = Vector2(1138.0, 66.0)
		_debug_hud_toggle_button.size = Vector2(118.0, 30.0)
		_debug_hud_toggle_button.process_mode = Node.PROCESS_MODE_ALWAYS
		_debug_hud_toggle_button.pressed.connect(toggle_debug_hud)
		_debug_hud_layer.add_child(_debug_hud_toggle_button)
	_update_debug_hud_visibility()


func _update_debug_hud_visibility() -> void:
	if _save_debug_panel != null:
		_save_debug_panel.visible = debug_hud_expanded and not formal_playtest_mode_enabled
	if _debug_hud_toggle_button != null:
		_debug_hud_toggle_button.visible = not formal_playtest_mode_enabled
		_debug_hud_toggle_button.text = "DEBUG ON" if debug_hud_expanded else "DEBUG OFF"
	_apply_debug_hud_state_to_room(current_room)


func _apply_debug_hud_state_to_room(room: Node) -> void:
	if room == null or not is_instance_valid(room):
		return
	if room.has_method("set_debug_hud_expanded"):
		room.call("set_debug_hud_expanded", debug_hud_expanded and not formal_playtest_mode_enabled)


func _get_current_room_debug_hud_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_debug_hud_state"):
		return {}
	return current_room.call("get_debug_hud_state") as Dictionary


func _get_current_room_combat_loop_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_combat_loop_state"):
		return {}
	return current_room.call("get_combat_loop_state") as Dictionary


func _get_current_room_respawn_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_respawn_debug_state"):
		return {}
	return current_room.call("get_respawn_debug_state") as Dictionary


func _get_current_room_exit_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_exit_gate_state"):
		return {}
	return current_room.call("get_exit_gate_state") as Dictionary


func _get_current_room_soul_drop_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_soul_drop_debug_state"):
		return {}
	return current_room.call("get_soul_drop_debug_state") as Dictionary


func _get_current_room_combat_timeline_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_combat_timeline_state"):
		return {}
	return current_room.call("get_combat_timeline_state") as Dictionary


func _capture_current_room_guidance_evidence() -> void:
	if current_room == null or not is_instance_valid(current_room):
		return
	if current_room_id.is_empty():
		return
	var has_guidance: bool = false
	var room_record: Dictionary = {}
	if playtest_guidance_evidence_records.has(current_room_id):
		room_record = (playtest_guidance_evidence_records.get(current_room_id, {}) as Dictionary).duplicate(true)
	room_record["schema_version"] = 1
	room_record["room_id"] = current_room_id
	room_record["captured_at_msec"] = Time.get_ticks_msec()
	if current_room.has_method("get_route_guidance_state"):
		var route_guidance: Dictionary = current_room.call("get_route_guidance_state") as Dictionary
		room_record["route_guidance"] = _sanitize_guidance_state_for_package(route_guidance)
		has_guidance = true
	if current_room.has_method("get_victory_guidance_state"):
		var victory_guidance: Dictionary = current_room.call("get_victory_guidance_state") as Dictionary
		room_record["victory_guidance"] = _sanitize_guidance_state_for_package(victory_guidance)
		has_guidance = true
	if has_guidance:
		playtest_guidance_evidence_records[current_room_id] = room_record


func _build_playtest_guidance_evidence_state() -> Dictionary:
	var records_by_room: Dictionary = {}
	var active_guidance_count: int = 0
	var route_guidance_count: int = 0
	var victory_guidance_count: int = 0
	for room_key: Variant in playtest_guidance_evidence_records.keys():
		var room_id: String = String(room_key)
		var room_record: Dictionary = (playtest_guidance_evidence_records.get(room_id, {}) as Dictionary).duplicate(true)
		records_by_room[room_id] = room_record
		if room_record.has("route_guidance"):
			route_guidance_count += 1
			var route_guidance: Dictionary = room_record.get("route_guidance", {}) as Dictionary
			if bool(route_guidance.get("active", false)):
				active_guidance_count += 1
		if room_record.has("victory_guidance"):
			victory_guidance_count += 1
			var victory_guidance: Dictionary = room_record.get("victory_guidance", {}) as Dictionary
			if bool(victory_guidance.get("active", false)):
				active_guidance_count += 1
	var status_text: String = "GUIDANCE READY" if active_guidance_count > 0 else "GUIDANCE PENDING"
	return {
		"schema_version": 1,
		"status_text": status_text,
		"current_room_id": current_room_id,
		"room_count": records_by_room.size(),
		"active_guidance_count": active_guidance_count,
		"route_guidance_count": route_guidance_count,
		"victory_guidance_count": victory_guidance_count,
		"records_by_room": records_by_room,
		"summary_text": "%s | rooms %d | active %d | route %d | victory %d" % [
			status_text,
			records_by_room.size(),
			active_guidance_count,
			route_guidance_count,
			victory_guidance_count,
		],
	}


func _sanitize_guidance_state_for_package(guidance_state: Dictionary) -> Dictionary:
	var sanitized: Dictionary = guidance_state.duplicate(true)
	var targets: Array = guidance_state.get("targets", []) as Array
	var sanitized_targets: Array[Dictionary] = []
	for target_value: Variant in targets:
		if not target_value is Dictionary:
			continue
		var target: Dictionary = (target_value as Dictionary).duplicate(true)
		var position_value: Variant = target.get("position", Vector2.ZERO)
		if position_value is Vector2:
			var position: Vector2 = position_value as Vector2
			target["position"] = {
				"x": position.x,
				"y": position.y,
			}
		sanitized_targets.append(target)
	sanitized["targets"] = sanitized_targets
	return sanitized


func _build_p0_acceptance_walkthrough_state() -> Dictionary:
	var route_record: Dictionary = _build_playtest_route_record()
	var guidance_evidence: Dictionary = _build_playtest_guidance_evidence_state()
	var room_progress: Dictionary = get_room_progress_state()
	var steps: Array[Dictionary] = _build_p0_acceptance_walkthrough_steps(route_record, guidance_evidence, room_progress)
	var complete_step_count: int = _count_complete_walkthrough_steps(steps)
	var step_count: int = steps.size()
	var status_text: String = "WALKTHROUGH READY" if complete_step_count == step_count else "WALKTHROUGH IN PROGRESS"
	var readiness_text: String = "READY" if status_text == "WALKTHROUGH READY" else "IN PROGRESS"
	return {
		"schema_version": 1,
		"walkthrough_type": "p0_acceptance_walkthrough",
		"status_text": status_text,
		"current_room_id": current_room_id,
		"previous_room_id": previous_room_id,
		"complete_step_count": complete_step_count,
		"step_count": step_count,
		"route_status": String(route_record.get("route_status", "in_progress")),
		"route_complete_step_count": int(route_record.get("complete_step_count", 0)),
		"route_total_step_count": int(route_record.get("total_step_count", 0)),
		"guidance_status": String(guidance_evidence.get("status_text", "GUIDANCE PENDING")),
		"guidance_active_count": int(guidance_evidence.get("active_guidance_count", 0)),
		"steps": steps,
		"summary_text": "WALKTHROUGH %d/%d %s | route %d/%d | guidance active %d | current %s" % [
			complete_step_count,
			step_count,
			readiness_text,
			int(route_record.get("complete_step_count", 0)),
			int(route_record.get("total_step_count", 0)),
			int(guidance_evidence.get("active_guidance_count", 0)),
			current_room_id,
		],
	}


func _build_p0_acceptance_walkthrough_steps(route_record: Dictionary, guidance_evidence: Dictionary, room_progress: Dictionary) -> Array[Dictionary]:
	var start_route_guidance: Dictionary = _get_walkthrough_guidance_state(guidance_evidence, P0_WALKTHROUGH_START_ROOM_ID, "route_guidance")
	var boss_victory_guidance: Dictionary = _get_walkthrough_guidance_state(guidance_evidence, P0_WALKTHROUGH_BOSS_ROOM_ID, "victory_guidance")
	var rooms_progress: Dictionary = room_progress.get("rooms", {}) as Dictionary
	var boss_progress: Dictionary = rooms_progress.get(P0_WALKTHROUGH_BOSS_ROOM_ID, {}) as Dictionary
	var entered_boss_room: bool = rooms_progress.has(P0_WALKTHROUGH_BOSS_ROOM_ID) or current_room_id == P0_WALKTHROUGH_BOSS_ROOM_ID or previous_room_id == P0_WALKTHROUGH_BOSS_ROOM_ID
	var boss_defeated: bool = bool(boss_progress.get("boss_defeated", false)) or bool(boss_victory_guidance.get("boss_defeated", false))
	var returned_start_room: bool = current_room_id == P0_WALKTHROUGH_START_ROOM_ID and previous_room_id == P0_WALKTHROUGH_BOSS_ROOM_ID and boss_defeated
	var route_guidance_visible: bool = bool(start_route_guidance.get("active", false)) or String(start_route_guidance.get("status_text", "")) == "GUIDANCE COMPLETE"
	var victory_guidance_visible: bool = bool(boss_victory_guidance.get("active", false)) or bool(boss_victory_guidance.get("boss_defeated", false))
	return [
		_build_p0_acceptance_walkthrough_step(
			"spawn_start_room",
			"Spawn in the P0 enemy test room",
			_walkthrough_route_step_complete(route_record, "spawn_player"),
			{"current_room_id": current_room_id}
		),
		_build_p0_acceptance_walkthrough_step(
			"clear_start_room",
			"Clear all five P0 enemies and claim the room reward",
			_walkthrough_route_step_complete(route_record, "clear_room"),
			{"route_status": String(route_record.get("route_status", "in_progress"))}
		),
		_build_p0_acceptance_walkthrough_step(
			"route_guidance_visible",
			"Route guidance points to the Boss Gate or exit gate",
			route_guidance_visible,
			{"status_text": String(start_route_guidance.get("status_text", "GUIDANCE PENDING")), "target_count": int(start_route_guidance.get("target_count", 0))}
		),
		_build_p0_acceptance_walkthrough_step(
			"enter_boss_room",
			"Enter the Boss_001 test room through the Boss Gate",
			entered_boss_room,
			{"current_room_id": current_room_id, "previous_room_id": previous_room_id}
		),
		_build_p0_acceptance_walkthrough_step(
			"defeat_boss_001",
			"Defeat Boss_001 and claim the Boss clear state",
			boss_defeated,
			{"boss_defeated": boss_defeated}
		),
		_build_p0_acceptance_walkthrough_step(
			"victory_guidance_visible",
			"Victory guidance points to Boss drops and the return gate",
			victory_guidance_visible,
			{"status_text": String(boss_victory_guidance.get("status_text", "VICTORY LOCKED")), "target_count": int(boss_victory_guidance.get("target_count", 0))}
		),
		_build_p0_acceptance_walkthrough_step(
			"return_start_room",
			"Return from the Boss room to the P0 enemy test room",
			returned_start_room,
			{"current_room_id": current_room_id, "previous_room_id": previous_room_id}
		),
	]


func _get_walkthrough_guidance_state(guidance_evidence: Dictionary, room_id: String, guidance_key: String) -> Dictionary:
	var records_by_room: Dictionary = guidance_evidence.get("records_by_room", {}) as Dictionary
	var room_record: Dictionary = records_by_room.get(room_id, {}) as Dictionary
	return (room_record.get(guidance_key, {}) as Dictionary).duplicate(true)


func _walkthrough_route_step_complete(route_record: Dictionary, step_id: String) -> bool:
	var steps: Array = route_record.get("steps", []) as Array
	for step_value: Variant in steps:
		if not step_value is Dictionary:
			continue
		var step: Dictionary = step_value as Dictionary
		if String(step.get("id", "")) == step_id:
			return bool(step.get("complete", false))
	return false


func _build_p0_acceptance_walkthrough_step(step_id: String, label: String, complete: bool, evidence: Dictionary) -> Dictionary:
	return {
		"id": step_id,
		"label": label,
		"status": "complete" if complete else "pending",
		"complete": complete,
		"evidence": evidence.duplicate(true),
	}


func _count_complete_walkthrough_steps(steps: Array[Dictionary]) -> int:
	var count: int = 0
	for step: Dictionary in steps:
		if bool(step.get("complete", false)):
			count += 1
	return count


func _get_aggregate_combat_timeline_state() -> Dictionary:
	var timeline_states: Array[Dictionary] = _collect_combat_timeline_states()
	var source_room_ids: Array[String] = []
	var events: Array[Dictionary] = []
	var started_at_msec: int = 0
	for timeline_state: Dictionary in timeline_states:
		var room_id: String = String(timeline_state.get("room_id", ""))
		if room_id.is_empty():
			continue
		if not source_room_ids.has(room_id):
			source_room_ids.append(room_id)
		var state_started_at_msec: int = int(timeline_state.get("started_at_msec", 0))
		if state_started_at_msec > 0 and (started_at_msec <= 0 or state_started_at_msec < started_at_msec):
			started_at_msec = state_started_at_msec
		for event_value: Dictionary in _extract_combat_timeline_events(timeline_state):
			var event: Dictionary = event_value.duplicate(true)
			if not event.has("room_id"):
				event["room_id"] = room_id
			var elapsed_msec: int = int(event.get("elapsed_msec", 0))
			event["_timeline_sort_msec"] = state_started_at_msec + max(elapsed_msec, 0)
			event["_timeline_sort_room_id"] = room_id
			event["_timeline_sort_sequence"] = int(event.get("sequence", 0))
			events.append(event)
	_sort_combat_timeline_events(events)

	var route_sequence: int = 0
	var normalized_events: Array[Dictionary] = []
	for event: Dictionary in events:
		route_sequence += 1
		event.erase("_timeline_sort_msec")
		event.erase("_timeline_sort_room_id")
		event.erase("_timeline_sort_sequence")
		event["route_sequence"] = route_sequence
		normalized_events.append(event)
	return {
		"schema_version": 1,
		"room_id": current_room_id,
		"timeline_scope": "p0_playtest_route",
		"source_room_ids": source_room_ids,
		"started_at_msec": started_at_msec,
		"event_count": normalized_events.size(),
		"events": normalized_events,
	}


func _collect_combat_timeline_states() -> Array[Dictionary]:
	var states_by_room: Dictionary = {}
	for room_key: Variant in _room_progress.keys():
		var room_id: String = String(room_key)
		var progress_value: Variant = _room_progress.get(room_id, {})
		if not progress_value is Dictionary:
			continue
		var progress: Dictionary = progress_value as Dictionary
		var timeline_state_value: Variant = progress.get("combat_timeline_state", {})
		if timeline_state_value is Dictionary:
			_put_preferred_combat_timeline_state(states_by_room, timeline_state_value as Dictionary, room_id)

	_put_preferred_combat_timeline_state(states_by_room, _get_current_room_combat_timeline_state(), current_room_id)

	var timeline_states: Array[Dictionary] = []
	for room_id: String in _sorted_dictionary_keys(states_by_room):
		var timeline_state_value: Variant = states_by_room.get(room_id, {})
		if timeline_state_value is Dictionary:
			timeline_states.append((timeline_state_value as Dictionary).duplicate(true))
	return timeline_states


func _put_preferred_combat_timeline_state(states_by_room: Dictionary, timeline_state: Dictionary, fallback_room_id: String) -> void:
	if timeline_state.is_empty():
		return
	var room_id: String = String(timeline_state.get("room_id", fallback_room_id))
	if room_id.is_empty():
		return
	var normalized_state: Dictionary = timeline_state.duplicate(true)
	normalized_state["room_id"] = room_id
	var events: Array[Dictionary] = _extract_combat_timeline_events(normalized_state)
	if events.is_empty() and states_by_room.has(room_id):
		return
	var existing_value: Variant = states_by_room.get(room_id, {})
	if existing_value is Dictionary:
		var existing_state: Dictionary = existing_value as Dictionary
		var existing_events: Array[Dictionary] = _extract_combat_timeline_events(existing_state)
		if existing_events.size() > events.size():
			return
	states_by_room[room_id] = normalized_state


func _sort_combat_timeline_events(events: Array[Dictionary]) -> void:
	for index: int in range(1, events.size()):
		var current_event: Dictionary = events[index]
		var previous_index: int = index - 1
		while previous_index >= 0 and _combat_timeline_event_sort_after(events[previous_index], current_event):
			events[previous_index + 1] = events[previous_index]
			previous_index -= 1
		events[previous_index + 1] = current_event


func _combat_timeline_event_sort_after(left_event: Dictionary, right_event: Dictionary) -> bool:
	var left_msec: int = int(left_event.get("_timeline_sort_msec", 0))
	var right_msec: int = int(right_event.get("_timeline_sort_msec", 0))
	if left_msec != right_msec:
		return left_msec > right_msec
	var left_room_id: String = String(left_event.get("_timeline_sort_room_id", ""))
	var right_room_id: String = String(right_event.get("_timeline_sort_room_id", ""))
	if left_room_id != right_room_id:
		return left_room_id > right_room_id
	return int(left_event.get("_timeline_sort_sequence", 0)) > int(right_event.get("_timeline_sort_sequence", 0))


func _get_current_player_combat_state() -> Dictionary:
	var player_node: Node = _get_current_player_node()
	if player_node == null:
		return {}
	if not player_node.has_method("get_combat_state"):
		return {}
	return player_node.call("get_combat_state") as Dictionary


func _get_current_player_node() -> Node:
	if current_room == null or not is_instance_valid(current_room):
		return null
	return current_room.get_node_or_null("Player")


func _current_room_player_hud_visible() -> bool:
	if current_room == null or not is_instance_valid(current_room):
		return false
	var hud: Control = current_room.get_node_or_null("HUDLayer/HUD") as Control
	return hud != null and hud.visible


func _debug_hud_is_hidden_for_formal_mode() -> bool:
	if not formal_playtest_mode_enabled:
		return false
	var room_debug_state: Dictionary = _get_current_room_debug_hud_state()
	return (_save_debug_panel == null or not _save_debug_panel.visible) and int(room_debug_state.get("visible_count", 0)) == 0


func _connect_playtest_player_metrics(room: Node) -> void:
	if room == null or not is_instance_valid(room):
		return
	var player_node: Node = room.get_node_or_null("Player")
	if player_node == null:
		return

	var damaged_handler: Callable = Callable(self, "_on_playtest_player_damaged")
	if player_node.has_signal("damaged") and not player_node.is_connected("damaged", damaged_handler):
		player_node.connect("damaged", damaged_handler)

	var died_handler: Callable = Callable(self, "_on_playtest_player_died")
	if player_node.has_signal("died") and not player_node.is_connected("died", died_handler):
		player_node.connect("died", died_handler)


func _on_playtest_player_damaged(_current_hp: int, amount: int) -> void:
	playtest_player_hit_count += 1
	playtest_last_damage_taken = amount
	_update_playtest_shell()


func _on_playtest_player_died() -> void:
	playtest_player_death_count += 1
	_update_playtest_shell()


func _get_viewport_size_for_layout() -> Vector2:
	if get_viewport() == null:
		return UI_BASE_VIEWPORT_SIZE
	return _sanitize_runtime_ui_viewport_size(get_viewport_rect().size)


func _sanitize_runtime_ui_viewport_size(viewport_size: Vector2) -> Vector2:
	if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return UI_BASE_VIEWPORT_SIZE
	return Vector2(maxf(viewport_size.x, UI_BASE_VIEWPORT_SIZE.x), maxf(viewport_size.y, UI_BASE_VIEWPORT_SIZE.y))


func _apply_manager_runtime_ui_layout() -> void:
	var viewport_size: Vector2 = runtime_ui_viewport_size
	var right_column_x: float = viewport_size.x - UI_SAFE_MARGIN - UI_DEBUG_PANEL_WIDTH

	if _debug_hud_toggle_button != null:
		_debug_hud_toggle_button.position = Vector2(viewport_size.x - UI_SAFE_MARGIN - 118.0, UI_SAFE_MARGIN)
		_debug_hud_toggle_button.size = Vector2(118.0, 30.0)

	if _playtest_toolbar != null:
		_playtest_toolbar.position = Vector2(UI_SAFE_MARGIN, UI_SAFE_MARGIN)
		_playtest_toolbar.size = Vector2(UI_PLAYTEST_LEFT_WIDTH, 106.0)

	if _formal_playtest_panel != null:
		var formal_width: float = 360.0
		var formal_height: float = 104.0
		_formal_playtest_panel.position = Vector2(UI_SAFE_MARGIN, UI_SAFE_MARGIN)
		_formal_playtest_panel.size = Vector2(formal_width, formal_height)
		_apply_formal_playtest_overlay_child_layout(formal_width, formal_height)

	if _playtest_goals_panel != null:
		_playtest_goals_panel.position = Vector2(UI_SAFE_MARGIN, UI_SAFE_MARGIN + 118.0)
		_playtest_goals_panel.size = Vector2(UI_PLAYTEST_LEFT_WIDTH, 116.0)

	if _playtest_feedback_tuning_actions_panel != null:
		var actions_width: float = UI_PLAYTEST_LEFT_WIDTH
		var actions_height: float = 116.0
		_playtest_feedback_tuning_actions_panel.position = Vector2(UI_SAFE_MARGIN, UI_SAFE_MARGIN + 118.0)
		_playtest_feedback_tuning_actions_panel.size = Vector2(actions_width, actions_height)
		_apply_feedback_tuning_actions_child_layout(actions_width, actions_height)

	if _playtest_guide_panel != null:
		var left_column_right: float = UI_SAFE_MARGIN + UI_PLAYTEST_LEFT_WIDTH
		var center_area_left: float = left_column_right + UI_SAFE_MARGIN
		var center_area_right: float = right_column_x - UI_SAFE_MARGIN
		var center_area_width: float = maxf(center_area_right - center_area_left, 360.0)
		var guide_width: float = minf(560.0, center_area_width)
		var guide_height: float = 220.0
		var guide_x: float = center_area_left + maxf((center_area_width - guide_width) * 0.5, 0.0)
		var guide_y: float = maxf(UI_SAFE_MARGIN + 212.0, (viewport_size.y - guide_height) * 0.5)
		_playtest_guide_panel.position = Vector2(guide_x, guide_y)
		_playtest_guide_panel.size = Vector2(guide_width, guide_height)
		_apply_playtest_guide_child_layout(guide_width, guide_height)

	if _playtest_acceptance_viewer_panel != null:
		var viewer_left_column_right: float = UI_SAFE_MARGIN + UI_PLAYTEST_LEFT_WIDTH
		var viewer_center_area_left: float = viewer_left_column_right + UI_SAFE_MARGIN
		var viewer_center_area_right: float = right_column_x - UI_SAFE_MARGIN
		var viewer_center_area_width: float = maxf(viewer_center_area_right - viewer_center_area_left, 360.0)
		var viewer_width: float = minf(420.0, viewer_center_area_width)
		var viewer_height: float = 212.0
		var viewer_x: float = viewer_center_area_left + maxf((viewer_center_area_width - viewer_width) * 0.5, 0.0)
		_playtest_acceptance_viewer_panel.position = Vector2(viewer_x, UI_SAFE_MARGIN)
		_playtest_acceptance_viewer_panel.size = Vector2(viewer_width, viewer_height)
		_apply_acceptance_viewer_child_layout(viewer_width, viewer_height)

	if _playtest_manual_checklist_panel != null:
		var manual_left_column_right: float = UI_SAFE_MARGIN + UI_PLAYTEST_LEFT_WIDTH
		var manual_center_area_left: float = manual_left_column_right + UI_SAFE_MARGIN
		var manual_center_area_right: float = right_column_x - UI_SAFE_MARGIN
		var manual_center_area_width: float = maxf(manual_center_area_right - manual_center_area_left, 360.0)
		var manual_width: float = minf(420.0, manual_center_area_width)
		var manual_height: float = 292.0
		var manual_x: float = manual_center_area_left + maxf((manual_center_area_width - manual_width) * 0.5, 0.0)
		var manual_y: float = UI_SAFE_MARGIN + 224.0
		_playtest_manual_checklist_panel.position = Vector2(manual_x, manual_y)
		_playtest_manual_checklist_panel.size = Vector2(manual_width, manual_height)
		_apply_manual_checklist_child_layout(manual_width, manual_height)

	if _playtest_feedback_panel != null:
		var feedback_left_column_right: float = UI_SAFE_MARGIN + UI_PLAYTEST_LEFT_WIDTH
		var feedback_center_area_left: float = feedback_left_column_right + UI_SAFE_MARGIN
		var feedback_center_area_right: float = right_column_x - UI_SAFE_MARGIN
		var feedback_center_area_width: float = maxf(feedback_center_area_right - feedback_center_area_left, 360.0)
		var feedback_width: float = minf(420.0, feedback_center_area_width)
		var feedback_height: float = 148.0
		var feedback_x: float = feedback_center_area_left + maxf((feedback_center_area_width - feedback_width) * 0.5, 0.0)
		var feedback_y: float = UI_SAFE_MARGIN + 524.0
		_playtest_feedback_panel.position = Vector2(feedback_x, feedback_y)
		_playtest_feedback_panel.size = Vector2(feedback_width, feedback_height)
		_apply_playtest_feedback_child_layout(feedback_width, feedback_height)

	if _playtest_combat_segment_viewer_panel != null:
		var segment_left_column_right: float = UI_SAFE_MARGIN + UI_PLAYTEST_LEFT_WIDTH
		var segment_center_area_left: float = segment_left_column_right + UI_SAFE_MARGIN
		var segment_center_area_right: float = right_column_x - UI_SAFE_MARGIN
		var segment_center_area_width: float = maxf(segment_center_area_right - segment_center_area_left, 360.0)
		var segment_width: float = minf(420.0, segment_center_area_width)
		var segment_height: float = 252.0
		var segment_x: float = segment_center_area_left + maxf((segment_center_area_width - segment_width) * 0.5, 0.0)
		var segment_y: float = UI_SAFE_MARGIN + 248.0
		if playtest_acceptance_viewer_open:
			segment_y = UI_SAFE_MARGIN + 420.0
		_playtest_combat_segment_viewer_panel.position = Vector2(segment_x, segment_y)
		_playtest_combat_segment_viewer_panel.size = Vector2(segment_width, segment_height)
		_apply_combat_segment_viewer_child_layout(segment_width, segment_height)

	if _pause_panel != null:
		_pause_panel.position = Vector2((viewport_size.x - _pause_panel.size.x) * 0.5, (viewport_size.y - _pause_panel.size.y) * 0.5)

	if _save_debug_panel != null:
		_save_debug_panel.position = Vector2(right_column_x, viewport_size.y - UI_SAFE_MARGIN - _save_debug_panel.size.y)


func _apply_formal_playtest_overlay_child_layout(panel_width: float, panel_height: float) -> void:
	if _formal_playtest_status_label != null:
		_formal_playtest_status_label.position = Vector2(14.0, 10.0)
		_formal_playtest_status_label.size = Vector2(panel_width - 28.0, 44.0)
	var button_width: float = (panel_width - 56.0) / 3.0
	if _formal_playtest_restart_button != null:
		_formal_playtest_restart_button.position = Vector2(14.0, panel_height - 40.0)
		_formal_playtest_restart_button.size = Vector2(button_width, 28.0)
	if _formal_playtest_export_button != null:
		_formal_playtest_export_button.position = Vector2(28.0 + button_width, panel_height - 40.0)
		_formal_playtest_export_button.size = Vector2(button_width, 28.0)
	if _formal_playtest_developer_button != null:
		_formal_playtest_developer_button.position = Vector2(42.0 + button_width * 2.0, panel_height - 40.0)
		_formal_playtest_developer_button.size = Vector2(button_width, 28.0)


func _apply_playtest_guide_child_layout(guide_width: float, guide_height: float) -> void:
	if _playtest_guide_panel == null:
		return
	var content_width: float = guide_width - 44.0
	var title_label: Label = _playtest_guide_panel.get_node_or_null("PlaytestGuideTitleLabel") as Label
	if title_label != null:
		title_label.position = Vector2(22.0, 18.0)
		title_label.size = Vector2(content_width, 28.0)
	var body_label: Label = _playtest_guide_panel.get_node_or_null("PlaytestGuideBodyLabel") as Label
	if body_label != null:
		body_label.position = Vector2(22.0, 56.0)
		body_label.size = Vector2(content_width, guide_height - 108.0)
		body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _playtest_start_button != null:
		_playtest_start_button.position = Vector2(22.0, guide_height - 44.0)
		_playtest_start_button.size = Vector2(content_width, 30.0)


func _apply_acceptance_viewer_child_layout(viewer_width: float, viewer_height: float) -> void:
	if _playtest_acceptance_viewer_summary_label == null:
		return
	_playtest_acceptance_viewer_summary_label.position = Vector2(14.0, 10.0)
	_playtest_acceptance_viewer_summary_label.size = Vector2(viewer_width - 28.0, 184.0)
	_playtest_acceptance_viewer_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _playtest_acceptance_artifacts_label != null:
		_playtest_acceptance_artifacts_label.position = Vector2(14.0, 196.0)
		_playtest_acceptance_artifacts_label.size = Vector2(viewer_width - 28.0, viewer_height - 244.0)
		_playtest_acceptance_artifacts_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var button_width: float = (viewer_width - 40.0) * 0.5
	if _playtest_acceptance_evidence_check_button != null:
		_playtest_acceptance_evidence_check_button.position = Vector2(14.0, viewer_height - 38.0)
		_playtest_acceptance_evidence_check_button.size = Vector2(button_width, 28.0)
	if _playtest_acceptance_repair_button != null:
		_playtest_acceptance_repair_button.position = Vector2(26.0 + button_width, viewer_height - 38.0)
		_playtest_acceptance_repair_button.size = Vector2(button_width, 28.0)


func _apply_manual_checklist_child_layout(panel_width: float, panel_height: float) -> void:
	if _playtest_manual_checklist_panel == null:
		return
	if _playtest_manual_checklist_summary_label != null:
		_playtest_manual_checklist_summary_label.position = Vector2(14.0, 10.0)
		_playtest_manual_checklist_summary_label.size = Vector2(panel_width - 28.0, 24.0)
		_playtest_manual_checklist_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var checkbox_width: float = panel_width - 28.0
	var row_y: float = 36.0
	for definition: Dictionary in P0_MANUAL_CHECKLIST_ITEMS:
		var item_id: String = String(definition.get("id", ""))
		var checkbox: CheckBox = _playtest_manual_checklist_checkboxes.get(item_id) as CheckBox
		if checkbox == null:
			continue
		checkbox.position = Vector2(14.0, row_y)
		checkbox.size = Vector2(checkbox_width, 20.0)
		row_y += 22.0
	if _playtest_final_review_status_label != null:
		_playtest_final_review_status_label.position = Vector2(14.0, 150.0)
		_playtest_final_review_status_label.size = Vector2(panel_width - 28.0, 24.0)
		_playtest_final_review_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _playtest_final_review_reviewer_input != null:
		_playtest_final_review_reviewer_input.position = Vector2(14.0, 178.0)
		_playtest_final_review_reviewer_input.size = Vector2(panel_width - 28.0, 28.0)
	if _playtest_final_review_notes_input != null:
		_playtest_final_review_notes_input.position = Vector2(14.0, 212.0)
		_playtest_final_review_notes_input.size = Vector2(panel_width - 28.0, 28.0)
	var button_width: float = (panel_width - 40.0) * 0.5
	if _playtest_final_review_sign_button != null:
		_playtest_final_review_sign_button.position = Vector2(14.0, 250.0)
		_playtest_final_review_sign_button.size = Vector2(button_width, 28.0)
	if _playtest_final_review_clear_button != null:
		_playtest_final_review_clear_button.position = Vector2(26.0 + button_width, 250.0)
		_playtest_final_review_clear_button.size = Vector2(button_width, 28.0)


func _apply_playtest_feedback_child_layout(panel_width: float, panel_height: float) -> void:
	if _playtest_feedback_panel == null:
		return
	if _playtest_feedback_status_label != null:
		_playtest_feedback_status_label.position = Vector2(14.0, 6.0)
		_playtest_feedback_status_label.size = Vector2(panel_width - 28.0, 18.0)
		_playtest_feedback_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var first_row_y: float = 28.0
	var field_gap: float = 10.0
	var small_field_width: float = floor((panel_width - 48.0) / 3.0)
	if _playtest_feedback_tester_input != null:
		_playtest_feedback_tester_input.position = Vector2(14.0, first_row_y)
		_playtest_feedback_tester_input.size = Vector2(small_field_width, 24.0)
	if _playtest_feedback_result_option != null:
		_playtest_feedback_result_option.position = Vector2(14.0 + small_field_width + field_gap, first_row_y)
		_playtest_feedback_result_option.size = Vector2(small_field_width, 24.0)
	if _playtest_feedback_severity_option != null:
		_playtest_feedback_severity_option.position = Vector2(14.0 + (small_field_width + field_gap) * 2.0, first_row_y)
		_playtest_feedback_severity_option.size = Vector2(small_field_width, 24.0)
	if _playtest_feedback_stuck_point_input != null:
		_playtest_feedback_stuck_point_input.position = Vector2(14.0, 56.0)
		_playtest_feedback_stuck_point_input.size = Vector2(panel_width - 28.0, 24.0)
	var split_field_width: float = (panel_width - 40.0) * 0.5
	if _playtest_feedback_combat_feel_input != null:
		_playtest_feedback_combat_feel_input.position = Vector2(14.0, 84.0)
		_playtest_feedback_combat_feel_input.size = Vector2(split_field_width, 24.0)
	if _playtest_feedback_bug_steps_input != null:
		_playtest_feedback_bug_steps_input.position = Vector2(26.0 + split_field_width, 84.0)
		_playtest_feedback_bug_steps_input.size = Vector2(split_field_width, 24.0)
	if _playtest_feedback_save_button != null:
		_playtest_feedback_save_button.position = Vector2(14.0, panel_height - 32.0)
		_playtest_feedback_save_button.size = Vector2(panel_width - 28.0, 24.0)


func _apply_feedback_tuning_actions_child_layout(panel_width: float, panel_height: float) -> void:
	if _playtest_feedback_tuning_actions_panel == null:
		return
	if _playtest_feedback_tuning_actions_summary_label != null:
		_playtest_feedback_tuning_actions_summary_label.position = Vector2(14.0, 6.0)
		_playtest_feedback_tuning_actions_summary_label.size = Vector2(panel_width - 28.0, 18.0)
		_playtest_feedback_tuning_actions_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row_y: float = 28.0
	var button_width: float = 84.0
	var checkbox_width: float = panel_width - 42.0 - button_width
	var action_state: Dictionary = get_p0_feedback_tuning_actions_state()
	var actions: Array = action_state.get("actions", []) as Array
	for action_value: Variant in actions:
		if not action_value is Dictionary:
			continue
		var action: Dictionary = action_value as Dictionary
		var action_id: String = String(action.get("id", ""))
		var checkbox: CheckBox = _playtest_feedback_tuning_action_checkboxes.get(action_id) as CheckBox
		if checkbox == null:
			continue
		checkbox.position = Vector2(14.0, row_y)
		checkbox.size = Vector2(checkbox_width, 20.0)
		var button: Button = _playtest_feedback_tuning_action_buttons.get(action_id) as Button
		if button != null:
			button.position = Vector2(panel_width - 14.0 - button_width, row_y + 1.0)
			button.size = Vector2(button_width, 18.0)
		row_y += 21.0


func _apply_combat_segment_viewer_child_layout(viewer_width: float, viewer_height: float) -> void:
	if _playtest_combat_segment_viewer_summary_label == null:
		return
	_playtest_combat_segment_viewer_summary_label.position = Vector2(14.0, 10.0)
	_playtest_combat_segment_viewer_summary_label.size = Vector2(viewer_width - 28.0, viewer_height - 20.0)
	_playtest_combat_segment_viewer_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _collect_manager_runtime_ui_rects() -> Dictionary:
	var rects: Dictionary = {}
	_add_visible_runtime_ui_rect(rects, "playtest_toolbar", _playtest_toolbar)
	_add_visible_runtime_ui_rect(rects, "playtest_goals_panel", _playtest_goals_panel)
	_add_visible_runtime_ui_rect(rects, "playtest_guide_panel", _playtest_guide_panel)
	_add_visible_runtime_ui_rect(rects, "feedback_tuning_actions_panel", _playtest_feedback_tuning_actions_panel)
	_add_visible_runtime_ui_rect(rects, "acceptance_viewer_panel", _playtest_acceptance_viewer_panel)
	_add_visible_runtime_ui_rect(rects, "manual_checklist_panel", _playtest_manual_checklist_panel)
	_add_visible_runtime_ui_rect(rects, "playtest_feedback_panel", _playtest_feedback_panel)
	_add_visible_runtime_ui_rect(rects, "combat_segments_panel", _playtest_combat_segment_viewer_panel)
	_add_visible_runtime_ui_rect(rects, "debug_hud_toggle_button", _debug_hud_toggle_button)
	_add_visible_runtime_ui_rect(rects, "debug_save_panel", _save_debug_panel)
	_add_visible_runtime_ui_rect(rects, "pause_panel", _pause_panel)
	return rects


func _add_visible_runtime_ui_rect(rects: Dictionary, rect_name: String, control: Control) -> void:
	if control == null or not control.visible:
		return
	rects[rect_name] = control.get_global_rect()


func _get_current_room_runtime_ui_layout_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_runtime_ui_layout_state"):
		return {}
	return current_room.call("get_runtime_ui_layout_state") as Dictionary


func _find_runtime_ui_layout_violations(rects: Dictionary, viewport_size: Vector2) -> Array[String]:
	var violations: Array[String] = []
	for rect_key: Variant in rects.keys():
		var rect_name: String = String(rect_key)
		var rect: Rect2 = rects[rect_name] as Rect2
		if rect.position.x < UI_SAFE_MARGIN:
			violations.append("%s left safe area" % rect_name)
		if rect.position.y < UI_SAFE_MARGIN:
			violations.append("%s top safe area" % rect_name)
		if rect.end.x > viewport_size.x - UI_SAFE_MARGIN:
			violations.append("%s right safe area" % rect_name)
		if rect.end.y > viewport_size.y - UI_SAFE_MARGIN:
			violations.append("%s bottom safe area" % rect_name)

	var names: Array = rects.keys()
	for first_index: int in range(names.size()):
		for second_index: int in range(first_index + 1, names.size()):
			var first_name: String = String(names[first_index])
			var second_name: String = String(names[second_index])
			var first_rect: Rect2 = rects[first_name] as Rect2
			var second_rect: Rect2 = rects[second_name] as Rect2
			if first_rect.intersects(second_rect):
				violations.append("%s overlaps %s" % [first_name, second_name])
	return violations


func _count_debug_runtime_ui_rects(rects: Dictionary) -> int:
	var count: int = 0
	for rect_key: Variant in rects.keys():
		var rect_name: String = String(rect_key)
		if rect_name.begins_with("debug_") or rect_name == "room_tuning_panel" or rect_name == "room_enemy_tuning_panel":
			count += 1
	return count


func _build_playtest_acceptance_package_payload(playtest_report_ok: bool, combat_tuning_report_ok: bool, combat_recap_report_ok: bool, screenshot_records: Array[Dictionary] = []) -> Dictionary:
	return {
		"schema_version": 1,
		"package_type": "p0_playtest_acceptance",
		"exported_at_msec": Time.get_ticks_msec(),
		"current_room_id": current_room_id,
		"metrics": get_playtest_metrics_state(),
		"input_hints": get_playtest_input_hint_state(),
		"save_debug": get_save_debug_state(),
		"room_progress": get_room_progress_state(),
		"runtime_ui_layout_checks": _build_runtime_ui_layout_checks(),
		"screenshot_placeholders": _build_screenshot_package_records(screenshot_records),
		"screenshot_evidence": screenshot_records.duplicate(true),
		"playtest_route_record": _build_playtest_route_record(),
		"guidance_evidence": get_playtest_guidance_evidence_state(),
		"acceptance_walkthrough": get_p0_acceptance_walkthrough_state(),
		"formal_playtest": get_formal_playtest_acceptance_state(),
		"acceptance_autorun": get_p0_acceptance_autorun_state(),
		"combat_recap_record": _build_playtest_combat_recap_record_with_summary(),
		"combat_tuning": _get_current_room_runtime_combat_tuning_state(),
		"enemy_runtime_tuning": _get_current_room_enemy_runtime_tuning_state(),
		"combat_tuning_comparison": _get_current_room_combat_tuning_comparison_state(),
		"manual_checklist": get_p0_manual_checklist_state(),
		"final_review": get_p0_final_review_state(),
		"acceptance_repair": get_playtest_acceptance_repair_state(),
		"acceptance_archive": get_playtest_acceptance_archive_state(),
		"referenced_reports": _build_acceptance_referenced_reports(playtest_report_ok, combat_tuning_report_ok, combat_recap_report_ok),
		"playtest_feedback": get_p0_playtest_feedback_state(),
		"playtest_feedback_analysis": get_p0_playtest_feedback_analysis_state(),
		"feedback_tuning_actions": get_p0_feedback_tuning_actions_state(),
	}


func _build_p0_manual_checklist_state() -> Dictionary:
	var items: Array[Dictionary] = []
	var passed_count: int = 0
	for definition: Dictionary in P0_MANUAL_CHECKLIST_ITEMS:
		var item_id: String = String(definition.get("id", ""))
		var checked: bool = bool(p0_manual_checklist_checked.get(item_id, false))
		if checked:
			passed_count += 1
		items.append({
			"id": item_id,
			"label": String(definition.get("label", item_id)),
			"evidence": String(definition.get("evidence", "")),
			"checked": checked,
			"status": "pass" if checked else "pending",
		})
	var total_count: int = P0_MANUAL_CHECKLIST_ITEMS.size()
	var all_passed: bool = passed_count == total_count and total_count > 0
	var status_text: String = "MANUAL CHECKLIST PASS" if all_passed else "MANUAL CHECKLIST PENDING"
	return {
		"schema_version": 1,
		"status_text": status_text,
		"passed_count": passed_count,
		"total_count": total_count,
		"all_passed": all_passed,
		"items": items,
		"summary_text": "%s | %d/%d" % [status_text, passed_count, total_count],
	}


func _is_p0_manual_checklist_item_id(item_id: String) -> bool:
	for definition: Dictionary in P0_MANUAL_CHECKLIST_ITEMS:
		if String(definition.get("id", "")) == item_id:
			return true
	return false


func _build_p0_final_review_state() -> Dictionary:
	var gate_state: Dictionary = get_p0_acceptance_gate_state()
	var manual_checklist: Dictionary = get_p0_manual_checklist_state()
	var feedback_tuning_actions: Dictionary = get_p0_feedback_tuning_actions_state()
	var automatic_complete: bool = bool(gate_state.get("is_ready_for_review", false))
	var manual_complete: bool = bool(manual_checklist.get("all_passed", false))
	var feedback_action_count: int = int(feedback_tuning_actions.get("action_count", 0))
	var feedback_checked_count: int = int(feedback_tuning_actions.get("checked_count", 0))
	var feedback_open_count: int = int(feedback_tuning_actions.get("open_count", 0))
	var feedback_actions_complete: bool = feedback_action_count == 0 or (feedback_checked_count == feedback_action_count and feedback_open_count == 0)
	var criteria: Array[Dictionary] = [
		{
			"id": "automatic_acceptance_gate",
			"label": "Automatic acceptance gate",
			"complete": automatic_complete,
			"status": "pass" if automatic_complete else "blocked",
			"evidence": String(gate_state.get("status_text", "P0 ACCEPTANCE BLOCKED")),
		},
		{
			"id": "manual_checklist",
			"label": "Manual checklist",
			"complete": manual_complete,
			"status": "pass" if manual_complete else "blocked",
			"evidence": "%d/%d" % [
				int(manual_checklist.get("passed_count", 0)),
				int(manual_checklist.get("total_count", P0_MANUAL_CHECKLIST_ITEMS.size())),
			],
		},
		{
			"id": "feedback_tuning_actions",
			"label": "Feedback tuning actions",
			"complete": feedback_actions_complete,
			"status": "pass" if feedback_actions_complete else "blocked",
			"evidence": "%d/%d open %d" % [
				feedback_checked_count,
				feedback_action_count,
				feedback_open_count,
			],
		},
	]
	var complete_count: int = 0
	for criterion: Dictionary in criteria:
		if bool(criterion.get("complete", false)):
			complete_count += 1
	var total_count: int = criteria.size()
	var ready_to_sign_off: bool = complete_count == total_count
	var reviewer: String = p0_final_review_reviewer.strip_edges()
	var signed_off: bool = ready_to_sign_off and p0_final_review_signed_at_msec > 0 and not reviewer.is_empty()
	var status_text: String = "P0 FINAL REVIEW BLOCKED"
	if signed_off:
		status_text = "P0 FINAL REVIEW SIGNED"
	elif ready_to_sign_off:
		status_text = "P0 FINAL REVIEW READY"
	return {
		"schema_version": 1,
		"status_text": status_text,
		"ready_to_sign_off": ready_to_sign_off,
		"signed_off": signed_off,
		"reviewer": reviewer,
		"notes": p0_final_review_notes,
		"signed_at_msec": p0_final_review_signed_at_msec if signed_off else 0,
		"criteria": criteria,
		"complete_criteria_count": complete_count,
		"total_criteria_count": total_count,
		"acceptance_gate_status": String(gate_state.get("status_text", "P0 ACCEPTANCE BLOCKED")),
		"manual_checklist_status": String(manual_checklist.get("status_text", "MANUAL CHECKLIST PENDING")),
		"feedback_tuning_actions_status": String(feedback_tuning_actions.get("status_text", "FEEDBACK ACTIONS EMPTY")),
		"summary_text": "%s | %d/%d | %s" % [
			status_text,
			complete_count,
			total_count,
			reviewer if signed_off else "unsigned",
		],
	}


func _build_p0_acceptance_gate_state_from_package(package: Dictionary, evidence_check: Dictionary) -> Dictionary:
	return _build_p0_acceptance_gate_state(
		package.get("playtest_route_record", {}) as Dictionary,
		package.get("combat_recap_record", {}) as Dictionary,
		evidence_check,
		package.get("screenshot_evidence", []) as Array
	)


func _build_p0_release_checklist_state_from_package(package: Dictionary) -> Dictionary:
	var formal_playtest: Dictionary = package.get("formal_playtest", {}) as Dictionary
	var acceptance_walkthrough: Dictionary = package.get("acceptance_walkthrough", {}) as Dictionary
	var acceptance_autorun: Dictionary = package.get("acceptance_autorun", {}) as Dictionary
	var evidence_check: Dictionary = package.get("acceptance_evidence_check", {}) as Dictionary
	var acceptance_gate: Dictionary = package.get("acceptance_gate", {}) as Dictionary
	var layout_checks: Dictionary = package.get("runtime_ui_layout_checks", {}) as Dictionary
	var screenshot_records: Array = package.get("screenshot_evidence", []) as Array
	var walkthrough_complete_count: int = int(acceptance_walkthrough.get("complete_step_count", 0))
	var walkthrough_step_count: int = int(acceptance_walkthrough.get("step_count", 0))
	var formal_complete: bool = String(formal_playtest.get("status_text", "")) == "FORMAL COMPLETE" and bool(formal_playtest.get("formal_complete", false))
	var formal_evidence_exported: bool = String(formal_playtest.get("evidence_status_text", "")) == "EVIDENCE EXPORTED"
	var walkthrough_ready: bool = String(acceptance_walkthrough.get("status_text", "")) == "WALKTHROUGH READY" \
			and walkthrough_step_count > 0 \
			and walkthrough_complete_count == walkthrough_step_count
	var boss_route_closed: bool = bool(acceptance_autorun.get("boss_defeated", false)) and bool(acceptance_autorun.get("returned_start_room", false))
	var evidence_valid: bool = bool(evidence_check.get("is_valid", false)) and String(evidence_check.get("status_text", "")).contains("PASS")
	var screenshots_captured: bool = _release_checklist_screenshots_captured(screenshot_records)
	var layouts_valid: bool = _release_checklist_layouts_valid(layout_checks)
	var acceptance_gate_ready: bool = bool(acceptance_gate.get("is_ready_for_review", false)) and String(acceptance_gate.get("status_text", "")) == "P0 ACCEPTANCE PASS"
	var items: Array[Dictionary] = [
		_build_p0_release_checklist_item("formal_complete", "Formal playtest complete", formal_complete, String(formal_playtest.get("summary_text", ""))),
		_build_p0_release_checklist_item("formal_evidence_exported", "Formal evidence exported", formal_evidence_exported, String(formal_playtest.get("evidence_status_text", ""))),
		_build_p0_release_checklist_item("walkthrough_ready", "Walkthrough ready", walkthrough_ready, "%s %d/%d" % [
			String(acceptance_walkthrough.get("status_text", "")),
			walkthrough_complete_count,
			walkthrough_step_count,
		]),
		_build_p0_release_checklist_item("boss_route_closed", "Boss route closed", boss_route_closed, "Boss %s | Return %s" % [
			"yes" if bool(acceptance_autorun.get("boss_defeated", false)) else "no",
			"yes" if bool(acceptance_autorun.get("returned_start_room", false)) else "no",
		]),
		_build_p0_release_checklist_item("evidence_valid", "Evidence check pass", evidence_valid, String(evidence_check.get("summary_text", ""))),
		_build_p0_release_checklist_item("screenshots_captured", "Screenshots captured", screenshots_captured, "captured %d" % screenshot_records.size()),
		_build_p0_release_checklist_item("layouts_valid", "Runtime layouts valid", layouts_valid, "layouts %d" % layout_checks.size()),
		_build_p0_release_checklist_item("acceptance_gate_ready", "Acceptance gate ready", acceptance_gate_ready, "%s %d/%d" % [
			String(acceptance_gate.get("status_text", "")),
			int(acceptance_gate.get("complete_criteria_count", 0)),
			int(acceptance_gate.get("total_criteria_count", 0)),
		]),
	]
	var complete_item_count: int = 0
	var blocking_items: Array[String] = []
	for item: Dictionary in items:
		if bool(item.get("complete", false)):
			complete_item_count += 1
		else:
			blocking_items.append(String(item.get("id", "")))
	var passed: bool = complete_item_count == items.size()
	var status_text: String = "P0 RELEASE CHECKLIST PASS" if passed else "P0 RELEASE CHECKLIST BLOCKED"
	return {
		"schema_version": 1,
		"checklist_type": "p0_release_checklist",
		"status_text": status_text,
		"is_ready_for_formal_review": passed,
		"complete_item_count": complete_item_count,
		"item_count": items.size(),
		"items": items,
		"blocking_items": blocking_items,
		"summary_text": "%s | %d/%d | blocking %d" % [
			status_text,
			complete_item_count,
			items.size(),
			blocking_items.size(),
		],
	}


func _build_p0_release_checklist_item(item_id: String, label: String, complete: bool, evidence: String) -> Dictionary:
	return {
		"id": item_id,
		"label": label,
		"complete": complete,
		"status": "complete" if complete else "blocked",
		"evidence": evidence,
	}


func _release_checklist_screenshots_captured(records: Array) -> bool:
	if records.size() < 2:
		return false
	var captured_count: int = 0
	for record_value: Variant in records:
		if not record_value is Dictionary:
			continue
		var record: Dictionary = record_value as Dictionary
		if String(record.get("capture_status", "")) == "captured" \
				and bool(record.get("file_exists", false)) \
				and int(record.get("size_bytes", 0)) > 0:
			captured_count += 1
	return captured_count >= 2


func _release_checklist_layouts_valid(layout_checks: Dictionary) -> bool:
	if layout_checks.size() < 2:
		return false
	var valid_count: int = 0
	for layout_key: Variant in layout_checks.keys():
		var layout_state: Dictionary = layout_checks.get(layout_key, {}) as Dictionary
		if not bool(layout_state.get("is_valid", false)):
			return false
		valid_count += 1
	return valid_count >= 2


func _build_p0_playtest_handoff_state_from_package(package: Dictionary) -> Dictionary:
	var release_checklist: Dictionary = package.get("release_checklist", {}) as Dictionary
	var acceptance_gate: Dictionary = package.get("acceptance_gate", {}) as Dictionary
	var formal_playtest: Dictionary = package.get("formal_playtest", {}) as Dictionary
	var acceptance_walkthrough: Dictionary = package.get("acceptance_walkthrough", {}) as Dictionary
	var acceptance_autorun: Dictionary = package.get("acceptance_autorun", {}) as Dictionary
	var evidence_paths: Dictionary = {
		"package_json": playtest_acceptance_package_export_path,
		"index_markdown": playtest_acceptance_index_export_path,
		"history_json": playtest_acceptance_history_export_path,
		"handoff_markdown": p0_playtest_handoff_export_path,
		"screenshot_1280x720": "user://p0_acceptance_1280x720.png",
		"screenshot_1920x1080": "user://p0_acceptance_1920x1080.png",
		"archive_root": playtest_acceptance_archive_root_path,
	}
	var launch_steps: Array[String] = [
		"Open the Godot project at E:/play/oyq/oyq.",
		"Run res://Scenes/Managers/RoomTransitionManager.tscn or use the P0 debug room scene.",
		"Press FORMAL in the developer toolbar, then START the formal run.",
		"After FORMAL COMPLETE, press EXPORT in the formal overlay to regenerate evidence.",
	]
	var playtest_goals: Array[String] = [
		"Clear the P0 enemy room with AshCrawler, AshMoth, CaveBat, CrystalSpider, and GraveGargoyle.",
		"Enter Boss_001 through the unlocked Boss gate.",
		"Defeat Boss_001, collect pending drops, and return to the P0 start room.",
		"Confirm combat feedback, HUD readability, room guidance, and route closure feel understandable.",
	]
	var pass_criteria: Array[String] = [
		"Formal playtest status reaches FORMAL COMPLETE.",
		"Release checklist reaches P0 RELEASE CHECKLIST PASS 8/8.",
		"Acceptance gate reaches P0 ACCEPTANCE PASS.",
		"Boss route records boss_defeated=yes and returned_start_room=yes.",
		"Evidence package, index, history, handoff, and screenshots are present.",
		"Runtime UI layout remains valid at 1280x720 and 1920x1080.",
	]
	var feedback_fields: Array[String] = [
		"Tester name",
		"Build or export timestamp",
		"Completion result",
		"Clear time",
		"Deaths and hit count",
		"Confusing room or UI moment",
		"Combat feel notes",
		"Bug reproduction steps",
	]
	return {
		"schema_version": 1,
		"handoff_type": "p0_playtest_handoff",
		"status_text": p0_playtest_handoff_status_text,
		"export_path": p0_playtest_handoff_export_path,
		"export_count": p0_playtest_handoff_export_count,
		"file_exists": FileAccess.file_exists(p0_playtest_handoff_export_path),
		"size_bytes": _get_file_size_bytes(p0_playtest_handoff_export_path) if FileAccess.file_exists(p0_playtest_handoff_export_path) else 0,
		"audience": "P0 playtesters and acceptance reviewers",
		"launch_steps": launch_steps,
		"playtest_goals": playtest_goals,
		"pass_criteria": pass_criteria,
		"feedback_fields": feedback_fields,
		"evidence_paths": evidence_paths,
		"release_status": String(release_checklist.get("status_text", "P0 RELEASE CHECKLIST BLOCKED")),
		"release_progress": "%d/%d" % [
			int(release_checklist.get("complete_item_count", 0)),
			int(release_checklist.get("item_count", 0)),
		],
		"acceptance_gate_status": String(acceptance_gate.get("status_text", "P0 ACCEPTANCE BLOCKED")),
		"formal_status": String(formal_playtest.get("status_text", "FORMAL DISABLED")),
		"walkthrough_status": String(acceptance_walkthrough.get("status_text", "WALKTHROUGH IN PROGRESS")),
		"autorun_status": String(acceptance_autorun.get("status_text", "AUTORUN READY")),
		"generated_at_msec": Time.get_ticks_msec(),
		"summary_text": "%s | %s | %s" % [
			p0_playtest_handoff_status_text,
			String(release_checklist.get("status_text", "P0 RELEASE CHECKLIST BLOCKED")),
			p0_playtest_handoff_export_path,
		],
	}


func _export_p0_playtest_handoff_from_package(package: Dictionary) -> Dictionary:
	var state: Dictionary = _build_p0_playtest_handoff_state_from_package(package)
	state["status_text"] = "HANDOFF EXPORTED"
	var file: FileAccess = FileAccess.open(p0_playtest_handoff_export_path, FileAccess.WRITE)
	if file == null:
		p0_playtest_handoff_status_text = "HANDOFF EXPORT FAILED"
		return _with_p0_playtest_handoff_file_status(state, p0_playtest_handoff_status_text)
	file.store_string(_build_p0_playtest_handoff_markdown(state))
	file.close()
	p0_playtest_handoff_export_count += 1
	p0_playtest_handoff_status_text = "HANDOFF EXPORTED"
	state["export_count"] = p0_playtest_handoff_export_count
	return _with_p0_playtest_handoff_file_status(state, p0_playtest_handoff_status_text)


func _with_p0_playtest_handoff_file_status(state: Dictionary, status_text: String) -> Dictionary:
	var file_exists: bool = FileAccess.file_exists(p0_playtest_handoff_export_path)
	var size_bytes: int = _get_file_size_bytes(p0_playtest_handoff_export_path) if file_exists else 0
	state["status_text"] = status_text
	state["export_path"] = p0_playtest_handoff_export_path
	state["export_count"] = p0_playtest_handoff_export_count
	state["file_exists"] = file_exists
	state["size_bytes"] = size_bytes
	state["summary_text"] = "%s | %s | %dB" % [
		status_text,
		p0_playtest_handoff_export_path,
		size_bytes,
	]
	return state


func _build_p0_playtest_handoff_markdown(state: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("# P0 Playtest Handoff")
	lines.append("")
	lines.append("- Audience: %s" % String(state.get("audience", "P0 playtesters and acceptance reviewers")))
	lines.append("- Status: %s" % String(state.get("status_text", "HANDOFF PENDING")))
	lines.append("- Release: %s %s" % [
		String(state.get("release_status", "P0 RELEASE CHECKLIST BLOCKED")),
		String(state.get("release_progress", "0/8")),
	])
	lines.append("- Acceptance Gate: %s" % String(state.get("acceptance_gate_status", "P0 ACCEPTANCE BLOCKED")))
	lines.append("- Formal: %s" % String(state.get("formal_status", "FORMAL DISABLED")))
	lines.append("- Walkthrough: %s" % String(state.get("walkthrough_status", "WALKTHROUGH IN PROGRESS")))
	lines.append("- Autorun: %s" % String(state.get("autorun_status", "AUTORUN READY")))
	lines.append("")
	lines.append("## Launch")
	for step: String in state.get("launch_steps", []) as Array:
		lines.append("- %s" % step)
	lines.append("")
	lines.append("## Playtest Goal")
	for goal: String in state.get("playtest_goals", []) as Array:
		lines.append("- %s" % goal)
	lines.append("")
	lines.append("## Pass Criteria")
	for criterion: String in state.get("pass_criteria", []) as Array:
		lines.append("- %s" % criterion)
	lines.append("")
	lines.append("## Evidence Paths")
	var evidence_paths: Dictionary = state.get("evidence_paths", {}) as Dictionary
	for evidence_key: String in _sorted_dictionary_keys(evidence_paths):
		lines.append("- %s: %s" % [evidence_key, String(evidence_paths.get(evidence_key, ""))])
	lines.append("")
	lines.append("## Feedback Record")
	for field: String in state.get("feedback_fields", []) as Array:
		lines.append("- %s:" % field)
	lines.append("")
	return _join_lines(lines)


func _normalize_p0_playtest_feedback_record(feedback: Dictionary) -> Dictionary:
	var tester: String = String(feedback.get("tester", "UNKNOWN TESTER")).strip_edges()
	if tester.is_empty():
		tester = "UNKNOWN TESTER"
	var completion_result: String = String(feedback.get("completion_result", "unknown")).strip_edges()
	if completion_result.is_empty():
		completion_result = "unknown"
	var clear_time_seconds: float = maxf(0.0, float(feedback.get("clear_time_seconds", 0.0)))
	var hit_count: int = maxi(0, int(feedback.get("hit_count", 0)))
	var death_count: int = maxi(0, int(feedback.get("death_count", 0)))
	var release_checklist: Dictionary = get_p0_release_checklist_state()
	return {
		"schema_version": 1,
		"tester": tester,
		"completion_result": completion_result,
		"clear_time_seconds": clear_time_seconds,
		"hit_count": hit_count,
		"death_count": death_count,
		"stuck_point": String(feedback.get("stuck_point", "")).strip_edges(),
		"combat_feel": String(feedback.get("combat_feel", "")).strip_edges(),
		"bug_steps": String(feedback.get("bug_steps", "")).strip_edges(),
		"severity": String(feedback.get("severity", "none")).strip_edges(),
		"notes": String(feedback.get("notes", "")).strip_edges(),
		"current_room_id": current_room_id,
		"release_status": String(release_checklist.get("status_text", "P0 RELEASE CHECKLIST BLOCKED")),
		"package_path": playtest_acceptance_package_export_path,
		"handoff_path": p0_playtest_handoff_export_path,
		"recorded_at_msec": Time.get_ticks_msec(),
	}


func _extract_p0_playtest_feedback_records(records: Array) -> Array[Dictionary]:
	var extracted: Array[Dictionary] = []
	for record_value: Variant in records:
		if not record_value is Dictionary:
			continue
		extracted.append((record_value as Dictionary).duplicate(true))
	return extracted


func _build_p0_playtest_feedback_state_from_records(records: Array[Dictionary], status_text: String) -> Dictionary:
	var latest_record: Dictionary = {}
	if not records.is_empty():
		latest_record = records[records.size() - 1].duplicate(true)
	var active_status: String = status_text
	if records.is_empty():
		active_status = "FEEDBACK EMPTY"
	elif active_status.is_empty() or active_status == "FEEDBACK EMPTY":
		active_status = "FEEDBACK RECORDED"
	return {
		"schema_version": 1,
		"feedback_type": "p0_playtest_feedback",
		"status_text": active_status,
		"export_path": p0_playtest_feedback_export_path,
		"export_count": p0_playtest_feedback_export_count,
		"record_count": records.size(),
		"records": records.duplicate(true),
		"latest_record": latest_record,
		"file_exists": FileAccess.file_exists(p0_playtest_feedback_export_path),
		"size_bytes": _get_file_size_bytes(p0_playtest_feedback_export_path) if FileAccess.file_exists(p0_playtest_feedback_export_path) else 0,
		"summary_text": _build_p0_playtest_feedback_summary_text(active_status, records.size(), latest_record),
	}


func _build_p0_playtest_feedback_summary_text(status_text: String, record_count: int, latest_record: Dictionary) -> String:
	return "%s | records %d | %s | %s" % [
		status_text,
		record_count,
		String(latest_record.get("tester", "none")),
		String(latest_record.get("completion_result", "none")),
	]


func _write_p0_playtest_feedback_state_file(state: Dictionary) -> Dictionary:
	var writable_state: Dictionary = state.duplicate(true)
	writable_state["export_count"] = p0_playtest_feedback_export_count + 1
	var file: FileAccess = FileAccess.open(p0_playtest_feedback_export_path, FileAccess.WRITE)
	if file == null:
		p0_playtest_feedback_status_text = "FEEDBACK EXPORT FAILED"
		return _with_p0_playtest_feedback_file_status(writable_state, p0_playtest_feedback_status_text)
	file.store_string(JSON.stringify(writable_state, "\t"))
	file.close()
	p0_playtest_feedback_export_count += 1
	p0_playtest_feedback_status_text = String(writable_state.get("status_text", "FEEDBACK RECORDED"))
	var persisted_state: Dictionary = _with_p0_playtest_feedback_file_status(writable_state, p0_playtest_feedback_status_text)
	var update_file: FileAccess = FileAccess.open(p0_playtest_feedback_export_path, FileAccess.WRITE)
	if update_file != null:
		update_file.store_string(JSON.stringify(persisted_state, "\t"))
		update_file.close()
	return persisted_state


func _with_p0_playtest_feedback_file_status(state: Dictionary, status_text: String) -> Dictionary:
	var file_exists: bool = FileAccess.file_exists(p0_playtest_feedback_export_path)
	var size_bytes: int = _get_file_size_bytes(p0_playtest_feedback_export_path) if file_exists else 0
	state["status_text"] = status_text
	state["export_path"] = p0_playtest_feedback_export_path
	state["export_count"] = p0_playtest_feedback_export_count
	state["file_exists"] = file_exists
	state["size_bytes"] = size_bytes
	state["summary_text"] = _build_p0_playtest_feedback_summary_text(
		status_text,
		int(state.get("record_count", 0)),
		state.get("latest_record", {}) as Dictionary
	)
	return state


func _build_p0_playtest_feedback_analysis_state(feedback_state: Dictionary) -> Dictionary:
	var records: Array[Dictionary] = _extract_p0_playtest_feedback_records(feedback_state.get("records", []) as Array)
	var record_count: int = records.size()
	var completion_counts: Dictionary = {
		"completed": 0,
		"partial": 0,
		"blocked": 0,
		"other": 0,
	}
	var severity_counts: Dictionary = {
		"low": 0,
		"medium": 0,
		"high": 0,
		"other": 0,
	}
	var stuck_counts: Dictionary = {}
	var blocker_count: int = 0
	var clear_time_total: float = 0.0
	var clear_time_sample_count: int = 0
	var hit_total: int = 0
	var death_total: int = 0
	var top_stuck_point: String = ""
	var top_stuck_count: int = 0

	for record: Dictionary in records:
		var completion_result: String = String(record.get("completion_result", "unknown"))
		if completion_counts.has(completion_result):
			completion_counts[completion_result] = int(completion_counts.get(completion_result, 0)) + 1
		else:
			completion_counts["other"] = int(completion_counts.get("other", 0)) + 1

		var severity: String = String(record.get("severity", "unknown"))
		if severity_counts.has(severity):
			severity_counts[severity] = int(severity_counts.get(severity, 0)) + 1
		else:
			severity_counts["other"] = int(severity_counts.get("other", 0)) + 1

		if completion_result == "blocked" or severity == "high":
			blocker_count += 1

		var clear_time_seconds: float = float(record.get("clear_time_seconds", 0.0))
		if clear_time_seconds > 0.0:
			clear_time_total += clear_time_seconds
			clear_time_sample_count += 1

		hit_total += int(record.get("hit_count", 0))
		death_total += int(record.get("death_count", 0))

		var stuck_point: String = String(record.get("stuck_point", "")).strip_edges()
		if not stuck_point.is_empty() and stuck_point.to_lower() != "none":
			var stuck_count: int = int(stuck_counts.get(stuck_point, 0)) + 1
			stuck_counts[stuck_point] = stuck_count
			if stuck_count > top_stuck_count:
				top_stuck_count = stuck_count
				top_stuck_point = stuck_point

	var average_clear_time_seconds: float = 0.0
	if clear_time_sample_count > 0:
		average_clear_time_seconds = clear_time_total / float(clear_time_sample_count)
	var average_hit_count: float = 0.0
	var average_death_count: float = 0.0
	if record_count > 0:
		average_hit_count = float(hit_total) / float(record_count)
		average_death_count = float(death_total) / float(record_count)

	var status_text: String = "FEEDBACK ANALYSIS EMPTY"
	var recommended_action: String = "Collect at least one playtest record before comparing feedback."
	if record_count > 0:
		if blocker_count > 0:
			status_text = "FEEDBACK NEEDS ACTION"
			recommended_action = "Review blocker feedback before P0 signoff."
		elif int(severity_counts.get("medium", 0)) > 0 or int(completion_counts.get("partial", 0)) > 0:
			status_text = "FEEDBACK WATCH"
			recommended_action = "Run one more comparison pass after tuning the watched issues."
		else:
			status_text = "FEEDBACK HEALTHY"
			recommended_action = "Ready for the next external P0 pass."

	var latest_record: Dictionary = {}
	if not records.is_empty():
		latest_record = records[records.size() - 1].duplicate(true)

	return {
		"schema_version": 1,
		"analysis_type": "p0_playtest_feedback_analysis",
		"status_text": status_text,
		"record_count": record_count,
		"completion_counts": completion_counts,
		"severity_counts": severity_counts,
		"blocker_count": blocker_count,
		"average_clear_time_seconds": average_clear_time_seconds,
		"average_hit_count": average_hit_count,
		"average_death_count": average_death_count,
		"top_stuck_point": top_stuck_point,
		"top_stuck_count": top_stuck_count,
		"stuck_counts": stuck_counts,
		"latest_tester": String(latest_record.get("tester", "")),
		"latest_result": String(latest_record.get("completion_result", "")),
		"recommended_action": recommended_action,
		"summary_text": _build_p0_playtest_feedback_analysis_summary_text(status_text, blocker_count, average_clear_time_seconds),
	}


func _build_p0_playtest_feedback_analysis_summary_text(status_text: String, blocker_count: int, average_clear_time_seconds: float) -> String:
	return "%s | blockers %d | avg clear %.1fs" % [
		status_text,
		blocker_count,
		average_clear_time_seconds,
	]


func _build_p0_feedback_tuning_actions_state(feedback_state: Dictionary, analysis_state: Dictionary) -> Dictionary:
	var records: Array[Dictionary] = _extract_p0_playtest_feedback_records(feedback_state.get("records", []) as Array)
	var action_definitions: Array[Dictionary] = []
	var blocker_count: int = int(analysis_state.get("blocker_count", 0))
	if blocker_count > 0:
		action_definitions.append(_build_p0_feedback_tuning_action_definition(
			"review_blocker_feedback",
			"Review blocker feedback",
			"P0",
			"Blocker feedback must be reviewed before P0 signoff.",
			"%d blocker records" % blocker_count
		))

	var top_stuck_point: String = String(analysis_state.get("top_stuck_point", "")).strip_edges()
	if not top_stuck_point.is_empty():
		action_definitions.append(_build_p0_feedback_tuning_action_definition(
			"clarify_repeated_stuck_point",
			"Clarify repeated stuck point",
			"P0",
			"Add route guidance, encounter spacing, or reset affordance for the repeated stuck point.",
			top_stuck_point
		))

	var pressure_text: String = _find_feedback_text_containing(records, ["pressure", "压迫", "too high", "过高", "stone"])
	if not pressure_text.is_empty():
		action_definitions.append(_build_p0_feedback_tuning_action_definition(
			"tune_heavy_enemy_pressure",
			"Tune heavy enemy pressure",
			"P0",
			"Revisit enemy windup, damage, knockback, or cooldown for pressure complaints.",
			pressure_text,
			"apply_combat_tuning_preset",
			"fast_pace",
			"APPLY FAST"
		))

	var reset_text: String = _find_feedback_bug_text_containing(records, ["safe reset", "reset", "复位", "重置"])
	if not reset_text.is_empty():
		action_definitions.append(_build_p0_feedback_tuning_action_definition(
			"verify_safe_reset_prompt",
			"Verify safe reset prompt",
			"P0",
			"Make the safety reset path visible and retest it from the reported situation.",
			reset_text
		))

	var actions: Array[Dictionary] = []
	var checked_count: int = 0
	for definition: Dictionary in action_definitions:
		var action_id: String = String(definition.get("id", ""))
		var checked: bool = bool(p0_feedback_tuning_action_checked.get(action_id, false))
		var action: Dictionary = definition.duplicate(true)
		action["checked"] = checked
		action["status"] = "checked" if checked else "open"
		if checked:
			checked_count += 1
		actions.append(action)

	var action_count: int = actions.size()
	var open_count: int = action_count - checked_count
	var status_text: String = "FEEDBACK ACTIONS EMPTY"
	if action_count > 0:
		status_text = "FEEDBACK ACTIONS COMPLETE" if checked_count == action_count else "FEEDBACK ACTIONS OPEN"
	return {
		"schema_version": 1,
		"queue_type": "p0_feedback_tuning_actions",
		"status_text": status_text,
		"source_analysis_status": String(analysis_state.get("status_text", "FEEDBACK ANALYSIS EMPTY")),
		"action_count": action_count,
		"checked_count": checked_count,
		"open_count": open_count,
		"priority_counts": _count_p0_feedback_tuning_action_priorities(actions),
		"actions": actions,
		"summary_text": _build_p0_feedback_tuning_actions_summary_text(status_text, checked_count, action_count, actions),
	}


func _build_p0_feedback_tuning_action_definition(
		action_id: String,
		label_text: String,
		priority: String,
		evidence: String,
		target_text: String,
		quick_action_operation: String = "",
		quick_action_preset_id: String = "",
		quick_action_label: String = ""
) -> Dictionary:
	return {
		"id": action_id,
		"label": label_text,
		"priority": priority,
		"source": "playtest_feedback_analysis",
		"evidence": evidence,
		"target_text": target_text,
		"quick_action_operation": quick_action_operation,
		"quick_action_preset_id": quick_action_preset_id,
		"quick_action_label": quick_action_label,
		"quick_action_enabled": not quick_action_operation.is_empty(),
	}


func _count_p0_feedback_tuning_action_priorities(actions: Array[Dictionary]) -> Dictionary:
	var counts: Dictionary = {}
	for action: Dictionary in actions:
		var priority: String = String(action.get("priority", "P1"))
		counts[priority] = int(counts.get(priority, 0)) + 1
	return counts


func _build_p0_feedback_tuning_actions_summary_text(status_text: String, checked_count: int, action_count: int, actions: Array[Dictionary]) -> String:
	var priority_counts: Dictionary = _count_p0_feedback_tuning_action_priorities(actions)
	return "%s | %d/%d | P0 %d" % [
		status_text,
		checked_count,
		action_count,
		int(priority_counts.get("P0", 0)),
	]


func _p0_feedback_tuning_action_state_has_id(action_state: Dictionary, action_id: String) -> bool:
	return not _get_p0_feedback_tuning_action_from_state(action_state, action_id).is_empty()


func _get_p0_feedback_tuning_action_from_state(action_state: Dictionary, action_id: String) -> Dictionary:
	var actions: Array = action_state.get("actions", []) as Array
	for action_value: Variant in actions:
		if not action_value is Dictionary:
			continue
		var action: Dictionary = action_value as Dictionary
		if String(action.get("id", "")) == action_id:
			return action
	return {}


func _find_feedback_text_containing(records: Array[Dictionary], terms: Array[String]) -> String:
	for record: Dictionary in records:
		var combined_text: String = "%s %s %s" % [
			String(record.get("combat_feel", "")),
			String(record.get("notes", "")),
			String(record.get("stuck_point", "")),
		]
		if _text_contains_any_term(combined_text, terms):
			return String(record.get("combat_feel", combined_text)).strip_edges()
	return ""


func _find_feedback_bug_text_containing(records: Array[Dictionary], terms: Array[String]) -> String:
	for record: Dictionary in records:
		var bug_text: String = String(record.get("bug_steps", "")).strip_edges()
		if _text_contains_any_term(bug_text, terms):
			return bug_text
	return ""


func _text_contains_any_term(text: String, terms: Array[String]) -> bool:
	var normalized_text: String = text.to_lower()
	for term: String in terms:
		if normalized_text.contains(term.to_lower()):
			return true
	return false


func _build_default_p0_acceptance_autorun_state() -> Dictionary:
	var route_record: Dictionary = _build_playtest_route_record()
	var metrics: Dictionary = get_playtest_metrics_state()
	var walkthrough_state: Dictionary = get_p0_acceptance_walkthrough_state()
	return {
		"schema_version": 1,
		"status_text": "AUTORUN READY",
		"running": false,
		"run_count": playtest_acceptance_autorun_count,
		"package_exported": false,
		"gate_ready": false,
		"gate_status": String(get_p0_acceptance_gate_state().get("status_text", "P0 ACCEPTANCE BLOCKED")),
		"route_status": String(route_record.get("route_status", "in_progress")),
		"complete_step_count": int(route_record.get("complete_step_count", 0)),
		"total_step_count": int(route_record.get("total_step_count", 0)),
		"defeated_count": int(metrics.get("defeated_count", 0)),
		"boss_defeated": false,
		"returned_start_room": false,
		"current_room_id": current_room_id,
		"walkthrough_status": String(walkthrough_state.get("status_text", "WALKTHROUGH IN PROGRESS")),
		"walkthrough_complete_step_count": int(walkthrough_state.get("complete_step_count", 0)),
		"walkthrough_step_count": int(walkthrough_state.get("step_count", 0)),
		"errors": [],
		"summary_text": "AUTORUN READY",
	}


func _build_default_playtest_acceptance_repair_state() -> Dictionary:
	var failure_diagnosis: Dictionary = get_playtest_acceptance_failure_diagnosis_state()
	return {
		"schema_version": 1,
		"status_text": "REPAIR READY",
		"running": false,
		"package_exported": false,
		"evidence_valid": bool(get_playtest_acceptance_evidence_check_state().get("is_valid", false)),
		"failure_diagnosis": failure_diagnosis.duplicate(true),
		"errors": [],
		"repaired_at_msec": 0,
		"summary_text": "REPAIR READY | Diagnosis %s" % String(failure_diagnosis.get("status_text", "DIAGNOSIS ACTION REQUIRED")),
	}


func _build_default_playtest_acceptance_archive_state() -> Dictionary:
	return {
		"schema_version": 1,
		"archive_type": "p0_playtest_acceptance_archive",
		"status_text": "ARCHIVE READY",
		"archive_id": "",
		"archive_dir": "",
		"manifest_path": "",
		"export_count": playtest_acceptance_archive_export_count,
		"source_artifact_count": 0,
		"copied_count": 0,
		"artifacts": [],
		"acceptance_gate": get_p0_acceptance_gate_state(),
		"failure_diagnosis": get_playtest_acceptance_failure_diagnosis_state(),
		"repair": get_playtest_acceptance_repair_state(),
		"errors": [],
		"exported_at_msec": 0,
		"summary_text": "ARCHIVE READY",
	}


func _run_p0_acceptance_autorun_clear_room(errors: Array[String]) -> void:
	if current_room == null or not is_instance_valid(current_room):
		errors.append("missing current room")
		return

	var player: Node2D = _get_current_player_node() as Node2D
	if player == null:
		errors.append("missing player")
		return

	var stats: Resource = player.get("stats") as Resource
	var original_attack_power: int = -1
	if stats != null:
		original_attack_power = int(stats.get("attack_power"))
		stats.set("attack_power", 999)
	var hitbox_manager: Node = player.get_node_or_null("HitboxManager")
	var original_hitbox_damage: int = -1
	if hitbox_manager != null:
		original_hitbox_damage = int(hitbox_manager.get("default_damage"))
		hitbox_manager.set("default_damage", 999)

	var enemies: Array[Node2D] = _get_current_room_alive_p0_enemies()
	for enemy: Node2D in enemies:
		if enemy == null or not is_instance_valid(enemy) or bool(enemy.get("is_dead")):
			continue
		player.global_position = enemy.global_position + Vector2(-68.0, 0.0)
		if player.has_method("set_facing_direction"):
			player.call("set_facing_direction", 1.0, true)
		player.call("play_action", "attack")
		_set_actor_first_active_attack_frame(player)
		var hit_ok: bool = bool(player.call("try_attack_target", enemy))
		if not hit_ok:
			errors.append("failed to hit %s" % enemy.name)
		elif not bool(enemy.get("is_dead")):
			errors.append("failed to defeat %s" % enemy.name)

	if current_room.has_method("collect_all_pending_drops"):
		current_room.call("collect_all_pending_drops", player)

	if stats != null and original_attack_power > 0:
		stats.set("attack_power", original_attack_power)
	if hitbox_manager != null and original_hitbox_damage > 0:
		hitbox_manager.set("default_damage", original_hitbox_damage)

	var route_record: Dictionary = _build_playtest_route_record()
	if String(route_record.get("route_status", "in_progress")) != "complete":
		errors.append("route incomplete %d/%d" % [
			int(route_record.get("complete_step_count", 0)),
			int(route_record.get("total_step_count", 0)),
		])


func _run_p0_acceptance_autorun_boss_route(errors: Array[String]) -> Dictionary:
	var result: Dictionary = {
		"entered_boss_room": false,
		"boss_defeated": false,
		"returned_start_room": false,
		"current_room_id": current_room_id,
	}
	if current_room == null or not is_instance_valid(current_room):
		errors.append("missing current room before boss route")
		return result
	if current_room_id != P0_WALKTHROUGH_START_ROOM_ID:
		errors.append("boss route expected start room, got %s" % current_room_id)
		return result
	if not current_room.has_method("handle_boss_gate_interact"):
		errors.append("current room missing boss gate interaction")
		return result

	var player: Node2D = _get_current_player_node() as Node2D
	if player == null:
		errors.append("missing player before boss gate")
		return result
	var boss_gate: Area2D = current_room.get_node_or_null("BossGate") as Area2D
	if boss_gate == null:
		errors.append("missing BossGate")
		return result

	player.global_position = boss_gate.global_position
	var boss_gate_ok: bool = bool(current_room.call("handle_boss_gate_interact"))
	if not boss_gate_ok:
		errors.append("failed to activate BossGate")
		return result
	if not _finish_pending_transition_immediately(P0_WALKTHROUGH_BOSS_ROOM_ID, errors):
		result["current_room_id"] = current_room_id
		return result
	result["entered_boss_room"] = true

	var boss_player: Node2D = _get_current_player_node() as Node2D
	var boss: Node2D = current_room.get_node_or_null("BossRoot/Boss001") as Node2D
	if boss_player == null:
		errors.append("missing player in Boss room")
		result["current_room_id"] = current_room_id
		return result
	if boss == null:
		errors.append("missing Boss_001")
		result["current_room_id"] = current_room_id
		return result

	_boost_player_attack_for_autorun(boss_player)
	boss_player.global_position = boss.global_position + Vector2(-80.0, 0.0)
	if boss_player.has_method("set_facing_direction"):
		boss_player.call("set_facing_direction", 1.0, true)
	boss_player.call("play_action", "attack")
	_set_actor_first_active_attack_frame(boss_player)
	var boss_hit_ok: bool = bool(boss_player.call("try_attack_target", boss))
	if not boss_hit_ok:
		errors.append("failed to hit Boss_001")
	elif not bool(boss.get("is_dead")):
		errors.append("failed to defeat Boss_001")
	_capture_current_room_guidance_evidence()

	var boss_state: Dictionary = {}
	if current_room.has_method("get_boss_encounter_state"):
		boss_state = current_room.call("get_boss_encounter_state") as Dictionary
	result["boss_defeated"] = bool(boss_state.get("boss_defeated", bool(boss.get("is_dead"))))
	if not bool(result.get("boss_defeated", false)):
		result["current_room_id"] = current_room_id
		return result

	if current_room.has_method("collect_all_pending_drops"):
		current_room.call("collect_all_pending_drops", boss_player)
	var return_gate: Area2D = current_room.get_node_or_null("ExitGate") as Area2D
	if return_gate == null:
		errors.append("missing Boss return gate")
		result["current_room_id"] = current_room_id
		return result
	if not current_room.has_method("handle_exit_gate_interact"):
		errors.append("Boss room missing return gate interaction")
		result["current_room_id"] = current_room_id
		return result
	boss_player.global_position = return_gate.global_position
	var return_gate_ok: bool = bool(current_room.call("handle_exit_gate_interact"))
	if not return_gate_ok:
		errors.append("failed to activate Boss return gate")
		result["current_room_id"] = current_room_id
		return result
	_finish_pending_transition_immediately(P0_WALKTHROUGH_START_ROOM_ID, errors)
	result["returned_start_room"] = current_room_id == P0_WALKTHROUGH_START_ROOM_ID
	result["current_room_id"] = current_room_id
	return result


func _finish_pending_transition_immediately(expected_room_id: String, errors: Array[String]) -> bool:
	if is_transitioning:
		var target_room_id: String = pending_room_id
		var entry_reason: String = transition_reason
		var entry_spawn_id: String = pending_entry_spawn_id
		_finish_transition_to_room(target_room_id, entry_reason, entry_spawn_id)
	if current_room_id != expected_room_id:
		errors.append("transition expected %s, got %s" % [expected_room_id, current_room_id])
		return false
	return true


func _boost_player_attack_for_autorun(player: Node) -> void:
	if player == null:
		return
	var stats: Resource = player.get("stats") as Resource
	if stats != null:
		stats.set("attack_power", 999)
	var hitbox_manager: Node = player.get_node_or_null("HitboxManager")
	if hitbox_manager != null:
		hitbox_manager.set("default_damage", 999)


func _get_current_room_alive_p0_enemies() -> Array[Node2D]:
	var enemies: Array[Node2D] = []
	if current_room == null or not is_instance_valid(current_room):
		return enemies
	for node: Node in get_tree().get_nodes_in_group("p0_enemy"):
		if not is_instance_valid(node):
			continue
		if not node is Node2D:
			continue
		if node != current_room and not current_room.is_ancestor_of(node):
			continue
		if bool(node.get("is_dead")):
			continue
		enemies.append(node as Node2D)
	return enemies


func _set_actor_first_active_attack_frame(actor: Node) -> void:
	if actor == null or not actor.has_method("get_animation_combat_state"):
		return
	var animation_state: Dictionary = actor.call("get_animation_combat_state") as Dictionary
	var active_frames: Array = animation_state.get("attack_active_frames", []) as Array
	if active_frames.is_empty():
		return
	var sprite: AnimatedSprite2D = actor.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite != null:
		sprite.frame = int(active_frames[0])
	if actor.has_method("update_combat_debug_view"):
		actor.call("update_combat_debug_view")


func _build_p0_acceptance_gate_state(route_record: Dictionary, recap_record: Dictionary, evidence_check: Dictionary, screenshot_records: Array) -> Dictionary:
	var route_complete: bool = String(route_record.get("route_status", "in_progress")) == "complete"
	var combat_clear: bool = String(recap_record.get("combat_outcome", "in_progress")) == "clear"
	var evidence_valid: bool = bool(evidence_check.get("is_valid", false))
	var screenshot_count: int = screenshot_records.size()
	var valid_layout_count: int = _count_valid_layout_values(screenshot_records)
	var layouts_valid: bool = screenshot_count >= 2 and valid_layout_count >= 2
	var criteria: Array[Dictionary] = [
		_build_acceptance_gate_criterion(
			"route_complete",
			"Route complete",
			route_complete,
			"%d/%d %s" % [
				int(route_record.get("complete_step_count", 0)),
				int(route_record.get("total_step_count", 0)),
				String(route_record.get("route_status", "in_progress")),
			]
		),
		_build_acceptance_gate_criterion(
			"combat_clear",
			"Combat clear",
			combat_clear,
			String(recap_record.get("combat_outcome", "in_progress")).to_upper()
		),
		_build_acceptance_gate_criterion(
			"evidence_valid",
			"Evidence valid",
			evidence_valid,
			"%s %d/2" % [
				String(evidence_check.get("status_text", "NOT CHECKED")),
				int(evidence_check.get("valid_screenshot_count", 0)),
			]
		),
		_build_acceptance_gate_criterion(
			"layouts_valid",
			"Screenshot layouts valid",
			layouts_valid,
			"%d/%d valid" % [valid_layout_count, maxi(screenshot_count, 2)]
		),
	]
	var complete_count: int = 0
	for criterion: Dictionary in criteria:
		if bool(criterion.get("complete", false)):
			complete_count += 1
	var ready: bool = complete_count == criteria.size()
	var status_text: String = "P0 ACCEPTANCE PASS" if ready else "P0 ACCEPTANCE BLOCKED"
	return {
		"schema_version": 1,
		"gate_id": "p0_acceptance_gate",
		"status_text": status_text,
		"is_ready_for_review": ready,
		"complete_criteria_count": complete_count,
		"total_criteria_count": criteria.size(),
		"criteria": criteria,
		"summary_text": "%s | %d/%d" % [status_text, complete_count, criteria.size()],
	}


func _build_acceptance_gate_criterion(id: String, label: String, complete: bool, evidence: String) -> Dictionary:
	return {
		"id": id,
		"label": label,
		"status": "pass" if complete else "blocked",
		"complete": complete,
		"evidence": evidence,
	}


func _count_valid_layout_values(values: Array) -> int:
	var valid_count: int = 0
	for value: Variant in values:
		if not value is Dictionary:
			continue
		if bool((value as Dictionary).get("layout_valid", false)):
			valid_count += 1
	return valid_count


func _build_playtest_route_record() -> Dictionary:
	var metrics: Dictionary = get_playtest_metrics_state()
	var steps: Array[Dictionary] = _build_playtest_route_steps(metrics)
	var complete_step_count: int = _count_complete_route_steps(steps)
	var total_step_count: int = steps.size()
	var route_status: String = "complete" if complete_step_count == total_step_count else "in_progress"
	return {
		"schema_version": 1,
		"route_type": "p0_playtest_route_record",
		"route_id": "p0_vertical_slice_route",
		"exported_at_msec": Time.get_ticks_msec(),
		"current_room_id": current_room_id,
		"route_status": route_status,
		"complete_step_count": complete_step_count,
		"total_step_count": total_step_count,
		"completion_ratio": float(complete_step_count) / float(maxi(total_step_count, 1)),
		"export_path": playtest_route_export_path,
		"metrics": metrics,
		"steps": steps,
	}


func _build_playtest_route_steps(metrics: Dictionary) -> Array[Dictionary]:
	var defeated_count: int = int(metrics.get("defeated_count", 0))
	var enemy_count: int = int(metrics.get("enemy_count", 0))
	var pending_drop_count: int = int(metrics.get("pending_drop_count", 0))
	var player_soul: int = int(metrics.get("player_soul", 0))
	var clear_reward_claimed: bool = bool(metrics.get("clear_reward_claimed", false))
	var exit_unlocked: bool = bool(metrics.get("exit_unlocked", false))
	var player_spawned: bool = current_room != null and is_instance_valid(current_room) and _get_current_player_node() != null
	return [
		_build_playtest_route_step(
			"spawn_player",
			"Spawn player in P0 test room",
			player_spawned,
			{"current_room_id": current_room_id, "player_hp": int(metrics.get("player_hp", 0))}
		),
		_build_playtest_route_step(
			"defeat_first_enemy",
			"Defeat the first P0 enemy",
			defeated_count >= 1,
			{"defeated_count": defeated_count}
		),
		_build_playtest_route_step(
			"collect_drop_feedback",
			"Verify soul drop feedback appears or is collected",
			pending_drop_count > 0 or player_soul > 0 or clear_reward_claimed,
			{"pending_drop_count": pending_drop_count, "player_soul": player_soul}
		),
		_build_playtest_route_step(
			"clear_room",
			"Clear all P0 enemies and claim room reward",
			clear_reward_claimed or (enemy_count > 0 and defeated_count >= enemy_count),
			{"defeated_count": defeated_count, "enemy_count": enemy_count, "clear_reward_claimed": clear_reward_claimed}
		),
		_build_playtest_route_step(
			"unlock_exit_gate",
			"Unlock the P0 exit gate",
			exit_unlocked,
			{"exit_unlocked": exit_unlocked}
		),
	]


func _build_playtest_route_step(step_id: String, label: String, complete: bool, evidence: Dictionary) -> Dictionary:
	return {
		"id": step_id,
		"label": label,
		"status": "complete" if complete else "pending",
		"complete": complete,
		"evidence": evidence.duplicate(true),
	}


func _count_complete_route_steps(steps: Array[Dictionary]) -> int:
	var count: int = 0
	for step: Dictionary in steps:
		if bool(step.get("complete", false)):
			count += 1
	return count


func _build_runtime_ui_layout_checks() -> Dictionary:
	var original_viewport_size: Vector2 = runtime_ui_viewport_size
	var original_guide_open: bool = playtest_guide_open
	var original_debug_hud_expanded: bool = debug_hud_expanded
	var checks: Dictionary = {}
	playtest_guide_open = false
	debug_hud_expanded = false
	_update_playtest_shell()
	_update_debug_hud_visibility()
	for viewport_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(1920.0, 1080.0)]:
		var state: Dictionary = apply_runtime_ui_layout(viewport_size)
		var viewport_label: String = _viewport_label(viewport_size)
		checks[viewport_label] = {
			"viewport_size": state.get("viewport_size", viewport_size),
			"is_valid": bool(state.get("is_valid", false)),
			"violations": (state.get("violations", []) as Array).duplicate(true),
			"debug_rect_count": int(state.get("debug_rect_count", 0)),
		}
	playtest_guide_open = original_guide_open
	debug_hud_expanded = original_debug_hud_expanded
	_update_playtest_shell()
	_update_debug_hud_visibility()
	apply_runtime_ui_layout(original_viewport_size)
	return checks


func _build_screenshot_placeholder_records() -> Array[Dictionary]:
	return [
		_build_screenshot_placeholder_record(Vector2(1280.0, 720.0)),
		_build_screenshot_placeholder_record(Vector2(1920.0, 1080.0)),
	]


func _build_screenshot_placeholder_record(viewport_size: Vector2) -> Dictionary:
	var viewport_label: String = _viewport_label(viewport_size)
	return {
		"viewport_label": viewport_label,
		"viewport_size": viewport_size,
		"capture_status": "pending_manual_capture",
		"suggested_path": "user://p0_acceptance_%s.png" % viewport_label,
		"purpose": "Manual screenshot for P0 playtest acceptance evidence.",
	}


func _build_screenshot_package_records(screenshot_records: Array[Dictionary]) -> Array[Dictionary]:
	if not screenshot_records.is_empty():
		return screenshot_records.duplicate(true)
	return _build_screenshot_placeholder_records()


func _capture_acceptance_screenshot_records() -> Array[Dictionary]:
	var original_viewport_size: Vector2 = runtime_ui_viewport_size
	var original_guide_open: bool = playtest_guide_open
	var original_debug_hud_expanded: bool = debug_hud_expanded
	var records: Array[Dictionary] = []
	playtest_guide_open = false
	debug_hud_expanded = false
	_update_playtest_shell()
	_update_debug_hud_visibility()

	for viewport_size: Vector2 in [Vector2(1280.0, 720.0), Vector2(1920.0, 1080.0)]:
		var layout_state: Dictionary = apply_runtime_ui_layout(viewport_size)
		records.append(_capture_acceptance_screenshot_record(viewport_size, layout_state))

	playtest_guide_open = original_guide_open
	debug_hud_expanded = original_debug_hud_expanded
	_update_playtest_shell()
	_update_debug_hud_visibility()
	apply_runtime_ui_layout(original_viewport_size)
	return records


func _capture_acceptance_screenshot_record(viewport_size: Vector2, layout_state: Dictionary) -> Dictionary:
	var viewport_label: String = _viewport_label(viewport_size)
	var screenshot_path: String = "user://p0_acceptance_%s.png" % viewport_label
	var width: int = int(viewport_size.x)
	var height: int = int(viewport_size.y)
	var image: Image = Image.create_empty(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.035, 0.04, 0.045, 1.0))
	_draw_acceptance_screenshot_preview(image, layout_state)
	var save_error: Error = image.save_png(screenshot_path)
	var file_exists: bool = save_error == OK and FileAccess.file_exists(screenshot_path)
	var size_bytes: int = _get_file_size_bytes(screenshot_path) if file_exists else 0
	return {
		"viewport_label": viewport_label,
		"viewport_size": viewport_size,
		"path": screenshot_path,
		"absolute_path": ProjectSettings.globalize_path(screenshot_path),
		"capture_status": "captured" if save_error == OK else "failed",
		"captured_at_msec": Time.get_ticks_msec(),
		"file_exists": file_exists,
		"size_bytes": size_bytes,
		"error": int(save_error),
		"layout_valid": bool(layout_state.get("is_valid", false)),
		"violations": (layout_state.get("violations", []) as Array).duplicate(true),
		"width": width,
		"height": height,
		"source": "generated_runtime_layout_preview",
	}


func _get_file_size_bytes(path: String) -> int:
	if path.is_empty():
		return 0
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return 0
	return int(file.get_length())


func _build_playtest_acceptance_artifacts_state() -> Dictionary:
	var artifact_definitions: Array[Dictionary] = [
		{
			"id": "package_json",
			"label": "Package JSON",
			"path": playtest_acceptance_package_export_path,
		},
		{
			"id": "index_markdown",
			"label": "Index Markdown",
			"path": playtest_acceptance_index_export_path,
		},
		{
			"id": "history_json",
			"label": "History JSON",
			"path": playtest_acceptance_history_export_path,
		},
		{
			"id": "handoff_markdown",
			"label": "Playtest Handoff",
			"path": p0_playtest_handoff_export_path,
		},
		{
			"id": "screenshot_1280x720",
			"label": "Screenshot 1280x720",
			"path": "user://p0_acceptance_1280x720.png",
		},
		{
			"id": "screenshot_1920x1080",
			"label": "Screenshot 1920x1080",
			"path": "user://p0_acceptance_1920x1080.png",
		},
	]
	var artifacts: Array[Dictionary] = []
	var ready_count: int = 0
	for definition: Dictionary in artifact_definitions:
		var artifact_path: String = String(definition.get("path", ""))
		var file_exists: bool = FileAccess.file_exists(artifact_path)
		var size_bytes: int = _get_file_size_bytes(artifact_path) if file_exists else 0
		if file_exists and size_bytes > 0:
			ready_count += 1
		artifacts.append({
			"id": String(definition.get("id", "")),
			"label": String(definition.get("label", "")),
			"path": artifact_path,
			"absolute_path": ProjectSettings.globalize_path(artifact_path),
			"file_exists": file_exists,
			"size_bytes": size_bytes,
			"status": "ready" if file_exists and size_bytes > 0 else "missing",
		})
	var total_count: int = artifact_definitions.size()
	var all_ready: bool = ready_count == total_count
	var status_text: String = "ARTIFACTS READY" if all_ready else "ARTIFACTS PENDING"
	return {
		"schema_version": 1,
		"status_text": status_text,
		"ready_count": ready_count,
		"total_count": total_count,
		"all_ready": all_ready,
		"artifacts": artifacts,
		"summary_text": "%s | %d/%d" % [status_text, ready_count, total_count],
	}


func _build_acceptance_artifacts_label_text(artifacts_state: Dictionary = {}) -> String:
	var active_state: Dictionary = artifacts_state
	if active_state.is_empty():
		active_state = get_playtest_acceptance_artifacts_state()
	var lines: Array[String] = []
	lines.append("%s | %d/%d" % [
		String(active_state.get("status_text", "ARTIFACTS PENDING")),
		int(active_state.get("ready_count", 0)),
		int(active_state.get("total_count", 0)),
	])
	var item_texts: Array[String] = []
	var artifacts: Array = active_state.get("artifacts", []) as Array
	for artifact_value: Variant in artifacts:
		if not artifact_value is Dictionary:
			continue
		var artifact: Dictionary = artifact_value as Dictionary
		item_texts.append("%s:%s:%dB" % [
			String(artifact.get("id", "")),
			String(artifact.get("status", "missing")),
			int(artifact.get("size_bytes", 0)),
		])
	lines.append(" | ".join(item_texts))
	return _join_lines(lines)


func _build_playtest_acceptance_failure_diagnosis_state(evidence_check: Dictionary, artifacts_state: Dictionary) -> Dictionary:
	var issues: Array[String] = []
	var missing_paths: Array[String] = []
	var recommended_actions: Array[String] = []

	if String(evidence_check.get("status_text", "NOT CHECKED")) == "NOT CHECKED":
		issues.append("evidence check not run")
		_add_unique_string(recommended_actions, "Run CHECK EVIDENCE")
	if not bool(evidence_check.get("is_valid", false)):
		for error_value: Variant in evidence_check.get("errors", []) as Array:
			var error_text: String = String(error_value)
			if not error_text.is_empty():
				issues.append(error_text)
				_add_recommended_action_for_issue(recommended_actions, error_text)
		for path_value: Variant in evidence_check.get("missing_paths", []) as Array:
			var missing_path: String = String(path_value)
			if not missing_path.is_empty():
				_add_unique_string(missing_paths, missing_path)
				_add_recommended_action_for_missing_path(recommended_actions, missing_path)

	var artifacts: Array = artifacts_state.get("artifacts", []) as Array
	for artifact_value: Variant in artifacts:
		if not artifact_value is Dictionary:
			continue
		var artifact: Dictionary = artifact_value as Dictionary
		var artifact_ready: bool = bool(artifact.get("file_exists", false)) and int(artifact.get("size_bytes", 0)) > 0
		if artifact_ready:
			continue
		var artifact_id: String = String(artifact.get("id", ""))
		var artifact_path: String = String(artifact.get("path", ""))
		issues.append("artifact missing %s" % artifact_id)
		if not artifact_path.is_empty():
			_add_unique_string(missing_paths, artifact_path)
			_add_recommended_action_for_missing_path(recommended_actions, artifact_path)

	if issues.is_empty() and not bool(artifacts_state.get("all_ready", false)):
		issues.append("artifact manifest incomplete")
		_add_unique_string(recommended_actions, "Run PACKAGE export to rebuild acceptance artifacts")

	var has_failures: bool = not issues.is_empty() or not missing_paths.is_empty()
	var status_text: String = "DIAGNOSIS ACTION REQUIRED" if has_failures else "DIAGNOSIS PASS"
	if not has_failures:
		recommended_actions.clear()
	var state: Dictionary = {
		"schema_version": 1,
		"status_text": status_text,
		"has_failures": has_failures,
		"issue_count": issues.size(),
		"issues": issues,
		"missing_paths": missing_paths,
		"recommended_actions": recommended_actions,
		"evidence_status": String(evidence_check.get("status_text", "NOT CHECKED")),
		"manifest_status": String(artifacts_state.get("status_text", "ARTIFACTS PENDING")),
		"checked_at_msec": Time.get_ticks_msec(),
	}
	state["summary_text"] = _build_acceptance_failure_diagnosis_summary_text(state)
	return state


func _build_acceptance_failure_diagnosis_summary_text(diagnosis: Dictionary) -> String:
	return "%s | Issues %d | Action %s" % [
		String(diagnosis.get("status_text", "DIAGNOSIS ACTION REQUIRED")),
		int(diagnosis.get("issue_count", 0)),
		_first_non_empty_string(diagnosis.get("recommended_actions", []) as Array),
	]


func _add_recommended_action_for_missing_path(actions: Array[String], path: String) -> void:
	if path.contains("p0_acceptance_") and path.ends_with(".png"):
		_add_unique_string(actions, "Run PACKAGE export to regenerate screenshots")
	elif path.ends_with(".md"):
		_add_unique_string(actions, "Run PACKAGE export to rebuild acceptance index")
	else:
		_add_unique_string(actions, "Run PACKAGE export to rebuild acceptance artifacts")


func _add_recommended_action_for_issue(actions: Array[String], issue: String) -> void:
	if issue.contains("screenshot"):
		_add_unique_string(actions, "Run PACKAGE export to regenerate screenshots")
	if issue.contains("layout invalid") or issue.contains("Layout"):
		_add_unique_string(actions, "Fix runtime UI layout, then run PACKAGE export")
	if issue.contains("index"):
		_add_unique_string(actions, "Run PACKAGE export to rebuild acceptance index")
	if issue.contains("package") or issue.contains("artifact"):
		_add_unique_string(actions, "Run PACKAGE export to rebuild acceptance artifacts")


func _add_unique_string(values: Array[String], text: String) -> void:
	if text.is_empty():
		return
	if not values.has(text):
		values.append(text)


func _build_default_acceptance_evidence_check_state() -> Dictionary:
	return {
		"is_valid": false,
		"status_text": "NOT CHECKED",
		"summary_text": "EVIDENCE NOT CHECKED",
		"checked_at_msec": 0,
		"package_path": playtest_acceptance_package_export_path,
		"index_path": playtest_acceptance_index_export_path,
		"package_exists": FileAccess.file_exists(playtest_acceptance_package_export_path),
		"index_exists": FileAccess.file_exists(playtest_acceptance_index_export_path),
		"screenshot_count": 0,
		"valid_screenshot_count": 0,
		"screenshot_paths": [],
		"missing_paths": [],
		"errors": [],
	}


func _build_playtest_acceptance_evidence_check_state() -> Dictionary:
	var errors: Array[String] = []
	var missing_paths: Array[String] = []
	var screenshot_paths: Array[String] = []
	var screenshot_count: int = 0
	var valid_screenshot_count: int = 0
	var package_exists: bool = FileAccess.file_exists(playtest_acceptance_package_export_path)
	var index_exists: bool = FileAccess.file_exists(playtest_acceptance_index_export_path)
	var package: Dictionary = {}
	var index_text: String = ""

	if not package_exists:
		missing_paths.append(playtest_acceptance_package_export_path)
		errors.append("missing package")
	else:
		var package_file: FileAccess = FileAccess.open(playtest_acceptance_package_export_path, FileAccess.READ)
		if package_file == null:
			errors.append("package unreadable")
		else:
			var parsed: Variant = JSON.parse_string(package_file.get_as_text())
			if not parsed is Dictionary:
				errors.append("package json invalid")
			else:
				package = parsed as Dictionary

	if not index_exists:
		missing_paths.append(playtest_acceptance_index_export_path)
		errors.append("missing index")
	else:
		var index_file: FileAccess = FileAccess.open(playtest_acceptance_index_export_path, FileAccess.READ)
		if index_file == null:
			errors.append("index unreadable")
		else:
			index_text = index_file.get_as_text()

	var screenshot_records: Array = package.get("screenshot_evidence", []) as Array
	screenshot_count = screenshot_records.size()
	for record_value: Variant in screenshot_records:
		if not record_value is Dictionary:
			errors.append("bad screenshot record")
			continue
		var record: Dictionary = record_value as Dictionary
		var screenshot_path: String = String(record.get("path", ""))
		var record_valid: bool = true
		if screenshot_path.is_empty():
			errors.append("empty screenshot path")
			record_valid = false
		else:
			screenshot_paths.append(screenshot_path)
			if not FileAccess.file_exists(screenshot_path):
				missing_paths.append(screenshot_path)
				errors.append("missing screenshot %s" % screenshot_path)
				record_valid = false
			if not index_text.is_empty() and not index_text.contains(screenshot_path):
				errors.append("index missing screenshot %s" % screenshot_path)
				record_valid = false

		if String(record.get("capture_status", "")) != "captured":
			errors.append("screenshot not captured %s" % String(record.get("viewport_label", "")))
			record_valid = false
		if not bool(record.get("layout_valid", false)):
			errors.append("screenshot layout invalid %s" % String(record.get("viewport_label", "")))
			record_valid = false
		if not bool(record.get("file_exists", false)):
			errors.append("screenshot record file_exists false %s" % screenshot_path)
			record_valid = false
		if int(record.get("size_bytes", 0)) <= 0:
			errors.append("screenshot record size missing %s" % screenshot_path)
			record_valid = false
		if record_valid:
			valid_screenshot_count += 1

	if screenshot_count != 2:
		errors.append("expected two screenshots")

	var is_valid: bool = package_exists \
			and index_exists \
			and screenshot_count == 2 \
			and valid_screenshot_count == 2 \
			and errors.is_empty() \
			and missing_paths.is_empty()
	var status_text: String = "EVIDENCE PASS" if is_valid else "EVIDENCE FAIL"
	var state: Dictionary = {
		"is_valid": is_valid,
		"status_text": status_text,
		"checked_at_msec": Time.get_ticks_msec(),
		"package_path": playtest_acceptance_package_export_path,
		"index_path": playtest_acceptance_index_export_path,
		"package_exists": package_exists,
		"index_exists": index_exists,
		"screenshot_count": screenshot_count,
		"valid_screenshot_count": valid_screenshot_count,
		"screenshot_paths": screenshot_paths,
		"missing_paths": missing_paths,
		"errors": errors,
	}
	state["summary_text"] = _build_acceptance_evidence_check_summary_text(state)
	return state


func _build_acceptance_evidence_check_summary_text(state: Dictionary) -> String:
	return "%s | Package %s | Index %s | Screenshots %d/2" % [
		String(state.get("status_text", "EVIDENCE FAIL")),
		String(state.get("package_path", playtest_acceptance_package_export_path)),
		String(state.get("index_path", playtest_acceptance_index_export_path)),
		int(state.get("valid_screenshot_count", 0)),
	]


func _draw_acceptance_screenshot_preview(image: Image, layout_state: Dictionary) -> void:
	var width: int = image.get_width()
	var height: int = image.get_height()
	var safe_color: Color = Color(0.82, 0.67, 0.20, 1.0)
	var room_color: Color = Color(0.11, 0.33, 0.46, 1.0)
	var shell_color: Color = Color(0.50, 0.28, 0.15, 1.0)
	var debug_color: Color = Color(0.40, 0.24, 0.48, 1.0)
	var outline_color: Color = Color(0.86, 0.86, 0.82, 1.0)

	_fill_image_rect(image, Rect2i(Vector2i(0, int(height * 0.58)), Vector2i(width, int(height * 0.18))), Color(0.12, 0.105, 0.085, 1.0))
	_draw_rect_outline(image, Rect2(Vector2(UI_SAFE_MARGIN, UI_SAFE_MARGIN), Vector2(width - UI_SAFE_MARGIN * 2.0, height - UI_SAFE_MARGIN * 2.0)), safe_color, 2)

	var rects: Dictionary = layout_state.get("top_level_rects", {}) as Dictionary
	for rect_key: Variant in rects.keys():
		var rect_name: String = String(rect_key)
		var rect: Rect2 = rects[rect_name] as Rect2
		var fill_color: Color = shell_color
		if rect_name.begins_with("room_"):
			fill_color = room_color
		elif rect_name.begins_with("debug_"):
			fill_color = debug_color
		_fill_image_rect(image, _rect2_to_rect2i(rect), fill_color)
		_draw_rect_outline(image, rect, outline_color, 2)


func _rect2_to_rect2i(rect: Rect2) -> Rect2i:
	return Rect2i(
		Vector2i(int(round(rect.position.x)), int(round(rect.position.y))),
		Vector2i(maxi(int(round(rect.size.x)), 1), maxi(int(round(rect.size.y)), 1))
	)


func _draw_rect_outline(image: Image, rect: Rect2, color: Color, thickness: int = 2) -> void:
	var rect_i: Rect2i = _rect2_to_rect2i(rect)
	_fill_image_rect(image, Rect2i(rect_i.position, Vector2i(rect_i.size.x, thickness)), color)
	_fill_image_rect(image, Rect2i(Vector2i(rect_i.position.x, rect_i.end.y - thickness), Vector2i(rect_i.size.x, thickness)), color)
	_fill_image_rect(image, Rect2i(rect_i.position, Vector2i(thickness, rect_i.size.y)), color)
	_fill_image_rect(image, Rect2i(Vector2i(rect_i.end.x - thickness, rect_i.position.y), Vector2i(thickness, rect_i.size.y)), color)


func _fill_image_rect(image: Image, rect: Rect2i, color: Color) -> void:
	var left: int = clampi(rect.position.x, 0, image.get_width())
	var top: int = clampi(rect.position.y, 0, image.get_height())
	var right: int = clampi(rect.end.x, 0, image.get_width())
	var bottom: int = clampi(rect.end.y, 0, image.get_height())
	if right <= left or bottom <= top:
		return
	for y: int in range(top, bottom):
		for x: int in range(left, right):
			image.set_pixel(x, y, color)


func _export_playtest_acceptance_index(package: Dictionary) -> bool:
	if not _write_playtest_acceptance_index_file(package):
		playtest_acceptance_index_status_text = "INDEX EXPORT FAILED"
		return false

	playtest_acceptance_index_export_count += 1
	playtest_acceptance_index_status_text = "INDEX EXPORTED"
	return true


func _write_playtest_acceptance_package_file(package: Dictionary) -> bool:
	var file: FileAccess = FileAccess.open(playtest_acceptance_package_export_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(package, "\t"))
	file.close()
	return true


func _write_playtest_acceptance_index_file(package: Dictionary) -> bool:
	var file: FileAccess = FileAccess.open(playtest_acceptance_index_export_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(_build_playtest_acceptance_index_markdown(package))
	file.close()
	return true


func _persist_playtest_acceptance_manifest(package: Dictionary) -> bool:
	var acceptance_manifest: Dictionary = _build_playtest_acceptance_artifacts_state()
	package["acceptance_manifest"] = acceptance_manifest.duplicate(true)
	var package_ok: bool = _write_playtest_acceptance_package_file(package)
	var index_ok: bool = _write_playtest_acceptance_index_file(package)
	var history_ok: bool = _persist_playtest_acceptance_manifest_history_state(acceptance_manifest)
	return package_ok and index_ok and history_ok


func _persist_playtest_acceptance_manifest_history_state(acceptance_manifest: Dictionary) -> bool:
	if playtest_acceptance_history_records.is_empty():
		return false
	var latest_index: int = playtest_acceptance_history_records.size() - 1
	var latest_record: Dictionary = playtest_acceptance_history_records[latest_index]
	latest_record["acceptance_manifest"] = acceptance_manifest.duplicate(true)
	playtest_acceptance_history_records[latest_index] = latest_record
	return _write_playtest_acceptance_history_file(playtest_acceptance_history_export_count)


func _persist_playtest_acceptance_failure_diagnosis(package: Dictionary = {}) -> bool:
	var active_package: Dictionary = package
	if active_package.is_empty():
		active_package = _read_json_dictionary_file(playtest_acceptance_package_export_path)
	if active_package.is_empty():
		return false
	var evidence_check: Dictionary = get_playtest_acceptance_evidence_check_state()
	var acceptance_manifest: Dictionary = _build_playtest_acceptance_artifacts_state()
	var diagnosis: Dictionary = _build_playtest_acceptance_failure_diagnosis_state(evidence_check, acceptance_manifest)
	active_package["acceptance_evidence_check"] = evidence_check.duplicate(true)
	active_package["acceptance_manifest"] = acceptance_manifest.duplicate(true)
	active_package["acceptance_failure_diagnosis"] = diagnosis.duplicate(true)
	active_package["acceptance_gate"] = _build_p0_acceptance_gate_state_from_package(active_package, evidence_check)
	active_package["final_review"] = get_p0_final_review_state()
	var package_ok: bool = _write_playtest_acceptance_package_file(active_package)
	var index_ok: bool = _write_playtest_acceptance_index_file(active_package)
	var history_ok: bool = _persist_playtest_acceptance_failure_diagnosis_history_state(
		diagnosis,
		evidence_check,
		acceptance_manifest,
		active_package.get("acceptance_gate", {}) as Dictionary,
		active_package.get("final_review", {}) as Dictionary
	)
	return package_ok and index_ok and history_ok


func _persist_playtest_acceptance_failure_diagnosis_history_state(
		diagnosis: Dictionary,
		evidence_check: Dictionary,
		acceptance_manifest: Dictionary,
		acceptance_gate: Dictionary,
		final_review: Dictionary
) -> bool:
	if playtest_acceptance_history_records.is_empty():
		return false
	var latest_index: int = playtest_acceptance_history_records.size() - 1
	var latest_record: Dictionary = playtest_acceptance_history_records[latest_index]
	latest_record["acceptance_evidence_check"] = evidence_check.duplicate(true)
	latest_record["acceptance_manifest"] = acceptance_manifest.duplicate(true)
	latest_record["acceptance_failure_diagnosis"] = diagnosis.duplicate(true)
	latest_record["acceptance_gate"] = acceptance_gate.duplicate(true)
	latest_record["final_review"] = final_review.duplicate(true)
	playtest_acceptance_history_records[latest_index] = latest_record
	return _write_playtest_acceptance_history_file(playtest_acceptance_history_export_count)


func _persist_p0_acceptance_autorun_state(autorun_state: Dictionary) -> bool:
	var package: Dictionary = _read_json_dictionary_file(playtest_acceptance_package_export_path)
	if package.is_empty():
		return false
	package["acceptance_autorun"] = autorun_state.duplicate(true)
	package["release_checklist"] = _build_p0_release_checklist_state_from_package(package)
	package["playtest_handoff"] = _export_p0_playtest_handoff_from_package(package)
	var package_ok: bool = _write_playtest_acceptance_package_file(package)
	var index_ok: bool = _write_playtest_acceptance_index_file(package)
	var release_checklist: Dictionary = package.get("release_checklist", {}) as Dictionary
	var playtest_handoff: Dictionary = package.get("playtest_handoff", {}) as Dictionary
	var history_ok: bool = _persist_p0_acceptance_autorun_history_state(autorun_state, release_checklist, playtest_handoff)
	return package_ok and index_ok and history_ok


func _persist_p0_acceptance_autorun_history_state(autorun_state: Dictionary, release_checklist: Dictionary, playtest_handoff: Dictionary) -> bool:
	if playtest_acceptance_history_records.is_empty():
		return false
	var latest_index: int = playtest_acceptance_history_records.size() - 1
	var latest_record: Dictionary = playtest_acceptance_history_records[latest_index]
	latest_record["acceptance_autorun"] = autorun_state.duplicate(true)
	latest_record["release_checklist"] = release_checklist.duplicate(true)
	latest_record["playtest_handoff"] = playtest_handoff.duplicate(true)
	playtest_acceptance_history_records[latest_index] = latest_record
	return _write_playtest_acceptance_history_file(playtest_acceptance_history_export_count)


func _persist_p0_playtest_feedback_state(feedback_state: Dictionary) -> bool:
	var package: Dictionary = _read_json_dictionary_file(playtest_acceptance_package_export_path)
	if package.is_empty():
		return true
	var feedback_analysis: Dictionary = _build_p0_playtest_feedback_analysis_state(feedback_state)
	var feedback_tuning_actions: Dictionary = _build_p0_feedback_tuning_actions_state(feedback_state, feedback_analysis)
	package["playtest_feedback"] = feedback_state.duplicate(true)
	package["playtest_feedback_analysis"] = feedback_analysis.duplicate(true)
	package["feedback_tuning_actions"] = feedback_tuning_actions.duplicate(true)
	var package_ok: bool = _write_playtest_acceptance_package_file(package)
	var index_ok: bool = _write_playtest_acceptance_index_file(package)
	var history_ok: bool = _persist_p0_playtest_feedback_history_state(feedback_state, feedback_analysis, feedback_tuning_actions)
	return package_ok and index_ok and history_ok


func _persist_p0_playtest_feedback_history_state(feedback_state: Dictionary, feedback_analysis: Dictionary, feedback_tuning_actions: Dictionary) -> bool:
	if playtest_acceptance_history_records.is_empty():
		return true
	var latest_index: int = playtest_acceptance_history_records.size() - 1
	var latest_record: Dictionary = playtest_acceptance_history_records[latest_index]
	latest_record["playtest_feedback"] = feedback_state.duplicate(true)
	latest_record["playtest_feedback_analysis"] = feedback_analysis.duplicate(true)
	latest_record["feedback_tuning_actions"] = feedback_tuning_actions.duplicate(true)
	playtest_acceptance_history_records[latest_index] = latest_record
	return _write_playtest_acceptance_history_file(playtest_acceptance_history_export_count)


func _persist_p0_feedback_tuning_actions_state(action_state: Dictionary) -> bool:
	var package: Dictionary = _read_json_dictionary_file(playtest_acceptance_package_export_path)
	if package.is_empty():
		return true
	package["feedback_tuning_actions"] = action_state.duplicate(true)
	var package_ok: bool = _write_playtest_acceptance_package_file(package)
	var index_ok: bool = _write_playtest_acceptance_index_file(package)
	var history_ok: bool = _persist_p0_feedback_tuning_actions_history_state(action_state)
	return package_ok and index_ok and history_ok


func _persist_p0_feedback_tuning_actions_history_state(action_state: Dictionary) -> bool:
	if playtest_acceptance_history_records.is_empty():
		return true
	var latest_index: int = playtest_acceptance_history_records.size() - 1
	var latest_record: Dictionary = playtest_acceptance_history_records[latest_index]
	latest_record["feedback_tuning_actions"] = action_state.duplicate(true)
	playtest_acceptance_history_records[latest_index] = latest_record
	return _write_playtest_acceptance_history_file(playtest_acceptance_history_export_count)


func _persist_playtest_acceptance_repair_state(repair_state: Dictionary) -> bool:
	var package: Dictionary = _read_json_dictionary_file(playtest_acceptance_package_export_path)
	if package.is_empty():
		return false
	package["acceptance_repair"] = repair_state.duplicate(true)
	var package_ok: bool = _write_playtest_acceptance_package_file(package)
	var index_ok: bool = _write_playtest_acceptance_index_file(package)
	var history_ok: bool = _persist_playtest_acceptance_repair_history_state(repair_state)
	return package_ok and index_ok and history_ok


func _persist_playtest_acceptance_repair_history_state(repair_state: Dictionary) -> bool:
	if playtest_acceptance_history_records.is_empty():
		return false
	var latest_index: int = playtest_acceptance_history_records.size() - 1
	var latest_record: Dictionary = playtest_acceptance_history_records[latest_index]
	latest_record["acceptance_repair"] = repair_state.duplicate(true)
	playtest_acceptance_history_records[latest_index] = latest_record
	return _write_playtest_acceptance_history_file(playtest_acceptance_history_export_count)


func _persist_playtest_acceptance_archive_state(archive_state: Dictionary) -> bool:
	var package: Dictionary = _read_json_dictionary_file(playtest_acceptance_package_export_path)
	if package.is_empty():
		return false
	package["acceptance_archive"] = archive_state.duplicate(true)
	var package_ok: bool = _write_playtest_acceptance_package_file(package)
	var index_ok: bool = _write_playtest_acceptance_index_file(package)
	var history_ok: bool = _persist_playtest_acceptance_archive_history_state(archive_state)
	return package_ok and index_ok and history_ok


func _persist_playtest_acceptance_archive_history_state(archive_state: Dictionary) -> bool:
	if playtest_acceptance_history_records.is_empty():
		return false
	var latest_index: int = playtest_acceptance_history_records.size() - 1
	var latest_record: Dictionary = playtest_acceptance_history_records[latest_index]
	latest_record["acceptance_archive"] = archive_state.duplicate(true)
	playtest_acceptance_history_records[latest_index] = latest_record
	return _write_playtest_acceptance_history_file(playtest_acceptance_history_export_count)


func _read_json_dictionary_file(path: String) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		return {}
	return parsed as Dictionary


func _write_json_dictionary_file(path: String, data: Dictionary) -> bool:
	var base_dir: String = path.get_base_dir()
	if not base_dir.is_empty() and not _ensure_resource_directory(base_dir):
		return false
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


func _ensure_resource_directory(path: String) -> bool:
	if path.is_empty():
		return false
	var absolute_path: String = ProjectSettings.globalize_path(path)
	var error: Error = DirAccess.make_dir_recursive_absolute(absolute_path)
	return error == OK or DirAccess.dir_exists_absolute(absolute_path)


func _copy_resource_file(source_path: String, target_path: String) -> bool:
	if source_path.is_empty() or target_path.is_empty():
		return false
	var source_file: FileAccess = FileAccess.open(source_path, FileAccess.READ)
	if source_file == null:
		return false
	if not _ensure_resource_directory(target_path.get_base_dir()):
		source_file.close()
		return false
	var target_file: FileAccess = FileAccess.open(target_path, FileAccess.WRITE)
	if target_file == null:
		source_file.close()
		return false
	var length: int = int(source_file.get_length())
	target_file.store_buffer(source_file.get_buffer(length))
	source_file.close()
	target_file.close()
	return FileAccess.file_exists(target_path) and _get_file_size_bytes(target_path) > 0


func _join_resource_path(base_path: String, child_name: String) -> String:
	var cleaned_base: String = base_path.strip_edges()
	if cleaned_base.is_empty():
		cleaned_base = "user://p0_acceptance_archives"
	while cleaned_base.ends_with("/"):
		cleaned_base = cleaned_base.substr(0, cleaned_base.length() - 1)
	var cleaned_child: String = child_name.strip_edges()
	while cleaned_child.begins_with("/"):
		cleaned_child = cleaned_child.substr(1)
	return "%s/%s" % [cleaned_base, cleaned_child]


func _archive_file_name_for_artifact(artifact: Dictionary) -> String:
	var artifact_id: String = String(artifact.get("id", ""))
	if artifact_id == "package_json":
		return "p0_playtest_acceptance_package.json"
	if artifact_id == "index_markdown":
		return "p0_playtest_acceptance_index.md"
	if artifact_id == "history_json":
		return "p0_playtest_acceptance_history.json"
	if artifact_id == "handoff_markdown":
		return "p0_playtest_handoff.md"
	if artifact_id == "screenshot_1280x720":
		return "p0_acceptance_1280x720.png"
	if artifact_id == "screenshot_1920x1080":
		return "p0_acceptance_1920x1080.png"
	var source_path: String = String(artifact.get("path", ""))
	if source_path.is_empty():
		return "%s.dat" % artifact_id
	return source_path.get_file()


func _record_playtest_acceptance_history(package: Dictionary, screenshot_records: Array[Dictionary]) -> bool:
	var record: Dictionary = _build_playtest_acceptance_history_record(package, screenshot_records)
	playtest_acceptance_history_records.append(record)
	while playtest_acceptance_history_records.size() > 5:
		playtest_acceptance_history_records.remove_at(0)
	return _export_playtest_acceptance_history()


func _build_playtest_acceptance_history_record(package: Dictionary, screenshot_records: Array[Dictionary]) -> Dictionary:
	var metrics: Dictionary = (package.get("metrics", {}) as Dictionary).duplicate(true)
	var tuning: Dictionary = (package.get("combat_tuning", {}) as Dictionary).duplicate(true)
	var screenshot_paths: Array[String] = _build_screenshot_paths_from_records(screenshot_records)
	var layout_valid_count: int = _count_valid_acceptance_screenshot_records(screenshot_records)
	var previous_record: Dictionary = _get_acceptance_history_record_at(-1)
	var evidence_check: Dictionary = (package.get("acceptance_evidence_check", {}) as Dictionary).duplicate(true)
	var acceptance_gate: Dictionary = (package.get("acceptance_gate", {}) as Dictionary).duplicate(true)
	var manual_checklist: Dictionary = (package.get("manual_checklist", {}) as Dictionary).duplicate(true)
	var final_review: Dictionary = (package.get("final_review", {}) as Dictionary).duplicate(true)
	var acceptance_manifest: Dictionary = (package.get("acceptance_manifest", {}) as Dictionary).duplicate(true)
	var failure_diagnosis: Dictionary = (package.get("acceptance_failure_diagnosis", {}) as Dictionary).duplicate(true)
	var acceptance_repair: Dictionary = (package.get("acceptance_repair", {}) as Dictionary).duplicate(true)
	var acceptance_archive: Dictionary = (package.get("acceptance_archive", {}) as Dictionary).duplicate(true)
	var guidance_evidence: Dictionary = (package.get("guidance_evidence", {}) as Dictionary).duplicate(true)
	var acceptance_walkthrough: Dictionary = (package.get("acceptance_walkthrough", {}) as Dictionary).duplicate(true)
	var formal_playtest: Dictionary = (package.get("formal_playtest", {}) as Dictionary).duplicate(true)
	var release_checklist: Dictionary = (package.get("release_checklist", {}) as Dictionary).duplicate(true)
	var playtest_handoff: Dictionary = (package.get("playtest_handoff", {}) as Dictionary).duplicate(true)
	var playtest_feedback: Dictionary = (package.get("playtest_feedback", {}) as Dictionary).duplicate(true)
	var playtest_feedback_analysis: Dictionary = (package.get("playtest_feedback_analysis", {}) as Dictionary).duplicate(true)
	var feedback_tuning_actions: Dictionary = (package.get("feedback_tuning_actions", {}) as Dictionary).duplicate(true)
	return {
		"schema_version": 1,
		"sequence": playtest_acceptance_history_export_count + 1,
		"exported_at_msec": int(package.get("exported_at_msec", Time.get_ticks_msec())),
		"package_path": playtest_acceptance_package_export_path,
		"index_path": playtest_acceptance_index_export_path,
		"screenshot_paths": screenshot_paths,
		"screenshot_count": screenshot_paths.size(),
		"layout_valid_count": layout_valid_count,
		"acceptance_evidence_check": evidence_check,
		"acceptance_gate": acceptance_gate,
		"manual_checklist": manual_checklist,
		"final_review": final_review,
		"acceptance_manifest": acceptance_manifest,
		"acceptance_failure_diagnosis": failure_diagnosis,
		"acceptance_repair": acceptance_repair,
		"acceptance_archive": acceptance_archive,
		"guidance_evidence": guidance_evidence,
		"acceptance_walkthrough": acceptance_walkthrough,
		"formal_playtest": formal_playtest,
		"release_checklist": release_checklist,
		"playtest_handoff": playtest_handoff,
		"playtest_feedback": playtest_feedback,
		"playtest_feedback_analysis": playtest_feedback_analysis,
		"feedback_tuning_actions": feedback_tuning_actions,
		"metrics": metrics,
		"combat_tuning": tuning,
		"delta_from_previous": _build_acceptance_history_delta(previous_record, metrics, tuning, screenshot_paths.size(), layout_valid_count),
	}


func _build_acceptance_history_delta(previous_record: Dictionary, current_metrics: Dictionary, current_tuning: Dictionary, current_screenshot_count: int, current_layout_valid_count: int) -> Dictionary:
	if previous_record.is_empty():
		return {}

	var previous_metrics: Dictionary = previous_record.get("metrics", {}) as Dictionary
	var previous_tuning: Dictionary = previous_record.get("combat_tuning", {}) as Dictionary
	return {
		"defeated_count": int(current_metrics.get("defeated_count", 0)) - int(previous_metrics.get("defeated_count", 0)),
		"player_hit_count": int(current_metrics.get("player_hit_count", 0)) - int(previous_metrics.get("player_hit_count", 0)),
		"player_death_count": int(current_metrics.get("player_death_count", 0)) - int(previous_metrics.get("player_death_count", 0)),
		"player_hp": int(current_metrics.get("player_hp", 0)) - int(previous_metrics.get("player_hp", 0)),
		"attack_damage": int(current_tuning.get("attack_damage", 0)) - int(previous_tuning.get("attack_damage", 0)),
		"enemy_hp": int(current_tuning.get("enemy_hp", 0)) - int(previous_tuning.get("enemy_hp", 0)),
		"screenshot_count": current_screenshot_count - int(previous_record.get("screenshot_count", 0)),
		"layout_valid_count": current_layout_valid_count - int(previous_record.get("layout_valid_count", 0)),
	}


func _build_screenshot_paths_from_records(screenshot_records: Array[Dictionary]) -> Array[String]:
	var screenshot_paths: Array[String] = []
	for record: Dictionary in screenshot_records:
		screenshot_paths.append(String(record.get("path", "")))
	return screenshot_paths


func _count_valid_acceptance_screenshot_records(screenshot_records: Array[Dictionary]) -> int:
	var valid_count: int = 0
	for record: Dictionary in screenshot_records:
		if bool(record.get("layout_valid", false)):
			valid_count += 1
	return valid_count


func _export_playtest_acceptance_history() -> bool:
	if not _write_playtest_acceptance_history_file(playtest_acceptance_history_export_count + 1):
		playtest_acceptance_history_status_text = "HISTORY EXPORT FAILED"
		return false
	playtest_acceptance_history_export_count += 1
	playtest_acceptance_history_status_text = "HISTORY EXPORTED"
	return true


func _write_playtest_acceptance_history_file(export_count: int) -> bool:
	var file: FileAccess = FileAccess.open(playtest_acceptance_history_export_path, FileAccess.WRITE)
	if file == null:
		return false
	var payload: Dictionary = {
		"schema_version": 1,
		"history_type": "p0_playtest_acceptance_history",
		"exported_at_msec": Time.get_ticks_msec(),
		"export_count": export_count,
		"history_records": playtest_acceptance_history_records.duplicate(true),
		"latest_record": _get_acceptance_history_record_at(-1),
		"previous_record": _get_acceptance_history_record_at(-2),
	}
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func _get_acceptance_history_record_at(offset_from_end: int) -> Dictionary:
	if playtest_acceptance_history_records.is_empty():
		return {}
	var record_index: int = playtest_acceptance_history_records.size() + offset_from_end
	if record_index < 0 or record_index >= playtest_acceptance_history_records.size():
		return {}
	return playtest_acceptance_history_records[record_index]


func _build_playtest_acceptance_index_markdown(package: Dictionary) -> String:
	var lines: Array[String] = []
	var metrics: Dictionary = package.get("metrics", {}) as Dictionary
	var tuning: Dictionary = package.get("combat_tuning", {}) as Dictionary
	var references: Dictionary = package.get("referenced_reports", {}) as Dictionary
	var layout_checks: Dictionary = package.get("runtime_ui_layout_checks", {}) as Dictionary
	var screenshot_records: Array = package.get("screenshot_evidence", []) as Array
	var evidence_check: Dictionary = package.get("acceptance_evidence_check", {}) as Dictionary
	var acceptance_gate: Dictionary = package.get("acceptance_gate", {}) as Dictionary
	var acceptance_autorun: Dictionary = package.get("acceptance_autorun", {}) as Dictionary
	var manual_checklist: Dictionary = package.get("manual_checklist", {}) as Dictionary
	var final_review: Dictionary = package.get("final_review", {}) as Dictionary
	var acceptance_manifest: Dictionary = package.get("acceptance_manifest", {}) as Dictionary
	var failure_diagnosis: Dictionary = package.get("acceptance_failure_diagnosis", {}) as Dictionary
	var acceptance_repair: Dictionary = package.get("acceptance_repair", {}) as Dictionary
	var acceptance_archive: Dictionary = package.get("acceptance_archive", {}) as Dictionary
	var guidance_evidence: Dictionary = package.get("guidance_evidence", {}) as Dictionary
	var acceptance_walkthrough: Dictionary = package.get("acceptance_walkthrough", {}) as Dictionary
	var formal_playtest: Dictionary = package.get("formal_playtest", {}) as Dictionary
	var release_checklist: Dictionary = package.get("release_checklist", {}) as Dictionary
	var playtest_handoff: Dictionary = package.get("playtest_handoff", {}) as Dictionary
	var playtest_feedback: Dictionary = package.get("playtest_feedback", {}) as Dictionary
	var playtest_feedback_analysis: Dictionary = package.get("playtest_feedback_analysis", {}) as Dictionary
	var feedback_tuning_actions: Dictionary = package.get("feedback_tuning_actions", {}) as Dictionary

	lines.append("# P0 Playtest Acceptance Index")
	lines.append("")
	lines.append("- Package: %s" % playtest_acceptance_package_export_path)
	lines.append("- Playtest report: %s" % String(references.get("playtest_report_path", playtest_report_export_path)))
	lines.append("- Combat tuning report: %s" % String(references.get("combat_tuning_report_path", "")))
	lines.append("")
	lines.append("## Metrics")
	lines.append("- Room: %s" % String(package.get("current_room_id", current_room_id)))
	lines.append("- Defeated: %d" % int(metrics.get("defeated_count", 0)))
	lines.append("- Player hits taken: %d" % int(metrics.get("player_hit_count", 0)))
	lines.append("- Player deaths: %d" % int(metrics.get("player_death_count", 0)))
	lines.append("")
	lines.append("## Combat Tuning")
	lines.append("- Attack damage: %d" % int(tuning.get("attack_damage", 0)))
	lines.append("- Enemy HP: %d" % int(tuning.get("enemy_hp", 0)))
	lines.append("- Hit stop: %.2f" % float(tuning.get("hit_stop_duration", 0.0)))
	lines.append("- Invulnerability: %.2f" % float(tuning.get("invulnerability_duration", 0.0)))
	lines.append("- Knockback: %.0f" % float(tuning.get("knockback_force", 0.0)))
	lines.append("")
	lines.append("## Layout")
	for viewport_label: String in _sorted_dictionary_keys(layout_checks):
		var check: Dictionary = layout_checks.get(viewport_label, {}) as Dictionary
		var valid_text: String = "valid" if bool(check.get("is_valid", false)) else "invalid"
		lines.append("- Layout %s: %s" % [viewport_label, valid_text])
	lines.append("")
	lines.append("## Screenshots")
	for record_value: Variant in screenshot_records:
		if not record_value is Dictionary:
			continue
		var record: Dictionary = record_value as Dictionary
		var layout_text: String = "valid" if bool(record.get("layout_valid", false)) else "invalid"
		lines.append("- %s | %s | %dx%d | %s | %d bytes | %s" % [
			String(record.get("viewport_label", "")),
			String(record.get("capture_status", "")),
			int(record.get("width", 0)),
			int(record.get("height", 0)),
			layout_text,
			int(record.get("size_bytes", 0)),
			String(record.get("path", "")),
		])
	lines.append("")
	lines.append("## Evidence Check")
	lines.append("- Status: %s" % String(evidence_check.get("status_text", "NOT CHECKED")))
	lines.append("- Valid screenshots: %d/2" % int(evidence_check.get("valid_screenshot_count", 0)))
	lines.append("- Missing paths: %s" % _join_string_array_or_none(evidence_check.get("missing_paths", []) as Array))
	lines.append("- Errors: %s" % _join_string_array_or_none(evidence_check.get("errors", []) as Array))
	lines.append("")
	lines.append("## Acceptance Manifest")
	lines.append("- Status: %s" % String(acceptance_manifest.get("status_text", "ARTIFACTS PENDING")))
	lines.append("- Artifacts: %d/%d" % [
		int(acceptance_manifest.get("ready_count", 0)),
		int(acceptance_manifest.get("total_count", 0)),
	])
	lines.append("- All ready: %s" % ("yes" if bool(acceptance_manifest.get("all_ready", false)) else "no"))
	var manifest_artifacts: Array = acceptance_manifest.get("artifacts", []) as Array
	for artifact_value: Variant in manifest_artifacts:
		if not artifact_value is Dictionary:
			continue
		var artifact: Dictionary = artifact_value as Dictionary
		lines.append("- %s: %s | %d bytes | %s" % [
			String(artifact.get("id", "")),
			String(artifact.get("status", "missing")),
			int(artifact.get("size_bytes", 0)),
			String(artifact.get("path", "")),
		])
	lines.append("")
	lines.append("## Failure Diagnosis")
	lines.append("- Status: %s" % String(failure_diagnosis.get("status_text", "DIAGNOSIS ACTION REQUIRED")))
	lines.append("- Issues: %d" % int(failure_diagnosis.get("issue_count", 0)))
	lines.append("- Missing paths: %s" % _join_string_array_or_none(failure_diagnosis.get("missing_paths", []) as Array))
	lines.append("- Recommended actions: %s" % _join_string_array_or_none(failure_diagnosis.get("recommended_actions", []) as Array))
	var diagnosis_issues: Array = failure_diagnosis.get("issues", []) as Array
	for issue_value: Variant in diagnosis_issues:
		var issue_text: String = String(issue_value)
		if not issue_text.is_empty():
			lines.append("- Issue: %s" % issue_text)
	lines.append("")
	lines.append("## Repair")
	lines.append("- Status: %s" % String(acceptance_repair.get("status_text", "REPAIR READY")))
	lines.append("- Package exported: %s" % ("yes" if bool(acceptance_repair.get("package_exported", false)) else "no"))
	lines.append("- Evidence valid: %s" % ("yes" if bool(acceptance_repair.get("evidence_valid", false)) else "no"))
	var repair_diagnosis: Dictionary = acceptance_repair.get("failure_diagnosis", {}) as Dictionary
	lines.append("- Diagnosis: %s" % String(repair_diagnosis.get("status_text", "DIAGNOSIS ACTION REQUIRED")))
	lines.append("- Errors: %s" % _join_string_array_or_none(acceptance_repair.get("errors", []) as Array))
	lines.append("")
	lines.append("## Archive")
	lines.append("- Status: %s" % String(acceptance_archive.get("status_text", "ARCHIVE READY")))
	lines.append("- Archive dir: %s" % String(acceptance_archive.get("archive_dir", "")))
	lines.append("- Manifest: %s" % String(acceptance_archive.get("manifest_path", "")))
	lines.append("- Files: %d/%d" % [
		int(acceptance_archive.get("copied_count", 0)),
		int(acceptance_archive.get("source_artifact_count", 0)),
	])
	lines.append("- Errors: %s" % _join_string_array_or_none(acceptance_archive.get("errors", []) as Array))
	lines.append("")
	lines.append("## Guidance Evidence")
	lines.append("- Status: %s" % String(guidance_evidence.get("status_text", "GUIDANCE PENDING")))
	lines.append("- Rooms: %d" % int(guidance_evidence.get("room_count", 0)))
	lines.append("- Active guidance: %d" % int(guidance_evidence.get("active_guidance_count", 0)))
	lines.append("- Route guidance rooms: %d" % int(guidance_evidence.get("route_guidance_count", 0)))
	lines.append("- Victory guidance rooms: %d" % int(guidance_evidence.get("victory_guidance_count", 0)))
	var guidance_records_by_room: Dictionary = guidance_evidence.get("records_by_room", {}) as Dictionary
	for guidance_room_id: String in _sorted_dictionary_keys(guidance_records_by_room):
		var guidance_room_record: Dictionary = guidance_records_by_room.get(guidance_room_id, {}) as Dictionary
		if guidance_room_record.has("route_guidance"):
			var route_guidance: Dictionary = guidance_room_record.get("route_guidance", {}) as Dictionary
			lines.append("- %s route: %s | targets %d" % [
				guidance_room_id,
				String(route_guidance.get("status_text", "GUIDANCE PENDING")),
				int(route_guidance.get("target_count", 0)),
			])
		if guidance_room_record.has("victory_guidance"):
			var victory_guidance: Dictionary = guidance_room_record.get("victory_guidance", {}) as Dictionary
			lines.append("- %s victory: %s | targets %d" % [
				guidance_room_id,
				String(victory_guidance.get("status_text", "VICTORY LOCKED")),
				int(victory_guidance.get("target_count", 0)),
			])
	lines.append("")
	lines.append("## Walkthrough")
	lines.append("- Status: %s" % String(acceptance_walkthrough.get("status_text", "WALKTHROUGH IN PROGRESS")))
	lines.append("- Steps: %d/%d" % [
		int(acceptance_walkthrough.get("complete_step_count", 0)),
		int(acceptance_walkthrough.get("step_count", 0)),
	])
	lines.append("- Summary: %s" % String(acceptance_walkthrough.get("summary_text", "")))
	var walkthrough_steps: Array = acceptance_walkthrough.get("steps", []) as Array
	for walkthrough_step_value: Variant in walkthrough_steps:
		if not walkthrough_step_value is Dictionary:
			continue
		var walkthrough_step: Dictionary = walkthrough_step_value as Dictionary
		lines.append("- %s: %s | %s" % [
			String(walkthrough_step.get("id", "")),
			String(walkthrough_step.get("status", "pending")),
			String(walkthrough_step.get("label", "")),
		])
	lines.append("")
	lines.append("## Formal Playtest")
	lines.append("- Status: %s" % String(formal_playtest.get("status_text", "FORMAL DISABLED")))
	lines.append("- Complete: %s" % ("yes" if bool(formal_playtest.get("formal_complete", false)) else "no"))
	lines.append("- Enabled: %s" % ("yes" if bool(formal_playtest.get("enabled", false)) else "no"))
	lines.append("- Run active: %s" % ("yes" if bool(formal_playtest.get("run_active", false)) else "no"))
	lines.append("- Restart count: %d" % int(formal_playtest.get("restart_count", 0)))
	lines.append("- Final room: %s" % String(formal_playtest.get("current_room_id", "")))
	lines.append("- Walkthrough: %s %d/%d" % [
		String(formal_playtest.get("walkthrough_status", "WALKTHROUGH IN PROGRESS")),
		int(formal_playtest.get("walkthrough_complete_step_count", 0)),
		int(formal_playtest.get("walkthrough_step_count", 0)),
	])
	lines.append("- Summary: %s" % String(formal_playtest.get("summary_text", "")))
	lines.append("")
	lines.append("## Release Checklist")
	lines.append("- Status: %s" % String(release_checklist.get("status_text", "P0 RELEASE CHECKLIST BLOCKED")))
	lines.append("- Ready for formal review: %s" % ("yes" if bool(release_checklist.get("is_ready_for_formal_review", false)) else "no"))
	lines.append("- Items: %d/%d" % [
		int(release_checklist.get("complete_item_count", 0)),
		int(release_checklist.get("item_count", 0)),
	])
	lines.append("- Blocking: %s" % _join_string_array_or_none(release_checklist.get("blocking_items", []) as Array))
	var release_items: Array = release_checklist.get("items", []) as Array
	for release_item_value: Variant in release_items:
		if not release_item_value is Dictionary:
			continue
		var release_item: Dictionary = release_item_value as Dictionary
		lines.append("- %s: %s | %s" % [
			String(release_item.get("id", "")),
			String(release_item.get("status", "blocked")),
			String(release_item.get("evidence", "")),
		])
	lines.append("")
	lines.append("## Playtest Handoff")
	lines.append("- Status: %s" % String(playtest_handoff.get("status_text", "HANDOFF PENDING")))
	lines.append("- Path: %s" % String(playtest_handoff.get("export_path", p0_playtest_handoff_export_path)))
	lines.append("- Release: %s %s" % [
		String(playtest_handoff.get("release_status", "P0 RELEASE CHECKLIST BLOCKED")),
		String(playtest_handoff.get("release_progress", "0/8")),
	])
	lines.append("- Pass criteria: %d" % (playtest_handoff.get("pass_criteria", []) as Array).size())
	lines.append("- Feedback fields: %d" % (playtest_handoff.get("feedback_fields", []) as Array).size())
	lines.append("")
	lines.append("## Playtest Feedback")
	lines.append("- Status: %s" % String(playtest_feedback.get("status_text", "FEEDBACK EMPTY")))
	lines.append("- Path: %s" % String(playtest_feedback.get("export_path", p0_playtest_feedback_export_path)))
	lines.append("- Records: %d" % int(playtest_feedback.get("record_count", 0)))
	var latest_feedback: Dictionary = playtest_feedback.get("latest_record", {}) as Dictionary
	lines.append("- Tester: %s" % String(latest_feedback.get("tester", "")))
	lines.append("- Result: %s" % String(latest_feedback.get("completion_result", "")))
	lines.append("- Clear time: %.1fs" % float(latest_feedback.get("clear_time_seconds", 0.0)))
	lines.append("- Hits/Deaths: %d/%d" % [
		int(latest_feedback.get("hit_count", 0)),
		int(latest_feedback.get("death_count", 0)),
	])
	lines.append("- Stuck point: %s" % String(latest_feedback.get("stuck_point", "")))
	lines.append("- Severity: %s" % String(latest_feedback.get("severity", "")))
	lines.append("")
	lines.append("## Playtest Feedback Analysis")
	lines.append("- Status: %s" % String(playtest_feedback_analysis.get("status_text", "FEEDBACK ANALYSIS EMPTY")))
	lines.append("- Records: %d" % int(playtest_feedback_analysis.get("record_count", 0)))
	lines.append("- Blockers: %d" % int(playtest_feedback_analysis.get("blocker_count", 0)))
	lines.append("- Average clear: %.1fs" % float(playtest_feedback_analysis.get("average_clear_time_seconds", 0.0)))
	lines.append("- Average hits/deaths: %.1f/%.1f" % [
		float(playtest_feedback_analysis.get("average_hit_count", 0.0)),
		float(playtest_feedback_analysis.get("average_death_count", 0.0)),
	])
	var analysis_completion_counts: Dictionary = playtest_feedback_analysis.get("completion_counts", {}) as Dictionary
	lines.append("- Completion: completed %d, partial %d, blocked %d" % [
		int(analysis_completion_counts.get("completed", 0)),
		int(analysis_completion_counts.get("partial", 0)),
		int(analysis_completion_counts.get("blocked", 0)),
	])
	var analysis_severity_counts: Dictionary = playtest_feedback_analysis.get("severity_counts", {}) as Dictionary
	lines.append("- Severity: low %d, medium %d, high %d" % [
		int(analysis_severity_counts.get("low", 0)),
		int(analysis_severity_counts.get("medium", 0)),
		int(analysis_severity_counts.get("high", 0)),
	])
	lines.append("- Top stuck point: %s" % String(playtest_feedback_analysis.get("top_stuck_point", "")))
	lines.append("- Recommended action: %s" % String(playtest_feedback_analysis.get("recommended_action", "")))
	lines.append("")
	lines.append("## Feedback Tuning Actions")
	lines.append("- Status: %s" % String(feedback_tuning_actions.get("status_text", "FEEDBACK ACTIONS EMPTY")))
	lines.append("- Progress: %d/%d" % [
		int(feedback_tuning_actions.get("checked_count", 0)),
		int(feedback_tuning_actions.get("action_count", 0)),
	])
	lines.append("- Open: %d" % int(feedback_tuning_actions.get("open_count", 0)))
	var feedback_actions: Array = feedback_tuning_actions.get("actions", []) as Array
	for action_value: Variant in feedback_actions:
		if not action_value is Dictionary:
			continue
		var action: Dictionary = action_value as Dictionary
		var check_mark: String = "x" if bool(action.get("checked", false)) else " "
		lines.append("- Action: [%s] %s | %s | %s" % [
			check_mark,
			String(action.get("id", "")),
			String(action.get("priority", "")),
			String(action.get("target_text", "")),
		])
	lines.append("")
	lines.append("## Acceptance Gate")
	lines.append("- Status: %s" % String(acceptance_gate.get("status_text", "P0 ACCEPTANCE BLOCKED")))
	lines.append("- Ready for review: %s" % ("yes" if bool(acceptance_gate.get("is_ready_for_review", false)) else "no"))
	lines.append("- Criteria: %d/%d" % [
		int(acceptance_gate.get("complete_criteria_count", 0)),
		int(acceptance_gate.get("total_criteria_count", 0)),
	])
	var gate_criteria: Array = acceptance_gate.get("criteria", []) as Array
	for criterion_value: Variant in gate_criteria:
		if not criterion_value is Dictionary:
			continue
		var criterion: Dictionary = criterion_value as Dictionary
		lines.append("- %s: %s | %s" % [
			String(criterion.get("label", "")),
			String(criterion.get("status", "blocked")),
			String(criterion.get("evidence", "")),
		])
	lines.append("")
	lines.append("## Manual Checklist")
	lines.append("- Status: %s" % String(manual_checklist.get("status_text", "MANUAL CHECKLIST PENDING")))
	lines.append("- Items: %d/%d" % [
		int(manual_checklist.get("passed_count", 0)),
		int(manual_checklist.get("total_count", P0_MANUAL_CHECKLIST_ITEMS.size())),
	])
	lines.append("- All passed: %s" % ("yes" if bool(manual_checklist.get("all_passed", false)) else "no"))
	var manual_items: Array = manual_checklist.get("items", []) as Array
	for item_value: Variant in manual_items:
		if not item_value is Dictionary:
			continue
		var manual_item: Dictionary = item_value as Dictionary
		lines.append("- %s: %s | %s" % [
			String(manual_item.get("label", "")),
			String(manual_item.get("status", "pending")),
			String(manual_item.get("evidence", "")),
		])
	lines.append("")
	lines.append("## Final Review")
	lines.append("- Status: %s" % String(final_review.get("status_text", "P0 FINAL REVIEW BLOCKED")))
	lines.append("- Ready to sign off: %s" % ("yes" if bool(final_review.get("ready_to_sign_off", false)) else "no"))
	lines.append("- Signed off: %s" % ("yes" if bool(final_review.get("signed_off", false)) else "no"))
	lines.append("- Reviewer: %s" % String(final_review.get("reviewer", "")))
	lines.append("- Notes: %s" % String(final_review.get("notes", "")))
	lines.append("- Criteria: %d/%d" % [
		int(final_review.get("complete_criteria_count", 0)),
		int(final_review.get("total_criteria_count", 0)),
	])
	var final_review_criteria: Array = final_review.get("criteria", []) as Array
	for criterion_value: Variant in final_review_criteria:
		if not criterion_value is Dictionary:
			continue
		var final_criterion: Dictionary = criterion_value as Dictionary
		lines.append("- %s: %s | %s" % [
			String(final_criterion.get("label", "")),
			String(final_criterion.get("status", "blocked")),
			String(final_criterion.get("evidence", "")),
		])
	lines.append("")
	lines.append("## Acceptance Autorun")
	lines.append("- Status: %s" % String(acceptance_autorun.get("status_text", "AUTORUN NOT RUN")))
	lines.append("- Run count: %d" % int(acceptance_autorun.get("run_count", 0)))
	lines.append("- Package exported: %s" % ("yes" if bool(acceptance_autorun.get("package_exported", false)) else "no"))
	lines.append("- Gate ready: %s" % ("yes" if bool(acceptance_autorun.get("gate_ready", false)) else "no"))
	lines.append("- Boss defeated: %s" % ("yes" if bool(acceptance_autorun.get("boss_defeated", false)) else "no"))
	lines.append("- Returned start room: %s" % ("yes" if bool(acceptance_autorun.get("returned_start_room", false)) else "no"))
	lines.append("- Walkthrough: %s %d/%d" % [
		String(acceptance_autorun.get("walkthrough_status", "WALKTHROUGH IN PROGRESS")),
		int(acceptance_autorun.get("walkthrough_complete_step_count", 0)),
		int(acceptance_autorun.get("walkthrough_step_count", 0)),
	])
	lines.append("- Route: %s %d/%d" % [
		String(acceptance_autorun.get("route_status", "in_progress")),
		int(acceptance_autorun.get("complete_step_count", 0)),
		int(acceptance_autorun.get("total_step_count", 0)),
	])
	lines.append("- Errors: %s" % _join_string_array_or_none(acceptance_autorun.get("errors", []) as Array))
	lines.append("")
	var route_record: Dictionary = package.get("playtest_route_record", {}) as Dictionary
	lines.append("## Route")
	lines.append("- Route ID: %s" % String(route_record.get("route_id", "p0_vertical_slice_route")))
	lines.append("- Route status: %s" % String(route_record.get("route_status", "in_progress")))
	lines.append("- Route progress: %d/%d" % [
		int(route_record.get("complete_step_count", 0)),
		int(route_record.get("total_step_count", 0)),
	])
	lines.append("- Route export: %s" % String(route_record.get("export_path", playtest_route_export_path)))
	lines.append("")
	var recap_record: Dictionary = package.get("combat_recap_record", {}) as Dictionary
	lines.append("## Combat Recap")
	lines.append("- Recap report: %s" % String(references.get("combat_recap_report_path", playtest_combat_recap_export_path)))
	lines.append("- Recap markdown: %s" % String(references.get("combat_recap_markdown_path", playtest_combat_recap_markdown_export_path)))
	lines.append("- Outcome: %s" % String(recap_record.get("combat_outcome", "in_progress")).to_upper())
	lines.append("- Defeated: %d" % int(recap_record.get("defeated_count", int(metrics.get("defeated_count", 0)))))
	lines.append("- Player hits: %d" % int(recap_record.get("player_hit_count", int(metrics.get("player_hit_count", 0)))))
	lines.append("- Exit unlocked: %s" % ("yes" if bool(recap_record.get("exit_unlocked", false)) else "no"))
	lines.append("")
	lines.append("Generated by RoomTransitionManager PACKAGE export.")
	return _join_lines(lines)


func _join_string_array_or_none(values: Array) -> String:
	var texts: Array[String] = []
	for value: Variant in values:
		var text: String = String(value)
		if not text.is_empty():
			texts.append(text)
	if texts.is_empty():
		return "none"
	return ", ".join(texts)


func _build_acceptance_viewer_summary_text() -> String:
	var lines: Array[String] = []
	lines.append("ACCEPTANCE VIEWER")
	lines.append("PACKAGE %s | INDEX %s | HISTORY %d" % [
		playtest_acceptance_package_status_text,
		playtest_acceptance_index_status_text,
		playtest_acceptance_history_records.size(),
	])
	var gate_state: Dictionary = get_p0_acceptance_gate_state()
	lines.append("Gate: %s | %d/%d" % [
		String(gate_state.get("status_text", "P0 ACCEPTANCE BLOCKED")),
		int(gate_state.get("complete_criteria_count", 0)),
		int(gate_state.get("total_criteria_count", 0)),
	])
	var manual_checklist: Dictionary = get_p0_manual_checklist_state()
	lines.append("Manual: %s | %d/%d" % [
		String(manual_checklist.get("status_text", "MANUAL CHECKLIST PENDING")),
		int(manual_checklist.get("passed_count", 0)),
		int(manual_checklist.get("total_count", P0_MANUAL_CHECKLIST_ITEMS.size())),
	])
	var final_review: Dictionary = get_p0_final_review_state()
	var final_reviewer: String = String(final_review.get("reviewer", ""))
	lines.append("Final: %s | %s" % [
		String(final_review.get("status_text", "P0 FINAL REVIEW BLOCKED")),
		final_reviewer if bool(final_review.get("signed_off", false)) else "unsigned",
	])
	var failure_diagnosis: Dictionary = get_playtest_acceptance_failure_diagnosis_state()
	lines.append("Diagnosis: %s | issues %d" % [
		String(failure_diagnosis.get("status_text", "DIAGNOSIS ACTION REQUIRED")),
		int(failure_diagnosis.get("issue_count", 0)),
	])
	if bool(failure_diagnosis.get("has_failures", false)):
		var diagnosis_missing_path: String = _first_non_empty_string(failure_diagnosis.get("missing_paths", []) as Array)
		var diagnosis_action: String = _first_non_empty_string(failure_diagnosis.get("recommended_actions", []) as Array)
		if not diagnosis_missing_path.is_empty():
			lines.append("Diagnosis missing: %s" % diagnosis_missing_path)
		if not diagnosis_action.is_empty():
			lines.append("Action: %s" % diagnosis_action)
	var repair_state: Dictionary = get_playtest_acceptance_repair_state()
	lines.append("Repair: %s" % String(repair_state.get("status_text", "REPAIR READY")))
	var archive_state: Dictionary = get_playtest_acceptance_archive_state()
	lines.append("Archive: %s | %s" % [
		String(archive_state.get("status_text", "ARCHIVE READY")),
		String(archive_state.get("archive_dir", "")),
	])
	var guidance_evidence: Dictionary = get_playtest_guidance_evidence_state()
	lines.append("Guidance: %s | rooms %d | active %d | route %d | victory %d" % [
		String(guidance_evidence.get("status_text", "GUIDANCE PENDING")),
		int(guidance_evidence.get("room_count", 0)),
		int(guidance_evidence.get("active_guidance_count", 0)),
		int(guidance_evidence.get("route_guidance_count", 0)),
		int(guidance_evidence.get("victory_guidance_count", 0)),
	])
	var walkthrough_state: Dictionary = get_p0_acceptance_walkthrough_state()
	lines.append("Walkthrough: %s | %d/%d" % [
		String(walkthrough_state.get("status_text", "WALKTHROUGH IN PROGRESS")),
		int(walkthrough_state.get("complete_step_count", 0)),
		int(walkthrough_state.get("step_count", 0)),
	])
	var formal_playtest: Dictionary = get_formal_playtest_acceptance_state()
	lines.append("Formal: %s | walkthrough %d/%d | restarts %d | room %s" % [
		String(formal_playtest.get("status_text", "FORMAL DISABLED")),
		int(formal_playtest.get("walkthrough_complete_step_count", 0)),
		int(formal_playtest.get("walkthrough_step_count", 0)),
		int(formal_playtest.get("restart_count", 0)),
		String(formal_playtest.get("current_room_id", current_room_id)),
	])
	var release_checklist: Dictionary = get_p0_release_checklist_state()
	lines.append("Release: %s | %d/%d" % [
		String(release_checklist.get("status_text", "P0 RELEASE CHECKLIST BLOCKED")),
		int(release_checklist.get("complete_item_count", 0)),
		int(release_checklist.get("item_count", 0)),
	])
	var playtest_handoff: Dictionary = get_p0_playtest_handoff_state()
	lines.append("Handoff: %s | %s" % [
		String(playtest_handoff.get("status_text", "HANDOFF PENDING")),
		String(playtest_handoff.get("export_path", p0_playtest_handoff_export_path)),
	])
	var playtest_feedback: Dictionary = get_p0_playtest_feedback_state()
	var latest_feedback: Dictionary = playtest_feedback.get("latest_record", {}) as Dictionary
	lines.append("Feedback: %s | records %d | %s | %s" % [
		String(playtest_feedback.get("status_text", "FEEDBACK EMPTY")),
		int(playtest_feedback.get("record_count", 0)),
		String(latest_feedback.get("tester", "none")),
		String(latest_feedback.get("completion_result", "none")),
	])
	var playtest_feedback_analysis: Dictionary = get_p0_playtest_feedback_analysis_state()
	lines.append("Feedback Analysis: %s" % String(playtest_feedback_analysis.get("summary_text", "FEEDBACK ANALYSIS EMPTY | blockers 0 | avg clear 0.0s")))
	var feedback_tuning_actions: Dictionary = get_p0_feedback_tuning_actions_state()
	lines.append("Feedback Actions: %s" % String(feedback_tuning_actions.get("summary_text", "FEEDBACK ACTIONS EMPTY | 0/0 | P0 0")))
	var latest_record: Dictionary = _get_acceptance_history_record_at(-1)
	var previous_record: Dictionary = _get_acceptance_history_record_at(-2)
	if not latest_record.is_empty():
		var latest_metrics: Dictionary = latest_record.get("metrics", {}) as Dictionary
		lines.append("LATEST #%d | Defeated %d | Hits %d | Deaths %d | HP %d" % [
			int(latest_record.get("sequence", 0)),
			int(latest_metrics.get("defeated_count", 0)),
			int(latest_metrics.get("player_hit_count", 0)),
			int(latest_metrics.get("player_death_count", 0)),
			int(latest_metrics.get("player_hp", 0)),
		])
		if not previous_record.is_empty():
			var previous_metrics: Dictionary = previous_record.get("metrics", {}) as Dictionary
			var delta: Dictionary = latest_record.get("delta_from_previous", {}) as Dictionary
			lines.append("PREVIOUS #%d | Defeated %d | Hits %d | Deaths %d | HP %d" % [
				int(previous_record.get("sequence", 0)),
				int(previous_metrics.get("defeated_count", 0)),
				int(previous_metrics.get("player_hit_count", 0)),
				int(previous_metrics.get("player_death_count", 0)),
				int(previous_metrics.get("player_hp", 0)),
			])
			lines.append("Δ defeated %s | Δ hits %s | Δ deaths %s | Δ HP %s" % [
				_signed_int_text(int(delta.get("defeated_count", 0))),
				_signed_int_text(int(delta.get("player_hit_count", 0))),
				_signed_int_text(int(delta.get("player_death_count", 0))),
				_signed_int_text(int(delta.get("player_hp", 0))),
			])
	else:
		lines.append("LATEST: none")
		lines.append("PREVIOUS: none")
		lines.append("Δ defeated +0 | Δ hits +0 | Δ deaths +0 | Δ HP +0")

	var screenshot_count: int = playtest_acceptance_screenshot_records.size()
	var valid_layout_count: int = 0
	for record: Dictionary in playtest_acceptance_screenshot_records:
		if bool(record.get("layout_valid", false)):
			valid_layout_count += 1
	lines.append("Screenshots %d/2 | Layouts valid %d/2" % [screenshot_count, valid_layout_count])
	var evidence_state: Dictionary = get_playtest_acceptance_evidence_check_state()
	var evidence_status_text: String = String(evidence_state.get("status_text", "NOT CHECKED"))
	lines.append("Evidence: %s | Screenshots %d/2" % [
		evidence_status_text,
		int(evidence_state.get("valid_screenshot_count", 0)),
	])
	if evidence_status_text != "NOT CHECKED" and not bool(evidence_state.get("is_valid", false)):
		var missing_path_text: String = _first_non_empty_string(evidence_state.get("missing_paths", []) as Array)
		var error_text: String = _first_non_empty_string(evidence_state.get("errors", []) as Array)
		if not missing_path_text.is_empty():
			lines.append("Missing: %s" % missing_path_text)
		if not error_text.is_empty():
			lines.append("Error: %s" % error_text)
	for record: Dictionary in playtest_acceptance_screenshot_records:
		lines.append("%s: %s" % [
			String(record.get("viewport_label", "")),
			String(record.get("path", "")),
		])
	var route_record: Dictionary = _build_playtest_route_record()
	lines.append("Route %d/%d %s" % [
		int(route_record.get("complete_step_count", 0)),
		int(route_record.get("total_step_count", 0)),
		String(route_record.get("route_status", "in_progress")),
	])
	lines.append("Route: %s" % playtest_route_export_path)
	var recap_record: Dictionary = playtest_latest_combat_recap_record.duplicate(true)
	if recap_record.is_empty():
		recap_record = _build_playtest_combat_recap_record()
	lines.append(_build_playtest_combat_recap_summary_text(recap_record))
	lines.append("Package: %s" % playtest_acceptance_package_export_path)
	lines.append("Index: %s" % playtest_acceptance_index_export_path)
	return _join_lines(lines)


func _first_non_empty_string(values: Array) -> String:
	for value: Variant in values:
		var text: String = String(value)
		if not text.is_empty():
			return text
	return ""


func _build_combat_segment_viewer_summary_text(recap_record: Dictionary = {}) -> String:
	var active_record: Dictionary = recap_record
	if active_record.is_empty():
		active_record = playtest_latest_combat_recap_record.duplicate(true)
	if active_record.is_empty():
		active_record = _build_playtest_combat_recap_record()
	var combat_outcome: String = String(active_record.get("combat_outcome", "in_progress"))
	var timeline_segments: Array = active_record.get("timeline_segments", []) as Array
	var lines: Array[String] = []
	lines.append("COMBAT SEGMENTS")
	lines.append("Segments %d | Outcome %s" % [timeline_segments.size(), combat_outcome.to_upper()])
	for index: int in range(timeline_segments.size()):
		var segment_value: Variant = timeline_segments[index]
		if not segment_value is Dictionary:
			continue
		var segment: Dictionary = segment_value as Dictionary
		lines.append("%d. %s | %s | %d events | %s -> %s" % [
			index + 1,
			String(segment.get("segment_title", "Timeline Segment")),
			String(segment.get("room_id", "")),
			int(segment.get("event_count", 0)),
			String(segment.get("first_event_type", "")),
			String(segment.get("last_event_type", "")),
		])
	return _join_lines(lines)


func _build_acceptance_history_summary_text() -> String:
	return _build_acceptance_viewer_summary_text()


func _build_playtest_route_summary_text(route_record: Dictionary = {}) -> String:
	var active_record: Dictionary = route_record
	if active_record.is_empty():
		active_record = _build_playtest_route_record()
	return "ROUTE %d/%d %s | Route: %s" % [
		int(active_record.get("complete_step_count", 0)),
		int(active_record.get("total_step_count", 0)),
		String(active_record.get("route_status", "in_progress")),
		String(active_record.get("export_path", playtest_route_export_path)),
	]


func _build_playtest_combat_recap_record() -> Dictionary:
	var metrics: Dictionary = get_playtest_metrics_state()
	var combat_loop: Dictionary = _get_current_room_combat_loop_state()
	var respawn_state: Dictionary = _get_current_room_respawn_state()
	var exit_state: Dictionary = _get_current_room_exit_state()
	var soul_drop_state: Dictionary = _get_current_room_soul_drop_state()
	var timeline_state: Dictionary = get_playtest_combat_timeline_state()
	var route_record: Dictionary = _build_playtest_route_record()
	var defeated_count: int = int(combat_loop.get("defeated_count", metrics.get("defeated_count", 0)))
	var player_hit_count: int = int(metrics.get("player_hit_count", 0))
	var player_death_count: int = int(metrics.get("player_death_count", 0))
	var player_hp: int = int(metrics.get("player_hp", 0))
	var player_soul: int = int(metrics.get("player_soul", 0))
	var pending_drop_count: int = int(soul_drop_state.get("pending_drop_count", combat_loop.get("pending_drop_count", 0)))
	var visible_drop_count: int = int(soul_drop_state.get("visible_drop_count", 0))
	var exit_unlocked: bool = bool(exit_state.get("unlocked", false))
	var exit_activated: bool = bool(exit_state.get("activated", false))
	var clear_reward_claimed: bool = bool(combat_loop.get("clear_reward_claimed", false))
	var combat_outcome: String = "clear" if clear_reward_claimed and exit_unlocked else "in_progress"
	var route_status: String = String(route_record.get("route_status", "in_progress"))
	var route_complete_step_count: int = int(route_record.get("complete_step_count", 0))
	var route_total_step_count: int = int(route_record.get("total_step_count", 0))
	var timeline_events: Array[Dictionary] = _extract_combat_timeline_events(timeline_state)
	var timeline_segments: Array[Dictionary] = _build_combat_timeline_segments(timeline_events)
	var timeline_metrics: Dictionary = _build_combat_timeline_metrics(timeline_events)
	var sections: Array[Dictionary] = _build_playtest_combat_recap_sections(
		defeated_count,
		player_hit_count,
		player_death_count,
		player_hp,
		player_soul,
		pending_drop_count,
		visible_drop_count,
		exit_unlocked,
		exit_activated,
		clear_reward_claimed,
		route_status,
		route_complete_step_count,
		route_total_step_count
	)
	return {
		"schema_version": 1,
		"report_type": "p0_playtest_combat_recap",
		"recap_id": "p0_playtest_combat_recap",
		"exported_at_msec": Time.get_ticks_msec(),
		"export_sequence": playtest_combat_recap_export_count + 1,
		"current_room_id": current_room_id,
		"combat_outcome": combat_outcome,
		"clear_reward_claimed": clear_reward_claimed,
		"exit_unlocked": exit_unlocked,
		"exit_activated": exit_activated,
		"defeated_count": defeated_count,
		"player_hit_count": player_hit_count,
		"player_death_count": player_death_count,
		"player_hp": player_hp,
		"player_soul": player_soul,
		"pending_drop_count": pending_drop_count,
		"visible_drop_count": visible_drop_count,
		"timeline_event_count": timeline_events.size(),
		"timeline_events": timeline_events,
		"timeline_segments": timeline_segments,
		"timeline_segment_count": timeline_segments.size(),
		"timeline_metrics": timeline_metrics,
		"respawn_count": int(respawn_state.get("respawn_count", 0)),
		"route_record": {
			"route_id": String(route_record.get("route_id", "p0_vertical_slice_route")),
			"route_status": route_status,
			"complete_step_count": route_complete_step_count,
			"total_step_count": route_total_step_count,
		},
		"sections": sections,
	}


func _build_playtest_combat_recap_sections(defeated_count: int, player_hit_count: int, player_death_count: int, player_hp: int, player_soul: int, pending_drop_count: int, visible_drop_count: int, exit_unlocked: bool, exit_activated: bool, clear_reward_claimed: bool, route_status: String, route_complete_step_count: int, route_total_step_count: int) -> Array[Dictionary]:
	var outcome_label: String = "CLEAR" if clear_reward_claimed and exit_unlocked else "IN_PROGRESS"
	return [
		_build_playtest_combat_recap_section("Battle Result", [
			"Outcome: %s" % outcome_label,
			"Room: %s" % current_room_id,
			"Clear reward: %s" % ("yes" if clear_reward_claimed else "no"),
		]),
		_build_playtest_combat_recap_section("Kills & Hits", [
			"Defeated enemies: %d" % defeated_count,
			"Player hits taken: %d" % player_hit_count,
			"Player deaths: %d" % player_death_count,
			"Player HP: %d" % player_hp,
		]),
		_build_playtest_combat_recap_section("Drops", [
			"Drops spawned: %d" % defeated_count,
			"Pending drops: %d" % pending_drop_count,
			"Visible drops: %d" % visible_drop_count,
			"Player soul: %d" % player_soul,
		]),
		_build_playtest_combat_recap_section("Exit & Route", [
			"EXIT unlocked: %s" % ("yes" if exit_unlocked else "no"),
			"EXIT activated: %s" % ("yes" if exit_activated else "no"),
			"Route: %s %d/%d" % [route_status, route_complete_step_count, route_total_step_count],
			"Route export: %s" % playtest_route_export_path,
		]),
	]


func _build_playtest_combat_recap_section(title: String, lines: Array[String]) -> Dictionary:
	return {
		"title": title,
		"lines": lines.duplicate(true),
	}


func _extract_combat_timeline_events(timeline_state: Dictionary) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var raw_events: Array = timeline_state.get("events", []) as Array
	for event_value: Variant in raw_events:
		if not event_value is Dictionary:
			continue
		events.append((event_value as Dictionary).duplicate(true))
	return events


func _build_combat_timeline_segments(timeline_events: Array[Dictionary]) -> Array[Dictionary]:
	var segments: Array[Dictionary] = []
	var current_segment_type: String = ""
	var current_room_id: String = ""
	var current_events: Array[Dictionary] = []
	var current_started_at_msec: int = -1
	var current_ended_at_msec: int = -1
	var current_first_route_sequence: int = -1
	var current_last_route_sequence: int = -1
	var current_first_event_type: String = ""
	var current_last_event_type: String = ""
	for event: Dictionary in timeline_events:
		var next_segment_type: String = _resolve_combat_timeline_segment_type(event, current_segment_type)
		if current_events.is_empty():
			current_segment_type = next_segment_type
			current_room_id = String(event.get("room_id", current_room_id))
			current_started_at_msec = int(event.get("elapsed_msec", 0))
			current_first_route_sequence = int(event.get("route_sequence", event.get("sequence", 0)))
			current_first_event_type = String(event.get("event_type", ""))
		elif next_segment_type != current_segment_type:
			segments.append(_build_combat_timeline_segment_record(
				current_segment_type,
				current_room_id,
				current_started_at_msec,
				current_ended_at_msec,
				current_first_route_sequence,
				current_last_route_sequence,
				current_first_event_type,
				current_last_event_type,
				current_events
			))
			current_events = []
			current_segment_type = next_segment_type
			current_room_id = String(event.get("room_id", current_room_id))
			current_started_at_msec = int(event.get("elapsed_msec", 0))
			current_first_route_sequence = int(event.get("route_sequence", event.get("sequence", 0)))
			current_first_event_type = String(event.get("event_type", ""))
		current_events.append(event.duplicate(true))
		current_ended_at_msec = int(event.get("elapsed_msec", current_started_at_msec))
		current_last_route_sequence = int(event.get("route_sequence", event.get("sequence", 0)))
		current_last_event_type = String(event.get("event_type", ""))
	if not current_events.is_empty():
		segments.append(_build_combat_timeline_segment_record(
			current_segment_type,
			current_room_id,
			current_started_at_msec,
			current_ended_at_msec,
			current_first_route_sequence,
			current_last_route_sequence,
			current_first_event_type,
			current_last_event_type,
			current_events
		))
	return segments


func _resolve_combat_timeline_segment_type(event: Dictionary, current_segment_type: String) -> String:
	var room_id: String = String(event.get("room_id", ""))
	var event_type: String = String(event.get("event_type", ""))
	if room_id == "p0_enemy_spawn_test":
		return "normal_room"
	if room_id == "p0_boss_001_test":
		if event_type == "return_gate_unlocked" or event_type == "return_gate_activated":
			return "return_room"
		if current_segment_type == "return_room":
			return "return_room"
		return "boss_room"
	if room_id.is_empty():
		return "timeline"
	return room_id


func _build_combat_timeline_segment_record(segment_type: String, room_id: String, started_at_msec: int, ended_at_msec: int, first_route_sequence: int, last_route_sequence: int, first_event_type: String, last_event_type: String, segment_events: Array[Dictionary]) -> Dictionary:
	return {
		"segment_type": segment_type,
		"segment_title": _combat_timeline_segment_title(segment_type),
		"room_id": room_id,
		"started_at_msec": started_at_msec,
		"ended_at_msec": ended_at_msec,
		"first_route_sequence": first_route_sequence,
		"last_route_sequence": last_route_sequence,
		"event_count": segment_events.size(),
		"first_event_type": first_event_type,
		"last_event_type": last_event_type,
		"events": segment_events.duplicate(true),
	}


func _combat_timeline_segment_title(segment_type: String) -> String:
	match segment_type:
		"normal_room":
			return "普通房间段"
		"boss_room":
			return "Boss 房段"
		"return_room":
			return "返回段"
		_:
			return "Timeline Segment"


func _build_playtest_combat_recap_record_with_summary() -> Dictionary:
	var recap_record: Dictionary = _build_playtest_combat_recap_record()
	recap_record["summary_text"] = _build_playtest_combat_recap_summary_text(recap_record)
	return recap_record


func _build_playtest_combat_recap_summary_text(recap_record: Dictionary = {}) -> String:
	var active_record: Dictionary = recap_record
	if active_record.is_empty():
		active_record = _build_playtest_combat_recap_record()
	var combat_outcome_raw: String = String(active_record.get("combat_outcome", "in_progress"))
	var combat_outcome_text: String = combat_outcome_raw.to_upper()
	var route_record: Dictionary = active_record.get("route_record", {}) as Dictionary
	var timeline_metrics: Dictionary = active_record.get("timeline_metrics", {}) as Dictionary
	var timeline_segment_count: int = int(active_record.get("timeline_segment_count", (active_record.get("timeline_segments", []) as Array).size()))
	var timeline_text: String = _build_timeline_metrics_summary_text(timeline_metrics)
	return "RECAP %s | outcome %s | Defeated %d | Hits %d | Deaths %d | Drops %d | Timeline %d | Segments %d | EXIT unlocked %s | EXIT activated %s | Route %d/%d | Path: %s | %s" % [
		combat_outcome_text,
		combat_outcome_raw,
		int(active_record.get("defeated_count", 0)),
		int(active_record.get("player_hit_count", 0)),
		int(active_record.get("player_death_count", 0)),
		int(active_record.get("defeated_count", 0)),
		int(active_record.get("timeline_event_count", 0)),
		timeline_segment_count,
		"yes" if bool(active_record.get("exit_unlocked", false)) else "no",
		"yes" if bool(active_record.get("exit_activated", false)) else "no",
		int(route_record.get("complete_step_count", 0)),
		int(route_record.get("total_step_count", 0)),
		playtest_combat_recap_export_path,
		timeline_text,
	]


func _build_timeline_metrics_summary_text(timeline_metrics: Dictionary) -> String:
	if timeline_metrics.is_empty():
		return "TIMELINE COMPLETE NO | FIRST HIT -- | FIRST KILL -- | CLEAR -- | EXIT -- | PICKUP --"
	return "TIMELINE COMPLETE %s | FIRST HIT %s | FIRST KILL %s | CLEAR %s | EXIT %s | PICKUP %s" % [
		"YES" if bool(timeline_metrics.get("timeline_complete", false)) else "NO",
		_timeline_metric_value_text(timeline_metrics.get("first_player_hit_msec", -1)),
		_timeline_metric_value_text(timeline_metrics.get("first_enemy_defeat_msec", -1)),
		_timeline_metric_value_text(timeline_metrics.get("clear_reward_msec", -1)),
		_timeline_metric_value_text(timeline_metrics.get("exit_unlock_msec", -1)),
		_timeline_metric_value_text(timeline_metrics.get("drop_collection_msec", -1)),
	]


func _build_combat_timeline_metrics(timeline_events: Array[Dictionary]) -> Dictionary:
	var metrics: Dictionary = {
		"event_count": timeline_events.size(),
		"player_hit_count": 0,
		"enemy_defeat_count": 0,
		"drop_spawn_count": 0,
		"drop_collection_count": 0,
		"clear_reward_count": 0,
		"exit_unlock_count": 0,
		"first_event_type": "",
		"last_event_type": "",
		"first_player_hit_msec": -1,
		"first_enemy_defeat_msec": -1,
		"clear_reward_msec": -1,
		"exit_unlock_msec": -1,
		"drop_collection_msec": -1,
		"time_to_first_defeat_after_hit_msec": -1,
		"drop_collection_after_exit_unlock_msec": -1,
		"timeline_complete": false,
	}
	if timeline_events.is_empty():
		return metrics

	var first_player_hit_msec: int = -1
	var first_enemy_defeat_msec: int = -1
	var clear_reward_msec: int = -1
	var exit_unlock_msec: int = -1
	var drop_collection_msec: int = -1
	var first_event_type: String = ""
	var last_event_type: String = ""
	for event: Dictionary in timeline_events:
		var event_type: String = String(event.get("event_type", ""))
		var elapsed_msec: int = int(event.get("elapsed_msec", -1))
		if first_event_type.is_empty():
			first_event_type = event_type
		last_event_type = event_type
		match event_type:
			"player_hit":
				metrics["player_hit_count"] = int(metrics.get("player_hit_count", 0)) + 1
				if first_player_hit_msec < 0:
					first_player_hit_msec = elapsed_msec
			"enemy_defeated":
				metrics["enemy_defeat_count"] = int(metrics.get("enemy_defeat_count", 0)) + 1
				if first_enemy_defeat_msec < 0:
					first_enemy_defeat_msec = elapsed_msec
			"soul_drop_spawned":
				metrics["drop_spawn_count"] = int(metrics.get("drop_spawn_count", 0)) + 1
			"soul_drops_collected":
				metrics["drop_collection_count"] = int(metrics.get("drop_collection_count", 0)) + 1
				if drop_collection_msec < 0:
					drop_collection_msec = elapsed_msec
			"clear_reward_claimed":
				metrics["clear_reward_count"] = int(metrics.get("clear_reward_count", 0)) + 1
				if clear_reward_msec < 0:
					clear_reward_msec = elapsed_msec
			"exit_unlocked":
				metrics["exit_unlock_count"] = int(metrics.get("exit_unlock_count", 0)) + 1
				if exit_unlock_msec < 0:
					exit_unlock_msec = elapsed_msec
			_:
				pass

	metrics["first_event_type"] = first_event_type
	metrics["last_event_type"] = last_event_type
	metrics["first_player_hit_msec"] = first_player_hit_msec
	metrics["first_enemy_defeat_msec"] = first_enemy_defeat_msec
	metrics["clear_reward_msec"] = clear_reward_msec
	metrics["exit_unlock_msec"] = exit_unlock_msec
	metrics["drop_collection_msec"] = drop_collection_msec
	if first_player_hit_msec >= 0 and first_enemy_defeat_msec >= 0:
		metrics["time_to_first_defeat_after_hit_msec"] = first_enemy_defeat_msec - first_player_hit_msec
	if exit_unlock_msec >= 0 and drop_collection_msec >= 0:
		metrics["drop_collection_after_exit_unlock_msec"] = drop_collection_msec - exit_unlock_msec
	metrics["timeline_complete"] = (
		int(metrics.get("player_hit_count", 0)) > 0
		and int(metrics.get("enemy_defeat_count", 0)) > 0
		and int(metrics.get("drop_spawn_count", 0)) > 0
		and int(metrics.get("drop_collection_count", 0)) > 0
		and int(metrics.get("clear_reward_count", 0)) > 0
		and int(metrics.get("exit_unlock_count", 0)) > 0
	)
	return metrics


func _export_playtest_combat_recap_markdown(recap_record: Dictionary) -> bool:
	var file: FileAccess = FileAccess.open(playtest_combat_recap_markdown_export_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(_build_playtest_combat_recap_markdown(recap_record))
	return true


func _build_playtest_combat_recap_markdown(recap_record: Dictionary) -> String:
	var lines: Array[String] = []
	lines.append("# P0 Combat Recap")
	lines.append("")
	lines.append("- Report JSON: %s" % playtest_combat_recap_export_path)
	lines.append("- Outcome: %s" % String(recap_record.get("combat_outcome", "in_progress")).to_upper())
	lines.append("- Room: %s" % String(recap_record.get("current_room_id", current_room_id)))
	lines.append("- Summary: %s" % String(recap_record.get("summary_text", "")))
	lines.append("")
	var sections: Array = recap_record.get("sections", []) as Array
	for section_value: Variant in sections:
		if not section_value is Dictionary:
			continue
		var section: Dictionary = section_value as Dictionary
		lines.append("## %s" % String(section.get("title", "Section")))
		var section_lines: Array = section.get("lines", []) as Array
		for section_line_value: Variant in section_lines:
			lines.append("- %s" % String(section_line_value))
		lines.append("")
	var timeline_metrics: Dictionary = recap_record.get("timeline_metrics", {}) as Dictionary
	lines.append("## Timeline Metrics")
	lines.append("- Timeline complete: %s" % ("yes" if bool(timeline_metrics.get("timeline_complete", false)) else "no"))
	lines.append("- Event count: %d" % int(timeline_metrics.get("event_count", 0)))
	lines.append("- First player hit: %s" % _timeline_metric_value_text(timeline_metrics.get("first_player_hit_msec", -1)))
	lines.append("- First enemy defeat: %s" % _timeline_metric_value_text(timeline_metrics.get("first_enemy_defeat_msec", -1)))
	lines.append("- Clear reward: %s" % _timeline_metric_value_text(timeline_metrics.get("clear_reward_msec", -1)))
	lines.append("- Exit unlock: %s" % _timeline_metric_value_text(timeline_metrics.get("exit_unlock_msec", -1)))
	lines.append("- Drop collection: %s" % _timeline_metric_value_text(timeline_metrics.get("drop_collection_msec", -1)))
	lines.append("- Hit -> first defeat: %s" % _timeline_metric_value_text(timeline_metrics.get("time_to_first_defeat_after_hit_msec", -1)))
	lines.append("- Drop collection after exit: %s" % _timeline_metric_value_text(timeline_metrics.get("drop_collection_after_exit_unlock_msec", -1)))
	lines.append("")
	var timeline_segments: Array = recap_record.get("timeline_segments", []) as Array
	if not timeline_segments.is_empty():
		lines.append("## Timeline Segments")
		for segment_value: Variant in timeline_segments:
			if not segment_value is Dictionary:
				continue
			var segment: Dictionary = segment_value as Dictionary
			lines.append("### %s" % String(segment.get("segment_title", "Timeline Segment")))
			lines.append("- Room: %s" % String(segment.get("room_id", "")))
			lines.append("- Events: %d" % int(segment.get("event_count", 0)))
			lines.append("- Span: %s -> %s" % [
				String(segment.get("first_event_type", "")),
				String(segment.get("last_event_type", "")),
			])
			var segment_events: Array = segment.get("events", []) as Array
			for event_value: Variant in segment_events:
				if not event_value is Dictionary:
					continue
				lines.append("- %s" % _build_combat_timeline_markdown_line(event_value as Dictionary))
			lines.append("")
	var timeline_events: Array = recap_record.get("timeline_events", []) as Array
	if not timeline_events.is_empty():
		lines.append("## Timeline")
		for event_value: Variant in timeline_events:
			if not event_value is Dictionary:
				continue
			lines.append("- %s" % _build_combat_timeline_markdown_line(event_value as Dictionary))
		lines.append("")
	return _join_lines(lines)


func _timeline_metric_value_text(value: Variant) -> String:
	var metric_value: int = int(value)
	if metric_value < 0:
		return "--"
	return "%dms" % metric_value


func _build_combat_timeline_markdown_line(event: Dictionary) -> String:
	var detail_parts: Array[String] = []
	var detail_keys: Array[String] = [
		"route_sequence",
		"room_id",
		"source_id",
		"enemy_id",
		"boss_id",
		"boss_name",
		"boss_phase",
		"phase_name",
		"damage",
		"amount",
		"drop_count",
		"defeated_count",
		"target_room_id",
	]
	for key: String in detail_keys:
		if event.has(key):
			detail_parts.append("%s=%s" % [key, str(event.get(key))])
	var detail_text: String = ""
	if not detail_parts.is_empty():
		detail_text = " | " + ", ".join(detail_parts)
	return "#%03d +%dms %s%s" % [
		int(event.get("sequence", 0)),
		int(event.get("elapsed_msec", 0)),
		String(event.get("event_type", "event")),
		detail_text,
	]


func _sorted_dictionary_keys(source: Dictionary) -> Array[String]:
	var keys: Array[String] = []
	for key: Variant in source.keys():
		keys.append(String(key))
	keys.sort()
	return keys


func _join_lines(lines: Array[String]) -> String:
	var output: String = ""
	for line: String in lines:
		output += line + "\n"
	return output


func _signed_int_text(value: int) -> String:
	return "+%d" % value if value > 0 else "%d" % value


func _viewport_label(viewport_size: Vector2) -> String:
	return "%dx%d" % [int(viewport_size.x), int(viewport_size.y)]


func _build_acceptance_referenced_reports(playtest_report_ok: bool = false, combat_tuning_report_ok: bool = false, combat_recap_report_ok: bool = false) -> Dictionary:
	return {
		"playtest_report_path": playtest_report_export_path,
		"playtest_report_exported": playtest_report_ok,
		"combat_tuning_report_path": _get_current_room_combat_tuning_export_path(),
		"combat_tuning_report_exported": combat_tuning_report_ok,
		"combat_recap_report_path": playtest_combat_recap_export_path,
		"combat_recap_report_exported": combat_recap_report_ok,
		"combat_recap_markdown_path": playtest_combat_recap_markdown_export_path,
		"combat_recap_markdown_exported": combat_recap_report_ok,
	}


func _export_current_room_combat_tuning_report() -> bool:
	if current_room == null or not is_instance_valid(current_room):
		return false
	if not current_room.has_method("export_combat_tuning_report"):
		return false
	return bool(current_room.call("export_combat_tuning_report"))


func _get_current_room_runtime_combat_tuning_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_runtime_combat_tuning_state"):
		return {}
	return current_room.call("get_runtime_combat_tuning_state") as Dictionary


func _get_current_room_enemy_runtime_tuning_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_enemy_runtime_tuning_state"):
		return {}
	return current_room.call("get_enemy_runtime_tuning_state") as Dictionary


func _get_current_room_combat_tuning_comparison_state() -> Dictionary:
	if current_room == null or not is_instance_valid(current_room):
		return {}
	if not current_room.has_method("get_combat_tuning_comparison_state"):
		return {}
	return current_room.call("get_combat_tuning_comparison_state") as Dictionary


func _get_current_room_combat_tuning_export_path() -> String:
	if current_room == null or not is_instance_valid(current_room):
		return ""
	if not current_room.has_method("get_combat_tuning_export_path"):
		return ""
	return String(current_room.call("get_combat_tuning_export_path"))


func _build_playtest_input_hint_text() -> String:
	return "Controls: %s Move | %s Move | %s Attack | %s Pause" % [
		String((PLAYTEST_INPUT_HINTS["move_left"] as Dictionary).get("binding_text", "")),
		String((PLAYTEST_INPUT_HINTS["move_right"] as Dictionary).get("binding_text", "")),
		String((PLAYTEST_INPUT_HINTS["attack"] as Dictionary).get("binding_text", "")),
		String((PLAYTEST_INPUT_HINTS["pause"] as Dictionary).get("binding_text", "")),
	]


func _build_playtest_goals_text() -> String:
	return "P0 GOALS\n%s\nClear 5 enemies, open Boss Gate, defeat Boss_001, return, then test respawn." % _build_playtest_input_hint_text()


func _build_playtest_guide_body_text() -> String:
	return "This build opens directly into the P0 combat test room.\n\n%s\n\nCheck enemy windup readability, hit timing, soul pickup, Boss Gate routing, Boss_001 return flow, pause save/load, and checkpoint respawn." % _build_playtest_input_hint_text()


func _build_playtest_shell() -> void:
	_playtest_shell_layer = get_node_or_null("PlaytestShellLayer") as CanvasLayer
	if _playtest_shell_layer == null:
		_playtest_shell_layer = CanvasLayer.new()
		_playtest_shell_layer.name = "PlaytestShellLayer"
		_playtest_shell_layer.layer = 109
		_playtest_shell_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_playtest_shell_layer)

	_playtest_toolbar = _playtest_shell_layer.get_node_or_null("PlaytestToolbar") as Panel
	if _playtest_toolbar == null:
		_playtest_toolbar = Panel.new()
		_playtest_toolbar.name = "PlaytestToolbar"
		_playtest_toolbar.position = Vector2(24.0, 18.0)
		_playtest_toolbar.size = Vector2(438.0, 106.0)
		_playtest_toolbar.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_shell_layer.add_child(_playtest_toolbar)

	_playtest_guide_button = _add_playtest_button(_playtest_toolbar, "GuideButton", "GUIDE", Vector2(14.0, 10.0), Vector2(92.0, 26.0), _on_playtest_guide_pressed)
	_playtest_restart_button = _add_playtest_button(_playtest_toolbar, "RestartRunButton", "RESTART RUN", Vector2(114.0, 10.0), Vector2(126.0, 26.0), _on_playtest_restart_pressed)
	_playtest_goals_button = _add_playtest_button(_playtest_toolbar, "GoalsToggleButton", "GOALS ON", Vector2(248.0, 10.0), Vector2(104.0, 26.0), _on_playtest_goals_pressed)
	_playtest_export_button = _add_playtest_button(_playtest_toolbar, "ExportReportButton", "EXPORT", Vector2(360.0, 10.0), Vector2(64.0, 26.0), _on_playtest_export_report_pressed)
	_playtest_acceptance_package_button = _add_playtest_button(_playtest_toolbar, "AcceptancePackageButton", "PACKAGE", Vector2(14.0, 44.0), Vector2(92.0, 26.0), _on_playtest_acceptance_package_pressed)
	_playtest_acceptance_viewer_button = _add_playtest_button(_playtest_toolbar, "AcceptanceViewerButton", "VIEWER", Vector2(112.0, 44.0), Vector2(70.0, 26.0), _on_playtest_acceptance_viewer_pressed)
	_playtest_combat_segment_viewer_button = _add_playtest_button(_playtest_toolbar, "CombatSegmentsButton", "SEGMENTS", Vector2(188.0, 44.0), Vector2(88.0, 26.0), _on_playtest_combat_segment_viewer_pressed)
	_playtest_run_acceptance_button = _add_playtest_button(_playtest_toolbar, "RunAcceptanceButton", "RUN ACCEPTANCE", Vector2(282.0, 44.0), Vector2(142.0, 26.0), _on_playtest_run_acceptance_pressed)
	_playtest_formal_mode_button = _add_playtest_button(_playtest_toolbar, "FormalModeButton", "FORMAL", Vector2(282.0, 76.0), Vector2(142.0, 26.0), _on_playtest_formal_mode_pressed)

	_playtest_status_label = _playtest_toolbar.get_node_or_null("PlaytestStatusLabel") as Label
	if _playtest_status_label == null:
		_playtest_status_label = Label.new()
		_playtest_status_label.name = "PlaytestStatusLabel"
		_playtest_toolbar.add_child(_playtest_status_label)
	if _playtest_status_label != null:
		_playtest_status_label.position = Vector2(14.0, 76.0)
		_playtest_status_label.size = Vector2(256.0, 20.0)
		_playtest_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_acceptance_viewer_panel = _playtest_shell_layer.get_node_or_null("AcceptanceViewerPanel") as Panel
	if _playtest_acceptance_viewer_panel == null:
		_playtest_acceptance_viewer_panel = Panel.new()
		_playtest_acceptance_viewer_panel.name = "AcceptanceViewerPanel"
		_playtest_acceptance_viewer_panel.position = Vector2(496.0, 24.0)
		_playtest_acceptance_viewer_panel.size = Vector2(380.0, 212.0)
		_playtest_acceptance_viewer_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_shell_layer.add_child(_playtest_acceptance_viewer_panel)

	_playtest_acceptance_viewer_summary_label = _playtest_acceptance_viewer_panel.get_node_or_null("AcceptanceViewerSummaryLabel") as Label
	if _playtest_acceptance_viewer_summary_label == null:
		_playtest_acceptance_viewer_summary_label = Label.new()
		_playtest_acceptance_viewer_summary_label.name = "AcceptanceViewerSummaryLabel"
		_playtest_acceptance_viewer_summary_label.position = Vector2(14.0, 10.0)
		_playtest_acceptance_viewer_summary_label.size = Vector2(352.0, 192.0)
		_playtest_acceptance_viewer_panel.add_child(_playtest_acceptance_viewer_summary_label)
	if _playtest_acceptance_viewer_summary_label != null:
		_playtest_acceptance_viewer_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_acceptance_artifacts_label = _playtest_acceptance_viewer_panel.get_node_or_null("AcceptanceArtifactsLabel") as Label
	if _playtest_acceptance_artifacts_label == null:
		_playtest_acceptance_artifacts_label = Label.new()
		_playtest_acceptance_artifacts_label.name = "AcceptanceArtifactsLabel"
		_playtest_acceptance_artifacts_label.position = Vector2(14.0, 116.0)
		_playtest_acceptance_artifacts_label.size = Vector2(352.0, 48.0)
		_playtest_acceptance_viewer_panel.add_child(_playtest_acceptance_artifacts_label)
	if _playtest_acceptance_artifacts_label != null:
		_playtest_acceptance_artifacts_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_acceptance_evidence_check_button = _playtest_acceptance_viewer_panel.get_node_or_null("AcceptanceEvidenceCheckButton") as Button
	if _playtest_acceptance_evidence_check_button == null:
		_playtest_acceptance_evidence_check_button = Button.new()
		_playtest_acceptance_evidence_check_button.name = "AcceptanceEvidenceCheckButton"
		_playtest_acceptance_evidence_check_button.position = Vector2(14.0, 174.0)
		_playtest_acceptance_evidence_check_button.size = Vector2(170.0, 28.0)
		_playtest_acceptance_evidence_check_button.text = "CHECK EVIDENCE"
		_playtest_acceptance_evidence_check_button.pressed.connect(_on_playtest_acceptance_evidence_check_pressed)
		_playtest_acceptance_viewer_panel.add_child(_playtest_acceptance_evidence_check_button)

	_playtest_acceptance_repair_button = _playtest_acceptance_viewer_panel.get_node_or_null("AcceptanceRepairButton") as Button
	if _playtest_acceptance_repair_button == null:
		_playtest_acceptance_repair_button = Button.new()
		_playtest_acceptance_repair_button.name = "AcceptanceRepairButton"
		_playtest_acceptance_repair_button.position = Vector2(196.0, 174.0)
		_playtest_acceptance_repair_button.size = Vector2(170.0, 28.0)
		_playtest_acceptance_repair_button.text = "REPAIR"
		_playtest_acceptance_repair_button.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_acceptance_repair_button.pressed.connect(_on_playtest_acceptance_repair_pressed)
		_playtest_acceptance_viewer_panel.add_child(_playtest_acceptance_repair_button)

	_playtest_manual_checklist_panel = _playtest_shell_layer.get_node_or_null("ManualChecklistPanel") as Panel
	if _playtest_manual_checklist_panel == null:
		_playtest_manual_checklist_panel = Panel.new()
		_playtest_manual_checklist_panel.name = "ManualChecklistPanel"
		_playtest_manual_checklist_panel.position = Vector2(496.0, 248.0)
		_playtest_manual_checklist_panel.size = Vector2(380.0, 184.0)
		_playtest_manual_checklist_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_shell_layer.add_child(_playtest_manual_checklist_panel)

	_playtest_manual_checklist_summary_label = _playtest_manual_checklist_panel.get_node_or_null("ManualChecklistSummaryLabel") as Label
	if _playtest_manual_checklist_summary_label == null:
		_playtest_manual_checklist_summary_label = Label.new()
		_playtest_manual_checklist_summary_label.name = "ManualChecklistSummaryLabel"
		_playtest_manual_checklist_summary_label.position = Vector2(14.0, 10.0)
		_playtest_manual_checklist_summary_label.size = Vector2(352.0, 30.0)
		_playtest_manual_checklist_panel.add_child(_playtest_manual_checklist_summary_label)
	if _playtest_manual_checklist_summary_label != null:
		_playtest_manual_checklist_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_manual_checklist_checkboxes.clear()
	for definition: Dictionary in P0_MANUAL_CHECKLIST_ITEMS:
		var item_id: String = String(definition.get("id", ""))
		var checkbox: CheckBox = _playtest_manual_checklist_panel.get_node_or_null("ManualCheck_%s" % item_id) as CheckBox
		if checkbox == null:
			checkbox = CheckBox.new()
			checkbox.name = "ManualCheck_%s" % item_id
			checkbox.position = Vector2(14.0, 42.0 + float(_playtest_manual_checklist_checkboxes.size()) * 26.0)
			checkbox.size = Vector2(352.0, 24.0)
			checkbox.process_mode = Node.PROCESS_MODE_ALWAYS
			_playtest_manual_checklist_panel.add_child(checkbox)
		checkbox.text = String(definition.get("label", item_id))
		var toggled_handler: Callable = _on_manual_checklist_checkbox_toggled.bind(item_id)
		if not checkbox.toggled.is_connected(toggled_handler):
			checkbox.toggled.connect(toggled_handler)
		_playtest_manual_checklist_checkboxes[item_id] = checkbox

	_playtest_final_review_status_label = _playtest_manual_checklist_panel.get_node_or_null("FinalReviewStatusLabel") as Label
	if _playtest_final_review_status_label == null:
		_playtest_final_review_status_label = Label.new()
		_playtest_final_review_status_label.name = "FinalReviewStatusLabel"
		_playtest_final_review_status_label.position = Vector2(14.0, 150.0)
		_playtest_final_review_status_label.size = Vector2(352.0, 24.0)
		_playtest_manual_checklist_panel.add_child(_playtest_final_review_status_label)
	if _playtest_final_review_status_label != null:
		_playtest_final_review_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_final_review_reviewer_input = _playtest_manual_checklist_panel.get_node_or_null("FinalReviewReviewerInput") as LineEdit
	if _playtest_final_review_reviewer_input == null:
		_playtest_final_review_reviewer_input = LineEdit.new()
		_playtest_final_review_reviewer_input.name = "FinalReviewReviewerInput"
		_playtest_final_review_reviewer_input.position = Vector2(14.0, 178.0)
		_playtest_final_review_reviewer_input.size = Vector2(352.0, 28.0)
		_playtest_final_review_reviewer_input.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_manual_checklist_panel.add_child(_playtest_final_review_reviewer_input)
	_playtest_final_review_reviewer_input.placeholder_text = "Reviewer"

	_playtest_final_review_notes_input = _playtest_manual_checklist_panel.get_node_or_null("FinalReviewNotesInput") as LineEdit
	if _playtest_final_review_notes_input == null:
		_playtest_final_review_notes_input = LineEdit.new()
		_playtest_final_review_notes_input.name = "FinalReviewNotesInput"
		_playtest_final_review_notes_input.position = Vector2(14.0, 212.0)
		_playtest_final_review_notes_input.size = Vector2(352.0, 28.0)
		_playtest_final_review_notes_input.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_manual_checklist_panel.add_child(_playtest_final_review_notes_input)
	_playtest_final_review_notes_input.placeholder_text = "Notes"

	_playtest_final_review_sign_button = _playtest_manual_checklist_panel.get_node_or_null("FinalReviewSignButton") as Button
	if _playtest_final_review_sign_button == null:
		_playtest_final_review_sign_button = Button.new()
		_playtest_final_review_sign_button.name = "FinalReviewSignButton"
		_playtest_final_review_sign_button.position = Vector2(14.0, 250.0)
		_playtest_final_review_sign_button.size = Vector2(170.0, 28.0)
		_playtest_final_review_sign_button.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_final_review_sign_button.pressed.connect(_on_final_review_sign_pressed)
		_playtest_manual_checklist_panel.add_child(_playtest_final_review_sign_button)

	_playtest_final_review_clear_button = _playtest_manual_checklist_panel.get_node_or_null("FinalReviewClearButton") as Button
	if _playtest_final_review_clear_button == null:
		_playtest_final_review_clear_button = Button.new()
		_playtest_final_review_clear_button.name = "FinalReviewClearButton"
		_playtest_final_review_clear_button.position = Vector2(196.0, 250.0)
		_playtest_final_review_clear_button.size = Vector2(170.0, 28.0)
		_playtest_final_review_clear_button.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_final_review_clear_button.pressed.connect(_on_final_review_clear_pressed)
		_playtest_manual_checklist_panel.add_child(_playtest_final_review_clear_button)

	_playtest_feedback_tuning_actions_panel = _playtest_shell_layer.get_node_or_null("FeedbackTuningActionsPanel") as Panel
	if _playtest_feedback_tuning_actions_panel == null:
		_playtest_feedback_tuning_actions_panel = Panel.new()
		_playtest_feedback_tuning_actions_panel.name = "FeedbackTuningActionsPanel"
		_playtest_feedback_tuning_actions_panel.position = Vector2(24.0, 142.0)
		_playtest_feedback_tuning_actions_panel.size = Vector2(438.0, 116.0)
		_playtest_feedback_tuning_actions_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_shell_layer.add_child(_playtest_feedback_tuning_actions_panel)

	_playtest_feedback_tuning_actions_summary_label = _playtest_feedback_tuning_actions_panel.get_node_or_null("FeedbackTuningActionsSummaryLabel") as Label
	if _playtest_feedback_tuning_actions_summary_label == null:
		_playtest_feedback_tuning_actions_summary_label = Label.new()
		_playtest_feedback_tuning_actions_summary_label.name = "FeedbackTuningActionsSummaryLabel"
		_playtest_feedback_tuning_actions_summary_label.position = Vector2(14.0, 8.0)
		_playtest_feedback_tuning_actions_summary_label.size = Vector2(410.0, 22.0)
		_playtest_feedback_tuning_actions_panel.add_child(_playtest_feedback_tuning_actions_summary_label)
	if _playtest_feedback_tuning_actions_summary_label != null:
		_playtest_feedback_tuning_actions_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_feedback_panel = _playtest_shell_layer.get_node_or_null("PlaytestFeedbackPanel") as Panel
	if _playtest_feedback_panel == null:
		_playtest_feedback_panel = Panel.new()
		_playtest_feedback_panel.name = "PlaytestFeedbackPanel"
		_playtest_feedback_panel.position = Vector2(496.0, 548.0)
		_playtest_feedback_panel.size = Vector2(380.0, 148.0)
		_playtest_feedback_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_shell_layer.add_child(_playtest_feedback_panel)

	_playtest_feedback_status_label = _playtest_feedback_panel.get_node_or_null("FeedbackStatusLabel") as Label
	if _playtest_feedback_status_label == null:
		_playtest_feedback_status_label = Label.new()
		_playtest_feedback_status_label.name = "FeedbackStatusLabel"
		_playtest_feedback_status_label.position = Vector2(14.0, 6.0)
		_playtest_feedback_status_label.size = Vector2(352.0, 18.0)
		_playtest_feedback_panel.add_child(_playtest_feedback_status_label)
	if _playtest_feedback_status_label != null:
		_playtest_feedback_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_feedback_tester_input = _playtest_feedback_panel.get_node_or_null("FeedbackTesterInput") as LineEdit
	if _playtest_feedback_tester_input == null:
		_playtest_feedback_tester_input = LineEdit.new()
		_playtest_feedback_tester_input.name = "FeedbackTesterInput"
		_playtest_feedback_tester_input.position = Vector2(14.0, 28.0)
		_playtest_feedback_tester_input.size = Vector2(116.0, 24.0)
		_playtest_feedback_tester_input.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_feedback_panel.add_child(_playtest_feedback_tester_input)
	_playtest_feedback_tester_input.placeholder_text = "Tester"

	_playtest_feedback_result_option = _playtest_feedback_panel.get_node_or_null("FeedbackResultOption") as OptionButton
	if _playtest_feedback_result_option == null:
		_playtest_feedback_result_option = OptionButton.new()
		_playtest_feedback_result_option.name = "FeedbackResultOption"
		_playtest_feedback_result_option.position = Vector2(142.0, 28.0)
		_playtest_feedback_result_option.size = Vector2(104.0, 24.0)
		_playtest_feedback_result_option.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_feedback_panel.add_child(_playtest_feedback_result_option)
	_configure_feedback_option_button(_playtest_feedback_result_option, P0_PLAYTEST_FEEDBACK_RESULT_OPTIONS, "completed")

	_playtest_feedback_severity_option = _playtest_feedback_panel.get_node_or_null("FeedbackSeverityOption") as OptionButton
	if _playtest_feedback_severity_option == null:
		_playtest_feedback_severity_option = OptionButton.new()
		_playtest_feedback_severity_option.name = "FeedbackSeverityOption"
		_playtest_feedback_severity_option.position = Vector2(258.0, 28.0)
		_playtest_feedback_severity_option.size = Vector2(108.0, 24.0)
		_playtest_feedback_severity_option.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_feedback_panel.add_child(_playtest_feedback_severity_option)
	_configure_feedback_option_button(_playtest_feedback_severity_option, P0_PLAYTEST_FEEDBACK_SEVERITY_OPTIONS, "low")

	_playtest_feedback_stuck_point_input = _playtest_feedback_panel.get_node_or_null("FeedbackStuckPointInput") as LineEdit
	if _playtest_feedback_stuck_point_input == null:
		_playtest_feedback_stuck_point_input = LineEdit.new()
		_playtest_feedback_stuck_point_input.name = "FeedbackStuckPointInput"
		_playtest_feedback_stuck_point_input.position = Vector2(14.0, 56.0)
		_playtest_feedback_stuck_point_input.size = Vector2(352.0, 24.0)
		_playtest_feedback_stuck_point_input.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_feedback_panel.add_child(_playtest_feedback_stuck_point_input)
	_playtest_feedback_stuck_point_input.placeholder_text = "Stuck point"

	_playtest_feedback_combat_feel_input = _playtest_feedback_panel.get_node_or_null("FeedbackCombatFeelInput") as LineEdit
	if _playtest_feedback_combat_feel_input == null:
		_playtest_feedback_combat_feel_input = LineEdit.new()
		_playtest_feedback_combat_feel_input.name = "FeedbackCombatFeelInput"
		_playtest_feedback_combat_feel_input.position = Vector2(14.0, 84.0)
		_playtest_feedback_combat_feel_input.size = Vector2(170.0, 24.0)
		_playtest_feedback_combat_feel_input.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_feedback_panel.add_child(_playtest_feedback_combat_feel_input)
	_playtest_feedback_combat_feel_input.placeholder_text = "Combat feel"

	_playtest_feedback_bug_steps_input = _playtest_feedback_panel.get_node_or_null("FeedbackBugStepsInput") as LineEdit
	if _playtest_feedback_bug_steps_input == null:
		_playtest_feedback_bug_steps_input = LineEdit.new()
		_playtest_feedback_bug_steps_input.name = "FeedbackBugStepsInput"
		_playtest_feedback_bug_steps_input.position = Vector2(196.0, 84.0)
		_playtest_feedback_bug_steps_input.size = Vector2(170.0, 24.0)
		_playtest_feedback_bug_steps_input.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_feedback_panel.add_child(_playtest_feedback_bug_steps_input)
	_playtest_feedback_bug_steps_input.placeholder_text = "Bug steps"

	_playtest_feedback_save_button = _playtest_feedback_panel.get_node_or_null("FeedbackSaveButton") as Button
	if _playtest_feedback_save_button == null:
		_playtest_feedback_save_button = Button.new()
		_playtest_feedback_save_button.name = "FeedbackSaveButton"
		_playtest_feedback_save_button.position = Vector2(14.0, 116.0)
		_playtest_feedback_save_button.size = Vector2(352.0, 24.0)
		_playtest_feedback_save_button.text = "SAVE FEEDBACK"
		_playtest_feedback_save_button.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_feedback_save_button.pressed.connect(_on_playtest_feedback_save_pressed)
		_playtest_feedback_panel.add_child(_playtest_feedback_save_button)

	_playtest_combat_segment_viewer_panel = _playtest_shell_layer.get_node_or_null("CombatSegmentsPanel") as Panel
	if _playtest_combat_segment_viewer_panel == null:
		_playtest_combat_segment_viewer_panel = Panel.new()
		_playtest_combat_segment_viewer_panel.name = "CombatSegmentsPanel"
		_playtest_combat_segment_viewer_panel.position = Vector2(496.0, 248.0)
		_playtest_combat_segment_viewer_panel.size = Vector2(380.0, 252.0)
		_playtest_combat_segment_viewer_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_shell_layer.add_child(_playtest_combat_segment_viewer_panel)

	_playtest_combat_segment_viewer_summary_label = _playtest_combat_segment_viewer_panel.get_node_or_null("CombatSegmentsSummaryLabel") as Label
	if _playtest_combat_segment_viewer_summary_label == null:
		_playtest_combat_segment_viewer_summary_label = Label.new()
		_playtest_combat_segment_viewer_summary_label.name = "CombatSegmentsSummaryLabel"
		_playtest_combat_segment_viewer_summary_label.position = Vector2(14.0, 10.0)
		_playtest_combat_segment_viewer_summary_label.size = Vector2(352.0, 232.0)
		_playtest_combat_segment_viewer_panel.add_child(_playtest_combat_segment_viewer_summary_label)
	if _playtest_combat_segment_viewer_summary_label != null:
		_playtest_combat_segment_viewer_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_goals_panel = _playtest_shell_layer.get_node_or_null("GoalsPanel") as Panel
	if _playtest_goals_panel == null:
		_playtest_goals_panel = Panel.new()
		_playtest_goals_panel.name = "GoalsPanel"
		_playtest_goals_panel.position = Vector2(24.0, 142.0)
		_playtest_goals_panel.size = Vector2(438.0, 116.0)
		_playtest_shell_layer.add_child(_playtest_goals_panel)

	_playtest_goals_text_label = _playtest_goals_panel.get_node_or_null("GoalsTextLabel") as Label
	if _playtest_goals_text_label == null:
		_playtest_goals_text_label = Label.new()
		_playtest_goals_text_label.name = "GoalsTextLabel"
		_playtest_goals_text_label.position = Vector2(14.0, 10.0)
		_playtest_goals_text_label.size = Vector2(410.0, 94.0)
		_playtest_goals_panel.add_child(_playtest_goals_text_label)
	if _playtest_goals_text_label != null:
		_playtest_goals_text_label.text = _build_playtest_goals_text()
		_playtest_goals_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_guide_panel = _playtest_shell_layer.get_node_or_null("PlaytestGuidePanel") as Panel
	if _playtest_guide_panel == null:
		_playtest_guide_panel = Panel.new()
		_playtest_guide_panel.name = "PlaytestGuidePanel"
		_playtest_guide_panel.position = Vector2(360.0, 146.0)
		_playtest_guide_panel.size = Vector2(560.0, 220.0)
		_playtest_guide_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		_playtest_shell_layer.add_child(_playtest_guide_panel)

	var guide_title_label: Label = _playtest_guide_panel.get_node_or_null("PlaytestGuideTitleLabel") as Label
	if guide_title_label == null:
		guide_title_label = Label.new()
		guide_title_label.name = "PlaytestGuideTitleLabel"
		guide_title_label.position = Vector2(22.0, 18.0)
		guide_title_label.size = Vector2(516.0, 28.0)
		guide_title_label.text = "P0 COMBAT PLAYTEST"
		_playtest_guide_panel.add_child(guide_title_label)

	var guide_body_label: Label = _playtest_guide_panel.get_node_or_null("PlaytestGuideBodyLabel") as Label
	if guide_body_label == null:
		guide_body_label = Label.new()
		guide_body_label.name = "PlaytestGuideBodyLabel"
		guide_body_label.position = Vector2(22.0, 58.0)
		guide_body_label.size = Vector2(516.0, 110.0)
		_playtest_guide_panel.add_child(guide_body_label)
	if guide_body_label != null:
		guide_body_label.text = _build_playtest_guide_body_text()
		guide_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_playtest_start_button = _add_playtest_button(_playtest_guide_panel, "StartButton", "START / CLOSE", Vector2(22.0, 166.0), Vector2(516.0, 32.0), _on_playtest_start_pressed)
	_update_playtest_shell()


func _build_formal_playtest_overlay() -> void:
	_formal_playtest_layer = get_node_or_null("FormalPlaytestLayer") as CanvasLayer
	if _formal_playtest_layer == null:
		_formal_playtest_layer = CanvasLayer.new()
		_formal_playtest_layer.name = "FormalPlaytestLayer"
		_formal_playtest_layer.layer = 108
		_formal_playtest_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_formal_playtest_layer)

	_formal_playtest_panel = _formal_playtest_layer.get_node_or_null("FormalPlaytestPanel") as Panel
	if _formal_playtest_panel == null:
		_formal_playtest_panel = Panel.new()
		_formal_playtest_panel.name = "FormalPlaytestPanel"
		_formal_playtest_panel.position = Vector2(24.0, 18.0)
		_formal_playtest_panel.size = Vector2(360.0, 104.0)
		_formal_playtest_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		_formal_playtest_layer.add_child(_formal_playtest_panel)

	_formal_playtest_status_label = _formal_playtest_panel.get_node_or_null("FormalStatusLabel") as Label
	if _formal_playtest_status_label == null:
		_formal_playtest_status_label = Label.new()
		_formal_playtest_status_label.name = "FormalStatusLabel"
		_formal_playtest_status_label.position = Vector2(14.0, 10.0)
		_formal_playtest_status_label.size = Vector2(332.0, 44.0)
		_formal_playtest_panel.add_child(_formal_playtest_status_label)
	_formal_playtest_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_formal_playtest_restart_button = _add_playtest_button(
		_formal_playtest_panel,
		"FormalRestartButton",
		"RESTART",
		Vector2(14.0, 64.0),
		Vector2(101.0, 28.0),
		_on_formal_playtest_restart_pressed
	)
	_formal_playtest_export_button = _add_playtest_button(
		_formal_playtest_panel,
		"FormalExportButton",
		"EXPORT",
		Vector2(129.0, 64.0),
		Vector2(101.0, 28.0),
		_on_formal_playtest_export_pressed
	)
	_formal_playtest_developer_button = _add_playtest_button(
		_formal_playtest_panel,
		"FormalDeveloperButton",
		"DEV UI",
		Vector2(244.0, 64.0),
		Vector2(101.0, 28.0),
		_on_formal_playtest_developer_pressed
	)
	_update_formal_playtest_overlay()


func _add_playtest_button(parent: Control, button_name: String, label_text: String, position: Vector2, size: Vector2, pressed_handler: Callable) -> Button:
	var button: Button = parent.get_node_or_null(button_name) as Button
	if button == null:
		button = Button.new()
		button.name = button_name
		button.position = position
		button.size = size
		button.text = label_text
		button.process_mode = Node.PROCESS_MODE_ALWAYS
		button.pressed.connect(pressed_handler)
		parent.add_child(button)
	return button


func _configure_feedback_option_button(option_button: OptionButton, options: Array[Dictionary], default_id: String) -> void:
	if option_button == null:
		return
	var previous_id: String = _get_selected_option_metadata(option_button, default_id)
	option_button.clear()
	var selected_index: int = 0
	for option: Dictionary in options:
		var option_id: String = String(option.get("id", ""))
		var label_text: String = String(option.get("label", option_id))
		option_button.add_item(label_text)
		var option_index: int = option_button.item_count - 1
		option_button.set_item_metadata(option_index, option_id)
		if option_id == previous_id:
			selected_index = option_index
	if option_button.item_count > 0:
		option_button.select(selected_index)


func _get_selected_option_metadata(option_button: OptionButton, fallback: String) -> String:
	if option_button == null or option_button.item_count <= 0:
		return fallback
	var selected_index: int = option_button.selected
	if selected_index < 0 or selected_index >= option_button.item_count:
		return fallback
	var metadata: Variant = option_button.get_item_metadata(selected_index)
	var metadata_text: String = String(metadata)
	if metadata_text.is_empty():
		return fallback
	return metadata_text


func _on_playtest_guide_pressed() -> void:
	set_playtest_guide_open(not playtest_guide_open)


func _on_playtest_start_pressed() -> void:
	start_playtest_run()


func _on_playtest_restart_pressed() -> void:
	restart_playtest_run()


func _on_playtest_goals_pressed() -> void:
	toggle_playtest_goals()


func _on_playtest_export_report_pressed() -> void:
	export_playtest_report()


func _on_playtest_acceptance_package_pressed() -> void:
	export_playtest_acceptance_package()


func _on_playtest_run_acceptance_pressed() -> void:
	run_p0_acceptance_autorun()


func _on_playtest_formal_mode_pressed() -> void:
	set_formal_playtest_mode_enabled(true)


func _on_playtest_acceptance_viewer_pressed() -> void:
	set_playtest_acceptance_viewer_open(not playtest_acceptance_viewer_open)


func _on_playtest_acceptance_evidence_check_pressed() -> void:
	run_playtest_acceptance_evidence_check()
	_update_playtest_shell()


func _on_playtest_acceptance_repair_pressed() -> void:
	repair_playtest_acceptance_evidence()


func _on_manual_checklist_checkbox_toggled(button_pressed: bool, item_id: String) -> void:
	if _updating_manual_checklist_ui:
		return
	set_p0_manual_checklist_item_checked(item_id, button_pressed)


func _on_feedback_tuning_action_checkbox_toggled(button_pressed: bool, action_id: String) -> void:
	if _updating_feedback_tuning_actions_ui:
		return
	set_p0_feedback_tuning_action_checked(action_id, button_pressed)


func _on_feedback_tuning_action_apply_pressed(action_id: String) -> void:
	apply_p0_feedback_tuning_action(action_id)


func _on_final_review_sign_pressed() -> void:
	var reviewer_text: String = ""
	if _playtest_final_review_reviewer_input != null:
		reviewer_text = _playtest_final_review_reviewer_input.text
	var notes_text: String = ""
	if _playtest_final_review_notes_input != null:
		notes_text = _playtest_final_review_notes_input.text
	sign_off_p0_final_review(reviewer_text, notes_text)


func _on_final_review_clear_pressed() -> void:
	clear_p0_final_review_signoff()


func _on_playtest_feedback_save_pressed() -> void:
	var feedback_payload: Dictionary = {
		"tester": _playtest_feedback_tester_input.text if _playtest_feedback_tester_input != null else "",
		"completion_result": _get_selected_option_metadata(_playtest_feedback_result_option, "completed"),
		"clear_time_seconds": float(Time.get_ticks_msec()) / 1000.0,
		"hit_count": playtest_player_hit_count,
		"death_count": playtest_player_death_count,
		"stuck_point": _playtest_feedback_stuck_point_input.text if _playtest_feedback_stuck_point_input != null else "",
		"combat_feel": _playtest_feedback_combat_feel_input.text if _playtest_feedback_combat_feel_input != null else "",
		"bug_steps": _playtest_feedback_bug_steps_input.text if _playtest_feedback_bug_steps_input != null else "",
		"severity": _get_selected_option_metadata(_playtest_feedback_severity_option, "low"),
		"notes": "Saved from P0 feedback form",
	}
	var feedback_state: Dictionary = record_p0_playtest_feedback(feedback_payload)
	p0_playtest_feedback_form_status_text = String(feedback_state.get("summary_text", "FEEDBACK RECORDED"))
	_update_playtest_shell()


func _on_playtest_combat_segment_viewer_pressed() -> void:
	set_playtest_combat_segment_viewer_open(not playtest_combat_segment_viewer_open)


func _on_formal_playtest_restart_pressed() -> void:
	restart_formal_playtest_run()


func _on_formal_playtest_export_pressed() -> void:
	if formal_playtest_status_text != "FORMAL COMPLETE":
		formal_playtest_evidence_status_text = "EVIDENCE LOCKED"
		_update_formal_playtest_overlay()
		return
	formal_playtest_evidence_status_text = "EVIDENCE EXPORTED"
	var exported: bool = export_playtest_acceptance_package()
	if not exported:
		formal_playtest_evidence_status_text = "EVIDENCE FAILED"
	_update_formal_playtest_overlay()


func _on_formal_playtest_developer_pressed() -> void:
	set_formal_playtest_mode_enabled(false)


func _update_formal_playtest_overlay() -> void:
	if _formal_playtest_panel != null:
		_formal_playtest_panel.visible = formal_playtest_mode_enabled
	if _formal_playtest_status_label != null:
		_formal_playtest_status_label.text = "%s | %s | R%d | %s" % [
			formal_playtest_status_text,
			current_room_id,
			formal_playtest_restart_count,
			formal_playtest_evidence_status_text,
		]
	if _formal_playtest_restart_button != null:
		_formal_playtest_restart_button.visible = formal_playtest_mode_enabled
		_formal_playtest_restart_button.disabled = not formal_playtest_mode_enabled
	if _formal_playtest_export_button != null:
		_formal_playtest_export_button.visible = formal_playtest_mode_enabled
		_formal_playtest_export_button.disabled = not formal_playtest_mode_enabled or formal_playtest_status_text != "FORMAL COMPLETE"
	if _formal_playtest_developer_button != null:
		_formal_playtest_developer_button.visible = formal_playtest_mode_enabled
		_formal_playtest_developer_button.disabled = not formal_playtest_mode_enabled


func _update_playtest_shell() -> void:
	if _playtest_toolbar != null:
		_playtest_toolbar.visible = not formal_playtest_mode_enabled
	if _playtest_guide_panel != null:
		_playtest_guide_panel.visible = not formal_playtest_mode_enabled and playtest_guide_open and not playtest_acceptance_viewer_open and not playtest_combat_segment_viewer_open
	if _playtest_goals_panel != null:
		_playtest_goals_panel.visible = not formal_playtest_mode_enabled and playtest_goals_visible and not playtest_acceptance_viewer_open
	if _playtest_acceptance_viewer_panel != null:
		_playtest_acceptance_viewer_panel.visible = not formal_playtest_mode_enabled and playtest_acceptance_viewer_open
	if _playtest_manual_checklist_panel != null:
		_playtest_manual_checklist_panel.visible = not formal_playtest_mode_enabled and playtest_acceptance_viewer_open and not playtest_combat_segment_viewer_open
	if _playtest_feedback_tuning_actions_panel != null:
		_playtest_feedback_tuning_actions_panel.visible = not formal_playtest_mode_enabled and playtest_acceptance_viewer_open and not playtest_combat_segment_viewer_open
	if _playtest_feedback_panel != null:
		_playtest_feedback_panel.visible = not formal_playtest_mode_enabled and playtest_acceptance_viewer_open and not playtest_combat_segment_viewer_open
	if _playtest_combat_segment_viewer_panel != null:
		_playtest_combat_segment_viewer_panel.visible = not formal_playtest_mode_enabled and playtest_combat_segment_viewer_open
	if _playtest_guide_button != null:
		_playtest_guide_button.text = "HIDE GUIDE" if playtest_guide_open else "GUIDE"
	if _playtest_goals_button != null:
		_playtest_goals_button.text = "GOALS ON" if playtest_goals_visible else "GOALS OFF"
	if _playtest_acceptance_viewer_button != null:
		_playtest_acceptance_viewer_button.text = "HIDE" if playtest_acceptance_viewer_open else "VIEWER"
	if _playtest_run_acceptance_button != null:
		var autorun_state: Dictionary = get_p0_acceptance_autorun_state()
		var autorun_status: String = String(autorun_state.get("status_text", "AUTORUN READY"))
		if bool(autorun_state.get("running", false)):
			_playtest_run_acceptance_button.text = "RUNNING"
		elif autorun_status == "AUTORUN PASS":
			_playtest_run_acceptance_button.text = "RUN: PASS"
		elif autorun_status == "AUTORUN FAIL":
			_playtest_run_acceptance_button.text = "RUN: FAIL"
		else:
			_playtest_run_acceptance_button.text = "RUN ACCEPTANCE"
	if _playtest_acceptance_evidence_check_button != null:
		_playtest_acceptance_evidence_check_button.visible = playtest_acceptance_viewer_open
		var evidence_state: Dictionary = get_playtest_acceptance_evidence_check_state()
		_playtest_acceptance_evidence_check_button.text = "CHECK: PASS" if bool(evidence_state.get("is_valid", false)) else "CHECK EVIDENCE"
	if _playtest_acceptance_repair_button != null:
		_playtest_acceptance_repair_button.visible = playtest_acceptance_viewer_open
		var repair_diagnosis: Dictionary = get_playtest_acceptance_failure_diagnosis_state()
		var repair_state: Dictionary = get_playtest_acceptance_repair_state()
		var repair_status: String = String(repair_state.get("status_text", "REPAIR READY"))
		_playtest_acceptance_repair_button.disabled = not bool(repair_diagnosis.get("has_failures", false))
		if bool(repair_state.get("running", false)):
			_playtest_acceptance_repair_button.text = "REPAIRING"
		elif repair_status == "REPAIR PASS":
			_playtest_acceptance_repair_button.text = "REPAIR: PASS"
		elif repair_status == "REPAIR FAIL":
			_playtest_acceptance_repair_button.text = "REPAIR: FAIL"
		else:
			_playtest_acceptance_repair_button.text = "REPAIR"
	if _playtest_combat_segment_viewer_button != null:
		_playtest_combat_segment_viewer_button.text = "HIDE" if playtest_combat_segment_viewer_open else "SEGMENTS"
	if _playtest_formal_mode_button != null:
		_playtest_formal_mode_button.text = "FORMAL"
	if _playtest_status_label != null:
		_playtest_status_label.text = "%s | %s | RESTARTS %d" % [
			playtest_shell_status,
			current_room_id,
			playtest_restart_count,
		]
	if _playtest_acceptance_viewer_summary_label != null and playtest_acceptance_viewer_open:
		_playtest_acceptance_viewer_summary_label.text = _build_acceptance_viewer_summary_text()
	if _playtest_acceptance_artifacts_label != null and playtest_acceptance_viewer_open:
		_playtest_acceptance_artifacts_label.text = _build_acceptance_artifacts_label_text()
	_update_manual_checklist_panel()
	_update_feedback_tuning_actions_panel()
	_update_playtest_feedback_panel()
	if _playtest_combat_segment_viewer_summary_label != null:
		_playtest_combat_segment_viewer_summary_label.text = _build_combat_segment_viewer_summary_text()
	_update_formal_playtest_overlay()


func _update_manual_checklist_panel() -> void:
	if _playtest_manual_checklist_panel == null:
		return
	var checklist_state: Dictionary = get_p0_manual_checklist_state()
	if _playtest_manual_checklist_summary_label != null:
		_playtest_manual_checklist_summary_label.text = "MANUAL CHECKLIST | %s | %d/%d" % [
			String(checklist_state.get("status_text", "MANUAL CHECKLIST PENDING")),
			int(checklist_state.get("passed_count", 0)),
			int(checklist_state.get("total_count", P0_MANUAL_CHECKLIST_ITEMS.size())),
		]
	_updating_manual_checklist_ui = true
	var items: Array = checklist_state.get("items", []) as Array
	for item_value: Variant in items:
		if not item_value is Dictionary:
			continue
		var item: Dictionary = item_value as Dictionary
		var item_id: String = String(item.get("id", ""))
		var checkbox: CheckBox = _playtest_manual_checklist_checkboxes.get(item_id) as CheckBox
		if checkbox == null:
			continue
		checkbox.button_pressed = bool(item.get("checked", false))
		checkbox.text = String(item.get("label", item_id))
	_updating_manual_checklist_ui = false
	var final_review: Dictionary = get_p0_final_review_state()
	var final_status: String = String(final_review.get("status_text", "P0 FINAL REVIEW BLOCKED"))
	var reviewer: String = String(final_review.get("reviewer", ""))
	if _playtest_final_review_status_label != null:
		_playtest_final_review_status_label.text = "FINAL REVIEW | %s | %d/%d | %s" % [
			final_status,
			int(final_review.get("complete_criteria_count", 0)),
			int(final_review.get("total_criteria_count", 0)),
			reviewer if bool(final_review.get("signed_off", false)) else "unsigned",
		]
	if bool(final_review.get("signed_off", false)):
		if _playtest_final_review_reviewer_input != null:
			_playtest_final_review_reviewer_input.text = reviewer
		if _playtest_final_review_notes_input != null:
			_playtest_final_review_notes_input.text = String(final_review.get("notes", ""))
	if _playtest_final_review_sign_button != null:
		_playtest_final_review_sign_button.disabled = not bool(final_review.get("ready_to_sign_off", false)) or bool(final_review.get("signed_off", false))
		_playtest_final_review_sign_button.text = "SIGNED" if bool(final_review.get("signed_off", false)) else "SIGN OFF"
	if _playtest_final_review_clear_button != null:
		_playtest_final_review_clear_button.disabled = not bool(final_review.get("signed_off", false))
		_playtest_final_review_clear_button.text = "CLEAR SIGN"


func _update_playtest_feedback_panel() -> void:
	if _playtest_feedback_panel == null:
		return
	var feedback_state: Dictionary = get_p0_playtest_feedback_state()
	var summary_text: String = String(feedback_state.get("summary_text", "FEEDBACK EMPTY | records 0"))
	p0_playtest_feedback_form_status_text = summary_text
	if _playtest_feedback_status_label != null:
		_playtest_feedback_status_label.text = "FEEDBACK FORM | %s" % summary_text
	if _playtest_feedback_save_button != null:
		_playtest_feedback_save_button.text = "SAVE FEEDBACK"
		_playtest_feedback_save_button.disabled = false


func _update_feedback_tuning_actions_panel() -> void:
	if _playtest_feedback_tuning_actions_panel == null:
		return
	var action_state: Dictionary = get_p0_feedback_tuning_actions_state()
	var actions: Array = action_state.get("actions", []) as Array
	if _playtest_feedback_tuning_actions_summary_label != null:
		_playtest_feedback_tuning_actions_summary_label.text = "FEEDBACK ACTIONS | %s" % String(action_state.get("summary_text", "FEEDBACK ACTIONS EMPTY | 0/0 | P0 0"))

	var active_action_ids: Array[String] = []
	var active_button_ids: Array[String] = []
	_updating_feedback_tuning_actions_ui = true
	var row_y: float = 28.0
	for action_value: Variant in actions:
		if not action_value is Dictionary:
			continue
		var action: Dictionary = action_value as Dictionary
		var action_id: String = String(action.get("id", ""))
		if action_id.is_empty():
			continue
		active_action_ids.append(action_id)
		var checkbox: CheckBox = _playtest_feedback_tuning_action_checkboxes.get(action_id) as CheckBox
		if checkbox == null:
			checkbox = CheckBox.new()
			checkbox.name = "FeedbackAction_%s" % action_id
			checkbox.position = Vector2(14.0, row_y)
			checkbox.size = Vector2(310.0, 20.0)
			checkbox.process_mode = Node.PROCESS_MODE_ALWAYS
			var toggled_handler: Callable = _on_feedback_tuning_action_checkbox_toggled.bind(action_id)
			checkbox.toggled.connect(toggled_handler)
			_playtest_feedback_tuning_actions_panel.add_child(checkbox)
			_playtest_feedback_tuning_action_checkboxes[action_id] = checkbox
		checkbox.visible = true
		checkbox.button_pressed = bool(action.get("checked", false))
		checkbox.text = "%s | %s" % [
			String(action.get("label", action_id)),
			String(action.get("target_text", "")),
		]
		if bool(action.get("quick_action_enabled", false)):
			active_button_ids.append(action_id)
			var button: Button = _playtest_feedback_tuning_action_buttons.get(action_id) as Button
			if button == null:
				button = Button.new()
				button.name = "FeedbackActionApply_%s" % action_id
				button.position = Vector2(340.0, row_y + 1.0)
				button.size = Vector2(84.0, 18.0)
				button.process_mode = Node.PROCESS_MODE_ALWAYS
				var pressed_handler: Callable = _on_feedback_tuning_action_apply_pressed.bind(action_id)
				button.pressed.connect(pressed_handler)
				_playtest_feedback_tuning_actions_panel.add_child(button)
				_playtest_feedback_tuning_action_buttons[action_id] = button
			button.visible = true
			button.text = String(action.get("quick_action_label", "APPLY"))
			button.disabled = bool(action.get("checked", false))
		row_y += 21.0

	for key_value: Variant in _playtest_feedback_tuning_action_checkboxes.keys():
		var key: String = String(key_value)
		if active_action_ids.has(key):
			continue
		var stale_checkbox: CheckBox = _playtest_feedback_tuning_action_checkboxes.get(key) as CheckBox
		if stale_checkbox != null:
			stale_checkbox.visible = false
	for key_value: Variant in _playtest_feedback_tuning_action_buttons.keys():
		var key: String = String(key_value)
		if active_button_ids.has(key):
			continue
		var stale_button: Button = _playtest_feedback_tuning_action_buttons.get(key) as Button
		if stale_button != null:
			stale_button.visible = false
	_updating_feedback_tuning_actions_ui = false


func _build_pause_menu() -> void:
	_pause_layer = get_node_or_null("PauseLayer") as CanvasLayer
	if _pause_layer == null:
		_pause_layer = CanvasLayer.new()
		_pause_layer.name = "PauseLayer"
		_pause_layer.layer = 110
		_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_pause_layer)

	_pause_panel = _pause_layer.get_node_or_null("PausePanel") as Panel
	if _pause_panel == null:
		_pause_panel = Panel.new()
		_pause_panel.name = "PausePanel"
		_pause_panel.position = Vector2(466.0, 184.0)
		_pause_panel.size = Vector2(348.0, 252.0)
		_pause_panel.process_mode = Node.PROCESS_MODE_ALWAYS
		_pause_layer.add_child(_pause_panel)

	var title_label: Label = _pause_panel.get_node_or_null("PauseTitleLabel") as Label
	if title_label == null:
		title_label = Label.new()
		title_label.name = "PauseTitleLabel"
		title_label.position = Vector2(20.0, 16.0)
		title_label.size = Vector2(300.0, 24.0)
		title_label.text = "P0 PAUSED"
		_pause_panel.add_child(title_label)

	_pause_status_label = _pause_panel.get_node_or_null("PauseStatusLabel") as Label
	if _pause_status_label == null:
		_pause_status_label = Label.new()
		_pause_status_label.name = "PauseStatusLabel"
		_pause_status_label.position = Vector2(20.0, 48.0)
		_pause_status_label.size = Vector2(308.0, 20.0)
		_pause_status_label.text = runtime_shell_status
		_pause_panel.add_child(_pause_status_label)

	_pause_resume_button = _add_pause_button("PauseResumeButton", "RESUME", 80.0, _on_pause_resume_pressed)
	_pause_save_button = _add_pause_button("PauseSaveButton", "SAVE PROGRESS", 116.0, _on_pause_save_pressed)
	_pause_load_button = _add_pause_button("PauseLoadButton", "LOAD PROGRESS", 152.0, _on_pause_load_pressed)
	_pause_restart_room_button = _add_pause_button("PauseRestartRoomButton", "RESET ROOM", 188.0, _on_pause_restart_room_pressed)
	_update_pause_menu()


func _add_pause_button(button_name: String, label_text: String, y_position: float, pressed_handler: Callable) -> Button:
	var button: Button = _pause_panel.get_node_or_null(button_name) as Button
	if button == null:
		button = Button.new()
		button.name = button_name
		button.position = Vector2(20.0, y_position)
		button.size = Vector2(308.0, 28.0)
		button.text = label_text
		button.process_mode = Node.PROCESS_MODE_ALWAYS
		button.pressed.connect(pressed_handler)
		_pause_panel.add_child(button)
	return button


func _on_pause_resume_pressed() -> void:
	set_pause_menu_open(false)


func _on_pause_save_pressed() -> void:
	if manual_save_room_progress():
		runtime_shell_status = "SAVED FROM PAUSE"
	else:
		runtime_shell_status = "SAVE FAILED"
	_update_pause_menu()


func _on_pause_load_pressed() -> void:
	if manual_load_room_progress():
		runtime_shell_status = "LOADED FROM PAUSE"
	else:
		runtime_shell_status = "LOAD FAILED"
	_update_pause_menu()


func _on_pause_restart_room_pressed() -> void:
	var reset_ok: bool = reset_room_progress(current_room_id)
	if reset_ok:
		runtime_shell_status = "ROOM RESET"
	else:
		runtime_shell_status = "ROOM RESET FAILED"
	_update_pause_menu()


func _update_pause_menu() -> void:
	if _pause_panel != null:
		_pause_panel.visible = pause_menu_open
	if _pause_status_label != null:
		_pause_status_label.text = "%s | %s" % [runtime_shell_status, current_room_id]


func _build_save_debug_hud() -> void:
	_save_debug_layer = get_node_or_null("DebugSaveLayer") as CanvasLayer
	if _save_debug_layer == null:
		_save_debug_layer = CanvasLayer.new()
		_save_debug_layer.name = "DebugSaveLayer"
		_save_debug_layer.layer = 95
		add_child(_save_debug_layer)

	_save_debug_panel = _save_debug_layer.get_node_or_null("DebugSavePanel") as Panel
	if _save_debug_panel == null:
		_save_debug_panel = Panel.new()
		_save_debug_panel.name = "DebugSavePanel"
		_save_debug_panel.position = Vector2(890.0, 576.0)
		_save_debug_panel.size = Vector2(366.0, 116.0)
		_save_debug_layer.add_child(_save_debug_panel)

	var title_label: Label = _save_debug_panel.get_node_or_null("SaveDebugTitleLabel") as Label
	if title_label == null:
		title_label = Label.new()
		title_label.name = "SaveDebugTitleLabel"
		title_label.position = Vector2(14.0, 8.0)
		title_label.size = Vector2(330.0, 18.0)
		title_label.text = "P0 ROOM SAVE"
		_save_debug_panel.add_child(title_label)

	_autosave_status_label = _save_debug_panel.get_node_or_null("AutosaveStatusLabel") as Label
	if _autosave_status_label == null:
		_autosave_status_label = Label.new()
		_autosave_status_label.name = "AutosaveStatusLabel"
		_autosave_status_label.position = Vector2(14.0, 30.0)
		_autosave_status_label.size = Vector2(338.0, 18.0)
		_save_debug_panel.add_child(_autosave_status_label)

	_save_status_label = _save_debug_panel.get_node_or_null("SaveStatusLabel") as Label
	if _save_status_label == null:
		_save_status_label = Label.new()
		_save_status_label.name = "SaveStatusLabel"
		_save_status_label.position = Vector2(14.0, 52.0)
		_save_status_label.size = Vector2(338.0, 18.0)
		_save_debug_panel.add_child(_save_status_label)

	_save_progress_button = _save_debug_panel.get_node_or_null("SaveProgressButton") as Button
	if _save_progress_button == null:
		_save_progress_button = Button.new()
		_save_progress_button.name = "SaveProgressButton"
		_save_progress_button.position = Vector2(14.0, 78.0)
		_save_progress_button.size = Vector2(164.0, 26.0)
		_save_progress_button.text = "SAVE PROGRESS"
		_save_progress_button.pressed.connect(manual_save_room_progress)
		_save_debug_panel.add_child(_save_progress_button)

	_load_progress_button = _save_debug_panel.get_node_or_null("LoadProgressButton") as Button
	if _load_progress_button == null:
		_load_progress_button = Button.new()
		_load_progress_button.name = "LoadProgressButton"
		_load_progress_button.position = Vector2(188.0, 78.0)
		_load_progress_button.size = Vector2(164.0, 26.0)
		_load_progress_button.text = "LOAD PROGRESS"
		_load_progress_button.pressed.connect(manual_load_room_progress)
		_save_debug_panel.add_child(_load_progress_button)

	_update_save_debug_hud()


func _set_save_status(status_text: String, reason: String) -> void:
	last_save_status = status_text
	last_save_reason = reason
	_update_save_debug_hud()


func _update_save_debug_hud() -> void:
	if _autosave_status_label != null:
		var autosave_mode: String = "ON" if autosave_room_progress else "OFF"
		_autosave_status_label.text = "AUTOSAVE %s | A:%d M:%d L:%d" % [
			autosave_mode,
			auto_save_count,
			manual_save_count,
			manual_load_count,
		]
	if _save_status_label != null:
		var file_state: String = "FILE YES" if FileAccess.file_exists(room_progress_save_path) else "FILE NO"
		_save_status_label.text = "%s | %s | %s" % [last_save_status, last_save_reason, file_state]


func _capture_player_state_from_room(room: Node) -> Dictionary:
	if room == null or not is_instance_valid(room):
		return {}

	var player_node: Node = room.get_node_or_null("Player")
	if player_node == null:
		return {}

	var stats: Resource = player_node.get("stats") as Resource
	if stats == null:
		return {}

	return {
		"max_hp": int(stats.get("max_hp")),
		"current_hp": int(stats.get("current_hp")),
		"attack_power": int(stats.get("attack_power")),
		"soul": int(stats.get("soul")),
	}


func _apply_player_state_to_room(room: Node, player_state: Dictionary) -> void:
	if room == null or not is_instance_valid(room):
		return

	var player_node: Node = room.get_node_or_null("Player")
	if player_node == null:
		return

	var stats: Resource = player_node.get("stats") as Resource
	if stats != null:
		if player_state.has("max_hp"):
			stats.set("max_hp", max(int(player_state.get("max_hp", 1)), 1))
		if player_state.has("current_hp"):
			stats.set("current_hp", clampi(int(player_state.get("current_hp", 1)), 0, int(stats.get("max_hp"))))
		if player_state.has("attack_power"):
			stats.set("attack_power", max(int(player_state.get("attack_power", 1)), 1))
		if player_state.has("soul"):
			stats.set("soul", max(int(player_state.get("soul", 0)), 0))

	var hitbox_manager: Node = player_node.get_node_or_null("HitboxManager")
	if hitbox_manager != null and player_state.has("attack_power"):
		hitbox_manager.set("default_damage", max(int(player_state.get("attack_power", 1)), 1))
