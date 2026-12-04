extends Control
## Bonfire Hub screen: upgrade 5 stats with EXP, equip boss-dropped weapons, and choose a boss to challenge.

@onready var _header_label: Label = %HeaderLabel
@onready var _summary_label: Label = %SummaryLabel
@onready var _stats_box: VBoxContainer = %StatsBox
@onready var _weapons_box: VBoxContainer = %WeaponsBox
@onready var _bosses_box: VBoxContainer = %BossesBox
@onready var _btn_toggle_heroic: Button = %BtnToggleHeroic
@onready var _btn_toggle_mobile: Button = %BtnToggleMobile
@onready var _btn_toggle_labels: Button = %BtnToggleLabels


func _ready() -> void:
	GameState.state_changed.connect(_refresh_ui)
	_btn_toggle_heroic.pressed.connect(_on_toggle_heroic_pressed)
	_btn_toggle_mobile.pressed.connect(_on_toggle_mobile_pressed)
	_btn_toggle_labels.pressed.connect(_on_toggle_labels_pressed)
	_refresh_ui()


func _refresh_ui() -> void:
	var cost: int = GameState.get_next_level_cost()
	_header_label.text = "ASHEN BOSS RUSH  |  LV %d  |  EXP: %d  (อัพเวล %d)" % [
		GameState.level,
		GameState.exp_points,
		cost,
	]
	_btn_toggle_heroic.text = "โหมด: HEROIC (2x EXP)" if GameState.heroic_mode else "โหมด: Normal"
	_btn_toggle_heroic.modulate = Color(1.0, 0.45, 0.45) if GameState.heroic_mode else Color.WHITE
	_btn_toggle_mobile.text = "Mobile HUD: %s (M)" % ("ON" if GameState.is_mobile_controls_enabled() else "OFF")
	_btn_toggle_labels.text = "ป้าย Placeholder: %s (L)" % ("ON" if GameState.show_placeholder_labels else "OFF")

	_refresh_summary()
	_refresh_stats(cost)
	_refresh_weapons()
	_refresh_bosses()


func _refresh_summary() -> void:
	var s: Dictionary = GameState.last_battle_summary
	if s.is_empty():
		_summary_label.text = "พร้อมท้าทายบอส! กะจังหวะหลบ (Space) หรือแพร์รี่ (F) เมื่อเห็นแสงสีขาว-ทอง"
		return
	if bool(s.get("victory", false)):
		var msg: String = "ชนะ %s! ได้รับ +%d EXP" % [str(s["boss_name"]), int(s["gained_exp"])]
		if bool(s.get("no_hit", false)):
			msg += " (No-Hit +35%!)"
		var drop_id: StringName = s.get("dropped_weapon_id", &"")
		if drop_id != &"":
			var w: WeaponData = GameState.get_weapon(drop_id)
			msg += " | ดรอป: [%s] %s%s" % [
				w.rarity_label(),
				w.display_name,
				" (ใหม่!)" if bool(s.get("is_new_weapon", false)) else "",
			]
		_summary_label.text = msg
	else:
		_summary_label.text = "พ่ายแพ้ต่อ %s — ได้รับ EXP ปลอบใจ +%d EXP (อัพสแตตแล้วกลับไปแก้มือ!)" % [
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
		var dmg: int = CombatMath.calc_weapon_damage(
			w,
			int(GameState.stats[&"str"]),
			int(GameState.stats[&"dex"])
		)
		var btn := Button.new()
		var equipped_tag: String = " [สวมใส่อยู่]" if wid == GameState.equipped_weapon_id else ""
		btn.text = "[%s] %s (DMG %d | Skill: %s)%s" % [w.rarity_label(), w.display_name, dmg, w.skill_name, equipped_tag]
		btn.modulate = w.rarity_color()
		btn.disabled = (wid == GameState.equipped_weapon_id)
		btn.pressed.connect(_on_equip_weapon.bind(wid))
		_weapons_box.add_child(btn)


func _refresh_bosses() -> void:
	for child: Node in _bosses_box.get_children():
		child.queue_free()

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


func _on_fight_boss(boss_id: StringName) -> void:
	GameState.selected_boss_id = boss_id
	get_tree().change_scene_to_file("res://scenes/arena/boss_arena.tscn")


func _on_toggle_heroic_pressed() -> void:
	GameState.heroic_mode = not GameState.heroic_mode
	_refresh_ui()


func _on_toggle_mobile_pressed() -> void:
	GameState.force_mobile_hud = not GameState.force_mobile_hud
	_refresh_ui()


func _on_toggle_labels_pressed() -> void:
	GameState.show_placeholder_labels = not GameState.show_placeholder_labels
	_refresh_ui()
