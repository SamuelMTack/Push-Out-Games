class_name UiThemeFactory
extends RefCounted
## Kinetic Anime-Duelist Neon Obsidian UI palette & reusable StyleBox builders.
## Color grammar matches Osu!-style combat spots:
##   Attack  = Blazing Crimson / Coral   (#FF4D6D)
##   Block   = Electric Aegis Cyan       (#38E8FF)
##   Counter = Radiant Riposte Gold      (#FFD54F)
##   Arcane  = Neon Violet               (#B87AFF)

const BG_VOID := Color("#070912")
const BG_PANEL := Color(0.055, 0.068, 0.125, 0.88)
const BG_PANEL_SOLID := Color("#0E1222")
const BG_CARD := Color(0.090, 0.112, 0.195, 0.92)
const BG_CARD_HOVER := Color(0.132, 0.165, 0.280, 0.96)

const BORDER_SUBTLE := Color("#2B385C")
const BORDER_STRONG := Color("#4D66A3")
const BORDER_GOLD := Color("#D8A63C")

const ACCENT_ATTACK := Color("#FF4D6D")
const ACCENT_ORANGE := Color("#FF8A3D")
const ACCENT_BLOCK := Color("#38E8FF")
const ACCENT_COUNTER := Color("#FFD54F")
const ACCENT_VIOLET := Color("#B87AFF")
const ACCENT_MINT := Color("#4AE8A0")
const ACCENT_CRIMSON := Color("#FF3B5C")

const TEXT_PRIMARY := Color("#F7F9FF")
const TEXT_SECONDARY := Color("#C5D2EE")
const TEXT_MUTED := Color("#7E91B8")
const TEXT_DARK := Color("#0E0C14")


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
		sb.shadow_color = Color(0.0, 0.0, 0.03, 0.56)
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
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


static func style_primary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 16,
	pad_y: int = 9,
	font_size: int = 14,
	tint: Color = ACCENT_ATTACK,
	dark_text: bool = false
) -> void:
	var use_dark: bool = dark_text or tint.get_luminance() > 0.54
	var normal := make_panel(tint, tint.lightened(0.38), radius, 1, 10, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.11), Color("#FFFFFF"), radius, 2, 14, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.18), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#1A2033"), Color("#2B3650"), radius, 1, 0, pad_x, pad_y)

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
	btn.add_theme_color_override("font_disabled_color", Color("#667696"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 9,
	pad_x: int = 12,
	pad_y: int = 7,
	font_size: int = 12,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = Color(0.088, 0.112, 0.195, 0.94)
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 4, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.16), border_tint.lightened(0.30), radius, 1, 7, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.16), border_tint, radius, 1, 1, pad_x, pad_y)
	var disabled := make_panel(Color(0.06, 0.075, 0.13, 0.72), Color("#23304A"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", normal)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_disabled_color", Color("#5B6B8A"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func make_bar_fill(col: Color, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(radius)
	return sb


static func make_bar_bg(col: Color = Color(0.04, 0.055, 0.10, 0.90), border: Color = BORDER_SUBTLE, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	return sb
