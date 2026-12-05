class_name BonfireOverlay
extends CanvasLayer
## In-World Dark Medieval Bonfire Rest Menu: Level Up & Respec, Flask/Physick/Shop, Dual Weapons & Blacksmith Forge,
## Talismans, Fast Travel, Codex, GM Controls, and Memory of Battle (Boss Rush / Training).

signal fast_travel_clicked
signal codex_clicked
signal memory_of_battle_clicked
signal closed

var _active_tab: StringName = &"stats"
var _confirm_respec: bool = false

@onready var _panel: PanelContainer = %Panel
@onready var _header_label: Label = %HeaderLabel
@onready var _btn_tab_stats: Button = %BtnTabStats
@onready var _btn_tab_weapons: Button = %BtnTabWeapons
@onready var _btn_tab_talismans: Button = %BtnTabTalismans
@onready var _btn_travel: Button = %BtnTravel
@onready var _btn_codex: Button = %BtnCodex
@onready var _btn_memory: Button = %BtnMemory
@onready var _btn_gm: Button = %BtnGm
@onready var _btn_close: Button = %BtnClose
@onready var _content_box: VBoxContainer = %ContentBox


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UITheme.style_panel(_panel, UITheme.CRIMSON, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_close)
	UITheme.style_ice_button(_btn_travel)
	UITheme.style_ice_button(_btn_codex)
	UITheme.style_ice_button(_btn_memory)

	_btn_tab_stats.pressed.connect(func() -> void: _switch_tab(&"stats"))
	_btn_tab_weapons.pressed.connect(func() -> void: _switch_tab(&"weapons"))
	_btn_tab_talismans.pressed.connect(func() -> void: _switch_tab(&"talismans"))
	_btn_travel.pressed.connect(_on_travel_pressed)
	_btn_codex.pressed.connect(_on_codex_pressed)
	_btn_memory.pressed.connect(_on_memory_pressed)
	_btn_gm.pressed.connect(func() -> void: GameState.set_gm_mode(not GameState.gm_mode))
	_btn_close.pressed.connect(close_menu)
	GameState.state_changed.connect(_refresh_if_visible)


func open_menu(bonfire_name: String = "กองไฟ") -> void:
	_confirm_respec = false
	_header_label.text = "† %s — LV %d | EXP: %d | SHARDS: %d | TEARS: %d | มงกุฎ: %d/4" % [
		bonfire_name,
		GameState.level,
		GameState.exp_points,
		GameState.upgrade_shards,
		GameState.ashen_tears,
		GameState.crown_shards.size(),
	]
	visible = true
	get_tree().paused = true
	_rebuild()


func close_menu() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close_menu()


func _switch_tab(tab: StringName) -> void:
	_active_tab = tab
	_confirm_respec = false
	_rebuild()


func _refresh_if_visible() -> void:
	if visible:
		_rebuild()


func _rebuild() -> void:
	var gm_tag: String = " [GM]" if GameState.gm_mode else ""
	_header_label.text = "† [%s] LV %d%s | EXP: %d | SHARDS: %d | TEARS: %d | มงกุฎ: %d/4" % [
		GameState.equipped_title,
		GameState.level,
		gm_tag,
		GameState.exp_points,
		GameState.upgrade_shards,
		GameState.ashen_tears,
		GameState.crown_shards.size(),
	]
	_btn_gm.text = "GM: ON" if GameState.gm_mode else "GM: OFF"
	if GameState.gm_mode:
		UITheme.style_crimson_button(_btn_gm)
	else:
		UITheme.style_ice_button(_btn_gm)

	UITheme.style_crimson_button(_btn_tab_stats) if _active_tab == &"stats" else UITheme.style_ice_button(_btn_tab_stats)
	UITheme.style_crimson_button(_btn_tab_weapons) if _active_tab == &"weapons" else UITheme.style_ice_button(_btn_tab_weapons)
	UITheme.style_crimson_button(_btn_tab_talismans) if _active_tab == &"talismans" else UITheme.style_ice_button(_btn_tab_talismans)

	for c: Node in _content_box.get_children():
		c.queue_free()

	match _active_tab:
		&"stats":
			_build_stats_and_supplies()
		&"weapons":
			_build_weapons_and_forge()
		&"talismans":
			_build_talismans()


func _build_stats_and_supplies() -> void:
	var cost: int = GameState.get_next_level_cost()
	var stat_defs: Array[Array] = [
		[&"vit", "VIT (เลือดสูงสุด: %d)" % GameState.get_max_hp()],
		[&"end", "END (Stamina: %d)" % int(GameState.get_max_stamina())],
		[&"str", "STR (พลังโจมตีหนัก)"],
		[&"dex", "DEX (โจมตีไว & Riposte)"],
		[&"lck", "LCK (โอกาสดรอปแรร์)"],
	]
	for item: Array in stat_defs:
		var key: StringName = item[0]
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.text = "%s : %d" % [str(item[1]), int(GameState.stats[key])]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var btn := Button.new()
		btn.text = "+1 (ฟรี)" if GameState.gm_mode else "+1 (%d EXP)" % cost
		btn.disabled = (not GameState.gm_mode) and (GameState.exp_points < cost)
		btn.pressed.connect(GameState.upgrade_stat.bind(key, 1))
		row.add_child(lbl)
		row.add_child(btn)
		if GameState.gm_mode:
			var b10 := Button.new()
			b10.text = "+10"
			UITheme.style_crimson_button(b10)
			b10.pressed.connect(GameState.upgrade_stat.bind(key, 10))
			row.add_child(b10)
		_content_box.add_child(row)

	var respec := Button.new()
	respec.disabled = (GameState.level <= 1)
	respec.text = "กดอีกครั้งเพื่อยืนยันรีเซ็ตสแตตคืน EXP!" if _confirm_respec else "รีเซ็ตสแตตคืน EXP ทั้งหมด (Respec)"
	respec.pressed.connect(_on_respec_clicked)
	_content_box.add_child(respec)

	var sep := HSeparator.new()
	_content_box.add_child(sep)

	var flask_btn := Button.new()
	var max_f: int = GameState.get_max_flasks()
	if GameState.flask_level >= CombatMath.MAX_FLASK_LEVEL:
		flask_btn.text = "ขวดยา Flask: %d ขวด (สูงสุดแล้ว)" % max_f
		flask_btn.disabled = true
	else:
		flask_btn.text = "อัปเกรดขวดยา (%d -> %d ขวด) ใช้ 1 Ashen Tear (มี %d)" % [max_f, max_f + 1, GameState.ashen_tears]
		flask_btn.disabled = (not GameState.gm_mode) and (GameState.ashen_tears <= 0)
		flask_btn.pressed.connect(_on_upgrade_flask)
	_content_box.add_child(flask_btn)

	var physick := Button.new()
	physick.text = "สูตรขวดยาผสม [T]: %s (คลิกเปลี่ยน)" % GameState.get_physick_label()
	UITheme.style_ice_button(physick)
	physick.pressed.connect(func() -> void: GameState.cycle_physick())
	_content_box.add_child(physick)

	var shop := HBoxContainer.new()
	var resin_btn := Button.new()
	resin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resin_btn.text = "ซื้อหินเคลือบเลือด [X] (มี %d) — %s" % [GameState.resin_count, "ฟรี" if GameState.gm_mode else "%d EXP" % GameState.RESIN_COST_EXP]
	resin_btn.disabled = (not GameState.gm_mode) and (GameState.exp_points < GameState.RESIN_COST_EXP)
	resin_btn.pressed.connect(func() -> void: GameState.buy_resin())
	var knife_btn := Button.new()
	knife_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	knife_btn.text = "ซื้อมีดปา [V] +5 (มี %d) — %s" % [GameState.knife_count, "ฟรี" if GameState.gm_mode else "%d EXP" % GameState.KNIFE_PACK_COST_EXP]
	knife_btn.disabled = (not GameState.gm_mode) and (GameState.exp_points < GameState.KNIFE_PACK_COST_EXP)
	knife_btn.pressed.connect(func() -> void: GameState.buy_knives())
	shop.add_child(resin_btn)
	shop.add_child(knife_btn)
	_content_box.add_child(shop)


func _build_weapons_and_forge() -> void:
	var max_up: int = GameState.get_max_allowed_weapon_upgrade()
	var forge_note := Label.new()
	if GameState.gm_mode:
		forge_note.text = "† โหมด GM: ตีบวกไม่จำกัดเพดานฟรี (+1 / +5) และปลดล็อกทุกอาวุธแล้ว"
		forge_note.add_theme_color_override("font_color", UITheme.CRIMSON_BRIGHT)
	elif not GameState.is_blacksmith_unlocked():
		forge_note.text = "† โรงตีเหล็กยังล็อกอยู่ — ไปช่วยช่างเหล็ก 'บอร์ก' ในกรงขัง Zone 1 เพื่อปลดล็อกตีบวก!"
		forge_note.add_theme_color_override("font_color", UITheme.SILVER)
	elif max_up < CombatMath.MAX_WEAPON_UPGRADE:
		forge_note.text = "† โรงตีเหล็ก บอร์ก: ตีบวกได้สูงสุด +%d (หา 'ถ่านอสูร' ใน Zone 3 มาปลดล็อกถึง +10)" % max_up
		forge_note.add_theme_color_override("font_color", UITheme.ICE_BLUE)
	else:
		forge_note.text = "† เตาหลอมถ่านอสูรพร้อมสมบูรณ์: ตีบวกได้สูงสุด +10"
		forge_note.add_theme_color_override("font_color", Color(0.95, 0.84, 0.52))
	forge_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_content_box.add_child(forge_note)

	for wid: StringName in GameState.owned_weapons:
		var w: WeaponData = GameState.get_weapon(wid)
		var up_lv: int = GameState.get_weapon_upgrade_level(wid)
		var is_v2: bool = GameState.is_weapon_awakened(wid)
		var dmg: int = CombatMath.calc_weapon_damage(
			w, int(GameState.stats[&"str"]), int(GameState.stats[&"dex"]),
			false, false, 1, false, up_lv, GameState.gm_mode, is_v2
		)
		var row := HBoxContainer.new()
		var eq1 := Button.new()
		var v2_tag: String = " [V2.0]" if is_v2 else ""
		var plus_tag: String = " +%d" % up_lv if up_lv > 0 else ""
		var slot_tag: String = " [ช่อง1]" if wid == GameState.equipped_weapon_id else (" [ช่อง2]" if wid == GameState.secondary_weapon_id else "")
		eq1.text = "[%s] %s%s%s (%d)%s" % [w.rarity_label(), w.display_name, v2_tag, plus_tag, dmg, slot_tag]
		eq1.modulate = w.rarity_color()
		eq1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eq1.disabled = (wid == GameState.equipped_weapon_id)
		eq1.pressed.connect(GameState.equip_weapon.bind(wid))
		row.add_child(eq1)

		if GameState.owned_weapons.size() > 1:
			var eq2 := Button.new()
			eq2.text = "ช่อง2"
			eq2.disabled = (wid == GameState.equipped_weapon_id or wid == GameState.secondary_weapon_id)
			eq2.pressed.connect(GameState.equip_secondary_weapon.bind(wid))
			row.add_child(eq2)

		if GameState.gm_mode:
			var f1 := Button.new()
			f1.text = "+1"
			f1.pressed.connect(_on_upgrade_weapon.bind(wid, 1))
			var f5 := Button.new()
			f5.text = "+5"
			UITheme.style_crimson_button(f5)
			f5.pressed.connect(_on_upgrade_weapon.bind(wid, 5))
			row.add_child(f1)
			row.add_child(f5)
		elif GameState.is_blacksmith_unlocked():
			var fbtn := Button.new()
			if up_lv >= max_up:
				fbtn.text = "MAX(+%d)" % max_up
				fbtn.disabled = true
			else:
				var sc: int = CombatMath.calc_weapon_upgrade_shard_cost(up_lv)
				var ec: int = CombatMath.calc_weapon_upgrade_exp_cost(up_lv)
				fbtn.text = "ตีบวก(%dS/%dE)" % [sc, ec]
				fbtn.disabled = (GameState.upgrade_shards < sc or GameState.exp_points < ec)
				fbtn.pressed.connect(_on_upgrade_weapon.bind(wid, 1))
			row.add_child(fbtn)
		_content_box.add_child(row)


func _build_talismans() -> void:
	for t: TalismanData in GameState.get_all_talismans():
		var unlocked: bool = GameState.unlocked_talismans.has(t.id)
		var equipped: bool = GameState.equipped_talismans.has(t.id)
		var btn := Button.new()
		if not unlocked:
			btn.text = "[ปลดล็อก %d Shards] %s — %s" % [t.unlock_shards, t.display_name, t.description]
			btn.disabled = (not GameState.gm_mode) and (GameState.upgrade_shards < t.unlock_shards)
			btn.pressed.connect(_on_unlock_talisman.bind(t.id))
		else:
			btn.text = "%s%s — %s" % ["† [ใส่อยู่] " if equipped else "", t.display_name, t.description]
			if equipped:
				UITheme.style_ice_button(btn)
			btn.pressed.connect(GameState.toggle_equip_talisman.bind(t.id))
		_content_box.add_child(btn)


func _on_respec_clicked() -> void:
	if not _confirm_respec:
		_confirm_respec = true
		_rebuild()
		return
	_confirm_respec = false
	GameState.respec_stats()
	AudioManager.play_sfx(&"heal")


func _on_upgrade_flask() -> void:
	if GameState.upgrade_flask():
		AudioManager.play_sfx(&"heal")


func _on_upgrade_weapon(wid: StringName, amount: int) -> void:
	if GameState.upgrade_weapon(wid, amount):
		AudioManager.play_sfx(&"parry", 0.03)


func _on_unlock_talisman(tid: StringName) -> void:
	if GameState.unlock_talisman(tid):
		AudioManager.play_sfx(&"victory")


func _on_travel_pressed() -> void:
	close_menu()
	fast_travel_clicked.emit()


func _on_codex_pressed() -> void:
	close_menu()
	codex_clicked.emit()


func _on_memory_pressed() -> void:
	close_menu()
	memory_of_battle_clicked.emit()
