class_name UiThemeFactory
extends RefCounted
## Akihabara Neon Exchange UI StyleBoxFlat & color system for Manga Exchange.

const BG_VOID := Color("#070A11")
const BG_DARK := Color("#0D1220")
const BG_MID := Color("#12192B")
const BG_PANEL := Color("#151D31")
const BG_PANEL_ALT := Color("#1C2740")
const BG_CARD := Color("#182138")
const BG_CARD_HOVER := Color("#23304F")

const BORDER_SUBTLE := Color("#2B3B5C")
const BORDER_STRONG := Color("#465F8F")

# Core Akihabara Trading Floor Palette
const ACCENT_BULL := Color("#2CE897")
const ACCENT_BEAR := Color("#FF4F6B")
const ACCENT_MAGENTA := Color("#FF3D8A")
const ACCENT_CYAN := Color("#39E5FF")
const ACCENT_GOLD := Color("#FFD24C")
const ACCENT_VIOLET := Color("#B86BFF")
const ACCENT_AMBER := Color("#FF9E44")

# Rarity colors
const RARITY_COMMON := Color("#8FA4BD")
const RARITY_UNCOMMON := Color("#38E096")
const RARITY_RARE := Color("#3CA8FF")
const RARITY_ULTRA := Color("#B96BFF")
const RARITY_FOIL := Color("#FFD24C")
const RARITY_GRAIL := Color("#FF4785")

const TEXT_PRIMARY := Color("#F4F7FF")
const TEXT_SECONDARY := Color("#C2D0E8")
const TEXT_MUTED := Color("#7D91B2")
const TEXT_DARK := Color("#0A101A")


static func make_panel(
	bg: Color = BG_PANEL,
	border: Color = BORDER_SUBTLE,
	radius: int = 12,
	border_w: int = 1,
	shadow_size: int = 10,
	pad_x: int = 12,
	pad_y: int = 9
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
		sb.shadow_color = Color(0.01, 0.02, 0.05, 0.55)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(2.0, float(shadow_size) * 0.30))
	return sb


static func make_accent_card(
	bg: Color = BG_CARD,
	accent: Color = ACCENT_CYAN,
	border: Color = BORDER_SUBTLE,
	radius: int = 11,
	accent_w: int = 4,
	pad_x: int = 11,
	pad_y: int = 8
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = accent.lerp(border, 0.36) if accent_w > 1 else border
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_width_left = accent_w
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.01, 0.02, 0.05, 0.38)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0.0, 2.0)
	return sb


static func style_primary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 16,
	pad_y: int = 8,
	font_size: int = 14,
	tint: Color = ACCENT_BULL,
	dark_text: bool = true
) -> void:
	var normal := make_panel(tint, tint.lightened(0.32), radius, 1, 8, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.11), Color("#FFFFFF"), radius, 2, 12, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.18), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#1A2233"), Color("#2E3B52"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

	var fg: Color = TEXT_DARK if dark_text else Color("#FFFFFF")
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	btn.add_theme_color_override("font_focus_color", fg)
	btn.add_theme_color_override("font_disabled_color", Color("#5E708E"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 12,
	pad_y: int = 7,
	font_size: int = 12,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = BG_PANEL_ALT
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 5, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.14), border_tint.lightened(0.28), radius, 1, 8, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.12), border_tint, radius, 1, 2, pad_x, pad_y)
	var disabled := make_panel(Color("#121826"), Color("#263249"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#566785"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_pill_toggle(
	btn: Button,
	active: bool,
	accent: Color = ACCENT_CYAN,
	font_size: int = 11,
	pad_x: int = 11,
	pad_y: int = 4
) -> void:
	if active:
		style_primary_button(btn, 999, pad_x, pad_y, font_size, accent, accent.get_luminance() > 0.44)
	else:
		style_secondary_button(btn, 999, pad_x, pad_y, font_size, BORDER_SUBTLE, BG_CARD)


static func style_progress_bar(
	bar: ProgressBar,
	fill_color: Color = ACCENT_BULL,
	bg_color: Color = Color("#0A0E18"),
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
	fill.border_color = fill_color.lightened(0.32)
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
	pad_x: int = 7,
	pad_y: int = 2
) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", make_panel(bg, bg.lightened(0.26), 999, 1, 0, pad_x, pad_y))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", fg)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pc.add_child(lbl)
	return pc
