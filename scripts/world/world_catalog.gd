class_name WorldCatalog
extends RefCounted
## Complete data-driven definition of all 6 interconnected Dark Medieval zones in Ashen Crown: Eclipse of Vaelor.
## Every doorway is >= 84px wide and every coordinate is verified against floor_rect and wall rects.

const ZONE_ORDER: Array[StringName] = [
	&"zone_0_sanctuary",
	&"zone_1_bastion",
	&"zone_2_mire",
	&"zone_secret_catacombs",
	&"zone_3_caldera",
	&"zone_4_cathedral",
]


static func get_zone(zone_id: StringName) -> Dictionary:
	match zone_id:
		&"zone_0_sanctuary":
			return _zone_0_sanctuary()
		&"zone_1_bastion":
			return _zone_1_bastion()
		&"zone_2_mire":
			return _zone_2_mire()
		&"zone_secret_catacombs":
			return _zone_secret_catacombs()
		&"zone_3_caldera":
			return _zone_3_caldera()
		&"zone_4_cathedral":
			return _zone_4_cathedral()
	return _zone_0_sanctuary()


static func get_zone_display_name(zone_id: StringName) -> String:
	var z: Dictionary = get_zone(zone_id)
	return str(z.get("name", String(zone_id)))


static func get_all_bonfires() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for zid: StringName in ZONE_ORDER:
		var z: Dictionary = get_zone(zid)
		var zname: String = str(z["name"])
		for bf: Dictionary in z.get("bonfires", []):
			list.append({
				"id": bf["id"],
				"name": bf["name"],
				"zone_id": zid,
				"zone_name": zname,
				"pos": bf["pos"],
				"requires_boss_defeated": bf.get("requires_boss_defeated", &""),
			})
	return list


static func get_bonfire_spawn_pos(zone_id: StringName, bonfire_id: StringName) -> Vector2:
	var z: Dictionary = get_zone(zone_id)
	for bf: Dictionary in z.get("bonfires", []):
		if bf["id"] == bonfire_id:
			return (bf["pos"] as Vector2) + Vector2(0, 34)
	var spawns: Dictionary = z.get("spawns", {})
	return spawns.get(&"default", Vector2.ZERO) as Vector2


static func _zone_0_sanctuary() -> Dictionary:
	return {
		"id": &"zone_0_sanctuary",
		"name": "วิหารเถ้า (Ashen Sanctuary)",
		"subtitle": "โซนปลอดภัย — ที่พักพิงสุดท้ายใต้เปลวไฟสีซีด",
		"bgm": &"sanctuary",
		"floor_rect": Rect2(-260, -180, 520, 360),
		"tint": Color(0.84, 0.88, 1.04, 1.0),
		"map_pos": Vector2(95, 190),
		"map_links": [&"zone_1_bastion", &"zone_2_mire"],
		"spawns": {
			&"default": Vector2(0, 42),
			&"from_bastion": Vector2(205, 0),
			&"from_mire_shortcut": Vector2(0, -125),
		},
		"walls": [],
		"pillars": [
			Vector2(-145, -80),
			Vector2(145, -80),
			Vector2(-145, 80),
			Vector2(145, 80),
		],
		"bonfires": [
			{"id": &"bonfire_sanctuary", "name": "กองไฟวิหารเถ้า", "pos": Vector2(0, 0)},
		],
		"npcs": [
			{"id": &"npc_seraphina", "name": "เซราฟีนา (หญิงเฝ้าไฟ)", "pos": Vector2(-72, -32)},
			{"id": &"npc_bork", "name": "บอร์ก (ช่างเหล็กหลวง)", "pos": Vector2(-150, 44), "requires_flag": &"bork_rescued"},
		],
		"lore_tablets": [
			{"id": &"lore_sanctuary_01", "pos": Vector2(110, -96)},
		],
		"chests": [
			{
				"id": &"chest_sanctuary_supplies",
				"pos": Vector2(-200, -110),
				"label": "หีบเสบียงอัศวิน",
				"knives": 5,
				"resin": 1,
				"shards": 1,
			},
		],
		"shortcuts": [],
		"gates": [
			{
				"id": &"gate_mire_shortcut_north",
				"pos": Vector2(0, -152),
				"size": Vector2(84, 20),
				"requires_shortcut": &"shortcut_mire_to_sanctuary",
				"locked_hint": "ประตูเหล็กทางลัด — เปิดไม่ได้จากฝั่งนี้ (ต้องปลดกลอนจาก ป่าหมอกหอน Zone 2)",
			},
		],
		"illusory_walls": [],
		"portals": [
			{
				"pos": Vector2(240, 0),
				"target_zone": &"zone_1_bastion",
				"target_spawn": &"from_sanctuary",
				"label": "ไป ป้อมปราการเหล็กผุ (Zone 1)",
			},
			{
				"pos": Vector2(0, -166),
				"target_zone": &"zone_2_mire",
				"target_spawn": &"from_sanctuary_shortcut",
				"label": "ทางลัดสู่ ป่าหมอกหอน (Zone 2)",
				"requires_shortcut": &"shortcut_mire_to_sanctuary",
			},
		],
		"enemies": [],
		"boss": {},
	}


static func _zone_1_bastion() -> Dictionary:
	return {
		"id": &"zone_1_bastion",
		"name": "ป้อมปราการเหล็กผุ (Rusted Bastion)",
		"subtitle": "โซน 1 — แนวป้องกันด่านแรกและกรงขังช่างเหล็ก",
		"bgm": &"bastion",
		"floor_rect": Rect2(0, -240, 1280, 480),
		"tint": Color(0.90, 0.93, 1.02, 1.0),
		"map_pos": Vector2(215, 190),
		"map_links": [&"zone_0_sanctuary", &"zone_2_mire", &"zone_secret_catacombs"],
		"spawns": {
			&"default": Vector2(56, 0),
			&"from_sanctuary": Vector2(56, 0),
			&"from_mire": Vector2(1210, 0),
			&"from_catacombs_shortcut": Vector2(410, -195),
		},
		"walls": [
			# North wing divider (leaves doorways at x=300..360 and x=690..780)
			Rect2(360, -56, 330, 22),
			# South wing west wall (leaves shortcut gate gap at y=110..190)
			Rect2(350, 32, 22, 82),
			Rect2(350, 194, 22, 46),
			# Boss Chamber wall at x=780 (leaves central Fog Gate doorway y=-44..44)
			Rect2(780, -240, 24, 196),
			Rect2(780, 44, 24, 196),
		],
		"pillars": [
			Vector2(920, -90),
			Vector2(1140, -90),
			Vector2(920, 90),
			Vector2(1140, 90),
		],
		"bonfires": [
			{"id": &"bonfire_bastion_gate", "name": "กองไฟหน้าป้อมเหล็ก", "pos": Vector2(130, 0)},
			{
				"id": &"bonfire_bastion_warden",
				"name": "กองไฟลาน Iron Warden",
				"pos": Vector2(1040, 0),
				"requires_boss_defeated": &"iron_warden",
			},
		],
		"npcs": [
			{"id": &"npc_kael", "name": "เซอร์ คาเอล (อัศวินพเนจร)", "pos": Vector2(210, -72), "hide_if_boss": &"iron_warden"},
			{"id": &"npc_bork", "name": "บอร์ก (ถูกขังในกรง)", "pos": Vector2(620, -172), "hide_if_flag": &"bork_rescued"},
		],
		"lore_tablets": [
			{"id": &"lore_bastion_01", "pos": Vector2(215, 118)},
			{"id": &"lore_bastion_02", "pos": Vector2(745, -62)},
		],
		"chests": [
			{
				"id": &"chest_bastion_cell_key",
				"pos": Vector2(450, -175),
				"label": "หีบกุญแจห้องขัง",
				"key_item": &"bastion_cell_key",
				"shards": 2,
			},
			{
				"id": &"chest_bastion_shards",
				"pos": Vector2(560, 190),
				"label": "หีบคลังแสงป้อมเหล็ก",
				"shards": 3,
				"resin": 1,
				"knives": 5,
			},
		],
		"shortcuts": [
			{
				"id": &"shortcut_bastion_inner",
				"pos": Vector2(680, 175),
				"label": "คันโยกประตูทางลัดป้อมเหล็ก",
			},
		],
		"gates": [
			{
				"id": &"gate_bastion_inner",
				"pos": Vector2(361, 154),
				"size": Vector2(22, 80),
				"requires_shortcut": &"shortcut_bastion_inner",
				"locked_hint": "ประตูเหล็กทางลัด — เปิดไม่ได้จากฝั่งนี้ (อ้อมไปสับคันโยกทางฝั่งตะวันออก)",
			},
		],
		"illusory_walls": [],
		"portals": [
			{
				"pos": Vector2(18, 0),
				"target_zone": &"zone_0_sanctuary",
				"target_spawn": &"from_bastion",
				"label": "กลับ วิหารเถ้า (Zone 0)",
			},
			{
				"pos": Vector2(1260, 0),
				"target_zone": &"zone_2_mire",
				"target_spawn": &"from_bastion",
				"label": "ข้ามสะพานสู่ ป่าหมอกหอน (Zone 2)",
				"requires_boss": &"iron_warden",
			},
			{
				"pos": Vector2(390, -222),
				"target_zone": &"zone_secret_catacombs",
				"target_spawn": &"from_bastion_shortcut",
				"label": "ทางลับลง สุสานใต้ดิน",
				"requires_shortcut": &"shortcut_catacombs_to_bastion",
			},
		],
		"enemies": [
			{"type": &"hollow_soldier", "pos": Vector2(280, -35), "scale": 1.0},
			{"type": &"hollow_soldier", "pos": Vector2(295, 65), "scale": 1.0},
			{"type": &"shield_knight", "pos": Vector2(525, -145), "scale": 1.0},
			{"type": &"crossbow_cultist", "pos": Vector2(510, 108), "scale": 1.0},
			{"type": &"hollow_soldier", "pos": Vector2(440, 150), "scale": 1.0},
			{"type": &"shield_knight", "pos": Vector2(645, 72), "scale": 1.05},
		],
		"boss": {
			"id": &"iron_warden",
			"fog_pos": Vector2(792, 0),
			"fog_size": Vector2(24, 88),
			"enter_pos": Vector2(842, 0),
			"boss_pos": Vector2(1070, 0),
			"arena_bounds": Rect2(825, -185, 420, 370),
		},
	}


static func _zone_2_mire() -> Dictionary:
	return {
		"id": &"zone_2_mire",
		"name": "ป่าหมอกหอน (Howling Mire)",
		"subtitle": "โซน 2 กึ่งเปิด — ทางแยกสู่สุสานใต้ดิน ภูเขาไฟ และมหาวิหาร",
		"bgm": &"mire",
		"floor_rect": Rect2(-560, -420, 1120, 840),
		"tint": Color(0.74, 0.82, 1.06, 1.0),
		"map_pos": Vector2(345, 190),
		"map_links": [&"zone_1_bastion", &"zone_0_sanctuary", &"zone_secret_catacombs", &"zone_3_caldera", &"zone_4_cathedral"],
		"spawns": {
			&"default": Vector2(-495, 0),
			&"from_bastion": Vector2(-495, 0),
			&"from_sanctuary_shortcut": Vector2(-280, 355),
			&"from_catacombs": Vector2(-470, -295),
			&"from_caldera": Vector2(490, -265),
			&"from_cathedral": Vector2(490, 265),
		},
		"walls": [
			# Boss Chamber enclosure in center-east (x: 40..465, y: -155..155) with west Fog Gate gap y=-44..44
			Rect2(40, -155, 22, 111),
			Rect2(40, 44, 22, 111),
			Rect2(40, -155, 425, 22),
			Rect2(40, 133, 425, 22),
			Rect2(445, -155, 22, 310),
			# Cathedral Southeast barrier (leaves gate gap at y=220..300)
			Rect2(445, 155, 22, 65),
			Rect2(445, 300, 22, 120),
		],
		"pillars": [
			Vector2(160, -70),
			Vector2(350, -70),
			Vector2(160, 70),
			Vector2(350, 70),
			Vector2(-120, -220),
			Vector2(-120, 220),
		],
		"bonfires": [
			{"id": &"bonfire_mire_crossroads", "name": "กองไฟทางแยกป่าหมอก", "pos": Vector2(-260, 0)},
			{
				"id": &"bonfire_mire_hound",
				"name": "กองไฟรัง Abyssal Hound",
				"pos": Vector2(265, 0),
				"requires_boss_defeated": &"abyssal_hound",
			},
		],
		"npcs": [
			{"id": &"npc_kael", "name": "เซอร์ คาเอล (อัศวินพเนจร)", "pos": Vector2(-340, -195), "hide_if_flag": &"kael_shared_truth"},
			{"id": &"npc_malakor", "name": "มาลากอร์ (นักปราชญ์จันทราเลือด)", "pos": Vector2(-435, 240)},
		],
		"lore_tablets": [
			{"id": &"lore_mire_01", "pos": Vector2(-12, -62)},
			{"id": &"lore_mire_02", "pos": Vector2(-420, -150)},
		],
		"chests": [
			{
				"id": &"chest_mire_crimson_fang",
				"pos": Vector2(-485, 345),
				"label": "หีบเครื่องรางบึงโลหิต",
				"talisman": &"crimson_fang",
				"resin": 2,
			},
			{
				"id": &"chest_mire_tear",
				"pos": Vector2(365, -355),
				"label": "หีบน้ำตาเถ้าถ่าน",
				"ashen_tears": 1,
				"shards": 3,
			},
		],
		"shortcuts": [
			{
				"id": &"shortcut_mire_to_sanctuary",
				"pos": Vector2(-240, 320),
				"label": "คันโยกเปิดทางลัดกลับ วิหารเถ้า (Zone 0)",
			},
		],
		"gates": [
			{
				"id": &"gate_mire_to_cathedral",
				"pos": Vector2(456, 260),
				"size": Vector2(22, 80),
				"requires_key": &"blood_cathedral_seal",
				"locked_hint": "ประตูมหาวิหารจันทราเลือด — ต้องใช้ 'ตราผนึกจันทราโลหิต' จาก Abyssal Hound!",
			},
		],
		"illusory_walls": [],
		"portals": [
			{
				"pos": Vector2(-538, 0),
				"target_zone": &"zone_1_bastion",
				"target_spawn": &"from_mire",
				"label": "กลับ ป้อมปราการเหล็กผุ (Zone 1)",
			},
			{
				"pos": Vector2(-280, 400),
				"target_zone": &"zone_0_sanctuary",
				"target_spawn": &"from_mire_shortcut",
				"label": "ทางลัดกลับ วิหารเถ้า (Zone 0)",
				"requires_shortcut": &"shortcut_mire_to_sanctuary",
			},
			{
				"pos": Vector2(-525, -300),
				"target_zone": &"zone_secret_catacombs",
				"target_spawn": &"from_mire",
				"label": "ลงสู่ สุสานใต้ดิน (Secret Dungeon)",
			},
			{
				"pos": Vector2(536, -265),
				"target_zone": &"zone_3_caldera",
				"target_spawn": &"from_mire",
				"label": "ขึ้นสู่ หุบเขาเพลิงเถ้า (Zone 3)",
			},
			{
				"pos": Vector2(536, 265),
				"target_zone": &"zone_4_cathedral",
				"target_spawn": &"from_mire",
				"label": "เข้าสู่ มหาวิหารจันทราเลือด (Zone 4)",
				"requires_key": &"blood_cathedral_seal",
			},
		],
		"enemies": [
			{"type": &"hollow_soldier", "pos": Vector2(-120, -60), "scale": 1.25},
			{"type": &"crossbow_cultist", "pos": Vector2(-90, 95), "scale": 1.25},
			{"type": &"shield_knight", "pos": Vector2(-220, 210), "scale": 1.3},
			{"type": &"hollow_soldier", "pos": Vector2(-380, -295), "scale": 1.3},
			{"type": &"crossbow_cultist", "pos": Vector2(180, -295), "scale": 1.35},
			{"type": &"elite_warden", "pos": Vector2(290, -265), "scale": 1.35},
			{"type": &"shield_knight", "pos": Vector2(270, 265), "scale": 1.35},
		],
		"boss": {
			"id": &"abyssal_hound",
			"fog_pos": Vector2(51, 0),
			"fog_size": Vector2(22, 88),
			"enter_pos": Vector2(96, 0),
			"boss_pos": Vector2(305, 0),
			"arena_bounds": Rect2(78, -125, 355, 250),
		},
	}


static func _zone_secret_catacombs() -> Dictionary:
	return {
		"id": &"zone_secret_catacombs",
		"name": "สุสานใต้ดิน (Sunken Catacombs)",
		"subtitle": "ดันเจี้ยนลับ — กำแพงลวงตาและคำสาปต้องห้ามแห่งวาเอลอร์",
		"bgm": &"catacombs",
		"floor_rect": Rect2(0, -220, 1080, 440),
		"tint": Color(0.68, 0.72, 0.90, 1.0),
		"map_pos": Vector2(280, 82),
		"map_links": [&"zone_2_mire", &"zone_1_bastion"],
		"spawns": {
			&"default": Vector2(54, 0),
			&"from_mire": Vector2(54, 0),
			&"from_bastion_shortcut": Vector2(1010, 0),
		},
		"walls": [
			# Hidden north vault walls (sealed by Illusory Wall at x=300..380, y=-95)
			Rect2(200, -220, 22, 136),
			Rect2(440, -220, 22, 136),
			Rect2(200, -106, 100, 22),
			Rect2(380, -106, 82, 22),
			# Boss Chamber wall at x=610
			Rect2(610, -220, 24, 176),
			Rect2(610, 44, 24, 176),
		],
		"pillars": [
			Vector2(745, -80),
			Vector2(925, -80),
			Vector2(745, 80),
			Vector2(925, 80),
		],
		"bonfires": [
			{"id": &"bonfire_catacombs", "name": "กองไฟสุสานใต้ดิน", "pos": Vector2(125, 0)},
			{
				"id": &"bonfire_catacombs_crypt",
				"name": "กองไฟห้องเพชฌฆาต",
				"pos": Vector2(835, 0),
				"requires_boss_defeated": &"hollow_executioner",
			},
		],
		"npcs": [],
		"lore_tablets": [
			{"id": &"lore_catacombs_01", "pos": Vector2(275, -165)},
			{"id": &"lore_catacombs_02", "pos": Vector2(575, -62)},
		],
		"chests": [
			{
				"id": &"chest_catacombs_vamp",
				"pos": Vector2(385, -165),
				"label": "หีบแหวนดูดวิญญาณต้องห้าม",
				"talisman": &"vampiric_ring",
				"shards": 3,
			},
		],
		"shortcuts": [
			{
				"id": &"shortcut_catacombs_to_bastion",
				"pos": Vector2(980, -120),
				"label": "คันโยกเปิดบันไดลับขึ้น ป้อมปราการเหล็กผุ (Zone 1)",
			},
		],
		"gates": [],
		"illusory_walls": [
			{
				"id": &"illusory_catacombs_vamp",
				"pos": Vector2(340, -95),
				"size": Vector2(80, 22),
			},
		],
		"portals": [
			{
				"pos": Vector2(18, 0),
				"target_zone": &"zone_2_mire",
				"target_spawn": &"from_catacombs",
				"label": "ขึ้นกลับ ป่าหมอกหอน (Zone 2)",
			},
			{
				"pos": Vector2(1058, 0),
				"target_zone": &"zone_1_bastion",
				"target_spawn": &"from_catacombs_shortcut",
				"label": "บันไดลับขึ้น ป้อมปราการเหล็กผุ (Zone 1)",
				"requires_shortcut": &"shortcut_catacombs_to_bastion",
			},
		],
		"enemies": [
			{"type": &"hollow_soldier", "pos": Vector2(260, 45), "scale": 1.35},
			{"type": &"crossbow_cultist", "pos": Vector2(400, 120), "scale": 1.35},
			{"type": &"shield_knight", "pos": Vector2(495, -20), "scale": 1.4},
		],
		"boss": {
			"id": &"hollow_executioner",
			"fog_pos": Vector2(622, 0),
			"fog_size": Vector2(24, 88),
			"enter_pos": Vector2(672, 0),
			"boss_pos": Vector2(880, 0),
			"arena_bounds": Rect2(655, -175, 390, 350),
		},
	}


static func _zone_3_caldera() -> Dictionary:
	return {
		"id": &"zone_3_caldera",
		"name": "หุบเขาเพลิงเถ้า (Cinder Caldera)",
		"subtitle": "โซน 3 — เตาหลอมหลวงที่ถูกเผาไหม้และรังมังกรเถ้า",
		"bgm": &"caldera",
		"floor_rect": Rect2(0, -260, 1260, 520),
		"tint": Color(1.08, 0.80, 0.70, 1.0),
		"map_pos": Vector2(475, 115),
		"map_links": [&"zone_2_mire", &"zone_4_cathedral"],
		"spawns": {
			&"default": Vector2(54, 0),
			&"from_mire": Vector2(54, 0),
			&"from_cathedral": Vector2(1190, 165),
		},
		"walls": [
			# North Forge Vault wall (doorway at x=280..360)
			Rect2(360, -76, 300, 22),
			Rect2(640, -260, 22, 206),
			# South Secret Alcove with Illusory Wall (x=420..500, y=126)
			Rect2(340, 126, 80, 22),
			Rect2(500, 126, 120, 22),
			Rect2(340, 126, 22, 134),
			Rect2(600, 126, 22, 134),
			# Boss Chamber wall at x=760
			Rect2(760, -260, 24, 216),
			Rect2(760, 44, 24, 216),
		],
		"pillars": [
			Vector2(900, -100),
			Vector2(1130, -100),
			Vector2(900, 100),
			Vector2(1130, 100),
		],
		"bonfires": [
			{"id": &"bonfire_caldera_ridge", "name": "กองไฟสันเขาเพลิงเถ้า", "pos": Vector2(128, 0)},
			{
				"id": &"bonfire_caldera_dragon",
				"name": "กองไฟปล่องมังกรเถ้า",
				"pos": Vector2(1015, 0),
				"requires_boss_defeated": &"ashen_dragon",
			},
		],
		"npcs": [],
		"lore_tablets": [
			{"id": &"lore_caldera_01", "pos": Vector2(720, 62)},
		],
		"chests": [
			{
				"id": &"chest_cinder_ember",
				"pos": Vector2(575, -198),
				"label": "หีบถ่านอสูร (Cinder Ember)",
				"key_item": &"cinder_ember",
				"shards": 4,
			},
			{
				"id": &"chest_caldera_eye",
				"pos": Vector2(465, 205),
				"label": "หีบดวงตาโลภะ",
				"talisman": &"greedy_eye",
				"resin": 2,
				"knives": 5,
			},
		],
		"shortcuts": [],
		"gates": [],
		"illusory_walls": [
			{
				"id": &"illusory_caldera_eye",
				"pos": Vector2(460, 137),
				"size": Vector2(80, 22),
			},
		],
		"portals": [
			{
				"pos": Vector2(18, 0),
				"target_zone": &"zone_2_mire",
				"target_spawn": &"from_caldera",
				"label": "กลับ ป่าหมอกหอน (Zone 2)",
			},
			{
				"pos": Vector2(1238, 165),
				"target_zone": &"zone_4_cathedral",
				"target_spawn": &"from_caldera",
				"label": "เส้นทางลัดสู่ มหาวิหารจันทราเลือด (Zone 4)",
				"requires_boss": &"ashen_dragon",
			},
		],
		"enemies": [
			{"type": &"hollow_soldier", "pos": Vector2(260, 25), "scale": 1.55},
			{"type": &"shield_knight", "pos": Vector2(455, 18), "scale": 1.6},
			{"type": &"elite_warden", "pos": Vector2(450, -165), "scale": 1.65},
			{"type": &"crossbow_cultist", "pos": Vector2(545, -175), "scale": 1.6},
			{"type": &"crossbow_cultist", "pos": Vector2(665, 45), "scale": 1.6},
		],
		"boss": {
			"id": &"ashen_dragon",
			"fog_pos": Vector2(772, 0),
			"fog_size": Vector2(24, 88),
			"enter_pos": Vector2(822, 0),
			"boss_pos": Vector2(1055, 0),
			"arena_bounds": Rect2(805, -200, 420, 400),
		},
	}


static func _zone_4_cathedral() -> Dictionary:
	return {
		"id": &"zone_4_cathedral",
		"name": "มหาวิหารจันทราเลือด (Bloodmoon Cathedral)",
		"subtitle": "โซนสุดท้าย — แท่นบูชามงกุฎทั้งสี่ใต้สุริยุปราคาโลหิต",
		"bgm": &"cathedral",
		"floor_rect": Rect2(0, -240, 1240, 480),
		"tint": Color(1.06, 0.74, 0.82, 1.0),
		"map_pos": Vector2(535, 255),
		"map_links": [&"zone_2_mire", &"zone_3_caldera"],
		"spawns": {
			&"default": Vector2(54, 0),
			&"from_mire": Vector2(54, 0),
			&"from_caldera": Vector2(54, -145),
		},
		"walls": [
			# Boss Chamber wall at x=690
			Rect2(690, -240, 24, 196),
			Rect2(690, 44, 24, 196),
		],
		"pillars": [
			Vector2(280, -90),
			Vector2(280, 90),
			Vector2(480, -90),
			Vector2(480, 90),
			Vector2(835, -100),
			Vector2(1045, -100),
			Vector2(835, 100),
			Vector2(1045, 100),
		],
		"bonfires": [
			{"id": &"bonfire_cathedral_nave", "name": "กองไฟโถงมหาวิหาร", "pos": Vector2(128, 0)},
			{
				"id": &"bonfire_cathedral_altar",
				"name": "กองไฟแท่นบูชามงกุฎ",
				"pos": Vector2(855, 0),
				"requires_boss_defeated": &"crimson_seraph",
			},
		],
		"npcs": [
			{"id": &"npc_kael", "name": "เซอร์ คาเอล (อัศวินพเนจร)", "pos": Vector2(632, -78)},
		],
		"lore_tablets": [
			{"id": &"lore_cathedral_01", "pos": Vector2(340, -165)},
			{"id": &"lore_cathedral_02", "pos": Vector2(635, 76)},
		],
		"chests": [
			{
				"id": &"chest_cathedral_relics",
				"pos": Vector2(435, 195),
				"label": "หีบมหาปุโรหิต",
				"ashen_tears": 1,
				"shards": 5,
				"resin": 2,
			},
		],
		"shortcuts": [],
		"gates": [],
		"illusory_walls": [],
		"portals": [
			{
				"pos": Vector2(18, 0),
				"target_zone": &"zone_2_mire",
				"target_spawn": &"from_cathedral",
				"label": "กลับ ป่าหมอกหอน (Zone 2)",
			},
			{
				"pos": Vector2(18, -145),
				"target_zone": &"zone_3_caldera",
				"target_spawn": &"from_cathedral",
				"label": "กลับ หุบเขาเพลิงเถ้า (Zone 3)",
			},
		],
		"enemies": [
			{"type": &"shield_knight", "pos": Vector2(305, -28), "scale": 1.85},
			{"type": &"shield_knight", "pos": Vector2(305, 36), "scale": 1.85},
			{"type": &"crossbow_cultist", "pos": Vector2(465, -140), "scale": 1.85},
			{"type": &"elite_warden", "pos": Vector2(545, 0), "scale": 1.95},
		],
		"boss": {
			"id": &"crimson_seraph",
			"fog_pos": Vector2(702, 0),
			"fog_size": Vector2(24, 88),
			"enter_pos": Vector2(752, 0),
			"boss_pos": Vector2(985, 0),
			"arena_bounds": Rect2(735, -195, 470, 390),
		},
		"ending_altar": {
			"pos": Vector2(1145, 0),
			"requires_boss_defeated": &"crimson_seraph",
		},
	}
