extends Control
## Main Title Screen: Continue, New Game (with double-click confirm), Settings, and Quit.

var _confirm_reset: bool = false

@onready var _status_panel: PanelContainer = %StatusPanel
@onready var _status_label: Label = %StatusLabel
@onready var _btn_continue: Button = %BtnContinue
@onready var _btn_new_game: Button = %BtnNewGame
@onready var _btn_settings: Button = %BtnSettings
@onready var _btn_quit: Button = %BtnQuit
@onready var _settings_menu: SettingsMenu = %SettingsMenu


func _ready() -> void:
	UITheme.style_panel(_status_panel, UITheme.STEEL_BORDER, Color(0.05, 0.06, 0.10, 0.85))
	UITheme.style_crimson_button(_btn_continue)
	UITheme.style_ice_button(_btn_settings)
	_btn_continue.pressed.connect(_on_continue)
	_btn_new_game.pressed.connect(_on_new_game)
	_btn_settings.pressed.connect(func() -> void: _settings_menu.open_menu())
	_btn_quit.pressed.connect(func() -> void: get_tree().quit())
	_btn_quit.visible = not OS.has_feature("mobile") and not OS.has_feature("web")
	_refresh_ui()


func _refresh_ui() -> void:
	if GameState.has_save_file():
		_btn_continue.visible = true
		_status_label.text = "เซฟปัจจุบัน: LV %d | EXP: %d | Shards: %d | เคลียร์ Boss Rush: %d ครั้ง" % [
			GameState.level,
			GameState.exp_points,
			GameState.upgrade_shards,
			GameState.gauntlet_clears,
		]
	else:
		_btn_continue.visible = false
		_status_label.text = "พร้อมเริ่มต้นการล่าบอส! (รองรับ PC + Mobile | โหมด Greybox Placeholder)"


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
