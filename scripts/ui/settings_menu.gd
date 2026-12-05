class_name SettingsMenu
extends CanvasLayer
## Reusable Settings overlay (Audio, Screen Shake, Mobile HUD Mode & Scale, Parry Assist, Auto Lock-On, Placeholder Labels).

signal closed

@onready var _center_panel: PanelContainer = %CenterPanel
@onready var _volume_slider: HSlider = %VolumeSlider
@onready var _volume_value: Label = %VolumeValue
@onready var _btn_shake: Button = %BtnShake
@onready var _btn_haptics: Button = %BtnHaptics
@onready var _btn_mobile_mode: Button = %BtnMobileMode
@onready var _scale_slider: HSlider = %ScaleSlider
@onready var _scale_value: Label = %ScaleValue
@onready var _btn_parry_assist: Button = %BtnParryAssist
@onready var _btn_lock_on: Button = %BtnLockOn
@onready var _btn_placeholders: Button = %BtnPlaceholders
@onready var _btn_close: Button = %BtnClose


func _ready() -> void:
	visible = false
	UITheme.style_panel(_center_panel, UITheme.ICE_BLUE, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_close)
	_volume_slider.value_changed.connect(_on_volume_changed)
	_btn_shake.pressed.connect(func() -> void: SettingsManager.set_screen_shake(not SettingsManager.screen_shake_enabled))
	_btn_haptics.pressed.connect(func() -> void: SettingsManager.set_haptics(not SettingsManager.haptics_enabled))
	_btn_mobile_mode.pressed.connect(func() -> void: SettingsManager.cycle_mobile_hud_mode())
	_scale_slider.value_changed.connect(_on_scale_changed)
	_btn_parry_assist.pressed.connect(func() -> void: SettingsManager.set_friendly_parry(not SettingsManager.friendly_parry_window))
	_btn_lock_on.pressed.connect(func() -> void: SettingsManager.set_auto_lock_on(not SettingsManager.auto_lock_on))
	_btn_placeholders.pressed.connect(func() -> void: SettingsManager.set_placeholder_labels(not SettingsManager.show_placeholder_labels))
	_btn_close.pressed.connect(close_menu)
	SettingsManager.settings_changed.connect(_sync_ui)
	_sync_ui()


func open_menu() -> void:
	_sync_ui()
	visible = true


func close_menu() -> void:
	visible = false
	closed.emit()


func _sync_ui() -> void:
	_volume_slider.set_value_no_signal(SettingsManager.sfx_volume * 100.0)
	_volume_value.text = "%d%%" % int(roundf(SettingsManager.sfx_volume * 100.0))
	_btn_shake.text = "สั่นหน้าจอ (Screen Shake): %s" % ("เปิด" if SettingsManager.screen_shake_enabled else "ปิด")
	_btn_haptics.text = "สั่นมือถือ (Haptics): %s" % ("เปิด" if SettingsManager.haptics_enabled else "ปิด")
	_btn_mobile_mode.text = "ปุ่มสัมผัสมือถือ (Mobile HUD): %s" % SettingsManager.mobile_mode_label()
	_scale_slider.set_value_no_signal(SettingsManager.mobile_button_scale * 100.0)
	_scale_value.text = "%d%%" % int(roundf(SettingsManager.mobile_button_scale * 100.0))
	_btn_parry_assist.text = "ช่วงเวลาแพร์รี่ (Parry Window): %s" % ("กว้าง/เป็นมิตร" if SettingsManager.friendly_parry_window else "มาตรฐาน Souls")
	_btn_lock_on.text = "ล็อกเป้าบอสอัตโนมัติ (Lock-On): %s" % ("เปิด" if SettingsManager.auto_lock_on else "ปิด")
	_btn_placeholders.text = "ป้าย Placeholder (กล่องขนาด/สถานะ): %s" % ("เปิด" if SettingsManager.show_placeholder_labels else "ปิด")


func _on_volume_changed(val: float) -> void:
	SettingsManager.set_sfx_volume(val / 100.0)


func _on_scale_changed(val: float) -> void:
	SettingsManager.set_mobile_button_scale(val / 100.0)
