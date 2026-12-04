extends Node
## Persistent user settings (Audio, Screen Shake, Mobile HUD scale/mode, Parry Assist, Lock-On, Placeholders).

signal settings_changed

const SETTINGS_PATH: String = "user://ashen_settings.cfg"

enum MobileHudMode {
	AUTO,
	FORCE_ON,
	FORCE_OFF,
}

var sfx_volume: float = 0.85
var screen_shake_enabled: bool = true
var haptics_enabled: bool = true
var mobile_hud_mode: MobileHudMode = MobileHudMode.AUTO
var mobile_button_scale: float = 1.0
var friendly_parry_window: bool = false
var auto_lock_on: bool = true
var show_placeholder_labels: bool = true


func _ready() -> void:
	load_settings()
	_apply_audio()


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
	_apply_audio()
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


func set_friendly_parry(enabled: bool) -> void:
	friendly_parry_window = enabled
	save_settings()
	settings_changed.emit()


func set_auto_lock_on(enabled: bool) -> void:
	auto_lock_on = enabled
	save_settings()
	settings_changed.emit()


func set_placeholder_labels(enabled: bool) -> void:
	show_placeholder_labels = enabled
	save_settings()
	settings_changed.emit()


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
	cfg.set_value("gameplay", "screen_shake_enabled", screen_shake_enabled)
	cfg.set_value("gameplay", "haptics_enabled", haptics_enabled)
	cfg.set_value("gameplay", "friendly_parry_window", friendly_parry_window)
	cfg.set_value("gameplay", "auto_lock_on", auto_lock_on)
	cfg.set_value("mobile", "mobile_hud_mode", int(mobile_hud_mode))
	cfg.set_value("mobile", "mobile_button_scale", mobile_button_scale)
	cfg.set_value("dev", "show_placeholder_labels", show_placeholder_labels)
	cfg.save(SETTINGS_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
	screen_shake_enabled = bool(cfg.get_value("gameplay", "screen_shake_enabled", true))
	haptics_enabled = bool(cfg.get_value("gameplay", "haptics_enabled", true))
	friendly_parry_window = bool(cfg.get_value("gameplay", "friendly_parry_window", false))
	auto_lock_on = bool(cfg.get_value("gameplay", "auto_lock_on", true))
	var m_mode: int = clampi(int(cfg.get_value("mobile", "mobile_hud_mode", 0)), 0, 2)
	mobile_hud_mode = m_mode as MobileHudMode
	mobile_button_scale = clampf(float(cfg.get_value("mobile", "mobile_button_scale", 1.0)), 0.75, 1.35)
	show_placeholder_labels = bool(cfg.get_value("dev", "show_placeholder_labels", true))


func _apply_audio() -> void:
	var master_idx: int = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, sfx_volume <= 0.01)
		if sfx_volume > 0.01:
			AudioServer.set_bus_volume_db(master_idx, linear_to_db(sfx_volume))
