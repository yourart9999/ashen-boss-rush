class_name TouchIconButton
extends Control
## Custom-drawn Dark Medieval icon medallion for Mobile Touch Controls.
## Draws clear iconography (Sword, Boot/Dash, Shield+Parry, Skill+Swap, Heal Flask, Throwing Knife, Interact Hand)
## plus a live hold-progress ring and item count badge.

@export var icon_type: StringName = &"attack"
@export var accent_color: Color = Color(0.76, 0.18, 0.22, 1.0)
@export var caption: String = ""
@export var badge_text: String = ""

var is_pressed_visual: bool = false
var hold_progress: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func set_visual_state(pressed: bool, progress: float = 0.0) -> void:
	if is_pressed_visual != pressed or absf(hold_progress - progress) > 0.01:
		is_pressed_visual = pressed
		hold_progress = clampf(progress, 0.0, 1.0)
		queue_redraw()


func set_badge(text: String) -> void:
	if badge_text != text:
		badge_text = text
		queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.46

	# Medallion base (dark obsidian + crimson/slate rim)
	var bg_col: Color = Color(0.16, 0.08, 0.10, 0.90) if is_pressed_visual else Color(0.055, 0.052, 0.068, 0.80)
	var rim_col: Color = accent_color.lightened(0.28) if is_pressed_visual else accent_color
	draw_circle(c, r, bg_col)
	draw_arc(c, r, 0.0, TAU, 28, rim_col, 2.2 if is_pressed_visual else 1.6)
	draw_arc(c, r - 3.0, 0.0, TAU, 24, Color(0.89, 0.86, 0.80, 0.20), 1.0)

	# Hold-progress ring (lights up while holding for Heavy / Swap / Physick / Resin)
	if hold_progress > 0.02:
		draw_arc(c, r + 2.5, -PI * 0.5, -PI * 0.5 + TAU * hold_progress, 28, Color(0.98, 0.86, 0.48, 0.96), 2.8)

	var bone: Color = Color(0.92, 0.89, 0.83, 0.96)
	var s: float = r * 0.58

	match icon_type:
		&"attack":
			# Medieval Greatsword diagonal icon
			draw_line(c + Vector2(-s * 0.8, s * 0.8), c + Vector2(s * 0.85, -s * 0.85), bone, 3.0)
			draw_line(c + Vector2(s * 0.85, -s * 0.85), c + Vector2(s * 0.45, -s * 0.85), bone, 2.0)
			draw_line(c + Vector2(s * 0.85, -s * 0.85), c + Vector2(s * 0.85, -s * 0.45), bone, 2.0)
			# Crossguard
			draw_line(c + Vector2(-s * 0.72, s * 0.12), c + Vector2(-s * 0.12, s * 0.72), Color(0.92, 0.30, 0.34), 3.0)
			# Pommel
			draw_circle(c + Vector2(-s * 0.82, s * 0.82), 2.5, bone)
		&"dodge":
			# Wind-dash / quick-step silhouette with motion lines
			var pts := PackedVector2Array([
				c + Vector2(-s * 0.2, -s * 0.65),
				c + Vector2(s * 0.85, 0.0),
				c + Vector2(-s * 0.2, s * 0.65),
				c + Vector2(s * 0.12, 0.0),
			])
			draw_colored_polygon(pts, Color(0.62, 0.80, 0.96, 0.95))
			draw_line(c + Vector2(-s * 0.9, -s * 0.38), c + Vector2(-s * 0.35, -s * 0.38), bone, 2.0)
			draw_line(c + Vector2(-s * 0.95, 0.0), c + Vector2(-s * 0.25, 0.0), bone, 2.2)
			draw_line(c + Vector2(-s * 0.9, s * 0.38), c + Vector2(-s * 0.35, s * 0.38), bone, 2.0)
		&"parry_guard":
			# Gothic Kite Shield + parry spark
			var shield := PackedVector2Array([
				c + Vector2(-s * 0.68, -s * 0.68),
				c + Vector2(s * 0.68, -s * 0.68),
				c + Vector2(s * 0.62, s * 0.12),
				c + Vector2(0.0, s * 0.85),
				c + Vector2(-s * 0.62, s * 0.12),
			])
			draw_colored_polygon(shield, Color(0.24, 0.36, 0.56, 0.92))
			draw_polyline(shield + PackedVector2Array([shield[0]]), bone, 1.8)
			draw_line(c + Vector2(0.0, -s * 0.52), c + Vector2(0.0, s * 0.65), bone, 1.4)
			draw_line(c + Vector2(-s * 0.45, -s * 0.10), c + Vector2(s * 0.45, -s * 0.10), bone, 1.4)
		&"skill_swap":
			# Crimson flame slash burst + swap twin arrows
			draw_arc(c, s * 0.72, -PI * 0.85, PI * 0.15, 14, Color(0.96, 0.36, 0.38, 0.96), 2.8)
			draw_arc(c, s * 0.44, PI * 0.15, PI * 1.15, 14, bone, 2.0)
			draw_circle(c, 3.0, Color(0.98, 0.84, 0.52))
		&"heal_physick":
			# Classic Souls-like Crimson Healing Flask (bottle + neck + cork + red liquid)
			var flask_body := PackedVector2Array([
				c + Vector2(-s * 0.28, -s * 0.32),
				c + Vector2(s * 0.28, -s * 0.32),
				c + Vector2(s * 0.66, s * 0.24),
				c + Vector2(s * 0.48, s * 0.76),
				c + Vector2(-s * 0.48, s * 0.76),
				c + Vector2(-s * 0.66, s * 0.24),
			])
			draw_colored_polygon(flask_body, Color(0.22, 0.10, 0.12, 0.95))
			# Bright crimson potion fill in lower 2/3
			var liquid := PackedVector2Array([
				c + Vector2(-s * 0.56, s * 0.10),
				c + Vector2(s * 0.56, s * 0.10),
				c + Vector2(s * 0.45, s * 0.72),
				c + Vector2(-s * 0.45, s * 0.72),
			])
			draw_colored_polygon(liquid, Color(0.88, 0.18, 0.24, 0.98))
			draw_polyline(flask_body + PackedVector2Array([flask_body[0]]), bone, 1.6)
			# Bottle neck & cork
			draw_rect(Rect2(c.x - s * 0.22, c.y - s * 0.66, s * 0.44, s * 0.34), bone, false, 1.6)
			draw_rect(Rect2(c.x - s * 0.18, c.y - s * 0.84, s * 0.36, s * 0.20), Color(0.76, 0.56, 0.36), true)
			# Tiny highlight shine
			draw_line(c + Vector2(-s * 0.34, s * 0.22), c + Vector2(-s * 0.26, s * 0.54), Color(1.0, 0.86, 0.86, 0.85), 1.5)
		&"item_knife":
			# Throwing Dagger icon
			var blade := PackedVector2Array([
				c + Vector2(s * 0.82, -s * 0.78),
				c + Vector2(s * 0.12, s * 0.18),
				c + Vector2(-s * 0.18, -s * 0.12),
			])
			draw_colored_polygon(blade, bone)
			draw_line(c + Vector2(-s * 0.22, s * 0.22), c + Vector2(-s * 0.72, s * 0.72), Color(0.86, 0.26, 0.30), 2.8)
			draw_line(c + Vector2(-s * 0.34, -s * 0.04), c + Vector2(s * 0.04, s * 0.34), bone, 2.0)
		&"interact":
			# Golden diamond / bonfire flame interact icon
			var diamond := PackedVector2Array([
				c + Vector2(0.0, -s * 0.82),
				c + Vector2(s * 0.62, 0.0),
				c + Vector2(0.0, s * 0.82),
				c + Vector2(-s * 0.62, 0.0),
			])
			draw_colored_polygon(diamond, Color(0.96, 0.82, 0.42, 0.92))
			draw_polyline(diamond + PackedVector2Array([diamond[0]]), Color.WHITE, 1.5)
			draw_circle(c, 3.0, Color(0.22, 0.10, 0.08))

	var font: Font = ThemeDB.fallback_font
	# Count badge (top-right corner of medallion)
	if badge_text != "":
		var bpos: Vector2 = Vector2(size.x - 10.0, 10.0)
		draw_circle(bpos, 8.5, Color(0.08, 0.08, 0.10, 0.94))
		draw_arc(bpos, 8.5, 0.0, TAU, 16, rim_col, 1.2)
		draw_string(font, bpos + Vector2(-5.0, 3.0), badge_text, HORIZONTAL_ALIGNMENT_CENTER, 10, 8, Color.WHITE)

	# Short clear caption below button
	if caption != "":
		draw_string(
			font,
			Vector2(-10.0, size.y + 9.0),
			caption,
			HORIZONTAL_ALIGNMENT_CENTER,
			int(size.x + 20.0),
			8,
			Color(0.92, 0.90, 0.86, 0.92)
		)
