extends Node
## Global "Eclipse & Bloodmoon" dark gothic UI theme (Crimson / Obsidian Black / Ivory White / Cold Abyssal Blue).

const OBSIDIAN := Color(0.031, 0.035, 0.055, 1.0)         # #08090E
const PANEL_BG := Color(0.055, 0.067, 0.106, 0.94)        # #0E111B
const PANEL_ELEVATED := Color(0.075, 0.094, 0.149, 0.96)  # #131826

const CRIMSON := Color(0.784, 0.118, 0.196, 1.0)          # #C81E32
const CRIMSON_BRIGHT := Color(1.0, 0.294, 0.361, 1.0)     # #FF4B5C
const CRIMSON_DARK := Color(0.31, 0.055, 0.098, 0.96)     # #4F0E19

const ABYSS_BLUE := Color(0.086, 0.153, 0.298, 0.96)      # #16274C
const ROYAL_BLUE := Color(0.18, 0.42, 0.88, 1.0)          # #2E6BE0
const ICE_BLUE := Color(0.36, 0.76, 1.0, 1.0)             # #5CC2FF
const STEEL_BORDER := Color(0.18, 0.27, 0.46, 0.9)        # #2E4575

const IVORY := Color(0.957, 0.965, 0.984, 1.0)            # #F4F6FB
const SILVER := Color(0.66, 0.72, 0.84, 1.0)              # #A8B8D6
const MUTED := Color(0.38, 0.42, 0.52, 1.0)               # #616B85

var global_theme: Theme


func _ready() -> void:
	global_theme = _build_theme()
	get_tree().root.theme = global_theme


func _make_box(
	bg: Color,
	border: Color,
	bw: int = 1,
	radius: int = 2,
	pad_h: int = 8,
	pad_v: int = 4,
	top_accent_width: int = -1,
	shadow: int = 0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_bottom = bw
	sb.border_width_top = top_accent_width if top_accent_width >= 0 else bw
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	if shadow > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 2)
	return sb


func _build_theme() -> Theme:
	var t := Theme.new()
	var thai_font := load("res://assets/fonts/Sarabun-Regular.ttf") as Font
	if thai_font != null:
		t.default_font = thai_font
	t.default_font_size = 11

	# Label
	t.set_color("font_color", "Label", IVORY)
	t.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.72))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)

	# PanelContainer (obsidian + cold steel border + crisp shadow)
	t.set_stylebox("panel", "PanelContainer", _make_box(PANEL_BG, STEEL_BORDER, 1, 3, 8, 6, 2, 5))

	# Button (cool abyssal default -> ice-blue hover -> warm crimson press)
	t.set_stylebox("normal", "Button", _make_box(Color(0.07, 0.095, 0.16, 0.95), STEEL_BORDER, 1, 2, 8, 4))
	t.set_stylebox("hover", "Button", _make_box(Color(0.11, 0.17, 0.30, 0.98), ICE_BLUE, 1, 2, 8, 4, 1, 3))
	t.set_stylebox("pressed", "Button", _make_box(CRIMSON_DARK, CRIMSON_BRIGHT, 1, 2, 8, 4))
	t.set_stylebox("focus", "Button", _make_box(Color(0.11, 0.17, 0.30, 0.98), IVORY, 1, 2, 8, 4))
	t.set_stylebox("disabled", "Button", _make_box(Color(0.045, 0.05, 0.075, 0.75), Color(0.12, 0.14, 0.2, 0.7), 1, 2, 8, 4))

	t.set_color("font_color", "Button", IVORY)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color(1.0, 0.88, 0.90))
	t.set_color("font_focus_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", MUTED)

	# ProgressBar default
	t.set_stylebox("background", "ProgressBar", _make_box(OBSIDIAN, STEEL_BORDER, 1, 1, 0, 0))
	t.set_stylebox("fill", "ProgressBar", _make_box(CRIMSON, CRIMSON_BRIGHT, 0, 1, 0, 0, 1))

	# HSlider (cold steel track + crimson filled area)
	t.set_stylebox("slider", "HSlider", _make_box(Color(0.08, 0.11, 0.19, 1.0), STEEL_BORDER, 1, 2, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", _make_box(CRIMSON, CRIMSON_BRIGHT, 0, 2, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _make_box(CRIMSON_BRIGHT, IVORY, 0, 2, 0, 3))

	return t


func style_panel(panel: PanelContainer, accent: Color, fill: Color = PANEL_BG) -> void:
	var sb := _make_box(fill, accent, 1, 3, 8, 6, 2, 6)
	panel.add_theme_stylebox_override("panel", sb)


func style_crimson_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(CRIMSON_DARK, CRIMSON, 1, 2, 10, 5, 2, 3))
	btn.add_theme_stylebox_override("hover", _make_box(Color(0.52, 0.08, 0.15, 0.98), CRIMSON_BRIGHT, 1, 2, 10, 5, 2, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(CRIMSON, IVORY, 1, 2, 10, 5))
	btn.add_theme_stylebox_override("focus", _make_box(Color(0.52, 0.08, 0.15, 0.98), IVORY, 1, 2, 10, 5))
	btn.add_theme_color_override("font_color", IVORY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)


func style_ice_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(ABYSS_BLUE, ROYAL_BLUE, 1, 2, 10, 5, 2, 3))
	btn.add_theme_stylebox_override("hover", _make_box(Color(0.13, 0.25, 0.48, 0.98), ICE_BLUE, 1, 2, 10, 5, 2, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(ROYAL_BLUE, IVORY, 1, 2, 10, 5))
	btn.add_theme_color_override("font_color", IVORY)


func style_touch_button(btn: Button, accent: Color, fill_alpha: float = 0.62) -> void:
	var bg_norm := Color(0.05, 0.06, 0.10, fill_alpha)
	var bg_press := Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.45, 0.88)
	btn.add_theme_stylebox_override("normal", _make_box(bg_norm, accent, 2, 6, 4, 4))
	btn.add_theme_stylebox_override("hover", _make_box(Color(0.08, 0.10, 0.16, fill_alpha + 0.12), IVORY, 2, 6, 4, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(bg_press, IVORY, 2, 6, 4, 4))
	btn.add_theme_color_override("font_color", IVORY)
	btn.add_theme_font_size_override("font_size", 10)


func style_progress_bar(bar: ProgressBar, fill_col: Color, border_col: Color, top_highlight: Color = IVORY, bg_col: Color = OBSIDIAN) -> void:
	bar.add_theme_stylebox_override("background", _make_box(bg_col, border_col, 1, 1, 0, 0, 1, 2))
	var fill_sb := _make_box(fill_col, top_highlight, 0, 1, 0, 0, 1)
	bar.add_theme_stylebox_override("fill", fill_sb)
