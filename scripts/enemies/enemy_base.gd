class_name EnemyBase
extends CharacterBody2D
## Souls-like Regular Enemy with 4 Archetypes:
## 1) hollow_soldier (48x48 melee)
## 2) shield_knight (56x56 directional shield — break with Heavy/Skill/Guard Counter or flank)
## 3) crossbow_cultist (48x48 ranged parryable bolt)
## 4) elite_warden (64x64 heavy guard with 2-hit combo + red AoE slam, drops Upgrade Shard)

signal damage_taken(amount: int, is_riposte: bool, world_pos: Vector2)
signal bleed_triggered(damage: int, world_pos: Vector2)
signal projectile_requested(spawn_pos: Vector2, vel: Vector2, dmg: int, parryable: bool)
signal enemy_died(exp_reward: int, shard_reward: int, world_pos: Vector2)

enum State {
	IDLE,
	CHASE,
	TELEGRAPH,
	ATTACK,
	RECOVER,
	STAGGERED,
	DEAD,
}

var archetype: StringName = &"hollow_soldier"
var display_name: String = "ทหารโครงกระดูก"
var sprite_size: int = 48
var hit_radius: float = 22.0
var home_pos: Vector2 = Vector2.ZERO
var target_player: Node2D = null

var max_hp: int = 90
var hp: int = 90
var max_posture: float = 55.0
var posture: float = 0.0
var bleed_gauge: float = 0.0
var move_speed: float = 64.0
var attack_damage: int = 16
var attack_range: float = 36.0
var aggro_range: float = 155.0
var leash_range: float = 280.0
var exp_reward: int = 180
var shard_reward: int = 0
var has_shield: bool = false
var is_ranged: bool = false
var is_elite: bool = false

var state: State = State.IDLE
var is_locked_on: bool = false
var facing: Vector2 = Vector2.LEFT

var _state_timer: float = 0.0
var _posture_decay_delay: float = 0.0
var _hit_flash_timer: float = 0.0
var _attack_hit_applied: bool = false
var _attack_parryable: bool = true
var _is_aoe_slam: bool = false
var _attack_counter: int = 0
var _chain_left: int = 0


func setup(p_archetype: StringName, spawn_pos: Vector2, player_ref: Node2D, tier_scale: float = 1.0) -> void:
	archetype = p_archetype
	home_pos = spawn_pos
	global_position = spawn_pos
	target_player = player_ref
	add_to_group(&"combat_enemies")

	var ng_hp: float = 1.0 + float(GameState.ng_plus_level) * 0.25
	var ng_dmg: float = 1.0 + float(GameState.ng_plus_level) * 0.16

	match archetype:
		&"shield_knight":
			display_name = "อัศวินโล่เหล็ก"
			sprite_size = 56
			hit_radius = 26.0
			max_hp = int(roundf(135.0 * tier_scale * ng_hp))
			max_posture = 75.0 * tier_scale
			move_speed = 54.0
			attack_damage = int(roundf(20.0 * tier_scale * ng_dmg))
			attack_range = 40.0
			aggro_range = 155.0
			exp_reward = int(roundf(280.0 * tier_scale))
			has_shield = true
		&"crossbow_cultist":
			display_name = "พลหน้าไม้ต้องสาป"
			sprite_size = 48
			hit_radius = 22.0
			max_hp = int(roundf(75.0 * tier_scale * ng_hp))
			max_posture = 45.0 * tier_scale
			move_speed = 58.0
			attack_damage = int(roundf(18.0 * tier_scale * ng_dmg))
			attack_range = 148.0
			aggro_range = 195.0
			exp_reward = int(roundf(230.0 * tier_scale))
			is_ranged = true
		&"elite_warden":
			display_name = "องครักษ์เถ้าทมิฬ"
			sprite_size = 64
			hit_radius = 30.0
			max_hp = int(roundf(240.0 * tier_scale * ng_hp))
			max_posture = 105.0 * tier_scale
			move_speed = 66.0
			attack_damage = int(roundf(28.0 * tier_scale * ng_dmg))
			attack_range = 48.0
			aggro_range = 175.0
			exp_reward = int(roundf(650.0 * tier_scale))
			shard_reward = 1
			is_elite = true
		_:
			display_name = "ทหารโครงกระดูก"
			sprite_size = 48
			hit_radius = 22.0
			max_hp = int(roundf(88.0 * tier_scale * ng_hp))
			max_posture = 52.0 * tier_scale
			move_speed = 68.0
			attack_damage = int(roundf(15.0 * tier_scale * ng_dmg))
			attack_range = 36.0
			aggro_range = 150.0
			exp_reward = int(roundf(180.0 * tier_scale))

	hp = max_hp
	posture = 0.0
	bleed_gauge = 0.0
	state = State.IDLE

	if get_child_count() == 0:
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 12.0 if sprite_size <= 56 else 16.0
		col.shape = shape
		add_child(col)
	collision_layer = 4
	collision_mask = 1
	queue_redraw()


func is_staggered() -> bool:
	return state == State.STAGGERED


func is_alive() -> bool:
	return state != State.DEAD


func take_knife_hit(damage: int, posture_damage: float) -> void:
	if state == State.DEAD:
		return
	_posture_decay_delay = 3.2
	take_player_hit(damage, posture_damage, false, 0.0)


func take_player_hit(damage: int, posture_damage: float, was_riposte: bool, bleed_buildup: float = 0.0, attacker_pos: Vector2 = Vector2.INF, guard_breaker: bool = false) -> void:
	if state == State.DEAD:
		return

	# Shield Knight blocks frontal light hits unless broken by Heavy/Skill/Guard Counter/Riposte or flanked!
	var final_dmg: int = damage
	var final_posture: float = posture_damage
	if has_shield and not was_riposte and state in [State.IDLE, State.CHASE]:
		var from_front: bool = true
		if attacker_pos != Vector2.INF:
			var to_atk: Vector2 = (attacker_pos - global_position).normalized()
			from_front = facing.dot(to_atk) > 0.15
		if from_front and not guard_breaker:
			final_dmg = maxi(int(roundf(float(damage) * 0.30)), 2)
			final_posture *= 0.65
			AudioManager.play_sfx(&"block")
		elif from_front and guard_breaker:
			final_posture *= 1.8

	hp = maxi(hp - final_dmg, 0)
	_hit_flash_timer = 0.11
	_posture_decay_delay = 2.4
	damage_taken.emit(final_dmg, was_riposte, global_position + Vector2(0, -hit_radius - 6.0))

	if bleed_buildup > 0.0 and hp > 0:
		bleed_gauge += bleed_buildup
		if bleed_gauge >= 100.0:
			bleed_gauge = 0.0
			var b_dmg: int = maxi(int(roundf(float(max_hp) * 0.22)), 20)
			hp = maxi(hp - b_dmg, 0)
			bleed_triggered.emit(b_dmg, global_position + Vector2(0, -hit_radius - 14.0))

	if was_riposte and state == State.STAGGERED:
		posture = 0.0
		state = State.RECOVER
		_state_timer = 0.45
	else:
		add_posture_damage(final_posture)

	if hp <= 0:
		_die()
		return
	if state == State.IDLE:
		state = State.CHASE
	queue_redraw()


func add_posture_damage(amount: float) -> void:
	if state == State.DEAD or state == State.STAGGERED:
		return
	_posture_decay_delay = 2.4
	posture = minf(posture + amount, max_posture)
	if posture >= max_posture:
		state = State.STAGGERED
		_chain_left = 0
		_state_timer = 2.3
		velocity = Vector2.ZERO
		queue_redraw()


func _die() -> void:
	state = State.DEAD
	velocity = Vector2.ZERO
	enemy_died.emit(exp_reward, shard_reward, global_position)
	queue_free()


func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(_hit_flash_timer - delta, 0.0)
	if _posture_decay_delay > 0.0:
		_posture_decay_delay = maxf(_posture_decay_delay - delta, 0.0)
	elif state in [State.IDLE, State.CHASE] and posture > 0.0:
		posture = maxf(posture - 6.0 * delta, 0.0)
	if bleed_gauge > 0.0:
		bleed_gauge = maxf(bleed_gauge - 4.0 * delta, 0.0)

	match state:
		State.IDLE:
			velocity = velocity.move_toward(Vector2.ZERO, 300.0 * delta)
			if is_instance_valid(target_player) and global_position.distance_to(target_player.global_position) <= aggro_range:
				state = State.CHASE
		State.CHASE:
			_process_chase()
		State.TELEGRAPH:
			_state_timer -= delta
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				state = State.ATTACK
				_state_timer = 0.22
				_attack_hit_applied = false
		State.ATTACK:
			_state_timer -= delta
			if not is_ranged and not _is_aoe_slam:
				velocity = facing * (move_speed * 1.9)
			else:
				velocity = Vector2.ZERO
			if not _attack_hit_applied and _state_timer <= 0.12:
				_attack_hit_applied = true
				if is_ranged:
					projectile_requested.emit(global_position + facing * 16.0, facing * 170.0, attack_damage, true)
				else:
					_check_hit_player()
			if _state_timer <= 0.0:
				if _chain_left > 0:
					_chain_left -= 1
					_start_telegraph(false, true)
				else:
					state = State.RECOVER
					_state_timer = 0.65 if is_ranged else 0.55
		State.RECOVER:
			_state_timer -= delta
			velocity = velocity.move_toward(Vector2.ZERO, 380.0 * delta)
			if _state_timer <= 0.0:
				state = State.CHASE
		State.STAGGERED:
			_state_timer -= delta
			velocity = Vector2.ZERO
			if _state_timer <= 0.0:
				posture = 0.0
				state = State.CHASE

	move_and_slide()
	queue_redraw()


func _process_chase() -> void:
	if not is_instance_valid(target_player):
		state = State.IDLE
		return
	var dist_home: float = global_position.distance_to(home_pos)
	var to_p: Vector2 = target_player.global_position - global_position
	var dist_p: float = to_p.length()

	if dist_home > leash_range and dist_p > aggro_range:
		var back: Vector2 = (home_pos - global_position).normalized()
		facing = back
		velocity = back * move_speed
		if dist_home < 16.0:
			state = State.IDLE
		return

	if dist_p > 1.0:
		facing = to_p.normalized()

	if is_ranged:
		if dist_p < 68.0:
			velocity = -facing * (move_speed * 0.75)
		elif dist_p <= attack_range:
			velocity = Vector2.ZERO
			_start_telegraph(false, false)
		else:
			velocity = facing * move_speed
		return

	if dist_p <= attack_range:
		_attack_counter += 1
		var do_slam: bool = is_elite and (_attack_counter % 3 == 0)
		_chain_left = 1 if (is_elite and not do_slam) else 0
		_start_telegraph(do_slam, false)
	else:
		velocity = facing * move_speed


func _start_telegraph(aoe_slam: bool, followup: bool) -> void:
	_is_aoe_slam = aoe_slam
	_attack_parryable = not aoe_slam
	state = State.TELEGRAPH
	if aoe_slam:
		_state_timer = 0.66
	elif is_ranged:
		_state_timer = 0.56
	else:
		_state_timer = 0.34 if followup else 0.46
	velocity = Vector2.ZERO


func _check_hit_player() -> void:
	if not is_instance_valid(target_player):
		return
	var reach: float = attack_range * (1.35 if _is_aoe_slam else 1.15)
	if global_position.distance_to(target_player.global_position) > reach:
		return
	var dmg: int = int(roundf(float(attack_damage) * (1.25 if _is_aoe_slam else 1.0)))
	var outcome: StringName = target_player.call("receive_boss_attack", dmg, _attack_parryable, self)
	if outcome == &"parried":
		_chain_left = 0
		add_posture_damage(max_posture * 0.85)
		if state != State.STAGGERED:
			state = State.RECOVER
			_state_timer = 0.75


func _state_tag() -> String:
	match state:
		State.IDLE:
			return "IDLE"
		State.CHASE:
			return "SHIELD CHASE" if has_shield else "CHASE"
		State.TELEGRAPH:
			return "RED SLAM!" if _is_aoe_slam else ("AIM BOLT" if is_ranged else "PARRY!")
		State.ATTACK:
			return "ATTACK"
		State.RECOVER:
			return "RECOVER"
		State.STAGGERED:
			return "RIPOSTE!"
	return ""


func _draw() -> void:
	var half: float = float(sprite_size) * 0.5
	var box := Rect2(-half * 0.65, -half * 0.65, float(sprite_size) * 0.65, float(sprite_size) * 0.65)
	var body_col: Color = Color(0.24, 0.28, 0.36, 0.92)
	if is_elite:
		body_col = Color(0.42, 0.14, 0.20, 0.94)
	elif has_shield:
		body_col = Color(0.22, 0.30, 0.44, 0.94)
	elif is_ranged:
		body_col = Color(0.32, 0.22, 0.36, 0.92)
	if _hit_flash_timer > 0.0:
		body_col = Color(0.95, 0.36, 0.36, 0.95)
	elif state == State.STAGGERED:
		body_col = Color(0.88, 0.78, 0.34, 0.94)

	# Medieval silhouette body + outline
	draw_rect(box, body_col, true)
	draw_rect(box, Color(0.84, 0.80, 0.74, 0.92), false, 1.5)
	# Direction indicator / weapon silhouette
	draw_line(Vector2.ZERO, facing * (hit_radius * 0.75), Color(0.89, 0.87, 0.83, 0.85), 2.0)

	if has_shield and state in [State.IDLE, State.CHASE]:
		draw_arc(Vector2.ZERO, hit_radius * 0.78, facing.angle() - 1.0, facing.angle() + 1.0, 10, Color(0.45, 0.68, 0.92, 0.95), 3.0)

	# HP bar & Posture bar above enemy
	var bw: float = 30.0 if not is_elite else 42.0
	var hp_ratio: float = clampf(float(hp) / float(maxi(max_hp, 1)), 0.0, 1.0)
	var pos_ratio: float = clampf(posture / maxf(max_posture, 1.0), 0.0, 1.0)
	draw_rect(Rect2(-bw * 0.5, -half * 0.75 - 8.0, bw, 3.5), Color(0.06, 0.05, 0.07, 0.9), true)
	draw_rect(Rect2(-bw * 0.5, -half * 0.75 - 8.0, bw * hp_ratio, 3.5), Color(0.76, 0.16, 0.22, 0.95), true)
	if pos_ratio > 0.02:
		draw_rect(Rect2(-bw * 0.5, -half * 0.75 - 4.0, bw * pos_ratio, 2.0), Color(0.90, 0.86, 0.72, 0.95), true)

	if is_locked_on:
		draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 14, Color(0.94, 0.90, 0.78, 0.95), 1.5)
		draw_circle(Vector2.ZERO, 2.0, Color.WHITE)

	# Telegraph / Attack visuals
	if state == State.TELEGRAPH:
		var warn: Color = Color(1.0, 0.92, 0.48, 0.65) if _attack_parryable else Color(0.95, 0.20, 0.24, 0.65)
		if _is_aoe_slam:
			draw_arc(Vector2.ZERO, attack_range * 1.35, 0.0, TAU, 24, warn, 2.5)
		elif is_ranged:
			draw_line(Vector2.ZERO, facing * 42.0, warn, 2.0)
		else:
			draw_arc(Vector2.ZERO, attack_range, facing.angle() - 0.75, facing.angle() + 0.75, 12, warn, 3.0)
	elif state == State.ATTACK and not is_ranged:
		var atk_col: Color = Color(0.96, 0.92, 0.82, 0.75) if _attack_parryable else Color(0.95, 0.24, 0.22, 0.75)
		if _is_aoe_slam:
			draw_circle(Vector2.ZERO, attack_range * 1.35, Color(atk_col.r, atk_col.g, atk_col.b, 0.30))
		else:
			draw_arc(Vector2.ZERO, attack_range, facing.angle() - 0.8, facing.angle() + 0.8, 12, atk_col, 4.5)
	elif state == State.STAGGERED:
		draw_arc(Vector2.ZERO, hit_radius + 4.0, 0.0, TAU, 18, Color(1.0, 0.86, 0.28, 0.92), 2.0)

	if GameState.is_placeholder_labels_enabled():
		var font: Font = ThemeDB.fallback_font
		var tag: String = "%s %dx%d | %s" % [display_name, sprite_size, sprite_size, _state_tag()]
		draw_string(font, Vector2(-half, -half * 0.75 - 12.0), tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.88, 0.85, 0.80, 0.92))
