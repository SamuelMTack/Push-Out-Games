class_name SparkTheme
extends RefCounted
## Midnight Songwriter's Desk Visual Palette & Reusable Control Styling for Spark Lyrics.

const BG_DEEP := Color(0.068, 0.072, 0.094, 1.0)
const BG_PANEL := Color(0.102, 0.108, 0.136, 0.90)
const BG_CARD := Color(0.132, 0.140, 0.174, 0.92)
const BG_CARD_HOVER := Color(0.168, 0.178, 0.218, 0.96)
const BG_INPUT := Color(0.082, 0.088, 0.112, 0.96)

const COL_SPARK := Color(0.96, 0.74, 0.36, 1.0)      # Warm Amber Spark Gold
const COL_CYAN := Color(0.46, 0.82, 0.92, 1.0)       # Meter / Slant / Raw Cyan
const COL_ROSE := Color(0.93, 0.56, 0.65, 1.0)       # Poetic / Metaphorical Rose
const COL_SAGE := Color(0.48, 0.84, 0.62, 1.0)       # Locked / Smooth Match Emerald
const COL_VIOLET := Color(0.75, 0.62, 0.96, 1.0)     # Wildcard / Surreal Violet
const COL_CORAL := Color(0.95, 0.48, 0.44, 1.0)      # Delete / Drift Warning Coral

const TEXT_MAIN := Color(0.96, 0.94, 0.90, 1.0)
const TEXT_SOFT := Color(0.82, 0.81, 0.78, 1.0)
const TEXT_DIM := Color(0.58, 0.60, 0.66, 1.0)
const BORDER_SUBTLE := Color(0.88, 0.86, 0.82, 0.14)


static func flavor_color(flavor: String) -> Color:
	match flavor:
		"poetic": return COL_ROSE
		"raw": return COL_CYAN
		"wildcard": return COL_VIOLET
		_: return COL_SPARK


static func badge_color(letter: String) -> Color:
	match letter:
		"A": return COL_SPARK
		"B": return COL_CYAN
		_: return TEXT_DIM


static func make_box(
	bg: Color,
	border: Color = BORDER_SUBTLE,
	radius: int = 11,
	border_w: int = 1,
	pad_x: int = 12,
	pad_y: int = 8,
	shadow: int = 0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow > 0:
		sb.shadow_color = Color(0.01, 0.01, 0.03, 0.42)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 3)
	return sb


static func style_btn(
	btn: Button,
	accent: Color = COL_SPARK,
	active: bool = false,
	font_size: int = 13,
	radius: int = 8,
	px: int = 11,
	py: int = 6
) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", font_size)

	var bg_n: Color = Color(accent.r * 0.28, accent.g * 0.24, accent.b * 0.22, 0.95) if active else Color(0.145, 0.152, 0.188, 0.90)
	var bg_h: Color = Color(accent.r * 0.38, accent.g * 0.33, accent.b * 0.30, 0.98) if active else Color(0.20, 0.21, 0.26, 0.96)
	var bg_p: Color = Color(accent.r * 0.22, accent.g * 0.19, accent.b * 0.17, 0.98)

	var b_n: Color = accent if active else Color(accent.r, accent.g, accent.b, 0.32)
	var b_h: Color = accent.lightened(0.18)

	btn.add_theme_stylebox_override("normal", make_box(bg_n, b_n, radius, 2 if active else 1, px, py, 2 if active else 0))
	btn.add_theme_stylebox_override("hover", make_box(bg_h, b_h, radius, 2 if active else 1, px, py, 3))
	btn.add_theme_stylebox_override("pressed", make_box(bg_p, accent, radius, 2, px, py, 0))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.10, 0.10, 0.12, 0.55), Color(0.4, 0.4, 0.45, 0.15), radius, 1, px, py, 0))
	btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.94) if active else TEXT_MAIN)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.99, 0.96))
	btn.add_theme_color_override("font_pressed_color", accent.lightened(0.25))
	btn.add_theme_color_override("font_disabled_color", TEXT_DIM)


static func style_input(le: LineEdit, accent: Color = COL_SPARK, font_size: int = 14) -> void:
	le.add_theme_font_size_override("font_size", font_size)
	le.add_theme_stylebox_override("normal", make_box(BG_INPUT, Color(accent.r, accent.g, accent.b, 0.32), 8, 1, 10, 6))
	le.add_theme_stylebox_override("focus", make_box(Color(0.095, 0.102, 0.132, 1.0), accent, 8, 2, 10, 6))
	le.add_theme_color_override("font_color", TEXT_MAIN)
	le.add_theme_color_override("font_placeholder_color", TEXT_DIM)
	le.add_theme_color_override("caret_color", accent)


static func make_label(text: String, size: int = 14, col: Color = TEXT_MAIN, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	return lbl


static func make_pill_tag(text: String, accent: Color, font_size: int = 11) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", make_box(Color(accent.r * 0.22, accent.g * 0.20, accent.b * 0.20, 0.85), Color(accent.r, accent.g, accent.b, 0.55), 99, 1, 8, 2))
	var lbl := make_label(text, font_size, accent.lightened(0.18), HORIZONTAL_ALIGNMENT_CENTER)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(lbl)
	return pc
