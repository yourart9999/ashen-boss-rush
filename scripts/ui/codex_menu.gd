class_name CodexMenu
extends CanvasLayer
## Dark Medieval 4-Tab Codex Overlay:
## 1) Quests, Crown Shards & Key Items
## 2) Bestiary & Loot Tables (5 Bosses including Secret Mini-Boss)
## 3) Collected Lore Tablets + Weapon & Talisman Lore
## 4) Achievements (16) & Equippable Titles

signal closed

var _active_tab: StringName = &"quests"
var _paused_by_codex: bool = false

@onready var _panel: PanelContainer = %Panel
@onready var _btn_tab_quests: Button = %BtnTabQuests
@onready var _btn_tab_bestiary: Button = %BtnTabBestiary
@onready var _btn_tab_lore: Button = %BtnTabLore
@onready var _btn_tab_achievements: Button = %BtnTabAchievements
@onready var _btn_close: Button = %BtnClose
@onready var _content_box: VBoxContainer = %ContentBox


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UITheme.style_panel(_panel, UITheme.CRIMSON, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_close)
	_btn_tab_quests.pressed.connect(func() -> void: _switch_tab(&"quests"))
	_btn_tab_bestiary.pressed.connect(func() -> void: _switch_tab(&"bestiary"))
	_btn_tab_lore.pressed.connect(func() -> void: _switch_tab(&"lore"))
	_btn_tab_achievements.pressed.connect(func() -> void: _switch_tab(&"achievements"))
	_btn_close.pressed.connect(close_menu)
	GameState.state_changed.connect(_refresh_if_visible)


func open_menu(default_tab: StringName = &"quests") -> void:
	_active_tab = default_tab
	visible = true
	if get_tree().current_scene != null and get_tree().current_scene.name == "WorldExplorer" and not get_tree().paused:
		get_tree().paused = true
		_paused_by_codex = true
	else:
		_paused_by_codex = false
	_rebuild_content()


func close_menu() -> void:
	visible = false
	if _paused_by_codex:
		get_tree().paused = false
		_paused_by_codex = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"open_codex"):
		get_viewport().set_input_as_handled()
		close_menu()


func _switch_tab(tab: StringName) -> void:
	_active_tab = tab
	_rebuild_content()


func _refresh_if_visible() -> void:
	if visible:
		_rebuild_content()


func _rebuild_content() -> void:
	UITheme.style_crimson_button(_btn_tab_quests) if _active_tab == &"quests" else UITheme.style_ice_button(_btn_tab_quests)
	UITheme.style_crimson_button(_btn_tab_bestiary) if _active_tab == &"bestiary" else UITheme.style_ice_button(_btn_tab_bestiary)
	UITheme.style_crimson_button(_btn_tab_lore) if _active_tab == &"lore" else UITheme.style_ice_button(_btn_tab_lore)
	UITheme.style_crimson_button(_btn_tab_achievements) if _active_tab == &"achievements" else UITheme.style_ice_button(_btn_tab_achievements)

	for child: Node in _content_box.get_children():
		child.queue_free()

	match _active_tab:
		&"quests":
			_build_quests()
		&"bestiary":
			_build_bestiary()
		&"lore":
			_build_lore()
		_:
			_build_achievements()


func _build_quests() -> void:
	var header := Label.new()
	header.text = "† เศษมงกุฎเถ้าถ่าน: %d / 4 ชิ้น | ฉากจบที่ปลดแล้ว: %d / 3 | ระดับโลก: NG+%d" % [
		GameState.crown_shards.size(),
		GameState.unlocked_endings.size(),
		GameState.ng_plus_level,
	]
	header.add_theme_color_override("font_color", Color(0.95, 0.86, 0.56))
	_content_box.add_child(header)

	for q: Dictionary in NarrativeData.get_quest_log_entries():
		var card := PanelContainer.new()
		UITheme.style_panel(card, UITheme.CRIMSON if bool(q["done"]) else UITheme.STEEL_BORDER, Color(0.06, 0.058, 0.072, 0.94))
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		var t := Label.new()
		t.text = ("† [สำเร็จ] " if bool(q["done"]) else "† ") + str(q["title"])
		t.add_theme_color_override("font_color", Color(0.96, 0.86, 0.52) if bool(q["done"]) else UITheme.IVORY)
		var st := Label.new()
		st.text = "สถานะ: " + str(q["status"])
		st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		st.add_theme_color_override("font_color", UITheme.ICE_BLUE)
		var dt := Label.new()
		dt.text = str(q["detail"])
		dt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dt.add_theme_color_override("font_color", UITheme.SILVER)
		vb.add_child(t)
		vb.add_child(st)
		vb.add_child(dt)
		card.add_child(vb)
		_content_box.add_child(card)

	var keys_hdr := Label.new()
	keys_hdr.text = "† ไอเทมสำคัญและกุญแจที่ครอบครอง (%d ชิ้น):" % GameState.key_items.size()
	keys_hdr.add_theme_color_override("font_color", UITheme.CRIMSON_BRIGHT)
	_content_box.add_child(keys_hdr)

	if GameState.key_items.is_empty():
		var empty_l := Label.new()
		empty_l.text = "(ยังไม่มีไอเทมสำคัญ — ออกสำรวจหีบสมบัติและคุยกับ NPC ในแผนที่!)"
		empty_l.add_theme_color_override("font_color", UITheme.MUTED)
		_content_box.add_child(empty_l)
	else:
		for kid: StringName in GameState.key_items:
			var info: Dictionary = NarrativeData.KEY_ITEMS.get(kid, {})
			var kl := Label.new()
			kl.text = "• %s — %s" % [str(info.get("name", String(kid))), str(info.get("desc", ""))]
			kl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			kl.add_theme_color_override("font_color", UITheme.IVORY)
			_content_box.add_child(kl)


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

		if boss.lore_text != "":
			var lore_lbl := Label.new()
			lore_lbl.text = "\"%s\"" % boss.lore_text
			lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lore_lbl.add_theme_color_override("font_color", UITheme.SILVER)
			vbox.add_child(lore_lbl)

		var stats_lbl := Label.new()
		stats_lbl.text = "HP: %d | Posture: %d | EXP: %d | ชนะ: %d / เข้าสู้: %d | เร็วสุด: %s | No-Hit: %d" % [
			boss.max_hp, int(boss.max_posture), boss.base_exp, clears, attempts, best_str, no_hits,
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
		loot_lbl.text = "ตารางดรอป: %s" % ", ".join(drop_parts)
		loot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		loot_lbl.add_theme_color_override("font_color", UITheme.SILVER)
		vbox.add_child(loot_lbl)

		card.add_child(vbox)
		_content_box.add_child(card)


func _build_lore() -> void:
	var h1 := Label.new()
	h1.text = "† จารึกศิลาแห่งวาเอลอร์ (ค้นพบแล้ว %d / %d ชิ้น)" % [GameState.collected_lore.size(), NarrativeData.LORE_TABLETS.size()]
	h1.add_theme_color_override("font_color", UITheme.ICE_BLUE)
	_content_box.add_child(h1)

	for lid: StringName in NarrativeData.LORE_TABLETS.keys():
		var found: bool = GameState.collected_lore.has(lid) or GameState.gm_mode
		var entry: Dictionary = NarrativeData.LORE_TABLETS[lid]
		var card := PanelContainer.new()
		UITheme.style_panel(card, UITheme.STEEL_BORDER, Color(0.055, 0.055, 0.068, 0.94))
		var vb := VBoxContainer.new()
		var tl := Label.new()
		tl.text = "† %s (%s)" % [str(entry["title"]), str(entry["zone"])] if found else "† [ยังไม่ค้นพบ — %s]" % str(entry["zone"])
		tl.add_theme_color_override("font_color", UITheme.IVORY if found else UITheme.MUTED)
		vb.add_child(tl)
		if found:
			var bd := Label.new()
			bd.text = str(entry["body"])
			bd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			bd.add_theme_color_override("font_color", UITheme.SILVER)
			vb.add_child(bd)
		card.add_child(vb)
		_content_box.add_child(card)

	var h2 := Label.new()
	h2.text = "† ตำนานอาวุธและเครื่องรางที่ครอบครอง"
	h2.add_theme_color_override("font_color", UITheme.CRIMSON_BRIGHT)
	_content_box.add_child(h2)

	for wid: StringName in GameState.owned_weapons:
		var w: WeaponData = GameState.get_weapon(wid)
		var wl := Label.new()
		wl.text = "• [%s] %s — %s" % [w.rarity_label(), w.display_name, w.lore_text]
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wl.add_theme_color_override("font_color", w.rarity_color())
		_content_box.add_child(wl)

	for tid: StringName in GameState.unlocked_talismans:
		for t: TalismanData in GameState.get_all_talismans():
			if t.id == tid:
				var tl2 := Label.new()
				tl2.text = "• [เครื่องราง] %s — %s" % [t.display_name, t.lore_text]
				tl2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				tl2.add_theme_color_override("font_color", UITheme.SILVER)
				_content_box.add_child(tl2)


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
			mark, str(a["name"]), str(a["desc"]), int(a["shards"]), title_str,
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
