class_name UiTheme
extends RefCounted
## Dark-fantasy gothic ivory-gold & obsidian-crimson UI styling helpers for Crownfall RPG Chess.

const BG_VOID := Color("#0D0A14")
const BG_PANEL := Color("#161122")
const BG_CARD := Color("#1E172E")
const BG_CARD_ALT := Color("#271E3B")

const BORDER_GOLD := Color("#D9A84E")
const BORDER_BRONZE := Color("#9E7438")
const BORDER_SLATE := Color("#463A61")
const BORDER_CYAN := Color("#4BC8DE")
const BORDER_PURPLE := Color("#A861F2")
const BORDER_CRIMSON := Color("#D94860")
const BORDER_EMERALD := Color("#45C77E")

const TEXT_IVORY := Color("#F7F2E8")
const TEXT_SOFT := Color("#C9C0D6")
const TEXT_MUTED := Color("#8B809E")

const ACCENT_GOLD := Color("#FFD65E")
const ACCENT_CYAN := Color("#5EE8FA")
const ACCENT_PURPLE := Color("#DE73FF")
const ACCENT_CRIMSON := Color("#FF5C77")
const ACCENT_EMERALD := Color("#5CE698")
const ACCENT_ORANGE := Color("#FF9B4D")


static func make_panel(
	bg: Color,
	border: Color,
	radius: int = 10,
	border_w: int = 1,
	shadow: int = 0,
	pad_x: int = 12,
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
	if shadow > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
		sb.shadow_size = shadow
	return sb


static func style_button(
	btn: Button,
	accent: Color,
	font_size: int = 14,
	emphasized: bool = false,
	radius: int = 8,
	pad_x: int = 12,
	pad_y: int = 7
) -> void:
	var bg_n := accent.darkened(0.68) if emphasized else Color("#1D162B")
	var bg_h := accent.darkened(0.52) if emphasized else accent.darkened(0.65)
	var bg_p := accent.darkened(0.38)
	var bg_d := Color("#14101D")

	var n := make_panel(bg_n, accent if emphasized else accent.darkened(0.32), radius, 2 if emphasized else 1, 0, pad_x, pad_y)
	var h := make_panel(bg_h, accent.lightened(0.18), radius, 2, 4, pad_x, pad_y)
	var p := make_panel(bg_p, Color.WHITE, radius, 2, 0, pad_x, pad_y)
	var d := make_panel(bg_d, Color("#2E2640"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", TEXT_IVORY if emphasized else TEXT_SOFT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_progress_bar(bar: ProgressBar, fill_col: Color, radius: int = 5) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#0D0A15")
	bg.border_color = Color("#342A4A")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(maxi(1, radius - 1))

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


static func make_label(txt: String, font_size: int = 14, col: Color = TEXT_IVORY, outline: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	if outline:
		lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.07, 0.92))
		lbl.add_theme_constant_override("outline_size", 3)
	return lbl
