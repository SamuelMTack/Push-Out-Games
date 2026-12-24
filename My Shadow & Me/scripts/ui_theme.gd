class_name ShadowUiTheme
extends RefCounted
## Warm Storybook Honey-Amber & Cozy Twilight Indigo Tamagotchi UI Theme.

const BG_PANEL := Color(0.11, 0.10, 0.16, 0.90)
const BG_CARD := Color(0.16, 0.145, 0.22, 0.88)
const BG_BTN := Color(0.20, 0.18, 0.28, 0.92)
const BG_BTN_HOV := Color(0.27, 0.24, 0.36, 0.96)
const BG_BTN_ACT := Color(0.36, 0.28, 0.18, 0.96)
const BORDER_SOFT := Color(0.92, 0.82, 0.62, 0.30)
const BORDER_GOLD := Color(0.98, 0.84, 0.50, 0.72)
const TEXT_CREAM := Color(0.97, 0.94, 0.87)
const TEXT_DIM := Color(0.76, 0.73, 0.78)
const TEXT_GOLD := Color(1.0, 0.88, 0.56)
const TEXT_ROSE := Color(1.0, 0.70, 0.74)
const TEXT_MINT := Color(0.66, 0.92, 0.80)


static func panel_sb(bg: Color = BG_PANEL, border: Color = BORDER_SOFT, r: int = 14, pad: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(r)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	return sb


static func btn_sb(bg: Color, border: Color, r: int = 10, px: int = 12, py: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(r)
	sb.content_margin_left = px
	sb.content_margin_right = px
	sb.content_margin_top = py
	sb.content_margin_bottom = py
	return sb


static func build_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 13
	th.set_color("font_color", "Label", TEXT_CREAM)

	var bn := btn_sb(BG_BTN, BORDER_SOFT)
	var bh := btn_sb(BG_BTN_HOV, BORDER_GOLD)
	var bp := btn_sb(BG_BTN_ACT, BORDER_GOLD)
	var bd := btn_sb(Color(0.12, 0.11, 0.16, 0.55), Color(0.45, 0.43, 0.50, 0.22))
	th.set_stylebox("normal", "Button", bn)
	th.set_stylebox("hover", "Button", bh)
	th.set_stylebox("pressed", "Button", bp)
	th.set_stylebox("focus", "Button", bh)
	th.set_stylebox("disabled", "Button", bd)
	th.set_color("font_color", "Button", TEXT_CREAM)
	th.set_color("font_hover_color", "Button", TEXT_GOLD)
	th.set_color("font_pressed_color", "Button", TEXT_GOLD)
	th.set_color("font_disabled_color", "Button", Color(0.55, 0.53, 0.60, 0.65))
	th.set_stylebox("panel", "PanelContainer", panel_sb())

	var pg_bg := StyleBoxFlat.new()
	pg_bg.bg_color = Color(0.08, 0.07, 0.12, 0.90)
	pg_bg.set_corner_radius_all(4)
	var pg_fg := StyleBoxFlat.new()
	pg_fg.bg_color = Color(0.96, 0.80, 0.44, 0.92)
	pg_fg.set_corner_radius_all(4)
	th.set_stylebox("background", "ProgressBar", pg_bg)
	th.set_stylebox("fill", "ProgressBar", pg_fg)
	return th
