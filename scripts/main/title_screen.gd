extends Control
## Main Title Screen: Continue, New Game (with double-click confirm), Settings, and Quit.

var _confirm_reset: bool = false

@onready var _status_panel: PanelContainer = %StatusPanel
@onready var _status_label: Label = %StatusLabel
@onready var _btn_continue: Button = %BtnContinue
@onready var _btn_new_game: Button = %BtnNewGame
@onready var _btn_gm_start: Button = %BtnGmStart
@onready var _btn_settings: Button = %BtnSettings
@onready var _btn_quit: Button = %BtnQuit
@onready var _settings_menu: SettingsMenu = %SettingsMenu


func _ready() -> void:
	AudioManager.play_bgm(&"hub")
	UITheme.style_panel(_status_panel, UITheme.STEEL_BORDER, Color(0.06, 0.055, 0.068, 0.90))
	UITheme.style_crimson_button(_btn_continue)
	UITheme.style_ice_button(_btn_settings)
	_btn_continue.pressed.connect(_on_continue)
	_btn_new_game.pressed.connect(_on_new_game)
	_btn_gm_start.pressed.connect(_on_toggle_gm)
	_btn_settings.pressed.connect(func() -> void: _settings_menu.open_menu())
	_btn_quit.pressed.connect(func() -> void: get_tree().quit())
	_btn_quit.visible = not OS.has_feature("mobile") and not OS.has_feature("web")
	GameState.state_changed.connect(_refresh_ui)
	_refresh_ui()


func _refresh_ui() -> void:
	if GameState.gm_mode:
		_btn_gm_start.text = "† โหมด GM: เปิดอยู่ (ปลดล็อกทุกอย่าง + อัพ/ตีบวกไม่จำกัด)"
		UITheme.style_crimson_button(_btn_gm_start)
	else:
		_btn_gm_start.text = "โหมด GM: ปิด (กดเพื่อปลดล็อกของทุกอย่าง + อัพ/ตีบวกฟรี)"
		UITheme.style_ice_button(_btn_gm_start)

	if GameState.has_save_file():
		_btn_continue.visible = true
		var gm_txt: String = " | [GM]" if GameState.gm_mode else ""
		_status_label.text = "[%s]  LV %d | EXP: %d | Shards: %d%s" % [
			GameState.equipped_title,
			GameState.level,
			GameState.exp_points,
			GameState.upgrade_shards,
			gm_txt,
		]
	else:
		_btn_continue.visible = false
		_status_label.text = "พร้อมเริ่มต้นการล่าบอส! (PC + Mobile | กดปุ่ม GM ด้านล่างเพื่อปลดล็อกทุกอย่าง)"


func _on_toggle_gm() -> void:
	GameState.set_gm_mode(not GameState.gm_mode)
	_refresh_ui()


func _on_continue() -> void:
	get_tree().change_scene_to_file("res://scenes/main/hub_camp.tscn")


func _on_new_game() -> void:
	if GameState.has_save_file() and not _confirm_reset:
		_confirm_reset = true
		_btn_new_game.text = "กดอีกครั้งเพื่อยืนยันล้างเซฟเดิม (Confirm New Game)"
		_btn_new_game.modulate = Color(1.0, 0.5, 0.45)
		return
	GameState.reset_save_data()
	get_tree().change_scene_to_file("res://scenes/main/hub_camp.tscn")
