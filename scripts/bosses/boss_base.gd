class_name BossBase
extends CharacterBody2D
## 2D Top-Down Boss AI with 4 signature moves (Double Slash, Chain Pounce, Fire Zone, Blink Cleave), NG+ scaling, Bleed, and Greybox Placeholders.

signal hp_changed(current: int, maximum: int)
signal posture_changed(current: float, maximum: float)
signal phase_changed(phase: int)
signal staggered_started
signal damage_taken(amount: int, is_riposte: bool, world_pos: Vector2)
signal bleed_triggered(damage: int, world_pos: Vector2)
signal projectile_requested(spawn_pos: Vector2, vel: Vector2, dmg: int, parryable: bool)
signal hazard_requested(spawn_pos: Vector2, radius: float, tick_damage: int)
signal aoe_impacted(world_pos: Vector2, radius: float)
signal blink_performed(from_pos: Vector2, to_pos: Vector2)
signal phase_shift_shockwave(world_pos: Vector2)
signal attack_resolved(outcome: StringName, parryable: bool)
signal died

enum State {
	CHASE,
	TELEGRAPH,
	ATTACK,
	RECOVER,
	STAGGERED,
	PHASE_SHIFT,
	DEAD,
}

enum AttackPattern {
	SLASH,
	LUNGE,
	AOE_SLAM,
	VOLLEY,
	DOUBLE_SLASH,
	MULTI_LUNGE,
	FIRE_ZONE,
	BLINK_SLASH,
}

var boss_data: BossData
var target_player: Node2D = null
var hit_radius: float = 24.0
var is_locked_on: bool = true
var dormant: bool = false
var arena_bounds: Rect2 = Rect2(-220.0, -120.0, 440.0, 240.0)

var state: State = State.CHASE
var max_hp: int = 260
var hp: int = 260
var max_posture: float = 100.0
var posture: float = 0.0
var bleed_gauge: float = 0.0
var phase: int = 1

var _state_timer: float = 0.0
var _posture_decay_delay: float = 0.0
var _attack_dir: Vector2 = Vector2.LEFT
var _pattern: AttackPattern = AttackPattern.SLASH
var _attack_parryable: bool = true
var _attack_hit_applied: bool = false
var _hit_flash_timer: float = 0.0
var _attack_counter: int = 0
var _chain_remaining: int = 0
var _base_damage: int = 22

@onready var _sprite: Sprite2D = %Sprite2D
@onready var _body_col: CollisionShape2D = $CollisionShape2D


func configure(data: BossData, player: Node2D) -> void:
	boss_data = data
	target_player = player
	var ng: int = 0 if GameState.training_mode else GameState.ng_plus_level
	max_hp = CombatMath.calc_boss_hp(data, GameState.heroic_mode, ng)
	hp = max_hp
	_base_damage = CombatMath.calc_boss_damage(data, GameState.heroic_mode, ng)
	max_posture = data.max_posture * (1.25 if GameState.heroic_mode else 1.0) * (1.0 + float(ng) * 0.08)
	posture = 0.0
	bleed_gauge = 0.0
	phase = 1
	_chain_remaining = 0
	_posture_decay_delay = 0.0

	# Bigger bosses have proportionally larger hurtboxes so they are much easier to hit cleanly!
	hit_radius = CombatMath.calc_boss_hurtbox_radius(data.sprite_size)
	if is_instance_valid(_body_col) and _body_col.shape is CircleShape2D:
		var circle := (_body_col.shape as CircleShape2D).duplicate() as CircleShape2D
		if data.sprite_size <= 64:
			circle.radius = 14.0
		elif data.sprite_size <= 96:
			circle.radius = 20.0
		else:
			circle.radius = 26.0
		_body_col.shape = circle

	var has_tex: bool = data.sprite_path != "" and ResourceLoader.exists(data.sprite_path)
	if is_instance_valid(_sprite):
		if has_tex:
			_sprite.texture = load(data.sprite_path) as Texture2D
			_sprite.visible = true
		else:
			_sprite.texture = null
			_sprite.visible = false

	hp_changed.emit(hp, max_hp)
	posture_changed.emit(posture, max_posture)
	queue_redraw()


func is_staggered() -> bool:
	return state == State.STAGGERED


func get_hp_damage_ratio() -> float:
	if max_hp <= 0:
		return 0.0
	return clampf(float(max_hp - hp) / float(max_hp), 0.0, 1.0)


func take_knife_hit(damage: int, posture_damage: float) -> void:
	if state == State.DEAD or state == State.PHASE_SHIFT:
		return
	_posture_decay_delay = 3.5
	take_player_hit(damage, posture_damage, false, 0.0)


func take_player_hit(damage: int, posture_damage: float, was_riposte: bool, bleed_buildup: float = 0.0) -> void:
	if state == State.DEAD or state == State.PHASE_SHIFT:
		return
	hp = maxi(hp - damage, 0)
	_hit_flash_timer = 0.12
	_posture_decay_delay = maxf(_posture_decay_delay, 2.2)
	hp_changed.emit(hp, max_hp)
	damage_taken.emit(damage, was_riposte, global_position + Vector2(0, -hit_radius - 6.0))

	if bleed_buildup > 0.0 and hp > 0:
		bleed_gauge += bleed_buildup
		if bleed_gauge >= 100.0:
			bleed_gauge = 0.0
			var bleed_dmg: int = CombatMath.calc_bleed_proc_damage(max_hp)
			hp = maxi(hp - bleed_dmg, 0)
			hp_changed.emit(hp, max_hp)
			bleed_triggered.emit(bleed_dmg, global_position + Vector2(0, -hit_radius - 16.0))

	if was_riposte and state == State.STAGGERED:
		posture = 0.0
		posture_changed.emit(posture, max_posture)
		state = State.RECOVER
		_state_timer = 0.55
	else:
		add_posture_damage(posture_damage)

	if hp <= 0:
		if GameState.training_mode:
			hp = max_hp
			hp_changed.emit(hp, max_hp)
			return
		state = State.DEAD
		velocity = Vector2.ZERO
		queue_redraw()
		died.emit()
		return

	if boss_data != null and boss_data.has_phase_2 and phase == 1 and hp <= int(float(max_hp) * 0.5):
		phase = 2
		state = State.PHASE_SHIFT
		_chain_remaining = 0
		_state_timer = 0.85
		velocity = Vector2.ZERO
		phase_changed.emit(phase)
		phase_shift_shockwave.emit(global_position)
		queue_redraw()


func add_posture_damage(amount: float) -> void:
	if state == State.DEAD or state == State.STAGGERED or state == State.PHASE_SHIFT:
		return
	_posture_decay_delay = maxf(_posture_decay_delay, 2.5)
	posture = minf(posture + amount, max_posture)
	posture_changed.emit(posture, max_posture)
	if posture >= max_posture:
		state = State.STAGGERED
		_chain_remaining = 0
		_state_timer = 2.6
		velocity = Vector2.ZERO
		staggered_started.emit()
		queue_redraw()


func awaken() -> void:
	dormant = false
	queue_redraw()


func _physics_process(delta: float) -> void:
	if boss_data == null or state == State.DEAD or dormant:
		if dormant and GameState.is_placeholder_labels_enabled():
			queue_redraw()
		return

	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(_hit_flash_timer - delta, 0.0)
		_sprite.modulate = Color(1.0, 0.45, 0.45)
	elif state == State.PHASE_SHIFT:
		_sprite.modulate = Color(1.0, 0.35, 0.42)
	elif state == State.STAGGERED:
		_sprite.modulate = Color(1.0, 0.88, 0.38)
	elif phase == 2:
		_sprite.modulate = Color(1.0, 0.78, 0.82)
	else:
		_sprite.modulate = Color.WHITE

	if _posture_decay_delay > 0.0:
		_posture_decay_delay = maxf(_posture_decay_delay - delta, 0.0)
	elif state == State.CHASE and posture > 0.0:
		posture = maxf(posture - 5.0 * delta, 0.0)
		posture_changed.emit(posture, max_posture)
	if bleed_gauge > 0.0:
		bleed_gauge = maxf(bleed_gauge - 4.0 * delta, 0.0)

	match state:
		State.PHASE_SHIFT:
			_state_timer -= delta
			velocity = Vector2.ZERO
			queue_redraw()
			if _state_timer <= 0.0:
				state = State.CHASE
		State.CHASE:
			_process_chase()
		State.TELEGRAPH:
			_state_timer -= delta
			velocity = Vector2.ZERO
			queue_redraw()
			if _state_timer <= 0.0:
				_begin_attack()
		State.ATTACK:
			_state_timer -= delta
			match _pattern:
				AttackPattern.SLASH, AttackPattern.DOUBLE_SLASH, AttackPattern.BLINK_SLASH:
					velocity = _attack_dir * (boss_data.move_speed * 1.9)
				AttackPattern.LUNGE, AttackPattern.MULTI_LUNGE:
					velocity = _attack_dir * (boss_data.move_speed * 3.5)
				AttackPattern.AOE_SLAM, AttackPattern.VOLLEY, AttackPattern.FIRE_ZONE:
					velocity = Vector2.ZERO

			if not _attack_hit_applied and _state_timer <= 0.14:
				_attack_hit_applied = true
				match _pattern:
					AttackPattern.VOLLEY:
						_fire_volley()
					AttackPattern.FIRE_ZONE:
						_spawn_fire_zones()
					_:
						_check_hit_player()
			queue_redraw()
			if _state_timer <= 0.0:
				_finish_attack_step()
		State.RECOVER:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, 450.0 * delta)
			if _state_timer <= 0.0:
				state = State.CHASE
		State.STAGGERED:
			_state_timer -= delta
			velocity = Vector2.ZERO
			queue_redraw()
			if _state_timer <= 0.0:
				posture = 0.0
				posture_changed.emit(posture, max_posture)
				state = State.CHASE
				queue_redraw()

	if GameState.is_placeholder_labels_enabled() or not _sprite.visible:
		queue_redraw()
	move_and_slide()


func _process_chase() -> void:
	if not is_instance_valid(target_player):
		velocity = Vector2.ZERO
		return
	var to_player: Vector2 = target_player.global_position - global_position
	var dist: float = to_player.length()
	if dist > 1.0:
		_attack_dir = to_player.normalized()
		if absf(_attack_dir.x) > 0.1:
			_sprite.flip_h = _attack_dir.x < 0.0

	var speed_mult: float = (1.22 if phase == 2 else 1.0) * (1.12 if GameState.heroic_mode else 1.0)

	# Mid-range signature triggers (Crimson Seraph blink, Ashen Dragon fire zone, or Volley)
	if dist > boss_data.attack_range * 1.75 and (_attack_counter % 3 == 2):
		if boss_data.signature_move == &"blink_slash":
			_begin_telegraph(AttackPattern.BLINK_SLASH)
			return
		elif boss_data.signature_move == &"fire_zone":
			_begin_telegraph(AttackPattern.FIRE_ZONE)
			return
		elif boss_data.tier >= 3 or phase == 2:
			_begin_telegraph(AttackPattern.VOLLEY)
			return

	if dist > boss_data.attack_range:
		velocity = _attack_dir * (boss_data.move_speed * speed_mult)
	else:
		_choose_melee_pattern()


func _choose_melee_pattern() -> void:
	var mod: int = _attack_counter % 4
	if mod == 1:
		# Signature move unique to each boss!
		match boss_data.signature_move:
			&"double_slash":
				_chain_remaining = 1
				_begin_telegraph(AttackPattern.DOUBLE_SLASH)
			&"multi_lunge":
				_chain_remaining = 2 if GameState.heroic_mode else 1
				_begin_telegraph(AttackPattern.MULTI_LUNGE)
			&"fire_zone":
				_chain_remaining = 0
				_begin_telegraph(AttackPattern.FIRE_ZONE)
			&"blink_slash":
				_chain_remaining = 1 if phase == 2 else 0
				_begin_telegraph(AttackPattern.BLINK_SLASH)
			_:
				_begin_telegraph(AttackPattern.SLASH)
	elif mod == 2:
		_chain_remaining = 0
		_begin_telegraph(AttackPattern.AOE_SLAM)
	elif mod == 3 and (boss_data.tier >= 3 or phase == 2):
		_chain_remaining = 0
		_begin_telegraph(AttackPattern.VOLLEY)
	else:
		_chain_remaining = 0
		_begin_telegraph(AttackPattern.SLASH)


func _begin_telegraph(pat: AttackPattern, is_chain_followup: bool = false) -> void:
	if not is_chain_followup:
		_attack_counter += 1
	_pattern = pat
	_attack_parryable = (pat != AttackPattern.AOE_SLAM and pat != AttackPattern.FIRE_ZONE)

	if is_instance_valid(target_player):
		var to_p: Vector2 = target_player.global_position - global_position
		if to_p.length_squared() > 1.0:
			_attack_dir = to_p.normalized()

	# Crimson Seraph blinks behind/beside the player on BLINK_SLASH telegraph!
	if pat == AttackPattern.BLINK_SLASH and is_instance_valid(target_player):
		var old_pos: Vector2 = global_position
		var offset_dir: Vector2 = -_attack_dir
		if offset_dir.length_squared() < 0.1:
			offset_dir = Vector2.RIGHT
		var target_pos: Vector2 = target_player.global_position + offset_dir * 42.0
		target_pos.x = clampf(target_pos.x, arena_bounds.position.x, arena_bounds.position.x + arena_bounds.size.x)
		target_pos.y = clampf(target_pos.y, arena_bounds.position.y, arena_bounds.position.y + arena_bounds.size.y)
		global_position = target_pos
		_attack_dir = (target_player.global_position - global_position).normalized()
		blink_performed.emit(old_pos, global_position)

	state = State.TELEGRAPH
	var base_windup: float = 0.52
	match pat:
		AttackPattern.AOE_SLAM:
			base_windup = 0.68
		AttackPattern.LUNGE, AttackPattern.MULTI_LUNGE:
			base_windup = 0.42 if is_chain_followup else 0.56
		AttackPattern.DOUBLE_SLASH:
			base_windup = 0.36 if is_chain_followup else 0.50
		AttackPattern.BLINK_SLASH:
			base_windup = 0.46
		AttackPattern.VOLLEY, AttackPattern.FIRE_ZONE:
			base_windup = 0.62
	_state_timer = base_windup * (0.84 if phase == 2 else 1.0) * (0.9 if GameState.heroic_mode else 1.0)
	velocity = Vector2.ZERO
	queue_redraw()


func _begin_attack() -> void:
	state = State.ATTACK
	_state_timer = 0.28 if (_pattern == AttackPattern.LUNGE or _pattern == AttackPattern.MULTI_LUNGE) else 0.24
	_attack_hit_applied = false
	queue_redraw()


func _finish_attack_step() -> void:
	if _chain_remaining > 0 and state == State.ATTACK:
		_chain_remaining -= 1
		if _pattern == AttackPattern.BLINK_SLASH and phase == 2:
			_begin_telegraph(AttackPattern.AOE_SLAM, true)
		else:
			_begin_telegraph(_pattern, true)
		return
	state = State.RECOVER
	var base_rec: float = 0.52 if phase == 1 else 0.36
	_state_timer = base_rec * (0.85 if GameState.heroic_mode else 1.0)
	queue_redraw()


func _fire_volley() -> void:
	var count: int = 5 if phase == 2 else 3
	var spread: float = 0.55
	var base_ang: float = _attack_dir.angle()
	var dmg: int = int(roundf(float(_base_damage) * 0.72))
	for i: int in range(count):
		var frac: float = 0.0 if count == 1 else (float(i) / float(count - 1) - 0.5)
		var dir := Vector2.from_angle(base_ang + frac * spread * 2.0)
		projectile_requested.emit(global_position + dir * 20.0, dir * 165.0, dmg, true)


func _spawn_fire_zones() -> void:
	if not is_instance_valid(target_player):
		return
	var tick_dmg: int = maxi(int(roundf(float(_base_damage) * 0.35)), 8)
	var center: Vector2 = target_player.global_position
	hazard_requested.emit(center, 40.0, tick_dmg)
	aoe_impacted.emit(center, 52.0)
	if phase == 2:
		var side := Vector2(-_attack_dir.y, _attack_dir.x) * 56.0
		hazard_requested.emit(center + side, 34.0, tick_dmg)
		hazard_requested.emit(center - side, 34.0, tick_dmg)


func _check_hit_player() -> void:
	var reach: float = boss_data.attack_range * (1.28 if _pattern == AttackPattern.AOE_SLAM else 1.12)
	if _pattern == AttackPattern.AOE_SLAM:
		aoe_impacted.emit(global_position, reach + 18.0)

	if not is_instance_valid(target_player):
		return
	var dist: float = global_position.distance_to(target_player.global_position)
	if dist > reach:
		return

	var dmg: int = _base_damage
	if phase == 2:
		dmg = int(roundf(float(dmg) * 1.25))
	if _pattern == AttackPattern.AOE_SLAM:
		dmg = int(roundf(float(dmg) * 1.2))
	elif _pattern == AttackPattern.BLINK_SLASH:
		dmg = int(roundf(float(dmg) * 1.15))

	var outcome: StringName = target_player.call("receive_boss_attack", dmg, _attack_parryable, self)
	attack_resolved.emit(outcome, _attack_parryable)
	if outcome == &"parried":
		_chain_remaining = 0
		var bonuses: Dictionary = GameState.get_talisman_bonuses()
		var p_mult: float = float(bonuses.get("parry_posture_mult", 1.0))
		add_posture_damage(max_posture * 0.45 * p_mult)
		if state != State.STAGGERED:
			state = State.RECOVER
			_state_timer = 0.72


func _boss_state_tag() -> String:
	match state:
		State.CHASE:
			return "CHASE (P%d)" % phase
		State.TELEGRAPH:
			match _pattern:
				AttackPattern.AOE_SLAM:
					return "AOE SLAM: DODGE!"
				AttackPattern.FIRE_ZONE:
					return "FIRE ZONE: MOVE!"
				AttackPattern.DOUBLE_SLASH:
					return "DOUBLE SLASH: PARRY!"
				AttackPattern.MULTI_LUNGE:
					return "CHAIN POUNCE: PARRY/DODGE!"
				AttackPattern.BLINK_SLASH:
					return "BLINK CLEAVE: PARRY!"
				AttackPattern.LUNGE:
					return "LUNGE: PARRY/DODGE!"
				AttackPattern.VOLLEY:
					return "VOLLEY: PARRY/DODGE!"
				_:
					return "SLASH: PARRY!"
		State.ATTACK:
			return AttackPattern.keys()[_pattern]
		State.RECOVER:
			return "RECOVER"
		State.STAGGERED:
			return "STAGGERED -> RIPOSTE!"
		State.PHASE_SHIFT:
			return "PHASE 2 ROAR!"
		State.DEAD:
			return "DEAD"
	return "IDLE"


func _draw() -> void:
	if boss_data == null or state == State.DEAD:
		return

	var sz: float = float(boss_data.sprite_size)
	var half: float = sz * 0.5
	var box := Rect2(-half, -half, sz, sz)
	var font: Font = ThemeDB.fallback_font

	if not _sprite.visible:
		var fill_col: Color = Color(0.28, 0.14, 0.22, 0.72) if phase == 1 else Color(0.48, 0.12, 0.18, 0.80)
		if _hit_flash_timer > 0.0:
			fill_col = Color(0.95, 0.35, 0.35, 0.85)
		elif state == State.STAGGERED:
			fill_col = Color(0.85, 0.72, 0.22, 0.80)
		draw_rect(box, fill_col, true)
		draw_rect(box, Color(0.86, 0.82, 0.74, 0.9), false, 2.0)
		draw_string(font, Vector2(-half + 4.0, -4.0), "%s" % boss_data.display_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color.WHITE)
		draw_string(font, Vector2(-half + 4.0, 10.0), "[SPRITE %dx%d]" % [boss_data.sprite_size, boss_data.sprite_size], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.92, 0.84, 0.74))

	if GameState.is_placeholder_labels_enabled():
		draw_rect(box, Color(0.75, 0.24, 0.28, 0.55), false, 1.0)
		draw_arc(Vector2.ZERO, hit_radius, 0.0, TAU, 28, Color(0.55, 0.80, 0.58, 0.45), 1.0)
		var tag: String = "BOSS T%d %dx%d (HitR:%d) | %s" % [boss_data.tier, boss_data.sprite_size, boss_data.sprite_size, int(hit_radius), _boss_state_tag()]
		draw_string(font, Vector2(-half - 6.0, -half - 6.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.92, 0.88, 0.82, 0.95))

	if bleed_gauge > 1.0:
		var bw: float = 40.0
		var fill_w: float = bw * clampf(bleed_gauge / 100.0, 0.0, 1.0)
		draw_rect(Rect2(-bw * 0.5, half + 4.0, bw, 4.0), Color(0.15, 0.05, 0.08, 0.85), true)
		draw_rect(Rect2(-bw * 0.5, half + 4.0, fill_w, 4.0), Color(0.95, 0.16, 0.25, 0.95), true)

	if is_locked_on:
		draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 16, Color(0.92, 0.88, 0.78, 0.9), 1.5)
		draw_circle(Vector2.ZERO, 2.0, Color(0.95, 0.92, 0.86, 0.95))

	if state == State.PHASE_SHIFT:
		var t: float = clampf(1.0 - (_state_timer / 0.85), 0.0, 1.0)
		var wave_r: float = lerpf(hit_radius, hit_radius + 115.0, t)
		draw_arc(Vector2.ZERO, wave_r, 0.0, TAU, 36, Color(0.86, 0.18, 0.24, 1.0 - t), 4.0)
		draw_arc(Vector2.ZERO, wave_r * 0.72, 0.0, TAU, 28, Color(0.92, 0.88, 0.82, (1.0 - t) * 0.7), 2.0)
		return

	var reach: float = boss_data.attack_range * (1.28 if _pattern == AttackPattern.AOE_SLAM else 1.12)
	if state == State.TELEGRAPH:
		var warn_color: Color = Color(1.0, 0.92, 0.48, 0.48) if _attack_parryable else Color(1.0, 0.2, 0.25, 0.48)
		if _pattern == AttackPattern.AOE_SLAM:
			draw_circle(Vector2.ZERO, reach, Color(warn_color.r, warn_color.g, warn_color.b, 0.22))
			draw_arc(Vector2.ZERO, reach, 0.0, TAU, 32, warn_color, 2.5)
		elif _pattern == AttackPattern.LUNGE or _pattern == AttackPattern.MULTI_LUNGE:
			draw_line(Vector2.ZERO, _attack_dir * (reach * 1.4), warn_color, 4.0)
		elif _pattern == AttackPattern.VOLLEY or _pattern == AttackPattern.FIRE_ZONE:
			draw_arc(Vector2.ZERO, hit_radius + 10.0, _attack_dir.angle() - 0.8, _attack_dir.angle() + 0.8, 12, warn_color, 3.0)
		else:
			var ang: float = _attack_dir.angle()
			draw_arc(Vector2.ZERO, reach, ang - 0.75, ang + 0.75, 16, warn_color, 4.0)
	elif state == State.ATTACK:
		var hit_color: Color = Color(1.0, 0.95, 0.85, 0.7) if _attack_parryable else Color(1.0, 0.25, 0.2, 0.65)
		if _pattern == AttackPattern.AOE_SLAM:
			draw_circle(Vector2.ZERO, reach, Color(hit_color.r, hit_color.g, hit_color.b, 0.35))
		elif _pattern != AttackPattern.VOLLEY and _pattern != AttackPattern.FIRE_ZONE:
			var ang: float = _attack_dir.angle()
			draw_arc(Vector2.ZERO, reach, ang - 0.85, ang + 0.85, 16, hit_color, 6.0)
	elif state == State.STAGGERED:
		draw_arc(Vector2.ZERO, hit_radius + 8.0, 0.0, TAU, 24, Color(1.0, 0.86, 0.25, 0.9), 2.5)
