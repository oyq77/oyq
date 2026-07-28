extends Node2D
class_name P0NextRoomStub

signal exit_gate_activated(target_room_id: String)

const PLAYER_SCENE: PackedScene = preload("res://Scenes/Player.tscn")
const ENTRY_SPAWN_POINTS: Dictionary = {
	"default": Vector2(126.0, 396.0),
	"from_p0_enemy_spawn_test": Vector2(126.0, 396.0),
}

@export var room_id: String = "p0_next_room_stub"
@export var player_spawn_position: Vector2 = Vector2(126.0, 396.0)
@export var return_target_room_id: String = "p0_enemy_spawn_test"
@export var return_gate_interaction_radius: float = 96.0

var previous_room_id: String = ""
var entry_reason: String = "p0_exit_gate"
var entry_spawn_id: String = "default"

var title_label: Label
var detail_label: Label
var return_gate_label: Label
var return_gate: Area2D
var return_gate_body: Polygon2D

var _return_gate_activated: bool = false


func _ready() -> void:
	add_to_group("p0_next_room_stub")
	_build_stub_visuals()
	_build_return_gate()
	_spawn_player()
	_update_stub_labels()
	_update_return_gate_visuals()


func _process(_delta: float) -> void:
	_process_return_gate_input()
	_update_return_gate_visuals()


func set_entry_context(previous_id: String, reason: String, spawn_id: String = "default") -> void:
	previous_room_id = previous_id
	entry_reason = reason
	entry_spawn_id = _normalize_entry_spawn_id(spawn_id)
	player_spawn_position = _get_entry_spawn_position(entry_spawn_id)
	var player: Node = get_node_or_null("Player")
	if player is Node2D:
		(player as Node2D).global_position = player_spawn_position
	_update_stub_labels()


func get_room_stub_state() -> Dictionary:
	return {
		"room_id": room_id,
		"previous_room_id": previous_room_id,
		"entry_reason": entry_reason,
		"entry_spawn_id": entry_spawn_id,
		"spawn_position": player_spawn_position,
	}


func get_entry_spawn_state() -> Dictionary:
	return {
		"previous_room_id": previous_room_id,
		"entry_reason": entry_reason,
		"entry_spawn_id": entry_spawn_id,
		"spawn_position": player_spawn_position,
		"available_spawn_ids": _get_entry_spawn_ids(),
	}


func _get_entry_spawn_ids() -> Array[String]:
	var spawn_ids: Array[String] = []
	for spawn_key: Variant in ENTRY_SPAWN_POINTS.keys():
		spawn_ids.append(String(spawn_key))
	spawn_ids.sort()
	return spawn_ids


func _normalize_entry_spawn_id(spawn_id: String) -> String:
	if ENTRY_SPAWN_POINTS.has(spawn_id):
		return spawn_id
	return "default"


func _get_entry_spawn_position(spawn_id: String) -> Vector2:
	var spawn_value: Variant = ENTRY_SPAWN_POINTS.get(spawn_id, ENTRY_SPAWN_POINTS.get("default", Vector2(126.0, 396.0)))
	if spawn_value is Vector2:
		return spawn_value as Vector2
	return Vector2(126.0, 396.0)


func get_return_gate_state() -> Dictionary:
	var gate_position: Vector2 = Vector2.ZERO
	if return_gate != null:
		gate_position = return_gate.global_position

	return {
		"unlocked": true,
		"activated": _return_gate_activated,
		"target_room_id": return_target_room_id,
		"interaction_radius": return_gate_interaction_radius,
		"player_in_range": _is_player_inside_return_gate_range(),
		"position": gate_position,
	}


func attempt_exit_gate() -> bool:
	if _return_gate_activated:
		_update_return_gate_visuals()
		return false
	if not _is_player_inside_return_gate_range():
		_update_return_gate_visuals()
		return false

	_return_gate_activated = true
	_update_return_gate_visuals()
	exit_gate_activated.emit(return_target_room_id)
	return true


func handle_exit_gate_interact() -> bool:
	return attempt_exit_gate()


func _build_stub_visuals() -> void:
	if get_node_or_null("Backdrop") == null:
		var backdrop: ColorRect = ColorRect.new()
		backdrop.name = "Backdrop"
		backdrop.color = Color(0.025, 0.032, 0.04, 1.0)
		backdrop.position = Vector2.ZERO
		backdrop.size = Vector2(1280.0, 720.0)
		backdrop.z_index = -100
		add_child(backdrop)

	if get_node_or_null("GroundBand") == null:
		var ground_band: ColorRect = ColorRect.new()
		ground_band.name = "GroundBand"
		ground_band.color = Color(0.12, 0.11, 0.1, 1.0)
		ground_band.position = Vector2(0.0, 438.0)
		ground_band.size = Vector2(1280.0, 110.0)
		ground_band.z_index = -80
		add_child(ground_band)

	title_label = get_node_or_null("TitleLabel") as Label
	if title_label == null:
		title_label = Label.new()
		title_label.name = "TitleLabel"
		title_label.position = Vector2(460.0, 260.0)
		title_label.size = Vector2(420.0, 36.0)
		add_child(title_label)

	detail_label = get_node_or_null("DetailLabel") as Label
	if detail_label == null:
		detail_label = Label.new()
		detail_label.name = "DetailLabel"
		detail_label.position = Vector2(460.0, 304.0)
		detail_label.size = Vector2(460.0, 52.0)
		add_child(detail_label)

	return_gate_label = get_node_or_null("ReturnGateLabel") as Label
	if return_gate_label == null:
		return_gate_label = Label.new()
		return_gate_label.name = "ReturnGateLabel"
		return_gate_label.position = Vector2(56.0, 342.0)
		return_gate_label.size = Vector2(280.0, 28.0)
		add_child(return_gate_label)


func _build_return_gate() -> void:
	return_gate = get_node_or_null("ReturnGate") as Area2D
	if return_gate == null:
		return_gate = Area2D.new()
		return_gate.name = "ReturnGate"
		return_gate.global_position = Vector2(92.0, 360.0)
		add_child(return_gate)

	if return_gate.get_node_or_null("ReturnGateCollision") == null:
		var collision: CollisionShape2D = CollisionShape2D.new()
		collision.name = "ReturnGateCollision"
		var shape: RectangleShape2D = RectangleShape2D.new()
		shape.size = Vector2(58.0, 116.0)
		collision.shape = shape
		return_gate.add_child(collision)

	return_gate_body = return_gate.get_node_or_null("ReturnGateBody") as Polygon2D
	if return_gate_body == null:
		return_gate_body = Polygon2D.new()
		return_gate_body.name = "ReturnGateBody"
		return_gate_body.polygon = PackedVector2Array([
			Vector2(-29.0, 58.0),
			Vector2(-29.0, -16.0),
			Vector2(-18.0, -44.0),
			Vector2(0.0, -58.0),
			Vector2(18.0, -44.0),
			Vector2(29.0, -16.0),
			Vector2(29.0, 58.0),
		])
		return_gate_body.z_index = -40
		return_gate.add_child(return_gate_body)


func _spawn_player() -> void:
	if get_node_or_null("Player") != null:
		return

	var player: Node = PLAYER_SCENE.instantiate()
	player.name = "Player"
	(player as Node2D).global_position = player_spawn_position
	add_child(player)


func _update_stub_labels() -> void:
	if title_label != null:
		title_label.text = "P0 NEXT ROOM STUB"
	if detail_label != null:
		detail_label.text = "FROM %s | REASON %s" % [previous_room_id, entry_reason]


func _process_return_gate_input() -> void:
	if _return_gate_activated:
		return
	if Input.is_action_just_pressed("ui_accept"):
		handle_exit_gate_interact()


func _update_return_gate_visuals() -> void:
	if return_gate_body != null:
		if _return_gate_activated:
			return_gate_body.color = Color(0.22, 0.38, 0.62, 0.94)
		elif _is_player_inside_return_gate_range():
			return_gate_body.color = Color(0.24, 0.55, 0.42, 0.92)
		else:
			return_gate_body.color = Color(0.18, 0.16, 0.14, 0.9)

	if return_gate_label != null:
		if _return_gate_activated:
			return_gate_label.text = "RETURN USED -> %s" % return_target_room_id
		elif _is_player_inside_return_gate_range():
			return_gate_label.text = "RETURN | PRESS ENTER"
		else:
			return_gate_label.text = "RETURN GATE"


func _is_player_inside_return_gate_range() -> bool:
	var player: Node = get_node_or_null("Player")
	if player == null or return_gate == null:
		return false
	if not player is Node2D:
		return false

	var player_position: Vector2 = (player as Node2D).global_position
	return player_position.distance_to(return_gate.global_position) <= return_gate_interaction_radius
