class_name UiThemeFactory
extends RefCounted
## Shared color palette and StyleBoxFlat builders for a cohesive, cozy tabletop look.

const BG_DARK := Color("#121622")
const BG_PANEL := Color("#1B2132")
const BG_PANEL_ALT := Color("#232B40")
const BG_CARD := Color("#20273B")
const BG_CARD_HOVER := Color("#28314A")
const BORDER_SUBTLE := Color("#35405C")
const BORDER_STRONG := Color("#4C5B80")

const ACCENT_GOLD := Color("#F2A93B")
const ACCENT_GOLD_HOVER := Color("#FFBD59")
const ACCENT_GOLD_PRESS := Color("#D48B22")
const ACCENT_EMERALD := Color("#3CC682")
const ACCENT_EMERALD_DARK := Color("#1F4F3C")
const ACCENT_CORAL := Color("#E85D68")

const TEXT_PRIMARY := Color("#F7F3EA")
const TEXT_MUTED := Color("#A5B0C7")
const TEXT_DARK := Color("#151926")


static func make_panel(bg: Color = BG_PANEL, border: Color = BORDER_SUBTLE, radius: int = 16, border_w: int = 1, shadow_size: int = 12, pad_x: int = 20, pad_y: int = 16) -> StyleBoxFlat:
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
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0, maxf(2.0, float(shadow_size) * 0.4))
	return sb


static func style_primary_button(btn: Button, radius: int = 12, pad_x: int = 24, pad_y: int = 12, font_size: int = 18) -> void:
	var normal := make_panel(ACCENT_GOLD, Color("#FFD68A"), radius, 1, 8, pad_x, pad_y)
	var hover := make_panel(ACCENT_GOLD_HOVER, Color("#FFE4AD"), radius, 2, 10, pad_x, pad_y)
	var pressed := make_panel(ACCENT_GOLD_PRESS, ACCENT_GOLD, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0, 1)
	var disabled := make_panel(Color("#4A4F5E"), Color("#5C6275"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", TEXT_DARK)
	btn.add_theme_color_override("font_focus_color", TEXT_DARK)
	btn.add_theme_color_override("font_disabled_color", Color("#98A0B3"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(btn: Button, radius: int = 10, pad_x: int = 16, pad_y: int = 9, font_size: int = 15, active: bool = false) -> void:
	var base_bg := Color("#334163") if active else BG_PANEL_ALT
	var base_border := ACCENT_GOLD if active else BORDER_SUBTLE
	var normal := make_panel(base_bg, base_border, radius, 2 if active else 1, 4, pad_x, pad_y)
	var hover := make_panel(base_bg.lightened(0.08), ACCENT_GOLD if active else BORDER_STRONG, radius, 2 if active else 1, 6, pad_x, pad_y)
	var pressed := make_panel(base_bg.darkened(0.08), ACCENT_GOLD, radius, 1, 1, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", ACCENT_GOLD_HOVER if active else TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_pressed_color", ACCENT_GOLD)
	btn.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_danger_button(btn: Button, radius: int = 10, pad_x: int = 16, pad_y: int = 9, font_size: int = 15) -> void:
	var normal := make_panel(Color("#47212A"), ACCENT_CORAL, radius, 1, 4, pad_x, pad_y)
	var hover := make_panel(Color("#612936"), Color("#FF7D87"), radius, 1, 6, pad_x, pad_y)
	var pressed := make_panel(Color("#361820"), ACCENT_CORAL, radius, 1, 1, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_color_override("font_color", Color("#FFD5D9"))
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", Color("#FFB3BA"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func make_progress_bg(radius: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#111624")
	sb.border_color = BORDER_SUBTLE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	return sb


static func make_progress_fill(color: Color = ACCENT_GOLD, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	return sb
