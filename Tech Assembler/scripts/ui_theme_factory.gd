class_name UIThemeFactory
extends RefCounted

const COL_BG_DARK := Color(0.055, 0.082, 0.105, 0.94)
const COL_PANEL := Color(0.078, 0.118, 0.148, 0.95)
const COL_PANEL_ALT := Color(0.098, 0.145, 0.180, 0.96)
const COL_BORDER := Color(0.20, 0.42, 0.48, 0.78)
const COL_ACCENT := Color(0.22, 0.88, 0.78, 1.0)
const COL_AMBER := Color(1.0, 0.72, 0.24, 1.0)
const COL_DANGER := Color(0.98, 0.34, 0.34, 1.0)
const COL_SUCCESS := Color(0.26, 0.92, 0.52, 1.0)
const COL_TEXT := Color(0.92, 0.97, 0.98, 1.0)
const COL_MUTED := Color(0.58, 0.72, 0.78, 1.0)


static func make_panel_style(
	bg: Color = COL_PANEL,
	border: Color = COL_BORDER,
	radius: int = 10,
	border_w: int = 2,
	pad_x: int = 14,
	pad_y: int = 10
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
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb


static func style_button(
	btn: Button,
	accent: Color = COL_ACCENT,
	filled: bool = false,
	font_size: int = 15
) -> void:
	var normal_bg := accent.darkened(0.68) if filled else Color(0.09, 0.14, 0.18, 0.95)
	var hover_bg := accent.darkened(0.50) if filled else Color(0.13, 0.20, 0.25, 0.98)
	var press_bg := accent.darkened(0.36) if filled else Color(0.07, 0.11, 0.15, 1.0)
	var disabled_bg := Color(0.08, 0.10, 0.12, 0.65)

	var sb_n := make_panel_style(normal_bg, accent * Color(1, 1, 1, 0.85), 8, 2, 14, 8)
	var sb_h := make_panel_style(hover_bg, accent.lightened(0.2), 8, 2, 14, 8)
	var sb_p := make_panel_style(press_bg, accent.lightened(0.35), 8, 2, 14, 8)
	var sb_d := make_panel_style(disabled_bg, Color(0.28, 0.34, 0.38, 0.45), 8, 1, 14, 8)

	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", COL_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.52, 0.56, 0.7))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func make_badge(text: String, accent: Color, font_size: int = 12) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override(
		"panel",
		make_panel_style(accent.darkened(0.72), accent, 6, 1, 8, 3)
	)
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", accent.lightened(0.35))
	pc.add_child(lbl)
	return pc


static func apply_workbench_theme(mat: ShaderMaterial) -> void:
	if not mat:
		return
	var theme := GameState.get_active_theme()
	mat.set_shader_parameter("base_color", theme["base"])
	mat.set_shader_parameter("grid_minor", theme["minor"])
	mat.set_shader_parameter("grid_major", theme["major"])
	mat.set_shader_parameter("lamp_tint", theme["lamp"])
