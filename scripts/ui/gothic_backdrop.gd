class_name GothicBackdrop
extends Control
## Procedural Dark Medieval Grimdark backdrop: overcast stormy midnight sky, hazy bloodmoon behind ruined cathedral spires, drifting ember ash, and dark vignette.

@export var show_center_eclipse: bool = false

var _time: float = 0.0
var _ash: Array[Dictionary] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ash.clear()
	for i: int in range(34):
		var is_ember: bool = (i % 3 == 0)
		_ash.append({
			"x": randf(),
			"y": randf(),
			"speed": randf_range(0.018, 0.055),
			"drift": randf_range(-0.012, 0.014),
			"size": 2.0 if (i % 4 != 0) else 3.0,
			"ember": is_ember,
			"phase": randf_range(0.0, TAU),
		})


func _process(delta: float) -> void:
	_time += delta
	for m: Dictionary in _ash:
		var ny: float = float(m["y"]) + (float(m["speed"]) * delta if not bool(m["ember"]) else -float(m["speed"]) * delta)
		var nx: float = float(m["x"]) + float(m["drift"]) * delta
		if ny > 1.04:
			ny = -0.04
			nx = randf()
		elif ny < -0.04:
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

	# Overcast dark medieval twilight sky (soot black -> muted stormy slate blue)
	var bands: int = 12
	for i: int in range(bands):
		var t: float = float(i) / float(bands)
		var col: Color = Color(0.035, 0.038, 0.055, 1.0).lerp(Color(0.095, 0.11, 0.155, 1.0), t * 0.75)
		if t > 0.65:
			col = col.lerp(Color(0.16, 0.055, 0.07, 1.0), (t - 0.65) * 1.4)
		draw_rect(Rect2(0.0, t * h, w, (h / float(bands)) + 1.0), col, true)

	# Gloomy stormy fog cloud bands (muted blue-grey)
	var drift: float = sin(_time * 0.25) * 14.0
	draw_rect(Rect2(0.0, h * 0.16 + drift * 0.15, w, h * 0.14), Color(0.14, 0.17, 0.24, 0.18), true)
	draw_rect(Rect2(0.0, h * 0.44 - drift * 0.15, w, h * 0.16), Color(0.10, 0.12, 0.18, 0.22), true)

	# Hazy Bloodmoon (dim, ominous dried-crimson mist + pale bone crescent rim)
	var moon_center := Vector2(w * 0.5, h * 0.30) if show_center_eclipse else Vector2(w * 0.82, h * 0.24)
	var moon_r: float = (h * 0.21) if show_center_eclipse else (h * 0.16)
	var breathe: float = 1.0 + 0.02 * sin(_time * 1.1)
	for step: int in range(5, 0, -1):
		var r: float = moon_r * (1.0 + 0.52 * float(step)) * breathe
		var a: float = 0.055 * (6.0 - float(step)) / 5.0
		draw_circle(moon_center, r, Color(0.58, 0.10, 0.14, a))
	draw_circle(moon_center, moon_r * 1.02, Color(0.52, 0.11, 0.14, 0.85))
	draw_circle(moon_center + Vector2(-moon_r * 0.14, 0.0), moon_r * 0.90, Color(0.048, 0.044, 0.055, 0.94))
	draw_arc(moon_center, moon_r * 1.0, -0.75, 0.85, 24, Color(0.88, 0.85, 0.79, 0.55), 1.5)

	# Silhouetted Medieval Ruined Cathedral Spires & Battlements along the bottom horizon
	var horizon_y: float = h * 0.74
	var silhouette := Color(0.032, 0.030, 0.038, 0.96)
	draw_rect(Rect2(0.0, horizon_y, w, h - horizon_y), silhouette, true)
	var spire_xs: Array[float] = [0.06, 0.14, 0.25, 0.76, 0.86, 0.94]
	var spire_hs: Array[float] = [0.22, 0.34, 0.18, 0.20, 0.36, 0.24]
	for idx: int in range(spire_xs.size()):
		var sx: float = w * spire_xs[idx]
		var sh: float = h * spire_hs[idx]
		var sw: float = 14.0 if idx in [1, 4] else 10.0
		draw_rect(Rect2(sx - sw, horizon_y - sh * 0.65, sw * 2.0, sh * 0.65), silhouette, true)
		var tip := PackedVector2Array([
			Vector2(sx - sw - 2.0, horizon_y - sh * 0.65),
			Vector2(sx, horizon_y - sh),
			Vector2(sx + sw + 2.0, horizon_y - sh * 0.65),
		])
		draw_colored_polygon(tip, silhouette)
		# Tiny dim blood-red slit window in tall cathedral towers
		if idx in [1, 4]:
			draw_rect(Rect2(sx - 1.5, horizon_y - sh * 0.48, 3.0, 10.0), Color(0.68, 0.16, 0.20, 0.65), true)

	# Falling cold ash & rising dim crimson embers
	for m: Dictionary in _ash:
		var mx: float = float(m["x"]) * w
		var my: float = float(m["y"]) * h
		var sz: float = float(m["size"])
		var flicker: float = 0.45 + 0.45 * sin(_time * 2.0 + float(m["phase"]))
		var col: Color
		if bool(m["ember"]):
			col = Color(0.84, 0.22, 0.24, 0.58 * flicker)
		else:
			col = Color(0.76, 0.75, 0.73, 0.32 * flicker)
		draw_rect(Rect2(mx, my, sz, sz), col, true)

	# Heavy Dark Medieval Vignette + Wrought-Iron Frame with Corner Crosses
	draw_rect(Rect2(0.0, 0.0, w, 18.0), Color(0.0, 0.0, 0.0, 0.55), true)
	draw_rect(Rect2(0.0, h - 22.0, w, 22.0), Color(0.0, 0.0, 0.0, 0.65), true)
	var pad: float = 6.0
	draw_rect(Rect2(pad, pad, w - pad * 2.0, h - pad * 2.0), Color(0.32, 0.34, 0.40, 0.52), false, 1.0)
	draw_rect(Rect2(pad + 3.0, pad + 3.0, w - (pad + 3.0) * 2.0, h - (pad + 3.0) * 2.0), Color(0.55, 0.12, 0.16, 0.35), false, 1.0)
	var corners: Array[Vector2] = [
		Vector2(pad, pad),
		Vector2(w - pad, pad),
		Vector2(pad, h - pad),
		Vector2(w - pad, h - pad),
	]
	for c: Vector2 in corners:
		draw_line(c + Vector2(-4, 0), c + Vector2(4, 0), Color(0.84, 0.80, 0.74, 0.75), 1.0)
		draw_line(c + Vector2(0, -4), c + Vector2(0, 4), Color(0.84, 0.80, 0.74, 0.75), 1.0)
