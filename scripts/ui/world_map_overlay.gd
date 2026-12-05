class_name WorldMapOverlay
extends CanvasLayer
## Interactive Dark Medieval World Map of Vaelor (6 Interconnected Zones + Lit Bonfire Fast Travel + Bloodstain/Crown Markers).

signal fast_travel_requested(zone_id: StringName, bonfire_id: StringName)
signal closed

var can_fast_travel: bool = false

@onready var _panel: PanelContainer = %Panel
@onready var _map_canvas: Control = %MapCanvas
@onready var _status_label: Label = %StatusLabel
@onready var _bonfires_box: VBoxContainer = %BonfiresBox
@onready var _btn_close: Button = %BtnClose


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	UITheme.style_panel(_panel, UITheme.ROYAL_BLUE, UITheme.PANEL_ELEVATED)
	UITheme.style_crimson_button(_btn_close)
	_btn_close.pressed.connect(close_menu)
	_map_canvas.draw.connect(_draw_world_map)


func open_menu(allow_fast_travel: bool = false) -> void:
	can_fast_travel = allow_fast_travel or GameState.gm_mode
	visible = true
	get_tree().paused = true
	_rebuild_ui()


func close_menu() -> void:
	visible = false
	get_tree().paused = false
	closed.emit()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"open_map"):
		get_viewport().set_input_as_handled()
		close_menu()


func _rebuild_ui() -> void:
	var ft_hint: String = "คลิกกองไฟด้านขวาเพื่อ Fast Travel ได้ทันที!" if can_fast_travel else "นั่งพักที่กองไฟ (หรือเปิด GM) เพื่อใช้ Fast Travel"
	_status_label.text = "† แผนที่อาณาจักรวาเอลอร์ | เศษมงกุฎ: %d/4 | %s" % [GameState.crown_shards.size(), ft_hint]
	_map_canvas.queue_redraw()

	for c: Node in _bonfires_box.get_children():
		c.queue_free()

	for bf: Dictionary in WorldCatalog.get_all_bonfires():
		var bf_id: StringName = bf["id"]
		var zid: StringName = bf["zone_id"]
		var lit: bool = GameState.lit_bonfires.has(bf_id)
		var btn := Button.new()
		var mark: String = "† " if lit else "[ยังไม่จุด] "
		btn.text = "%s%s\n(%s)" % [mark, str(bf["name"]), str(bf["zone_name"])]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.disabled = (not can_fast_travel) or (not lit and not GameState.gm_mode)
		if lit:
			UITheme.style_ice_button(btn)
		btn.pressed.connect(_on_travel_pressed.bind(zid, bf_id))
		_bonfires_box.add_child(btn)


func _on_travel_pressed(zone_id: StringName, bonfire_id: StringName) -> void:
	close_menu()
	fast_travel_requested.emit(zone_id, bonfire_id)


func _draw_world_map() -> void:
	var rect := Rect2(Vector2.ZERO, _map_canvas.size)
	_map_canvas.draw_rect(rect, Color(0.045, 0.05, 0.072, 0.96), true)
	_map_canvas.draw_rect(rect, UITheme.STEEL_BORDER, false, 1.5)

	var sx: float = _map_canvas.size.x / 620.0
	var sy: float = _map_canvas.size.y / 320.0
	var font: Font = ThemeDB.fallback_font

	# Draw zone connection lines
	for zid: StringName in WorldCatalog.ZONE_ORDER:
		var z: Dictionary = WorldCatalog.get_zone(zid)
		var p1: Vector2 = (z["map_pos"] as Vector2) * Vector2(sx, sy)
		for link_id: StringName in z.get("map_links", []):
			var z2: Dictionary = WorldCatalog.get_zone(link_id)
			var p2: Vector2 = (z2["map_pos"] as Vector2) * Vector2(sx, sy)
			_map_canvas.draw_line(p1, p2, Color(0.32, 0.42, 0.58, 0.55), 2.0)

	# Draw zone nodes
	for zid: StringName in WorldCatalog.ZONE_ORDER:
		var z: Dictionary = WorldCatalog.get_zone(zid)
		var pos: Vector2 = (z["map_pos"] as Vector2) * Vector2(sx, sy)
		var discovered: bool = GameState.discovered_zones.has(zid) or GameState.gm_mode
		var is_cur: bool = (GameState.current_zone_id == zid)
		var boss_dict: Dictionary = z.get("boss", {})
		var boss_id: StringName = boss_dict.get("id", &"")
		var boss_dead: bool = boss_id != &"" and int(GameState.defeated_bosses.get(boss_id, 0)) > 0

		var node_col: Color = Color(0.14, 0.16, 0.22) if not discovered else (
			Color(0.22, 0.44, 0.34) if boss_dead else Color(0.56, 0.14, 0.20)
		)
		if zid == &"zone_0_sanctuary":
			node_col = Color(0.20, 0.32, 0.50)

		_map_canvas.draw_circle(pos, 15.0 if is_cur else 12.0, node_col)
		_map_canvas.draw_arc(pos, 15.0 if is_cur else 12.0, 0.0, TAU, 24, UITheme.IVORY if is_cur else UITheme.STEEL_BORDER, 2.0 if is_cur else 1.2)

		var label_txt: String = str(z["name"]).split(" (")[0] if discovered else "??? (ยังไม่สำรวจ)"
		_map_canvas.draw_string(font, pos + Vector2(-42, 24), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, UITheme.IVORY if discovered else UITheme.MUTED)
		if is_cur:
			_map_canvas.draw_string(font, pos + Vector2(-28, -18), "† YOU †", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.96, 0.86, 0.52))
		if GameState.bloodstain_active and GameState.bloodstain_zone_id == zid:
			_map_canvas.draw_circle(pos + Vector2(14, -10), 4.5, Color(0.96, 0.78, 0.32))
			_map_canvas.draw_string(font, pos + Vector2(20, -8), "SOULS", HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(0.96, 0.78, 0.32))
