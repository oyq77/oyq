extends SceneTree

const MANAGER_SCENE: String = "res://Scenes/Managers/RoomTransitionManager.tscn"
const EXPECTED_PLAYER_ACTIONS: Array[String] = ["move_left", "move_right", "attack"]
const EXPECTED_SHELL_ACTIONS: Array[String] = ["move_left", "move_right", "attack", "pause"]
const EXPECTED_HINT_TEXT: Dictionary = {
	"move_left": "A / Left",
	"move_right": "D / Right",
	"attack": "J / Mouse Left",
	"pause": "Esc / P",
}

var _failures: Array[String] = []
var _manager: Node


func _initialize() -> void:
	print("[P0InputHintSmoke] start")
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

	_assert(manager.has_method("get_playtest_input_hint_state"), "manager should expose playtest input hint state")
	if not manager.has_method("get_playtest_input_hint_state"):
		_finish()
		return

	_verify_project_input_map()
	_verify_player_action_contract(manager)
	_verify_shell_input_hints(manager)
	_finish()


func _verify_project_input_map() -> void:
	for action_name: String in EXPECTED_SHELL_ACTIONS:
		_assert(InputMap.has_action(action_name), "InputMap should include action: %s" % action_name)


func _verify_player_action_contract(manager: Node) -> void:
	var room: Node = manager.call("get_current_room") as Node
	_assert(room != null, "manager should load current room before input hint check")
	if room == null:
		return
	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "current room should contain player before input hint check")
	if player == null:
		return
	_assert(player.has_method("get_input_action_names"), "player should expose real input action names")
	if not player.has_method("get_input_action_names"):
		return
	var player_actions: Array = player.call("get_input_action_names") as Array
	for action_name: String in EXPECTED_PLAYER_ACTIONS:
		_assert(player_actions.has(action_name), "player input contract should include %s" % action_name)


func _verify_shell_input_hints(manager: Node) -> void:
	var state: Dictionary = manager.call("get_playtest_input_hint_state") as Dictionary
	_assert(bool(state.get("all_actions_available", false)), "input hint state should confirm all hinted actions exist")
	_assert((state.get("missing_actions", []) as Array).is_empty(), "input hint state should not report missing actions")
	var actions: Dictionary = state.get("actions", {}) as Dictionary
	for action_name: String in EXPECTED_SHELL_ACTIONS:
		_assert(actions.has(action_name), "input hint state should include action: %s" % action_name)
		var action_state: Dictionary = actions.get(action_name, {}) as Dictionary
		_assert(bool(action_state.get("available", false)), "input hint action should be available: %s" % action_name)
		_assert(String(action_state.get("binding_text", "")) == String(EXPECTED_HINT_TEXT[action_name]), "input hint should show expected binding for %s" % action_name)

	var hint_text: String = String(state.get("hint_text", ""))
	for action_name: String in EXPECTED_SHELL_ACTIONS:
		_assert(hint_text.contains(String(EXPECTED_HINT_TEXT[action_name])), "combined input hint text should include %s" % EXPECTED_HINT_TEXT[action_name])

	var goals_label: Label = manager.get_node_or_null("PlaytestShellLayer/GoalsPanel/GoalsTextLabel") as Label
	var guide_label: Label = manager.get_node_or_null("PlaytestShellLayer/PlaytestGuidePanel/PlaytestGuideBodyLabel") as Label
	_assert(goals_label != null, "goals panel should expose goals text label")
	_assert(guide_label != null, "guide panel should expose guide body label")
	if goals_label != null and guide_label != null:
		for action_name: String in EXPECTED_SHELL_ACTIONS:
			var binding_text: String = String(EXPECTED_HINT_TEXT[action_name])
			_assert(goals_label.text.contains(binding_text), "goals panel should include binding: %s" % binding_text)
			_assert(guide_label.text.contains(binding_text), "guide panel should include binding: %s" % binding_text)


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
		print("[P0InputHintSmoke] PASS")
		quit(0)
	else:
		print("[P0InputHintSmoke] FAILURES: %s" % str(_failures))
		quit(1)
