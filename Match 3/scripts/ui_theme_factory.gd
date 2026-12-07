class_name UiThemeFactory
extends RefCounted
## Shared twilight-rose & champagne-gold palette and StyleBoxFlat builders.

const BG_DARK := Color("#120D1D")
const BG_MID := Color("#1A1228")
const BG_PANEL := Color("#211733")
const BG_PANEL_ALT := Color("#2B1F42")
const BG_CARD := Color("#251A3A")
const BG_CARD_HOVER := Color("#32244D")
const BORDER_SUBTLE := Color("#463566")
const BORDER_STRONG := Color("#695096")

const ACCENT_ROSE := Color("#FF5C97")
const ACCENT_ROSE_HOVER := Color("#FF7EAE")
const ACCENT_ROSE_PRESS := Color("#D93D77")
const ACCENT_GOLD := Color("#F7C254")
const ACCENT_GOLD_HOVER := Color("#FFD67A")
const ACCENT_EMERALD := Color("#43D695")
const ACCENT_CORAL := Color("#FF5E6C")
const ACCENT_CYAN := Color("#4CE4F2")

const TEXT_PRIMARY := Color("#FFF7F2")
const TEXT_SECONDARY := Color("#DDD0EB")
const TEXT_MUTED := Color("#A898BD")
const TEXT_DARK := Color("#1B1026")


static func make_panel(
	bg: Color = BG_PANEL,
	border: Color = BORDER_SUBTLE,
	radius: int = 16,
	border_w: int = 1,
	shadow_size: int = 12,
	pad_x: int = 18,
	pad_y: int = 14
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
		sb.shadow_color = Color(0.03, 0.01, 0.08, 0.42)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(2.0, float(shadow_size) * 0.36))
	return sb


static func style_primary_button(
	btn: Button,
	radius: int = 13,
	pad_x: int = 24,
	pad_y: int = 12,
	font_size: int = 17,
	tint: Color = ACCENT_ROSE
) -> void:
	var normal := make_panel(tint, tint.lightened(0.35), radius, 1, 10, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.11), Color("#FFE3EE"), radius, 2, 12, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.16), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#473D59"), Color("#5D5073"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#FFF0F6"))
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#9D90B3"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_gold_button(
	btn: Button,
	radius: int = 13,
	pad_x: int = 22,
	pad_y: int = 11,
	font_size: int = 16
) -> void:
	var normal := make_panel(ACCENT_GOLD, Color("#FFE6A8"), radius, 1, 9, pad_x, pad_y)
	var hover := make_panel(ACCENT_GOLD_HOVER, Color("#FFF2CF"), radius, 2, 11, pad_x, pad_y)
	var pressed := make_panel(Color("#D49D30"), ACCENT_GOLD, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#473D59"), Color("#5D5073"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", TEXT_DARK)
	btn.add_theme_color_override("font_focus_color", TEXT_DARK)
	btn.add_theme_color_override("font_disabled_color", Color("#9D90B3"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 14,
	pad_y: int = 8,
	font_size: int = 14,
	active: bool = false,
	active_accent: Color = ACCENT_ROSE
) -> void:
	var base_bg: Color = active_accent.darkened(0.62) if active else BG_PANEL_ALT
	var base_border: Color = active_accent if active else BORDER_SUBTLE
	var normal := make_panel(base_bg, base_border, radius, 2 if active else 1, 4, pad_x, pad_y)
	var hover := make_panel(base_bg.lightened(0.10), active_accent if active else BORDER_STRONG, radius, 2 if active else 1, 6, pad_x, pad_y)
	var pressed := make_panel(base_bg.darkened(0.10), active_accent, radius, 1, 1, pad_x, pad_y)
	var disabled := make_panel(Color("#241B34"), Color("#392C52"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", active_accent.lightened(0.45) if active else TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", active_accent.lightened(0.3))
	btn.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_disabled_color", Color("#6F6185"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_danger_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 15,
	pad_y: int = 8,
	font_size: int = 14
) -> void:
	var normal := make_panel(Color("#4D1E2E"), ACCENT_CORAL, radius, 1, 4, pad_x, pad_y)
	var hover := make_panel(Color("#69263C"), Color("#FF8893"), radius, 1, 6, pad_x, pad_y)
	var pressed := make_panel(Color("#381521"), ACCENT_CORAL, radius, 1, 1, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color("#FFD9DD"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#FFB5BC"))
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func make_progress_bg(radius: int = 8, bg: Color = Color("#130C21")) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = BORDER_SUBTLE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	return sb


static func make_progress_fill(color: Color = ACCENT_ROSE, radius: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	return sb


static func make_empty_button(btn: Button) -> void:
	btn.flat = true
	var empty := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", empty)
	btn.add_theme_stylebox_override("pressed", empty)
	btn.add_theme_stylebox_override("focus", empty)
	btn.add_theme_stylebox_override("disabled", empty)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func format_points(value: int) -> String:
	var negative: bool = value < 0
	var s: String = str(absi(value))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = s[i] + out
		count += 1
	return ("-" + out) if negative else out
