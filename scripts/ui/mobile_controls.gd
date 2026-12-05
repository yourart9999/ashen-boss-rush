class_name MobileControls
extends CanvasLayer
## On-screen 360-degree Virtual Joystick + Action Buttons for Mobile (and toggleable on PC via M key).

signal move_vector_changed(vec: Vector2)
signal action_pressed(action_name: StringName)
signal guard_changed(held: bool)

const JOYSTICK_RADIUS: float = 34.0

var _joy_touch_index: int = -1
var _joy_center: Vector2 = Vector2(78.0, 286.0)
var _joy_knob: Vector2 = Vector2(78.0, 286.0)

@onready var _root_control: Control = %TouchRoot
@onready var _action_cluster: Control = %ActionCluster
@onready var _btn_attack: Button = %BtnAttack
@onready var _btn_heavy: Button = %BtnHeavy
@onready var _btn_dodge: Button = %BtnDodge
@onready var _btn_parry: Button = %BtnParry
@onready var _btn_block: Button = %BtnBlock
@onready var _btn_skill: Button = %BtnSkill
@onready var _btn_heal: Button = %BtnHeal
@onready var _joy_pad: Control = %JoystickArea


func _ready() -> void:
	UITheme.style_touch_button(_btn_attack, UITheme.CRIMSON_BRIGHT)
	UITheme.style_touch_button(_btn_heavy, UITheme.CRIMSON)
	UITheme.style_touch_button(_btn_skill, Color(1.0, 0.45, 0.52))
	UITheme.style_touch_button(_btn_dodge, UITheme.ICE_BLUE)
	UITheme.style_touch_button(_btn_block, UITheme.ROYAL_BLUE)
	UITheme.style_touch_button(_btn_parry, UITheme.IVORY)
	UITheme.style_touch_button(_btn_heal, Color(0.76, 0.92, 1.0))

	_btn_attack.button_down.connect(func() -> void: action_pressed.emit(&"attack_light"))
	_btn_heavy.button_down.connect(func() -> void: action_pressed.emit(&"attack_heavy"))
	_btn_dodge.button_down.connect(func() -> void: action_pressed.emit(&"dodge"))
	_btn_parry.button_down.connect(func() -> void: action_pressed.emit(&"parry"))
	_btn_block.button_down.connect(func() -> void: guard_changed.emit(true))
	_btn_block.button_up.connect(func() -> void: guard_changed.emit(false))
	_btn_skill.button_down.connect(func() -> void: action_pressed.emit(&"weapon_skill"))
	_btn_heal.button_down.connect(func() -> void: action_pressed.emit(&"heal"))
	_joy_pad.draw.connect(_draw_joystick)
	SettingsManager.settings_changed.connect(refresh_visibility)
	refresh_visibility()


func refresh_visibility() -> void:
	_root_control.visible = GameState.is_mobile_controls_enabled()
	var sc: float = SettingsManager.mobile_button_scale
	_action_cluster.pivot_offset = _action_cluster.size
	_action_cluster.scale = Vector2(sc, sc)
	if not _root_control.visible:
		_joy_touch_index = -1
		move_vector_changed.emit(Vector2.ZERO)


func _input(event: InputEvent) -> void:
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


func _draw_joystick() -> void:
	var center: Vector2 = _joy_center if _joy_touch_index != -1 else (_joy_pad.size * 0.5)
	var knob: Vector2 = _joy_knob if _joy_touch_index != -1 else center
	_joy_pad.draw_circle(center, JOYSTICK_RADIUS, Color(0.05, 0.048, 0.058, 0.65))
	_joy_pad.draw_arc(center, JOYSTICK_RADIUS, 0.0, TAU, 28, Color(0.42, 0.52, 0.66, 0.75), 2.0)
	_joy_pad.draw_circle(knob, 14.0, Color(0.56, 0.11, 0.15, 0.88))
	_joy_pad.draw_arc(knob, 14.0, 0.0, TAU, 20, Color(0.89, 0.86, 0.80, 0.9), 1.5)
