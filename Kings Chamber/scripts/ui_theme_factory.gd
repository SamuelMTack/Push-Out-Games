class_name UiThemeFactory
extends RefCounted
## Obsidian Velvet & Burnished Gold Royal Vault palette & StyleBox builders for Kings Chamber.

const BG_OBSIDIAN := Color(0.068, 0.055, 0.090, 0.96)
const BG_PANEL := Color(0.108, 0.086, 0.140, 0.94)
const BG_CARD := Color(0.145, 0.114, 0.188, 0.96)
const BG_CARD_HOVER := Color(0.195, 0.152, 0.252, 0.99)
const BG_VELVET := Color(0.220, 0.075, 0.125, 0.95)

const BORDER_IRON := Color("#4A3D5E")
const BORDER_GOLD := Color("#D9A84E")
const BORDER_ROYAL := Color("#F5C85B")
const BORDER_CRIMSON := Color("#B83B54")

const ACCENT_GOLD := Color("#F5C249")
const ACCENT_EMERALD := Color("#4FD48A")
const ACCENT_CRIMSON := Color("#E84D64")
const ACCENT_VIOLET := Color("#B97CF5")
const ACCENT_CYAN := Color("#5ED7EB")
const ACCENT_AMBER := Color("#F28E44")

const TEXT_IVORY := Color("#FFF7E8")
const TEXT_WARM := Color("#DDD0C4")
const TEXT_MUTED := Color("#9A8CA6")
const TEXT_INK := Color("#1E1216")


static func make_panel(
	bg: Color = BG_PANEL,
	border: Color = BORDER_IRON,
	radius: int = 12,
	border_w: int = 2,
	shadow_size: int = 10,
	pad_x: int = 12,
	pad_y: int = 8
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
	if shadow_size > 0:
		sb.shadow_color = Color(0.02, 0.01, 0.04, 0.62)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(2.0, float(shadow_size) * 0.30))
	return sb


static func make_label(
	text_val: String,
	font_size: int = 14,
	color: Color = TEXT_IVORY,
	shadow: bool = false
) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if shadow:
		lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.01, 0.05, 0.85))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


static func make_badge(text_val: String, tint: Color, font_size: int = 11) -> PanelContainer:
	var pc := PanelContainer.new()
	var bg := tint.darkened(0.68)
	bg.a = 0.92
	pc.add_theme_stylebox_override("panel", make_panel(bg, tint, 6, 1, 0, 7, 2))
	var lbl := make_label(text_val, font_size, tint.lightened(0.32), false)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(lbl)
	return pc


static func style_primary_button(
	btn: Button,
	tint: Color = ACCENT_GOLD,
	font_size: int = 15,
	radius: int = 10,
	pad_x: int = 16,
	pad_y: int = 9
) -> void:
	var use_dark: bool = tint.get_luminance() > 0.50
	var normal := make_panel(tint, tint.lightened(0.34), radius, 2, 8, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.10), Color("#FFFDF4"), radius, 2, 12, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.16), tint, radius, 2, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color(0.16, 0.13, 0.20, 0.88), Color("#3A2F4A"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_font_size_override("font_size", font_size)

	var text_col: Color = TEXT_INK if use_dark else TEXT_IVORY
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	accent: Color = BORDER_GOLD,
	font_size: int = 13,
	radius: int = 9,
	pad_x: int = 12,
	pad_y: int = 7
) -> void:
	var normal := make_panel(BG_CARD, accent.darkened(0.25), radius, 1, 4, pad_x, pad_y)
	var hover := make_panel(BG_CARD_HOVER, accent.lightened(0.18), radius, 2, 8, pad_x, pad_y)
	var pressed := make_panel(BG_OBSIDIAN, accent, radius, 2, 1, pad_x, pad_y)
	var disabled := make_panel(Color(0.10, 0.08, 0.13, 0.70), Color("#2D2438"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", TEXT_IVORY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", accent.lightened(0.2))
	btn.add_theme_color_override("font_focus_color", TEXT_IVORY)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_option_button(
	opt: OptionButton,
	accent: Color = BORDER_GOLD,
	font_size: int = 13,
	radius: int = 9,
	pad_x: int = 12,
	pad_y: int = 7
) -> void:
	style_secondary_button(opt, accent, font_size, radius, pad_x, pad_y)
	var popup := opt.get_popup()
	if popup != null:
		popup.add_theme_stylebox_override("panel", make_panel(BG_OBSIDIAN, accent, 10, 2, 12, 6, 6))
		popup.add_theme_stylebox_override("hover", make_panel(BG_CARD_HOVER, accent.lightened(0.15), 7, 1, 0, 8, 5))
		popup.add_theme_font_size_override("font_size", font_size)
		popup.add_theme_color_override("font_color", TEXT_IVORY)
		popup.add_theme_color_override("font_hover_color", ACCENT_GOLD)
		popup.add_theme_color_override("font_disabled_color", TEXT_MUTED)


static func style_progress_bar(bar: ProgressBar, fill_col: Color = ACCENT_GOLD) -> void:
	var bg := make_panel(Color(0.06, 0.04, 0.08, 0.90), BORDER_IRON, 5, 1, 0, 0, 0)
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(4)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)
