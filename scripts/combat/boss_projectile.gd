class_name BossProjectile
extends Node2D
## 32x32 placeholder boss projectile (parryable or dodge-only) for Tier 3-4 / Phase 2 patterns.

var velocity: Vector2 = Vector2.ZERO
var damage: int = 20
var parryable: bool = true
var owner_boss: Node2D = null
var target_player: Node2D = null
var hit_radius: float = 12.0
var lifetime: float = 3.2


func _physics_process(delta: float) -> void:
	position += velocity * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return

	if is_instance_valid(target_player):
		if global_position.distance_to(target_player.global_position) <= hit_radius + 10.0:
			var outcome: StringName = target_player.call("receive_boss_attack", damage, parryable, owner_boss)
			if outcome == &"parried" or outcome == &"hit":
				if outcome == &"parried" and is_instance_valid(owner_boss):
					owner_boss.call("add_posture_damage", 24.0)
				queue_free()
				return

	queue_redraw()


func _draw() -> void:
	var col: Color = Color(1.0, 0.88, 0.42, 0.92) if parryable else Color(1.0, 0.25, 0.30, 0.92)
	draw_circle(Vector2.ZERO, 8.0, col)
	draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 16, Color.WHITE, 1.5)
	if GameState.is_placeholder_labels_enabled():
		draw_rect(Rect2(-16.0, -16.0, 32.0, 32.0), Color(col.r, col.g, col.b, 0.45), false, 1.0)
		draw_string(ThemeDB.fallback_font, Vector2(-22.0, -18.0), "[PROJ 32x32]", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, col)
