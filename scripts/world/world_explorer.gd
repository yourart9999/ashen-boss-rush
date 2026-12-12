extends Node2D
## Main Dark Souls / Elden Ring 2D Top-Down RPG World Controller:
## Loads any of the 6 interconnected zones from WorldCatalog with walls, pillars, regular enemies,
## NPCs, dialogues, chests, shortcuts, illusory walls, lore tablets, bonfires, fast travel,
## bloodstains, in-world Fog Gate boss fights, and the 3-Ending Altar.

const BOSS_SCENE: PackedScene = preload("res://scenes/bosses/boss_base.tscn")

var _zone_data: Dictionary = {}
var _floor_rect: Rect2 = Rect2(-260, -180, 520, 360)
var _interactables: Array[WorldInteractable] = []
var _pillars: Array[DestructiblePillar] = []
var _nearest_interactable: WorldInteractable = null
var _zone_boss: BossBase = null
var _zone_fog_gate: WorldInteractable = null
var _boss_fight_active: bool = false
var _boss_fight_time: float = 0.0
var _executing_kill_cam: bool = false
var _transitioning: bool = false
var _shake_strength: float = 0.0
var _floor_tex: Texture2D
var _pillar_tex: Texture2D

@onready var _floor_layer: Node2D = %FloorLayer
@onready var _walls_layer: Node2D = %WallsLayer
@onready var _ysort: Node2D = %YSortEntities
@onready var _player: Player = %Player
@onready var _camera: Camera2D = %Camera2D
@onready var _mobile_controls: MobileControls = %MobileControls
@onready var _pause_menu: PauseMenu = %PauseMenu
@onready var _dialogue_box: DialogueBox = %DialogueBox
@onready var _world_map: WorldMapOverlay = %WorldMapOverlay
@onready var _bonfire_menu: BonfireOverlay = %BonfireOverlay
@onready var _codex_menu: CodexMenu = %CodexMenu
@onready var _ending_screen: EndingScreen = %EndingScreen

@onready var _player_hp_bar: ProgressBar = %PlayerHPBar
@onready var _player_stamina_bar: ProgressBar = %PlayerStaminaBar
@onready var _zone_label: Label = %ZoneLabel
@onready var _currency_label: Label = %CurrencyLabel
@onready var _weapon_label: Label = %WeaponLabel
@onready var _flask_label: Label = %FlaskLabel
@onready var _skill_label: Label = %SkillLabel
@onready var _items_label: Label = %ItemsLabel
@onready var _btn_map: Button = %BtnMap
@onready var _btn_codex: Button = %BtnCodex
@onready var _btn_pause: Button = %BtnPause
@onready var _boss_hud: VBoxContainer = %BossHUD
@onready var _boss_name_label: Label = %BossNameLabel
@onready var _boss_hp_bar: ProgressBar = %BossHPBar
@onready var _boss_posture_bar: ProgressBar = %BossPostureBar
@onready var _prompt_btn: Button = %PromptButton
@onready var _banner_panel: PanelContainer = %BannerPanel
@onready var _banner_label: Label = %BannerLabel
@onready var _fade_rect: ColorRect = %FadeRect


func _ready() -> void:
	_floor_tex = load("res://assets/sprites/tiles_32/arena_floor.png") as Texture2D
	_pillar_tex = load("res://assets/sprites/tiles_32/arena_pillar.png") as Texture2D
	_apply_hud_theme()
	_wire_persistent_signals()
	_load_zone(GameState.current_zone_id, GameState.pending_spawn_point)
	GameState.pending_spawn_point = &"default"

	if not GameState.seen_prologue:
		GameState.seen_prologue = true
		GameState.save_game()
		call_deferred("_show_prologue")


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if SettingsManager.touch_layout_edit_requested.is_connected(_on_touch_layout_edit_requested):
		SettingsManager.touch_layout_edit_requested.disconnect(_on_touch_layout_edit_requested)
	if GameState.achievement_unlocked.is_connected(_on_achievement_unlocked):
		GameState.achievement_unlocked.disconnect(_on_achievement_unlocked)


func _show_prologue() -> void:
	_dialogue_box.open_dialogue(
		"ปฐมบทแห่งวาเอลอร์",
		"Ashen Crown: Eclipse of Vaelor",
		NarrativeData.PROLOGUE_LINES,
		[]
	)


func _apply_hud_theme() -> void:
	UITheme.style_progress_bar(_player_hp_bar, UITheme.CRIMSON, UITheme.IVORY, UITheme.CRIMSON_BRIGHT)
	UITheme.style_progress_bar(_player_stamina_bar, UITheme.ROYAL_BLUE, UITheme.ICE_BLUE, UITheme.ICE_BLUE)
	UITheme.style_progress_bar(_boss_hp_bar, Color(0.56, 0.10, 0.14, 1.0), UITheme.IVORY, UITheme.CRIMSON_BRIGHT)
	UITheme.style_progress_bar(_boss_posture_bar, UITheme.IVORY, UITheme.STEEL_BORDER, Color.WHITE, Color(0.05, 0.06, 0.09, 0.95))
	UITheme.style_panel(_banner_panel, UITheme.CRIMSON, Color(0.05, 0.045, 0.06, 0.92))
	UITheme.style_crimson_button(_prompt_btn)
	UITheme.style_ice_button(_btn_map)
	UITheme.style_ice_button(_btn_codex)
	UITheme.style_ice_button(_btn_pause)
	_banner_panel.visible = false
	_prompt_btn.visible = false
	_boss_hud.visible = false


func _wire_persistent_signals() -> void:
	_player.hp_changed.connect(func(cur: int, mx: int) -> void:
		_player_hp_bar.max_value = mx
		_player_hp_bar.value = cur
	)
	_player.stamina_changed.connect(func(cur: float, mx: float) -> void:
		_player_stamina_bar.max_value = mx
		_player_stamina_bar.value = cur
	)
	_player.flasks_changed.connect(func(cur: int, mx: int) -> void:
		_flask_label.text = "Flask [R]: %d/%d" % [cur, mx]
		_mobile_controls.set_flask_count(cur)
	)
	_player.skill_cooldown_changed.connect(_on_skill_cooldown_changed)
	_player.items_changed.connect(_on_items_changed)
	_player.weapon_swapped.connect(_on_weapon_swapped)
	_player.lock_on_changed.connect(_on_lock_on_changed)
	_player.dodge_started.connect(func(pos: Vector2) -> void: _spawn_pixel_burst(pos, UITheme.ICE_BLUE, 6, 55.0, 2.0))
	_player.perfect_dodge_succeeded.connect(_on_perfect_dodge_succeeded)
	_player.guard_counter_landed.connect(_on_guard_counter_landed)
	_player.knife_thrown.connect(_on_knife_thrown)
	_player.combat_callout.connect(_spawn_floating_text)
	_player.parry_succeeded.connect(_on_parry_succeeded)
	_player.riposte_landed.connect(_on_riposte_landed)
	_player.died.connect(_on_player_died)

	_mobile_controls.move_vector_changed.connect(func(v: Vector2) -> void: _player.mobile_move_vector = v)
	_mobile_controls.action_pressed.connect(_on_mobile_action_pressed)
	_mobile_controls.guard_changed.connect(func(held: bool) -> void: _player.mobile_guard_held = held)

	_prompt_btn.pressed.connect(_trigger_interact)
	_btn_map.pressed.connect(func() -> void: _open_map(false))
	_btn_codex.pressed.connect(func() -> void: _codex_menu.open_menu(&"quests"))
	_btn_pause.pressed.connect(func() -> void: _pause_menu.toggle_pause())

	_pause_menu.retry_requested.connect(_respawn_at_last_bonfire)
	_pause_menu.hub_requested.connect(_return_to_title)

	_dialogue_box.action_selected.connect(_on_dialogue_action)
	_world_map.fast_travel_requested.connect(_on_fast_travel_requested)
	_bonfire_menu.fast_travel_clicked.connect(func() -> void: _open_map(true))
	_bonfire_menu.codex_clicked.connect(func() -> void: _codex_menu.open_menu(&"quests"))
	_bonfire_menu.memory_of_battle_clicked.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main/hub_camp.tscn"))
	_bonfire_menu.closed.connect(_on_bonfire_closed)

	_ending_screen.ng_plus_requested.connect(func() -> void: _transition_to_zone(&"zone_0_sanctuary", &"default"))
	_ending_screen.continue_exploring_requested.connect(func() -> void: _refresh_currency_hud())

	GameState.state_changed.connect(_refresh_currency_hud)
	GameState.achievement_unlocked.connect(_on_achievement_unlocked)
	SettingsManager.settings_changed.connect(_on_settings_changed)
	SettingsManager.touch_layout_edit_requested.connect(_on_touch_layout_edit_requested)

	_player.refresh_stats_from_state(true)
	_refresh_currency_hud()


func _unhandled_input(event: InputEvent) -> void:
	if _transitioning or _dialogue_box.visible or _world_map.visible or _bonfire_menu.visible or _codex_menu.visible or _ending_screen.visible:
		return
	if event.is_action_pressed(&"pause"):
		_pause_menu.toggle_pause()
		return
	if event.is_action_pressed(&"interact"):
		_trigger_interact()
	elif event.is_action_pressed(&"open_map"):
		_open_map(false)
	elif event.is_action_pressed(&"open_codex"):
		_codex_menu.open_menu(&"quests")
	elif event.is_action_pressed(&"toggle_placeholders"):
		SettingsManager.set_placeholder_labels(not SettingsManager.show_placeholder_labels)
	elif event.is_action_pressed(&"gm_god_toggle"):
		GameState.toggle_gm_god_mode()
		_refresh_currency_hud()
		_show_banner("GM อมตะ: เปิดแล้ว!" if GameState.gm_god_mode else "GM อมตะ: ปิดแล้ว")
	elif event.is_action_pressed(&"gm_toggle"):
		GameState.set_gm_mode(not GameState.gm_mode)
		_refresh_currency_hud()
		_show_banner("โหมด GM: เปิด!" if GameState.gm_mode else "โหมด GM: ปิด")


func _on_mobile_action_pressed(act: StringName) -> void:
	if act == &"interact":
		_trigger_interact()
	else:
		_player.queue_action(act)


func _open_map(allow_fast_travel: bool) -> void:
	if _boss_fight_active:
		_show_banner("ไม่สามารถเปิดแผนที่วาร์ประหว่างสู้บอสได้!")
		return
	_world_map.open_menu(allow_fast_travel)


func _on_fast_travel_requested(zone_id: StringName, bonfire_id: StringName) -> void:
	GameState.set_active_bonfire(bonfire_id, zone_id)
	var pos: Vector2 = WorldCatalog.get_bonfire_spawn_pos(zone_id, bonfire_id)
	_transition_to_zone(zone_id, &"", pos)


func _transition_to_zone(zone_id: StringName, spawn_key: StringName = &"default", custom_pos: Vector2 = Vector2.INF) -> void:
	if _transitioning:
		return
	_transitioning = true
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.25)
	await tw.finished
	_load_zone(zone_id, spawn_key, custom_pos)
	var tw2 := create_tween().set_ignore_time_scale(true)
	tw2.tween_property(_fade_rect, "color:a", 0.0, 0.30)
	await tw2.finished
	_transitioning = false


func _clear_zone_nodes() -> void:
	_interactables.clear()
	_pillars.clear()
	_nearest_interactable = null
	_zone_boss = null
	_zone_fog_gate = null
	_boss_fight_active = false
	_boss_hud.visible = false
	_player.target_boss = null

	for c: Node in _floor_layer.get_children():
		c.queue_free()
	for c: Node in _walls_layer.get_children():
		c.queue_free()
	for c: Node in _ysort.get_children():
		if c != _player:
			c.queue_free()


func _load_zone(zone_id: StringName, spawn_key: StringName = &"default", custom_pos: Vector2 = Vector2.INF) -> void:
	_clear_zone_nodes()
	_zone_data = WorldCatalog.get_zone(zone_id)
	GameState.current_zone_id = zone_id
	GameState.mark_zone_discovered(zone_id)
	GameState.save_game()

	_floor_rect = _zone_data["floor_rect"] as Rect2
	_floor_layer.modulate = _zone_data.get("tint", Color.WHITE) as Color
	AudioManager.play_bgm(_zone_data.get("bgm", &"sanctuary") as StringName)

	# 1. Floor tiles covering floor_rect
	if _floor_tex != null:
		var x0: int = int(floorf(_floor_rect.position.x / 32.0)) * 32
		var y0: int = int(floorf(_floor_rect.position.y / 32.0)) * 32
		var x1: int = int(ceilf((_floor_rect.position.x + _floor_rect.size.x) / 32.0)) * 32
		var y1: int = int(ceilf((_floor_rect.position.y + _floor_rect.size.y) / 32.0)) * 32
		for x: int in range(x0, x1, 32):
			for y: int in range(y0, y1, 32):
				var tile := Sprite2D.new()
				tile.texture = _floor_tex
				tile.centered = false
				tile.position = Vector2(float(x), float(y))
				_floor_layer.add_child(tile)

	# 2. Outer perimeter solid walls + internal room/corridor walls
	var t: float = 28.0
	var perimeter: Array[Rect2] = [
		Rect2(_floor_rect.position.x - t, _floor_rect.position.y - t, _floor_rect.size.x + t * 2.0, t),
		Rect2(_floor_rect.position.x - t, _floor_rect.position.y + _floor_rect.size.y, _floor_rect.size.x + t * 2.0, t),
		Rect2(_floor_rect.position.x - t, _floor_rect.position.y, t, _floor_rect.size.y),
		Rect2(_floor_rect.position.x + _floor_rect.size.x, _floor_rect.position.y, t, _floor_rect.size.y),
	]
	for w_rect: Rect2 in perimeter:
		_spawn_wall_block(w_rect, true)
	for w_rect: Rect2 in _zone_data.get("walls", []):
		_spawn_wall_block(w_rect, false)

	# 3. Destructible Pillars
	for p_pos: Vector2 in _zone_data.get("pillars", []):
		var pillar := DestructiblePillar.new()
		pillar.setup(p_pos, _pillar_tex)
		pillar.shattered.connect(_on_pillar_shattered)
		_pillars.append(pillar)
		_ysort.add_child(pillar)

	# 4. Spawn Player at requested entry point
	var spawns: Dictionary = _zone_data.get("spawns", {})
	if custom_pos != Vector2.INF:
		_player.global_position = custom_pos
	elif spawns.has(spawn_key):
		_player.global_position = spawns[spawn_key] as Vector2
	else:
		_player.global_position = spawns.get(&"default", Vector2.ZERO) as Vector2
	_camera.global_position = _player.global_position

	# 5. Populate Interactables, Enemies, Boss, Bloodstain
	_spawn_zone_interactables()
	_spawn_zone_enemies()
	_spawn_zone_boss()

	_zone_label.text = "† %s" % str(_zone_data["name"])
	_refresh_currency_hud()
	_show_banner(str(_zone_data["name"]))


func _spawn_wall_block(rect: Rect2, is_outer: bool) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = rect.position + rect.size * 0.5
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	body.add_child(col)

	var visual := ColorRect.new()
	visual.position = -rect.size * 0.5
	visual.size = rect.size
	visual.color = Color(0.055, 0.052, 0.068, 1.0) if is_outer else Color(0.13, 0.13, 0.17, 1.0)
	body.add_child(visual)

	var rim := ColorRect.new()
	rim.position = -rect.size * 0.5
	rim.size = Vector2(rect.size.x, minf(3.0, rect.size.y))
	rim.color = Color(0.26, 0.30, 0.38, 0.85)
	body.add_child(rim)
	_walls_layer.add_child(body)


func _spawn_zone_interactables() -> void:
	# Bonfires
	for bf: Dictionary in _zone_data.get("bonfires", []):
		var req_boss: StringName = bf.get("requires_boss_defeated", &"")
		if req_boss != &"" and int(GameState.defeated_bosses.get(req_boss, 0)) <= 0:
			continue
		_add_interactable(WorldInteractable.Kind.BONFIRE, bf["id"], bf["pos"], str(bf["name"]), bf)

	# NPCs
	for npc: Dictionary in _zone_data.get("npcs", []):
		var req_flag: StringName = npc.get("requires_flag", &"")
		var hide_flag: StringName = npc.get("hide_if_flag", &"")
		var hide_boss: StringName = npc.get("hide_if_boss", &"")
		if req_flag != &"" and not GameState.get_story_flag(req_flag):
			continue
		if hide_flag != &"" and GameState.get_story_flag(hide_flag):
			continue
		if hide_boss != &"" and int(GameState.defeated_bosses.get(hide_boss, 0)) > 0:
			continue
		_add_interactable(WorldInteractable.Kind.NPC, npc["id"], npc["pos"], str(npc["name"]), npc)

	# Lore Tablets
	for lt: Dictionary in _zone_data.get("lore_tablets", []):
		_add_interactable(WorldInteractable.Kind.LORE_TABLET, lt["id"], lt["pos"], "จารึกศิลาโบราณ", lt)

	# Chests
	for ch: Dictionary in _zone_data.get("chests", []):
		_add_interactable(WorldInteractable.Kind.CHEST, ch["id"], ch["pos"], str(ch.get("label", "หีบสมบัติ")), ch)

	# Shortcut Levers
	for sc: Dictionary in _zone_data.get("shortcuts", []):
		_add_interactable(WorldInteractable.Kind.SHORTCUT_LEVER, sc["id"], sc["pos"], str(sc["label"]), sc)

	# Locked Gates
	for gt: Dictionary in _zone_data.get("gates", []):
		_add_interactable(WorldInteractable.Kind.LOCKED_GATE, gt["id"], gt["pos"], "ประตูเหล็ก", gt)

	# Illusory Walls
	for iw: Dictionary in _zone_data.get("illusory_walls", []):
		var wall_node: WorldInteractable = _add_interactable(WorldInteractable.Kind.ILLUSORY_WALL, iw["id"], iw["pos"], "กำแพงลวงตา", iw)
		wall_node.illusory_broken.connect(_on_illusory_wall_broken)

	# Zone Portals
	for pt: Dictionary in _zone_data.get("portals", []):
		_add_interactable(WorldInteractable.Kind.ZONE_PORTAL, pt["target_zone"], pt["pos"], str(pt["label"]), pt)

	# Bloodstain (if player dropped EXP in this zone)
	if GameState.bloodstain_active and GameState.bloodstain_zone_id == GameState.current_zone_id:
		_add_interactable(WorldInteractable.Kind.BLOODSTAIN, &"bloodstain", GameState.bloodstain_pos, "คราบวิญญาณ", {})

	# Ending Altar (Zone 4 after Crimson Seraph falls)
	var altar: Dictionary = _zone_data.get("ending_altar", {})
	if not altar.is_empty():
		var req_b: StringName = altar.get("requires_boss_defeated", &"")
		if req_b == &"" or int(GameState.defeated_bosses.get(req_b, 0)) > 0 or GameState.gm_mode:
			_add_interactable(WorldInteractable.Kind.ENDING_ALTAR, &"ending_altar", altar["pos"], "แท่นบูชามงกุฎเถ้าถ่าน", altar)


func _add_interactable(kind: WorldInteractable.Kind, oid: StringName, pos: Vector2, label: String, payload: Dictionary) -> WorldInteractable:
	var node := WorldInteractable.new()
	node.setup(kind, oid, pos, label, payload)
	_interactables.append(node)
	_ysort.add_child(node)
	return node


func _spawn_zone_enemies() -> void:
	for enemy_node: Node in get_tree().get_nodes_in_group(&"combat_enemies"):
		if is_instance_valid(enemy_node):
			enemy_node.queue_free()

	for ed: Dictionary in _zone_data.get("enemies", []):
		var enemy := EnemyBase.new()
		enemy.setup(ed["type"], ed["pos"], _player, float(ed.get("scale", 1.0)))
		enemy.damage_taken.connect(_on_enemy_damage_taken)
		enemy.bleed_triggered.connect(_on_enemy_bleed_triggered)
		enemy.projectile_requested.connect(_on_projectile_requested)
		enemy.enemy_died.connect(_on_enemy_died)
		_ysort.add_child(enemy)


func _spawn_zone_boss() -> void:
	var bcfg: Dictionary = _zone_data.get("boss", {})
	if bcfg.is_empty():
		return
	var boss_id: StringName = bcfg["id"]
	if int(GameState.defeated_bosses.get(boss_id, 0)) > 0:
		return

	var bdata: BossData = GameState.get_boss(boss_id)
	var fog_payload: Dictionary = {
		"boss_id": boss_id,
		"size": bcfg.get("fog_size", Vector2(24, 88)),
		"enter_pos": bcfg["enter_pos"],
	}
	_zone_fog_gate = _add_interactable(
		WorldInteractable.Kind.FOG_GATE,
		StringName("fog_" + String(boss_id)),
		bcfg["fog_pos"],
		bdata.display_name,
		fog_payload
	)

	var boss_inst := BOSS_SCENE.instantiate() as BossBase
	boss_inst.global_position = bcfg["boss_pos"]
	boss_inst.arena_bounds = bcfg["arena_bounds"] as Rect2
	boss_inst.dormant = true
	_ysort.add_child(boss_inst)
	boss_inst.configure(bdata, _player)
	boss_inst.is_locked_on = false
	boss_inst.hp_changed.connect(func(cur: int, mx: int) -> void:
		_boss_hp_bar.max_value = mx
		_boss_hp_bar.value = cur
	)
	boss_inst.posture_changed.connect(func(cur: float, mx: float) -> void:
		_boss_posture_bar.max_value = mx
		_boss_posture_bar.value = cur
	)
	boss_inst.phase_changed.connect(_on_boss_phase_changed)
	boss_inst.phase_shift_shockwave.connect(_on_boss_phase_shift_shockwave)
	boss_inst.staggered_started.connect(_on_boss_staggered)
	boss_inst.damage_taken.connect(_on_boss_damage_taken)
	boss_inst.bleed_triggered.connect(_on_boss_bleed_triggered)
	boss_inst.projectile_requested.connect(_on_projectile_requested)
	boss_inst.hazard_requested.connect(_on_boss_hazard_requested)
	boss_inst.aoe_impacted.connect(_on_boss_aoe_impacted)
	boss_inst.blink_performed.connect(_on_boss_blink_performed)
	boss_inst.died.connect(_on_boss_died)
	_zone_boss = boss_inst


func _process(delta: float) -> void:
	if _boss_fight_active:
		_boss_fight_time += delta

	_update_nearest_interactable()
	_update_lock_on_visuals()

	# Smooth camera tracking
	var focus: Vector2 = _player.global_position
	if _executing_kill_cam and is_instance_valid(_zone_boss):
		focus = _zone_boss.global_position
	elif _boss_fight_active and is_instance_valid(_zone_boss):
		focus = _player.global_position.lerp(_zone_boss.global_position, 0.25)
	_camera.global_position = _camera.global_position.lerp(focus, minf(delta * 8.0, 1.0))

	if _shake_strength > 0.0 and SettingsManager.screen_shake_enabled:
		_shake_strength = maxf(_shake_strength - delta * 24.0, 0.0)
		_camera.offset = Vector2(randf_range(-_shake_strength, _shake_strength), randf_range(-_shake_strength, _shake_strength))
	else:
		_shake_strength = 0.0
		_camera.offset = Vector2.ZERO


func _update_nearest_interactable() -> void:
	if _boss_fight_active:
		_nearest_interactable = null
		_prompt_btn.visible = false
		_mobile_controls.set_interact_hint("")
		return

	var best: WorldInteractable = null
	var best_d: float = 9999.0
	for it: WorldInteractable in _interactables:
		if not is_instance_valid(it) or not it.is_active or it.interact_radius <= 0.0:
			continue
		if it.get_prompt_text() == "":
			it.is_highlighted = false
			continue
		var d: float = _player.global_position.distance_to(it.global_position)
		if d <= it.interact_radius and d < best_d:
			best_d = d
			best = it

	for it2: WorldInteractable in _interactables:
		if is_instance_valid(it2):
			it2.is_highlighted = (it2 == best)

	_nearest_interactable = best
	if best != null:
		var key_lbl: String = SettingsManager.get_action_key_label(&"interact")
		var prompt: String = best.get_prompt_text()
		_prompt_btn.text = "† [%s] %s †" % [key_lbl, prompt]
		_prompt_btn.visible = true
		_mobile_controls.set_interact_hint(prompt)
	else:
		_prompt_btn.visible = false
		_mobile_controls.set_interact_hint("")


func _update_lock_on_visuals() -> void:
	var active_tgt: Node2D = _player.get_active_lock_target() if _player.lock_on_enabled else null
	if is_instance_valid(_zone_boss):
		_zone_boss.is_locked_on = (active_tgt == _zone_boss)
	for enemy_node: Node in get_tree().get_nodes_in_group(&"combat_enemies"):
		if enemy_node is EnemyBase and is_instance_valid(enemy_node):
			(enemy_node as EnemyBase).is_locked_on = (active_tgt == enemy_node)


func _trigger_interact() -> void:
	if _nearest_interactable == null or not is_instance_valid(_nearest_interactable):
		return
	var it: WorldInteractable = _nearest_interactable
	match it.kind:
		WorldInteractable.Kind.BONFIRE:
			_interact_bonfire(it)
		WorldInteractable.Kind.NPC:
			var dlg: Dictionary = NarrativeData.get_npc_dialogue(it.object_id)
			_dialogue_box.open_dialogue(str(dlg["speaker"]), str(dlg["role"]), dlg["lines"], dlg["choices"])
		WorldInteractable.Kind.CHEST:
			_open_chest(it)
		WorldInteractable.Kind.SHORTCUT_LEVER:
			_pull_shortcut_lever(it)
		WorldInteractable.Kind.LOCKED_GATE:
			_show_banner(str(it.payload.get("locked_hint", "ประตูล็อกอยู่")))
		WorldInteractable.Kind.LORE_TABLET:
			_read_lore_tablet(it)
		WorldInteractable.Kind.BLOODSTAIN:
			_reclaim_bloodstain(it)
		WorldInteractable.Kind.FOG_GATE:
			_enter_fog_gate(it)
		WorldInteractable.Kind.ZONE_PORTAL:
			_enter_portal(it)
		WorldInteractable.Kind.ENDING_ALTAR:
			_interact_ending_altar()


func _interact_bonfire(bf: WorldInteractable) -> void:
	var newly_lit: bool = GameState.light_bonfire(bf.object_id, GameState.current_zone_id)
	AudioManager.play_sfx(&"bonfire")
	_spawn_pixel_burst(bf.global_position, Color(0.96, 0.72, 0.34), 18, 120.0, 3.0)
	_player.rest_at_bonfire()
	_spawn_zone_enemies()
	bf.queue_redraw()
	if newly_lit:
		_show_banner("BONFIRE LIT — %s (ปลดล็อก Fast Travel แล้ว!)" % bf.display_label)
	else:
		_bonfire_menu.open_menu(bf.display_label)


func _on_bonfire_closed() -> void:
	_player.refresh_stats_from_state(false)
	_refresh_currency_hud()


func _open_chest(ch: WorldInteractable) -> void:
	if GameState.opened_chests.has(ch.object_id):
		return
	GameState.mark_chest_opened(ch.object_id)
	AudioManager.play_sfx(&"chest")
	_spawn_pixel_burst(ch.global_position, Color(0.95, 0.84, 0.48), 16, 110.0, 3.0)

	var rewards: Array[String] = []
	var p: Dictionary = ch.payload
	if p.has("key_item"):
		var kid: StringName = p["key_item"]
		GameState.grant_key_item(kid)
		var kinfo: Dictionary = NarrativeData.KEY_ITEMS.get(kid, {})
		rewards.append(str(kinfo.get("name", String(kid))))
	if p.has("weapon"):
		var wid: StringName = p["weapon"]
		GameState.grant_weapon(wid)
		rewards.append(GameState.get_weapon(wid).display_name)
	if p.has("talisman"):
		var tid: StringName = p["talisman"]
		GameState.unlock_talisman(tid, true)
		rewards.append("เครื่องราง: %s" % String(tid))
	if int(p.get("ashen_tears", 0)) > 0:
		var t_amt: int = int(p["ashen_tears"])
		GameState.ashen_tears += t_amt
		rewards.append("+%d Ashen Tear" % t_amt)
	if int(p.get("shards", 0)) > 0:
		var s_amt: int = int(p["shards"])
		GameState.upgrade_shards += s_amt
		rewards.append("+%d Shards" % s_amt)
	if int(p.get("resin", 0)) > 0:
		var r_amt: int = int(p["resin"])
		GameState.resin_count += r_amt
		rewards.append("+%d Blood Resin" % r_amt)
	if int(p.get("knives", 0)) > 0:
		var k_amt: int = int(p["knives"])
		GameState.knife_count += k_amt
		rewards.append("+%d Throwing Knives" % k_amt)

	GameState.save_game()
	GameState.state_changed.emit()
	_player.refresh_stats_from_state(false)
	ch.queue_redraw()
	_show_banner("เปิดหีบได้รับ: %s" % ", ".join(rewards))


func _pull_shortcut_lever(lv: WorldInteractable) -> void:
	if GameState.unlock_shortcut(lv.object_id):
		AudioManager.play_sfx(&"gate_open")
		_spawn_pixel_burst(lv.global_position, UITheme.ICE_BLUE, 14, 100.0, 3.0)
		for it: WorldInteractable in _interactables:
			if is_instance_valid(it):
				it.refresh_visual_state()
		_show_banner("ปลดกลอนทางลัดแล้ว! (%s)" % lv.display_label)


func _on_illusory_wall_broken(shortcut_id: StringName, world_pos: Vector2) -> void:
	GameState.unlock_shortcut(shortcut_id)
	AudioManager.play_sfx(&"illusory_wall")
	_spawn_pixel_burst(world_pos, UITheme.ICE_BLUE, 22, 130.0, 3.5)
	_show_banner("กำแพงลวงตาแตกสลาย! พบห้องลับแล้ว!")


func _read_lore_tablet(lt: WorldInteractable) -> void:
	GameState.discover_lore(lt.object_id)
	var entry: Dictionary = NarrativeData.LORE_TABLETS.get(lt.object_id, {})
	_dialogue_box.open_dialogue(
		str(entry.get("title", "จารึกศิลา")),
		str(entry.get("zone", "บันทึกตำนาน (เก็บลง Codex แล้ว)")),
		[str(entry.get("body", "..."))],
		[]
	)
	lt.queue_redraw()


func _reclaim_bloodstain(bs: WorldInteractable) -> void:
	var rec: int = GameState.reclaim_bloodstain()
	AudioManager.play_sfx(&"bloodstain")
	_spawn_pixel_burst(bs.global_position, Color(0.96, 0.82, 0.42), 20, 130.0, 3.0)
	bs.is_active = false
	bs.visible = false
	_show_banner("RECLAIMED SOULS! กู้คืน +%d EXP สำเร็จ!" % rec)


func _enter_portal(pt: WorldInteractable) -> void:
	var req_sc: StringName = pt.payload.get("requires_shortcut", &"")
	var req_boss: StringName = pt.payload.get("requires_boss", &"")
	var req_key: StringName = pt.payload.get("requires_key", &"")
	if req_sc != &"" and not GameState.opened_shortcuts.has(req_sc) and not GameState.gm_mode:
		_show_banner("เส้นทางลัดนี้ยังไม่ถูกเปิด!")
		return
	if req_boss != &"" and int(GameState.defeated_bosses.get(req_boss, 0)) <= 0 and not GameState.gm_mode:
		_show_banner("ต้องปราบบอสประจำพื้นที่ก่อนจึงจะผ่านไปได้!")
		return
	if req_key != &"" and not GameState.has_key_item(req_key) and not GameState.gm_mode:
		var kinfo: Dictionary = NarrativeData.KEY_ITEMS.get(req_key, {})
		_show_banner("ต้องใช้ '%s' เพื่อเปิดเส้นทางนี้!" % str(kinfo.get("name", String(req_key))))
		return
	_transition_to_zone(pt.payload["target_zone"], pt.payload.get("target_spawn", &"default"))


func _enter_fog_gate(fg: WorldInteractable) -> void:
	if not is_instance_valid(_zone_boss):
		fg.is_active = false
		fg.visible = false
		fg.set_solid_enabled(false)
		return
	AudioManager.play_sfx(&"fog_enter")
	_player.global_position = fg.payload["enter_pos"] as Vector2
	_player.target_boss = _zone_boss
	_player.took_damage = false
	_player.parries_in_fight = 0
	_player.perfect_dodges_in_fight = 0
	_player.ripostes_in_fight = 0
	_player.flasks_used_in_fight = 0

	_boss_fight_active = true
	_boss_fight_time = 0.0
	_zone_boss.awaken()
	GameState.record_boss_attempt(_zone_boss.boss_data)

	var ng_tag: String = " [NG+%d]" % GameState.ng_plus_level if GameState.ng_plus_level > 0 else ""
	_boss_name_label.text = "%s%s — %s" % [_zone_boss.boss_data.display_name, ng_tag, _zone_boss.boss_data.subtitle]
	_boss_hp_bar.max_value = _zone_boss.max_hp
	_boss_hp_bar.value = _zone_boss.hp
	_boss_posture_bar.max_value = _zone_boss.max_posture
	_boss_posture_bar.value = _zone_boss.posture
	_boss_hud.visible = true

	AudioManager.play_bgm(&"boss_p1")
	_show_banner("เผชิญหน้า %s!" % _zone_boss.boss_data.display_name)


func _interact_ending_altar() -> void:
	if GameState.crown_shards.size() < 4 and not GameState.gm_mode:
		_show_banner("ต้องรวบรวมเศษมงกุฎเถ้าถ่านให้ครบ 4 ชิ้นก่อน! (มี %d/4)" % GameState.crown_shards.size())
		return
	var avail: Array[StringName] = GameState.get_available_endings()
	var choices: Array[Dictionary] = [
		{"label": "Ending A: จุดเปลวไฟสีซีดต่อ (Age of Pale Ash)", "action": &"trigger_ending_a"},
	]
	if avail.has(&"ending_b"):
		choices.append({"label": "Ending B: สวมมงกุฎจันทราโลหิต (Lord of the Bloodmoon)", "action": &"trigger_ending_b"})
	if avail.has(&"ending_c"):
		choices.append({"label": "Ending C (TRUE): ใช้มีดตัดพันธสัญญาทำลายมงกุฎ (Sever the Eclipse)", "action": &"trigger_ending_c"})
	choices.append({"label": "ยังก่อน — ขอสำรวจโลกต่อ", "action": &"close"})
	_dialogue_box.open_dialogue(
		"แท่นบูชามงกุฎเถ้าถ่าน",
		"จุดตัดสินชะตากรรมของอาณาจักรวาเอลอร์",
		[
			"เศษมงกุฎทั้งสี่เปล่งแสงสั่นสะเทือนต่อหน้าแท่นบูชาโบราณ...",
			"จงเลือกชะตากรรมของโลกใบนี้ — เปลวไฟสีซีด, จันทราโลหิต, หรือรุ่งอรุณที่ไร้คำสาป",
		],
		choices
	)


func _on_dialogue_action(action_id: StringName) -> void:
	match action_id:
		&"trigger_ending_a":
			_ending_screen.show_ending(&"ending_a")
			return
		&"trigger_ending_b":
			_ending_screen.show_ending(&"ending_b")
			return
		&"trigger_ending_c":
			_ending_screen.show_ending(&"ending_c")
			return

	var toast: String = GameState.handle_dialogue_action(action_id)
	if toast != "":
		AudioManager.play_sfx(&"achievement")
		_show_banner(toast)
		# Refresh NPC visibility in current zone if Bork rescued or Kael moved
		if action_id in [&"rescue_bork", &"kael_shared_truth"]:
			_load_zone(GameState.current_zone_id, &"", _player.global_position)


# --- Combat Callbacks ---

func _on_enemy_damage_taken(amount: int, is_riposte: bool, world_pos: Vector2) -> void:
	var col: Color = Color(0.95, 0.86, 0.52) if is_riposte else UITheme.IVORY
	_spawn_floating_text("RIPOSTE -%d!" % amount if is_riposte else "-%d" % amount, col, world_pos)
	_spawn_pixel_burst(world_pos + Vector2(0, 18), UITheme.CRIMSON_BRIGHT, 7, 80.0, 2.5)


func _on_enemy_bleed_triggered(dmg: int, world_pos: Vector2) -> void:
	AudioManager.play_sfx(&"bleed")
	_spawn_floating_text("BLEED! -%d" % dmg, UITheme.CRIMSON_BRIGHT, world_pos)
	_spawn_pixel_burst(world_pos + Vector2(0, 14), UITheme.CRIMSON, 12, 110.0, 3.0)


func _on_enemy_died(exp_reward: int, shard_reward: int, world_pos: Vector2) -> void:
	GameState.grant_world_enemy_exp(exp_reward, shard_reward)
	_spawn_pixel_burst(world_pos, UITheme.IVORY, 14, 110.0, 3.0)
	var msg: String = "+%d EXP" % exp_reward
	if shard_reward > 0:
		msg += " | +%d Shard!" % shard_reward
	_spawn_floating_text(msg, Color(0.95, 0.86, 0.52), world_pos + Vector2(0, -18))


func _on_boss_damage_taken(amount: int, is_riposte: bool, world_pos: Vector2) -> void:
	var col: Color = Color(0.95, 0.86, 0.52) if is_riposte else UITheme.IVORY
	_spawn_floating_text("RIPOSTE -%d!" % amount if is_riposte else "-%d" % amount, col, world_pos)
	if is_instance_valid(_zone_boss):
		_spawn_pixel_burst(_zone_boss.global_position, UITheme.CRIMSON_BRIGHT if not is_riposte else UITheme.IVORY, 10, 100.0)


func _on_boss_bleed_triggered(dmg: int, world_pos: Vector2) -> void:
	AudioManager.play_sfx(&"bleed")
	SettingsManager.trigger_haptic(45)
	_spawn_floating_text("BLEED! -%d" % dmg, UITheme.CRIMSON_BRIGHT, world_pos)
	_show_banner("BLOOD LOSS! -%d" % dmg)


func _on_boss_staggered() -> void:
	if SettingsManager.screen_shake_enabled:
		_shake_strength = 7.0
	if is_instance_valid(_zone_boss):
		_spawn_pixel_burst(_zone_boss.global_position, UITheme.IVORY, 14, 110.0, 3.0)
	_show_banner("POSTURE BROKEN! กดตีเพื่อสวน RIPOSTE!")


func _on_boss_phase_changed(new_phase: int) -> void:
	if SettingsManager.screen_shake_enabled:
		_shake_strength = 10.0
	AudioManager.play_sfx(&"phase_roar")
	if is_instance_valid(_zone_boss):
		_spawn_pixel_burst(_zone_boss.global_position, UITheme.CRIMSON_BRIGHT, 24, 155.0, 4.0)
	_show_banner("PHASE %d — บอสคลั่งแล้ว!" % new_phase)


func _on_boss_phase_shift_shockwave(origin: Vector2) -> void:
	_player.apply_shockwave_push(origin, 230.0)
	if is_instance_valid(_zone_boss):
		var tw := create_tween()
		tw.tween_property(_floor_layer, "modulate", _zone_boss.boss_data.phase2_arena_tint, 0.75)
	AudioManager.play_bgm(&"boss_p2")


func _on_boss_died() -> void:
	if not _boss_fight_active or not is_instance_valid(_zone_boss):
		return
	_boss_fight_active = false
	_executing_kill_cam = true
	var bdata: BossData = _zone_boss.boss_data
	AudioManager.play_sfx(&"victory")
	_spawn_pixel_burst(_zone_boss.global_position, UITheme.CRIMSON_BRIGHT, 26, 150.0, 4.0)
	_spawn_pixel_burst(_zone_boss.global_position, UITheme.IVORY, 18, 120.0, 3.0)

	_banner_label.text = "†  HEIR OF ASH SLAIN — %s  †" % bdata.display_name.to_upper()
	_banner_panel.visible = true
	Engine.time_scale = 0.22
	var zoom_in := create_tween().set_ignore_time_scale(true)
	zoom_in.tween_property(_camera, "zoom", Vector2(1.22, 1.22), 0.45)
	await get_tree().create_timer(1.05, true, false, true).timeout
	if not is_instance_valid(self):
		Engine.time_scale = 1.0
		return
	Engine.time_scale = 1.0
	_executing_kill_cam = false
	var zoom_out := create_tween()
	zoom_out.tween_property(_camera, "zoom", Vector2(1.0, 1.0), 0.35)

	var summary: Dictionary = GameState.record_boss_victory(
		bdata,
		not _player.took_damage,
		_boss_fight_time,
		_player.get_battle_telemetry()
	)
	_boss_hud.visible = false
	_player.target_boss = null
	if is_instance_valid(_zone_fog_gate):
		_zone_fog_gate.refresh_visual_state()

	# Spawn newly unlocked post-boss Bonfire and Ending Altar right inside the chamber!
	for bf: Dictionary in _zone_data.get("bonfires", []):
		if bf.get("requires_boss_defeated", &"") == bdata.id:
			_add_interactable(WorldInteractable.Kind.BONFIRE, bf["id"], bf["pos"], str(bf["name"]), bf)
	var altar: Dictionary = _zone_data.get("ending_altar", {})
	if not altar.is_empty() and altar.get("requires_boss_defeated", &"") == bdata.id:
		_add_interactable(WorldInteractable.Kind.ENDING_ALTAR, &"ending_altar", altar["pos"], "แท่นบูชามงกุฎเถ้าถ่าน", altar)

	AudioManager.play_bgm(_zone_data.get("bgm", &"sanctuary") as StringName)
	var tw_floor := create_tween()
	tw_floor.tween_property(_floor_layer, "modulate", _zone_data.get("tint", Color.WHITE) as Color, 0.8)

	var msg: String = "โค่น %s! +%d EXP | +%d Shards" % [bdata.display_name, int(summary["gained_exp"]), int(summary.get("gained_shards", 0))]
	if bool(summary.get("gained_crown", false)):
		msg += " | ★ เศษมงกุฎ (%d/4)" % GameState.crown_shards.size()
	if str(summary.get("granted_key_name", "")) != "":
		msg += " | ได้รับ: %s" % str(summary["granted_key_name"])
	if bool(summary.get("hardcore_met", false)):
		msg += " | ปลุก V2.0!"
	_show_banner(msg)


func _on_player_died() -> void:
	if _transitioning:
		return
	_transitioning = true
	var drop_pos: Vector2 = _player.global_position
	if _boss_fight_active and is_instance_valid(_zone_fog_gate):
		drop_pos = _zone_fog_gate.global_position + Vector2(-36.0, 0.0)
	var lost_exp: int = GameState.drop_bloodstain(GameState.current_zone_id, drop_pos)
	var died_msg: String = "YOU DIED — วิญญาณ %d EXP ตกอยู่จุดที่ตาย!" % lost_exp if lost_exp > 0 else "YOU DIED — กำลังหวนคืนสู่กองไฟล่าสุด..."
	_banner_label.text = "†  %s  †" % died_msg
	_banner_panel.visible = true

	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_interval(1.3)
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.45)
	await tw.finished
	if not is_instance_valid(self):
		return
	_respawn_at_last_bonfire_internal()
	var tw2 := create_tween().set_ignore_time_scale(true)
	tw2.tween_property(_fade_rect, "color:a", 0.0, 0.35)
	await tw2.finished
	_transitioning = false


func _respawn_at_last_bonfire() -> void:
	var pos: Vector2 = WorldCatalog.get_bonfire_spawn_pos(GameState.last_bonfire_zone_id, GameState.last_bonfire_id)
	_player.rest_at_bonfire()
	_transition_to_zone(GameState.last_bonfire_zone_id, &"", pos)


func _respawn_at_last_bonfire_internal() -> void:
	var pos: Vector2 = WorldCatalog.get_bonfire_spawn_pos(GameState.last_bonfire_zone_id, GameState.last_bonfire_id)
	_player.rest_at_bonfire()
	_load_zone(GameState.last_bonfire_zone_id, &"", pos)


func _on_projectile_requested(spawn_pos: Vector2, vel: Vector2, dmg: int, parryable: bool) -> void:
	var proj := BossProjectile.new()
	proj.global_position = spawn_pos
	proj.velocity = vel
	proj.damage = dmg
	proj.parryable = parryable
	proj.owner_boss = _zone_boss if _boss_fight_active else null
	proj.target_player = _player
	_ysort.add_child(proj)


func _on_boss_hazard_requested(spawn_pos: Vector2, radius: float, tick_damage: int) -> void:
	var hz := HazardZone.new()
	hz.global_position = spawn_pos
	hz.radius = radius
	hz.tick_damage = tick_damage
	hz.owner_boss = _zone_boss
	hz.target_player = _player
	_floor_layer.add_child(hz)


func _on_boss_aoe_impacted(world_pos: Vector2, radius: float) -> void:
	for p: DestructiblePillar in _pillars:
		if is_instance_valid(p) and not p.is_broken and p.global_position.distance_to(world_pos) <= radius:
			p.shatter()


func _on_boss_blink_performed(from_pos: Vector2, to_pos: Vector2) -> void:
	AudioManager.play_sfx(&"dodge", 0.08)
	_spawn_pixel_burst(from_pos, UITheme.CRIMSON_BRIGHT, 10, 90.0, 3.0)
	_spawn_pixel_burst(to_pos, UITheme.IVORY, 10, 90.0, 3.0)


func _on_pillar_shattered(world_pos: Vector2) -> void:
	AudioManager.play_sfx(&"heavy")
	_spawn_pixel_burst(world_pos, Color(0.62, 0.60, 0.70), 14, 110.0, 3.5)


func _on_knife_thrown(spawn_pos: Vector2, direction: Vector2) -> void:
	var knife := PlayerProjectile.new()
	knife.global_position = spawn_pos
	knife.velocity = direction.normalized() * 290.0
	knife.damage = 14 + int(GameState.stats[&"dex"]) * 2
	knife.posture_damage = 14.0
	knife.target_boss = _zone_boss if _boss_fight_active else null
	_ysort.add_child(knife)


func _on_perfect_dodge_succeeded(world_pos: Vector2) -> void:
	_spawn_pixel_burst(world_pos, UITheme.ICE_BLUE, 12, 120.0, 3.0)
	_trigger_slowmo(0.14, 0.38, 3.5)


func _on_guard_counter_landed(dmg: int) -> void:
	_trigger_hitstop(0.08, 7.0)
	_show_banner("GUARD COUNTER! -%d" % dmg)


func _on_parry_succeeded(_attacker: Node2D) -> void:
	_spawn_pixel_burst(_player.global_position, UITheme.IVORY, 14, 130.0, 3.0)
	_trigger_hitstop(0.08, 6.0)
	_show_banner("PERFECT PARRY!")


func _on_riposte_landed(dmg: int) -> void:
	_trigger_hitstop(0.10, 9.0)
	_show_banner("RIPOSTE CRITICAL! -%d" % dmg)


func _on_lock_on_changed(locked: bool) -> void:
	_spawn_floating_text("LOCK ON" if locked else "UNLOCK", UITheme.IVORY, _player.global_position + Vector2(0, -30))


func _on_weapon_swapped(new_weapon: WeaponData) -> void:
	var v2_tag: String = " [V2.0]" if GameState.is_weapon_awakened(new_weapon.id) else ""
	var up: int = GameState.get_weapon_upgrade_level(new_weapon.id)
	var plus_tag: String = " +%d" % up if up > 0 else ""
	_weapon_label.text = "Weapon [C]: %s%s%s" % [new_weapon.display_name, v2_tag, plus_tag]


func _on_skill_cooldown_changed(remaining: float, _total: float, skill_name: String) -> void:
	_skill_label.text = "Skill [E] %s: READY" % skill_name if remaining <= 0.0 else "Skill [E] %s: %.1fs" % [skill_name, remaining]


func _on_items_changed(physick_left: int, resin_left: int, knives_left: int, buffs_text: String) -> void:
	var base: String = "Mix[T]:%d | Resin[X]:%d | Knife[V]:%d" % [physick_left, resin_left, knives_left]
	_items_label.text = base if buffs_text == "" else "%s [%s]" % [base, buffs_text]


func _refresh_currency_hud() -> void:
	var gm_txt: String = " | [GM%s]" % (":อมตะ" if GameState.gm_god_mode else "") if GameState.gm_mode else ""
	_currency_label.text = "LV %d | EXP: %d | Shards: %d | มงกุฎ: %d/4%s" % [
		GameState.level,
		GameState.exp_points,
		GameState.upgrade_shards,
		GameState.crown_shards.size(),
		gm_txt,
	]


func _on_achievement_unlocked(ach_name: String, reward_shards: int) -> void:
	AudioManager.play_sfx(&"achievement")
	_show_banner("ปลดล็อกความสำเร็จ: %s (+%d Shards)" % [ach_name, reward_shards])


func _on_settings_changed() -> void:
	for p: DestructiblePillar in _pillars:
		if is_instance_valid(p):
			p.refresh_label_visibility()
	for it: WorldInteractable in _interactables:
		if is_instance_valid(it):
			it.queue_redraw()
	_player.queue_redraw()
	if is_instance_valid(_zone_boss):
		_zone_boss.queue_redraw()


func _on_touch_layout_edit_requested() -> void:
	_pause_menu.resume_game()
	_mobile_controls.enter_layout_edit_mode()


func _return_to_title() -> void:
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://scenes/main/title_screen.tscn")


func _trigger_hitstop(duration_sec: float, shake: float) -> void:
	if _executing_kill_cam:
		return
	if SettingsManager.screen_shake_enabled:
		_shake_strength = maxf(_shake_strength, shake)
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration_sec, true, false, true).timeout
	if not _executing_kill_cam:
		Engine.time_scale = 1.0


func _trigger_slowmo(duration_sec: float, scale_val: float, shake: float) -> void:
	if _executing_kill_cam:
		return
	if SettingsManager.screen_shake_enabled:
		_shake_strength = maxf(_shake_strength, shake)
	Engine.time_scale = scale_val
	await get_tree().create_timer(duration_sec, true, false, true).timeout
	if not _executing_kill_cam:
		Engine.time_scale = 1.0


func _show_banner(text: String) -> void:
	var formatted: String = "†  %s  †" % text
	_banner_label.text = formatted
	_banner_panel.visible = true
	await get_tree().create_timer(2.0, true, false, true).timeout
	if is_instance_valid(_banner_label) and _banner_label.text == formatted:
		_banner_label.text = ""
		_banner_panel.visible = false


func _spawn_floating_text(text: String, color: Color, world_pos: Vector2) -> void:
	var ft := FloatingText.new()
	ft.setup(text, color, world_pos)
	add_child(ft)


func _spawn_pixel_burst(world_pos: Vector2, color: Color, count: int = 10, speed: float = 95.0, size: float = 3.0) -> void:
	var burst := PixelBurst.new()
	burst.setup(world_pos, color, count, speed, 0.34, size)
	add_child(burst)
