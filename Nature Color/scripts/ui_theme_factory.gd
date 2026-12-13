class_name UIThemeFactory
extends RefCounted

# Warm Botanical Watercolor Studio Palette
const COL_BG_TOP := Color(0.957, 0.937, 0.894, 1.0)
const COL_BG_BOT := Color(0.898, 0.886, 0.835, 1.0)
const COL_PANEL := Color(0.985, 0.976, 0.952, 0.96)
const COL_PANEL_ALT := Color(0.945, 0.933, 0.898, 0.96)
const COL_PANEL_DARK := Color(0.157, 0.243, 0.188, 0.96)
const COL_BORDER := Color(0.765, 0.745, 0.682, 1.0)
const COL_BORDER_STRONG := Color(0.247, 0.388, 0.282, 0.85)

const COL_FOREST := Color(0.184, 0.365, 0.247, 1.0)
const COL_FOREST_HOVER := Color(0.235, 0.443, 0.306, 1.0)
const COL_FOREST_DEEP := Color(0.125, 0.255, 0.173, 1.0)
const COL_SAGE := Color(0.451, 0.620, 0.471, 1.0)
const COL_SAGE_SOFT := Color(0.855, 0.914, 0.851, 1.0)
const COL_TERRACOTTA := Color(0.820, 0.416, 0.278, 1.0)
const COL_TERRACOTTA_HOVER := Color(0.890, 0.475, 0.333, 1.0)
const COL_HONEY := Color(0.875, 0.651, 0.220, 1.0)
const COL_SKY := Color(0.325, 0.569, 0.745, 1.0)

const COL_INK := Color(0.145, 0.173, 0.153, 1.0)
const COL_TEXT := Color(0.165, 0.204, 0.176, 1.0)
const COL_MUTED := Color(0.412, 0.459, 0.416, 1.0)
const COL_LIGHT_TEXT := Color(0.980, 0.973, 0.949, 1.0)


static func make_panel_style(
	bg: Color = COL_PANEL,
	border: Color = COL_BORDER,
	radius: int = 12,
	border_w: int = 2,
	pad_x: int = 14,
	pad_y: int = 10,
	shadow: bool = false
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
	if shadow:
		sb.shadow_color = Color(0.12, 0.16, 0.12, 0.14)
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func style_button(
	btn: Button,
	bg: Color = COL_PANEL_ALT,
	hover: Color = COL_SAGE_SOFT,
	border: Color = COL_BORDER,
	text_col: Color = COL_TEXT,
	radius: int = 10,
	pad_x: int = 14,
	pad_y: int = 8
) -> void:
	var normal_sb := make_panel_style(bg, border, radius, 2, pad_x, pad_y)
	var hover_sb := make_panel_style(hover, border.darkened(0.12), radius, 2, pad_x, pad_y)
	var pressed_sb := make_panel_style(hover.darkened(0.08), COL_FOREST, radius, 2, pad_x, pad_y)
	var disabled_sb := make_panel_style(bg.lerp(Color(0.85, 0.85, 0.83), 0.5), border.lightened(0.15), radius, 1, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", hover_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("focus", hover_sb)
	btn.add_theme_stylebox_override("disabled", disabled_sb)

	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", COL_MUTED)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_primary_button(btn: Button, pad_x: int = 16, pad_y: int = 9) -> void:
	style_button(btn, COL_FOREST, COL_FOREST_HOVER, COL_FOREST_DEEP, COL_LIGHT_TEXT, 10, pad_x, pad_y)


static func style_accent_button(btn: Button, pad_x: int = 16, pad_y: int = 9) -> void:
	style_button(btn, COL_TERRACOTTA, COL_TERRACOTTA_HOVER, COL_TERRACOTTA.darkened(0.22), COL_LIGHT_TEXT, 10, pad_x, pad_y)


static func style_toggle_button(btn: Button, active: bool) -> void:
	if active:
		style_button(btn, COL_FOREST, COL_FOREST_HOVER, COL_FOREST_DEEP, COL_LIGHT_TEXT, 9, 10, 8)
	else:
		style_button(btn, COL_PANEL, COL_SAGE_SOFT, COL_BORDER, COL_TEXT, 9, 10, 8)
