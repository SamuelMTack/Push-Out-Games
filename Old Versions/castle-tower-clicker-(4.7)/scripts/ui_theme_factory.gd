class_name UiThemeFactory
extends RefCounted
## Royal Medieval Obsidian, Burnished Gold, Parchment Ivory & Sapphire glassmorphic UI styles.

const BG_VOID := Color("#0A0D18")
const BG_PANEL := Color(0.068, 0.086, 0.145, 0.88)
const BG_PANEL_SOLID := Color("#111726")
const BG_CARD := Color(0.102, 0.132, 0.215, 0.92)
const BG_CARD_ALT := Color(0.135, 0.172, 0.275, 0.95)

const BORDER_SUBTLE := Color("#304166")
const BORDER_GOLD := Color("#C99A3B")
const BORDER_STRONG := Color("#5370A6")

const ACCENT_GOLD := Color("#FFD44D")
const ACCENT_AMBER := Color("#FF9D38")
const ACCENT_SKY := Color("#5EDBFF")
const ACCENT_MINT := Color("#4BE89E")
const ACCENT_CRIMSON := Color("#FF5A72")
const ACCENT_VIOLET := Color("#C982FF")

const TEXT_PRIMARY := Color("#FBF6EA")
const TEXT_SECONDARY := Color("#CBD7EC")
const TEXT_MUTED := Color("#889BBD")
const TEXT_DARK := Color("#141008")


static func make_panel(
	bg: Color = BG_PANEL,
	border: Color = BORDER_SUBTLE,
	radius: int = 11,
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
		sb.shadow_color = Color(0.0, 0.01, 0.04, 0.52)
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
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


static func style_primary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 16,
	pad_y: int = 9,
	font_size: int = 14,
	tint: Color = ACCENT_GOLD,
	dark_text: bool = false
) -> void:
	var use_dark: bool = dark_text or tint.get_luminance() > 0.50
	var normal := make_panel(tint, tint.lightened(0.36), radius, 1, 9, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.11), Color("#FFFFFF"), radius, 2, 13, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.16), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#1C2336"), Color("#2E3A54"), radius, 1, 0, pad_x, pad_y)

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
	btn.add_theme_color_override("font_disabled_color", Color("#667694"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 8,
	pad_x: int = 12,
	pad_y: int = 7,
	font_size: int = 12,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = Color(0.095, 0.125, 0.21, 0.94)
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 4, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.16), border_tint.lightened(0.28), radius, 1, 6, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.14), border_tint, radius, 1, 1, pad_x, pad_y)
	var disabled := make_panel(Color(0.06, 0.08, 0.14, 0.72), Color("#23304A"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", normal)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_disabled_color", Color("#5B6E90"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_pill_toggle(
	btn: Button,
	active: bool,
	accent: Color = ACCENT_GOLD,
	font_size: int = 11,
	pad_x: int = 10,
	pad_y: int = 5
) -> void:
	var bg: Color = Color(accent.r, accent.g, accent.b, 0.24) if active else Color(0.085, 0.115, 0.19, 0.90)
	var bd: Color = accent if active else BORDER_SUBTLE
	var bw: int = 2 if active else 1
	var normal := make_panel(bg, bd, 7, bw, 4 if active else 0, pad_x, pad_y)
	var hover := make_panel(bg.lightened(0.14), accent.lightened(0.20) if active else BORDER_STRONG, 7, bw, 5, pad_x, pad_y)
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


static func make_progress_styles(fill_color: Color, bg_color: Color = Color(0.05, 0.07, 0.13, 0.92), radius: int = 6) -> Dictionary:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_color
	bg.border_color = BORDER_SUBTLE
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(maxi(1, radius - 1))
	return {"background": bg, "fill": fill}
