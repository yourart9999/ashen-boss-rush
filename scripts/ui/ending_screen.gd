class_name EndingScreen
extends CanvasLayer
## Dramatic Dark Medieval Epilogue overlay for Ending A, Ending B, and Ending C (True Ending),
## with full journey stats and Start NG+ / Continue Exploring choices.

signal ng_plus_requested
signal continue_exploring_requested

@onready var _panel: PanelContainer = %Panel
@onready var _title_label: Label = %TitleLabel
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _story_label: Label = %StoryLabel
@onready var _stats_label: Label = %StatsLabel
@onready var _btn_ng_plus: Button = %BtnNgPlus
@onready var _btn_continue: Button = %BtnContinue


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UITheme.style_panel(_panel, UITheme.CRIMSON_BRIGHT, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_ng_plus)
	UITheme.style_ice_button(_btn_continue)
	_btn_ng_plus.pressed.connect(_on_ng_plus)
	_btn_continue.pressed.connect(_on_continue)


func show_ending(ending_id: StringName) -> void:
	GameState.complete_ending(ending_id)
	var ed: Dictionary = NarrativeData.ENDINGS.get(ending_id, NarrativeData.ENDINGS[&"ending_a"])
	_title_label.text = "†  %s  †" % str(ed["title"])
	_subtitle_label.text = str(ed["subtitle"])
	var lines: Array = ed.get("lines", [])
	_story_label.text = "\n\n".join(lines)

	var mins: int = int(floorf(GameState.playtime_sec / 60.0))
	var secs: int = int(fmod(GameState.playtime_sec, 60.0))
	_stats_label.text = "เลเวล: %d | ระดับโลก: NG+%d | เศษมงกุฎ: %d/4 | ฉากจบที่ปลดแล้ว: %d/3 | ตายทั้งหมด: %d ครั้ง | เวลาเล่น: %02d:%02d" % [
		GameState.level,
		GameState.ng_plus_level,
		GameState.crown_shards.size(),
		GameState.unlocked_endings.size(),
		GameState.total_deaths,
		mins,
		secs,
	]
	_btn_ng_plus.text = "† เริ่มการเดินทางใหม่ NG+%d (รีเซ็ตโลก เก็บอาวุธ/เลเวลทั้งหมด)" % mini(GameState.ng_plus_level + 1, CombatMath.MAX_NG_PLUS)
	AudioManager.play_sfx(&"victory")
	AudioManager.play_bgm(&"sanctuary")
	visible = true
	get_tree().paused = true


func _on_ng_plus() -> void:
	visible = false
	get_tree().paused = false
	GameState.start_new_game_plus_world()
	ng_plus_requested.emit()


func _on_continue() -> void:
	visible = false
	get_tree().paused = false
	continue_exploring_requested.emit()
