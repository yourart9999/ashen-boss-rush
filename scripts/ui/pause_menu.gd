class_name PauseMenu
extends CanvasLayer
## In-battle Pause Menu (Esc on PC or Pause button on Mobile).

signal retry_requested
signal hub_requested

@onready var _panel: PanelContainer = %Panel
@onready var _btn_resume: Button = %BtnResume
@onready var _btn_gm_god: Button = %BtnGmGod
@onready var _btn_settings: Button = %BtnSettings
@onready var _btn_retry: Button = %BtnRetry
@onready var _btn_hub: Button = %BtnHub
@onready var _settings_menu: SettingsMenu = %SettingsMenu


func _ready() -> void:
	visible = false
	UITheme.style_panel(_panel, UITheme.CRIMSON, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_resume)
	UITheme.style_ice_button(_btn_settings)
	_btn_resume.pressed.connect(resume_game)
	_btn_gm_god.pressed.connect(_on_toggle_god)
	_btn_settings.pressed.connect(func() -> void: _settings_menu.open_menu())
	_btn_retry.pressed.connect(_on_retry)
	_btn_hub.pressed.connect(_on_hub)
	_sync_gm_button()


func _sync_gm_button() -> void:
	var god_on: bool = GameState.gm_mode and GameState.gm_god_mode
	_btn_gm_god.text = "GM อมตะ (God Mode): %s (F10)" % ("เปิดอยู่" if god_on else "ปิด")
	if god_on:
		UITheme.style_crimson_button(_btn_gm_god)
	else:
		UITheme.style_ice_button(_btn_gm_god)


func _on_toggle_god() -> void:
	GameState.toggle_gm_god_mode()
	_sync_gm_button()


func toggle_pause() -> void:
	if _settings_menu.visible:
		_settings_menu.close_menu()
		return
	if visible:
		resume_game()
	else:
		pause_game()


func pause_game() -> void:
	_sync_gm_button()
	var in_world: bool = get_tree().current_scene != null and get_tree().current_scene.name == "WorldExplorer"
	_btn_retry.text = "กลับไปเกิดที่กองไฟล่าสุด (Return to Bonfire)" if in_world else "เริ่มสู้ใหม่ (Retry)"
	_btn_hub.text = "กลับหน้าเมนูหลัก (Title Screen)" if in_world else "กลับกองไฟ (Hub Camp)"
	visible = true
	get_tree().paused = true


func resume_game() -> void:
	_settings_menu.visible = false
	visible = false
	get_tree().paused = false


func _on_retry() -> void:
	resume_game()
	retry_requested.emit()


func _on_hub() -> void:
	resume_game()
	hub_requested.emit()
