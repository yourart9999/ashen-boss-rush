class_name Player
extends CharacterBody2D
## 2D Top-Down 360-degree Souls-like player with Dodge i-frames, Parry/Deflect, Riposte, and Mobile Touch support.

signal hp_changed(current: int, maximum: int)
signal stamina_changed(current: float, maximum: float)
signal flasks_changed(current: int, maximum: int)
signal parry_succeeded(boss: Node2D)
signal riposte_landed(damage: int)
signal died

enum State {
	IDLE_MOVE,
	ATTACK_LIGHT,
	ATTACK_HEAVY,
	DODGE,
	PARRY,
	HEAL,
	HURT,
	DEAD,
}

const MOVE_SPEED: float = 112.0
const DODGE_SPEED: float = 245.0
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
const INPUT_BUFFER_TIME: float = 0.14

var state: State = State.IDLE_MOVE
var max_hp: int = 100
var hp: int = 100
var max_stamina: float = 80.0
var stamina: float = 80.0
var flasks: int = 3
var max_flasks: int = 3
var took_damage: bool = false

var facing: Vector2 = Vector2.RIGHT
var mobile_move_vector: Vector2 = Vector2.ZERO
var target_boss: Node2D = null

var _state_timer: float = 0.0
var _iframe_timer: float = 0.0
var _parry_active_timer: float = 0.0
var _stamina_delay_timer: float = 0.0
var _dodge_dir: Vector2 = Vector2.RIGHT
var _attack_hit_applied: bool = false
var _buffered_action: StringName = &""
var _buffer_timer: float = 0.0
var _slash_visual_timer: float = 0.0
var _parry_flash_timer: float = 0.0

@onready var _sprite: Sprite2D = %Sprite2D


func _ready() -> void:
	max_hp = GameState.get_max_hp()
	hp = max_hp
	max_stamina = GameState.get_max_stamina()
	stamina = max_stamina
	hp_changed.emit(hp, max_hp)
	stamina_changed.emit(stamina, max_stamina)
	flasks_changed.emit(flasks, max_flasks)


func _unhandled_input(event: InputEvent) -> void:
	if state == State.DEAD:
		return
	if event.is_action_pressed(&"dodge"):
		queue_action(&"dodge")
	elif event.is_action_pressed(&"parry"):
		queue_action(&"parry")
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
		_iframe_timer = 0.22
		stamina = minf(stamina + 20.0, max_stamina)
		stamina_changed.emit(stamina, max_stamina)
		parry_succeeded.emit(attacker)
		queue_redraw()
		return &"parried"
	if is_invulnerable():
		return &"dodged"

	took_damage = true
	hp = maxi(hp - damage, 0)
	hp_changed.emit(hp, max_hp)
	_sprite.modulate = Color(1.0, 0.35, 0.35)
	if hp <= 0:
		state = State.DEAD
		velocity = Vector2.ZERO
		died.emit()
	else:
		state = State.HURT
		_state_timer = 0.22
		if is_instance_valid(attacker):
			velocity = (global_position - attacker.global_position).normalized() * 140.0
	return &"hit"


func _physics_process(delta: float) -> void:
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

	if _stamina_delay_timer > 0.0:
		_stamina_delay_timer = maxf(_stamina_delay_timer - delta, 0.0)
	elif state == State.IDLE_MOVE and stamina < max_stamina:
		stamina = minf(stamina + STAMINA_REGEN * delta, max_stamina)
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
		State.ATTACK_LIGHT, State.ATTACK_HEAVY:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
			if not _attack_hit_applied and _state_timer <= 0.12:
				_attack_hit_applied = true
				_apply_melee_hit(state == State.ATTACK_HEAVY)
			if _state_timer <= 0.0:
				_return_to_idle()
		State.HEAL:
			_state_timer -= delta
			velocity = _get_move_input() * (MOVE_SPEED * 0.35)
			if _state_timer <= 0.0:
				_finish_heal()
				_return_to_idle()
		State.HURT:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, 520.0 * delta)
			if _state_timer <= 0.0:
				_return_to_idle()
		State.DEAD:
			velocity = Vector2.ZERO

	if GameState.show_placeholder_labels:
		queue_redraw()
	move_and_slide()


func _process_idle_move() -> void:
	_sprite.modulate = Color.WHITE
	var move_vec: Vector2 = _get_move_input()
	velocity = move_vec * MOVE_SPEED
	if move_vec.length_squared() > 0.01:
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
	match act:
		&"dodge":
			if not _consume_stamina(DODGE_STAMINA):
				return
			state = State.DODGE
			_state_timer = DODGE_DURATION
			_iframe_timer = DODGE_IFRAMES
			_dodge_dir = move_vec.normalized() if move_vec.length_squared() > 0.01 else facing
			facing = _dodge_dir
		&"parry":
			if not _consume_stamina(PARRY_STAMINA):
				return
			state = State.PARRY
			_state_timer = PARRY_DURATION
			_parry_active_timer = PARRY_ACTIVE_MOBILE if GameState.is_mobile_controls_enabled() else PARRY_ACTIVE_PC
			_face_boss_if_near()
			queue_redraw()
		&"attack_light":
			if not _consume_stamina(weapon.stamina_cost):
				return
			_start_attack(State.ATTACK_LIGHT, weapon.swing_duration)
		&"attack_heavy":
			if not _consume_stamina(weapon.stamina_cost * 1.45):
				return
			_start_attack(State.ATTACK_HEAVY, weapon.swing_duration * 1.35)
		&"heal":
			if flasks <= 0 or hp >= max_hp:
				return
			state = State.HEAL
			_state_timer = HEAL_DURATION
			_sprite.modulate = Color(0.55, 1.0, 0.65)


func _start_attack(attack_state: State, duration: float) -> void:
	state = attack_state
	_state_timer = duration
	_attack_hit_applied = false
	_slash_visual_timer = duration
	_face_boss_if_near()
	velocity = facing * 65.0
	queue_redraw()


func _apply_melee_hit(is_heavy: bool) -> void:
	if not is_instance_valid(target_boss):
		return
	var weapon: WeaponData = GameState.get_equipped_weapon()
	var dist: float = global_position.distance_to(target_boss.global_position)
	var boss_radius: float = float(target_boss.get("hit_radius")) if target_boss.get("hit_radius") != null else 22.0
	if dist > weapon.reach_px + boss_radius:
		return

	var boss_staggered: bool = bool(target_boss.call("is_staggered"))
	var dmg: int = CombatMath.calc_weapon_damage(
		weapon,
		int(GameState.stats[&"str"]),
		int(GameState.stats[&"dex"]),
		is_heavy,
		boss_staggered
	)
	var posture_dmg: float = weapon.posture_damage * (1.6 if is_heavy else 1.0)
	target_boss.call("take_player_hit", dmg, posture_dmg, boss_staggered)
	if boss_staggered:
		riposte_landed.emit(dmg)


func _finish_heal() -> void:
	flasks = maxi(flasks - 1, 0)
	hp = mini(hp + int(roundf(float(max_hp) * 0.45)), max_hp)
	hp_changed.emit(hp, max_hp)
	flasks_changed.emit(flasks, max_flasks)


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
	if is_instance_valid(target_boss):
		var to_boss: Vector2 = target_boss.global_position - global_position
		if to_boss.length_squared() > 1.0:
			facing = to_boss.normalized()
			if absf(facing.x) > 0.1:
				_sprite.flip_h = facing.x < 0.0


func _state_tag() -> String:
	match state:
		State.IDLE_MOVE:
			return "MOVE" if velocity.length_squared() > 25.0 else "IDLE"
		State.ATTACK_LIGHT:
			return "ATK_LIGHT"
		State.ATTACK_HEAVY:
			return "ATK_HEAVY"
		State.DODGE:
			return "DODGE (i-frames)"
		State.PARRY:
			return "PARRY ACTIVE" if _parry_active_timer > 0.0 else "PARRY"
		State.HEAL:
			return "HEAL"
		State.HURT:
			return "HURT"
		State.DEAD:
			return "DEAD"
	return "IDLE"


func _draw() -> void:
	if GameState.show_placeholder_labels:
		var box := Rect2(-32.0, -32.0, 64.0, 64.0)
		draw_rect(box, Color(0.35, 0.78, 1.0, 0.55), false, 1.0)
		var font: Font = ThemeDB.fallback_font
		var tag: String = "PLAYER 64x64 | %s" % _state_tag()
		draw_string(font, Vector2(-46.0, -36.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.75, 0.92, 1.0, 0.95))

	if _slash_visual_timer > 0.0:
		var weapon: WeaponData = GameState.get_equipped_weapon()
		var base_angle: float = facing.angle()
		var radius: float = weapon.reach_px
		draw_arc(Vector2.ZERO, radius, base_angle - 0.85, base_angle + 0.85, 14, weapon.slash_color, 4.0)
	if state == State.PARRY and _parry_active_timer > 0.0:
		draw_arc(Vector2.ZERO, 22.0, facing.angle() - 1.1, facing.angle() + 1.1, 12, Color(1.0, 0.92, 0.45, 0.95), 3.0)
	if _parry_flash_timer > 0.0:
		draw_circle(Vector2.ZERO, 28.0, Color(1.0, 0.95, 0.6, 0.45))
