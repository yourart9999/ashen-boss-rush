class_name CombatMath
extends RefCounted
## Pure combat, stat-scaling, weapon reinforcement (+0..+10), EXP, shards, and boss-loot math (100% headless-testable).

const BASE_HP: int = 100
const HP_PER_VIT: int = 18
const BASE_STAMINA: float = 80.0
const STAMINA_PER_END: float = 10.0
const MAX_WEAPON_UPGRADE: int = 10
const MAX_NG_PLUS: int = 7
const BASE_FLASKS: int = 3
const MAX_FLASK_LEVEL: int = 3


static func calc_max_hp(vit: int) -> int:
	return BASE_HP + maxi(vit - 1, 0) * HP_PER_VIT


static func calc_max_stamina(endurance: int) -> float:
	return BASE_STAMINA + float(maxi(endurance - 1, 0)) * STAMINA_PER_END


static func calc_max_flasks(flask_level: int) -> int:
	return BASE_FLASKS + clampi(flask_level, 0, MAX_FLASK_LEVEL)


static func calc_boss_hurtbox_radius(sprite_size: int) -> float:
	# Bigger bosses have proportionally larger hurtboxes so hitting colossal 96x96 / 128x128 bosses feels fair & responsive.
	if sprite_size <= 64:
		return 30.0
	if sprite_size <= 96:
		return 48.0
	return maxf(float(sprite_size) * 0.52, 66.0)


static func calc_weapon_damage(
	weapon: WeaponData,
	strength: int,
	dexterity: int,
	is_heavy: bool = false,
	is_riposte: bool = false,
	combo_step: int = 1,
	is_skill: bool = false,
	upgrade_level: int = 0,
	allow_uncapped_upgrade: bool = false,
	is_v2_awakened: bool = false,
	is_counter_strike: bool = false,
	is_guard_counter: bool = false,
	buff_mult: float = 1.0
) -> int:
	var str_bonus: float = float(maxi(strength - 1, 0)) * 2.2 * weapon.str_scaling
	var dex_bonus: float = float(maxi(dexterity - 1, 0)) * 2.0 * weapon.dex_scaling
	var clamped_up: int = maxi(upgrade_level, 0) if allow_uncapped_upgrade else clampi(upgrade_level, 0, MAX_WEAPON_UPGRADE)
	var upgrade_mult: float = 1.0 + float(clamped_up) * 0.12
	var raw: float = (float(weapon.base_damage) + str_bonus + dex_bonus) * upgrade_mult
	if is_v2_awakened:
		raw *= 1.20
	if is_skill:
		raw *= weapon.skill_multiplier
	elif is_guard_counter:
		raw *= 1.90
	elif is_heavy:
		raw *= weapon.heavy_multiplier
	elif combo_step >= 3:
		raw *= 1.35
	if is_counter_strike:
		raw *= 1.60
	if is_riposte:
		raw *= 2.4 + float(maxi(dexterity - 1, 0)) * 0.04
	raw *= maxf(buff_mult, 1.0)
	return maxi(int(roundf(raw)), 1)


static func calc_weapon_upgrade_shard_cost(current_upgrade: int) -> int:
	var lv: int = clampi(current_upgrade, 0, MAX_WEAPON_UPGRADE - 1)
	return 1 + lv


static func calc_weapon_upgrade_exp_cost(current_upgrade: int) -> int:
	var lv: int = clampi(current_upgrade, 0, MAX_WEAPON_UPGRADE - 1)
	return int(roundf(300.0 * pow(float(lv + 1), 1.4)))


static func calc_exp_for_next_level(current_level: int) -> int:
	var lv: int = maxi(current_level, 1)
	return int(roundf(350.0 * pow(float(lv), 1.45)))


static func calc_total_spent_level_exp(current_level: int) -> int:
	var total: int = 0
	for lv: int in range(1, maxi(current_level, 1)):
		total += calc_exp_for_next_level(lv)
	return total


static func calc_bleed_proc_damage(boss_max_hp: int) -> int:
	return maxi(int(roundf(float(boss_max_hp) * 0.11)), 25)


## Returns {"hp_damage": int, "stamina_cost": float} when blocking an incoming hit.
static func calc_guard_result(
	incoming_damage: int,
	reduction_bonus: float = 0.0,
	stamina_mult: float = 1.0
) -> Dictionary:
	var reduction: float = clampf(0.70 + reduction_bonus, 0.50, 0.90)
	var hp_dmg: int = maxi(int(roundf(float(incoming_damage) * (1.0 - reduction))), 1)
	var stam_cost: float = maxf(float(incoming_damage) * 0.65 * stamina_mult, 8.0)
	return {"hp_damage": hp_dmg, "stamina_cost": stam_cost}


static func calc_boss_hp(boss: BossData, heroic_mode: bool = false, ng_plus: int = 0) -> int:
	var ng: int = clampi(ng_plus, 0, MAX_NG_PLUS)
	var ng_mult: float = 1.0 + float(ng) * 0.28
	return int(roundf(float(boss.max_hp) * (1.60 if heroic_mode else 1.0) * ng_mult))


static func calc_boss_damage(boss: BossData, heroic_mode: bool = false, ng_plus: int = 0) -> int:
	var ng: int = clampi(ng_plus, 0, MAX_NG_PLUS)
	var ng_mult: float = 1.0 + float(ng) * 0.18
	return int(roundf(float(boss.attack_damage) * (1.35 if heroic_mode else 1.0) * ng_mult))


static func calc_boss_exp_reward(
	boss: BossData,
	no_hit_clear: bool = false,
	heroic_mode: bool = false,
	exp_mult: float = 1.0,
	ng_plus: int = 0
) -> int:
	var ng: int = clampi(ng_plus, 0, MAX_NG_PLUS)
	var ng_mult: float = 1.0 + float(ng) * 0.45
	var reward: float = float(boss.base_exp) * maxf(exp_mult, 1.0) * ng_mult
	if heroic_mode:
		reward *= 2.0
	if no_hit_clear:
		reward *= 1.35
	return maxi(int(roundf(reward)), 1)


static func calc_boss_shards(
	boss: BossData,
	heroic_mode: bool = false,
	duplicate_drop: bool = false,
	ng_plus: int = 0
) -> int:
	var ng: int = clampi(ng_plus, 0, MAX_NG_PLUS)
	var base: int = int(pow(2.0, float(maxi(boss.tier - 1, 0)))) + ng
	if heroic_mode:
		base *= 2
	if duplicate_drop:
		base += maxi(boss.tier, 1)
	return maxi(base, 1)


static func calc_gauntlet_bonus_exp(heroic_mode: bool = false, ng_plus: int = 0) -> int:
	var ng: int = clampi(ng_plus, 0, MAX_NG_PLUS)
	var base: float = 70000.0 if heroic_mode else 30000.0
	return int(roundf(base * (1.0 + float(ng) * 0.45)))


## Pity EXP on defeat (like Khazan): rewards learning the boss based on % HP dealt.
static func calc_pity_exp(boss: BossData, hp_damage_ratio: float, heroic_mode: bool = false, ng_plus: int = 0) -> int:
	var clamped: float = clampf(hp_damage_ratio, 0.0, 0.95)
	if clamped < 0.10:
		return 0
	var ng: int = clampi(ng_plus, 0, MAX_NG_PLUS)
	var mult: float = (2.0 if heroic_mode else 1.0) * (1.0 + float(ng) * 0.45)
	return maxi(int(roundf(float(boss.base_exp) * mult * clamped * 0.22)), 1)


static func roll_boss_loot(
	boss: BossData,
	luck: int,
	is_first_clear: bool,
	rng: RandomNumberGenerator
) -> StringName:
	if is_first_clear and boss.guaranteed_first_weapon != &"":
		return boss.guaranteed_first_weapon
	if boss.drop_table.is_empty():
		return &""

	# Higher LCK shifts weight toward later (rarer) entries in drop_table.
	var luck_factor: float = 1.0 + float(maxi(luck - 1, 0)) * 0.06
	var total_weight: float = 0.0
	var adjusted: Array[Dictionary] = []
	var count: int = boss.drop_table.size()
	for idx: int in range(count):
		var entry: Dictionary = boss.drop_table[idx]
		var w: float = float(entry.get("weight", 1.0))
		if idx > 0:
			w *= pow(luck_factor, float(idx))
		total_weight += w
		adjusted.append({"weapon_id": StringName(entry.get("weapon_id", &"")), "weight": w})

	if total_weight <= 0.0:
		return &""

	var roll: float = rng.randf_range(0.0, total_weight)
	var acc: float = 0.0
	for item: Dictionary in adjusted:
		acc += float(item["weight"])
		if roll <= acc:
			return item["weapon_id"] as StringName
	return adjusted[adjusted.size() - 1]["weapon_id"] as StringName
