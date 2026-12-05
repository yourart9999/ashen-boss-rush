extends Node
## Persistent user settings: BGM/SFX Volume, Screen Shake, Haptics, Mobile HUD Mode/Scale/Opacity/Custom Layout, PC Key Rebinding, Parry Assist, Lock-On, Placeholders.

signal settings_changed
signal touch_layout_edit_requested

const SETTINGS_PATH: String = "user://ashen_settings.cfg"

enum MobileHudMode {
	AUTO,
	FORCE_ON,
	FORCE_OFF,
}

const REBINDABLE_ACTIONS: Array[StringName] = [
	&"interact",
	&"open_map",
	&"open_codex",
	&"dodge",
	&"parry",
	&"guard",
	&"weapon_skill",
	&"swap_weapon",
	&"heal",
	&"use_physick",
	&"use_resin",
	&"throw_knife",
	&"lock_on",
]

var sfx_volume: float = 0.85
var bgm_volume: float = 0.60
var screen_shake_enabled: bool = true
var haptics_enabled: bool = true
var mobile_hud_mode: MobileHudMode = MobileHudMode.AUTO
var mobile_button_scale: float = 1.0
var mobile_opacity: float = 0.78
var friendly_parry_window: bool = false
var auto_lock_on: bool = true
var bloodstain_drop_enabled: bool = true
var show_placeholder_labels: bool = true

## Key: action StringName -> physical_keycode int
var custom_keybinds: Dictionary[StringName, int] = {}
## Key: button node name String -> Vector2 local position inside ActionCluster
var custom_touch_positions: Dictionary[String, Vector2] = {}

var _default_keycodes: Dictionary[StringName, int] = {}


func _ready() -> void:
	_capture_default_keybinds()
	load_settings()
	_apply_all_keybinds()


func _capture_default_keybinds() -> void:
	for act: StringName in REBINDABLE_ACTIONS:
		if not InputMap.has_action(act):
			continue
		for ev: InputEvent in InputMap.action_get_events(act):
			if ev is InputEventKey:
				_default_keycodes[act] = (ev as InputEventKey).physical_keycode
				break


func trigger_haptic(duration_ms: int = 30) -> void:
	if haptics_enabled and (OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()):
		Input.vibrate_handheld(duration_ms)


func is_mobile_hud_visible() -> bool:
	match mobile_hud_mode:
		MobileHudMode.FORCE_ON:
			return true
		MobileHudMode.FORCE_OFF:
			return false
		_:
			return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")


func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	save_settings()
	settings_changed.emit()


func set_bgm_volume(val: float) -> void:
	bgm_volume = clampf(val, 0.0, 1.0)
	save_settings()
	settings_changed.emit()


func set_screen_shake(enabled: bool) -> void:
	screen_shake_enabled = enabled
	save_settings()
	settings_changed.emit()


func set_haptics(enabled: bool) -> void:
	haptics_enabled = enabled
	save_settings()
	settings_changed.emit()


func cycle_mobile_hud_mode() -> void:
	mobile_hud_mode = ((int(mobile_hud_mode) + 1) % 3) as MobileHudMode
	save_settings()
	settings_changed.emit()


func set_mobile_button_scale(val: float) -> void:
	mobile_button_scale = clampf(val, 0.75, 1.35)
	save_settings()
	settings_changed.emit()


func set_mobile_opacity(val: float) -> void:
	mobile_opacity = clampf(val, 0.35, 1.0)
	save_settings()
	settings_changed.emit()


func set_touch_button_position(btn_name: String, pos: Vector2) -> void:
	custom_touch_positions[btn_name] = pos
	save_settings()
	settings_changed.emit()


func reset_touch_positions() -> void:
	custom_touch_positions.clear()
	save_settings()
	settings_changed.emit()


func set_friendly_parry(enabled: bool) -> void:
	friendly_parry_window = enabled
	save_settings()
	settings_changed.emit()


func set_auto_lock_on(enabled: bool) -> void:
	auto_lock_on = enabled
	save_settings()
	settings_changed.emit()


func set_bloodstain_drop(enabled: bool) -> void:
	bloodstain_drop_enabled = enabled
	save_settings()
	settings_changed.emit()


func set_placeholder_labels(enabled: bool) -> void:
	show_placeholder_labels = enabled
	save_settings()
	settings_changed.emit()


func rebind_action_key(action_name: StringName, physical_keycode: int) -> void:
	if not InputMap.has_action(action_name):
		return
	custom_keybinds[action_name] = physical_keycode
	_apply_action_keybind(action_name, physical_keycode)
	save_settings()
	settings_changed.emit()


func reset_all_keybinds() -> void:
	custom_keybinds.clear()
	for act: StringName in _default_keycodes.keys():
		_apply_action_keybind(act, int(_default_keycodes[act]))
	save_settings()
	settings_changed.emit()


func get_action_key_label(action_name: StringName) -> String:
	if custom_keybinds.has(action_name):
		return OS.get_keycode_string(custom_keybinds[action_name] as Key)
	if _default_keycodes.has(action_name):
		return OS.get_keycode_string(_default_keycodes[action_name] as Key)
	return "?"


func _apply_all_keybinds() -> void:
	for act: StringName in custom_keybinds.keys():
		_apply_action_keybind(act, int(custom_keybinds[act]))


func _apply_action_keybind(action_name: StringName, physical_keycode: int) -> void:
	if not InputMap.has_action(action_name):
		return
	var kept_non_keys: Array[InputEvent] = []
	for ev: InputEvent in InputMap.action_get_events(action_name):
		if not (ev is InputEventKey):
			kept_non_keys.append(ev)
	InputMap.action_erase_events(action_name)
	var key_ev := InputEventKey.new()
	key_ev.physical_keycode = physical_keycode as Key
	InputMap.action_add_event(action_name, key_ev)
	for other: InputEvent in kept_non_keys:
		InputMap.action_add_event(action_name, other)


func mobile_mode_label() -> String:
	match mobile_hud_mode:
		MobileHudMode.FORCE_ON:
			return "เปิดตลอด (ON)"
		MobileHudMode.FORCE_OFF:
			return "ปิดตลอด (OFF)"
		_:
			return "อัตโนมัติ (AUTO)"


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("audio", "bgm_volume", bgm_volume)
	cfg.set_value("gameplay", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("gameplay", "haptics_enabled", haptics_enabled)
	cfg.set_value("gameplay", "friendly_parry_window", friendly_parry_window)
	cfg.set_value("gameplay", "auto_lock_on", auto_lock_on)
	cfg.set_value("gameplay", "bloodstain_drop_enabled", bloodstain_drop_enabled)
	cfg.set_value("mobile", "mobile_hud_mode", int(mobile_hud_mode))
	cfg.set_value("mobile", "mobile_button_scale", mobile_button_scale)
	cfg.set_value("mobile", "mobile_opacity", mobile_opacity)
	cfg.set_value("dev", "show_placeholder_labels", show_placeholder_labels)

	for act: StringName in custom_keybinds.keys():
		cfg.set_value("keybinds", String(act), int(custom_keybinds[act]))
	for btn_name: String in custom_touch_positions.keys():
		var p: Vector2 = custom_touch_positions[btn_name]
		cfg.set_value("touch_layout", btn_name, [p.x, p.y])

	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
	bgm_volume = clampf(float(cfg.get_value("audio", "bgm_volume", 0.60)), 0.0, 1.0)
	screen_shake_enabled = bool(cfg.get_value("gameplay", "screen_shake_enabled", true))
	haptics_enabled = bool(cfg.get_value("gameplay", "haptics_enabled", true))
	friendly_parry_window = bool(cfg.get_value("gameplay", "friendly_parry_window", false))
	auto_lock_on = bool(cfg.get_value("gameplay", "auto_lock_on", true))
	bloodstain_drop_enabled = bool(cfg.get_value("gameplay", "bloodstain_drop_enabled", true))
	var m_mode: int = clampi(int(cfg.get_value("mobile", "mobile_hud_mode", 0)), 0, 2)
	mobile_hud_mode = m_mode as MobileHudMode
	mobile_button_scale = clampf(float(cfg.get_value("mobile", "mobile_button_scale", 1.0)), 0.75, 1.35)
	mobile_opacity = clampf(float(cfg.get_value("mobile", "mobile_opacity", 0.78)), 0.35, 1.0)
	show_placeholder_labels = bool(cfg.get_value("dev", "show_placeholder_labels", true))

	custom_keybinds.clear()
	if cfg.has_section("keybinds"):
		for k: String in cfg.get_section_keys("keybinds"):
			custom_keybinds[StringName(k)] = int(cfg.get_value("keybinds", k, 0))

	custom_touch_positions.clear()
	if cfg.has_section("touch_layout"):
		for b: String in cfg.get_section_keys("touch_layout"):
			var arr: Variant = cfg.get_value("touch_layout", b, [])
			if arr is Array and (arr as Array).size() == 2:
				custom_touch_positions[b] = Vector2(float(arr[0]), float(arr[1]))
