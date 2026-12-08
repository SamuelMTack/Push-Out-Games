class_name UiThemeFactory
extends RefCounted
## Shared tactical-arcade glassmorphic StyleBoxFlat & button styling helpers for Shatter Sector.

const BG_VOID := Color("#05070E")
const BG_DARK := Color("#0A0E1A")
const BG_PANEL := Color(0.055, 0.075, 0.135, 0.88)
const BG_PANEL_SOLID := Color("#0E1424")
const BG_PANEL_ALT := Color("#161F36")
const BG_CARD := Color("#12192E")
const BG_CARD_HOVER := Color("#1B2644")

const BORDER_SUBTLE := Color("#2A3960")
const BORDER_STRONG := Color("#4B64A6")

const ACCENT_ORANGE := Color("#FF8E2B")
const ACCENT_CRIMSON := Color("#FF3B5C")
const ACCENT_CYAN := Color("#3CE8FF")
const ACCENT_LIME := Color("#42F58D")
const ACCENT_GOLD := Color("#FFD24A")
const ACCENT_VIOLET := Color("#B57CFF")
const ACCENT_PINK := Color("#FF4DA6")

const TEXT_PRIMARY := Color("#F5F8FF")
const TEXT_SECONDARY := Color("#C5D2F0")
const TEXT_MUTED := Color("#7E91BD")
const TEXT_DARK := Color("#070B14")


static func make_panel(
	bg: Color = BG_PANEL,
	border: Color = BORDER_SUBTLE,
	radius: int = 12,
	border_w: int = 1,
	shadow_size: int = 10,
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
	if shadow_size > 0:
		sb.shadow_color = Color(0.0, 0.01, 0.04, 0.58)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(2.0, float(shadow_size) * 0.30))
	return sb


static func style_primary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 20,
	pad_y: int = 10,
	font_size: int = 15,
	tint: Color = ACCENT_ORANGE,
	dark_text: bool = false
) -> void:
	var use_dark: bool = dark_text or tint.get_luminance() > 0.56
	var normal := make_panel(tint, tint.lightened(0.36), radius, 1, 10, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.12), Color("#FFFFFF"), radius, 2, 14, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.18), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#1A2136"), Color("#2C3858"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

	var fg: Color = TEXT_DARK if use_dark else Color("#FFFFFF")
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color("#607096"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 9,
	pad_x: int = 14,
	pad_y: int = 8,
	font_size: int = 13,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = Color(0.085, 0.115, 0.215, 0.92)
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 6, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.16), border_tint.lightened(0.34), radius, 1, 9, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.14), border_tint, radius, 1, 2, pad_x, pad_y)
	var disabled := make_panel(Color("#111626"), Color("#222D4C"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#56668C"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_pill_toggle(
	btn: Button,
	active: bool,
	accent: Color = ACCENT_CYAN,
	font_size: int = 11,
	pad_x: int = 12,
	pad_y: int = 5
) -> void:
	if active:
		style_primary_button(btn, 999, pad_x, pad_y, font_size, accent, accent.get_luminance() > 0.48)
	else:
		style_secondary_button(btn, 999, pad_x, pad_y, font_size, BORDER_SUBTLE, Color(0.08, 0.11, 0.20, 0.88))


static func style_progress_bar(
	bar: ProgressBar,
	fill_color: Color = ACCENT_CYAN,
	bg_color: Color = Color(0.03, 0.045, 0.09, 0.92),
	radius: int = 999,
	border_color: Color = BORDER_SUBTLE
) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.border_color = border_color
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = fill_color.lightened(0.38)
	fill.border_width_top = 1
	fill.set_corner_radius_all(radius)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


static func make_label(text: String, size: int = 14, color: Color = TEXT_PRIMARY, bold: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	if bold:
		lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.55))
		lbl.add_theme_constant_override("outline_size", 1)
	return lbl
