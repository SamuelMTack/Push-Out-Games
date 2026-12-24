class_name MinimalUiTheme
extends RefCounted
## Clean Scandinavian Slate, Warm Oatmeal & Muted Sage Minimalist UI Theme.

const BG_GLASS := Color(0.11, 0.118, 0.132, 0.86)
const BG_CARD := Color(0.145, 0.155, 0.172, 0.82)
const BG_BTN := Color(0.185, 0.195, 0.215, 0.90)
const BG_BTN_HOVER := Color(0.245, 0.258, 0.282, 0.95)
const BG_BTN_ACTIVE := Color(0.22, 0.30, 0.27, 0.94)
const BORDER_SOFT := Color(0.86, 0.83, 0.77, 0.22)
const BORDER_SAGE := Color(0.56, 0.78, 0.69, 0.62)
const BORDER_WARM := Color(0.92, 0.78, 0.52, 0.62)
const TEXT_MAIN := Color(0.95, 0.93, 0.89)
const TEXT_DIM := Color(0.70, 0.70, 0.69)
const TEXT_SAGE := Color(0.64, 0.86, 0.76)
const TEXT_WARM := Color(0.96, 0.82, 0.56)
const TEXT_CORAL := Color(0.94, 0.56, 0.50)


static func panel_box(bg: Color = BG_GLASS, border: Color = BORDER_SOFT, radius: int = 12, pad: int = 10) -> StyleBoxFlat:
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


static func btn_box(bg: Color, border: Color, radius: int = 8, px: int = 10, py: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = px
	sb.content_margin_right = px
	sb.content_margin_top = py
	sb.content_margin_bottom = py
	return sb


static func build_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 13
	th.set_color("font_color", "Label", TEXT_MAIN)

	var b_n := btn_box(BG_BTN, BORDER_SOFT)
	var b_h := btn_box(BG_BTN_HOVER, BORDER_WARM)
	var b_p := btn_box(BG_BTN_ACTIVE, BORDER_SAGE)
	th.set_stylebox("normal", "Button", b_n)
	th.set_stylebox("hover", "Button", b_h)
	th.set_stylebox("pressed", "Button", b_p)
	th.set_stylebox("focus", "Button", b_h)
	th.set_color("font_color", "Button", TEXT_MAIN)
	th.set_color("font_hover_color", "Button", TEXT_WARM)
	th.set_color("font_pressed_color", "Button", TEXT_SAGE)
	th.set_stylebox("panel", "PanelContainer", panel_box())

	var sl_bg := StyleBoxFlat.new()
	sl_bg.bg_color = Color(0.22, 0.23, 0.26, 0.85)
	sl_bg.set_corner_radius_all(4)
	sl_bg.content_margin_top = 4
	sl_bg.content_margin_bottom = 4
	var sl_fg := StyleBoxFlat.new()
	sl_fg.bg_color = Color(0.56, 0.78, 0.69, 0.88)
	sl_fg.set_corner_radius_all(4)
	sl_fg.content_margin_top = 4
	sl_fg.content_margin_bottom = 4
	th.set_stylebox("slider", "HSlider", sl_bg)
	th.set_stylebox("grabber_area", "HSlider", sl_fg)
	th.set_stylebox("grabber_area_highlight", "HSlider", sl_fg)
	return th
