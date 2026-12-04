class_name CombatMath
extends RefCounted
## Pure combat, stat-scaling, EXP, and boss-loot math (100% unit-testable headless).

const BASE_HP: int = 100
const HP_PER_VIT: int = 18
const BASE_STAMINA: float = 80.0
const STAMINA_PER_END: float = 10.0


static func calc_max_hp(vit: int) -> int:
	return BASE_HP + maxi(vit - 1, 0) * HP_PER_VIT


static func calc_max_stamina(endurance: int) -> float:
	return BASE_STAMINA + float(maxi(endurance - 1, 0)) * STAMINA_PER_END


static func calc_weapon_damage(
	weapon: WeaponData,
	strength: int,
	dexterity: int,
	is_heavy: bool = false,
	is_riposte: bool = false
) -> int:
	var str_bonus: float = float(maxi(strength - 1, 0)) * 2.2 * weapon.str_scaling
	var dex_bonus: float = float(maxi(dexterity - 1, 0)) * 2.0 * weapon.dex_scaling
	var raw: float = float(weapon.base_damage) + str_bonus + dex_bonus
	if is_heavy:
		raw *= weapon.heavy_multiplier
	if is_riposte:
		raw *= 2.4 + float(maxi(dexterity - 1, 0)) * 0.04
	return maxi(int(roundf(raw)), 1)


static func calc_exp_for_next_level(current_level: int) -> int:
	var lv: int = maxi(current_level, 1)
	return int(roundf(350.0 * pow(float(lv), 1.45)))


static func calc_boss_exp_reward(boss: BossData, no_hit_clear: bool = false) -> int:
	var reward: float = float(boss.base_exp)
	if no_hit_clear:
		reward *= 1.35
	return maxi(int(roundf(reward)), 1)


## Pity EXP on defeat (like Khazan): rewards learning the boss based on % HP dealt.
static func calc_pity_exp(boss: BossData, hp_damage_ratio: float) -> int:
	var clamped: float = clampf(hp_damage_ratio, 0.0, 0.95)
	if clamped < 0.10:
		return 0
	return maxi(int(roundf(float(boss.base_exp) * clamped * 0.22)), 1)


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

	# Higher LCK shifts weight slightly toward later (rarer) entries in drop_table.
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
