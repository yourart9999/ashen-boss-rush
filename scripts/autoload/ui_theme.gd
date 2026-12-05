extends Node
## Global Dark Medieval Grimdark UI theme (Dried Crimson, Soot Black, Aged Bone White, Cold Midnight Slate Blue).

const OBSIDIAN := Color(0.043, 0.039, 0.047, 1.0)         # #0B0A0C Soot black
const PANEL_BG := Color(0.075, 0.071, 0.082, 0.95)        # #131215 Weathered dark stone
const PANEL_ELEVATED := Color(0.098, 0.092, 0.106, 0.97)  # #19171B Cathedral ironstone

const CRIMSON := Color(0.56, 0.11, 0.15, 1.0)             # #8F1C26 Dried blood red
const CRIMSON_BRIGHT := Color(0.76, 0.18, 0.22, 1.0)      # #C22E38 Ember wax red
const CRIMSON_DARK := Color(0.24, 0.055, 0.075, 0.96)     # #3D0E13 Clotted crimson

const ABYSS_BLUE := Color(0.095, 0.125, 0.185, 0.96)      # #18202F Dark storm slate
const ROYAL_BLUE := Color(0.20, 0.28, 0.42, 1.0)          # #33476B Medieval moonlit steel-blue
const ICE_BLUE := Color(0.42, 0.54, 0.70, 1.0)            # #6B8AB3 Pale stormy twilight blue
const STEEL_BORDER := Color(0.25, 0.27, 0.34, 0.95)       # #404557 Tarnished iron border

const IVORY := Color(0.89, 0.87, 0.83, 1.0)               # #E3DED4 Aged bone white
const SILVER := Color(0.62, 0.61, 0.59, 1.0)              # #9E9C96 Weathered ash
const MUTED := Color(0.36, 0.35, 0.36, 1.0)               # #5C595C Dead cinder

var global_theme: Theme


func _ready() -> void:
	global_theme = _build_theme()
	get_tree().root.theme = global_theme


func _make_box(
	bg: Color,
	border: Color,
	bw: int = 1,
	radius: int = 0,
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
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 2)
	return sb


func _build_theme() -> Theme:
	var t := Theme.new()
	var thai_font := load("res://assets/fonts/Sarabun-Regular.ttf") as Font
	if thai_font != null:
		t.default_font = thai_font
	t.default_font_size = 11

	# Label (bone white with heavy dark soot shadow)
	t.set_color("font_color", "Label", IVORY)
	t.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.88))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)

	# PanelContainer (sharp 0px dark medieval ironstone slabs)
	t.set_stylebox("panel", "PanelContainer", _make_box(PANEL_BG, STEEL_BORDER, 1, 0, 8, 6, 2, 6))

	# Button (heavy wrought-iron medieval feel: storm-slate default -> pale iron hover -> dried-blood press)
	t.set_stylebox("normal", "Button", _make_box(Color(0.085, 0.095, 0.125, 0.96), STEEL_BORDER, 1, 0, 8, 4))
	t.set_stylebox("hover", "Button", _make_box(Color(0.13, 0.155, 0.215, 0.98), ICE_BLUE, 1, 0, 8, 4, 1, 3))
	t.set_stylebox("pressed", "Button", _make_box(CRIMSON_DARK, CRIMSON_BRIGHT, 1, 0, 8, 4))
	t.set_stylebox("focus", "Button", _make_box(Color(0.13, 0.155, 0.215, 0.98), IVORY, 1, 0, 8, 4))
	t.set_stylebox("disabled", "Button", _make_box(Color(0.055, 0.052, 0.06, 0.78), Color(0.15, 0.145, 0.16, 0.7), 1, 0, 8, 4))

	t.set_color("font_color", "Button", IVORY)
	t.set_color("font_hover_color", "Button", Color(0.97, 0.95, 0.91))
	t.set_color("font_pressed_color", "Button", Color(0.96, 0.84, 0.82))
	t.set_color("font_focus_color", "Button", Color(0.97, 0.95, 0.91))
	t.set_color("font_disabled_color", "Button", MUTED)

	# ProgressBar default
	t.set_stylebox("background", "ProgressBar", _make_box(OBSIDIAN, STEEL_BORDER, 1, 0, 0, 0))
	t.set_stylebox("fill", "ProgressBar", _make_box(CRIMSON, CRIMSON_BRIGHT, 0, 0, 0, 0, 1))

	# HSlider (dark iron track + dried blood fill)
	t.set_stylebox("slider", "HSlider", _make_box(Color(0.08, 0.085, 0.11, 1.0), STEEL_BORDER, 1, 0, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", _make_box(CRIMSON, CRIMSON_BRIGHT, 0, 0, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _make_box(CRIMSON_BRIGHT, IVORY, 0, 0, 0, 3))

	return t


func style_panel(panel: PanelContainer, accent: Color, fill: Color = PANEL_BG) -> void:
	var sb := _make_box(fill, accent, 1, 0, 8, 6, 2, 7)
	panel.add_theme_stylebox_override("panel", sb)


func style_crimson_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(CRIMSON_DARK, CRIMSON, 1, 0, 10, 5, 2, 3))
	btn.add_theme_stylebox_override("hover", _make_box(Color(0.38, 0.07, 0.10, 0.98), CRIMSON_BRIGHT, 1, 0, 10, 5, 2, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(CRIMSON, IVORY, 1, 0, 10, 5))
	btn.add_theme_stylebox_override("focus", _make_box(Color(0.38, 0.07, 0.10, 0.98), IVORY, 1, 0, 10, 5))
	btn.add_theme_color_override("font_color", IVORY)
	btn.add_theme_color_override("font_hover_color", Color(0.98, 0.95, 0.92))


func style_ice_button(btn: Button) -> void:
	btn.add_theme_stylebox_override("normal", _make_box(ABYSS_BLUE, ROYAL_BLUE, 1, 0, 10, 5, 2, 3))
	btn.add_theme_stylebox_override("hover", _make_box(Color(0.14, 0.19, 0.29, 0.98), ICE_BLUE, 1, 0, 10, 5, 2, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(ROYAL_BLUE, IVORY, 1, 0, 10, 5))
	btn.add_theme_color_override("font_color", IVORY)


func style_touch_button(btn: Button, accent: Color, fill_alpha: float = 0.68) -> void:
	var bg_norm := Color(0.06, 0.055, 0.07, fill_alpha)
	var bg_press := Color(accent.r * 0.42, accent.g * 0.42, accent.b * 0.42, 0.88)
	btn.add_theme_stylebox_override("normal", _make_box(bg_norm, accent, 2, 2, 4, 4))
	btn.add_theme_stylebox_override("hover", _make_box(Color(0.10, 0.095, 0.12, fill_alpha + 0.1), IVORY, 2, 2, 4, 4))
	btn.add_theme_stylebox_override("pressed", _make_box(bg_press, IVORY, 2, 2, 4, 4))
	btn.add_theme_color_override("font_color", IVORY)
	btn.add_theme_font_size_override("font_size", 10)


func style_progress_bar(bar: ProgressBar, fill_col: Color, border_col: Color, top_highlight: Color = IVORY, bg_col: Color = OBSIDIAN) -> void:
	bar.add_theme_stylebox_override("background", _make_box(bg_col, border_col, 1, 0, 0, 0, 1, 2))
	var fill_sb := _make_box(fill_col, top_highlight, 0, 0, 0, 0, 1)
	bar.add_theme_stylebox_override("fill", fill_sb)
