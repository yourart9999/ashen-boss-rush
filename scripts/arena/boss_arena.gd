extends Node2D
## 2D Top-Down Boss Arena controller: builds 32x32 tile floor/pillars, wires Player + Boss, Hitstop, Camera, and HUD.

const ARENA_HALF_W: float = 240.0
const ARENA_HALF_H: float = 136.0

var _shake_strength: float = 0.0
var _battle_ended: bool = false
var _boss_data: BossData
var _pillar_labels: Array[Label] = []

@onready var _floor_layer: Node2D = %FloorLayer
@onready var _ysort: Node2D = %YSortEntities
@onready var _player: Player = %Player
@onready var _boss: BossBase = %Boss
@onready var _camera: Camera2D = %Camera2D
@onready var _mobile_controls: MobileControls = %MobileControls

@onready var _player_hp_bar: ProgressBar = %PlayerHPBar
@onready var _player_stamina_bar: ProgressBar = %PlayerStaminaBar
@onready var _flask_label: Label = %FlaskLabel
@onready var _skill_label: Label = %SkillLabel
@onready var _boss_name_label: Label = %BossNameLabel
@onready var _boss_hp_bar: ProgressBar = %BossHPBar
@onready var _boss_posture_bar: ProgressBar = %BossPostureBar
@onready var _banner_label: Label = %BannerLabel
@onready var _result_panel: PanelContainer = %ResultPanel
@onready var _result_label: Label = %ResultLabel
@onready var _btn_retry: Button = %BtnRetry
@onready var _btn_hub: Button = %BtnHub


func _ready() -> void:
	_boss_data = GameState.get_selected_boss()
	_build_arena_geometry()
	_wire_entities()
	_result_panel.visible = false
	_banner_label.text = ""
	_btn_retry.pressed.connect(func() -> void: get_tree().reload_current_scene())
	_btn_hub.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://scenes/main/hub_camp.tscn"))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_placeholders"):
		GameState.show_placeholder_labels = not GameState.show_placeholder_labels
		for lbl: Label in _pillar_labels:
			if is_instance_valid(lbl):
				lbl.visible = GameState.show_placeholder_labels
		_player.queue_redraw()
		_boss.queue_redraw()


func _build_arena_geometry() -> void:
	var floor_tex := load("res://assets/sprites/tiles_32/arena_floor.png") as Texture2D
	if floor_tex != null:
		for x: int in range(-256, 256, 32):
			for y: int in range(-160, 160, 32):
				var tile := Sprite2D.new()
				tile.texture = floor_tex
				tile.centered = false
				tile.position = Vector2(float(x), float(y))
				_floor_layer.add_child(tile)

	# 4 gothic 32x32 stone pillars for tactical positioning
	var pillar_tex := load("res://assets/sprites/tiles_32/arena_pillar.png") as Texture2D
	var pillar_positions: Array[Vector2] = [
		Vector2(-128, -64),
		Vector2(128, -64),
		Vector2(-128, 64),
		Vector2(128, 64),
	]
	for pos: Vector2 in pillar_positions:
		var body := StaticBody2D.new()
		body.position = pos
		body.collision_layer = 1
		var spr := Sprite2D.new()
		spr.texture = pillar_tex
		body.add_child(spr)
		var col := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(20, 16)
		col.shape = shape
		col.position = Vector2(0, 4)
		body.add_child(col)
		var tag := Label.new()
		tag.text = "[PILLAR 32x32]"
		tag.position = Vector2(-34, -26)
		tag.add_theme_font_size_override("font_size", 7)
		tag.visible = GameState.show_placeholder_labels
		body.add_child(tag)
		_pillar_labels.append(tag)
		_ysort.add_child(body)


func _wire_entities() -> void:
	_player.position = Vector2(-110, 0)
	_boss.position = Vector2(105, 0)
	_player.target_boss = _boss
	_boss.configure(_boss_data, _player)

	var mode_tag: String = " [HEROIC]" if GameState.heroic_mode else ""
	_boss_name_label.text = "%s%s — %s" % [_boss_data.display_name, mode_tag, _boss_data.subtitle]

	_player.hp_changed.connect(_on_player_hp_changed)
	_player.stamina_changed.connect(_on_player_stamina_changed)
	_player.flasks_changed.connect(_on_player_flasks_changed)
	_player.skill_cooldown_changed.connect(_on_skill_cooldown_changed)
	_player.combat_callout.connect(_spawn_floating_text)
	_player.parry_succeeded.connect(_on_parry_succeeded)
	_player.riposte_landed.connect(_on_riposte_landed)
	_player.died.connect(_on_player_died)

	_boss.hp_changed.connect(_on_boss_hp_changed)
	_boss.posture_changed.connect(_on_boss_posture_changed)
	_boss.phase_changed.connect(_on_boss_phase_changed)
	_boss.staggered_started.connect(_on_boss_staggered)
	_boss.damage_taken.connect(_on_boss_damage_taken)
	_boss.projectile_requested.connect(_on_boss_projectile_requested)
	_boss.died.connect(_on_boss_died)

	_mobile_controls.move_vector_changed.connect(func(v: Vector2) -> void: _player.mobile_move_vector = v)
	_mobile_controls.action_pressed.connect(func(act: StringName) -> void: _player.queue_action(act))

	_on_player_hp_changed(_player.hp, _player.max_hp)
	_on_player_stamina_changed(_player.stamina, _player.max_stamina)
	_on_player_flasks_changed(_player.flasks, _player.max_flasks)
	var w: WeaponData = GameState.get_equipped_weapon()
	_on_skill_cooldown_changed(0.0, w.skill_cooldown, w.skill_name)
	_on_boss_hp_changed(_boss.hp, _boss.max_hp)
	_on_boss_posture_changed(_boss.posture, _boss.max_posture)


func _spawn_floating_text(text: String, color: Color, world_pos: Vector2) -> void:
	var ft := FloatingText.new()
	ft.setup(text, color, world_pos)
	add_child(ft)


func _on_boss_damage_taken(amount: int, is_riposte: bool, world_pos: Vector2) -> void:
	var col: Color = Color(1.0, 0.85, 0.25) if is_riposte else Color(1.0, 0.96, 0.9)
	var txt: String = "RIPOSTE -%d!" % amount if is_riposte else "-%d" % amount
	_spawn_floating_text(txt, col, world_pos)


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


func _process(delta: float) -> void:
	# Keep player & boss inside arena bounds
	_player.position.x = clampf(_player.position.x, -ARENA_HALF_W, ARENA_HALF_W)
	_player.position.y = clampf(_player.position.y, -ARENA_HALF_H, ARENA_HALF_H)
	_boss.position.x = clampf(_boss.position.x, -ARENA_HALF_W, ARENA_HALF_W)
	_boss.position.y = clampf(_boss.position.y, -ARENA_HALF_H, ARENA_HALF_H)

	# Smooth camera weighted 25% toward the boss so both stay clearly framed
	var focus: Vector2 = _player.global_position.lerp(_boss.global_position, 0.25)
	_camera.global_position = _camera.global_position.lerp(focus, minf(delta * 8.0, 1.0))

	if _shake_strength > 0.0:
		_shake_strength = maxf(_shake_strength - delta * 24.0, 0.0)
		_camera.offset = Vector2(
			randf_range(-_shake_strength, _shake_strength),
			randf_range(-_shake_strength, _shake_strength)
		)
	else:
		_camera.offset = Vector2.ZERO


func _trigger_hitstop(duration_sec: float, shake: float) -> void:
	_shake_strength = maxf(_shake_strength, shake)
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration_sec, true, false, true).timeout
	Engine.time_scale = 1.0


func _show_banner(text: String) -> void:
	_banner_label.text = text
	await get_tree().create_timer(1.2).timeout
	if is_instance_valid(_banner_label) and _banner_label.text == text:
		_banner_label.text = ""


func _on_player_hp_changed(cur: int, maximum: int) -> void:
	_player_hp_bar.max_value = maximum
	_player_hp_bar.value = cur


func _on_player_stamina_changed(cur: float, maximum: float) -> void:
	_player_stamina_bar.max_value = maximum
	_player_stamina_bar.value = cur


func _on_player_flasks_changed(cur: int, maximum: int) -> void:
	_flask_label.text = "Flask [R]: %d / %d" % [cur, maximum]


func _on_boss_hp_changed(cur: int, maximum: int) -> void:
	_boss_hp_bar.max_value = maximum
	_boss_hp_bar.value = cur


func _on_boss_posture_changed(cur: float, maximum: float) -> void:
	_boss_posture_bar.max_value = maximum
	_boss_posture_bar.value = cur


func _on_parry_succeeded(_attacker: Node2D) -> void:
	_trigger_hitstop(0.08, 6.0)
	_show_banner("PERFECT PARRY!")


func _on_riposte_landed(dmg: int) -> void:
	_trigger_hitstop(0.10, 9.0)
	_show_banner("RIPOSTE CRITICAL! -%d" % dmg)


func _on_boss_staggered() -> void:
	_shake_strength = 7.0
	_show_banner("POSTURE BROKEN! กดตีเพื่อสวน RIPOSTE!")


func _on_boss_phase_changed(new_phase: int) -> void:
	_shake_strength = 10.0
	AudioManager.play_sfx(&"phase_roar")
	_show_banner("PHASE %d — บอสคลั่งแล้ว!" % new_phase)


func _on_boss_died() -> void:
	if _battle_ended:
		return
	_battle_ended = true
	AudioManager.play_sfx(&"victory")
	var summary: Dictionary = GameState.record_boss_victory(_boss_data, not _player.took_damage)
	var msg: String = "BOSS SLAIN — %s\nได้รับ +%d EXP" % [_boss_data.display_name, int(summary["gained_exp"])]
	if bool(summary.get("heroic", false)):
		msg += " (HEROIC 2x!)"
	if bool(summary["no_hit"]):
		msg += " (No-Hit +35%!)"
	var drop_id: StringName = summary.get("dropped_weapon_id", &"")
	if drop_id != &"":
		var w: WeaponData = GameState.get_weapon(drop_id)
		msg += "\nดรอปอาวุธ: [%s] %s" % [w.rarity_label(), w.display_name]
	_result_label.text = msg
	_result_panel.visible = true


func _on_player_died() -> void:
	if _battle_ended:
		return
	_battle_ended = true
	var summary: Dictionary = GameState.record_boss_defeat(_boss_data, _boss.get_hp_damage_ratio())
	_result_label.text = "YOU DIED\nได้รับ EXP ปลอบใจ +%d EXP จากความเสียหายที่ทำได้" % int(summary["gained_exp"])
	_result_panel.visible = true
