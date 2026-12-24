class_name SleepUiTheme
extends RefCounted
## Ultra-Calming Low-Blue-Light Midnight Velvet & Warm Parchment UI Theme.

const COL_BG_PANEL := Color(0.065, 0.078, 0.145, 0.84)
const COL_BG_CARD := Color(0.095, 0.112, 0.195, 0.78)
const COL_BG_BTN := Color(0.125, 0.145, 0.245, 0.88)
const COL_BG_BTN_HOVER := Color(0.175, 0.195, 0.315, 0.94)
const COL_BG_BTN_ACTIVE := Color(0.28, 0.24, 0.17, 0.94)
const COL_BORDER := Color(0.55, 0.50, 0.42, 0.32)
const COL_BORDER_GOLD := Color(0.92, 0.78, 0.50, 0.65)
const COL_TEXT_WARM := Color(0.92, 0.88, 0.80)
const COL_TEXT_DIM := Color(0.68, 0.67, 0.72)
const COL_TEXT_GOLD := Color(0.96, 0.84, 0.58)
const COL_TEXT_MINT := Color(0.68, 0.88, 0.78)


static func make_panel_style(bg: Color = COL_BG_PANEL, border: Color = COL_BORDER, radius: int = 12, pad: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


static func make_button_style(bg: Color, border: Color, radius: int = 9, pad_x: int = 11, pad_y: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func build_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 13

	th.set_color("font_color", "Label", COL_TEXT_WARM)

	var b_norm := make_button_style(COL_BG_BTN, COL_BORDER)
	var b_hov := make_button_style(COL_BG_BTN_HOVER, COL_BORDER_GOLD)
	var b_prs := make_button_style(COL_BG_BTN_ACTIVE, COL_BORDER_GOLD)
	var b_dis := make_button_style(Color(0.08, 0.09, 0.14, 0.52), Color(0.35, 0.35, 0.42, 0.22))
	th.set_stylebox("normal", "Button", b_norm)
	th.set_stylebox("hover", "Button", b_hov)
	th.set_stylebox("pressed", "Button", b_prs)
	th.set_stylebox("focus", "Button", b_hov)
	th.set_stylebox("disabled", "Button", b_dis)
	th.set_color("font_color", "Button", COL_TEXT_WARM)
	th.set_color("font_hover_color", "Button", COL_TEXT_GOLD)
	th.set_color("font_pressed_color", "Button", COL_TEXT_GOLD)
	th.set_color("font_disabled_color", "Button", Color(0.50, 0.50, 0.56, 0.65))

	th.set_stylebox("panel", "PanelContainer", make_panel_style())

	# Soft warm HSlider styling
	var sl_bg := StyleBoxFlat.new()
	sl_bg.bg_color = Color(0.14, 0.16, 0.26, 0.85)
	sl_bg.set_corner_radius_all(4)
	sl_bg.content_margin_top = 4
	sl_bg.content_margin_bottom = 4
	var sl_fill := StyleBoxFlat.new()
	sl_fill.bg_color = Color(0.84, 0.70, 0.44, 0.85)
	sl_fill.set_corner_radius_all(4)
	sl_fill.content_margin_top = 4
	sl_fill.content_margin_bottom = 4
	th.set_stylebox("slider", "HSlider", sl_bg)
	th.set_stylebox("grabber_area", "HSlider", sl_fill)
	th.set_stylebox("grabber_area_highlight", "HSlider", sl_fill)
	return th
