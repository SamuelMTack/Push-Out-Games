class_name CharacterCard
extends Control
## Ornate Kintsugi Storybook Character Portrait Actor for the VN Stage.
## Smoothly animates entrance, exit, speaking spotlight, gentle breathing,
## and expression mood badges without any harsh cutout edges.

var char_id: String = ""
var expression: String = "warm"
var is_speaking: bool = false
var target_visible: bool = false

var _card_panel: PanelContainer
var _portrait_rect: TextureRect
var _badge_panel: PanelContainer
var _badge_lbl: Label
var _name_strip: Label
var _glow_rect: ColorRect

var _alpha_val: float = 0.0
var _scale_val: float = 0.94
var _bob_phase: float = 0.0
var _hop_timer: float = 0.0
var _accent_col: Color = UiTheme.COL_GOLD


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(276, 378)
	_bob_phase = randf_range(0.0, TAU)
	_build_ui()
	modulate.a = 0.0
	visible = false


func _build_ui() -> void:
	_glow_rect = ColorRect.new()
	_glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glow_rect.offset_left = -8
	_glow_rect.offset_right = 8
	_glow_rect.offset_top = -8
	_glow_rect.offset_bottom = 8
	_glow_rect.color = Color(0.98, 0.82, 0.46, 0.0)
	add_child(_glow_rect)

	_card_panel = PanelContainer.new()
	_card_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card_panel.clip_contents = true
	_card_panel.add_theme_stylebox_override("panel", _make_frame_style(UiTheme.COL_GOLD, false))
	add_child(_card_panel)

	var inner := Control.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.clip_contents = true
	_card_panel.add_child(inner)

	_portrait_rect = TextureRect.new()
	_portrait_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	inner.add_child(_portrait_rect)

	# Soft bottom gradient bar inside the portrait card for legible mood tag & name
	var bottom_bar := PanelContainer.new()
	bottom_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_bar.offset_top = -44
	bottom_bar.offset_bottom = 0
	var bar_sb := StyleBoxFlat.new()
	bar_sb.bg_color = Color(0.08, 0.07, 0.10, 0.82)
	bar_sb.border_color = Color(0.95, 0.78, 0.42, 0.35)
	bar_sb.border_width_top = 1
	bar_sb.content_margin_left = 12
	bar_sb.content_margin_right = 12
	bar_sb.content_margin_top = 6
	bar_sb.content_margin_bottom = 6
	bottom_bar.add_theme_stylebox_override("panel", bar_sb)
	inner.add_child(bottom_bar)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_bar.add_child(hbox)

	_name_strip = UiTheme.make_label("", 15, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
	_name_strip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(_name_strip)

	_badge_panel = PanelContainer.new()
	_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.18, 0.15, 0.20, 0.92), UiTheme.COL_GOLD_SOFT, 10, 1, 8, 2, 0))
	hbox.add_child(_badge_panel)

	_badge_lbl = UiTheme.make_label("☀ Warm", 12, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_badge_panel.add_child(_badge_lbl)


func _make_frame_style(border_col: Color, lit: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.08, 0.12, 0.96)
	sb.border_color = border_col if lit else Color(border_col.r, border_col.g, border_col.b, 0.45)
	sb.set_border_width_all(3 if lit else 2)
	sb.corner_radius_top_left = 26
	sb.corner_radius_top_right = 26
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	sb.shadow_color = Color(border_col.r * 0.45, border_col.g * 0.38, border_col.b * 0.20, 0.50) if lit else Color(0.02, 0.01, 0.04, 0.55)
	sb.shadow_size = 18 if lit else 10
	sb.shadow_offset = Vector2(0, 6)
	return sb


func set_character(new_id: String, new_expr: String, speaking: bool) -> void:
	if new_id.is_empty() or not StoryData.CHARACTERS.has(new_id):
		target_visible = false
		is_speaking = false
		return

	var changed_char: bool = (new_id != char_id)
	var changed_expr: bool = (new_expr != expression)
	char_id = new_id
	expression = new_expr
	is_speaking = speaking
	target_visible = true
	visible = true

	var cdata: Dictionary = StoryData.CHARACTERS[char_id]
	_accent_col = cdata["accent"]
	_name_strip.text = String(cdata["name"])
	_name_strip.add_theme_color_override("font_color", cdata["color"])

	if changed_char:
		var p_path: String = String(cdata.get("portrait", ""))
		if not p_path.is_empty():
			var tex: Texture2D = load(p_path)
			_portrait_rect.texture = tex
		_hop_timer = 0.26

	var emeta: Dictionary = StoryData.EXPRESSION_META.get(expression, StoryData.EXPRESSION_META["warm"])
	_badge_lbl.text = String(emeta["badge"])
	_badge_lbl.add_theme_color_override("font_color", _accent_col.lightened(0.18))
	_badge_panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.14, 0.12, 0.16, 0.94), Color(_accent_col.r, _accent_col.g, _accent_col.b, 0.60), 10, 1, 8, 2, 0))
	_card_panel.add_theme_stylebox_override("panel", _make_frame_style(_accent_col, is_speaking))

	if changed_expr and (expression == "laughing" or expression == "smiling" or expression == "determined"):
		_hop_timer = 0.22


func _process(delta: float) -> void:
	if not visible and not target_visible:
		return

	_bob_phase += delta * (1.8 if is_speaking else 1.1)
	if _hop_timer > 0.0:
		_hop_timer = maxf(0.0, _hop_timer - delta)

	var a_target: float = 1.0 if target_visible else 0.0
	_alpha_val = lerpf(_alpha_val, a_target, minf(1.0, delta * 8.0))
	if not target_visible and _alpha_val < 0.02:
		_alpha_val = 0.0
		visible = false
		char_id = ""
		return

	var s_target: float = 1.035 if is_speaking else 0.955
	_scale_val = lerpf(_scale_val, s_target, minf(1.0, delta * 9.0))
	pivot_offset = size * 0.5
	scale = Vector2(_scale_val, _scale_val)

	var emeta: Dictionary = StoryData.EXPRESSION_META.get(expression, StoryData.EXPRESSION_META["warm"])
	var tint: Color = emeta["tint"]
	var brightness: float = 1.0 if is_speaking else 0.72
	_portrait_rect.modulate = Color(tint.r * brightness, tint.g * brightness, tint.b * brightness, 1.0)
	modulate.a = _alpha_val

	var glow_a: float = (0.14 + 0.05 * sin(_bob_phase * 1.6)) if is_speaking else 0.0
	_glow_rect.color = Color(_accent_col.r, _accent_col.g, _accent_col.b, glow_a)

	# Gentle organic breathing + playful expression hop
	if not GameSettings.reduced_motion:
		var breathe_y: float = sin(_bob_phase) * (2.6 if is_speaking else 1.3)
		var hop_y: float = -sin((_hop_timer / 0.26) * PI) * 10.0 if _hop_timer > 0.0 else 0.0
		_card_panel.position.y = breathe_y + hop_y
	else:
		_card_panel.position.y = 0.0
