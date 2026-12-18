class_name UiTheme
extends RefCounted
## Original Obsidian-Bronze & Arcane-Cyan UI Theme Factory for D-Ark Knight Chronicles 3.
## Crisp vector StyleBoxFlat styling built to scale cleanly up to 4K UHD (3840x2160).

const BG_VOID := Color("#0B0911")
const BG_SIDEBAR := Color("#120F1B")
const BG_PANEL := Color("#181424")
const BG_CARD := Color("#201B2E")
const BG_CARD_ALT := Color("#2A223D")

const BORDER_SLATE := Color("#423859")
const BORDER_BRONZE := Color("#A87E45")
const BORDER_GOLD := Color("#EBBE4D")
const BORDER_CYAN := Color("#4CE0F7")
const BORDER_PURPLE := Color("#B061FA")
const BORDER_EMERALD := Color("#4AD684")
const BORDER_CRIMSON := Color("#ED555C")

const TEXT_IVORY := Color("#F7F3EB")
const TEXT_SOFT := Color("#C9C0D9")
const TEXT_MUTED := Color("#8B81A3")
const ACCENT_GOLD := Color("#FFD55E")
const ACCENT_CYAN := Color("#5EE8FA")
const ACCENT_PURPLE := Color("#C97EFF")
const ACCENT_EMERALD := Color("#56E38D")
const ACCENT_CRIMSON := Color("#F56960")


static func make_panel(
	bg_col: Color = BG_PANEL,
	border_col: Color = BORDER_SLATE,
	radius: int = 10,
	border_w: int = 1,
	shadow: int = 0,
	pad_x: int = 14,
	pad_y: int = 10
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	if shadow > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func make_label(
	txt: String,
	font_size: int = 14,
	col: Color = TEXT_IVORY,
	outline: bool = false
) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	if outline:
		lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.05, 0.94))
		lbl.add_theme_constant_override("outline_size", 4)
	return lbl


static func style_button(
	btn: Button,
	accent: Color = BORDER_GOLD,
	font_size: int = 14,
	primary: bool = false,
	radius: int = 8,
	pad_x: int = 12,
	pad_y: int = 7
) -> void:
	var normal_bg: Color = accent.darkened(0.62) if primary else Color("#1D182B")
	var hover_bg: Color = accent.darkened(0.45) if primary else Color("#29223D")
	var press_bg: Color = accent.darkened(0.72) if primary else Color("#14101F")
	var dis_bg := Color("#14111D")

	btn.add_theme_stylebox_override("normal", make_panel(normal_bg, accent if primary else BORDER_SLATE, radius, 2 if primary else 1, 0, pad_x, pad_y))
	btn.add_theme_stylebox_override("hover", make_panel(hover_bg, accent.lightened(0.18), radius, 2, 0, pad_x, pad_y))
	btn.add_theme_stylebox_override("pressed", make_panel(press_bg, accent, radius, 2, 0, pad_x, pad_y))
	btn.add_theme_stylebox_override("focus", make_panel(hover_bg, accent, radius, 2, 0, pad_x, pad_y))
	btn.add_theme_stylebox_override("disabled", make_panel(dis_bg, Color("#2D263E"), radius, 1, 0, pad_x, pad_y))

	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", TEXT_IVORY)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", TEXT_SOFT)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_progress_bar(bar: ProgressBar, fill_col: Color, radius: int = 5) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color("#100D18")
	bg.border_color = Color("#342B47")
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(radius)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(radius)
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


static func style_option_button(opt: OptionButton, accent: Color = BORDER_GOLD, font_size: int = 13) -> void:
	style_button(opt, accent, font_size, false, 8, 12, 6)
	var popup := opt.get_popup()
	if popup != null:
		popup.add_theme_stylebox_override("panel", make_panel(Color("#151120"), BORDER_SLATE, 8, 2, 6, 8, 6))
		popup.add_theme_stylebox_override("hover", make_panel(Color("#29213D"), accent, 5, 1, 0, 8, 4))
		popup.add_theme_font_size_override("font_size", font_size)
		popup.add_theme_color_override("font_color", TEXT_IVORY)
		popup.add_theme_color_override("font_hover_color", ACCENT_GOLD)
