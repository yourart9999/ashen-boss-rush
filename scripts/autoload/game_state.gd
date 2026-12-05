extends Node
## Global progression: Dual Loadout, Hardcore Kill V2.0, Flask Upgrade & Physick, Consumables, Bestiary Records, Achievements & Titles, NG+0..7, GM Mode, and JSON Save/Load.

signal state_changed
signal achievement_unlocked(ach_name: String, reward_shards: int)

const SAVE_PATH: String = "user://ashen_boss_rush_save.json"
const MAX_EQUIPPED_TALISMANS: int = 2
const RESIN_COST_EXP: int = 450
const KNIFE_PACK_COST_EXP: int = 350

const PHYSICK_ORDER: Array[StringName] = [&"iron_bubble", &"stamina_surge", &"crimson_fury"]

var level: int = 1
var exp_points: int = 0
var upgrade_shards: int = 0
var ashen_tears: int = 0
var flask_level: int = 0
var selected_physick: StringName = &"iron_bubble"

var resin_count: int = 2
var knife_count: int = 5

var stats: Dictionary[StringName, int] = {
	&"vit": 1,
	&"end": 1,
	&"str": 1,
	&"dex": 1,
	&"lck": 1,
}

var owned_weapons: Array[StringName] = [&"rusty_shortsword"]
var weapon_upgrades: Dictionary[StringName, int] = {&"rusty_shortsword": 0}
var awakened_weapons: Dictionary[StringName, bool] = {}
var equipped_weapon_id: StringName = &"rusty_shortsword"
var secondary_weapon_id: StringName = &""

var unlocked_talismans: Array[StringName] = [&"parry_crest", &"wind_charm", &"titan_shield"]
var equipped_talismans: Array[StringName] = [&"parry_crest"]

# Bestiary & Records
var defeated_bosses: Dictionary[StringName, int] = {}
var boss_best_times: Dictionary[StringName, float] = {}
var boss_no_hit_clears: Dictionary[StringName, int] = {}
var boss_hardcore_clears: Dictionary[StringName, int] = {}
var boss_attempts: Dictionary[StringName, int] = {}

# Achievements & Titles
var unlocked_achievements: Array[StringName] = []
var equipped_title: String = "นักล่าไร้นาม"

var selected_boss_id: StringName = &"iron_warden"
var heroic_mode: bool = false
var training_mode: bool = false
var gm_mode: bool = false
var gm_god_mode: bool = false
var ng_plus_level: int = 0
var max_unlocked_ng_plus: int = 0

# Boss Rush (Gauntlet) run state (ephemeral)
var gauntlet_active: bool = false
var gauntlet_index: int = 0
var gauntlet_elapsed_sec: float = 0.0
var gauntlet_best_time_sec: float = 0.0
var gauntlet_clears: int = 0

var last_battle_summary: Dictionary = {}

var _weapons: Dictionary[StringName, WeaponData] = {}
var _bosses: Dictionary[StringName, BossData] = {}
var _boss_order: Array[StringName] = []
var _talismans: Dictionary[StringName, TalismanData] = {}
var _talisman_order: Array[StringName] = []
var _achievements: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_build_catalogs()
	load_game()


func has_save_file() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func is_mobile_controls_enabled() -> bool:
	return SettingsManager.is_mobile_hud_visible()


func is_placeholder_labels_enabled() -> bool:
	return SettingsManager.show_placeholder_labels


func is_immortal() -> bool:
	return training_mode or (gm_mode and gm_god_mode)


func set_gm_mode(enabled: bool) -> void:
	gm_mode = enabled
	if gm_mode:
		unlock_all_for_gm()
	save_game()
	state_changed.emit()


func toggle_gm_god_mode() -> void:
	if not gm_mode:
		set_gm_mode(true)
	gm_god_mode = not gm_god_mode
	save_game()
	state_changed.emit()


func unlock_all_for_gm() -> void:
	for wid: StringName in _weapons.keys():
		if not owned_weapons.has(wid):
			owned_weapons.append(wid)
		if not weapon_upgrades.has(wid):
			weapon_upgrades[wid] = 0
		awakened_weapons[wid] = true
	if secondary_weapon_id == &"" and owned_weapons.size() > 1:
		secondary_weapon_id = owned_weapons[1]
	for tid: StringName in _talisman_order:
		if not unlocked_talismans.has(tid):
			unlocked_talismans.append(tid)
	max_unlocked_ng_plus = CombatMath.MAX_NG_PLUS
	flask_level = CombatMath.MAX_FLASK_LEVEL
	ashen_tears = maxi(ashen_tears, 10)
	resin_count = maxi(resin_count, 99)
	knife_count = maxi(knife_count, 99)
	exp_points = maxi(exp_points, 500000)
	upgrade_shards = maxi(upgrade_shards, 999)
	save_game()
	state_changed.emit()


func get_weapon(weapon_id: StringName) -> WeaponData:
	return _weapons.get(weapon_id, _weapons[&"rusty_shortsword"])


func get_equipped_weapon() -> WeaponData:
	return get_weapon(equipped_weapon_id)


func get_secondary_weapon() -> WeaponData:
	if secondary_weapon_id == &"" or not _weapons.has(secondary_weapon_id):
		return null
	return _weapons[secondary_weapon_id]


func is_weapon_awakened(weapon_id: StringName) -> bool:
	return bool(awakened_weapons.get(weapon_id, false))


func get_weapon_upgrade_level(weapon_id: StringName) -> int:
	var lv: int = int(weapon_upgrades.get(weapon_id, 0))
	return maxi(lv, 0) if gm_mode else clampi(lv, 0, CombatMath.MAX_WEAPON_UPGRADE)


func get_boss(boss_id: StringName) -> BossData:
	return _bosses.get(boss_id, _bosses[&"iron_warden"])


func get_selected_boss() -> BossData:
	return get_boss(selected_boss_id)


func get_all_bosses() -> Array[BossData]:
	var result: Array[BossData] = []
	for id: StringName in _boss_order:
		result.append(_bosses[id])
	return result


func get_all_talismans() -> Array[TalismanData]:
	var result: Array[TalismanData] = []
	for id: StringName in _talisman_order:
		result.append(_talismans[id])
	return result


func get_all_achievements() -> Array[Dictionary]:
	return _achievements


func get_max_hp() -> int:
	return CombatMath.calc_max_hp(stats[&"vit"])


func get_max_stamina() -> float:
	return CombatMath.calc_max_stamina(stats[&"end"])


func get_max_flasks() -> int:
	return CombatMath.calc_max_flasks(flask_level)


func get_next_level_cost() -> int:
	return CombatMath.calc_exp_for_next_level(level)


func get_physick_label(physick_id: StringName = selected_physick) -> String:
	match physick_id:
		&"iron_bubble":
			return "เกราะโลหิต (กัน 1 ฮิตเต็ม)"
		&"stamina_surge":
			return "ลมหายใจเหล็ก (Stamina 2x 18วิ)"
		&"crimson_fury":
			return "โทสะจันทรา (+30% ดาเมจ 18วิ)"
	return "เกราะโลหิต"


func cycle_physick() -> void:
	var idx: int = PHYSICK_ORDER.find(selected_physick)
	selected_physick = PHYSICK_ORDER[(idx + 1) % PHYSICK_ORDER.size()]
	save_game()
	state_changed.emit()


func upgrade_flask() -> bool:
	if flask_level >= CombatMath.MAX_FLASK_LEVEL:
		return false
	if not gm_mode:
		if ashen_tears <= 0:
			return false
		ashen_tears -= 1
	flask_level += 1
	save_game()
	state_changed.emit()
	return true


func buy_resin() -> bool:
	if not gm_mode:
		if exp_points < RESIN_COST_EXP:
			return false
		exp_points -= RESIN_COST_EXP
	resin_count += 1
	save_game()
	state_changed.emit()
	return true


func buy_knives() -> bool:
	if not gm_mode:
		if exp_points < KNIFE_PACK_COST_EXP:
			return false
		exp_points -= KNIFE_PACK_COST_EXP
	knife_count += 5
	save_game()
	state_changed.emit()
	return true


func consume_resin() -> bool:
	if gm_mode or training_mode:
		return true
	if resin_count <= 0:
		return false
	resin_count -= 1
	save_game()
	return true


func consume_knife() -> bool:
	if gm_mode or training_mode:
		return true
	if knife_count <= 0:
		return false
	knife_count -= 1
	save_game()
	return true


func get_talisman_bonuses() -> Dictionary:
	var b: Dictionary = {
		"parry_window_bonus": 0.0,
		"parry_posture_mult": 1.0,
		"dodge_stamina_mult": 1.0,
		"stamina_regen_mult": 1.0,
		"guard_damage_reduction_bonus": 0.0,
		"guard_stamina_mult": 1.0,
		"bleed_buildup_per_hit": 0.0,
		"exp_bonus_mult": 1.0,
		"luck_bonus": 0,
		"lifesteal_on_parry_riposte": 0,
	}
	for tid: StringName in equipped_talismans:
		if not _talismans.has(tid):
			continue
		var t: TalismanData = _talismans[tid]
		b["parry_window_bonus"] = float(b["parry_window_bonus"]) + t.parry_window_bonus
		b["parry_posture_mult"] = float(b["parry_posture_mult"]) * t.parry_posture_mult
		b["dodge_stamina_mult"] = float(b["dodge_stamina_mult"]) * t.dodge_stamina_mult
		b["stamina_regen_mult"] = float(b["stamina_regen_mult"]) * t.stamina_regen_mult
		b["guard_damage_reduction_bonus"] = float(b["guard_damage_reduction_bonus"]) + t.guard_damage_reduction_bonus
		b["guard_stamina_mult"] = float(b["guard_stamina_mult"]) * t.guard_stamina_mult
		b["bleed_buildup_per_hit"] = float(b["bleed_buildup_per_hit"]) + t.bleed_buildup_per_hit
		b["exp_bonus_mult"] = float(b["exp_bonus_mult"]) * t.exp_bonus_mult
		b["luck_bonus"] = int(b["luck_bonus"]) + t.luck_bonus
		b["lifesteal_on_parry_riposte"] = int(b["lifesteal_on_parry_riposte"]) + t.lifesteal_on_parry_riposte
	return b


func unlock_talisman(talisman_id: StringName) -> bool:
	if not _talismans.has(talisman_id) or unlocked_talismans.has(talisman_id):
		return false
	var t: TalismanData = _talismans[talisman_id]
	if not gm_mode:
		if upgrade_shards < t.unlock_shards:
			return false
		upgrade_shards -= t.unlock_shards
	unlocked_talismans.append(talisman_id)
	save_game()
	state_changed.emit()
	return true


func toggle_equip_talisman(talisman_id: StringName) -> bool:
	if not unlocked_talismans.has(talisman_id):
		return false
	if equipped_talismans.has(talisman_id):
		equipped_talismans.erase(talisman_id)
	else:
		if equipped_talismans.size() >= MAX_EQUIPPED_TALISMANS:
			equipped_talismans.pop_front()
		equipped_talismans.append(talisman_id)
	save_game()
	state_changed.emit()
	return true


func start_single_boss(boss_id: StringName) -> void:
	training_mode = false
	gauntlet_active = false
	gauntlet_index = 0
	gauntlet_elapsed_sec = 0.0
	selected_boss_id = boss_id


func start_training() -> void:
	training_mode = true
	gauntlet_active = false
	gauntlet_index = 0
	gauntlet_elapsed_sec = 0.0
	selected_boss_id = &"iron_warden"


func start_gauntlet() -> void:
	training_mode = false
	gauntlet_active = true
	gauntlet_index = 0
	gauntlet_elapsed_sec = 0.0
	selected_boss_id = _boss_order[0]


func has_next_gauntlet_boss() -> bool:
	return gauntlet_active and (gauntlet_index + 1) < _boss_order.size()


func advance_gauntlet() -> bool:
	if not has_next_gauntlet_boss():
		return false
	gauntlet_index += 1
	selected_boss_id = _boss_order[gauntlet_index]
	return true


func upgrade_stat(stat_key: StringName, amount: int = 1) -> bool:
	if not stats.has(stat_key):
		return false
	var step: int = maxi(amount, 1)
	if gm_mode:
		level += step
		stats[stat_key] = int(stats[stat_key]) + step
		save_game()
		state_changed.emit()
		return true
	var cost: int = get_next_level_cost()
	if exp_points < cost:
		return false
	exp_points -= cost
	level += 1
	stats[stat_key] = int(stats[stat_key]) + 1
	save_game()
	state_changed.emit()
	return true


func respec_stats() -> int:
	if level <= 1:
		return 0
	var refunded: int = 0 if gm_mode else CombatMath.calc_total_spent_level_exp(level)
	exp_points += refunded
	level = 1
	for k: StringName in stats.keys():
		stats[k] = 1
	save_game()
	state_changed.emit()
	return refunded


func upgrade_weapon(weapon_id: StringName, amount: int = 1) -> bool:
	if not owned_weapons.has(weapon_id):
		return false
	var cur_lv: int = get_weapon_upgrade_level(weapon_id)
	if gm_mode:
		weapon_upgrades[weapon_id] = cur_lv + maxi(amount, 1)
		if int(weapon_upgrades[weapon_id]) >= 10:
			unlock_achievement(&"blacksmith_10")
		save_game()
		state_changed.emit()
		return true
	if cur_lv >= CombatMath.MAX_WEAPON_UPGRADE:
		return false
	var shard_cost: int = CombatMath.calc_weapon_upgrade_shard_cost(cur_lv)
	var exp_cost: int = CombatMath.calc_weapon_upgrade_exp_cost(cur_lv)
	if upgrade_shards < shard_cost or exp_points < exp_cost:
		return false
	upgrade_shards -= shard_cost
	exp_points -= exp_cost
	weapon_upgrades[weapon_id] = cur_lv + 1
	if int(weapon_upgrades[weapon_id]) >= 10:
		unlock_achievement(&"blacksmith_10")
	save_game()
	state_changed.emit()
	return true


func equip_weapon(weapon_id: StringName) -> bool:
	if not owned_weapons.has(weapon_id):
		return false
	if secondary_weapon_id == weapon_id:
		secondary_weapon_id = equipped_weapon_id
	equipped_weapon_id = weapon_id
	save_game()
	state_changed.emit()
	return true


func equip_secondary_weapon(weapon_id: StringName) -> bool:
	if not owned_weapons.has(weapon_id) or weapon_id == equipped_weapon_id:
		return false
	secondary_weapon_id = weapon_id
	save_game()
	state_changed.emit()
	return true


func swap_equipped_weapons() -> bool:
	if secondary_weapon_id == &"" or not owned_weapons.has(secondary_weapon_id):
		return false
	var old_primary: StringName = equipped_weapon_id
	equipped_weapon_id = secondary_weapon_id
	secondary_weapon_id = old_primary
	state_changed.emit()
	return true


func cycle_ng_plus() -> void:
	if max_unlocked_ng_plus <= 0:
		ng_plus_level = 0
		return
	ng_plus_level = (ng_plus_level + 1) % (max_unlocked_ng_plus + 1)
	state_changed.emit()


func equip_title(title_text: String) -> void:
	equipped_title = title_text
	save_game()
	state_changed.emit()


func unlock_achievement(ach_id: StringName) -> bool:
	if unlocked_achievements.has(ach_id):
		return false
	for a: Dictionary in _achievements:
		if a["id"] == ach_id:
			unlocked_achievements.append(ach_id)
			var reward: int = int(a.get("shards", 2))
			upgrade_shards += reward
			save_game()
			achievement_unlocked.emit(str(a["name"]), reward)
			state_changed.emit()
			return true
	return false


func check_hardcore_condition(boss: BossData, telemetry: Dictionary) -> bool:
	match boss.hardcore_condition_id:
		&"parry_2":
			return int(telemetry.get("parries", 0)) >= 2
		&"no_flask":
			return int(telemetry.get("flasks_used", 0)) == 0
		&"perfect_dodge_2":
			return int(telemetry.get("perfect_dodges", 0)) >= 2
		&"riposte_2":
			return int(telemetry.get("ripostes", 0)) >= 2 or bool(telemetry.get("no_hit", false))
	return false


func record_boss_attempt(boss: BossData) -> void:
	if training_mode:
		return
	boss_attempts[boss.id] = int(boss_attempts.get(boss.id, 0)) + 1


func record_boss_victory(
	boss: BossData,
	no_hit_clear: bool,
	battle_time_sec: float = 0.0,
	telemetry: Dictionary = {}
) -> Dictionary:
	if training_mode:
		last_battle_summary = {
			"victory": true,
			"training": true,
			"boss_name": boss.display_name,
			"gained_exp": 0,
			"gained_shards": 0,
			"no_hit": no_hit_clear,
			"dropped_weapon_id": &"",
		}
		state_changed.emit()
		return last_battle_summary

	var prev_clears: int = int(defeated_bosses.get(boss.id, 0))
	var is_first_clear: bool = prev_clears == 0
	defeated_bosses[boss.id] = prev_clears + 1

	var prev_best: float = float(boss_best_times.get(boss.id, 0.0))
	if battle_time_sec > 0.0 and (prev_best <= 0.0 or battle_time_sec < prev_best):
		boss_best_times[boss.id] = battle_time_sec

	if no_hit_clear:
		boss_no_hit_clears[boss.id] = int(boss_no_hit_clears.get(boss.id, 0)) + 1
		unlock_achievement(&"untouchable")

	var gained_tear: bool = false
	if is_first_clear:
		ashen_tears += 1
		gained_tear = true

	var hardcore_met: bool = check_hardcore_condition(boss, telemetry)
	var awakened_now: bool = false
	if hardcore_met:
		boss_hardcore_clears[boss.id] = int(boss_hardcore_clears.get(boss.id, 0)) + 1
		unlock_achievement(&"hardcore_hunter")

	var bonuses: Dictionary = get_talisman_bonuses()
	var gained_exp: int = CombatMath.calc_boss_exp_reward(
		boss,
		no_hit_clear,
		heroic_mode,
		float(bonuses["exp_bonus_mult"]) * (1.25 if hardcore_met else 1.0),
		ng_plus_level
	)
	var effective_lck: int = int(stats[&"lck"]) + int(bonuses["luck_bonus"]) + (5 if heroic_mode else 0) + ng_plus_level
	var dropped_id: StringName = CombatMath.roll_boss_loot(
		boss,
		effective_lck,
		is_first_clear,
		_rng
	)
	var is_new_weapon: bool = false
	var is_duplicate_drop: bool = false
	if dropped_id != &"" and _weapons.has(dropped_id):
		if not owned_weapons.has(dropped_id):
			owned_weapons.append(dropped_id)
			weapon_upgrades[dropped_id] = 0
			is_new_weapon = true
			if secondary_weapon_id == &"":
				secondary_weapon_id = dropped_id
		else:
			is_duplicate_drop = true

	if hardcore_met and boss.guaranteed_first_weapon != &"":
		var sig_w: StringName = boss.guaranteed_first_weapon
		if not owned_weapons.has(sig_w):
			owned_weapons.append(sig_w)
			weapon_upgrades[sig_w] = 0
		if not is_weapon_awakened(sig_w):
			awakened_weapons[sig_w] = true
			awakened_now = true

	var gained_shards: int = CombatMath.calc_boss_shards(boss, heroic_mode, is_duplicate_drop, ng_plus_level) + (3 if hardcore_met else 0)
	var gauntlet_completed: bool = false
	var gauntlet_bonus_exp: int = 0
	var unlocked_new_ng: bool = false

	# Achievements
	unlock_achievement(&"first_blood")
	if boss.id == &"ashen_dragon":
		unlock_achievement(&"dragon_slayer")
	elif boss.id == &"crimson_seraph":
		unlock_achievement(&"bloodmoon_conqueror")
		if ng_plus_level == max_unlocked_ng_plus and max_unlocked_ng_plus < CombatMath.MAX_NG_PLUS:
			max_unlocked_ng_plus += 1
			unlocked_new_ng = true

	if gauntlet_active:
		gauntlet_elapsed_sec += battle_time_sec
		if not has_next_gauntlet_boss():
			gauntlet_completed = true
			gauntlet_clears += 1
			gauntlet_bonus_exp = CombatMath.calc_gauntlet_bonus_exp(heroic_mode, ng_plus_level)
			gained_exp += gauntlet_bonus_exp
			gained_shards += 10 if heroic_mode else 5
			if gauntlet_best_time_sec <= 0.0 or gauntlet_elapsed_sec < gauntlet_best_time_sec:
				gauntlet_best_time_sec = gauntlet_elapsed_sec
			unlock_achievement(&"gauntlet_champion")
			if ng_plus_level == max_unlocked_ng_plus and max_unlocked_ng_plus < CombatMath.MAX_NG_PLUS:
				max_unlocked_ng_plus += 1
				unlocked_new_ng = true
			gauntlet_active = false

	exp_points += gained_exp
	upgrade_shards += gained_shards

	last_battle_summary = {
		"victory": true,
		"boss_name": boss.display_name,
		"heroic": heroic_mode,
		"ng_plus": ng_plus_level,
		"unlocked_new_ng": unlocked_new_ng,
		"max_unlocked_ng_plus": max_unlocked_ng_plus,
		"gained_exp": gained_exp,
		"gained_shards": gained_shards,
		"gained_tear": gained_tear,
		"hardcore_met": hardcore_met,
		"awakened_now": awakened_now,
		"awakened_weapon_id": boss.guaranteed_first_weapon,
		"no_hit": no_hit_clear,
		"dropped_weapon_id": dropped_id,
		"is_new_weapon": is_new_weapon,
		"is_duplicate_drop": is_duplicate_drop,
		"gauntlet_completed": gauntlet_completed,
		"gauntlet_bonus_exp": gauntlet_bonus_exp,
		"gauntlet_time": gauntlet_elapsed_sec,
	}
	save_game()
	state_changed.emit()
	return last_battle_summary


func record_boss_defeat(boss: BossData, hp_damage_ratio: float) -> Dictionary:
	var pity_exp: int = CombatMath.calc_pity_exp(boss, hp_damage_ratio, heroic_mode, ng_plus_level)
	exp_points += pity_exp
	gauntlet_active = false
	last_battle_summary = {
		"victory": false,
		"boss_name": boss.display_name,
		"heroic": heroic_mode,
		"ng_plus": ng_plus_level,
		"gained_exp": pity_exp,
		"gained_shards": 0,
		"no_hit": false,
		"dropped_weapon_id": &"",
		"is_new_weapon": false,
		"is_duplicate_drop": false,
		"gauntlet_completed": false,
	}
	save_game()
	state_changed.emit()
	return last_battle_summary


func reset_save_data() -> void:
	level = 1
	exp_points = 0
	upgrade_shards = 0
	ashen_tears = 0
	flask_level = 0
	selected_physick = &"iron_bubble"
	resin_count = 2
	knife_count = 5
	stats = {&"vit": 1, &"end": 1, &"str": 1, &"dex": 1, &"lck": 1}
	owned_weapons = [&"rusty_shortsword"]
	weapon_upgrades = {&"rusty_shortsword": 0}
	awakened_weapons.clear()
	equipped_weapon_id = &"rusty_shortsword"
	secondary_weapon_id = &""
	unlocked_talismans = [&"parry_crest", &"wind_charm", &"titan_shield"]
	equipped_talismans = [&"parry_crest"]
	defeated_bosses.clear()
	boss_best_times.clear()
	boss_no_hit_clears.clear()
	boss_hardcore_clears.clear()
	boss_attempts.clear()
	unlocked_achievements.clear()
	equipped_title = "นักล่าไร้นาม"
	selected_boss_id = &"iron_warden"
	heroic_mode = false
	training_mode = false
	gm_mode = false
	gm_god_mode = false
	ng_plus_level = 0
	max_unlocked_ng_plus = 0
	gauntlet_active = false
	gauntlet_index = 0
	gauntlet_elapsed_sec = 0.0
	gauntlet_best_time_sec = 0.0
	gauntlet_clears = 0
	last_battle_summary.clear()
	save_game()
	state_changed.emit()


func save_game() -> void:
	var payload: Dictionary = {
		"level": level,
		"exp_points": exp_points,
		"upgrade_shards": upgrade_shards,
		"ashen_tears": ashen_tears,
		"flask_level": flask_level,
		"selected_physick": String(selected_physick),
		"resin_count": resin_count,
		"knife_count": knife_count,
		"stats": {
			"vit": stats[&"vit"],
			"end": stats[&"end"],
			"str": stats[&"str"],
			"dex": stats[&"dex"],
			"lck": stats[&"lck"],
		},
		"owned_weapons": owned_weapons.map(func(w: StringName) -> String: return String(w)),
		"weapon_upgrades": {},
		"awakened_weapons": {},
		"equipped_weapon_id": String(equipped_weapon_id),
		"secondary_weapon_id": String(secondary_weapon_id),
		"unlocked_talismans": unlocked_talismans.map(func(t: StringName) -> String: return String(t)),
		"equipped_talismans": equipped_talismans.map(func(t: StringName) -> String: return String(t)),
		"defeated_bosses": {},
		"boss_best_times": {},
		"boss_no_hit_clears": {},
		"boss_hardcore_clears": {},
		"boss_attempts": {},
		"unlocked_achievements": unlocked_achievements.map(func(a: StringName) -> String: return String(a)),
		"equipped_title": equipped_title,
		"gauntlet_clears": gauntlet_clears,
		"gauntlet_best_time_sec": gauntlet_best_time_sec,
		"ng_plus_level": ng_plus_level,
		"max_unlocked_ng_plus": max_unlocked_ng_plus,
		"gm_mode": gm_mode,
		"gm_god_mode": gm_god_mode,
	}
	for wk: StringName in weapon_upgrades.keys():
		payload["weapon_upgrades"][String(wk)] = weapon_upgrades[wk]
	for ak: StringName in awakened_weapons.keys():
		payload["awakened_weapons"][String(ak)] = awakened_weapons[ak]
	for k: StringName in defeated_bosses.keys():
		payload["defeated_bosses"][String(k)] = defeated_bosses[k]
	for tk: StringName in boss_best_times.keys():
		payload["boss_best_times"][String(tk)] = boss_best_times[tk]
	for nk: StringName in boss_no_hit_clears.keys():
		payload["boss_no_hit_clears"][String(nk)] = boss_no_hit_clears[nk]
	for hk: StringName in boss_hardcore_clears.keys():
		payload["boss_hardcore_clears"][String(hk)] = boss_hardcore_clears[hk]
	for bk: StringName in boss_attempts.keys():
		payload["boss_attempts"][String(bk)] = boss_attempts[bk]

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload, "\t"))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed
	level = maxi(int(data.get("level", 1)), 1)
	exp_points = maxi(int(data.get("exp_points", 0)), 0)
	upgrade_shards = maxi(int(data.get("upgrade_shards", 0)), 0)
	ashen_tears = maxi(int(data.get("ashen_tears", 0)), 0)
	flask_level = clampi(int(data.get("flask_level", 0)), 0, CombatMath.MAX_FLASK_LEVEL)
	var ph := StringName(str(data.get("selected_physick", "iron_bubble")))
	selected_physick = ph if PHYSICK_ORDER.has(ph) else &"iron_bubble"
	resin_count = maxi(int(data.get("resin_count", 2)), 0)
	knife_count = maxi(int(data.get("knife_count", 5)), 0)
	gauntlet_clears = maxi(int(data.get("gauntlet_clears", 0)), 0)
	gauntlet_best_time_sec = maxf(float(data.get("gauntlet_best_time_sec", 0.0)), 0.0)
	max_unlocked_ng_plus = clampi(int(data.get("max_unlocked_ng_plus", 0)), 0, CombatMath.MAX_NG_PLUS)
	ng_plus_level = clampi(int(data.get("ng_plus_level", 0)), 0, max_unlocked_ng_plus)
	gm_mode = bool(data.get("gm_mode", false))
	gm_god_mode = bool(data.get("gm_god_mode", false))
	equipped_title = str(data.get("equipped_title", "นักล่าไร้นาม"))

	var saved_stats: Dictionary = data.get("stats", {})
	for key: StringName in stats.keys():
		stats[key] = maxi(int(saved_stats.get(String(key), 1)), 1)

	var saved_weapons: Array = data.get("owned_weapons", ["rusty_shortsword"])
	owned_weapons.clear()
	for w: Variant in saved_weapons:
		var wid := StringName(str(w))
		if _weapons.has(wid) and not owned_weapons.has(wid):
			owned_weapons.append(wid)
	if owned_weapons.is_empty():
		owned_weapons.append(&"rusty_shortsword")

	weapon_upgrades.clear()
	var saved_upgrades: Dictionary = data.get("weapon_upgrades", {})
	for wid: StringName in owned_weapons:
		var raw_up: int = int(saved_upgrades.get(String(wid), 0))
		weapon_upgrades[wid] = maxi(raw_up, 0) if gm_mode else clampi(raw_up, 0, CombatMath.MAX_WEAPON_UPGRADE)

	awakened_weapons.clear()
	var saved_aw: Dictionary = data.get("awakened_weapons", {})
	for ak: Variant in saved_aw.keys():
		awakened_weapons[StringName(str(ak))] = bool(saved_aw[ak])

	var eq := StringName(str(data.get("equipped_weapon_id", "rusty_shortsword")))
	equipped_weapon_id = eq if owned_weapons.has(eq) else owned_weapons[0]
	var sec := StringName(str(data.get("secondary_weapon_id", "")))
	secondary_weapon_id = sec if (sec != equipped_weapon_id and owned_weapons.has(sec)) else &""

	var saved_t_unlocks: Array = data.get("unlocked_talismans", ["parry_crest", "wind_charm", "titan_shield"])
	unlocked_talismans.clear()
	for tv: Variant in saved_t_unlocks:
		var tid := StringName(str(tv))
		if _talismans.has(tid) and not unlocked_talismans.has(tid):
			unlocked_talismans.append(tid)
	for base_t: StringName in [&"parry_crest", &"wind_charm", &"titan_shield"]:
		if not unlocked_talismans.has(base_t):
			unlocked_talismans.append(base_t)

	var saved_t_eq: Array = data.get("equipped_talismans", ["parry_crest"])
	equipped_talismans.clear()
	for tv2: Variant in saved_t_eq:
		var tid2 := StringName(str(tv2))
		if unlocked_talismans.has(tid2) and not equipped_talismans.has(tid2) and equipped_talismans.size() < MAX_EQUIPPED_TALISMANS:
			equipped_talismans.append(tid2)

	defeated_bosses.clear()
	for bk: Variant in (data.get("defeated_bosses", {}) as Dictionary).keys():
		defeated_bosses[StringName(str(bk))] = int(data["defeated_bosses"][bk])

	boss_best_times.clear()
	for tk: Variant in (data.get("boss_best_times", {}) as Dictionary).keys():
		boss_best_times[StringName(str(tk))] = float(data["boss_best_times"][tk])

	boss_no_hit_clears.clear()
	for nk: Variant in (data.get("boss_no_hit_clears", {}) as Dictionary).keys():
		boss_no_hit_clears[StringName(str(nk))] = int(data["boss_no_hit_clears"][nk])

	boss_hardcore_clears.clear()
	for hk: Variant in (data.get("boss_hardcore_clears", {}) as Dictionary).keys():
		boss_hardcore_clears[StringName(str(hk))] = int(data["boss_hardcore_clears"][hk])

	boss_attempts.clear()
	for ak2: Variant in (data.get("boss_attempts", {}) as Dictionary).keys():
		boss_attempts[StringName(str(ak2))] = int(data["boss_attempts"][ak2])

	unlocked_achievements.clear()
	for av: Variant in (data.get("unlocked_achievements", []) as Array):
		var aid := StringName(str(av))
		if not unlocked_achievements.has(aid):
			unlocked_achievements.append(aid)


func _build_catalogs() -> void:
	_register_weapon(&"rusty_shortsword", "Rusty Shortsword", WeaponData.Rarity.COMMON, 20, 1.65, 16.0, 13.0, 0.9, 0.9, 32.0, 0.22, Color(0.86, 0.90, 0.96, 0.9), "Guard Break", 0.0)
	_register_weapon(&"wardens_halberd", "Warden's Halberd", WeaponData.Rarity.UNCOMMON, 32, 1.85, 26.0, 18.0, 1.4, 0.5, 44.0, 0.28, Color(0.55, 0.92, 0.68, 0.9), "Whirlwind Sweep", 0.0)
	_register_weapon(&"moonlit_katana", "Moonlit Katana", WeaponData.Rarity.RARE, 44, 1.75, 22.0, 12.0, 0.6, 1.7, 38.0, 0.19, Color(0.48, 0.78, 1.0, 0.95), "Moonlit Dash", 22.0)
	_register_weapon(&"ashen_greataxe", "Ashen Dragon Greataxe", WeaponData.Rarity.EPIC, 58, 1.95, 34.0, 20.0, 1.8, 0.7, 48.0, 0.29, Color(0.82, 0.48, 1.0, 0.95), "Dragon Slam", 0.0)
	_register_weapon(&"bloodmoon_greatsword", "Bloodmoon Greatsword", WeaponData.Rarity.LEGENDARY, 72, 2.05, 42.0, 22.0, 2.0, 1.1, 52.0, 0.30, Color(1.0, 0.32, 0.38, 0.95), "Bloodmoon Cleave", 28.0)

	_register_talisman(&"parry_crest", "ตราเหล็กแพร์รี่", "แพร์รี่กว้างขึ้น +0.04s & ทำลาย Posture +25%", 0, 0.04, 1.25, 1.0, 1.0, 0.0, 1.0, 0.0, 1.0, 0, 0)
	_register_talisman(&"wind_charm", "เครื่องรางสายลม", "หลบเสีย Stamina -25% & รีเจน Stamina +25%", 0, 0.0, 1.0, 0.75, 1.25, 0.0, 1.0, 0.0, 1.0, 0, 0)
	_register_talisman(&"titan_shield", "ตรามหาโล่", "กันโล่ลดดาเมจเป็น 85% & เสีย Stamina กัน -30%", 0, 0.0, 1.0, 1.0, 1.0, 0.15, 0.70, 0.0, 1.0, 0, 0)
	_register_talisman(&"crimson_fang", "เขี้ยวโลหิต (Bleed)", "ทุกการตีสะสมเลือดออก +20 (ครบ 100 ระเบิด 11% HP บอส!)", 2, 0.0, 1.0, 1.0, 1.0, 0.0, 1.0, 20.0, 1.0, 0, 0)
	_register_talisman(&"greedy_eye", "ดวงตาโลภะ", "EXP บอส +25% & โบนัส LCK +4 สุ่มของแรร์", 3, 0.0, 1.0, 1.0, 1.0, 0.0, 1.0, 0.0, 1.25, 4, 0)
	_register_talisman(&"vampiric_ring", "แหวนดูดวิญญาณ", "ฟื้นเลือด +14 HP ทุกครั้งที่ Perfect Parry หรือ Riposte", 4, 0.0, 1.0, 1.0, 1.0, 0.0, 1.0, 0.0, 1.0, 0, 14)

	_achievements = [
		{"id": &"first_blood", "name": "หยดเลือดแรก", "desc": "ปราบบอสตัวแรกสำเร็จ", "title": "ผู้กล้าแห่งเถ้าถ่าน", "shards": 2},
		{"id": &"parry_master", "name": "ปรมาจารย์ปัดป้อง", "desc": "ทำ Perfect Parry ติดต่อกัน 5 ครั้ง", "title": "คมดาบไร้พ่าย", "shards": 3},
		{"id": &"perfect_shadow", "name": "เงาเฉียดตาย", "desc": "ทำ Perfect Dodge แล้วฟัน Counter Strike สำเร็จ", "title": "ภูตสายลม", "shards": 2},
		{"id": &"hardcore_hunter", "name": "นักล่าสายโหด (V2.0)", "desc": "ทำ Hardcore Kill ปลุกอาวุธ V2.0 สำเร็จ", "title": "นักล่าปลุกศาสตรา", "shards": 4},
		{"id": &"untouchable", "name": "ไร้รอยขีดข่วน", "desc": "ชนะบอสโดยไม่โดนดาเมจเลย (No-Hit)", "title": "เงาไร้สัมผัส", "shards": 5},
		{"id": &"dragon_slayer", "name": "ผู้พิชิตมังกรเถ้า", "desc": "โค่น Ashen Dragon ลงได้", "title": "ผู้สังหารมังกร", "shards": 4},
		{"id": &"bloodmoon_conqueror", "name": "ผู้สยบจันทราเลือด", "desc": "โค่น Crimson Seraph ระดับ Superboss", "title": "ราชันย์จันทราเลือด", "shards": 6},
		{"id": &"gauntlet_champion", "name": "เจ้าแห่ง Boss Rush", "desc": "พิชิต Boss Rush Gauntlet ครบ 4 ตัวรวด", "title": "ตำนานไร้พ่าย", "shards": 8},
		{"id": &"blacksmith_10", "name": "ช่างตีเหล็กในตำนาน", "desc": "ตีบวกอาวุธถึงระดับ +10", "title": "ช่างเหล็กทมิฬ", "shards": 3},
	]

	var warden := BossData.new()
	warden.id = &"iron_warden"
	warden.display_name = "Iron Warden"
	warden.subtitle = "Tier 1 Mini-Boss (64×64 | Double Slash)"
	warden.tier = 1
	warden.sprite_size = 64
	warden.sprite_path = "res://assets/sprites/bosses_64/iron_warden.png"
	warden.max_hp = 260
	warden.max_posture = 90.0
	warden.base_exp = 1000
	warden.attack_damage = 22
	warden.move_speed = 66.0
	warden.attack_range = 46.0
	warden.has_phase_2 = false
	warden.signature_move = &"double_slash"
	warden.arena_tint = Color(0.92, 0.95, 1.05, 1.0)
	warden.phase2_arena_tint = Color(0.92, 0.95, 1.05, 1.0)
	warden.hardcore_condition_id = &"parry_2"
	warden.hardcore_condition_desc = "แพร์รี่สำเร็จอย่างน้อย 2 ครั้ง (ปลุก Warden's Halberd V2.0)"
	warden.weakness_note = "ท่า Double Slash แพร์รี่สวนได้ทั้ง 2 จังหวะ"
	warden.guaranteed_first_weapon = &"wardens_halberd"
	warden.drop_table = [
		{"weapon_id": &"wardens_halberd", "weight": 65.0},
		{"weapon_id": &"moonlit_katana", "weight": 35.0},
	]
	_bosses[warden.id] = warden
	_boss_order.append(warden.id)

	var hound := BossData.new()
	hound.id = &"abyssal_hound"
	hound.display_name = "Abyssal Hound"
	hound.subtitle = "Tier 2 Main Boss (96×96 | Chain Pounce)"
	hound.tier = 2
	hound.sprite_size = 96
	hound.sprite_path = ""
	hound.max_hp = 440
	hound.max_posture = 115.0
	hound.base_exp = 5500
	hound.attack_damage = 30
	hound.move_speed = 82.0
	hound.attack_range = 56.0
	hound.has_phase_2 = false
	hound.signature_move = &"multi_lunge"
	hound.arena_tint = Color(0.76, 0.80, 1.08, 1.0)
	hound.phase2_arena_tint = Color(0.76, 0.80, 1.08, 1.0)
	hound.hardcore_condition_id = &"no_flask"
	hound.hardcore_condition_desc = "ชนะโดยไม่ดื่มขวดยา (ปลุก Moonlit Katana V2.0)"
	hound.weakness_note = "แพ้ Guard Counter หลังกันท่าพุ่ง + แพ้สถานะ Bleed"
	hound.guaranteed_first_weapon = &"moonlit_katana"
	hound.drop_table = [
		{"weapon_id": &"moonlit_katana", "weight": 65.0},
		{"weapon_id": &"ashen_greataxe", "weight": 35.0},
	]
	_bosses[hound.id] = hound
	_boss_order.append(hound.id)

	var dragon := BossData.new()
	dragon.id = &"ashen_dragon"
	dragon.display_name = "Ashen Dragon"
	dragon.subtitle = "Tier 3 Brutal Boss 2 เฟส (128×128 | Fire Zone)"
	dragon.tier = 3
	dragon.sprite_size = 128
	dragon.sprite_path = ""
	dragon.max_hp = 680
	dragon.max_posture = 140.0
	dragon.base_exp = 18000
	dragon.attack_damage = 38
	dragon.move_speed = 76.0
	dragon.attack_range = 70.0
	dragon.has_phase_2 = true
	dragon.signature_move = &"fire_zone"
	dragon.arena_tint = Color(1.06, 0.84, 0.74, 1.0)
	dragon.phase2_arena_tint = Color(1.18, 0.60, 0.50, 1.0)
	dragon.hardcore_condition_id = &"perfect_dodge_2"
	dragon.hardcore_condition_desc = "ติด Perfect Dodge อย่างน้อย 2 ครั้ง (ปลุก Greataxe V2.0)"
	dragon.weakness_note = "ตัวใหญ่ตีโดนง่าย แต่ต้องคอยหลบออกจากบ่อไฟ Phase 2"
	dragon.guaranteed_first_weapon = &"ashen_greataxe"
	dragon.drop_table = [
		{"weapon_id": &"ashen_greataxe", "weight": 70.0},
		{"weapon_id": &"bloodmoon_greatsword", "weight": 30.0},
	]
	_bosses[dragon.id] = dragon
	_boss_order.append(dragon.id)

	var seraph := BossData.new()
	seraph.id = &"crimson_seraph"
	seraph.display_name = "Crimson Seraph"
	seraph.subtitle = "Tier 4 Superboss — ยากวัวตายควายล้ม (128×128 | Blink Cleave)"
	seraph.tier = 4
	seraph.sprite_size = 128
	seraph.sprite_path = "res://assets/sprites/bosses_128/crimson_seraph.png"
	seraph.max_hp = 920
	seraph.max_posture = 160.0
	seraph.base_exp = 45000
	seraph.attack_damage = 46
	seraph.move_speed = 86.0
	seraph.attack_range = 76.0
	seraph.has_phase_2 = true
	seraph.signature_move = &"blink_slash"
	seraph.arena_tint = Color(1.04, 0.76, 0.82, 1.0)
	seraph.phase2_arena_tint = Color(1.16, 0.52, 0.58, 1.0)
	seraph.hardcore_condition_id = &"riposte_2"
	seraph.hardcore_condition_desc = "สวน Riposte 2 ครั้ง หรือ No-Hit (ปลุก Bloodmoon V2.0)"
	seraph.weakness_note = "วาร์ปมาด้านหลังพร้อมแสงวาบ — จับจังหวะแพร์รี่แล้วสวน Riposte!"
	seraph.guaranteed_first_weapon = &"bloodmoon_greatsword"
	seraph.drop_table = [
		{"weapon_id": &"ashen_greataxe", "weight": 45.0},
		{"weapon_id": &"bloodmoon_greatsword", "weight": 55.0},
	]
	_bosses[seraph.id] = seraph
	_boss_order.append(seraph.id)


func _register_weapon(
	id: StringName,
	w_name: String,
	rarity: WeaponData.Rarity,
	base_dmg: int,
	heavy_mult: float,
	posture_dmg: float,
	stamina_cost: float,
	str_scale: float,
	dex_scale: float,
	reach: float,
	swing_dur: float,
	color: Color,
	skill_name: String = "Guard Break",
	bleed: float = 0.0
) -> void:
	var w := WeaponData.new()
	w.id = id
	w.display_name = w_name
	w.rarity = rarity
	w.base_damage = base_dmg
	w.heavy_multiplier = heavy_mult
	w.posture_damage = posture_dmg
	w.stamina_cost = stamina_cost
	w.str_scaling = str_scale
	w.dex_scaling = dex_scale
	w.reach_px = reach
	w.swing_duration = swing_dur
	w.slash_color = color
	w.skill_name = skill_name
	w.bleed_buildup = bleed
	_weapons[id] = w


func _register_talisman(
	id: StringName,
	t_name: String,
	desc: String,
	shards_cost: int,
	parry_win: float,
	parry_posture: float,
	dodge_stam: float,
	stam_regen: float,
	guard_red: float,
	guard_stam: float,
	bleed_hit: float,
	exp_mult: float,
	lck_bonus: int,
	lifesteal: int
) -> void:
	var t := TalismanData.new()
	t.id = id
	t.display_name = t_name
	t.description = desc
	t.unlock_shards = shards_cost
	t.parry_window_bonus = parry_win
	t.parry_posture_mult = parry_posture
	t.dodge_stamina_mult = dodge_stam
	t.stamina_regen_mult = stam_regen
	t.guard_damage_reduction_bonus = guard_red
	t.guard_stamina_mult = guard_stam
	t.bleed_buildup_per_hit = bleed_hit
	t.exp_bonus_mult = exp_mult
	t.luck_bonus = lck_bonus
	t.lifesteal_on_parry_riposte = lifesteal
	_talismans[id] = t
	_talisman_order.append(id)
