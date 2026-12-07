class_name UiThemeFactory
extends RefCounted
## Shared boutique photo-studio & brushed-brass StyleBoxFlat builders.

const BG_DARK := Color("#0E1018")
const BG_MID := Color("#151824")
const BG_PANEL := Color("#1C2030")
const BG_PANEL_ALT := Color("#23283B")
const BG_CARD := Color("#202538")
const BG_CARD_HOVER := Color("#2B314A")
const BORDER_SUBTLE := Color("#39415E")
const BORDER_STRONG := Color("#57628A")

const ACCENT_GOLD := Color("#F5C451")
const ACCENT_GOLD_HOVER := Color("#FFD978")
const ACCENT_GOLD_DARK := Color("#C99628")
const ACCENT_COPPER := Color("#F27D6B")
const ACCENT_TEAL := Color("#3AD1C5")
const ACCENT_EMERALD := Color("#43D695")
const ACCENT_VIOLET := Color("#A28BFF")
const ACCENT_ROSE := Color("#FF6B9D")

const PAPER_IVORY := Color("#F7F3EA")
const PAPER_SHADOW := Color("#DDD5C5")

const TEXT_PRIMARY := Color("#FAF6EE")
const TEXT_SECONDARY := Color("#D4D9EA")
const TEXT_MUTED := Color("#8F98B5")
const TEXT_DARK := Color("#151722")


static func make_panel(
	bg: Color = BG_PANEL,
	border: Color = BORDER_SUBTLE,
	radius: int = 14,
	border_w: int = 1,
	shadow_size: int = 12,
	pad_x: int = 16,
	pad_y: int = 12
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
		sb.shadow_color = Color(0.01, 0.02, 0.05, 0.48)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(2.0, float(shadow_size) * 0.36))
	return sb


static func make_polaroid_frame(radius: int = 8, shadow_size: int = 24, pad_side: int = 14, pad_top: int = 14, pad_bottom: int = 44) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER_IVORY
	sb.border_color = Color("#FFFFFF")
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_side
	sb.content_margin_right = pad_side
	sb.content_margin_top = pad_top
	sb.content_margin_bottom = pad_bottom
	if shadow_size > 0:
		sb.shadow_color = Color(0.01, 0.01, 0.04, 0.62)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, 10.0)
	return sb


static func style_primary_button(
	btn: Button,
	radius: int = 12,
	pad_x: int = 22,
	pad_y: int = 11,
	font_size: int = 16,
	tint: Color = ACCENT_GOLD,
	dark_text: bool = true
) -> void:
	var normal := make_panel(tint, tint.lightened(0.38), radius, 1, 10, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.10), Color("#FFF4D4"), radius, 2, 14, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.16), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#32374C"), Color("#454C66"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

	var fg: Color = TEXT_DARK if dark_text else Color("#FFFFFF")
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color("#7C849E"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 11,
	pad_x: int = 16,
	pad_y: int = 9,
	font_size: int = 14,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = BG_PANEL_ALT
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 6, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.12), border_tint.lightened(0.28), radius, 1, 8, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.10), border_tint, radius, 1, 2, pad_x, pad_y)
	var disabled := make_panel(Color("#1A1E2C"), Color("#2E344A"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#646D8A"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_pill_toggle(btn: Button, active: bool, accent: Color = ACCENT_GOLD, font_size: int = 13, pad_x: int = 14, pad_y: int = 6) -> void:
	if active:
		style_primary_button(btn, 999, pad_x, pad_y, font_size, accent, accent.get_luminance() > 0.48)
	else:
		style_secondary_button(btn, 999, pad_x, pad_y, font_size, BORDER_SUBTLE, BG_CARD)


static func style_progress_bar(bar: ProgressBar, fill_color: Color = ACCENT_GOLD, bg_color: Color = Color("#10131E"), radius: int = 999, border_color: Color = BORDER_SUBTLE) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.border_color = border_color
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = fill_color.lightened(0.32)
	fill.border_width_top = 1
	fill.set_corner_radius_all(radius)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false


static func make_badge(text: String, bg: Color, fg: Color = TEXT_PRIMARY, font_size: int = 11, pad_x: int = 9, pad_y: int = 3) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", make_panel(bg, bg.lightened(0.28), 999, 1, 0, pad_x, pad_y))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", fg)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pc.add_child(lbl)
	return pc
