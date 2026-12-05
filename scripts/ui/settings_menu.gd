class_name SettingsMenu
extends CanvasLayer
## Dark Medieval Settings Overlay: BGM/SFX Volume, Screen Shake, Haptics, Mobile HUD Mode/Scale/Opacity/Custom Layout, and PC Key Rebinding.

signal closed

const ACTION_LABELS: Dictionary[StringName, String] = {
	&"interact": "สำรวจ / คุย NPC / กองไฟ (Interact)",
	&"open_map": "เปิดแผนที่โลก (World Map)",
	&"open_codex": "เปิดเควสต์/ตำนาน (Codex)",
	&"dodge": "กลิ้งหลบ (Dodge)",
	&"parry": "แพร์รี่ (Parry)",
	&"guard": "กันโล่ (Guard/Block)",
	&"weapon_skill": "สกิลอาวุธ (Skill)",
	&"swap_weapon": "สลับอาวุธ (Swap)",
	&"heal": "ดื่มขวดยา (Flask)",
	&"use_physick": "ขวดยาผสม (Physick)",
	&"use_resin": "หินเคลือบดาบ (Resin)",
	&"throw_knife": "ปามีด (Knife)",
	&"lock_on": "ล็อกเป้า (Lock-On)",
}

var _listening_action: StringName = &""

@onready var _center_panel: PanelContainer = %CenterPanel
@onready var _bgm_slider: HSlider = %BgmSlider
@onready var _bgm_value: Label = %BgmValue
@onready var _volume_slider: HSlider = %VolumeSlider
@onready var _volume_value: Label = %VolumeValue
@onready var _btn_shake: Button = %BtnShake
@onready var _btn_haptics: Button = %BtnHaptics
@onready var _btn_mobile_mode: Button = %BtnMobileMode
@onready var _scale_slider: HSlider = %ScaleSlider
@onready var _scale_value: Label = %ScaleValue
@onready var _opacity_slider: HSlider = %OpacitySlider
@onready var _opacity_value: Label = %OpacityValue
@onready var _btn_edit_touch: Button = %BtnEditTouch
@onready var _btn_reset_touch: Button = %BtnResetTouch
@onready var _btn_parry_assist: Button = %BtnParryAssist
@onready var _btn_lock_on: Button = %BtnLockOn
@onready var _btn_bloodstain: Button = %BtnBloodstain
@onready var _btn_placeholders: Button = %BtnPlaceholders
@onready var _keybinds_box: VBoxContainer = %KeybindsBox
@onready var _btn_reset_keys: Button = %BtnResetKeys
@onready var _btn_close: Button = %BtnClose


func _ready() -> void:
	visible = false
	UITheme.style_panel(_center_panel, UITheme.STEEL_BORDER, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_close)
	UITheme.style_ice_button(_btn_edit_touch)
	_bgm_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_bgm_volume(v / 100.0))
	_volume_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_sfx_volume(v / 100.0))
	_btn_shake.pressed.connect(func() -> void: SettingsManager.set_screen_shake(not SettingsManager.screen_shake_enabled))
	_btn_haptics.pressed.connect(func() -> void: SettingsManager.set_haptics(not SettingsManager.haptics_enabled))
	_btn_mobile_mode.pressed.connect(func() -> void: SettingsManager.cycle_mobile_hud_mode())
	_scale_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_mobile_button_scale(v / 100.0))
	_opacity_slider.value_changed.connect(func(v: float) -> void: SettingsManager.set_mobile_opacity(v / 100.0))
	_btn_edit_touch.pressed.connect(_on_edit_touch_pressed)
	_btn_reset_touch.pressed.connect(func() -> void: SettingsManager.reset_touch_positions())
	_btn_parry_assist.pressed.connect(func() -> void: SettingsManager.set_friendly_parry(not SettingsManager.friendly_parry_window))
	_btn_lock_on.pressed.connect(func() -> void: SettingsManager.set_auto_lock_on(not SettingsManager.auto_lock_on))
	_btn_bloodstain.pressed.connect(func() -> void: SettingsManager.set_bloodstain_drop(not SettingsManager.bloodstain_drop_enabled))
	_btn_placeholders.pressed.connect(func() -> void: SettingsManager.set_placeholder_labels(not SettingsManager.show_placeholder_labels))
	_btn_reset_keys.pressed.connect(func() -> void: SettingsManager.reset_all_keybinds())
	_btn_close.pressed.connect(close_menu)
	SettingsManager.settings_changed.connect(_sync_ui)
	_sync_ui()


func open_menu() -> void:
	_listening_action = &""
	_sync_ui()
	visible = true


func close_menu() -> void:
	_listening_action = &""
	visible = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible or _listening_action == &"":
		return
	if event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo:
			get_viewport().set_input_as_handled()
			if kev.physical_keycode != KEY_ESCAPE:
				SettingsManager.rebind_action_key(_listening_action, int(kev.physical_keycode))
			_listening_action = &""
			_rebuild_keybinds()


func _on_edit_touch_pressed() -> void:
	if SettingsManager.mobile_hud_mode == SettingsManager.MobileHudMode.FORCE_OFF:
		SettingsManager.mobile_hud_mode = SettingsManager.MobileHudMode.FORCE_ON
		SettingsManager.save_settings()
		SettingsManager.settings_changed.emit()
	close_menu()
	SettingsManager.touch_layout_edit_requested.emit()


func _sync_ui() -> void:
	_bgm_slider.set_value_no_signal(SettingsManager.bgm_volume * 100.0)
	_bgm_value.text = "%d%%" % int(roundf(SettingsManager.bgm_volume * 100.0))
	_volume_slider.set_value_no_signal(SettingsManager.sfx_volume * 100.0)
	_volume_value.text = "%d%%" % int(roundf(SettingsManager.sfx_volume * 100.0))
	_btn_shake.text = "สั่นหน้าจอ (Screen Shake): %s" % ("เปิด" if SettingsManager.screen_shake_enabled else "ปิด")
	_btn_haptics.text = "สั่นมือถือ (Haptics): %s" % ("เปิด" if SettingsManager.haptics_enabled else "ปิด")
	_btn_mobile_mode.text = "ปุ่มสัมผัสมือถือ (Mobile HUD): %s" % SettingsManager.mobile_mode_label()
	_scale_slider.set_value_no_signal(SettingsManager.mobile_button_scale * 100.0)
	_scale_value.text = "%d%%" % int(roundf(SettingsManager.mobile_button_scale * 100.0))
	_opacity_slider.set_value_no_signal(SettingsManager.mobile_opacity * 100.0)
	_opacity_value.text = "%d%%" % int(roundf(SettingsManager.mobile_opacity * 100.0))
	_btn_parry_assist.text = "ช่วงเวลาแพร์รี่ (Parry Window): %s" % ("กว้าง/เป็นมิตร" if SettingsManager.friendly_parry_window else "มาตรฐาน Souls")
	_btn_lock_on.text = "ล็อกเป้าศัตรูอัตโนมัติ (Lock-On): %s" % ("เปิด" if SettingsManager.auto_lock_on else "ปิด")
	_btn_bloodstain.text = "ตายแล้ว EXP ตก (Bloodstain): %s" % ("เปิด (Souls แท้)" if SettingsManager.bloodstain_drop_enabled else "ปิด (โหมดชิลล์)")
	_btn_placeholders.text = "ป้าย Placeholder (กล่องขนาด/สถานะ): %s" % ("เปิด" if SettingsManager.show_placeholder_labels else "ปิด")
	var cur_name: String = get_tree().current_scene.name if get_tree().current_scene != null else ""
	var in_play: bool = cur_name in ["BossArena", "WorldExplorer"]
	_btn_edit_touch.disabled = not in_play
	_btn_edit_touch.text = "ลากจัดตำแหน่งปุ่มมือถือ" if in_play else "ลากปุ่มมือถือ (เปิดจาก Pause ในเกม)"
	_rebuild_keybinds()


func _rebuild_keybinds() -> void:
	for child: Node in _keybinds_box.get_children():
		child.queue_free()

	for act: StringName in SettingsManager.REBINDABLE_ACTIONS:
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = ACTION_LABELS.get(act, String(act))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(115, 0)
		if _listening_action == act:
			btn.text = "กดปุ่มใหม่..."
			UITheme.style_crimson_button(btn)
		else:
			btn.text = "[ %s ]" % SettingsManager.get_action_key_label(act)
		btn.pressed.connect(_on_start_rebind.bind(act))
		row.add_child(lbl)
		row.add_child(btn)
		_keybinds_box.add_child(row)


func _on_start_rebind(act: StringName) -> void:
	_listening_action = act
	_rebuild_keybinds()
