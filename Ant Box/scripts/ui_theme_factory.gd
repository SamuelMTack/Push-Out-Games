class_name UiThemeFactory
extends RefCounted
## Sunlit Botanical Terrarium UI palette & StyleBox builders for Ant Box.
## Warm mahogany wood, sunlit parchment cream, honey amber, moss leaf green, and blossom coral.

const BG_WOOD_DARK := Color(0.115, 0.082, 0.058, 0.94)
const BG_WOOD_PANEL := Color(0.155, 0.110, 0.078, 0.93)
const BG_CARD := Color(0.205, 0.150, 0.106, 0.94)
const BG_CARD_HOVER := Color(0.265, 0.195, 0.138, 0.98)
const BG_PARCHMENT := Color("#F7EEDB")

const BORDER_WOOD := Color("#5C412B")
const BORDER_BRASS := Color("#C99746")
const BORDER_MOSS := Color("#6DA85C")

const ACCENT_HONEY := Color("#F4B83A")
const ACCENT_MOSS := Color("#5EB85A")
const ACCENT_BLOSSOM := Color("#F26D8A")
const ACCENT_CORAL := Color("#E85D4A")
const ACCENT_SKY := Color("#5BC4E6")
const ACCENT_BERRY := Color("#C93B62")

const TEXT_CREAM := Color("#FFF7E6")
const TEXT_WARM := Color("#DFCCB0")
const TEXT_MUTED := Color("#A89276")
const TEXT_INK := Color("#2B1B12")


static func make_panel(
	bg: Color = BG_WOOD_PANEL,
	border: Color = BORDER_WOOD,
	radius: int = 12,
	border_w: int = 2,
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
		sb.shadow_color = Color(0.04, 0.02, 0.01, 0.52)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(1.5, float(shadow_size) * 0.30))
	return sb


static func make_label(
	text_val: String,
	font_size: int = 14,
	color: Color = TEXT_CREAM,
	shadow: bool = false
) -> Label:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if shadow:
		lbl.add_theme_color_override("font_shadow_color", Color(0.06, 0.03, 0.01, 0.78))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


static func style_primary_button(
	btn: Button,
	tint: Color = ACCENT_HONEY,
	font_size: int = 14,
	radius: int = 10,
	pad_x: int = 14,
	pad_y: int = 8
) -> void:
	var use_dark: bool = tint.get_luminance() > 0.50
	var normal := make_panel(tint, tint.lightened(0.32), radius, 2, 6, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.10), Color("#FFFDF5"), radius, 2, 10, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.16), tint, radius, 2, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#30251D"), Color("#4A3A2E"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_font_size_override("font_size", font_size)

	var text_col: Color = TEXT_INK if use_dark else TEXT_CREAM
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_card_button(
	btn: Button,
	selected: bool = false,
	accent: Color = BORDER_BRASS,
	font_size: int = 12,
	radius: int = 9,
	pad_x: int = 9,
	pad_y: int = 6
) -> void:
	var bg_norm: Color = accent.darkened(0.62) if selected else BG_CARD
	bg_norm.a = 0.96
	var brd_norm: Color = accent if selected else BORDER_WOOD
	var normal := make_panel(bg_norm, brd_norm, radius, 2 if selected else 1, 4, pad_x, pad_y)
	var hover := make_panel(BG_CARD_HOVER, accent.lightened(0.18), radius, 2, 7, pad_x, pad_y)
	var pressed := make_panel(bg_norm.darkened(0.15), accent, radius, 2, 1, pad_x, pad_y)
	var disabled := make_panel(Color(0.13, 0.10, 0.08, 0.72), Color("#3B2C20"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", TEXT_CREAM)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_CREAM)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func make_bar_style(fill_col: Color, bg_col: Color = Color(0.08, 0.06, 0.04, 0.86)) -> Array[StyleBoxFlat]:
	var bg := StyleBoxFlat.new()
	bg.bg_color = bg_col
	bg.set_corner_radius_all(5)
	bg.set_border_width_all(1)
	bg.border_color = Color(0.32, 0.24, 0.17, 0.7)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(4)
	return [bg, fill]
