class_name FloatingText
extends Node2D
## Rising pixel-crisp floating combat number / callout (damage, PARRY!, DODGE!, RIPOSTE!).

var text: String = ""
var color: Color = Color.WHITE
var _elapsed: float = 0.0
var _duration: float = 0.72


func setup(p_text: String, p_color: Color, p_pos: Vector2) -> void:
	text = p_text
	color = p_color
	global_position = p_pos


func _process(delta: float) -> void:
	_elapsed += delta
	position.y -= 28.0 * delta
	if _elapsed >= _duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var alpha: float = clampf(1.0 - (_elapsed / _duration), 0.0, 1.0)
	var draw_col := Color(color.r, color.g, color.b, alpha)
	var shadow_col := Color(0.0, 0.0, 0.0, alpha * 0.85)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(-23.0, 1.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, shadow_col)
	draw_string(font, Vector2(-24.0, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, draw_col)
