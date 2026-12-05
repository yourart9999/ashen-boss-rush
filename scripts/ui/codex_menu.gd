class_name CodexMenu
extends CanvasLayer
## Dark Medieval Codex Overlay: Tab 1 = Bestiary & Loot Tables (#12), Tab 2 = Achievements & Equippable Titles (#15).

signal closed

var _active_tab: StringName = &"bestiary"

@onready var _panel: PanelContainer = %Panel
@onready var _btn_tab_bestiary: Button = %BtnTabBestiary
@onready var _btn_tab_achievements: Button = %BtnTabAchievements
@onready var _btn_close: Button = %BtnClose
@onready var _content_box: VBoxContainer = %ContentBox


func _ready() -> void:
	visible = false
	UITheme.style_panel(_panel, UITheme.CRIMSON, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_close)
	_btn_tab_bestiary.pressed.connect(func() -> void: _switch_tab(&"bestiary"))
	_btn_tab_achievements.pressed.connect(func() -> void: _switch_tab(&"achievements"))
	_btn_close.pressed.connect(close_menu)
	GameState.state_changed.connect(_refresh_if_visible)


func open_menu(default_tab: StringName = &"bestiary") -> void:
	_active_tab = default_tab
	visible = true
	_rebuild_content()


func close_menu() -> void:
	visible = false
	closed.emit()


func _switch_tab(tab: StringName) -> void:
	_active_tab = tab
	_rebuild_content()


func _refresh_if_visible() -> void:
	if visible:
		_rebuild_content()


func _rebuild_content() -> void:
	if _active_tab == &"bestiary":
		UITheme.style_crimson_button(_btn_tab_bestiary)
		UITheme.style_ice_button(_btn_tab_achievements)
	else:
		UITheme.style_ice_button(_btn_tab_bestiary)
		UITheme.style_crimson_button(_btn_tab_achievements)

	for child: Node in _content_box.get_children():
		child.queue_free()

	if _active_tab == &"bestiary":
		_build_bestiary()
	else:
		_build_achievements()


func _build_bestiary() -> void:
	for boss: BossData in GameState.get_all_bosses():
		var card := PanelContainer.new()
		UITheme.style_panel(card, UITheme.STEEL_BORDER, Color(0.06, 0.058, 0.072, 0.94))
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 2)

		var clears: int = int(GameState.defeated_bosses.get(boss.id, 0))
		var attempts: int = int(GameState.boss_attempts.get(boss.id, 0))
		var no_hits: int = int(GameState.boss_no_hit_clears.get(boss.id, 0))
		var hc_clears: int = int(GameState.boss_hardcore_clears.get(boss.id, 0))
		var best_t: float = float(GameState.boss_best_times.get(boss.id, 0.0))
		var best_str: String = "%.1f วิ" % best_t if best_t > 0.0 else "-"
		var v2_unlocked: bool = GameState.is_weapon_awakened(boss.guaranteed_first_weapon)

		var title := Label.new()
		title.text = "† %s — %s" % [boss.display_name, boss.subtitle]
		title.add_theme_color_override("font_color", UITheme.CRIMSON_BRIGHT if boss.tier >= 3 else UITheme.IVORY)
		vbox.add_child(title)

		var stats_lbl := Label.new()
		stats_lbl.text = "HP: %d | Posture: %d | EXP: %d | ชนะ: %d / เข้าสู้: %d | เร็วสุด: %s | No-Hit: %d" % [
			boss.max_hp,
			int(boss.max_posture),
			boss.base_exp,
			clears,
			attempts,
			best_str,
			no_hits,
		]
		stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stats_lbl.add_theme_color_override("font_color", UITheme.SILVER)
		vbox.add_child(stats_lbl)

		var weak_lbl := Label.new()
		weak_lbl.text = "จุดอ่อน/ทริค: %s" % boss.weakness_note
		weak_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		weak_lbl.add_theme_color_override("font_color", UITheme.ICE_BLUE)
		vbox.add_child(weak_lbl)

		var hc_lbl := Label.new()
		var hc_status: String = "[ปลดล็อก V2.0 แล้ว!]" if v2_unlocked else "[ยังไม่ปลดล็อก — ทำแล้ว %d ครั้ง]" % hc_clears
		hc_lbl.text = "Hardcore Kill: %s %s" % [boss.hardcore_condition_desc, hc_status]
		hc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hc_lbl.add_theme_color_override("font_color", Color(0.92, 0.80, 0.48) if v2_unlocked else UITheme.IVORY)
		vbox.add_child(hc_lbl)

		# Loot Table Drop Rates %
		var total_w: float = 0.0
		for entry: Dictionary in boss.drop_table:
			total_w += float(entry.get("weight", 1.0))
		var drop_parts: Array[String] = []
		for entry: Dictionary in boss.drop_table:
			var wid := StringName(entry.get("weapon_id", &""))
			var w: WeaponData = GameState.get_weapon(wid)
			var pct: int = int(roundf((float(entry.get("weight", 1.0)) / maxf(total_w, 1.0)) * 100.0))
			drop_parts.append("[%s] %s (%d%%)" % [w.rarity_label(), w.display_name, pct])
		var loot_lbl := Label.new()
		loot_lbl.text = "ตารางดรอป: %s (การันตีชิ้นประจำตัวครั้งแรก)" % ", ".join(drop_parts)
		loot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		loot_lbl.add_theme_color_override("font_color", UITheme.SILVER)
		vbox.add_child(loot_lbl)

		card.add_child(vbox)
		_content_box.add_child(card)


func _build_achievements() -> void:
	var header := Label.new()
	header.text = "ฉายาปัจจุบัน: [ %s ]  |  ปลดล็อกแล้ว %d / %d ความสำเร็จ" % [
		GameState.equipped_title,
		GameState.unlocked_achievements.size(),
		GameState.get_all_achievements().size(),
	]
	header.add_theme_color_override("font_color", UITheme.ICE_BLUE)
	_content_box.add_child(header)

	for a: Dictionary in GameState.get_all_achievements():
		var aid: StringName = a["id"]
		var unlocked: bool = GameState.unlocked_achievements.has(aid)
		var title_str: String = str(a["title"])
		var row := HBoxContainer.new()
		var lbl := Label.new()
		var mark: String = "† [ผ่าน]" if unlocked else "[ล็อก]"
		lbl.text = "%s %s — %s (+%d Shards | ฉายา: %s)" % [
			mark,
			str(a["name"]),
			str(a["desc"]),
			int(a["shards"]),
			title_str,
		]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_color_override("font_color", UITheme.IVORY if unlocked else UITheme.MUTED)
		row.add_child(lbl)

		var btn := Button.new()
		if not unlocked:
			btn.text = "ยังไม่ปลด"
			btn.disabled = true
		elif GameState.equipped_title == title_str:
			btn.text = "ใช้อยู่"
			btn.disabled = true
			UITheme.style_crimson_button(btn)
		else:
			btn.text = "สวมฉายา"
			UITheme.style_ice_button(btn)
			btn.pressed.connect(GameState.equip_title.bind(title_str))
		row.add_child(btn)
		_content_box.add_child(row)
