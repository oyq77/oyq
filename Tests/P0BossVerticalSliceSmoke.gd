extends SceneTree

const ROOM_SCENE := "res://Scenes/Debug/P0Boss001TestRoom.tscn"
const CATALOG_SCRIPT := "res://Scripts/Enemies/EnemyCatalog.gd"
const BOSS_SOURCE := "res://prd/character_handdrawn_crops/model_only/041_BOSS_001_model.png"
const BOSS_ACTION_PREFIX := "res://Assets/Characters/P0/ActionSheets/BOSS_001_crystal_guardian"
const BOSS_IDLE_SHEET := "res://Assets/Characters/P0/SpritesheetsRefined/BOSS_001_crystal_guardian_idle_refined_8f.png"

var _failures: Array[String] = []


func _initialize() -> void:
	print("[P0BossVerticalSliceSmoke] start")
	_assert(FileAccess.file_exists(BOSS_SOURCE), "Boss_001 handdrawn source crop should exist")
	_assert(FileAccess.file_exists(BOSS_IDLE_SHEET), "Boss_001 generated idle spritesheet should exist")
	for action_name: String in ["idle", "move", "attack", "hurt", "death"]:
		var frame_count: int = 8
		if action_name == "attack" or action_name == "death":
			frame_count = 6
		elif action_name == "hurt":
			frame_count = 4
		_assert(
			FileAccess.file_exists("%s_%s_refined_%sf.png" % [BOSS_ACTION_PREFIX, action_name, frame_count]),
			"Boss_001 generated %s action sheet should exist" % action_name
		)

	var catalog: GDScript = load(CATALOG_SCRIPT) as GDScript
	_assert(catalog != null, "enemy catalog should load")
	_assert(catalog != null and catalog.has_method("get_p0_boss_definitions"), "enemy catalog should expose P0 boss definitions")
	if catalog != null and catalog.has_method("get_p0_boss_definitions"):
		var boss_definitions: Array[Dictionary] = catalog.call("get_p0_boss_definitions") as Array[Dictionary]
		_assert(boss_definitions.size() >= 1, "P0 boss catalog should contain at least one boss")
		if not boss_definitions.is_empty():
			var boss_definition: Dictionary = boss_definitions[0]
			_assert(String(boss_definition.get("id", "")) == "boss_001", "first P0 boss should be Boss_001")
			_assert(String(boss_definition.get("display_name", "")).contains("Crystal"), "Boss_001 display name should identify the crystal guardian")
			_assert(int(boss_definition.get("max_hp", 0)) >= 140, "Boss_001 should have boss-scale HP")
			_assert(String(boss_definition.get("visual_action_prefix", "")) == BOSS_ACTION_PREFIX, "Boss_001 should use generated action sheets")

	var packed: PackedScene = load(ROOM_SCENE) as PackedScene
	_assert(packed != null, "Boss_001 test room scene should load")
	if packed == null:
		_finish()
		return

	var room: Node = packed.instantiate()
	root.add_child(room)
	await process_frame
	await physics_frame

	_assert(room.has_method("get_boss_encounter_state"), "Boss room should expose encounter state")
	_assert(room.has_method("reset_boss_encounter"), "Boss room should expose encounter reset")
	var player: Node = room.get_node_or_null("Player")
	_assert(player != null, "Boss room should contain Player")
	var boss: Node = room.get_node_or_null("BossRoot/Boss001")
	_assert(boss != null, "Boss room should contain Boss001 node")
	_assert(boss != null and boss.is_in_group("boss"), "Boss001 should be in boss group")
	_assert(boss != null and boss.is_in_group("p0_boss"), "Boss001 should be in p0_boss group")
	if boss != null:
		_assert(_has_animation_set(boss), "Boss001 should expose idle/move/attack/hurt/death animations")
		_assert(int(boss.get("max_hp")) >= 140, "Boss001 runtime HP should be boss-scale")
		_assert(String(boss.get("enemy_id")) == "boss_001", "Boss001 runtime id should match catalog")

	var boss_bar: ProgressBar = room.get_node_or_null("HUDLayer/HUD/BossHealthBar") as ProgressBar
	var boss_label: Label = room.get_node_or_null("HUDLayer/HUD/BossStateLabel") as Label
	_assert(boss_bar != null, "Boss room HUD should include boss health bar")
	_assert(boss_label != null, "Boss room HUD should include boss state label")
	if boss_bar != null and boss != null:
		_assert(is_equal_approx(float(boss_bar.max_value), float(boss.get("max_hp"))), "boss health bar max should match boss HP")

	if player == null or boss == null:
		_finish()
		return

	await _verify_boss_combat_loop(room, player, boss)
	_finish()


func _verify_boss_combat_loop(room: Node, player: Node, boss: Node) -> void:
	var stats: Resource = player.get("stats") as Resource
	_assert(stats != null, "player should expose stats for boss fight")
	if stats == null:
		return
	stats.set("attack_power", 999)

	if player is Node2D and boss is Node2D:
		(player as Node2D).global_position = (boss as Node2D).global_position + Vector2(-96.0, 0.0)
	if player.has_method("set_facing_direction"):
		player.call("set_facing_direction", 1.0)
	player.call("play_action", "attack")
	_set_owner_frame(player, _first_active_attack_frame(player))
	var hit_ok: bool = bool(player.call("try_attack_target", boss))
	_assert(hit_ok, "player active attack should hit Boss_001")
	await process_frame

	var state: Dictionary = room.call("get_boss_encounter_state") as Dictionary
	_assert(bool(state.get("boss_defeated", false)), "Boss_001 should be defeated by scripted strong hit")
	_assert(bool(state.get("clear_reward_claimed", false)), "Boss room should grant clear reward after Boss_001 defeat")
	_assert(int(state.get("pending_drop_count", -1)) == 1, "Boss_001 should spawn one boss soul drop")

	room.call("collect_all_pending_drops", player)
	await process_frame
	var final_state: Dictionary = room.call("get_boss_encounter_state") as Dictionary
	_assert(int(final_state.get("pending_drop_count", -1)) == 0, "Boss_001 soul drop should be collectible")
	_assert(int(stats.get("soul")) >= int(final_state.get("expected_total_reward", 0)), "player should receive Boss_001 rewards")


func _has_animation_set(owner: Node) -> bool:
	var sprite: AnimatedSprite2D = owner.get_node_or_null("VisualRoot/AnimatedSprite2D") as AnimatedSprite2D
	if sprite == null or sprite.sprite_frames == null:
		return false
	for action_name: String in ["idle", "move", "attack", "hurt", "death"]:
		if not sprite.sprite_frames.has_animation(action_name):
			return false
		if sprite.sprite_frames.get_frame_count(action_name) <= 0:
			return false
	return sprite.is_playing()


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
	if _failures.is_empty():
		print("[P0BossVerticalSliceSmoke] PASS")
		quit(0)
	else:
		print("[P0BossVerticalSliceSmoke] FAILURES: %s" % str(_failures))
		quit(1)
