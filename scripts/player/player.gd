class_name Player
extends CharacterBody2D
## 2D Top-Down 360-degree Souls-like player: Dual Weapon Swap, 3-Hit Combo, Weapon Skill, Perfect Dodge + Counter Strike, Guard/Block + Guard Counter, Parry Timing Meter, Physick, Resin, Throwing Knives, and Mobile Touch support.

signal hp_changed(current: int, maximum: int)
signal stamina_changed(current: float, maximum: float)
signal flasks_changed(current: int, maximum: int)
signal skill_cooldown_changed(remaining: float, total: float, skill_name: String)
signal items_changed(physick_left: int, resin_left: int, knives_left: int, buffs_text: String)
signal weapon_swapped(new_weapon: WeaponData)
signal parry_succeeded(boss: Node2D)
signal perfect_dodge_succeeded(world_pos: Vector2)
signal guard_counter_landed(damage: int)
signal riposte_landed(damage: int)
signal dodge_started(world_pos: Vector2)
signal knife_thrown(spawn_pos: Vector2, direction: Vector2)
signal lock_on_changed(locked: bool)
signal parry_timing_feedback(message: String)
signal combat_callout(text: String, color: Color, world_pos: Vector2)
signal died

enum State {
	IDLE_MOVE,
	ATTACK_LIGHT,
	ATTACK_HEAVY,
	GUARD_COUNTER,
	SKILL,
	DODGE,
	PARRY,
	HEAL,
	HURT,
	GUARD_BROKEN,
	DEAD,
}

const MOVE_SPEED: float = 114.0
const DODGE_SPEED: float = 250.0
const DODGE_DURATION: float = 0.30
const DODGE_IFRAMES: float = 0.24
const PERFECT_DODGE_PC: float = 0.14
const PERFECT_DODGE_MOBILE: float = 0.18
const DODGE_STAMINA: float = 20.0
const PARRY_DURATION: float = 0.34
const PARRY_ACTIVE_PC: float = 0.18
const PARRY_ACTIVE_MOBILE: float = 0.23
const PARRY_STAMINA: float = 12.0
const HEAL_DURATION: float = 0.46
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
var physick_charges: int = 1
var took_damage: bool = false
var lock_on_enabled: bool = true
var is_guarding: bool = false

# Telemetry for Hardcore Kill conditions & achievements
var parries_in_fight: int = 0
var parry_streak: int = 0
var perfect_dodges_in_fight: int = 0
var ripostes_in_fight: int = 0
var flasks_used_in_fight: int = 0

var facing: Vector2 = Vector2.RIGHT
var mobile_move_vector: Vector2 = Vector2.ZERO
var mobile_guard_held: bool = false
var target_boss: Node2D = null

var _bonuses: Dictionary = {}
var _state_timer: float = 0.0
var _dodge_elapsed: float = 0.0
var _iframe_timer: float = 0.0
var _parry_active_timer: float = 0.0
var _stamina_delay_timer: float = 0.0
var _skill_cd_timer: float = 0.0
var _combo_step: int = 0
var _combo_reset_timer: float = 0.0
var _counter_strike_timer: float = 0.0
var _guard_counter_timer: float = 0.0
var _resin_timer: float = 0.0
var _stamina_surge_timer: float = 0.0
var _crimson_fury_timer: float = 0.0
var _iron_bubble_active: bool = false
var _knife_cd_timer: float = 0.0

var _last_parry_press_msec: int = -99999
var _last_boss_hit_msec: int = -99999

var _dodge_dir: Vector2 = Vector2.RIGHT
var _attack_hit_applied: bool = false
var _buffered_action: StringName = &""
var _buffer_timer: float = 0.0
var _slash_visual_timer: float = 0.0
var _slash_mode: StringName = &"normal"
var _parry_flash_timer: float = 0.0

@onready var _sprite: Sprite2D = %Sprite2D


func _ready() -> void:
	_bonuses = GameState.get_talisman_bonuses()
	max_hp = GameState.get_max_hp()
	hp = max_hp
	max_stamina = GameState.get_max_stamina()
	stamina = max_stamina
	max_flasks = GameState.get_max_flasks()
	flasks = max_flasks
	physick_charges = 1
	lock_on_enabled = SettingsManager.auto_lock_on
	var weapon: WeaponData = GameState.get_equipped_weapon()
	hp_changed.emit(hp, max_hp)
	stamina_changed.emit(stamina, max_stamina)
	flasks_changed.emit(flasks, max_flasks)
	skill_cooldown_changed.emit(0.0, weapon.skill_cooldown, weapon.skill_name)
	lock_on_changed.emit(lock_on_enabled)
	_emit_items_state()


func refresh_stats_from_state(full_restore: bool = false) -> void:
	_bonuses = GameState.get_talisman_bonuses()
	max_hp = GameState.get_max_hp()
	max_stamina = GameState.get_max_stamina()
	max_flasks = GameState.get_max_flasks()
	if full_restore:
		hp = max_hp
		stamina = max_stamina
		flasks = max_flasks
		physick_charges = 1
		took_damage = false
		_iron_bubble_active = false
		_resin_timer = 0.0
		_stamina_surge_timer = 0.0
		_crimson_fury_timer = 0.0
		_counter_strike_timer = 0.0
		_guard_counter_timer = 0.0
		state = State.IDLE_MOVE
		velocity = Vector2.ZERO
	else:
		hp = mini(hp, max_hp)
		stamina = minf(stamina, max_stamina)
		flasks = mini(flasks, max_flasks)
	hp_changed.emit(hp, max_hp)
	stamina_changed.emit(stamina, max_stamina)
	flasks_changed.emit(flasks, max_flasks)
	var weapon: WeaponData = GameState.get_equipped_weapon()
	weapon_swapped.emit(weapon)
	skill_cooldown_changed.emit(_skill_cd_timer, weapon.skill_cooldown, weapon.skill_name)
	_emit_items_state()


func rest_at_bonfire() -> void:
	refresh_stats_from_state(true)
	parries_in_fight = 0
	parry_streak = 0
	perfect_dodges_in_fight = 0
	ripostes_in_fight = 0
	flasks_used_in_fight = 0


func get_battle_telemetry() -> Dictionary:
	return {
		"parries": parries_in_fight,
		"perfect_dodges": perfect_dodges_in_fight,
		"ripostes": ripostes_in_fight,
		"flasks_used": flasks_used_in_fight,
		"no_hit": not took_damage,
	}


func apply_shockwave_push(origin: Vector2, force: float) -> void:
	if state == State.DEAD:
		return
	var dir: Vector2 = (global_position - origin).normalized()
	if dir.length_squared() < 0.1:
		dir = Vector2.LEFT
	velocity = dir * force
	_iframe_timer = maxf(_iframe_timer, 0.35)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.DEAD:
		return
	if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event.is_action_pressed(&"lock_on"):
		lock_on_enabled = not lock_on_enabled
		lock_on_changed.emit(lock_on_enabled)
		return
	if event.is_action_pressed(&"swap_weapon"):
		queue_action(&"swap_weapon")
	elif event.is_action_pressed(&"use_physick"):
		queue_action(&"use_physick")
	elif event.is_action_pressed(&"use_resin"):
		queue_action(&"use_resin")
	elif event.is_action_pressed(&"throw_knife"):
		queue_action(&"throw_knife")
	elif event.is_action_pressed(&"dodge"):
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
	if action_name == &"parry":
		var now_ms: int = Time.get_ticks_msec()
		_last_parry_press_msec = now_ms
		var since_hit_s: float = float(now_ms - _last_boss_hit_msec) / 1000.0
		if GameState.training_mode and since_hit_s > 0.01 and since_hit_s <= 0.42:
			parry_timing_feedback.emit("กดช้าไป %.2f วิ — กดทันทีที่วงขาววาบ!" % since_hit_s)
	_buffered_action = action_name
	_buffer_timer = INPUT_BUFFER_TIME


func is_invulnerable() -> bool:
	return _iframe_timer > 0.0 or state == State.DEAD


func is_parrying() -> bool:
	return state == State.PARRY and _parry_active_timer > 0.0


func receive_boss_attack(damage: int, parryable: bool, attacker: Node2D) -> StringName:
	if state == State.DEAD:
		return &"ignored"
	var now_ms: int = Time.get_ticks_msec()

	if is_parrying() and parryable:
		_parry_flash_timer = 0.25
		_iframe_timer = 0.24
		parries_in_fight += 1
		parry_streak += 1
		if parry_streak >= 5:
			GameState.unlock_achievement(&"parry_master")
		stamina = minf(stamina + 22.0, max_stamina)
		stamina_changed.emit(stamina, max_stamina)
		var leech: int = int(_bonuses.get("lifesteal_on_parry_riposte", 0))
		if leech > 0 and hp < max_hp:
			hp = mini(hp + leech, max_hp)
			hp_changed.emit(hp, max_hp)
			combat_callout.emit("+%d HP" % leech, Color(0.5, 1.0, 0.6), global_position + Vector2(18, -22))
		AudioManager.play_sfx(&"parry", 0.04)
		SettingsManager.trigger_haptic(40)
		combat_callout.emit("PARRY!", Color(0.95, 0.90, 0.72), global_position + Vector2(0, -28))
		if GameState.training_mode:
			parry_timing_feedback.emit("จังหวะเป๊ะ! PERFECT PARRY (ติดกัน %d ครั้ง)" % parry_streak)
		parry_succeeded.emit(attacker)
		queue_redraw()
		return &"parried"

	if is_invulnerable():
		# Check for Perfect Dodge (last-second evade during the early frames of Dodge Roll)
		var pd_win: float = PERFECT_DODGE_MOBILE if GameState.is_mobile_controls_enabled() else PERFECT_DODGE_PC
		if state == State.DODGE and _dodge_elapsed <= pd_win:
			perfect_dodges_in_fight += 1
			_counter_strike_timer = 1.80
			stamina = minf(stamina + 25.0, max_stamina)
			stamina_changed.emit(stamina, max_stamina)
			AudioManager.play_sfx(&"perfect_dodge", 0.04)
			SettingsManager.trigger_haptic(35)
			combat_callout.emit("PERFECT DODGE!", Color(0.45, 0.78, 1.0), global_position + Vector2(0, -30))
			perfect_dodge_succeeded.emit(global_position)
			_emit_items_state()
		else:
			combat_callout.emit("DODGE!", Color(0.62, 0.76, 0.90), global_position + Vector2(0, -24))
		return &"dodged"

	# Shield Block (Guard) + Guard Counter setup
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
			_guard_counter_timer = 0.0
			AudioManager.play_sfx(&"guard_break")
			SettingsManager.trigger_haptic(60)
			combat_callout.emit("GUARD BREAK!", Color(0.88, 0.34, 0.25), global_position + Vector2(0, -28))
		else:
			_guard_counter_timer = 0.80
			AudioManager.play_sfx(&"block")
			SettingsManager.trigger_haptic(20)
			combat_callout.emit("BLOCK! (ตีหนัก=สวน)", Color(0.55, 0.72, 0.90), global_position + Vector2(0, -26))
		if is_instance_valid(attacker):
			velocity = (global_position - attacker.global_position).normalized() * 85.0
		return &"blocked"

	# Physick Iron Bubble absorbs 1 full hit cleanly!
	if _iron_bubble_active:
		_iron_bubble_active = false
		_iframe_timer = 0.30
		AudioManager.play_sfx(&"block")
		SettingsManager.trigger_haptic(35)
		combat_callout.emit("BUBBLE ABSORBED!", Color(0.89, 0.87, 0.83), global_position + Vector2(0, -30))
		_emit_items_state()
		return &"dodged"

	if GameState.gm_mode and GameState.gm_god_mode:
		combat_callout.emit("IMMORTAL!", Color(0.92, 0.86, 0.72), global_position + Vector2(0, -28))
		return &"dodged"

	_last_boss_hit_msec = now_ms
	parry_streak = 0
	if GameState.training_mode and parryable:
		var since_parry_s: float = float(now_ms - _last_parry_press_msec) / 1000.0
		if since_parry_s > 0.05 and since_parry_s <= 0.58:
			parry_timing_feedback.emit("กดเร็วไป %.2f วิ — รออีกนิดค่อยกดแพร์รี่!" % since_parry_s)

	took_damage = true
	AudioManager.play_sfx(&"hurt")
	SettingsManager.trigger_haptic(55)
	combat_callout.emit("-%d" % damage, Color(0.92, 0.26, 0.28), global_position + Vector2(0, -26))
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
		combat_callout.emit("TRAINING REFILL", Color(0.55, 0.88, 0.65), global_position + Vector2(0, -34))
		return
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		state = State.DEAD
		velocity = Vector2.ZERO
		died.emit()


func _physics_process(delta: float) -> void:
	var weapon: WeaponData = GameState.get_equipped_weapon()
	var buffs_changed: bool = false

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
	if _counter_strike_timer > 0.0:
		_counter_strike_timer = maxf(_counter_strike_timer - delta, 0.0)
		if _counter_strike_timer <= 0.0:
			buffs_changed = true
	if _guard_counter_timer > 0.0:
		_guard_counter_timer = maxf(_guard_counter_timer - delta, 0.0)
	if _knife_cd_timer > 0.0:
		_knife_cd_timer = maxf(_knife_cd_timer - delta, 0.0)
	if _resin_timer > 0.0:
		_resin_timer = maxf(_resin_timer - delta, 0.0)
		buffs_changed = true
	if _stamina_surge_timer > 0.0:
		_stamina_surge_timer = maxf(_stamina_surge_timer - delta, 0.0)
		buffs_changed = true
	if _crimson_fury_timer > 0.0:
		_crimson_fury_timer = maxf(_crimson_fury_timer - delta, 0.0)
		buffs_changed = true
	if _skill_cd_timer > 0.0:
		_skill_cd_timer = maxf(_skill_cd_timer - delta, 0.0)
		skill_cooldown_changed.emit(_skill_cd_timer, weapon.skill_cooldown, weapon.skill_name)

	if buffs_changed:
		_emit_items_state()

	var regen_mult: float = float(_bonuses.get("stamina_regen_mult", 1.0)) * (0.35 if is_guarding else 1.0)
	if _stamina_surge_timer > 0.0:
		regen_mult *= 2.0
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
			_dodge_elapsed += delta
			velocity = _dodge_dir * DODGE_SPEED
			_sprite.modulate = Color(0.65, 0.78, 0.92, 0.65)
			_check_break_illusory_walls(34.0)
			if _state_timer <= 0.0:
				_return_to_idle()
		State.PARRY:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			if _state_timer <= 0.0:
				_return_to_idle()
		State.ATTACK_LIGHT, State.ATTACK_HEAVY, State.GUARD_COUNTER, State.SKILL:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, 480.0 * delta)
			if not _attack_hit_applied and _state_timer <= 0.14:
				_attack_hit_applied = true
				_apply_melee_hit(
					state == State.ATTACK_HEAVY,
					state == State.SKILL,
					state == State.GUARD_COUNTER
				)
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

	if GameState.is_placeholder_labels_enabled() or is_guarding or _iron_bubble_active or _resin_timer > 0.0:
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
		&"swap_weapon":
			if GameState.swap_equipped_weapons():
				_combo_step = 0
				var new_w: WeaponData = GameState.get_equipped_weapon()
				AudioManager.play_sfx(&"swap")
				combat_callout.emit("SWAP: %s" % new_w.display_name, Color(0.89, 0.87, 0.83), global_position + Vector2(0, -30))
				weapon_swapped.emit(new_w)
				skill_cooldown_changed.emit(_skill_cd_timer, new_w.skill_cooldown, new_w.skill_name)
			else:
				combat_callout.emit("ยังไม่ได้ใส่อาวุธช่อง 2!", Color(0.65, 0.62, 0.60), global_position + Vector2(0, -24))
		&"use_physick":
			if physick_charges <= 0:
				return
			physick_charges -= 1
			AudioManager.play_sfx(&"physick")
			match GameState.selected_physick:
				&"iron_bubble":
					_iron_bubble_active = true
					combat_callout.emit("เกราะโลหิต (1-HIT)", Color(0.89, 0.87, 0.83), global_position + Vector2(0, -30))
				&"stamina_surge":
					_stamina_surge_timer = 18.0
					stamina = max_stamina
					stamina_changed.emit(stamina, max_stamina)
					combat_callout.emit("STAMINA SURGE 18s", Color(0.55, 0.72, 0.90), global_position + Vector2(0, -30))
				&"crimson_fury":
					_crimson_fury_timer = 18.0
					combat_callout.emit("CRIMSON FURY +30%", Color(0.88, 0.24, 0.28), global_position + Vector2(0, -30))
			_emit_items_state()
		&"use_resin":
			if not GameState.consume_resin():
				combat_callout.emit("หินเคลือบหมด!", Color(0.65, 0.62, 0.60), global_position + Vector2(0, -24))
				return
			_resin_timer = 25.0
			AudioManager.play_sfx(&"resin")
			combat_callout.emit("BLOOD RESIN 25s!", Color(0.88, 0.22, 0.26), global_position + Vector2(0, -30))
			_emit_items_state()
		&"throw_knife":
			if _knife_cd_timer > 0.0:
				return
			if not GameState.consume_knife():
				combat_callout.emit("มีดปาหมด!", Color(0.65, 0.62, 0.60), global_position + Vector2(0, -24))
				return
			_knife_cd_timer = 0.45
			_face_boss_if_near()
			AudioManager.play_sfx(&"knife")
			knife_thrown.emit(global_position + facing * 14.0, facing)
			_emit_items_state()
		&"dodge":
			var d_cost: float = DODGE_STAMINA * float(_bonuses.get("dodge_stamina_mult", 1.0))
			if not _consume_stamina(d_cost):
				return
			state = State.DODGE
			_state_timer = DODGE_DURATION
			_dodge_elapsed = 0.0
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
			_start_attack(State.ATTACK_LIGHT, weapon.swing_duration, &"normal")
			AudioManager.play_sfx(&"slash")
		&"attack_heavy":
			if _guard_counter_timer > 0.0:
				_guard_counter_timer = 0.0
				if not _consume_stamina(weapon.stamina_cost * 1.2):
					return
				_combo_step = 0
				_start_attack(State.GUARD_COUNTER, weapon.swing_duration * 1.25, &"guard_counter")
				velocity = facing * 145.0
				AudioManager.play_sfx(&"guard_counter")
				combat_callout.emit("GUARD COUNTER!", Color(0.55, 0.78, 0.96), global_position + Vector2(0, -32))
			else:
				if not _consume_stamina(weapon.stamina_cost * 1.45):
					return
				_combo_step = 0
				_start_attack(State.ATTACK_HEAVY, weapon.swing_duration * 1.35, &"heavy")
				AudioManager.play_sfx(&"heavy")
		&"weapon_skill":
			if _skill_cd_timer > 0.0:
				return
			if not _consume_stamina(weapon.stamina_cost * 1.6):
				return
			_combo_step = 0
			_skill_cd_timer = weapon.skill_cooldown
			skill_cooldown_changed.emit(_skill_cd_timer, weapon.skill_cooldown, weapon.skill_name)
			_start_attack(State.SKILL, weapon.swing_duration * 1.4, &"skill")
			velocity = facing * 170.0
			AudioManager.play_sfx(&"skill")
			combat_callout.emit(weapon.skill_name.to_upper() + "!", Color(0.95, 0.85, 0.65), global_position + Vector2(0, -32))
		&"heal":
			if flasks <= 0 or hp >= max_hp:
				return
			state = State.HEAL
			_state_timer = HEAL_DURATION
			_sprite.modulate = Color(0.55, 0.92, 0.65)
			AudioManager.play_sfx(&"heal")


func _start_attack(attack_state: State, duration: float, slash_mode: StringName) -> void:
	state = attack_state
	_state_timer = duration
	_attack_hit_applied = false
	_slash_visual_timer = duration
	_slash_mode = slash_mode
	_face_boss_if_near()
	velocity = facing * (120.0 if _combo_step == 3 else 68.0)
	queue_redraw()


func _apply_melee_hit(is_heavy: bool, is_skill: bool, is_guard_counter: bool) -> void:
	var weapon: WeaponData = GameState.get_equipped_weapon()
	var reach_bonus: float = (14.0 if (is_skill or is_guard_counter) else 0.0) + 6.0
	var hit_reach: float = weapon.reach_px + reach_bonus

	_check_break_illusory_walls(hit_reach + 14.0)

	# Collect all eligible living combat targets (active boss + regular enemies)
	var targets: Array[Node2D] = []
	if is_instance_valid(target_boss) and target_boss.visible:
		var is_dormant: bool = bool(target_boss.get("dormant")) if target_boss.get("dormant") != null else false
		if not is_dormant:
			var b_rad: float = float(target_boss.get("hit_radius")) if target_boss.get("hit_radius") != null else 30.0
			if global_position.distance_to(target_boss.global_position) <= hit_reach + b_rad:
				targets.append(target_boss)

	for enemy_node: Node in get_tree().get_nodes_in_group(&"combat_enemies"):
		if enemy_node is Node2D and is_instance_valid(enemy_node):
			var e2d := enemy_node as Node2D
			if targets.has(e2d):
				continue
			var e_rad: float = float(e2d.get("hit_radius")) if e2d.get("hit_radius") != null else 22.0
			if global_position.distance_to(e2d.global_position) <= hit_reach + e_rad:
				targets.append(e2d)

	if targets.is_empty():
		return

	var up_lv: int = GameState.get_weapon_upgrade_level(weapon.id)
	var is_v2: bool = GameState.is_weapon_awakened(weapon.id)
	var is_counter_strike: bool = (_counter_strike_timer > 0.0)
	if is_counter_strike:
		_counter_strike_timer = 0.0
		GameState.unlock_achievement(&"perfect_shadow")
		_emit_items_state()

	var buff_mult: float = 1.0
	if _resin_timer > 0.0:
		buff_mult *= 1.22
	if _crimson_fury_timer > 0.0:
		buff_mult *= 1.30

	var posture_dmg: float = weapon.posture_damage
	if is_guard_counter:
		posture_dmg *= 2.4
	elif is_skill:
		posture_dmg *= weapon.skill_posture_mult
	elif is_heavy:
		posture_dmg *= 1.6
	elif _combo_step == 3:
		posture_dmg *= 1.35

	var bleed_amt: float = weapon.bleed_buildup + float(_bonuses.get("bleed_buildup_per_hit", 0.0))
	if _resin_timer > 0.0:
		bleed_amt += 15.0
	if is_heavy or is_skill or is_guard_counter:
		bleed_amt *= 1.4

	var guard_breaker: bool = is_heavy or is_skill or is_guard_counter or _combo_step == 3
	var landed_guard_counter_dmg: int = 0
	var landed_riposte_dmg: int = 0

	for tgt: Node2D in targets:
		var is_stag: bool = bool(tgt.call("is_staggered"))
		var dmg: int = CombatMath.calc_weapon_damage(
			weapon,
			int(GameState.stats[&"str"]),
			int(GameState.stats[&"dex"]),
			is_heavy,
			is_stag,
			_combo_step if state == State.ATTACK_LIGHT else 1,
			is_skill,
			up_lv,
			GameState.gm_mode,
			is_v2,
			is_counter_strike,
			is_guard_counter,
			buff_mult
		)
		if tgt is EnemyBase:
			(tgt as EnemyBase).take_player_hit(dmg, posture_dmg, is_stag, bleed_amt, global_position, guard_breaker)
		else:
			tgt.call("take_player_hit", dmg, posture_dmg, is_stag, bleed_amt)

		if is_counter_strike:
			combat_callout.emit("COUNTER -%d!" % dmg, Color(0.55, 0.80, 1.0), tgt.global_position + Vector2(0, -34))
		if is_guard_counter:
			landed_guard_counter_dmg = maxi(landed_guard_counter_dmg, dmg)
		if is_stag:
			landed_riposte_dmg = maxi(landed_riposte_dmg, dmg)

	if landed_guard_counter_dmg > 0:
		guard_counter_landed.emit(landed_guard_counter_dmg)
	if landed_riposte_dmg > 0:
		ripostes_in_fight += 1
		var leech: int = int(_bonuses.get("lifesteal_on_parry_riposte", 0))
		if leech > 0 and hp < max_hp:
			hp = mini(hp + leech, max_hp)
			hp_changed.emit(hp, max_hp)
		AudioManager.play_sfx(&"riposte")
		SettingsManager.trigger_haptic(50)
		riposte_landed.emit(landed_riposte_dmg)


func _check_break_illusory_walls(radius: float) -> void:
	for w: Node in get_tree().get_nodes_in_group(&"illusory_walls"):
		if w is Node2D and is_instance_valid(w):
			var w2d := w as Node2D
			if global_position.distance_to(w2d.global_position) <= radius + 24.0:
				w2d.call("reveal_illusory_wall")


func get_active_lock_target() -> Node2D:
	if is_instance_valid(target_boss) and target_boss.visible:
		var is_dormant: bool = bool(target_boss.get("dormant")) if target_boss.get("dormant") != null else false
		if not is_dormant:
			return target_boss
	var best: Node2D = null
	var best_d: float = 210.0
	for enemy_node: Node in get_tree().get_nodes_in_group(&"combat_enemies"):
		if enemy_node is Node2D and is_instance_valid(enemy_node):
			var e2d := enemy_node as Node2D
			var d: float = global_position.distance_to(e2d.global_position)
			if d < best_d:
				best_d = d
				best = e2d
	return best


func _finish_heal() -> void:
	flasks = maxi(flasks - 1, 0)
	flasks_used_in_fight += 1
	var heal_amt: int = int(roundf(float(max_hp) * 0.45))
	hp = mini(hp + heal_amt, max_hp)
	hp_changed.emit(hp, max_hp)
	flasks_changed.emit(flasks, max_flasks)
	combat_callout.emit("+%d HP" % heal_amt, Color(0.55, 0.90, 0.62), global_position + Vector2(0, -28))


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


func _emit_items_state() -> void:
	var tags: Array[String] = []
	if _iron_bubble_active:
		tags.append("BUBBLE")
	if _stamina_surge_timer > 0.0:
		tags.append("STAM %ds" % int(ceilf(_stamina_surge_timer)))
	if _crimson_fury_timer > 0.0:
		tags.append("FURY %ds" % int(ceilf(_crimson_fury_timer)))
	if _resin_timer > 0.0:
		tags.append("RESIN %ds" % int(ceilf(_resin_timer)))
	if _counter_strike_timer > 0.0:
		tags.append("COUNTER!")
	items_changed.emit(physick_charges, GameState.resin_count, GameState.knife_count, " | ".join(tags))


func _get_move_input() -> Vector2:
	var kb: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if mobile_move_vector.length_squared() > kb.length_squared():
		return mobile_move_vector.limit_length(1.0)
	return kb


func _face_boss_if_near() -> void:
	if not lock_on_enabled:
		return
	var tgt: Node2D = get_active_lock_target()
	if is_instance_valid(tgt):
		var to_tgt: Vector2 = tgt.global_position - global_position
		if to_tgt.length_squared() > 1.0:
			facing = to_tgt.normalized()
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
		State.GUARD_COUNTER:
			return "GUARD COUNTER!"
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
		draw_rect(box, Color(0.45, 0.60, 0.78, 0.55), false, 1.0)
		var font: Font = ThemeDB.fallback_font
		var tag: String = "PLAYER 64x64 | %s" % _state_tag()
		draw_string(font, Vector2(-46.0, -36.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.89, 0.87, 0.83, 0.95))

	if _iron_bubble_active:
		draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 24, Color(0.89, 0.87, 0.83, 0.72), 1.8)
	if _resin_timer > 0.0:
		draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 16, Color(0.76, 0.18, 0.22, 0.55), 1.5)
	if is_guarding and state == State.IDLE_MOVE:
		draw_arc(Vector2.ZERO, 21.0, facing.angle() - 1.15, facing.angle() + 1.15, 14, Color(0.46, 0.62, 0.80, 0.92), 3.5)
	if _slash_visual_timer > 0.0:
		var weapon: WeaponData = GameState.get_equipped_weapon()
		var base_angle: float = facing.angle()
		var radius: float = weapon.reach_px + (14.0 if (_slash_mode == &"skill" or _slash_mode == &"guard_counter") else 0.0)
		var arc_col: Color = weapon.slash_color
		if _slash_mode == &"guard_counter":
			arc_col = Color(0.55, 0.78, 0.98, 0.96)
		elif _slash_mode == &"skill":
			arc_col = Color(0.92, 0.28, 0.32, 0.96)
		elif _resin_timer > 0.0:
			arc_col = Color(0.86, 0.20, 0.24, 0.95)
		var width: float = 7.0 if (_slash_mode == &"skill" or _slash_mode == &"guard_counter") else (5.5 if _combo_step == 3 else 4.0)
		draw_arc(Vector2.ZERO, radius, base_angle - 1.0, base_angle + 1.0, 16, arc_col, width)
	if state == State.PARRY and _parry_active_timer > 0.0:
		draw_arc(Vector2.ZERO, 22.0, facing.angle() - 1.1, facing.angle() + 1.1, 12, Color(0.92, 0.88, 0.78, 0.95), 3.0)
	if _parry_flash_timer > 0.0:
		draw_circle(Vector2.ZERO, 28.0, Color(0.94, 0.90, 0.78, 0.45))
