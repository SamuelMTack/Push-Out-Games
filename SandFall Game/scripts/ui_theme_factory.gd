class_name UiThemeFactory
extends RefCounted
## Obsidian Alchemist Workshop glassmorphic theme helpers for SandFall.

const BG_VOID := Color("#050811")
const BG_DARK := Color("#0A0F1E")
const BG_PANEL := Color(0.055, 0.082, 0.155, 0.90)
const BG_PANEL_SOLID := Color("#0E1529")
const BG_PANEL_ALT := Color("#141E38")
const BG_CARD := Color("#121B33")
const BG_CARD_HOVER := Color("#1A284A")

const BORDER_SUBTLE := Color("#253559")
const BORDER_STRONG := Color("#3E5B96")

const ACCENT_GOLD := Color("#F5BE42")
const ACCENT_CYAN := Color("#38E8FF")
const ACCENT_EMERALD := Color("#3CE89A")
const ACCENT_ROSE := Color("#FF5CA8")
const ACCENT_VIOLET := Color("#B178FF")
const ACCENT_ORANGE := Color("#FF7E36")
const ACCENT_CORAL := Color("#FF5263")
const ACCENT_LIME := Color("#7EF23D")

const TEXT_PRIMARY := Color("#F5F8FF")
const TEXT_SECONDARY := Color("#C7D5F0")
const TEXT_MUTED := Color("#7F95C2")
const TEXT_DARK := Color("#070D1B")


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
		sb.shadow_color = Color(0.0, 0.01, 0.04, 0.50)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(1.5, float(shadow_size) * 0.28))
	return sb


static func style_primary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 18,
	pad_y: int = 9,
	font_size: int = 14,
	tint: Color = ACCENT_GOLD,
	dark_text: bool = false
) -> void:
	var use_dark: bool = dark_text or tint.get_luminance() > 0.54
	var normal := make_panel(tint, tint.lightened(0.36), radius, 1, 10, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.12), Color("#FFFFFF"), radius, 2, 14, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.16), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#19223B"), Color("#2B3B61"), radius, 1, 0, pad_x, pad_y)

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
	btn.add_theme_color_override("font_disabled_color", Color("#60739E"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 8,
	pad_x: int = 11,
	pad_y: int = 6,
	font_size: int = 12,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = Color(0.085, 0.125, 0.24, 0.92)
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 4, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.16), border_tint.lightened(0.32), radius, 1, 6, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.14), border_tint, radius, 1, 1, pad_x, pad_y)
	var disabled := make_panel(Color(0.06, 0.09, 0.17, 0.7), Color("#202E4F"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", normal)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_disabled_color", Color("#51638C"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_pill_toggle(
	btn: Button,
	active: bool,
	accent: Color = ACCENT_CYAN,
	font_size: int = 11,
	pad_x: int = 9,
	pad_y: int = 4
) -> void:
	var bg: Color = Color(accent.r, accent.g, accent.b, 0.22) if active else Color(0.075, 0.11, 0.21, 0.85)
	var bd: Color = accent if active else BORDER_SUBTLE
	var bw: int = 2 if active else 1
	var normal := make_panel(bg, bd, 7, bw, 4 if active else 0, pad_x, pad_y)
	var hover := make_panel(bg.lightened(0.12), accent.lightened(0.20) if active else BORDER_STRONG, 7, bw, 5, pad_x, pad_y)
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


static func style_element_chip(btn: Button, swatch: Color, selected: bool) -> void:
	var lum: float = swatch.get_luminance()
	var accent: Color = swatch.lightened(0.28) if lum < 0.22 else swatch
	var bg_norm := Color(accent.r, accent.g, accent.b, 0.24) if selected else Color(0.078, 0.112, 0.215, 0.94)
	var bg_hov := Color(accent.r, accent.g, accent.b, 0.30) if selected else Color(0.115, 0.165, 0.30, 0.98)

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_norm
	normal.set_border_width_all(2 if selected else 1)
	normal.border_width_left = 5
	normal.border_color = accent if selected else BORDER_SUBTLE
	normal.set_corner_radius_all(7)
	normal.content_margin_left = 9
	normal.content_margin_right = 6
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5
	if selected:
		normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.35)
		normal.shadow_size = 7
		normal.shadow_offset = Vector2.ZERO

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_hov
	hover.border_color = accent.lightened(0.20)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", normal)
	btn.add_theme_stylebox_override("focus", normal)
	btn.add_theme_color_override("font_color", Color("#FFFFFF") if selected else TEXT_SECONDARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF") if selected else TEXT_SECONDARY)
	btn.add_theme_font_size_override("font_size", 11)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func make_swatch_icon(swatch: Color, glow: Color, size_px: int = 12) -> ImageTexture:
	var img: Image = Image.create_empty(size_px, size_px, false, Image.FORMAT_RGBA8)
	var cx: float = float(size_px - 1) * 0.5
	var rad: float = float(size_px) * 0.44
	var has_glow: bool = glow.a > 0.25
	for y in range(size_px):
		for x in range(size_px):
			var d: float = Vector2(float(x) - cx, float(y) - cx).length()
			if d <= rad - 0.6:
				var hi: float = clampf(1.0 - (float(x) + float(y)) / (float(size_px) * 1.4), 0.0, 1.0)
				var c: Color = swatch.lightened(hi * 0.28)
				c.a = 1.0
				img.set_pixel(x, y, c)
			elif d <= rad + 0.4:
				var edge: Color = swatch.lightened(0.45) if has_glow else swatch.darkened(0.35)
				edge.a = 0.92
				img.set_pixel(x, y, edge)
			elif has_glow and d <= rad + 1.8:
				img.set_pixel(x, y, Color(glow.r, glow.g, glow.b, 0.35))
	return ImageTexture.create_from_image(img)


static func format_int(val: int) -> String:
	var s: String = str(absi(val))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if val < 0 else out
