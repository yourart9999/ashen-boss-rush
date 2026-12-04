class_name PixelBurst
extends Node2D
## Lightweight procedural pixel-square particle burst (parry sparks, hits, dodge dust, phase shockwave).

var _particles: Array[Dictionary] = []
var _elapsed: float = 0.0
var _duration: float = 0.35


func setup(p_pos: Vector2, p_color: Color, count: int = 10, speed: float = 95.0, duration: float = 0.35, pixel_size: float = 3.0) -> void:
	global_position = p_pos
	_duration = duration
	_particles.clear()
	for _i: int in range(count):
		var ang: float = randf_range(0.0, TAU)
		var spd: float = randf_range(speed * 0.45, speed * 1.15)
		_particles.append({
			"pos": Vector2.ZERO,
			"vel": Vector2.from_angle(ang) * spd,
			"color": p_color,
			"size": pixel_size,
		})


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return
	for p: Dictionary in _particles:
		var pos: Vector2 = p["pos"]
		var vel: Vector2 = p["vel"]
		pos += vel * delta
		vel = vel.move_toward(Vector2.ZERO, 240.0 * delta)
		p["pos"] = pos
		p["vel"] = vel
	queue_redraw()


func _draw() -> void:
	var alpha: float = clampf(1.0 - (_elapsed / _duration), 0.0, 1.0)
	for p: Dictionary in _particles:
		var pos: Vector2 = p["pos"]
		var col: Color = p["color"]
		var sz: float = float(p["size"])
		draw_rect(Rect2(pos.x - sz * 0.5, pos.y - sz * 0.5, sz, sz), Color(col.r, col.g, col.b, alpha), true)
