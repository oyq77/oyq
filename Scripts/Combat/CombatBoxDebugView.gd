extends Node2D
class_name CombatBoxDebugView

var hitbox_visual: Polygon2D
var hurtbox_visual: Polygon2D


func _ready() -> void:
	_build_visuals()


func set_boxes(attack_rect: Rect2, hurtbox_rect: Rect2, attack_active: bool) -> void:
	_build_visuals()
	_set_polygon(hurtbox_visual, hurtbox_rect)
	hurtbox_visual.visible = hurtbox_rect.size.x > 0.0 and hurtbox_rect.size.y > 0.0
	_set_polygon(hitbox_visual, attack_rect)
	hitbox_visual.visible = attack_active and attack_rect.size.x > 0.0 and attack_rect.size.y > 0.0


func _build_visuals() -> void:
	if hitbox_visual == null:
		hitbox_visual = get_node_or_null("HitboxVisual") as Polygon2D
	if hitbox_visual == null:
		hitbox_visual = Polygon2D.new()
		hitbox_visual.name = "HitboxVisual"
		hitbox_visual.color = Color(1.0, 0.18, 0.08, 0.34)
		hitbox_visual.z_index = 620
		add_child(hitbox_visual)

	if hurtbox_visual == null:
		hurtbox_visual = get_node_or_null("HurtboxVisual") as Polygon2D
	if hurtbox_visual == null:
		hurtbox_visual = Polygon2D.new()
		hurtbox_visual.name = "HurtboxVisual"
		hurtbox_visual.color = Color(0.10, 0.55, 1.0, 0.24)
		hurtbox_visual.z_index = 610
		add_child(hurtbox_visual)


func _set_polygon(target: Polygon2D, rect: Rect2) -> void:
	if target == null:
		return
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		target.polygon = PackedVector2Array()
		return

	var left: float = rect.position.x
	var top: float = rect.position.y
	var right: float = rect.position.x + rect.size.x
	var bottom: float = rect.position.y + rect.size.y
	target.polygon = PackedVector2Array([
		Vector2(left, top),
		Vector2(right, top),
		Vector2(right, bottom),
		Vector2(left, bottom),
	])
