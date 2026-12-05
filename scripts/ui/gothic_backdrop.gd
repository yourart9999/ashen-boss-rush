class_name GothicBackdrop
extends Control
## Procedural dark-gothic warm-vs-cool backdrop: Obsidian void, Abyssal Blue mist (left), Bloodmoon Eclipse (right/center), and drifting crimson/ice motes.

@export var show_center_eclipse: bool = false

var _time: float = 0.0
var _motes: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_motes.clear()
	for i: int in range(30):
		var is_warm: bool = (i % 2 == 0)
		_motes.append({
			"x": randf(),
			"y": randf(),
			"speed": randf_range(0.03, 0.09),
			"drift": randf_range(-0.015, 0.015),
			"size": 2.0 if (i % 3 != 0) else 3.0,
			"warm": is_warm,
			"phase": randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	_time += delta
	for m: Dictionary in _motes:
		var ny: float = float(m["y"]) - float(m["speed"]) * delta
		var nx: float = float(m["x"]) + float(m["drift"]) * delta
		if ny < -0.04:
			ny = 1.04
			nx = randf()
		m["y"] = ny
		m["x"] = wrapf(nx, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 1.0 or h <= 1.0:
		return

	# Base obsidian void
	draw_rect(Rect2(0.0, 0.0, w, h), Color(0.027, 0.031, 0.051, 1.0), true)

	# Cold Abyssal Blue atmospheric glow (left / top-left)
	var cold_center := Vector2(w * 0.16, h * 0.28)
	for step: int in range(5, 0, -1):
		var r: float = maxf(w, h) * (0.11 * float(step))
		var a: float = 0.055 * (6.0 - float(step)) / 5.0
		draw_circle(cold_center, r, Color(0.12, 0.34, 0.78, a))

	# Warm Bloodmoon Crimson atmospheric glow (center on title, right on hub)
	var moon_center := Vector2(w * 0.5, h * 0.34) if show_center_eclipse else Vector2(w * 0.84, h * 0.24)
	var moon_r: float = (h * 0.24) if show_center_eclipse else (h * 0.18)
	var pulse: float = 1.0 + 0.03 * sin(_time * 1.6)
	for step: int in range(5, 0, -1):
		var r: float = moon_r * (1.0 + 0.55 * float(step)) * pulse
		var a: float = 0.075 * (6.0 - float(step)) / 5.0
		draw_circle(moon_center, r, Color(0.84, 0.10, 0.20, a))

	# Eclipse Bloodmoon Crest (Crimson halo + Obsidian black core + Ivory crescent edge)
	draw_circle(moon_center, moon_r * 1.06 * pulse, Color(0.86, 0.13, 0.23, 0.85))
	draw_circle(moon_center, moon_r * 0.96, Color(0.035, 0.038, 0.06, 0.98))
	draw_arc(moon_center, moon_r * 1.02, -0.85, 0.95, 28, Color(0.96, 0.97, 1.0, 0.82), 1.6)
	draw_arc(moon_center, moon_r * 1.24, 0.0, TAU, 36, Color(0.36, 0.74, 1.0, 0.22), 1.0)

	# Drifting Warm Embers & Cold Ice Motes
	for m: Dictionary in _motes:
		var mx: float = float(m["x"]) * w
		var my: float = float(m["y"]) * h
		var sz: float = float(m["size"])
		var twinkle: float = 0.55 + 0.45 * sin(_time * 2.5 + float(m["phase"]))
		var col: Color
		if bool(m["warm"]):
			col = Color(1.0, 0.32, 0.38, 0.65 * twinkle)
		else:
			col = Color(0.42, 0.78, 1.0, 0.55 * twinkle)
		draw_rect(Rect2(mx, my, sz, sz), col, true)

	# Crisp Gothic Hairline Frame + Corner Diamond Ornaments
	var m_pad: float = 5.0
	draw_rect(Rect2(m_pad, m_pad, w - m_pad * 2.0, h - m_pad * 2.0), Color(0.24, 0.38, 0.66, 0.42), false, 1.0)
	var corners: Array[Vector2] = [
		Vector2(m_pad, m_pad),
		Vector2(w - m_pad, m_pad),
		Vector2(m_pad, h - m_pad),
		Vector2(w - m_pad, h - m_pad),
	]
	for c: Vector2 in corners:
		var pts := PackedVector2Array([
			c + Vector2(0, -3),
			c + Vector2(3, 0),
			c + Vector2(0, 3),
			c + Vector2(-3, 0),
		])
		draw_colored_polygon(pts, Color(0.95, 0.22, 0.30, 0.85))
