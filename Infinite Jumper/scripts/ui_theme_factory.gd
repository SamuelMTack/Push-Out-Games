class_name UiThemeFactory
extends RefCounted
## Shared sky-arcade glassmorphic StyleBoxFlat, buttons, badges & formatting helpers.

const BG_VOID := Color("#060B18")
const BG_DARK := Color("#0B1328")
const BG_PANEL := Color(0.055, 0.09, 0.19, 0.86)
const BG_PANEL_SOLID := Color("#101A34")
const BG_PANEL_ALT := Color("#162347")
const BG_CARD := Color("#131F3D")
const BG_CARD_HOVER := Color("#1C2E59")

const BORDER_SUBTLE := Color("#2B4173")
const BORDER_STRONG := Color("#4D72BD")

const ACCENT_CYAN := Color("#3CE8FF")
const ACCENT_EMERALD := Color("#3CF2A8")
const ACCENT_GOLD := Color("#FFD447")
const ACCENT_PINK := Color("#FF5CA8")
const ACCENT_VIOLET := Color("#B178FF")
const ACCENT_CORAL := Color("#FF5B6B")
const ACCENT_ORANGE := Color("#FF9442")

const TEXT_PRIMARY := Color("#F7FAFF")
const TEXT_SECONDARY := Color("#CBD9F7")
const TEXT_MUTED := Color("#88A0CF")
const TEXT_DARK := Color("#071020")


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
		sb.shadow_color = Color(0.0, 0.015, 0.06, 0.52)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(2.0, float(shadow_size) * 0.30))
	return sb


static func style_primary_button(
	btn: Button,
	radius: int = 11,
	pad_x: int = 20,
	pad_y: int = 10,
	font_size: int = 15,
	tint: Color = ACCENT_CYAN,
	dark_text: bool = false
) -> void:
	var use_dark: bool = dark_text or tint.get_luminance() > 0.56
	var normal := make_panel(tint, tint.lightened(0.36), radius, 1, 10, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.12), Color("#FFFFFF"), radius, 2, 14, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.16), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#1A2440"), Color("#2E3F66"), radius, 1, 0, pad_x, pad_y)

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
	btn.add_theme_color_override("font_disabled_color", Color("#6579A6"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 14,
	pad_y: int = 8,
	font_size: int = 13,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = Color(0.085, 0.135, 0.27, 0.92)
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 6, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.15), border_tint.lightened(0.32), radius, 1, 9, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.14), border_tint, radius, 1, 2, pad_x, pad_y)
	var disabled := make_panel(Color("#121A30"), Color("#243357"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#596B94"))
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
		style_primary_button(btn, 999, pad_x, pad_y, font_size, accent, accent.get_luminance() > 0.50)
	else:
		style_secondary_button(btn, 999, pad_x, pad_y, font_size, BORDER_SUBTLE, Color(0.075, 0.115, 0.23, 0.88))


static func style_progress_bar(
	bar: ProgressBar,
	fill_color: Color = ACCENT_CYAN,
	bg_color: Color = Color(0.03, 0.06, 0.13, 0.90),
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
	bar.show_percentage = false


static func make_badge(
	text: String,
	bg: Color,
	fg: Color = TEXT_PRIMARY,
	font_size: int = 10,
	pad_x: int = 8,
	pad_y: int = 2
) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", make_panel(bg, bg.lightened(0.30), 999, 1, 0, pad_x, pad_y))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", fg)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pc.add_child(lbl)
	return pc


static func format_int(val: int) -> String:
	var neg: bool = val < 0
	var s: String = str(absi(val))
	var out: String = ""
	var n: int = s.length()
	for i in range(n):
		if i > 0 and (n - i) % 3 == 0:
			out += ","
		out += s.substr(i, 1)
	return ("-" + out) if neg else out


static func get_rarity_color(rarity: String) -> Color:
	match rarity.to_upper():
		"LEGENDARY":
			return ACCENT_PINK
		"EPIC":
			return ACCENT_VIOLET
		"RARE":
			return ACCENT_GOLD
		_:
			return ACCENT_EMERALD
