extends Node
## Zero-dependency headless test runner for Ashen Boss Rush.
## Run with: godot --headless --path . res://tests/verify_logic.tscn

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	_test_stat_scaling()
	_test_weapon_damage_and_riposte()
	_test_weapon_reinforcement_and_shards()
	_test_guard_bleed_and_respec()
	_test_new_combat_and_flask_systems()
	_test_boss_exp_and_pity_exp()
	_test_boss_loot_and_first_clear()
	_test_world_and_narrative_catalogs()

	print("Ashen Crown RPG tests: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		push_error("FAIL: " + message)


func _test_stat_scaling() -> void:
	_check(CombatMath.calc_max_hp(1) == 100, "VIT 1 gives 100 HP")
	_check(CombatMath.calc_max_hp(5) > CombatMath.calc_max_hp(1), "Higher VIT increases max HP")
	_check(CombatMath.calc_max_stamina(5) > CombatMath.calc_max_stamina(1), "Higher END increases stamina")
	_check(
		CombatMath.calc_exp_for_next_level(5) > CombatMath.calc_exp_for_next_level(1),
		"EXP cost scales upward with level"
	)


func _test_weapon_damage_and_riposte() -> void:
	var sword := WeaponData.new()
	sword.base_damage = 20
	sword.heavy_multiplier = 1.75
	sword.str_scaling = 1.2
	sword.dex_scaling = 0.8

	var light_dmg: int = CombatMath.calc_weapon_damage(sword, 5, 5, false, false, 1, false, 0)
	var combo3_dmg: int = CombatMath.calc_weapon_damage(sword, 5, 5, false, false, 3, false, 0)
	var heavy_dmg: int = CombatMath.calc_weapon_damage(sword, 5, 5, true, false, 1, false, 0)
	var skill_dmg: int = CombatMath.calc_weapon_damage(sword, 5, 5, false, false, 1, true, 0)
	var riposte_dmg: int = CombatMath.calc_weapon_damage(sword, 5, 5, false, true, 1, false, 0)
	_check(combo3_dmg > light_dmg, "3rd combo hit deals more damage than 1st hit")
	_check(heavy_dmg > light_dmg, "Heavy attack deals more damage than light attack")
	_check(skill_dmg > heavy_dmg, "Weapon skill deals more damage than heavy attack")
	_check(riposte_dmg > heavy_dmg, "Riposte critical deals more damage than normal heavy attack")


func _test_weapon_reinforcement_and_shards() -> void:
	var sword := WeaponData.new()
	sword.base_damage = 30
	var dmg_lv0: int = CombatMath.calc_weapon_damage(sword, 3, 3, false, false, 1, false, 0)
	var dmg_lv5: int = CombatMath.calc_weapon_damage(sword, 3, 3, false, false, 1, false, 5)
	var dmg_lv10: int = CombatMath.calc_weapon_damage(sword, 3, 3, false, false, 1, false, 10)
	var dmg_lv25_gm: int = CombatMath.calc_weapon_damage(sword, 3, 3, false, false, 1, false, 25, true)
	_check(dmg_lv5 > dmg_lv0 and dmg_lv10 > dmg_lv5, "Weapon upgrade +0 -> +5 -> +10 increases damage")
	_check(dmg_lv25_gm > dmg_lv10, "GM uncapped weapon reinforcement (+25) scales above +10")
	_check(
		CombatMath.calc_boss_hurtbox_radius(128) > CombatMath.calc_boss_hurtbox_radius(96)
		and CombatMath.calc_boss_hurtbox_radius(96) > CombatMath.calc_boss_hurtbox_radius(64),
		"Larger bosses have proportionally larger hurtboxes (easier to hit)"
	)
	_check(
		CombatMath.calc_weapon_upgrade_shard_cost(5) > CombatMath.calc_weapon_upgrade_shard_cost(0),
		"Higher upgrade levels cost more shards"
	)

	var t1 := BossData.new()
	t1.tier = 1
	var t4 := BossData.new()
	t4.tier = 4
	_check(
		CombatMath.calc_boss_shards(t4, false, false) > CombatMath.calc_boss_shards(t1, false, false),
		"Tier 4 boss drops more upgrade shards than Tier 1"
	)
	_check(
		CombatMath.calc_boss_shards(t1, false, true) > CombatMath.calc_boss_shards(t1, false, false),
		"Duplicate weapon drop grants bonus shards"
	)
	_check(
		CombatMath.calc_gauntlet_bonus_exp(true) > CombatMath.calc_gauntlet_bonus_exp(false),
		"Heroic Boss Gauntlet awards larger completion bonus EXP"
	)


func _test_guard_bleed_and_respec() -> void:
	var g_normal: Dictionary = CombatMath.calc_guard_result(40, 0.0, 1.0)
	var g_titan: Dictionary = CombatMath.calc_guard_result(40, 0.15, 0.70)
	_check(int(g_normal["hp_damage"]) < 40, "Guard reduces incoming HP damage")
	_check(int(g_titan["hp_damage"]) < int(g_normal["hp_damage"]), "Titan Shield talisman increases guard reduction")
	_check(float(g_titan["stamina_cost"]) < float(g_normal["stamina_cost"]), "Titan Shield reduces guard stamina cost")
	_check(CombatMath.calc_bleed_proc_damage(900) > CombatMath.calc_bleed_proc_damage(260), "Bleed proc scales with boss max HP")
	_check(CombatMath.calc_total_spent_level_exp(1) == 0, "Level 1 spent EXP is 0")
	_check(
		CombatMath.calc_total_spent_level_exp(3) == CombatMath.calc_exp_for_next_level(1) + CombatMath.calc_exp_for_next_level(2),
		"Respec refunds exact sum of prior level-up EXP"
	)


func _test_new_combat_and_flask_systems() -> void:
	_check(CombatMath.calc_max_flasks(0) == 3, "Flask level 0 gives 3 flasks")
	_check(CombatMath.calc_max_flasks(3) == 6, "Flask level 3 gives max 6 flasks")
	_check(CombatMath.calc_max_flasks(99) == 6, "Flask level clamps at MAX_FLASK_LEVEL (6 flasks)")

	var sword := WeaponData.new()
	sword.base_damage = 30
	sword.heavy_multiplier = 1.75
	sword.str_scaling = 1.0
	sword.dex_scaling = 1.0

	var base_dmg: int = CombatMath.calc_weapon_damage(sword, 4, 4, false, false, 1, false, 0, false, false, false, false, 1.0)
	var v2_dmg: int = CombatMath.calc_weapon_damage(sword, 4, 4, false, false, 1, false, 0, false, true, false, false, 1.0)
	var counter_dmg: int = CombatMath.calc_weapon_damage(sword, 4, 4, false, false, 1, false, 0, false, false, true, false, 1.0)
	var guard_counter_dmg: int = CombatMath.calc_weapon_damage(sword, 4, 4, false, false, 1, false, 0, false, false, false, true, 1.0)
	var resin_fury_dmg: int = CombatMath.calc_weapon_damage(sword, 4, 4, false, false, 1, false, 0, false, false, false, false, 1.22 * 1.30)

	_check(v2_dmg > base_dmg, "V2.0 Awakened weapon deals +20% more damage")
	_check(counter_dmg > v2_dmg, "Perfect Dodge Counter Strike (1.6x) exceeds normal V2.0 hit")
	_check(guard_counter_dmg > counter_dmg, "Guard Counter (1.9x) deals higher damage than 1.6x Counter Strike")
	_check(resin_fury_dmg > base_dmg, "Blood Resin + Crimson Fury buff multiplier increases damage")


func _test_boss_exp_and_pity_exp() -> void:
	var mini := BossData.new()
	mini.base_exp = 1000
	mini.max_hp = 260
	var superboss := BossData.new()
	superboss.base_exp = 45000
	superboss.max_hp = 920

	_check(
		CombatMath.calc_boss_exp_reward(superboss, false, false) > CombatMath.calc_boss_exp_reward(mini, false, false),
		"Harder boss awards significantly more EXP"
	)
	_check(
		CombatMath.calc_boss_exp_reward(mini, false, true) == 2000,
		"Heroic mode doubles boss EXP reward"
	)
	_check(
		CombatMath.calc_boss_hp(mini, true) > CombatMath.calc_boss_hp(mini, false),
		"Heroic mode increases boss HP"
	)
	_check(
		CombatMath.calc_boss_exp_reward(mini, true, false) > CombatMath.calc_boss_exp_reward(mini, false, false),
		"No-hit clear grants bonus EXP"
	)
	_check(
		CombatMath.calc_boss_hp(mini, false, 3) > CombatMath.calc_boss_hp(mini, false, 0),
		"NG+3 scales boss HP higher than NG+0"
	)
	_check(
		CombatMath.calc_boss_exp_reward(mini, false, false, 1.0, 2) > CombatMath.calc_boss_exp_reward(mini, false, false, 1.0, 0),
		"NG+2 scales boss EXP reward higher than NG+0"
	)
	_check(
		CombatMath.calc_boss_shards(mini, false, false, 3) > CombatMath.calc_boss_shards(mini, false, false, 0),
		"NG+3 scales boss upgrade shards higher than NG+0"
	)
	_check(CombatMath.calc_pity_exp(superboss, 0.05) == 0, "Less than 10% damage grants 0 pity EXP")
	_check(CombatMath.calc_pity_exp(superboss, 0.50) > 0, "50% damage on defeat grants pity EXP")


func _test_boss_loot_and_first_clear() -> void:
	var boss := BossData.new()
	boss.guaranteed_first_weapon = &"bloodmoon_greatsword"
	boss.drop_table = [
		{"weapon_id": &"moonlit_katana", "weight": 50.0},
		{"weapon_id": &"bloodmoon_greatsword", "weight": 50.0},
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	_check(
		CombatMath.roll_boss_loot(boss, 1, true, rng) == &"bloodmoon_greatsword",
		"First clear guarantees boss signature weapon"
	)
	var repeat_drop: StringName = CombatMath.roll_boss_loot(boss, 10, false, rng)
	_check(
		repeat_drop == &"moonlit_katana" or repeat_drop == &"bloodmoon_greatsword",
		"Repeat clear rolls valid weapon from drop table"
	)


func _test_world_and_narrative_catalogs() -> void:
	_check(WorldCatalog.ZONE_ORDER.size() == 6, "WorldCatalog contains all 6 interconnected zones")
	_check(WorldCatalog.get_all_bonfires().size() >= 10, "WorldCatalog defines bonfires across all 6 zones")
	for zid: StringName in WorldCatalog.ZONE_ORDER:
		var z: Dictionary = WorldCatalog.get_zone(zid)
		_check(z.get("id", &"") == zid, "Zone %s id matches" % String(zid))
		var spawns: Dictionary = z.get("spawns", {})
		_check(spawns.has(&"default"), "Zone %s has default spawn" % String(zid))
		for pt: Dictionary in z.get("portals", []):
			var tz: StringName = pt["target_zone"]
			var ts: StringName = pt["target_spawn"]
			var target_zone: Dictionary = WorldCatalog.get_zone(tz)
			_check((target_zone.get("spawns", {}) as Dictionary).has(ts), "Portal %s -> %s:%s valid" % [String(zid), String(tz), String(ts)])
		for lt: Dictionary in z.get("lore_tablets", []):
			_check(NarrativeData.LORE_TABLETS.has(lt["id"]), "Lore tablet %s exists in NarrativeData" % String(lt["id"]))

	_check(NarrativeData.LORE_TABLETS.size() == 10, "NarrativeData contains all 10 Lore Tablets")
	_check(NarrativeData.KEY_ITEMS.size() == 7, "NarrativeData contains all 7 Key Items")
	_check(NarrativeData.ENDINGS.size() == 3, "NarrativeData contains all 3 Story Endings")
	for npc_id: StringName in [&"npc_seraphina", &"npc_bork", &"npc_kael", &"npc_malakor"]:
		var dlg: Dictionary = NarrativeData.get_npc_dialogue(npc_id)
		_check(not (dlg.get("lines", []) as Array).is_empty(), "NPC %s dialogue has lines" % String(npc_id))

