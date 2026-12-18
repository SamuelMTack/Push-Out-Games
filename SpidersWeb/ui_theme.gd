class_name UiTheme
extends RefCounted
## Cohesive gothic-dungeon & spider-silk UI styling factory for Spiders Web.
## Uses crisp vector StyleBoxFlat panels and clean typography that scale seamlessly to 4K UHD.

const BG_DARK := Color(0.08, 0.09, 0.11, 0.94)
const BG_PANEL := Color(0.11, 0.13, 0.16, 0.95)
const BG_CARD := Color(0.15, 0.18, 0.21, 0.96)
const BG_HUD := Color(0.07, 0.09, 0.10, 0.86)

const BORDER_SLATE := Color(0.32, 0.39, 0.42, 0.88)
const BORDER_SILK := Color(0.76, 0.84, 0.90, 0.90)
const BORDER_PURPLE := Color(0.68, 0.34, 0.88, 0.95)
const BORDER_GOLD := Color(0.95, 0.78, 0.28, 0.95)

const ACCENT_CYAN := Color(0.38, 0.92, 0.96, 1.0)
const ACCENT_EMERALD := Color(0.36, 0.88, 0.56, 1.0)
const ACCENT_GOLD := Color(0.98, 0.82, 0.30, 1.0)
const ACCENT_PURPLE := Color(0.78, 0.44, 0.98, 1.0)
const ACCENT_CRIMSON := Color(0.92, 0.32, 0.36, 1.0)

const TEXT_PRIMARY := Color(0.95, 0.97, 0.98, 1.0)
const TEXT_SOFT := Color(0.78, 0.84, 0.86, 1.0)
const TEXT_MUTED := Color(0.56, 0.64, 0.68, 1.0)


static func make_panel(
	bg_col: Color = BG_PANEL,
	border_col: Color = BORDER_SLATE,
	radius: int = 12,
	border_w: int = 2,
	shadow: int = 10,
	pad_x: int = 18,
	pad_y: int = 14
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func make_label(
	txt: String,
	font_size: int = 16,
	col: Color = TEXT_PRIMARY,
	outline: bool = false
) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	if outline:
		lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.04, 0.92))
		lbl.add_theme_constant_override("outline_size", 4)
	return lbl


static func style_button(
	btn: Button,
	accent: Color = BORDER_PURPLE,
	font_size: int = 15,
	primary: bool = false,
	radius: int = 8,
	pad_x: int = 14,
	pad_y: int = 8
) -> void:
	var base_bg: Color = accent.darkened(0.58) if primary else Color(0.14, 0.17, 0.21, 0.95)
	var hover_bg: Color = accent.darkened(0.42) if primary else Color(0.20, 0.25, 0.30, 0.98)
	var press_bg: Color = accent.darkened(0.68) if primary else Color(0.10, 0.12, 0.15, 0.98)
	var dis_bg := Color(0.10, 0.12, 0.14, 0.72)

	var normal := make_panel(base_bg, accent if primary else BORDER_SLATE, radius, 2, 0, pad_x, pad_y)
	var hover := make_panel(hover_bg, accent.lightened(0.18), radius, 2, 0, pad_x, pad_y)
	var pressed := make_panel(press_bg, accent, radius, 2, 0, pad_x, pad_y)
	var disabled := make_panel(dis_bg, Color(0.24, 0.28, 0.30, 0.55), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)

	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", TEXT_SOFT)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_option_button(opt: OptionButton, accent: Color = BORDER_PURPLE, font_size: int = 13) -> void:
	style_button(opt, accent, font_size, false, 8, 12, 6)
	var popup := opt.get_popup()
	if popup != null:
		var bg := make_panel(Color(0.10, 0.12, 0.15, 0.98), BORDER_SLATE, 8, 2, 6, 8, 6)
		var hov := make_panel(Color(0.22, 0.16, 0.30, 0.98), accent, 5, 1, 0, 8, 4)
		popup.add_theme_stylebox_override("panel", bg)
		popup.add_theme_stylebox_override("hover", hov)
		popup.add_theme_font_size_override("font_size", font_size)
		popup.add_theme_color_override("font_color", TEXT_PRIMARY)
		popup.add_theme_color_override("font_hover_color", ACCENT_CYAN)
