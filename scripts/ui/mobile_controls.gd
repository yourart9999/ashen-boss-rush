class_name MobileControls
extends CanvasLayer
## On-screen 360-degree Virtual Joystick + Action Buttons + Live Drag-to-Move Custom Touch Layout Editor (#16).

signal move_vector_changed(vec: Vector2)
signal action_pressed(action_name: StringName)
signal guard_changed(held: bool)
signal layout_edit_closed

const JOYSTICK_RADIUS: float = 34.0

var edit_mode: bool = false
var _dragging_btn: Button = null
var _drag_touch_index: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _default_positions: Dictionary[String, Vector2] = {}
var _joy_touch_index: int = -1
var _joy_center: Vector2 = Vector2(78.0, 286.0)
var _joy_knob: Vector2 = Vector2(78.0, 286.0)

@onready var _root_control: Control = %TouchRoot
@onready var _action_cluster: Control = %ActionCluster
@onready var _edit_bar: PanelContainer = %EditBar
@onready var _btn_edit_done: Button = %BtnEditDone
@onready var _btn_edit_reset: Button = %BtnEditReset

@onready var _btn_attack: Button = %BtnAttack
@onready var _btn_heavy: Button = %BtnHeavy
@onready var _btn_dodge: Button = %BtnDodge
@onready var _btn_parry: Button = %BtnParry
@onready var _btn_block: Button = %BtnBlock
@onready var _btn_skill: Button = %BtnSkill
@onready var _btn_swap: Button = %BtnSwap
@onready var _btn_physick: Button = %BtnPhysick
@onready var _btn_knife: Button = %BtnKnife
@onready var _btn_use: Button = %BtnUse
@onready var _btn_heal: Button = %BtnHeal
@onready var _joy_pad: Control = %JoystickArea


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UITheme.style_panel(_edit_bar, UITheme.CRIMSON, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_edit_done)
	UITheme.style_ice_button(_btn_edit_reset)
	_edit_bar.visible = false

	UITheme.style_touch_button(_btn_attack, UITheme.CRIMSON_BRIGHT)
	UITheme.style_touch_button(_btn_heavy, UITheme.CRIMSON)
	UITheme.style_touch_button(_btn_skill, Color(0.84, 0.28, 0.34))
	UITheme.style_touch_button(_btn_dodge, UITheme.ICE_BLUE)
	UITheme.style_touch_button(_btn_block, UITheme.ROYAL_BLUE)
	UITheme.style_touch_button(_btn_parry, UITheme.IVORY)
	UITheme.style_touch_button(_btn_swap, UITheme.SILVER)
	UITheme.style_touch_button(_btn_physick, Color(0.76, 0.54, 0.36))
	UITheme.style_touch_button(_btn_knife, UITheme.ICE_BLUE)
	UITheme.style_touch_button(_btn_use, Color(0.95, 0.84, 0.48))
	UITheme.style_touch_button(_btn_heal, Color(0.66, 0.78, 0.88))

	for b: Button in _all_action_buttons():
		_default_positions[b.name] = b.position

	_btn_attack.button_down.connect(func() -> void: _emit_if_not_editing(&"attack_light"))
	_btn_heavy.button_down.connect(func() -> void: _emit_if_not_editing(&"attack_heavy"))
	_btn_dodge.button_down.connect(func() -> void: _emit_if_not_editing(&"dodge"))
	_btn_parry.button_down.connect(func() -> void: _emit_if_not_editing(&"parry"))
	_btn_block.button_down.connect(func() -> void:
		if not edit_mode:
			guard_changed.emit(true)
	)
	_btn_block.button_up.connect(func() -> void:
		if not edit_mode:
			guard_changed.emit(false)
	)
	_btn_skill.button_down.connect(func() -> void: _emit_if_not_editing(&"weapon_skill"))
	_btn_swap.button_down.connect(func() -> void: _emit_if_not_editing(&"swap_weapon"))
	_btn_physick.button_down.connect(func() -> void: _emit_if_not_editing(&"use_physick"))
	_btn_knife.button_down.connect(func() -> void: _emit_if_not_editing(&"throw_knife"))
	_btn_use.button_down.connect(func() -> void: _emit_if_not_editing(&"interact"))
	_btn_heal.button_down.connect(func() -> void: _emit_if_not_editing(&"heal"))

	_btn_edit_done.pressed.connect(exit_layout_edit_mode)
	_btn_edit_reset.pressed.connect(func() -> void: SettingsManager.reset_touch_positions())
	_joy_pad.draw.connect(_draw_joystick)
	SettingsManager.settings_changed.connect(refresh_visibility)
	refresh_visibility()


func set_interact_hint(hint: String) -> void:
	if not is_instance_valid(_btn_use):
		return
	if hint == "":
		_btn_use.modulate = Color(1.0, 1.0, 1.0, 0.45)
	else:
		_btn_use.modulate = Color(1.0, 0.96, 0.78, 1.0)


func _all_action_buttons() -> Array[Button]:
	return [_btn_attack, _btn_heavy, _btn_dodge, _btn_parry, _btn_block, _btn_skill, _btn_swap, _btn_physick, _btn_knife, _btn_use, _btn_heal]


func _emit_if_not_editing(act: StringName) -> void:
	if not edit_mode:
		action_pressed.emit(act)


func enter_layout_edit_mode() -> void:
	edit_mode = true
	_dragging_btn = null
	_drag_touch_index = -1
	_edit_bar.visible = true
	_root_control.visible = true
	get_tree().paused = true


func exit_layout_edit_mode() -> void:
	edit_mode = false
	_dragging_btn = null
	_drag_touch_index = -1
	_edit_bar.visible = false
	get_tree().paused = false
	refresh_visibility()
	layout_edit_closed.emit()


func refresh_visibility() -> void:
	_root_control.visible = edit_mode or GameState.is_mobile_controls_enabled()
	_root_control.modulate = Color(1.0, 1.0, 1.0, SettingsManager.mobile_opacity)
	var sc: float = SettingsManager.mobile_button_scale
	_action_cluster.pivot_offset = _action_cluster.size
	_action_cluster.scale = Vector2(sc, sc)
	for b: Button in _all_action_buttons():
		if SettingsManager.custom_touch_positions.has(b.name):
			b.position = SettingsManager.custom_touch_positions[b.name]
		elif _default_positions.has(b.name):
			b.position = _default_positions[b.name]
	if not _root_control.visible:
		_joy_touch_index = -1
		move_vector_changed.emit(Vector2.ZERO)


func _input(event: InputEvent) -> void:
	if edit_mode:
		_handle_layout_drag(event)
		return

	if event.is_action_pressed(&"toggle_mobile_hud"):
		SettingsManager.cycle_mobile_hud_mode()
		return

	if not _root_control.visible:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var pad_rect: Rect2 = _joy_pad.get_global_rect()
		if touch.pressed and _joy_touch_index == -1 and pad_rect.has_point(touch.position):
			_joy_touch_index = touch.index
			_joy_center = touch.position - pad_rect.position
			_joy_knob = _joy_center
			_joy_pad.queue_redraw()
		elif not touch.pressed and touch.index == _joy_touch_index:
			_joy_touch_index = -1
			_joy_knob = _joy_center
			move_vector_changed.emit(Vector2.ZERO)
			_joy_pad.queue_redraw()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_touch_index:
			var pad_rect: Rect2 = _joy_pad.get_global_rect()
			var local_pos: Vector2 = drag.position - pad_rect.position
			var offset: Vector2 = (local_pos - _joy_center).limit_length(JOYSTICK_RADIUS)
			_joy_knob = _joy_center + offset
			move_vector_changed.emit(offset / JOYSTICK_RADIUS)
			_joy_pad.queue_redraw()


func _handle_layout_drag(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _dragging_btn == null:
			if _begin_button_drag(touch.position):
				_drag_touch_index = touch.index
				get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == _drag_touch_index and _dragging_btn != null:
			SettingsManager.set_touch_button_position(_dragging_btn.name, _dragging_btn.position)
			_dragging_btn = null
			_drag_touch_index = -1
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and _dragging_btn != null:
		var drag := event as InputEventScreenDrag
		if drag.index == _drag_touch_index:
			_move_dragged_button(drag.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and _drag_touch_index == -1:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _begin_button_drag(mb.position):
					get_viewport().set_input_as_handled()
			elif _dragging_btn != null:
				SettingsManager.set_touch_button_position(_dragging_btn.name, _dragging_btn.position)
				_dragging_btn = null
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging_btn != null and _drag_touch_index == -1:
		var mm := event as InputEventMouseMotion
		_move_dragged_button(mm.position)
		get_viewport().set_input_as_handled()


func _begin_button_drag(global_pos: Vector2) -> bool:
	for b: Button in _all_action_buttons():
		if b.get_global_rect().has_point(global_pos):
			_dragging_btn = b
			var local_pos: Vector2 = _action_cluster.get_global_transform().affine_inverse() * global_pos
			_drag_offset = b.position - local_pos
			return true
	return false


func _move_dragged_button(global_pos: Vector2) -> void:
	var local_pos: Vector2 = _action_cluster.get_global_transform().affine_inverse() * global_pos
	var target_pos: Vector2 = local_pos + _drag_offset
	target_pos.x = clampf(target_pos.x, -160.0, 170.0)
	target_pos.y = clampf(target_pos.y, -150.0, 120.0)
	_dragging_btn.position = target_pos


func _draw_joystick() -> void:
	var center: Vector2 = _joy_center if _joy_touch_index != -1 else (_joy_pad.size * 0.5)
	var knob: Vector2 = _joy_knob if _joy_touch_index != -1 else center
	_joy_pad.draw_circle(center, JOYSTICK_RADIUS, Color(0.05, 0.048, 0.058, 0.65))
	_joy_pad.draw_arc(center, JOYSTICK_RADIUS, 0.0, TAU, 28, Color(0.42, 0.52, 0.66, 0.75), 2.0)
	_joy_pad.draw_circle(knob, 14.0, Color(0.56, 0.11, 0.15, 0.88))
	_joy_pad.draw_arc(knob, 14.0, 0.0, TAU, 20, Color(0.89, 0.86, 0.80, 0.9), 1.5)
