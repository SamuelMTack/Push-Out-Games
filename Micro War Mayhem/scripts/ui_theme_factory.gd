class_name UiThemeFactory
extends RefCounted
## Company of Heroes inspired olive-steel, brass-gold, cobalt & crimson UI style factory.

const BG_VOID := Color("#0B0E11")
const BG_DARK := Color("#12171B")
const BG_MID := Color("#181F25")
const BG_PANEL := Color("#1C242B")
const BG_PANEL_ALT := Color("#242E37")
const BG_CARD := Color("#202932")
const BG_CARD_HOVER := Color("#2B3742")

const BORDER_SUBTLE := Color("#35434F")
const BORDER_STRONG := Color("#516475")

# Military Semantic Accents
const ALLIED_BLUE := Color("#45A8FF")
const ALLIED_DARK := Color("#15304A")
const AXIS_RED := Color("#FF5757")
const AXIS_DARK := Color("#45181C")
const BRASS_GOLD := Color("#E8C153")
const OLIVE_GREEN := Color("#6DA34D")
const COVER_GREEN := Color("#3CE389")
const COVER_YELLOW := Color("#FFC845")
const SUPPRESS_AMBER := Color("#FF9A3C")
const BLAST_ORANGE := Color("#FF6B35")
const MEDIC_MINT := Color("#42F0B5")

const TEXT_PRIMARY := Color("#F2F5F7")
const TEXT_SECONDARY := Color("#C0CBD4")
const TEXT_MUTED := Color("#7E8F9E")
const TEXT_DARK := Color("#0D1216")


static func make_panel(
	bg: Color = BG_PANEL,
	border: Color = BORDER_SUBTLE,
	radius: int = 8,
	border_w: int = 1,
	shadow_size: int = 8,
	pad_x: int = 10,
	pad_y: int = 7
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
		sb.shadow_color = Color(0.01, 0.02, 0.03, 0.52)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(2.0, float(shadow_size) * 0.28))
	return sb


static func make_accent_card(
	bg: Color = BG_CARD,
	accent: Color = BRASS_GOLD,
	border: Color = BORDER_SUBTLE,
	radius: int = 8,
	accent_w: int = 4,
	pad_x: int = 10,
	pad_y: int = 7
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = accent.lerp(border, 0.42) if accent_w > 1 else border
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_width_left = accent_w
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.01, 0.02, 0.03, 0.36)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0.0, 2.0)
	return sb


static func style_primary_button(
	btn: Button,
	radius: int = 8,
	pad_x: int = 14,
	pad_y: int = 8,
	font_size: int = 13,
	tint: Color = BRASS_GOLD,
	dark_text: bool = true
) -> void:
	var normal := make_panel(tint, tint.lightened(0.28), radius, 1, 7, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.11), Color("#FFFFFF"), radius, 2, 10, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.16), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#1C2228"), Color("#2E3842"), radius, 1, 0, pad_x, pad_y)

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
	btn.add_theme_color_override("font_disabled_color", Color("#5B6A78"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 8,
	pad_x: int = 10,
	pad_y: int = 6,
	font_size: int = 12,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = BG_PANEL_ALT
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 4, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.14), border_tint.lightened(0.26), radius, 1, 7, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.12), border_tint, radius, 1, 2, pad_x, pad_y)
	var disabled := make_panel(Color("#14191E"), Color("#27313A"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#566471"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_pill_toggle(
	btn: Button,
	active: bool,
	accent: Color = BRASS_GOLD,
	font_size: int = 11,
	pad_x: int = 10,
	pad_y: int = 4
) -> void:
	if active:
		style_primary_button(btn, 999, pad_x, pad_y, font_size, accent, accent.get_luminance() > 0.44)
	else:
		style_secondary_button(btn, 999, pad_x, pad_y, font_size, BORDER_SUBTLE, BG_CARD)


static func style_progress_bar(
	bar: ProgressBar,
	fill_color: Color = ALLIED_BLUE,
	bg_color: Color = Color("#0C1014"),
	radius: int = 6,
	border_color: Color = BORDER_SUBTLE
) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.border_color = border_color
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = fill_color.lightened(0.28)
	fill.border_width_top = 1
	fill.set_corner_radius_all(radius)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false


static func make_badge(
	text: String,
	bg: Color,
	fg: Color = TEXT_PRIMARY,
	font_size: int = 10,
	pad_x: int = 7,
	pad_y: int = 2
) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", make_panel(bg, bg.lightened(0.24), 999, 1, 0, pad_x, pad_y))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", fg)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pc.add_child(lbl)
	return pc
