class_name PlayerProjectile
extends Node2D
## Fast Throwing Knife projectile ([KNIFE 16x16] placeholder) that hits active Boss OR regular Enemies and prevents Posture decay.

var velocity: Vector2 = Vector2.ZERO
var damage: int = 14
var posture_damage: float = 14.0
var target_boss: Node2D = null
var lifetime: float = 1.4


func _physics_process(delta: float) -> void:
	position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return

	if is_instance_valid(target_boss) and target_boss.visible:
		var is_dormant: bool = bool(target_boss.get("dormant")) if target_boss.get("dormant") != null else false
		if not is_dormant:
			var boss_r: float = float(target_boss.get("hit_radius")) if target_boss.get("hit_radius") != null else 30.0
			if global_position.distance_to(target_boss.global_position) <= boss_r + 8.0:
				target_boss.call("take_knife_hit", damage, posture_damage)
				queue_free()
				return

	for enemy: Node in get_tree().get_nodes_in_group(&"combat_enemies"):
		if enemy is Node2D and is_instance_valid(enemy):
			var e2d := enemy as Node2D
			var er: float = float(e2d.get("hit_radius")) if e2d.get("hit_radius") != null else 22.0
			if global_position.distance_to(e2d.global_position) <= er + 8.0:
				e2d.call("take_knife_hit", damage, posture_damage)
				queue_free()
				return

	queue_redraw()


func _draw() -> void:
	var dir: Vector2 = velocity.normalized() if velocity.length_squared() > 1.0 else Vector2.RIGHT
	var tip: Vector2 = dir * 8.0
	var tail: Vector2 = -dir * 6.0
	draw_line(tail, tip, Color(0.89, 0.87, 0.83, 0.96), 2.5)
	draw_circle(tip, 2.0, Color(0.76, 0.18, 0.22, 0.95))
	if GameState.is_placeholder_labels_enabled():
		draw_rect(Rect2(-8.0, -8.0, 16.0, 16.0), Color(0.7, 0.78, 0.9, 0.45), false, 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(-18.0, -10.0), "[KNIFE 16x16]", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color(0.89, 0.87, 0.83))
