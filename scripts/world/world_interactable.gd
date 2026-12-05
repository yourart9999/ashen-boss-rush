class_name WorldInteractable
extends Node2D
## Unified Dark Medieval world interactable: Bonfires, NPCs, Chests, Shortcut Levers, Locked Gates,
## Fog Gates, Zone Portals, Lore Tablets, Bloodstains, Illusory Walls, and the Ending Altar.

signal illusory_broken(shortcut_id: StringName, world_pos: Vector2)

enum Kind {
	BONFIRE,
	NPC,
	CHEST,
	SHORTCUT_LEVER,
	LOCKED_GATE,
	FOG_GATE,
	ZONE_PORTAL,
	LORE_TABLET,
	BLOODSTAIN,
	ILLUSORY_WALL,
	ENDING_ALTAR,
}

var kind: Kind = Kind.BONFIRE
var object_id: StringName = &""
var display_label: String = ""
var interact_radius: float = 44.0
var payload: Dictionary = {}
var is_active: bool = true
var is_highlighted: bool = false

var _pulse: float = 0.0
var _collider_body: StaticBody2D = null
var _box_size: Vector2 = Vector2(32, 32)


func setup(p_kind: Kind, p_id: StringName, p_pos: Vector2, p_label: String, p_payload: Dictionary = {}) -> void:
	kind = p_kind
	object_id = p_id
	global_position = p_pos
	display_label = p_label
	payload = p_payload

	if p_payload.has("size"):
		_box_size = p_payload["size"] as Vector2
	else:
		match kind:
			Kind.NPC:
				_box_size = Vector2(36, 48)
				interact_radius = 48.0
			Kind.FOG_GATE:
				_box_size = Vector2(24, 88)
				interact_radius = 52.0
			Kind.ENDING_ALTAR:
				_box_size = Vector2(56, 56)
				interact_radius = 60.0
			Kind.ZONE_PORTAL:
				_box_size = Vector2(32, 64)
				interact_radius = 46.0
			_:
				_box_size = Vector2(32, 32)

	if kind in [Kind.LOCKED_GATE, Kind.FOG_GATE, Kind.ILLUSORY_WALL]:
		_ensure_solid_collider(_box_size)
	if kind == Kind.ILLUSORY_WALL:
		add_to_group(&"illusory_walls")
		interact_radius = 0.0

	refresh_visual_state()


func _ensure_solid_collider(sz: Vector2) -> void:
	if _collider_body != null:
		return
	_collider_body = StaticBody2D.new()
	_collider_body.collision_layer = 1
	_collider_body.collision_mask = 0
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = sz
	col.shape = rect
	_collider_body.add_child(col)
	add_child(_collider_body)


func set_solid_enabled(enabled: bool) -> void:
	if _collider_body != null:
		_collider_body.collision_layer = 1 if enabled else 0


func reveal_illusory_wall() -> void:
	if kind != Kind.ILLUSORY_WALL or not is_active:
		return
	is_active = false
	set_solid_enabled(false)
	visible = false
	illusory_broken.emit(object_id, global_position)


func refresh_visual_state() -> void:
	match kind:
		Kind.LOCKED_GATE:
			var req_sc: StringName = payload.get("requires_shortcut", &"")
			var req_key: StringName = payload.get("requires_key", &"")
			var unlocked: bool = false
			if req_sc != &"" and GameState.opened_shortcuts.has(req_sc):
				unlocked = true
			if req_key != &"" and (GameState.has_key_item(req_key) or GameState.gm_mode):
				unlocked = true
			is_active = not unlocked
			visible = not unlocked
			set_solid_enabled(not unlocked)
		Kind.ILLUSORY_WALL:
			var broken: bool = GameState.opened_shortcuts.has(object_id)
			is_active = not broken
			visible = not broken
			set_solid_enabled(not broken)
		Kind.FOG_GATE:
			var boss_id: StringName = payload.get("boss_id", &"")
			var boss_dead: bool = int(GameState.defeated_bosses.get(boss_id, 0)) > 0
			is_active = not boss_dead
			visible = not boss_dead
			set_solid_enabled(not boss_dead)
	queue_redraw()


func get_prompt_text() -> String:
	if not is_active or interact_radius <= 0.0:
		return ""
	match kind:
		Kind.BONFIRE:
			if GameState.lit_bonfires.has(object_id):
				return "นั่งพักที่ %s" % display_label
			return "จุดกองไฟ: %s" % display_label
		Kind.NPC:
			return "สนทนากับ %s" % display_label
		Kind.CHEST:
			if GameState.opened_chests.has(object_id):
				return ""
			return "เปิด %s" % display_label
		Kind.SHORTCUT_LEVER:
			if GameState.opened_shortcuts.has(object_id):
				return ""
			return "สับ%s" % display_label
		Kind.LOCKED_GATE:
			return "ตรวจสอบประตูเหล็ก"
		Kind.FOG_GATE:
			return "ก้าวผ่านม่านหมอก (%s)" % display_label
		Kind.ZONE_PORTAL:
			return display_label
		Kind.LORE_TABLET:
			return "อ่านจารึกศิลา"
		Kind.BLOODSTAIN:
			return "เก็บวิญญาณคืน (+%d EXP)" % GameState.bloodstain_exp
		Kind.ENDING_ALTAR:
			return "สัมผัสแท่นบูชามงกุฎเถ้าถ่าน (%d/4 ชิ้น)" % GameState.crown_shards.size()
	return display_label


func _process(delta: float) -> void:
	if not visible:
		return
	_pulse += delta * 3.2
	if kind in [Kind.BONFIRE, Kind.FOG_GATE, Kind.BLOODSTAIN, Kind.ZONE_PORTAL, Kind.ENDING_ALTAR] or is_highlighted:
		queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var font: Font = ThemeDB.fallback_font
	var p: float = 0.5 + 0.5 * sin(_pulse)
	var half: Vector2 = _box_size * 0.5

	match kind:
		Kind.BONFIRE:
			var lit: bool = GameState.lit_bonfires.has(object_id)
			draw_circle(Vector2.ZERO, 15.0, Color(0.14, 0.13, 0.15, 0.92))
			draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 18, Color(0.42, 0.44, 0.52, 0.85), 1.5)
			# Coiled sword silhouette
			draw_line(Vector2(0, 8), Vector2(0, -14), Color(0.82, 0.80, 0.76), 2.5)
			draw_line(Vector2(-6, -4), Vector2(6, -4), Color(0.82, 0.80, 0.76), 2.0)
			if lit:
				draw_circle(Vector2(0, -4), 10.0 + p * 4.0, Color(0.86, 0.28, 0.22, 0.30 + p * 0.18))
				draw_circle(Vector2(0, -5), 5.0 + p * 2.0, Color(0.98, 0.76, 0.36, 0.85))
			if GameState.is_placeholder_labels_enabled():
				var st: String = "BONFIRE (LIT)" if lit else "BONFIRE (UNLIT)"
				draw_string(font, Vector2(-34, -20), "[%s]" % st, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.95, 0.82, 0.58))
		Kind.NPC:
			draw_rect(Rect2(-14, -22, 28, 44), Color(0.16, 0.22, 0.34, 0.94), true)
			draw_rect(Rect2(-14, -22, 28, 44), Color(0.89, 0.87, 0.83, 0.92), false, 1.5)
			draw_circle(Vector2(0, -12), 6.0, Color(0.84, 0.80, 0.74, 0.95))
			draw_string(font, Vector2(-36, -28), display_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.72, 0.84, 0.98))
		Kind.CHEST:
			var opened: bool = GameState.opened_chests.has(object_id)
			var col: Color = Color(0.20, 0.18, 0.20, 0.7) if opened else Color(0.48, 0.28, 0.18, 0.95)
			draw_rect(Rect2(-13, -10, 26, 20), col, true)
			draw_rect(Rect2(-13, -10, 26, 20), Color(0.89, 0.80, 0.56, 0.95) if not opened else Color(0.45, 0.45, 0.48), false, 1.5)
			if not opened:
				draw_line(Vector2(-13, -2), Vector2(13, -2), Color(0.92, 0.82, 0.52), 2.0)
			if GameState.is_placeholder_labels_enabled():
				draw_string(font, Vector2(-24, -14), "[CHEST %s]" % ("OPEN" if opened else "32x32"), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.92, 0.86, 0.65))
		Kind.SHORTCUT_LEVER:
			var pulled: bool = GameState.opened_shortcuts.has(object_id)
			draw_rect(Rect2(-10, -8, 20, 16), Color(0.24, 0.26, 0.30), true)
			var tip: Vector2 = Vector2(10, -14) if pulled else Vector2(-10, -14)
			draw_line(Vector2.ZERO, tip, Color(0.88, 0.84, 0.78), 3.0)
			draw_circle(tip, 3.5, Color(0.55, 0.86, 0.65) if pulled else Color(0.86, 0.24, 0.28))
			if GameState.is_placeholder_labels_enabled():
				draw_string(font, Vector2(-24, -18), "[LEVER]", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.88, 0.86, 0.80))
		Kind.LOCKED_GATE:
			draw_rect(Rect2(-half, _box_size), Color(0.16, 0.17, 0.22, 0.96), true)
			draw_rect(Rect2(-half, _box_size), Color(0.76, 0.24, 0.28, 0.95), false, 2.0)
			draw_string(font, Vector2(-20, 3), "LOCKED", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.92, 0.42, 0.44))
		Kind.FOG_GATE:
			var mist_a: float = 0.52 + p * 0.26
			draw_rect(Rect2(-half, _box_size), Color(0.78, 0.22, 0.28, mist_a * 0.55), true)
			draw_rect(Rect2(-half, _box_size), Color(0.92, 0.88, 0.84, mist_a), false, 2.0)
			draw_string(font, Vector2(-26, -half.y - 6.0), "FOG GATE", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.96, 0.82, 0.84))
		Kind.ZONE_PORTAL:
			var glow: float = 0.45 + p * 0.35
			draw_rect(Rect2(-half, _box_size), Color(0.22, 0.36, 0.58, glow * 0.45), true)
			draw_rect(Rect2(-half, _box_size), Color(0.58, 0.74, 0.96, glow), false, 1.5)
			draw_string(font, Vector2(-38, -half.y - 6.0), display_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.78, 0.88, 1.0))
		Kind.LORE_TABLET:
			var read: bool = GameState.collected_lore.has(object_id)
			draw_rect(Rect2(-10, -14, 20, 28), Color(0.22, 0.24, 0.30), true)
			draw_rect(Rect2(-10, -14, 20, 28), Color(0.62, 0.72, 0.88) if not read else Color(0.45, 0.48, 0.54), false, 1.5)
			draw_line(Vector2(-5, -6), Vector2(5, -6), Color(0.84, 0.86, 0.92), 1.5)
			draw_line(Vector2(-5, 0), Vector2(5, 0), Color(0.84, 0.86, 0.92), 1.5)
			draw_line(Vector2(-5, 6), Vector2(3, 6), Color(0.84, 0.86, 0.92), 1.5)
		Kind.BLOODSTAIN:
			draw_circle(Vector2.ZERO, 12.0 + p * 4.0, Color(0.88, 0.22, 0.26, 0.35 + p * 0.25))
			draw_circle(Vector2.ZERO, 6.0, Color(0.96, 0.82, 0.46, 0.95))
			draw_string(font, Vector2(-32, -16), "SOULS: %d" % GameState.bloodstain_exp, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.98, 0.86, 0.52))
		Kind.ILLUSORY_WALL:
			# Looks nearly identical to stone wall, with subtle hairline crack!
			draw_rect(Rect2(-half, _box_size), Color(0.14, 0.14, 0.18, 0.98), true)
			draw_rect(Rect2(-half, _box_size), Color(0.32, 0.34, 0.42, 0.9), false, 1.5)
			draw_line(Vector2(-8, -6), Vector2(4, 2), Color(0.55, 0.58, 0.72, 0.45), 1.0)
			draw_line(Vector2(4, 2), Vector2(12, -4), Color(0.55, 0.58, 0.72, 0.45), 1.0)
			if GameState.is_placeholder_labels_enabled():
				draw_string(font, Vector2(-34, 3), "[ILLUSORY WALL]", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.68, 0.78, 0.96, 0.75))
		Kind.ENDING_ALTAR:
			draw_circle(Vector2.ZERO, 24.0 + p * 5.0, Color(0.76, 0.16, 0.22, 0.28 + p * 0.20))
			draw_rect(Rect2(-20, -20, 40, 40), Color(0.16, 0.14, 0.18, 0.96), true)
			draw_rect(Rect2(-20, -20, 40, 40), Color(0.94, 0.82, 0.52, 0.95), false, 2.0)
			draw_string(font, Vector2(-36, -26), "ALTAR OF CROWN", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.96, 0.86, 0.62))

	if is_highlighted and interact_radius > 0.0:
		draw_arc(Vector2.ZERO, maxf(_box_size.x, _box_size.y) * 0.55 + 6.0, 0.0, TAU, 24, Color(0.96, 0.92, 0.78, 0.85), 1.5)
