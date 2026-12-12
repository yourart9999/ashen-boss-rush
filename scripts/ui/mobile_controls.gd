class_name MobileControls
extends CanvasLayer
## True Multi-Touch 360-degree Virtual Joystick + 6 Consolidated Icon Medallion Buttons + Contextual Interact Button.
## Fixes Android multitouch (walk + attack/dodge/parry simultaneously using independent touch indices!)
## and supports Tap-vs-Hold combos + Live Drag-to-Move Layout Editor.

signal move_vector_changed(vec: Vector2)
signal action_pressed(action_name: StringName)
signal guard_changed(held: bool)
signal layout_edit_closed

const JOYSTICK_RADIUS: float = 36.0
const HOLD_HEAVY_SEC: float = 0.24
const HOLD_ALT_SEC: float = 0.32
const MOUSE_TOUCH_ID: int = -99

var edit_mode: bool = false
var _dragging_btn: TouchIconButton = null
var _drag_touch_index: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _default_positions: Dictionary[String, Vector2] = {}

var _joy_touch_index: int = -1
var _joy_center: Vector2 = Vector2(76.0, 68.0)
var _joy_knob: Vector2 = Vector2(76.0, 68.0)
var _interact_available: bool = false

## Active button touches: key = touch index (or MOUSE_TOUCH_ID), val = {"btn": TouchIconButton, "elapsed": float, "hold_fired": bool}
var _active_touches: Dictionary[int, Dictionary] = {}

@onready var _root_control: Control = %TouchRoot
@onready var _action_cluster: Control = %ActionCluster
@onready var _edit_bar: PanelContainer = %EditBar
@onready var _btn_edit_done: Button = %BtnEditDone
@onready var _btn_edit_reset: Button = %BtnEditReset

@onready var _btn_attack: TouchIconButton = %BtnAttack
@onready var _btn_dodge: TouchIconButton = %BtnDodge
@onready var _btn_guard_parry: TouchIconButton = %BtnGuardParry
@onready var _btn_skill_swap: TouchIconButton = %BtnSkillSwap
@onready var _btn_heal: TouchIconButton = %BtnHeal
@onready var _btn_knife_resin: TouchIconButton = %BtnKnifeResin
@onready var _btn_use: TouchIconButton = %BtnUse
@onready var _joy_pad: Control = %JoystickArea


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UITheme.style_panel(_edit_bar, UITheme.CRIMSON, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_edit_done)
	UITheme.style_ice_button(_btn_edit_reset)
	_edit_bar.visible = false

	for b: TouchIconButton in _all_action_buttons():
		_default_positions[b.name] = b.position

	_btn_edit_done.pressed.connect(exit_layout_edit_mode)
	_btn_edit_reset.pressed.connect(func() -> void: SettingsManager.reset_touch_positions())
	_joy_pad.draw.connect(_draw_joystick)
	SettingsManager.settings_changed.connect(refresh_visibility)
	GameState.state_changed.connect(_refresh_badges)
	_refresh_badges()
	refresh_visibility()


func set_interact_hint(hint: String) -> void:
	_interact_available = (hint != "")
	if is_instance_valid(_btn_use):
		_btn_use.visible = edit_mode or _interact_available


func set_flask_count(count: int) -> void:
	if is_instance_valid(_btn_heal):
		_btn_heal.set_badge(str(maxi(count, 0)))


func _refresh_badges() -> void:
	if is_instance_valid(_btn_heal):
		_btn_heal.set_badge(str(GameState.get_max_flasks()))
	if is_instance_valid(_btn_knife_resin):
		_btn_knife_resin.set_badge(str(GameState.knife_count))


func _all_action_buttons() -> Array[TouchIconButton]:
	return [_btn_attack, _btn_dodge, _btn_guard_parry, _btn_skill_swap, _btn_heal, _btn_knife_resin, _btn_use]


func enter_layout_edit_mode() -> void:
	edit_mode = true
	_clear_all_active_touches()
	_dragging_btn = null
	_drag_touch_index = -1
	_edit_bar.visible = true
	_root_control.visible = true
	_btn_use.visible = true
	get_tree().paused = true


func exit_layout_edit_mode() -> void:
	edit_mode = false
	_dragging_btn = null
	_drag_touch_index = -1
	_edit_bar.visible = false
	_btn_use.visible = _interact_available
	get_tree().paused = false
	refresh_visibility()
	layout_edit_closed.emit()


func refresh_visibility() -> void:
	_root_control.visible = edit_mode or GameState.is_mobile_controls_enabled()
	_root_control.modulate = Color(1.0, 1.0, 1.0, SettingsManager.mobile_opacity)
	_btn_use.visible = edit_mode or _interact_available
	var sc: float = SettingsManager.mobile_button_scale
	_action_cluster.pivot_offset = _action_cluster.size
	_action_cluster.scale = Vector2(sc, sc)
	for b: TouchIconButton in _all_action_buttons():
		if SettingsManager.custom_touch_positions.has(b.name):
			b.position = SettingsManager.custom_touch_positions[b.name]
		elif _default_positions.has(b.name):
			b.position = _default_positions[b.name]
	if not _root_control.visible:
		_clear_all_active_touches()
		_joy_touch_index = -1
		move_vector_changed.emit(Vector2.ZERO)


func _clear_all_active_touches() -> void:
	for tid: int in _active_touches.keys():
		var info: Dictionary = _active_touches[tid]
		var btn: TouchIconButton = info["btn"] as TouchIconButton
		if is_instance_valid(btn):
			btn.set_visual_state(false, 0.0)
	_active_touches.clear()
	guard_changed.emit(false)


func _process(delta: float) -> void:
	if edit_mode or not _root_control.visible or _active_touches.is_empty():
		return
	for tid: int in _active_touches.keys():
		var info: Dictionary = _active_touches[tid]
		var btn: TouchIconButton = info["btn"] as TouchIconButton
		var elapsed: float = float(info["elapsed"]) + delta
		info["elapsed"] = elapsed

		if btn == _btn_attack and not bool(info["hold_fired"]):
			var prog: float = clampf(elapsed / HOLD_HEAVY_SEC, 0.0, 1.0)
			btn.set_visual_state(true, prog)
			if elapsed >= HOLD_HEAVY_SEC:
				info["hold_fired"] = true
				SettingsManager.trigger_haptic(20)
				action_pressed.emit(&"attack_heavy")
		elif btn == _btn_skill_swap and not bool(info["hold_fired"]):
			var prog2: float = clampf(elapsed / HOLD_ALT_SEC, 0.0, 1.0)
			btn.set_visual_state(true, prog2)
			if elapsed >= HOLD_ALT_SEC:
				info["hold_fired"] = true
				SettingsManager.trigger_haptic(20)
				action_pressed.emit(&"swap_weapon")
		elif btn == _btn_heal and not bool(info["hold_fired"]):
			var prog3: float = clampf(elapsed / HOLD_ALT_SEC, 0.0, 1.0)
			btn.set_visual_state(true, prog3)
			if elapsed >= HOLD_ALT_SEC:
				info["hold_fired"] = true
				SettingsManager.trigger_haptic(20)
				action_pressed.emit(&"use_physick")
		elif btn == _btn_knife_resin and not bool(info["hold_fired"]):
			var prog4: float = clampf(elapsed / HOLD_ALT_SEC, 0.0, 1.0)
			btn.set_visual_state(true, prog4)
			if elapsed >= HOLD_ALT_SEC:
				info["hold_fired"] = true
				SettingsManager.trigger_haptic(20)
				action_pressed.emit(&"use_resin")
				_refresh_badges()


func _input(event: InputEvent) -> void:
	if edit_mode:
		_handle_layout_drag(event)
		return

	if event.is_action_pressed(&"toggle_mobile_hud"):
		SettingsManager.cycle_mobile_hud_mode()
		return

	if not _root_control.visible or get_tree().paused:
		return

	# Native Multi-Touch handling (allows simultaneous Left Joystick + Right Action Buttons!)
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			# 1. Check action icon buttons first
			var hit_btn: TouchIconButton = _find_button_at(touch.position)
			if hit_btn != null:
				_begin_action_touch(touch.index, hit_btn)
				get_viewport().set_input_as_handled()
				return
			# 2. Check left virtual joystick area
			var pad_rect: Rect2 = _joy_pad.get_global_rect()
			if _joy_touch_index == -1 and pad_rect.has_point(touch.position):
				_joy_touch_index = touch.index
				_joy_center = touch.position - pad_rect.position
				_joy_knob = _joy_center
				_joy_pad.queue_redraw()
				get_viewport().set_input_as_handled()
				return
		else:
			if _active_touches.has(touch.index):
				_end_action_touch(touch.index)
				get_viewport().set_input_as_handled()
				return
			if touch.index == _joy_touch_index:
				_joy_touch_index = -1
				_joy_knob = _joy_center
				move_vector_changed.emit(Vector2.ZERO)
				_joy_pad.queue_redraw()
				get_viewport().set_input_as_handled()
				return
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_touch_index:
			var pad_rect: Rect2 = _joy_pad.get_global_rect()
			var local_pos: Vector2 = drag.position - pad_rect.position
			var offset: Vector2 = (local_pos - _joy_center).limit_length(JOYSTICK_RADIUS)
			_joy_knob = _joy_center + offset
			move_vector_changed.emit(offset / JOYSTICK_RADIUS)
			_joy_pad.queue_redraw()
			get_viewport().set_input_as_handled()
			return
	# PC Mouse fallback for testing Mobile HUD on desktop (strictly ignores Android touch-emulated mouse!)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit_btn: TouchIconButton = _find_button_at(mb.position)
				if hit_btn != null:
					_begin_action_touch(MOUSE_TOUCH_ID, hit_btn)
					get_viewport().set_input_as_handled()
			elif _active_touches.has(MOUSE_TOUCH_ID):
				_end_action_touch(MOUSE_TOUCH_ID)
				get_viewport().set_input_as_handled()


func _find_button_at(global_pos: Vector2) -> TouchIconButton:
	for b: TouchIconButton in _all_action_buttons():
		if b.visible and b.get_global_rect().grow(5.0).has_point(global_pos):
			return b
	return null


func _begin_action_touch(touch_id: int, btn: TouchIconButton) -> void:
	_active_touches[touch_id] = {"btn": btn, "elapsed": 0.0, "hold_fired": false}
	btn.set_visual_state(true, 0.0)

	# Zero-latency instant actions (Dodge, Parry+Guard, Interact)
	if btn == _btn_dodge:
		_active_touches[touch_id]["hold_fired"] = true
		action_pressed.emit(&"dodge")
	elif btn == _btn_guard_parry:
		# Sekiro/Lies of P feel: instant Parry on tap + continuous Guard/Block while held!
		_active_touches[touch_id]["hold_fired"] = true
		action_pressed.emit(&"parry")
		guard_changed.emit(true)
	elif btn == _btn_use:
		_active_touches[touch_id]["hold_fired"] = true
		action_pressed.emit(&"interact")


func _end_action_touch(touch_id: int) -> void:
	var info: Dictionary = _active_touches[touch_id]
	var btn: TouchIconButton = info["btn"] as TouchIconButton
	var hold_fired: bool = bool(info["hold_fired"])
	_active_touches.erase(touch_id)
	if is_instance_valid(btn):
		btn.set_visual_state(false, 0.0)

	if btn == _btn_guard_parry:
		guard_changed.emit(false)
		return

	if hold_fired:
		return

	# Quick Tap actions for consolidated Tap/Hold buttons
	if btn == _btn_attack:
		action_pressed.emit(&"attack_light")
	elif btn == _btn_skill_swap:
		action_pressed.emit(&"weapon_skill")
	elif btn == _btn_heal:
		action_pressed.emit(&"heal")
	elif btn == _btn_knife_resin:
		action_pressed.emit(&"throw_knife")
		_refresh_badges()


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
	for b: TouchIconButton in _all_action_buttons():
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
	_joy_pad.draw_circle(center, JOYSTICK_RADIUS, Color(0.05, 0.048, 0.058, 0.60))
	_joy_pad.draw_arc(center, JOYSTICK_RADIUS, 0.0, TAU, 28, Color(0.42, 0.54, 0.70, 0.78), 2.0)
	_joy_pad.draw_circle(knob, 15.0, Color(0.62, 0.14, 0.18, 0.90))
	_joy_pad.draw_arc(knob, 15.0, 0.0, TAU, 20, Color(0.90, 0.87, 0.81, 0.92), 1.6)
