class_name DestructiblePillar
extends StaticBody2D
## 32x32 Arena Stone Pillar that shatters into rubble when hit by a Boss AoE Slam or Fire Hazard.

signal shattered(world_pos: Vector2)

var is_broken: bool = false
var _sprite: Sprite2D
var _collider: CollisionShape2D
var _label: Label


func setup(p_pos: Vector2, pillar_tex: Texture2D) -> void:
	position = p_pos
	collision_layer = 1

	_sprite = Sprite2D.new()
	_sprite.texture = pillar_tex
	add_child(_sprite)

	_collider = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 16)
	_collider.shape = shape
	_collider.position = Vector2(0, 4)
	add_child(_collider)

	_label = Label.new()
	_label.text = "[PILLAR 32x32]"
	_label.position = Vector2(-34, -26)
	_label.add_theme_font_size_override("font_size", 7)
	_label.visible = GameState.is_placeholder_labels_enabled()
	add_child(_label)


func refresh_label_visibility() -> void:
	if is_instance_valid(_label):
		_label.visible = GameState.is_placeholder_labels_enabled()


func shatter() -> void:
	if is_broken:
		return
	is_broken = true
	if is_instance_valid(_collider):
		_collider.set_deferred("disabled", true)
	if is_instance_valid(_sprite):
		_sprite.visible = false
	if is_instance_valid(_label):
		_label.text = "[BROKEN PILLAR]"
		_label.position = Vector2(-34, -14)
	queue_redraw()
	shattered.emit(global_position)


func _draw() -> void:
	if not is_broken:
		return
	# Pixel rubble placeholder on the ground
	draw_rect(Rect2(-12.0, -4.0, 24.0, 10.0), Color(0.24, 0.22, 0.28, 0.85), true)
	draw_rect(Rect2(-8.0, -7.0, 6.0, 5.0), Color(0.36, 0.34, 0.42, 0.9), true)
	draw_rect(Rect2(3.0, -5.0, 7.0, 5.0), Color(0.32, 0.30, 0.38, 0.9), true)
