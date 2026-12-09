class_name UiThemeFactory
extends RefCounted
## Sleek bathroom-arcade glassmorphic dark-slate, porcelain-aqua & golden-amber theme helpers.

const BG_VOID := Color("#08101A")
const BG_DARK := Color("#0C1826")
const BG_PANEL := Color(0.055, 0.102, 0.165, 0.92)
const BG_PANEL_SOLID := Color("#0F1D2E")
const BG_PANEL_ALT := Color("#16283E")
const BG_CARD := Color("#132338")
const BG_CARD_HOVER := Color("#1B314D")

const BORDER_SUBTLE := Color("#274466")
const BORDER_STRONG := Color("#4271A3")

const ACCENT_GOLD := Color("#FFD43B")
const ACCENT_AMBER := Color("#FFA928")
const ACCENT_AQUA := Color("#38E4FF")
const ACCENT_MINT := Color("#39E69B")
const ACCENT_CORAL := Color("#FF5A6E")
const ACCENT_VIOLET := Color("#B87AFF")
const ACCENT_LIME := Color("#88F542")
const ACCENT_PORCELAIN := Color("#EEF6FC")

const TEXT_PRIMARY := Color("#F4F9FF")
const TEXT_SECONDARY := Color("#C2D8EE")
const TEXT_MUTED := Color("#7E9EC0")
const TEXT_DARK := Color("#09131F")


static func make_panel(
	bg: Color = BG_PANEL,
	border: Color = BORDER_SUBTLE,
	radius: int = 10,
	border_w: int = 1,
	shadow_size: int = 8,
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
		sb.shadow_color = Color(0.0, 0.02, 0.05, 0.48)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(1.5, float(shadow_size) * 0.28))
	return sb


static func make_label(
	text_val: String,
	font_size: int = 14,
	color: Color = TEXT_PRIMARY,
	shadow: bool = false
) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if shadow:
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


static func style_primary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 18,
	pad_y: int = 10,
	font_size: int = 14,
	tint: Color = ACCENT_GOLD,
	dark_text: bool = false
) -> void:
	var use_dark: bool = dark_text or tint.get_luminance() > 0.52
	var normal := make_panel(tint, tint.lightened(0.36), radius, 1, 10, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.11), Color("#FFFFFF"), radius, 2, 14, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.16), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#1A293D"), Color("#2B415E"), radius, 1, 0, pad_x, pad_y)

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
	btn.add_theme_color_override("font_disabled_color", Color("#607B9C"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 8,
	pad_x: int = 12,
	pad_y: int = 7,
	font_size: int = 12,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = Color(0.085, 0.145, 0.23, 0.94)
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 4, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.15), border_tint.lightened(0.30), radius, 1, 6, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.14), border_tint, radius, 1, 1, pad_x, pad_y)
	var disabled := make_panel(Color(0.06, 0.10, 0.16, 0.72), Color("#1E334D"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", normal)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_disabled_color", Color("#516E8E"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_pill_toggle(
	btn: Button,
	active: bool,
	accent: Color = ACCENT_AQUA,
	font_size: int = 11,
	pad_x: int = 10,
	pad_y: int = 5
) -> void:
	var bg: Color = Color(accent.r, accent.g, accent.b, 0.24) if active else Color(0.075, 0.13, 0.21, 0.88)
	var bd: Color = accent if active else BORDER_SUBTLE
	var bw: int = 2 if active else 1
	var normal := make_panel(bg, bd, 7, bw, 4 if active else 0, pad_x, pad_y)
	var hover := make_panel(bg.lightened(0.12), accent.lightened(0.22) if active else BORDER_STRONG, 7, bw, 5, pad_x, pad_y)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", normal)
	btn.add_theme_stylebox_override("focus", normal)
	var fc: Color = Color("#FFFFFF") if active else TEXT_SECONDARY
	btn.add_theme_color_override("font_color", fc)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", fc)
	btn.add_theme_color_override("font_focus_color", fc)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func make_progress_styles(fill_color: Color, bg_color: Color = Color(0.05, 0.09, 0.15, 0.92), radius: int = 6) -> Dictionary:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.border_color = BORDER_SUBTLE
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(maxi(1, radius - 1))
	return {"background": bg, "fill": fill}


static func style_line_edit(le: LineEdit) -> void:
	var normal := make_panel(Color(0.06, 0.11, 0.18, 0.95), BORDER_SUBTLE, 8, 1, 0, 10, 6)
	var focus := make_panel(Color(0.08, 0.14, 0.23, 0.98), ACCENT_AQUA, 8, 2, 4, 10, 6)
	le.add_theme_stylebox_override("normal", normal)
	le.add_theme_stylebox_override("focus", focus)
	le.add_theme_color_override("font_color", TEXT_PRIMARY)
	le.add_theme_color_override("font_placeholder_color", TEXT_MUTED)
	le.add_theme_font_size_override("font_size", 13)
