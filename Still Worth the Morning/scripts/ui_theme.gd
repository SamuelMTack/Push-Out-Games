class_name UiTheme
extends RefCounted
## Warm Kintsugi Storybook & Sunlit Parchment UI styling helpers
## for Still Worth the Morning.

const COL_BG_DEEP := Color(0.09, 0.08, 0.11, 0.94)
const COL_PANEL := Color(0.12, 0.10, 0.13, 0.90)
const COL_PANEL_SOFT := Color(0.15, 0.13, 0.16, 0.86)
const COL_PANEL_LIGHT := Color(0.20, 0.16, 0.19, 0.92)

const COL_GOLD := Color(0.95, 0.78, 0.42, 1.0)
const COL_GOLD_SOFT := Color(0.86, 0.70, 0.40, 0.65)
const COL_AMBER := Color(0.96, 0.66, 0.34, 1.0)
const COL_CREAM := Color(0.98, 0.95, 0.89, 1.0)
const COL_MUTED := Color(0.78, 0.74, 0.68, 1.0)
const COL_ROSE := Color(0.94, 0.58, 0.58, 1.0)
const COL_TEAL := Color(0.48, 0.82, 0.80, 1.0)
const COL_SAGE := Color(0.62, 0.84, 0.58, 1.0)

const SHIMMER_SHADER_PATH := "res://shaders/gold_shimmer.gdshader"


static func make_box(
	bg: Color,
	border: Color,
	radius: int = 12,
	border_w: int = 2,
	pad_x: int = 16,
	pad_y: int = 12,
	shadow: int = 8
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
		sb.shadow_color = Color(0.02, 0.01, 0.03, 0.48)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 4)
	return sb


static func style_button(
	btn: Button,
	accent: Color = COL_GOLD,
	primary: bool = false,
	font_size: int = 17,
	radius: int = 10
) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", font_size)

	var bg_norm: Color = Color(accent.r * 0.28, accent.g * 0.24, accent.b * 0.18, 0.95) if primary else Color(0.16, 0.13, 0.17, 0.90)
	var bg_hov: Color = Color(accent.r * 0.42, accent.g * 0.35, accent.b * 0.24, 0.98) if primary else Color(0.24, 0.19, 0.23, 0.96)
	var bg_prs: Color = Color(accent.r * 0.22, accent.g * 0.18, accent.b * 0.12, 0.98) if primary else Color(0.12, 0.10, 0.13, 0.96)
	var bg_dis: Color = Color(0.11, 0.10, 0.12, 0.55)

	var border_norm: Color = accent if primary else Color(accent.r, accent.g, accent.b, 0.45)
	var border_hov: Color = accent.lightened(0.20)
	var border_dis: Color = Color(0.45, 0.42, 0.40, 0.28)

	btn.add_theme_stylebox_override("normal", make_box(bg_norm, border_norm, radius, 2 if primary else 1, 18, 10, 6 if primary else 3))
	btn.add_theme_stylebox_override("hover", make_box(bg_hov, border_hov, radius, 2, 18, 10, 8))
	btn.add_theme_stylebox_override("pressed", make_box(bg_prs, accent, radius, 2, 18, 10, 2))
	btn.add_theme_stylebox_override("disabled", make_box(bg_dis, border_dis, radius, 1, 18, 10, 0))

	btn.add_theme_color_override("font_color", COL_CREAM)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.92))
	btn.add_theme_color_override("font_pressed_color", accent.lightened(0.25))
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.50, 0.7))

	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled:
			SfxPlayer.play("ui_hover", 0.04, 0.65)
	)


static func attach_gold_shimmer(ctrl: Control, alpha: float = 0.28) -> void:
	ctrl.clip_contents = true
	var sh: Shader = load(SHIMMER_SHADER_PATH)
	if sh == null:
		return
	var overlay := ColorRect.new()
	overlay.name = "GoldShimmerOverlay"
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("sheen_color", Color(1.0, 0.92, 0.68, alpha))
	mat.set_shader_parameter("speed", 0.42)
	overlay.material = mat
	ctrl.add_child(overlay)


static func make_label(text: String, size: int = 16, col: Color = COL_CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = align
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_shadow_color", Color(0.02, 0.01, 0.03, 0.65))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	return lbl


static func make_divider(col: Color = COL_GOLD_SOFT, height: int = 2) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(0, height)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r
