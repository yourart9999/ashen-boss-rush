extends Node2D
## 2D Top-Down Boss Arena controller: Dynamic BGM, Slow-Mo Boss Execution (#19), Perfect Dodge, Guard Counter, Phase 2 Arena Shift (#10), Throwing Knives, Parry Timing Meter (#20), Hardcore Kill V2.0, and Touch Layout Editor (#16).

const ARENA_HALF_W: float = 240.0
const ARENA_HALF_H: float = 136.0

var _shake_strength: float = 0.0
var _battle_ended: bool = false
var _executing_kill_cam: bool = false
var _battle_time: float = 0.0
var _training_parry_streak: int = 0
var _boss_data: BossData
var _pillars: Array[DestructiblePillar] = []

@onready var _floor_layer: Node2D = %FloorLayer
@onready var _ysort: Node2D = %YSortEntities
@onready var _player: Player = %Player
@onready var _boss: BossBase = %Boss
@onready var _camera: Camera2D = %Camera2D
@onready var _mobile_controls: MobileControls = %MobileControls
@onready var _pause_menu: PauseMenu = %PauseMenu

@onready var _player_hp_bar: ProgressBar = %PlayerHPBar
@onready var _player_stamina_bar: ProgressBar = %PlayerStaminaBar
@onready var _weapon_label: Label = %WeaponLabel
@onready var _flask_label: Label = %FlaskLabel
@onready var _skill_label: Label = %SkillLabel
@onready var _items_label: Label = %ItemsLabel
@onready var _gauntlet_label: Label = %GauntletLabel
@onready var _timing_label: Label = %TimingLabel
@onready var _btn_pause: Button = %BtnPause
@onready var _boss_name_label: Label = %BossNameLabel
@onready var _boss_hp_bar: ProgressBar = %BossHPBar
@onready var _boss_posture_bar: ProgressBar = %BossPostureBar
@onready var _banner_panel: PanelContainer = %BannerPanel
@onready var _banner_label: Label = %BannerLabel
@onready var _result_panel: PanelContainer = %ResultPanel
@onready var _result_label: Label = %ResultLabel
@onready var _btn_next_boss: Button = %BtnNextBoss
@onready var _btn_retry: Button = %BtnRetry
@onready var _btn_hub: Button = %BtnHub


func _ready() -> void:
	_boss_data = GameState.get_selected_boss()
	GameState.record_boss_attempt(_boss_data)
	AudioManager.play_bgm(&"boss_p1")
	_apply_hud_theme()
	_build_arena_geometry()
	_wire_entities()
	_result_panel.visible = false
	_btn_next_boss.visible = false
	_banner_panel.visible = false
	_banner_label.text = ""
	_timing_label.visible = GameState.training_mode
	if GameState.training_mode:
		_timing_label.text = "† Parry Timing Meter: กด F ตอนวงสีขาววาบเพื่อฝึกจับจังหวะ †"

	_btn_pause.pressed.connect(func() -> void: _pause_menu.toggle_pause())
	_pause_menu.retry_requested.connect(func() -> void: get_tree().reload_current_scene())
	_pause_menu.hub_requested.connect(_return_to_hub)
	_btn_next_boss.pressed.connect(_on_next_gauntlet_boss)
	_btn_retry.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_btn_hub.pressed.connect(_return_to_hub)
	SettingsManager.settings_changed.connect(_on_settings_changed)
	SettingsManager.touch_layout_edit_requested.connect(_on_touch_layout_edit_requested)
	GameState.achievement_unlocked.connect(_on_achievement_unlocked)
	_update_gauntlet_label()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if SettingsManager.touch_layout_edit_requested.is_connected(_on_touch_layout_edit_requested):
		SettingsManager.touch_layout_edit_requested.disconnect(_on_touch_layout_edit_requested)
	if GameState.achievement_unlocked.is_connected(_on_achievement_unlocked):
		GameState.achievement_unlocked.disconnect(_on_achievement_unlocked)


func _apply_hud_theme() -> void:
	UITheme.style_progress_bar(_player_hp_bar, UITheme.CRIMSON, UITheme.IVORY, UITheme.CRIMSON_BRIGHT)
	UITheme.style_progress_bar(_player_stamina_bar, UITheme.ROYAL_BLUE, UITheme.ICE_BLUE, UITheme.ICE_BLUE)
	UITheme.style_progress_bar(_boss_hp_bar, Color(0.56, 0.10, 0.14, 1.0), UITheme.IVORY, UITheme.CRIMSON_BRIGHT)
	UITheme.style_progress_bar(_boss_posture_bar, UITheme.IVORY, UITheme.STEEL_BORDER, Color.WHITE, Color(0.05, 0.06, 0.09, 0.95))
	UITheme.style_panel(_banner_panel, UITheme.CRIMSON, Color(0.05, 0.045, 0.06, 0.90))
	UITheme.style_panel(_result_panel, UITheme.CRIMSON, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_next_boss)
	UITheme.style_crimson_button(_btn_retry)
	UITheme.style_ice_button(_btn_hub)
	UITheme.style_ice_button(_btn_pause)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause") and not _battle_ended:
		_pause_menu.toggle_pause()
		return
	if event.is_action_pressed(&"toggle_placeholders"):
		SettingsManager.set_placeholder_labels(not SettingsManager.show_placeholder_labels)
	elif event.is_action_pressed(&"gm_god_toggle"):
		GameState.toggle_gm_god_mode()
		_update_gauntlet_label()
		_show_banner("GM อมตะ: เปิดแล้ว!" if GameState.gm_god_mode else "GM อมตะ: ปิดแล้ว")
	elif event.is_action_pressed(&"gm_toggle"):
		GameState.set_gm_mode(not GameState.gm_mode)
		_update_gauntlet_label()
		_show_banner("โหมด GM: เปิด!" if GameState.gm_mode else "โหมด GM: ปิด")


func _on_touch_layout_edit_requested() -> void:
	_pause_menu.resume_game()
	_mobile_controls.enter_layout_edit_mode()


func _on_achievement_unlocked(ach_name: String, reward_shards: int) -> void:
	AudioManager.play_sfx(&"achievement")
	_show_banner("ปลดล็อกความสำเร็จ: %s (+%d Shards)" % [ach_name, reward_shards])


func _on_settings_changed() -> void:
	for p: DestructiblePillar in _pillars:
		if is_instance_valid(p):
			p.refresh_label_visibility()
	_player.queue_redraw()
	_boss.queue_redraw()


func _build_arena_geometry() -> void:
	_floor_layer.modulate = _boss_data.arena_tint
	var floor_tex := load("res://assets/sprites/tiles_32/arena_floor.png") as Texture2D
	if floor_tex != null:
		for x: int in range(-256, 256, 32):
			for y: int in range(-160, 160, 32):
				var tile := Sprite2D.new()
				tile.texture = floor_tex
				tile.centered = false
				tile.position = Vector2(float(x), float(y))
				_floor_layer.add_child(tile)

	var pillar_tex := load("res://assets/sprites/tiles_32/arena_pillar.png") as Texture2D
	var pillar_positions: Array[Vector2] = [
		Vector2(-128, -64),
		Vector2(128, -64),
		Vector2(-128, 64),
		Vector2(128, 64),
	]
	for pos: Vector2 in pillar_positions:
		var pillar := DestructiblePillar.new()
		pillar.setup(pos, pillar_tex)
		pillar.shattered.connect(_on_pillar_shattered)
		_pillars.append(pillar)
		_ysort.add_child(pillar)


func _wire_entities() -> void:
	_player.position = Vector2(-110, 0)
	_boss.position = Vector2(105, 0)
	_player.target_boss = _boss
	_boss.configure(_boss_data, _player)
	_boss.is_locked_on = _player.lock_on_enabled

	var mode_tag: String = " [HEROIC]" if GameState.heroic_mode else ""
	var ng_tag: String = " [NG+%d]" % GameState.ng_plus_level if (GameState.ng_plus_level > 0 and not GameState.training_mode) else ""
	_boss_name_label.text = "%s%s%s — %s" % [_boss_data.display_name, mode_tag, ng_tag, _boss_data.subtitle]

	_player.hp_changed.connect(_on_player_hp_changed)
	_player.stamina_changed.connect(_on_player_stamina_changed)
	_player.flasks_changed.connect(_on_player_flasks_changed)
	_player.skill_cooldown_changed.connect(_on_skill_cooldown_changed)
	_player.items_changed.connect(_on_items_changed)
	_player.weapon_swapped.connect(_on_weapon_swapped)
	_player.lock_on_changed.connect(_on_lock_on_changed)
	_player.dodge_started.connect(_on_player_dodge_started)
	_player.perfect_dodge_succeeded.connect(_on_perfect_dodge_succeeded)
	_player.guard_counter_landed.connect(_on_guard_counter_landed)
	_player.knife_thrown.connect(_on_knife_thrown)
	_player.parry_timing_feedback.connect(_on_parry_timing_feedback)
	_player.combat_callout.connect(_spawn_floating_text)
	_player.parry_succeeded.connect(_on_parry_succeeded)
	_player.riposte_landed.connect(_on_riposte_landed)
	_player.died.connect(_on_player_died)

	_boss.hp_changed.connect(_on_boss_hp_changed)
	_boss.posture_changed.connect(_on_boss_posture_changed)
	_boss.phase_changed.connect(_on_boss_phase_changed)
	_boss.phase_shift_shockwave.connect(_on_boss_phase_shift_shockwave)
	_boss.staggered_started.connect(_on_boss_staggered)
	_boss.damage_taken.connect(_on_boss_damage_taken)
	_boss.bleed_triggered.connect(_on_boss_bleed_triggered)
	_boss.attack_resolved.connect(_on_boss_attack_resolved)
	_boss.projectile_requested.connect(_on_boss_projectile_requested)
	_boss.hazard_requested.connect(_on_boss_hazard_requested)
	_boss.aoe_impacted.connect(_on_boss_aoe_impacted)
	_boss.blink_performed.connect(_on_boss_blink_performed)
	_boss.died.connect(_on_boss_died)

	_mobile_controls.move_vector_changed.connect(func(v: Vector2) -> void: _player.mobile_move_vector = v)
	_mobile_controls.action_pressed.connect(func(act: StringName) -> void: _player.queue_action(act))
	_mobile_controls.guard_changed.connect(func(held: bool) -> void: _player.mobile_guard_held = held)

	_on_player_hp_changed(_player.hp, _player.max_hp)
	_on_player_stamina_changed(_player.stamina, _player.max_stamina)
	_on_player_flasks_changed(_player.flasks, _player.max_flasks)
	var w: WeaponData = GameState.get_equipped_weapon()
	_on_weapon_swapped(w)
	_on_skill_cooldown_changed(0.0, w.skill_cooldown, w.skill_name)
	_on_items_changed(_player.physick_charges, GameState.resin_count, GameState.knife_count, "")
	_on_boss_hp_changed(_boss.hp, _boss.max_hp)
	_on_boss_posture_changed(_boss.posture, _boss.max_posture)


func _on_weapon_swapped(new_weapon: WeaponData) -> void:
	var v2_tag: String = " [V2.0]" if GameState.is_weapon_awakened(new_weapon.id) else ""
	var up: int = GameState.get_weapon_upgrade_level(new_weapon.id)
	var plus_tag: String = " +%d" % up if up > 0 else ""
	var sec: WeaponData = GameState.get_secondary_weapon()
	var swap_hint: String = " -> %s" % sec.display_name if sec != null else ""
	_weapon_label.text = "Weapon [C]: %s%s%s%s" % [new_weapon.display_name, v2_tag, plus_tag, swap_hint]


func _on_items_changed(physick_left: int, resin_left: int, knives_left: int, buffs_text: String) -> void:
	var base: String = "Mix[T]:%d | Resin[X]:%d | Knife[V]:%d" % [physick_left, resin_left, knives_left]
	_items_label.text = base if buffs_text == "" else "%s  [%s]" % [base, buffs_text]


func _on_parry_timing_feedback(msg: String) -> void:
	if GameState.training_mode:
		_timing_label.visible = true
		_timing_label.text = "† Timing Meter: %s †" % msg


func _on_knife_thrown(spawn_pos: Vector2, direction: Vector2) -> void:
	var knife := PlayerProjectile.new()
	knife.global_position = spawn_pos
	knife.velocity = direction.normalized() * 290.0
	knife.damage = 14 + int(GameState.stats[&"dex"]) * 2
	knife.posture_damage = 14.0
	knife.target_boss = _boss
	_ysort.add_child(knife)


func _on_perfect_dodge_succeeded(world_pos: Vector2) -> void:
	_spawn_pixel_burst(world_pos, UITheme.ICE_BLUE, 12, 120.0, 3.0)
	_trigger_slowmo(0.14, 0.38, 3.5)


func _on_guard_counter_landed(dmg: int) -> void:
	_spawn_pixel_burst(_boss.global_position, UITheme.ICE_BLUE, 14, 130.0, 3.5)
	_trigger_hitstop(0.08, 7.0)
	_show_banner("GUARD COUNTER! -%d" % dmg)


func _on_boss_phase_shift_shockwave(origin: Vector2) -> void:
	_player.apply_shockwave_push(origin, 230.0)
	var tw := create_tween()
	tw.tween_property(_floor_layer, "modulate", _boss_data.phase2_arena_tint, 0.75)
	AudioManager.play_bgm(&"boss_p2")


func _on_pillar_shattered(world_pos: Vector2) -> void:
	AudioManager.play_sfx(&"heavy")
	_spawn_pixel_burst(world_pos, Color(0.62, 0.60, 0.70), 14, 110.0, 3.5)
	_spawn_floating_text("PILLAR SHATTERED!", Color(0.85, 0.82, 0.92), world_pos + Vector2(0, -18))


func _on_boss_hazard_requested(spawn_pos: Vector2, radius: float, tick_damage: int) -> void:
	var hz := HazardZone.new()
	hz.global_position = spawn_pos
	hz.radius = radius
	hz.tick_damage = tick_damage
	hz.owner_boss = _boss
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


func _spawn_floating_text(text: String, color: Color, world_pos: Vector2) -> void:
	var ft := FloatingText.new()
	ft.setup(text, color, world_pos)
	add_child(ft)


func _spawn_pixel_burst(world_pos: Vector2, color: Color, count: int = 10, speed: float = 95.0, size: float = 3.0) -> void:
	var burst := PixelBurst.new()
	burst.setup(world_pos, color, count, speed, 0.34, size)
	add_child(burst)


func _on_lock_on_changed(locked: bool) -> void:
	_boss.is_locked_on = locked
	_boss.queue_redraw()
	_spawn_floating_text("LOCK ON" if locked else "UNLOCK", UITheme.IVORY, _player.global_position + Vector2(0, -30))


func _on_player_dodge_started(world_pos: Vector2) -> void:
	_spawn_pixel_burst(world_pos, UITheme.ICE_BLUE, 6, 55.0, 2.0)


func _on_boss_damage_taken(amount: int, is_riposte: bool, world_pos: Vector2) -> void:
	var col: Color = Color(0.95, 0.86, 0.52) if is_riposte else UITheme.IVORY
	var txt: String = "RIPOSTE -%d!" % amount if is_riposte else "-%d" % amount
	_spawn_floating_text(txt, col, world_pos)
	_spawn_pixel_burst(_boss.global_position, UITheme.CRIMSON_BRIGHT if not is_riposte else UITheme.IVORY, 12 if is_riposte else 7, 115.0 if is_riposte else 80.0)


func _on_boss_bleed_triggered(dmg: int, world_pos: Vector2) -> void:
	AudioManager.play_sfx(&"bleed")
	SettingsManager.trigger_haptic(45)
	_spawn_floating_text("BLEED! -%d" % dmg, UITheme.CRIMSON_BRIGHT, world_pos)
	_spawn_pixel_burst(_boss.global_position, UITheme.CRIMSON, 18, 145.0, 4.0)
	_show_banner("BLOOD LOSS! -%d" % dmg)


func _on_boss_attack_resolved(outcome: StringName, _parryable: bool) -> void:
	if not GameState.training_mode:
		return
	if outcome == &"parried":
		_training_parry_streak += 1
	elif outcome == &"hit":
		_training_parry_streak = 0
	_update_gauntlet_label()


func _on_boss_projectile_requested(spawn_pos: Vector2, vel: Vector2, dmg: int, parryable: bool) -> void:
	var proj := BossProjectile.new()
	proj.global_position = spawn_pos
	proj.velocity = vel
	proj.damage = dmg
	proj.parryable = parryable
	proj.owner_boss = _boss
	proj.target_player = _player
	_ysort.add_child(proj)


func _on_skill_cooldown_changed(remaining: float, _total: float, skill_name: String) -> void:
	if remaining <= 0.0:
		_skill_label.text = "Skill [E] %s: READY" % skill_name
	else:
		_skill_label.text = "Skill [E] %s: %.1fs" % [skill_name, remaining]


func _update_gauntlet_label() -> void:
	var gm_txt: String = ""
	if GameState.gm_mode:
		gm_txt = "  |  [GM: อมตะ]" if GameState.gm_god_mode else "  |  [GM]"
	if GameState.training_mode:
		_gauntlet_label.visible = true
		_gauntlet_label.text = "TRAINING (อมตะ) | Parry Streak: %d%s" % [_training_parry_streak, gm_txt]
	elif GameState.gauntlet_active:
		var total_t: float = GameState.gauntlet_elapsed_sec + _battle_time
		_gauntlet_label.visible = true
		_gauntlet_label.text = "BOSS RUSH %d/%d | %.1f วิ%s" % [
			GameState.gauntlet_index + 1,
			GameState.get_crown_bosses().size(),
			total_t,
			gm_txt,
		]
	elif GameState.gm_mode:
		_gauntlet_label.visible = true
		_gauntlet_label.text = "† โหมด GM: %s (F10 สลับอมตะ)" % ("อมตะเปิดอยู่" if GameState.gm_god_mode else "อมตะปิดอยู่")
	else:
		_gauntlet_label.visible = false


func _process(delta: float) -> void:
	if not _battle_ended:
		_battle_time += delta
		if GameState.gauntlet_active:
			_update_gauntlet_label()

	_player.position.x = clampf(_player.position.x, -ARENA_HALF_W, ARENA_HALF_W)
	_player.position.y = clampf(_player.position.y, -ARENA_HALF_H, ARENA_HALF_H)
	_boss.position.x = clampf(_boss.position.x, -ARENA_HALF_W, ARENA_HALF_W)
	_boss.position.y = clampf(_boss.position.y, -ARENA_HALF_H, ARENA_HALF_H)

	var focus: Vector2
	if _executing_kill_cam:
		focus = _boss.global_position
	else:
		var weight: float = 0.25 if _player.lock_on_enabled else 0.08
		focus = _player.global_position.lerp(_boss.global_position, weight)
	_camera.global_position = _camera.global_position.lerp(focus, minf(delta * 8.0, 1.0))

	if _shake_strength > 0.0 and SettingsManager.screen_shake_enabled:
		_shake_strength = maxf(_shake_strength - delta * 24.0, 0.0)
		_camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		_shake_strength = 0.0
		_camera.offset = Vector2.ZERO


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
	await get_tree().create_timer(1.3, true, false, true).timeout
	if is_instance_valid(_banner_label) and _banner_label.text == formatted:
		_banner_label.text = ""
		_banner_panel.visible = false


func _on_player_hp_changed(cur: int, maximum: int) -> void:
	_player_hp_bar.max_value = maximum
	_player_hp_bar.value = cur


func _on_player_stamina_changed(cur: float, maximum: float) -> void:
	_player_stamina_bar.max_value = maximum
	_player_stamina_bar.value = cur


func _on_player_flasks_changed(cur: int, maximum: int) -> void:
	_flask_label.text = "Flask [R]: %d / %d" % [cur, maximum]
	_mobile_controls.set_flask_count(cur)


func _on_boss_hp_changed(cur: int, maximum: int) -> void:
	_boss_hp_bar.max_value = maximum
	_boss_hp_bar.value = cur


func _on_boss_posture_changed(cur: float, maximum: float) -> void:
	_boss_posture_bar.max_value = maximum
	_boss_posture_bar.value = cur


func _on_parry_succeeded(_attacker: Node2D) -> void:
	_spawn_pixel_burst(_player.global_position, UITheme.IVORY, 14, 130.0, 3.0)
	_trigger_hitstop(0.08, 6.0)
	_show_banner("PERFECT PARRY!")


func _on_riposte_landed(dmg: int) -> void:
	_trigger_hitstop(0.10, 9.0)
	_show_banner("RIPOSTE CRITICAL! -%d" % dmg)


func _on_boss_staggered() -> void:
	if SettingsManager.screen_shake_enabled:
		_shake_strength = 7.0
	_spawn_pixel_burst(_boss.global_position, UITheme.IVORY, 14, 110.0, 3.0)
	_show_banner("POSTURE BROKEN! กดตีเพื่อสวน RIPOSTE!")


func _on_boss_phase_changed(new_phase: int) -> void:
	if SettingsManager.screen_shake_enabled:
		_shake_strength = 10.0
	AudioManager.play_sfx(&"phase_roar")
	_spawn_pixel_burst(_boss.global_position, UITheme.CRIMSON_BRIGHT, 24, 155.0, 4.0)
	_show_banner("PHASE %d — บอสคลั่งแล้ว!" % new_phase)


func _on_boss_died() -> void:
	if _battle_ended:
		return
	_battle_ended = true
	_executing_kill_cam = true
	AudioManager.play_sfx(&"victory")
	_spawn_pixel_burst(_boss.global_position, UITheme.CRIMSON_BRIGHT, 26, 150.0, 4.0)
	_spawn_pixel_burst(_boss.global_position, UITheme.IVORY, 18, 120.0, 3.0)

	# Cinematic Slow-Mo Boss Execution (#19)
	_banner_label.text = "†  BOSS SLAIN — %s  †" % _boss_data.display_name.to_upper()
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
		_boss_data,
		not _player.took_damage,
		_battle_time,
		_player.get_battle_telemetry()
	)
	var msg: String = "BOSS SLAIN — %s\nได้รับ +%d EXP | +%d Shards" % [
		_boss_data.display_name,
		int(summary["gained_exp"]),
		int(summary.get("gained_shards", 0)),
	]
	if bool(summary.get("heroic", false)):
		msg += " (HEROIC 2x!)"
	if bool(summary["no_hit"]):
		msg += " (No-Hit +35%!)"
	if bool(summary.get("hardcore_met", false)):
		msg += "\n★ HARDCORE KILL สำเร็จ! +25% EXP & ปลุกอาวุธ [V2.0]!"
	if bool(summary.get("gained_tear", false)):
		msg += "\n† ได้รับ +1 Ashen Tear (ใช้อัปเกรดขวดยาที่กองไฟ)"
	if bool(summary.get("gauntlet_completed", false)):
		msg += "\n★ พิชิต BOSS RUSH ครบ 4 ตัว! เวลา %.1f วิ" % float(summary.get("gauntlet_time", 0.0))
	if bool(summary.get("unlocked_new_ng", false)):
		msg += "\n★★ ปลดล็อกระดับ NG+%d แล้ว! ★★" % int(summary.get("max_unlocked_ng_plus", 1))
	var drop_id: StringName = summary.get("dropped_weapon_id", &"")
	if drop_id != &"":
		var w: WeaponData = GameState.get_weapon(drop_id)
		msg += "\nดรอปอาวุธ: [%s] %s%s" % [
			w.rarity_label(),
			w.display_name,
			" (ซ้ำ -> โบนัส Shards!)" if bool(summary.get("is_duplicate_drop", false)) else " (ใหม่!)",
		]
	_result_label.text = msg
	_btn_next_boss.visible = GameState.has_next_gauntlet_boss()
	_btn_retry.visible = not _btn_next_boss.visible
	_result_panel.visible = true


func _on_player_died() -> void:
	if _battle_ended:
		return
	_battle_ended = true
	var summary: Dictionary = GameState.record_boss_defeat(_boss_data, _boss.get_hp_damage_ratio())
	_result_label.text = "YOU DIED\nได้รับ EXP ปลอบใจ +%d EXP จากความเสียหายที่ทำได้" % int(summary["gained_exp"])
	_btn_next_boss.visible = false
	_btn_retry.visible = true
	_result_panel.visible = true


func _on_next_gauntlet_boss() -> void:
	if GameState.advance_gauntlet():
		get_tree().reload_current_scene()


func _return_to_hub() -> void:
	Engine.time_scale = 1.0
	GameState.gauntlet_active = false
	GameState.training_mode = false
	get_tree().change_scene_to_file("res://scenes/main/hub_camp.tscn")
