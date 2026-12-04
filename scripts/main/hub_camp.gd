extends Control
## Bonfire Hub screen: upgrade 5 stats, Forge weapon upgrades (+0..+10), launch Boss Rush Gauntlet or single boss, and open Settings.

@onready var _header_label: Label = %HeaderLabel
@onready var _summary_label: Label = %SummaryLabel
@onready var _stats_box: VBoxContainer = %StatsBox
@onready var _weapons_box: VBoxContainer = %WeaponsBox
@onready var _bosses_box: VBoxContainer = %BossesBox
@onready var _btn_toggle_heroic: Button = %BtnToggleHeroic
@onready var _btn_settings: Button = %BtnSettings
@onready var _btn_title: Button = %BtnTitle
@onready var _settings_menu: SettingsMenu = %SettingsMenu


func _ready() -> void:
	GameState.state_changed.connect(_refresh_ui)
	SettingsManager.settings_changed.connect(_refresh_ui)
	_btn_toggle_heroic.pressed.connect(_on_toggle_heroic_pressed)
	_btn_settings.pressed.connect(func() -> void: _settings_menu.open_menu())
	_btn_title.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main/title_screen.tscn"))
	_refresh_ui()


func _refresh_ui() -> void:
	var cost: int = GameState.get_next_level_cost()
	_header_label.text = "LV %d | EXP: %d (อัพเวล %d) | Shards: %d" % [
		GameState.level,
		GameState.exp_points,
		cost,
		GameState.upgrade_shards,
	]
	_btn_toggle_heroic.text = "HEROIC (2x)" if GameState.heroic_mode else "Normal"
	_btn_toggle_heroic.modulate = Color(1.0, 0.45, 0.45) if GameState.heroic_mode else Color.WHITE

	_refresh_summary()
	_refresh_stats(cost)
	_refresh_weapons()
	_refresh_bosses()


func _refresh_summary() -> void:
	var s: Dictionary = GameState.last_battle_summary
	if s.is_empty():
		_summary_label.text = "พร้อมท้าทายบอส! กะจังหวะหลบ (Space) หรือแพร์รี่ (F) เมื่อเห็นแสงขาว-ทอง | กด E ใช้สกิลอาวุธ | Tab ล็อกเป้า"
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
		[&"vit", "VIT (เลือดสูงสุด: %d)" % GameState.get_max_hp()],
		[&"end", "END (Stamina: %d)" % int(GameState.get_max_stamina())],
		[&"str", "STR (พลังโจมตีหนัก)"],
		[&"dex", "DEX (โจมตีไว & Riposte)"],
		[&"lck", "LCK (โอกาสดรอปของแรร์)"],
	]
	for item: Array in stat_defs:
		var key: StringName = item[0]
		var desc: String = item[1]
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = "%s : %d" % [desc, int(GameState.stats[key])]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var btn := Button.new()
		btn.text = "+1 (%d)" % cost
		btn.disabled = GameState.exp_points < cost
		btn.pressed.connect(_on_upgrade_stat.bind(key))
		row.add_child(lbl)
		row.add_child(btn)
		_stats_box.add_child(row)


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
			up_lv
		)
		var row := HBoxContainer.new()
		var equip_btn := Button.new()
		var equipped_tag: String = " [ใส่]" if wid == GameState.equipped_weapon_id else ""
		var plus_tag: String = " +%d" % up_lv if up_lv > 0 else ""
		equip_btn.text = "[%s] %s%s (DMG %d | %s)%s" % [w.rarity_label(), w.display_name, plus_tag, dmg, w.skill_name, equipped_tag]
		equip_btn.modulate = w.rarity_color()
		equip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		equip_btn.disabled = (wid == GameState.equipped_weapon_id)
		equip_btn.pressed.connect(_on_equip_weapon.bind(wid))

		var forge_btn := Button.new()
		if up_lv >= CombatMath.MAX_WEAPON_UPGRADE:
			forge_btn.text = "MAX"
			forge_btn.disabled = true
		else:
			var sc: int = CombatMath.calc_weapon_upgrade_shard_cost(up_lv)
			var ec: int = CombatMath.calc_weapon_upgrade_exp_cost(up_lv)
			forge_btn.text = "ตีบวก (%dS/%dE)" % [sc, ec]
			forge_btn.disabled = (GameState.upgrade_shards < sc or GameState.exp_points < ec)
			forge_btn.pressed.connect(_on_upgrade_weapon.bind(wid))

		row.add_child(equip_btn)
		row.add_child(forge_btn)
		_weapons_box.add_child(row)


func _refresh_bosses() -> void:
	for child: Node in _bosses_box.get_children():
		child.queue_free()

	var gauntlet_btn := Button.new()
	var bonus_exp: int = CombatMath.calc_gauntlet_bonus_exp(GameState.heroic_mode)
	var best_txt: String = " | สถิติ %.1f วิ" % GameState.gauntlet_best_time_sec if GameState.gauntlet_best_time_sec > 0.0 else ""
	gauntlet_btn.text = "★ BOSS RUSH GAUNTLET (4 บอสต่อเนื่อง%s) โบนัส +%d EXP%s" % [
		" HEROIC" if GameState.heroic_mode else "",
		bonus_exp,
		best_txt,
	]
	gauntlet_btn.modulate = Color(1.0, 0.85, 0.38)
	gauntlet_btn.pressed.connect(_on_start_gauntlet)
	_bosses_box.add_child(gauntlet_btn)

	for boss: BossData in GameState.get_all_bosses():
		var clears: int = int(GameState.defeated_bosses.get(boss.id, 0))
		var exp_preview: int = CombatMath.calc_boss_exp_reward(boss, false, GameState.heroic_mode)
		var mode_tag: String = " [HEROIC]" if GameState.heroic_mode else ""
		var btn := Button.new()
		btn.text = "ท้าสู้: %s%s — %s | EXP: %d (ชนะ %d)" % [
			boss.display_name,
			mode_tag,
			boss.subtitle,
			exp_preview,
			clears,
		]
		btn.pressed.connect(_on_fight_boss.bind(boss.id))
		_bosses_box.add_child(btn)


func _on_upgrade_stat(stat_key: StringName) -> void:
	GameState.upgrade_stat(stat_key)


func _on_equip_weapon(weapon_id: StringName) -> void:
	GameState.equip_weapon(weapon_id)


func _on_upgrade_weapon(weapon_id: StringName) -> void:
	if GameState.upgrade_weapon(weapon_id):
		AudioManager.play_sfx(&"parry", 0.03)


func _on_fight_boss(boss_id: StringName) -> void:
	GameState.start_single_boss(boss_id)
	get_tree().change_scene_to_file("res://scenes/arena/boss_arena.tscn")


func _on_start_gauntlet() -> void:
	GameState.start_gauntlet()
	get_tree().change_scene_to_file("res://scenes/arena/boss_arena.tscn")


func _on_toggle_heroic_pressed() -> void:
	GameState.heroic_mode = not GameState.heroic_mode
	_refresh_ui()
