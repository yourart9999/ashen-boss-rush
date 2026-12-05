class_name HazardZone
extends Node2D
## Persistent burning floor hazard spawned by Ashen Dragon (telegraph -> active burn ticks -> fade out).

var radius: float = 38.0
var tick_damage: int = 12
var telegraph_time: float = 0.65
var active_duration: float = 4.2
var owner_boss: Node2D = null
var target_player: Node2D = null

var _elapsed: float = 0.0
var _tick_timer: float = 0.0
var _active: bool = false


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if not _active:
		if _elapsed >= telegraph_time:
			_active = true
			_elapsed = 0.0
			_tick_timer = 0.0
			AudioManager.play_sfx(&"heavy", 0.08)
		queue_redraw()
		return

	if _elapsed >= active_duration:
		queue_free()
		return

	_tick_timer -= delta
	if _tick_timer <= 0.0 and is_instance_valid(target_player):
		if global_position.distance_to(target_player.global_position) <= radius:
			target_player.call("receive_boss_attack", tick_damage, false, owner_boss)
			_tick_timer = 0.65

	queue_redraw()


func _draw() -> void:
	if not _active:
		var pulse: float = 0.22 + 0.15 * sin(_elapsed * 16.0)
		draw_circle(Vector2.ZERO, radius, Color(1.0, 0.42, 0.12, pulse))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(1.0, 0.65, 0.2, 0.85), 2.0)
		if GameState.is_placeholder_labels_enabled():
			draw_string(ThemeDB.fallback_font, Vector2(-34.0, 3.0), "[FIRE INCOMING]", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 0.85, 0.4))
	else:
		var fade: float = clampf((active_duration - _elapsed) / 0.8, 0.0, 1.0)
		draw_circle(Vector2.ZERO, radius, Color(0.95, 0.24, 0.10, 0.36 * fade))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, Color(1.0, 0.58, 0.18, 0.88 * fade), 2.5)
		draw_arc(Vector2.ZERO, radius * 0.55, 0.0, TAU, 16, Color(1.0, 0.82, 0.28, 0.55 * fade), 1.5)
		if GameState.is_placeholder_labels_enabled():
			draw_string(ThemeDB.fallback_font, Vector2(-36.0, 3.0), "[FIRE ZONE 64x64]", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1.0, 0.9, 0.6, fade))
