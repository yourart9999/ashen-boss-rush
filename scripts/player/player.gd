class_name Player
extends CharacterBody2D
## 2D Top-Down 360-degree Souls-like player: 3-Hit Combo, Weapon Skill, Guard/Block, Dodge i-frames, Parry/Deflect, Riposte, Talismans, and Mobile Touch support.

signal hp_changed(current: int, maximum: int)
signal stamina_changed(current: float, maximum: float)
signal flasks_changed(current: int, maximum: int)
signal skill_cooldown_changed(remaining: float, total: float, skill_name: String)
signal parry_succeeded(boss: Node2D)
signal riposte_landed(damage: int)
signal dodge_started(world_pos: Vector2)
signal lock_on_changed(locked: bool)
signal combat_callout(text: String, color: Color, world_pos: Vector2)
signal died

enum State {
	IDLE_MOVE,
	ATTACK_LIGHT,
	ATTACK_HEAVY,
	SKILL,
	DODGE,
	PARRY,
	HEAL,
	HURT,
	GUARD_BROKEN,
	DEAD,
}

const MOVE_SPEED: float = 114.0
const DODGE_SPEED: float = 248.0
const DODGE_DURATION: float = 0.30
const DODGE_IFRAMES: float = 0.24
const DODGE_STAMINA: float = 20.0
const PARRY_DURATION: float = 0.34
const PARRY_ACTIVE_PC: float = 0.18
const PARRY_ACTIVE_MOBILE: float = 0.23
const PARRY_STAMINA: float = 12.0
const HEAL_DURATION: float = 0.48
const STAMINA_REGEN: float = 34.0
const STAMINA_REGEN_DELAY: float = 0.55
const INPUT_BUFFER_TIME: float = 0.15
const COMBO_RESET_TIME: float = 0.70

var state: State = State.IDLE_MOVE
var max_hp: int = 100
var hp: int = 100
var max_stamina: float = 80.0
var stamina: float = 80.0
var flasks: int = 3
var max_flasks: int = 3
var took_damage: bool = false
var lock_on_enabled: bool = true
var is_guarding: bool = false

var facing: Vector2 = Vector2.RIGHT
var mobile_move_vector: Vector2 = Vector2.ZERO
var mobile_guard_held: bool = false
var target_boss: Node2D = null

var _bonuses: Dictionary = {}
var _state_timer: float = 0.0
var _iframe_timer: float = 0.0
var _parry_active_timer: float = 0.0
var _stamina_delay_timer: float = 0.0
var _skill_cd_timer: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _dodge_dir: Vector2 = Vector2.RIGHT
var _attack_hit_applied: bool = false
var _buffered_action: StringName = &""
var _buffer_timer: float = 0.0
var _slash_visual_timer: float = 0.0
var _slash_is_skill: bool = false
var _parry_flash_timer: float = 0.0

@onready var _sprite: Sprite2D = %Sprite2D


func _ready() -> void:
	_bonuses = GameState.get_talisman_bonuses()
	max_hp = GameState.get_max_hp()
	hp = max_hp
	max_stamina = GameState.get_max_stamina()
	stamina = max_stamina
	lock_on_enabled = SettingsManager.auto_lock_on
	var weapon: WeaponData = GameState.get_equipped_weapon()
	hp_changed.emit(hp, max_hp)
	stamina_changed.emit(stamina, max_stamina)
	flasks_changed.emit(flasks, max_flasks)
	skill_cooldown_changed.emit(0.0, weapon.skill_cooldown, weapon.skill_name)
	lock_on_changed.emit(lock_on_enabled)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.DEAD:
		return
	if event.is_action_pressed(&"lock_on"):
		lock_on_enabled = not lock_on_enabled
		lock_on_changed.emit(lock_on_enabled)
		return
	if event.is_action_pressed(&"dodge"):
		queue_action(&"dodge")
	elif event.is_action_pressed(&"parry"):
		queue_action(&"parry")
	elif event.is_action_pressed(&"weapon_skill"):
		queue_action(&"weapon_skill")
	elif event.is_action_pressed(&"attack_light"):
		queue_action(&"attack_light")
	elif event.is_action_pressed(&"attack_heavy"):
		queue_action(&"attack_heavy")
	elif event.is_action_pressed(&"heal"):
		queue_action(&"heal")


func queue_action(action_name: StringName) -> void:
	if state == State.DEAD:
		return
	_buffered_action = action_name
	_buffer_timer = INPUT_BUFFER_TIME


func is_invulnerable() -> bool:
	return _iframe_timer > 0.0 or state == State.DEAD


func is_parrying() -> bool:
	return state == State.PARRY and _parry_active_timer > 0.0


func receive_boss_attack(damage: int, parryable: bool, attacker: Node2D) -> StringName:
	if state == State.DEAD:
		return &"ignored"
	if is_parrying() and parryable:
		_parry_flash_timer = 0.25
		_iframe_timer = 0.24
		stamina = minf(stamina + 22.0, max_stamina)
		stamina_changed.emit(stamina, max_stamina)
		var leech: int = int(_bonuses.get("lifesteal_on_parry_riposte", 0))
		if leech > 0 and hp < max_hp:
			hp = mini(hp + leech, max_hp)
			hp_changed.emit(hp, max_hp)
			combat_callout.emit("+%d HP" % leech, Color(0.5, 1.0, 0.6), global_position + Vector2(18, -22))
		AudioManager.play_sfx(&"parry", 0.04)
		SettingsManager.trigger_haptic(40)
		combat_callout.emit("PARRY!", Color(1.0, 0.92, 0.4), global_position + Vector2(0, -28))
		parry_succeeded.emit(attacker)
		queue_redraw()
		return &"parried"
	if is_invulnerable():
		combat_callout.emit("DODGE!", Color(0.55, 0.88, 1.0), global_position + Vector2(0, -24))
		return &"dodged"

	# Shield Block (reduces damage at the cost of Stamina; cannot cleanly block unparryable red AoE without guard break risk)
	if is_guarding and state == State.IDLE_MOVE and stamina >= 6.0:
		var g: Dictionary = CombatMath.calc_guard_result(
			damage,
			float(_bonuses.get("guard_damage_reduction_bonus", 0.0)),
			float(_bonuses.get("guard_stamina_mult", 1.0)) * (1.5 if not parryable else 1.0)
		)
		var g_dmg: int = int(g["hp_damage"])
		var g_stam: float = float(g["stamina_cost"])
		stamina = maxf(stamina - g_stam, 0.0)
		_stamina_delay_timer = STAMINA_REGEN_DELAY
		stamina_changed.emit(stamina, max_stamina)
		_apply_hp_damage(g_dmg)
		if stamina <= 0.1:
			state = State.GUARD_BROKEN
			_state_timer = 0.52
			is_guarding = false
			AudioManager.play_sfx(&"guard_break")
			SettingsManager.trigger_haptic(60)
			combat_callout.emit("GUARD BREAK!", Color(1.0, 0.45, 0.25), global_position + Vector2(0, -28))
		else:
			AudioManager.play_sfx(&"block")
			SettingsManager.trigger_haptic(20)
			combat_callout.emit("BLOCK -%d" % g_dmg, Color(0.55, 0.82, 1.0), global_position + Vector2(0, -26))
		if is_instance_valid(attacker):
			velocity = (global_position - attacker.global_position).normalized() * 85.0
		return &"blocked"

	if GameState.gm_mode and GameState.gm_god_mode:
		combat_callout.emit("IMMORTAL!", Color(0.92, 0.86, 0.72), global_position + Vector2(0, -28))
		return &"dodged"

	took_damage = true
	AudioManager.play_sfx(&"hurt")
	SettingsManager.trigger_haptic(55)
	combat_callout.emit("-%d" % damage, Color(1.0, 0.35, 0.35), global_position + Vector2(0, -26))
	_sprite.modulate = Color(1.0, 0.35, 0.35)
	_apply_hp_damage(damage)
	if state != State.DEAD:
		state = State.HURT
		_state_timer = 0.22
		if is_instance_valid(attacker):
			velocity = (global_position - attacker.global_position).normalized() * 140.0
	return &"hit"


func _apply_hp_damage(amount: int) -> void:
	if GameState.gm_mode and GameState.gm_god_mode:
		return
	if amount > 0:
		took_damage = true
	hp = maxi(hp - amount, 0)
	if hp <= 0 and GameState.training_mode:
		hp = max_hp
		hp_changed.emit(hp, max_hp)
		combat_callout.emit("TRAINING REFILL", Color(0.55, 1.0, 0.7), global_position + Vector2(0, -34))
		return
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		state = State.DEAD
		velocity = Vector2.ZERO
		died.emit()


func _physics_process(delta: float) -> void:
	var weapon: WeaponData = GameState.get_equipped_weapon()
	if _iframe_timer > 0.0:
		_iframe_timer = maxf(_iframe_timer - delta, 0.0)
	if _parry_active_timer > 0.0:
		_parry_active_timer = maxf(_parry_active_timer - delta, 0.0)
	if _slash_visual_timer > 0.0:
		_slash_visual_timer = maxf(_slash_visual_timer - delta, 0.0)
		queue_redraw()
	if _parry_flash_timer > 0.0:
		_parry_flash_timer = maxf(_parry_flash_timer - delta, 0.0)
		queue_redraw()
	if _buffer_timer > 0.0:
		_buffer_timer = maxf(_buffer_timer - delta, 0.0)
		if _buffer_timer <= 0.0:
			_buffered_action = &""
	if _combo_reset_timer > 0.0:
		_combo_reset_timer = maxf(_combo_reset_timer - delta, 0.0)
		if _combo_reset_timer <= 0.0:
			_combo_step = 0
	if _skill_cd_timer > 0.0:
		_skill_cd_timer = maxf(_skill_cd_timer - delta, 0.0)
		skill_cooldown_changed.emit(_skill_cd_timer, weapon.skill_cooldown, weapon.skill_name)

	var regen_mult: float = float(_bonuses.get("stamina_regen_mult", 1.0)) * (0.35 if is_guarding else 1.0)
	if _stamina_delay_timer > 0.0:
		_stamina_delay_timer = maxf(_stamina_delay_timer - delta, 0.0)
	elif state == State.IDLE_MOVE and stamina < max_stamina:
		stamina = minf(stamina + STAMINA_REGEN * regen_mult * delta, max_stamina)
		stamina_changed.emit(stamina, max_stamina)

	match state:
		State.IDLE_MOVE:
			_process_idle_move()
		State.DODGE:
			_state_timer -= delta
			velocity = _dodge_dir * DODGE_SPEED
			_sprite.modulate = Color(0.65, 0.85, 1.0, 0.65)
			if _state_timer <= 0.0:
				_return_to_idle()
		State.PARRY:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			if _state_timer <= 0.0:
				_return_to_idle()
		State.ATTACK_LIGHT, State.ATTACK_HEAVY, State.SKILL:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, 480.0 * delta)
			if not _attack_hit_applied and _state_timer <= 0.14:
				_attack_hit_applied = true
				_apply_melee_hit(state == State.ATTACK_HEAVY, state == State.SKILL)
			if _state_timer <= 0.0:
				_return_to_idle()
		State.HEAL:
			_state_timer -= delta
			velocity = _get_move_input() * (MOVE_SPEED * 0.35)
			if _state_timer <= 0.0:
				_finish_heal()
				_return_to_idle()
		State.HURT, State.GUARD_BROKEN:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, 520.0 * delta)
			if _state_timer <= 0.0:
				_return_to_idle()
		State.DEAD:
			velocity = Vector2.ZERO

	if GameState.is_placeholder_labels_enabled() or is_guarding:
		queue_redraw()
	move_and_slide()


func _process_idle_move() -> void:
	_sprite.modulate = Color.WHITE
	is_guarding = (Input.is_action_pressed(&"guard") or mobile_guard_held) and stamina >= 6.0
	var move_vec: Vector2 = _get_move_input()
	var spd: float = MOVE_SPEED * (0.48 if is_guarding else 1.0)
	velocity = move_vec * spd
	if is_guarding:
		_face_boss_if_near()
	elif move_vec.length_squared() > 0.01:
		facing = move_vec.normalized()
		if absf(facing.x) > 0.1:
			_sprite.flip_h = facing.x < 0.0

	if _buffered_action != &"":
		var act: StringName = _buffered_action
		_buffered_action = &""
		_buffer_timer = 0.0
		_execute_action(act, move_vec)


func _execute_action(act: StringName, move_vec: Vector2) -> void:
	var weapon: WeaponData = GameState.get_equipped_weapon()
	is_guarding = false
	match act:
		&"dodge":
			var d_cost: float = DODGE_STAMINA * float(_bonuses.get("dodge_stamina_mult", 1.0))
			if not _consume_stamina(d_cost):
				return
			state = State.DODGE
			_state_timer = DODGE_DURATION
			_iframe_timer = DODGE_IFRAMES
			_dodge_dir = move_vec.normalized() if move_vec.length_squared() > 0.01 else facing
			facing = _dodge_dir
			AudioManager.play_sfx(&"dodge")
			dodge_started.emit(global_position + Vector2(0, 14))
		&"parry":
			if not _consume_stamina(PARRY_STAMINA):
				return
			state = State.PARRY
			_state_timer = PARRY_DURATION
			var base_win: float = PARRY_ACTIVE_MOBILE if GameState.is_mobile_controls_enabled() else PARRY_ACTIVE_PC
			if SettingsManager.friendly_parry_window:
				base_win += 0.06
			base_win += float(_bonuses.get("parry_window_bonus", 0.0))
			_parry_active_timer = base_win
			_face_boss_if_near()
			queue_redraw()
		&"attack_light":
			if not _consume_stamina(weapon.stamina_cost):
				return
			_combo_step = (_combo_step % 3) + 1
			_combo_reset_timer = COMBO_RESET_TIME
			_start_attack(State.ATTACK_LIGHT, weapon.swing_duration, false)
			AudioManager.play_sfx(&"slash")
		&"attack_heavy":
			if not _consume_stamina(weapon.stamina_cost * 1.45):
				return
			_combo_step = 0
			_start_attack(State.ATTACK_HEAVY, weapon.swing_duration * 1.35, false)
			AudioManager.play_sfx(&"heavy")
		&"weapon_skill":
			if _skill_cd_timer > 0.0:
				return
			if not _consume_stamina(weapon.stamina_cost * 1.6):
				return
			_combo_step = 0
			_skill_cd_timer = weapon.skill_cooldown
			skill_cooldown_changed.emit(_skill_cd_timer, weapon.skill_cooldown, weapon.skill_name)
			_start_attack(State.SKILL, weapon.swing_duration * 1.4, true)
			velocity = facing * 170.0
			AudioManager.play_sfx(&"skill")
			combat_callout.emit(weapon.skill_name.to_upper() + "!", Color(1.0, 0.85, 0.35), global_position + Vector2(0, -32))
		&"heal":
			if flasks <= 0 or hp >= max_hp:
				return
			state = State.HEAL
			_state_timer = HEAL_DURATION
			_sprite.modulate = Color(0.55, 1.0, 0.65)
			AudioManager.play_sfx(&"heal")


func _start_attack(attack_state: State, duration: float, is_skill: bool) -> void:
	state = attack_state
	_state_timer = duration
	_attack_hit_applied = false
	_slash_visual_timer = duration
	_slash_is_skill = is_skill
	_face_boss_if_near()
	velocity = facing * (120.0 if _combo_step == 3 else 68.0)
	queue_redraw()


func _apply_melee_hit(is_heavy: bool, is_skill: bool) -> void:
	if not is_instance_valid(target_boss):
		return
	var weapon: WeaponData = GameState.get_equipped_weapon()
	var dist: float = global_position.distance_to(target_boss.global_position)
	var boss_radius: float = float(target_boss.get("hit_radius")) if target_boss.get("hit_radius") != null else 30.0
	var reach_bonus: float = (14.0 if is_skill else 0.0) + 6.0
	if dist > weapon.reach_px + reach_bonus + boss_radius:
		return

	var boss_staggered: bool = bool(target_boss.call("is_staggered"))
	var up_lv: int = GameState.get_weapon_upgrade_level(weapon.id)
	var dmg: int = CombatMath.calc_weapon_damage(
		weapon,
		int(GameState.stats[&"str"]),
		int(GameState.stats[&"dex"]),
		is_heavy,
		boss_staggered,
		_combo_step if state == State.ATTACK_LIGHT else 1,
		is_skill,
		up_lv,
		GameState.gm_mode
	)
	var posture_dmg: float = weapon.posture_damage
	if is_skill:
		posture_dmg *= weapon.skill_posture_mult
	elif is_heavy:
		posture_dmg *= 1.6
	elif _combo_step == 3:
		posture_dmg *= 1.35

	var bleed_amt: float = weapon.bleed_buildup + float(_bonuses.get("bleed_buildup_per_hit", 0.0))
	if is_heavy or is_skill:
		bleed_amt *= 1.4

	target_boss.call("take_player_hit", dmg, posture_dmg, boss_staggered, bleed_amt)
	if boss_staggered:
		var leech: int = int(_bonuses.get("lifesteal_on_parry_riposte", 0))
		if leech > 0 and hp < max_hp:
			hp = mini(hp + leech, max_hp)
			hp_changed.emit(hp, max_hp)
		AudioManager.play_sfx(&"riposte")
		SettingsManager.trigger_haptic(50)
		riposte_landed.emit(dmg)


func _finish_heal() -> void:
	flasks = maxi(flasks - 1, 0)
	var heal_amt: int = int(roundf(float(max_hp) * 0.45))
	hp = mini(hp + heal_amt, max_hp)
	hp_changed.emit(hp, max_hp)
	flasks_changed.emit(flasks, max_flasks)
	combat_callout.emit("+%d HP" % heal_amt, Color(0.45, 1.0, 0.55), global_position + Vector2(0, -28))


func _consume_stamina(cost: float) -> bool:
	if stamina < 4.0:
		return false
	stamina = maxf(stamina - cost, 0.0)
	_stamina_delay_timer = STAMINA_REGEN_DELAY
	stamina_changed.emit(stamina, max_stamina)
	return true


func _return_to_idle() -> void:
	state = State.IDLE_MOVE
	_sprite.modulate = Color.WHITE
	queue_redraw()


func _get_move_input() -> Vector2:
	var kb: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if mobile_move_vector.length_squared() > kb.length_squared():
		return mobile_move_vector.limit_length(1.0)
	return kb


func _face_boss_if_near() -> void:
	if lock_on_enabled and is_instance_valid(target_boss):
		var to_boss: Vector2 = target_boss.global_position - global_position
		if to_boss.length_squared() > 1.0:
			facing = to_boss.normalized()
			if absf(facing.x) > 0.1:
				_sprite.flip_h = facing.x < 0.0


func _state_tag() -> String:
	match state:
		State.IDLE_MOVE:
			if is_guarding:
				return "GUARD / BLOCK"
			return "MOVE" if velocity.length_squared() > 25.0 else "IDLE"
		State.ATTACK_LIGHT:
			return "COMBO_%d" % maxi(_combo_step, 1)
		State.ATTACK_HEAVY:
			return "ATK_HEAVY"
		State.SKILL:
			return "SKILL: %s" % GameState.get_equipped_weapon().skill_name
		State.DODGE:
			return "DODGE (i-frames)"
		State.PARRY:
			return "PARRY ACTIVE" if _parry_active_timer > 0.0 else "PARRY"
		State.HEAL:
			return "HEAL"
		State.HURT:
			return "HURT"
		State.GUARD_BROKEN:
			return "GUARD BROKEN!"
		State.DEAD:
			return "DEAD"
	return "IDLE"


func _draw() -> void:
	if GameState.is_placeholder_labels_enabled():
		var box := Rect2(-32.0, -32.0, 64.0, 64.0)
		draw_rect(box, Color(0.35, 0.78, 1.0, 0.55), false, 1.0)
		var font: Font = ThemeDB.fallback_font
		var tag: String = "PLAYER 64x64 | %s" % _state_tag()
		draw_string(font, Vector2(-46.0, -36.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.75, 0.92, 1.0, 0.95))

	if is_guarding and state == State.IDLE_MOVE:
		draw_arc(Vector2.ZERO, 21.0, facing.angle() - 1.15, facing.angle() + 1.15, 14, Color(0.45, 0.78, 1.0, 0.92), 3.5)
	if _slash_visual_timer > 0.0:
		var weapon: WeaponData = GameState.get_equipped_weapon()
		var base_angle: float = facing.angle()
		var radius: float = weapon.reach_px + (14.0 if _slash_is_skill else 0.0)
		var arc_col: Color = Color(1.0, 0.85, 0.35, 0.95) if _slash_is_skill else weapon.slash_color
		var width: float = 7.0 if _slash_is_skill else (5.5 if _combo_step == 3 else 4.0)
		draw_arc(Vector2.ZERO, radius, base_angle - 1.0, base_angle + 1.0, 16, arc_col, width)
	if state == State.PARRY and _parry_active_timer > 0.0:
		draw_arc(Vector2.ZERO, 22.0, facing.angle() - 1.1, facing.angle() + 1.1, 12, Color(1.0, 0.92, 0.45, 0.95), 3.0)
	if _parry_flash_timer > 0.0:
		draw_circle(Vector2.ZERO, 28.0, Color(1.0, 0.95, 0.6, 0.45))
