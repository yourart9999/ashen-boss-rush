extends Control
## Bonfire Hub screen: Dark Medieval UI with Stats, Talismans, Weapon Forge, Boss Select, and full GM Mode panel.

var _confirm_respec: bool = false

@onready var _top_bar_panel: PanelContainer = %TopBarPanel
@onready var _gm_panel: PanelContainer = %GmPanel
@onready var _summary_panel: PanelContainer = %SummaryPanel
@onready var _stats_panel: PanelContainer = %StatsPanel
@onready var _talismans_panel: PanelContainer = %TalismansPanel
@onready var _weapons_panel: PanelContainer = %WeaponsPanel
@onready var _bosses_panel: PanelContainer = %BossesPanel

@onready var _header_label: Label = %HeaderLabel
@onready var _summary_label: Label = %SummaryLabel
@onready var _stats_box: VBoxContainer = %StatsBox
@onready var _talismans_box: VBoxContainer = %TalismansBox
@onready var _weapons_box: VBoxContainer = %WeaponsBox
@onready var _bosses_box: VBoxContainer = %BossesBox
@onready var _btn_respec: Button = %BtnRespec
@onready var _btn_gm_mode: Button = %BtnGmMode
@onready var _btn_gm_god: Button = %BtnGmGod
@onready var _btn_gm_unlock: Button = %BtnGmUnlock
@onready var _btn_gm_exp: Button = %BtnGmExp
@onready var _btn_gm_shards: Button = %BtnGmShards
@onready var _btn_ng_plus: Button = %BtnNgPlus
@onready var _btn_toggle_heroic: Button = %BtnToggleHeroic
@onready var _btn_settings: Button = %BtnSettings
@onready var _btn_title: Button = %BtnTitle
@onready var _settings_menu: SettingsMenu = %SettingsMenu


func _ready() -> void:
	UITheme.style_panel(_top_bar_panel, UITheme.CRIMSON, UITheme.PANEL_ELEVATED)
	UITheme.style_panel(_gm_panel, UITheme.CRIMSON_BRIGHT, Color(0.14, 0.05, 0.065, 0.94))
	UITheme.style_panel(_summary_panel, UITheme.STEEL_BORDER, Color(0.06, 0.058, 0.068, 0.90))
	UITheme.style_panel(_stats_panel, UITheme.CRIMSON)
	UITheme.style_panel(_talismans_panel, UITheme.ROYAL_BLUE)
	UITheme.style_panel(_weapons_panel, UITheme.STEEL_BORDER)
	UITheme.style_panel(_bosses_panel, UITheme.CRIMSON)
	UITheme.style_ice_button(_btn_settings)

	GameState.state_changed.connect(_refresh_ui)
	SettingsManager.settings_changed.connect(_refresh_ui)
	_btn_respec.pressed.connect(_on_respec_pressed)
	_btn_gm_mode.pressed.connect(func() -> void: GameState.set_gm_mode(not GameState.gm_mode))
	_btn_gm_god.pressed.connect(func() -> void: GameState.toggle_gm_god_mode())
	_btn_gm_unlock.pressed.connect(func() -> void: GameState.unlock_all_for_gm())
	_btn_gm_exp.pressed.connect(_on_gm_add_exp)
	_btn_gm_shards.pressed.connect(_on_gm_add_shards)
	_btn_ng_plus.pressed.connect(func() -> void: GameState.cycle_ng_plus())
	_btn_toggle_heroic.pressed.connect(_on_toggle_heroic_pressed)
	_btn_settings.pressed.connect(func() -> void: _settings_menu.open_menu())
	_btn_title.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main/title_screen.tscn"))
	_refresh_ui()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"gm_toggle"):
		GameState.set_gm_mode(not GameState.gm_mode)
	elif event.is_action_pressed(&"gm_god_toggle"):
		GameState.toggle_gm_god_mode()


func _refresh_ui() -> void:
	var cost: int = GameState.get_next_level_cost()
	var gm_badge: String = " [GM]" if GameState.gm_mode else ""
	_header_label.text = "† LV %d%s  |  EXP: %d (%s)  |  SHARDS: %d" % [
		GameState.level,
		gm_badge,
		GameState.exp_points,
		"ฟรี" if GameState.gm_mode else "อัพ %d" % cost,
		GameState.upgrade_shards,
	]

	_btn_gm_mode.text = "GM: ON" if GameState.gm_mode else "GM: OFF"
	if GameState.gm_mode:
		UITheme.style_crimson_button(_btn_gm_mode)
	else:
		UITheme.style_ice_button(_btn_gm_mode)

	_gm_panel.visible = GameState.gm_mode
	if GameState.gm_mode:
		_btn_gm_god.text = "อมตะ (God): %s (F10)" % ("เปิด" if GameState.gm_god_mode else "ปิด")
		if GameState.gm_god_mode:
			UITheme.style_crimson_button(_btn_gm_god)
		else:
			UITheme.style_ice_button(_btn_gm_god)

	if GameState.max_unlocked_ng_plus <= 0:
		_btn_ng_plus.text = "NG+0 (ล็อก)"
		_btn_ng_plus.disabled = true
		_btn_ng_plus.modulate = Color(0.65, 0.64, 0.62)
	else:
		_btn_ng_plus.text = "NG+%d/%d" % [GameState.ng_plus_level, GameState.max_unlocked_ng_plus]
		_btn_ng_plus.disabled = false
		_btn_ng_plus.modulate = UITheme.CRIMSON_BRIGHT if GameState.ng_plus_level > 0 else UITheme.IVORY

	_btn_toggle_heroic.text = "HEROIC (2x)" if GameState.heroic_mode else "Normal"
	if GameState.heroic_mode:
		UITheme.style_crimson_button(_btn_toggle_heroic)
	else:
		UITheme.style_ice_button(_btn_toggle_heroic)
	_btn_toggle_heroic.modulate = Color.WHITE

	_btn_respec.disabled = (GameState.level <= 1)
	if not _confirm_respec:
		_btn_respec.text = "รีเซ็ตสแตตคืน EXP (Respec)"
		_btn_respec.modulate = Color.WHITE

	_refresh_summary()
	_refresh_stats(cost)
	_refresh_talismans()
	_refresh_weapons()
	_refresh_bosses()


func _refresh_summary() -> void:
	var s: Dictionary = GameState.last_battle_summary
	if s.is_empty():
		_summary_label.text = "Space:หลบ | F:แพร์รี่ | Q:กันโล่ | E:สกิลอาวุธ | Tab:ล็อกเป้า | F9:โหมด GM | F10:เปิด/ปิดอมตะ"
		return
	if bool(s.get("training", false)):
		_summary_label.text = "ออกจากโหมดฝึกซ้อมแล้ว — พร้อมลุยบอสจริง!"
		return
	if bool(s.get("victory", false)):
		var msg: String = "ชนะ %s! +%d EXP | +%d Shards" % [
			str(s["boss_name"]),
			int(s["gained_exp"]),
			int(s.get("gained_shards", 0)),
		]
		if bool(s.get("gauntlet_completed", false)):
			msg += " | พิชิต BOSS RUSH สำเร็จ! (%.1f วิ)" % float(s.get("gauntlet_time", 0.0))
		if bool(s.get("no_hit", false)):
			msg += " (No-Hit +35%!)"
		var drop_id: StringName = s.get("dropped_weapon_id", &"")
		if drop_id != &"":
			var w: WeaponData = GameState.get_weapon(drop_id)
			if bool(s.get("is_duplicate_drop", false)):
				msg += " | ดรอปซ้ำ %s -> แปลงเป็น Shards เพิ่ม!" % w.display_name
			else:
				msg += " | ดรอป: [%s] %s (ใหม่!)" % [w.rarity_label(), w.display_name]
		_summary_label.text = msg
	else:
		_summary_label.text = "พ่ายแพ้ต่อ %s — ได้รับ EXP ปลอบใจ +%d EXP (อัพสแตต/ตีบวกอาวุธแล้วกลับไปแก้มือ!)" % [
			str(s["boss_name"]),
			int(s["gained_exp"]),
		]


func _refresh_stats(cost: int) -> void:
	for child: Node in _stats_box.get_children():
		child.queue_free()

	var stat_defs: Array[Array] = [
		[&"vit", "VIT (เลือด: %d)" % GameState.get_max_hp()],
		[&"end", "END (Stamina: %d)" % int(GameState.get_max_stamina())],
		[&"str", "STR (พลังโจมตีหนัก)"],
		[&"dex", "DEX (โจมตีไว & Riposte)"],
		[&"lck", "LCK (โอกาสดรอปแรร์)"],
	]
	for item: Array in stat_defs:
		var key: StringName = item[0]
		var desc: String = item[1]
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = "%s : %d" % [desc, int(GameState.stats[key])]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var btn := Button.new()
		btn.text = "+1 (ฟรี)" if GameState.gm_mode else "+1 (%d)" % cost
		btn.disabled = (not GameState.gm_mode) and (GameState.exp_points < cost)
		btn.pressed.connect(_on_upgrade_stat.bind(key, 1))
		row.add_child(lbl)
		row.add_child(btn)
		if GameState.gm_mode:
			var btn10 := Button.new()
			btn10.text = "+10"
			UITheme.style_crimson_button(btn10)
			btn10.pressed.connect(_on_upgrade_stat.bind(key, 10))
			row.add_child(btn10)
		_stats_box.add_child(row)


func _refresh_talismans() -> void:
	for child: Node in _talismans_box.get_children():
		child.queue_free()

	for t: TalismanData in GameState.get_all_talismans():
		var unlocked: bool = GameState.unlocked_talismans.has(t.id)
		var equipped: bool = GameState.equipped_talismans.has(t.id)
		var btn := Button.new()
		if not unlocked:
			btn.text = "[ปลดล็อก %dS] %s — %s" % [t.unlock_shards, t.display_name, t.description]
			btn.disabled = GameState.upgrade_shards < t.unlock_shards
			btn.pressed.connect(_on_unlock_talisman.bind(t.id))
		else:
			var tag: String = "† [ใส่อยู่] " if equipped else ""
			btn.text = "%s%s — %s" % [tag, t.display_name, t.description]
			if equipped:
				UITheme.style_ice_button(btn)
			btn.pressed.connect(_on_toggle_talisman.bind(t.id))
		_talismans_box.add_child(btn)


func _refresh_weapons() -> void:
	for child: Node in _weapons_box.get_children():
		child.queue_free()

	for wid: StringName in GameState.owned_weapons:
		var w: WeaponData = GameState.get_weapon(wid)
		var up_lv: int = GameState.get_weapon_upgrade_level(wid)
		var dmg: int = CombatMath.calc_weapon_damage(
			w,
			int(GameState.stats[&"str"]),
			int(GameState.stats[&"dex"]),
			false,
			false,
			1,
			false,
			up_lv,
			GameState.gm_mode
		)
		var row := HBoxContainer.new()
		var equip_btn := Button.new()
		var equipped_tag: String = " [ใส่]" if wid == GameState.equipped_weapon_id else ""
		var plus_tag: String = " +%d" % up_lv if up_lv > 0 else ""
		var bleed_tag: String = " | Bleed" if w.bleed_buildup > 0.0 else ""
		equip_btn.text = "[%s] %s%s (DMG %d%s)%s" % [w.rarity_label(), w.display_name, plus_tag, dmg, bleed_tag, equipped_tag]
		equip_btn.modulate = w.rarity_color()
		equip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		equip_btn.disabled = (wid == GameState.equipped_weapon_id)
		equip_btn.pressed.connect(_on_equip_weapon.bind(wid))
		row.add_child(equip_btn)

		if GameState.gm_mode:
			var forge1 := Button.new()
			forge1.text = "+1 ฟรี"
			forge1.pressed.connect(_on_upgrade_weapon.bind(wid, 1))
			var forge5 := Button.new()
			forge5.text = "+5"
			UITheme.style_crimson_button(forge5)
			forge5.pressed.connect(_on_upgrade_weapon.bind(wid, 5))
			row.add_child(forge1)
			row.add_child(forge5)
		else:
			var forge_btn := Button.new()
			if up_lv >= CombatMath.MAX_WEAPON_UPGRADE:
				forge_btn.text = "MAX"
				forge_btn.disabled = true
			else:
				var sc: int = CombatMath.calc_weapon_upgrade_shard_cost(up_lv)
				var ec: int = CombatMath.calc_weapon_upgrade_exp_cost(up_lv)
				forge_btn.text = "ตีบวก (%dS/%dE)" % [sc, ec]
				forge_btn.disabled = (GameState.upgrade_shards < sc or GameState.exp_points < ec)
				forge_btn.pressed.connect(_on_upgrade_weapon.bind(wid, 1))
			row.add_child(forge_btn)

		_weapons_box.add_child(row)


func _refresh_bosses() -> void:
	for child: Node in _bosses_box.get_children():
		child.queue_free()

	var train_btn := Button.new()
	train_btn.text = "† โหมดฝึกซ้อมแพร์รี่ / หลบ / กันโล่ (อมตะ ไม่ตาย!)"
	UITheme.style_ice_button(train_btn)
	train_btn.pressed.connect(_on_start_training)
	_bosses_box.add_child(train_btn)

	var gauntlet_btn := Button.new()
	var bonus_exp: int = CombatMath.calc_gauntlet_bonus_exp(GameState.heroic_mode, GameState.ng_plus_level)
	var best_txt: String = " | สถิติ %.1f วิ" % GameState.gauntlet_best_time_sec if GameState.gauntlet_best_time_sec > 0.0 else ""
	var ng_tag: String = " NG+%d" % GameState.ng_plus_level if GameState.ng_plus_level > 0 else ""
	gauntlet_btn.text = "† BOSS RUSH GAUNTLET (4 บอสต่อเนื่อง%s%s) โบนัส +%d EXP%s" % [
		" HEROIC" if GameState.heroic_mode else "",
		ng_tag,
		bonus_exp,
		best_txt,
	]
	UITheme.style_crimson_button(gauntlet_btn)
	gauntlet_btn.pressed.connect(_on_start_gauntlet)
	_bosses_box.add_child(gauntlet_btn)

	for boss: BossData in GameState.get_all_bosses():
		var clears: int = int(GameState.defeated_bosses.get(boss.id, 0))
		var bonuses: Dictionary = GameState.get_talisman_bonuses()
		var exp_preview: int = CombatMath.calc_boss_exp_reward(
			boss,
			false,
			GameState.heroic_mode,
			float(bonuses["exp_bonus_mult"]),
			GameState.ng_plus_level
		)
		var mode_tag: String = " [HEROIC]" if GameState.heroic_mode else ""
		var btn := Button.new()
		btn.text = "ท้าสู้: %s%s%s — %s | EXP: %d (ชนะ %d)" % [
			boss.display_name,
			mode_tag,
			ng_tag,
			boss.subtitle,
			exp_preview,
			clears,
		]
		btn.pressed.connect(_on_fight_boss.bind(boss.id))
		_bosses_box.add_child(btn)


func _on_upgrade_stat(stat_key: StringName, amount: int = 1) -> void:
	_confirm_respec = false
	GameState.upgrade_stat(stat_key, amount)


func _on_gm_add_exp() -> void:
	GameState.exp_points += 100000
	GameState.save_game()
	GameState.state_changed.emit()


func _on_gm_add_shards() -> void:
	GameState.upgrade_shards += 99
	GameState.save_game()
	GameState.state_changed.emit()


func _on_respec_pressed() -> void:
	if not _confirm_respec:
		_confirm_respec = true
		_btn_respec.text = "กดอีกครั้งเพื่อยืนยันรีเซ็ตสแตตคืน EXP!"
		_btn_respec.modulate = UITheme.CRIMSON_BRIGHT
		return
	_confirm_respec = false
	var refunded: int = GameState.respec_stats()
	AudioManager.play_sfx(&"heal")
	_summary_label.text = "รีเซ็ตสแตตเรียบร้อย! คืน +%d EXP กลับเข้าตัวแล้ว" % refunded


func _on_unlock_talisman(tid: StringName) -> void:
	if GameState.unlock_talisman(tid):
		AudioManager.play_sfx(&"victory")


func _on_toggle_talisman(tid: StringName) -> void:
	GameState.toggle_equip_talisman(tid)


func _on_equip_weapon(weapon_id: StringName) -> void:
	GameState.equip_weapon(weapon_id)


func _on_upgrade_weapon(weapon_id: StringName, amount: int = 1) -> void:
	if GameState.upgrade_weapon(weapon_id, amount):
		AudioManager.play_sfx(&"parry", 0.03)


func _on_fight_boss(boss_id: StringName) -> void:
	GameState.start_single_boss(boss_id)
	get_tree().change_scene_to_file("res://scenes/arena/boss_arena.tscn")


func _on_start_training() -> void:
	GameState.start_training()
	get_tree().change_scene_to_file("res://scenes/arena/boss_arena.tscn")


func _on_start_gauntlet() -> void:
	GameState.start_gauntlet()
	get_tree().change_scene_to_file("res://scenes/arena/boss_arena.tscn")


func _on_toggle_heroic_pressed() -> void:
	GameState.heroic_mode = not GameState.heroic_mode
	_refresh_ui()
