class_name UiTheme
extends RefCounted
## Serene Japanese Wabi-Sabi Cedar, Charcoal, Rice-Paper & Warm Gold UI Helpers.

const COL_BG := Color(0.08, 0.08, 0.09, 0.88)
const COL_PANEL := Color(0.11, 0.11, 0.12, 0.86)
const COL_GOLD := Color(0.92, 0.78, 0.48, 1.0)
const COL_GOLD_SOFT := Color(0.84, 0.72, 0.48, 0.48)
const COL_CREAM := Color(0.96, 0.94, 0.89, 1.0)
const COL_MUTED := Color(0.74, 0.73, 0.69, 1.0)
const COL_MOSS := Color(0.54, 0.78, 0.52, 1.0)
const COL_VERMILION := Color(0.92, 0.44, 0.36, 1.0)
const COL_SKY := Color(0.56, 0.78, 0.86, 1.0)


static func make_box(
	bg: Color,
	border: Color,
	radius: int = 12,
	border_w: int = 1,
	pad_x: int = 14,
	pad_y: int = 9,
	shadow: int = 8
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
		sb.shadow_color = Color(0.01, 0.01, 0.02, 0.45)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 3)
	return sb


static func style_button(
	btn: Button,
	accent: Color = COL_GOLD,
	active: bool = false,
	font_size: int = 14,
	radius: int = 9
) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", font_size)

	var bg_norm: Color = Color(accent.r * 0.34, accent.g * 0.29, accent.b * 0.20, 0.94) if active else Color(0.14, 0.14, 0.16, 0.86)
	var bg_hov: Color = Color(accent.r * 0.46, accent.g * 0.39, accent.b * 0.27, 0.98) if active else Color(0.21, 0.20, 0.22, 0.95)
	var bg_prs: Color = Color(accent.r * 0.24, accent.g * 0.20, accent.b * 0.14, 0.98)

	var b_norm: Color = accent if active else Color(accent.r, accent.g, accent.b, 0.38)
	var b_hov: Color = accent.lightened(0.20)

	btn.add_theme_stylebox_override("normal", make_box(bg_norm, b_norm, radius, 2 if active else 1, 12, 7, 4 if active else 2))
	btn.add_theme_stylebox_override("hover", make_box(bg_hov, b_hov, radius, 2, 12, 7, 5))
	btn.add_theme_stylebox_override("pressed", make_box(bg_prs, accent, radius, 2, 12, 7, 1))
	btn.add_theme_color_override("font_color", COL_CREAM)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.99, 0.95))
	btn.add_theme_color_override("font_pressed_color", accent.lightened(0.25))


static func make_label(text: String, size: int = 14, col: Color = COL_CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.01, 0.01, 0.02, 0.6))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	return lbl
