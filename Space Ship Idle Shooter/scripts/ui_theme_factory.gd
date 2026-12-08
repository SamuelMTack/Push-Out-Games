class_name UiThemeFactory
extends RefCounted
## Shared deep-space cockpit & starlight telemetry StyleBoxFlat builders.

const BG_VOID := Color("#060913")
const BG_DARK := Color("#0A0F1F")
const BG_MID := Color("#10172D")
const BG_PANEL := Color("#131C35")
const BG_PANEL_ALT := Color("#182342")
const BG_CARD := Color("#16203C")
const BG_CARD_HOVER := Color("#1F2D52")

const BORDER_SUBTLE := Color("#2B3B66")
const BORDER_STRONG := Color("#46609E")

const ACCENT_CYAN := Color("#45E3FF")
const ACCENT_GOLD := Color("#FFD15C")
const ACCENT_EMERALD := Color("#3EE6A0")
const ACCENT_CORAL := Color("#FF6B6B")
const ACCENT_ORANGE := Color("#FF9F4A")
const ACCENT_VIOLET := Color("#A98AFF")
const ACCENT_ROSE := Color("#FF68A8")
const ACCENT_MAGENTA := Color("#D46BFF")

const TEXT_PRIMARY := Color("#F4F8FF")
const TEXT_SECONDARY := Color("#C9D6F2")
const TEXT_MUTED := Color("#7E91BC")
const TEXT_DARK := Color("#08101E")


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
		sb.shadow_color = Color(0.0, 0.01, 0.05, 0.55)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, maxf(2.0, float(shadow_size) * 0.35))
	return sb


static func make_accent_card(
	bg: Color = BG_CARD,
	accent: Color = ACCENT_CYAN,
	border: Color = BORDER_SUBTLE,
	radius: int = 11,
	accent_w: int = 4,
	pad_x: int = 12,
	pad_y: int = 9
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_width_left = accent_w
	if accent_w > 1:
		sb.border_color = accent.lerp(border, 0.32)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.0, 0.01, 0.05, 0.36)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0.0, 2.0)
	return sb


static func style_primary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 18,
	pad_y: int = 9,
	font_size: int = 15,
	tint: Color = ACCENT_CYAN,
	dark_text: bool = true
) -> void:
	var normal := make_panel(tint, tint.lightened(0.35), radius, 1, 8, pad_x, pad_y)
	var hover := make_panel(tint.lightened(0.11), Color("#FFFFFF"), radius, 2, 12, pad_x, pad_y)
	var pressed := make_panel(tint.darkened(0.18), tint, radius, 1, 2, pad_x, pad_y)
	pressed.shadow_offset = Vector2(0.0, 1.0)
	var disabled := make_panel(Color("#1D2640"), Color("#2E3B5E"), radius, 1, 0, pad_x, pad_y)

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
	btn.add_theme_color_override("font_disabled_color", Color("#64769E"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_secondary_button(
	btn: Button,
	radius: int = 10,
	pad_x: int = 14,
	pad_y: int = 8,
	font_size: int = 13,
	border_tint: Color = BORDER_STRONG,
	bg_tint: Color = BG_PANEL_ALT
) -> void:
	var normal := make_panel(bg_tint, border_tint, radius, 1, 5, pad_x, pad_y)
	var hover := make_panel(bg_tint.lightened(0.14), border_tint.lightened(0.30), radius, 1, 8, pad_x, pad_y)
	var pressed := make_panel(bg_tint.darkened(0.12), border_tint, radius, 1, 2, pad_x, pad_y)
	var disabled := make_panel(Color("#12192D"), Color("#243050"), radius, 1, 0, pad_x, pad_y)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_stylebox_override("focus", hover)

	btn.add_theme_color_override("font_color", TEXT_PRIMARY)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", TEXT_SECONDARY)
	btn.add_theme_color_override("font_focus_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_disabled_color", Color("#55658A"))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_pill_toggle(
	btn: Button,
	active: bool,
	accent: Color = ACCENT_CYAN,
	font_size: int = 12,
	pad_x: int = 12,
	pad_y: int = 5
) -> void:
	if active:
		style_primary_button(btn, 999, pad_x, pad_y, font_size, accent, accent.get_luminance() > 0.45)
	else:
		style_secondary_button(btn, 999, pad_x, pad_y, font_size, BORDER_SUBTLE, BG_CARD)


static func style_progress_bar(
	bar: ProgressBar,
	fill_color: Color = ACCENT_CYAN,
	bg_color: Color = Color("#080D1B"),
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
	fill.border_color = fill_color.lightened(0.35)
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
	pc.add_theme_stylebox_override("panel", make_panel(bg, bg.lightened(0.28), 999, 1, 0, pad_x, pad_y))
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", fg)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pc.add_child(lbl)
	return pc
