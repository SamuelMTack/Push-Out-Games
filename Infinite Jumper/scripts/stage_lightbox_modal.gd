class_name StageLightboxModal
extends Control
## Full-screen Stage Evolution Lightbox viewer for inspecting any character's
## evolution images, requirements, captions & playing an animated evolution cycle.

const CHAR_SHADER := preload("res://shaders/character_sprite.gdshader")

signal closed()
signal customize_requested(char_index: int, stage_index: int)

var _char_idx: int = 0
var _stage_idx: int = 0
var _auto_cycle: bool = false
var _cycle_timer: float = 0.0
var _flash_t: float = 0.0

var _card: PanelContainer
var _img_rect: TextureRect
var _img_mat: ShaderMaterial
var _header_lbl: Label
var _tier_lbl: Label
var _stage_title_lbl: Label
var _req_lbl: Label
var _status_lbl: Label
var _caption_lbl: Label
var _cycle_btn: Button
var _dots_box: HBoxContainer
var _dot_btns: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()


func _process(delta: float) -> void:
	if not visible:
		return
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta * 2.2)
		_img_mat.set_shader_parameter("flash_amount", _flash_t)
	if _auto_cycle:
		_cycle_timer += delta
		if _cycle_timer >= 1.35:
			_cycle_timer = 0.0
			_step_stage(1, true)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		if k.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_LEFT or k.keycode == KEY_A:
			_auto_cycle = false
			_step_stage(-1, false)
			get_viewport().set_input_as_handled()
		elif k.keycode == KEY_RIGHT or k.keycode == KEY_D:
			_auto_cycle = false
			_step_stage(1, false)
			get_viewport().set_input_as_handled()


func open_stage(char_index: int, stage_index: int) -> void:
	_char_idx = clampi(char_index, 0, GameState.get_character_count() - 1)
	_stage_idx = clampi(stage_index, 0, GameState.get_stage_count(_char_idx) - 1)
	_auto_cycle = false
	_cycle_timer = 0.0
	_flash_t = 0.35
	visible = true
	_rebuild_dots()
	_refresh()


func close_modal() -> void:
	_auto_cycle = false
	visible = false
	closed.emit()


func _step_stage(dir: int, quiet: bool) -> void:
	var n: int = GameState.get_stage_count(_char_idx)
	_stage_idx = (_stage_idx + dir + n) % n
	_flash_t = 0.55
	if not quiet:
		SfxPlayer.play_ui_click()
	_refresh()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.025, 0.065, 0.86)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_modal()
	)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(560.0, 0.0)
	_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#0D1730"), UiThemeFactory.BORDER_STRONG, 18, 2, 28, 24, 20)
	)
	center.add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_card.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)

	_header_lbl = Label.new()
	_header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_lbl.add_theme_font_size_override("font_size", 16)
	_header_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	head.add_child(_header_lbl)

	var close_btn := Button.new()
	close_btn.text = "CLOSE (ESC)"
	UiThemeFactory.style_secondary_button(close_btn, 8, 12, 5, 11)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(close_btn)

	# Image stage row with Prev / Next buttons
	var mid := HBoxContainer.new()
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 14)
	vb.add_child(mid)

	var prev_btn := Button.new()
	prev_btn.text = "◀"
	prev_btn.custom_minimum_size = Vector2(44.0, 64.0)
	UiThemeFactory.style_secondary_button(prev_btn, 12, 10, 10, 18)
	prev_btn.pressed.connect(func() -> void:
		_auto_cycle = false
		_step_stage(-1, false)
	)
	mid.add_child(prev_btn)

	var img_box := PanelContainer.new()
	img_box.custom_minimum_size = Vector2(310.0, 310.0)
	img_box.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.05, 0.09, 0.20, 0.92), UiThemeFactory.BORDER_SUBTLE, 16, 1, 10, 14, 14)
	)
	mid.add_child(img_box)

	_img_mat = ShaderMaterial.new()
	_img_mat.shader = CHAR_SHADER

	_img_rect = TextureRect.new()
	_img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_img_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_img_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_img_rect.material = _img_mat
	img_box.add_child(_img_rect)

	var next_btn := Button.new()
	next_btn.text = "▶"
	next_btn.custom_minimum_size = Vector2(44.0, 64.0)
	UiThemeFactory.style_secondary_button(next_btn, 12, 10, 10, 18)
	next_btn.pressed.connect(func() -> void:
		_auto_cycle = false
		_step_stage(1, false)
	)
	mid.add_child(next_btn)

	_dots_box = HBoxContainer.new()
	_dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_box.add_theme_constant_override("separation", 6)
	vb.add_child(_dots_box)

	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 10)
	vb.add_child(title_row)

	_tier_lbl = Label.new()
	_tier_lbl.add_theme_font_size_override("font_size", 12)
	title_row.add_child(_tier_lbl)

	_stage_title_lbl = Label.new()
	_stage_title_lbl.add_theme_font_size_override("font_size", 24)
	_stage_title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	title_row.add_child(_stage_title_lbl)

	_req_lbl = Label.new()
	_req_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_req_lbl.add_theme_font_size_override("font_size", 13)
	_req_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	vb.add_child(_req_lbl)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 11)
	vb.add_child(_status_lbl)

	_caption_lbl = Label.new()
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption_lbl.add_theme_font_size_override("font_size", 13)
	_caption_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	vb.add_child(_caption_lbl)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 10)
	vb.add_child(foot)

	_cycle_btn = Button.new()
	_cycle_btn.pressed.connect(func() -> void:
		_auto_cycle = not _auto_cycle
		_cycle_timer = 0.0
		SfxPlayer.play_ui_click()
		_refresh()
	)
	foot.add_child(_cycle_btn)

	var swap_btn := Button.new()
	swap_btn.text = "SWAP THIS IMAGE..."
	UiThemeFactory.style_secondary_button(swap_btn, 10, 14, 8, 12, UiThemeFactory.ACCENT_CYAN)
	swap_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		var c: int = _char_idx
		var s: int = _stage_idx
		close_modal()
		customize_requested.emit(c, s)
	)
	foot.add_child(swap_btn)


func _rebuild_dots() -> void:
	for c in _dots_box.get_children():
		c.queue_free()
	_dot_btns.clear()
	var n: int = GameState.get_stage_count(_char_idx)
	for i in range(n):
		var b := Button.new()
		b.text = str(i + 1)
		b.custom_minimum_size = Vector2(34.0, 26.0)
		var idx: int = i
		b.pressed.connect(func() -> void:
			_auto_cycle = false
			_stage_idx = idx
			_flash_t = 0.45
			SfxPlayer.play_ui_click()
			_refresh()
		)
		_dots_box.add_child(b)
		_dot_btns.append(b)


func _refresh() -> void:
	var ch_name: String = GameState.get_character_display_name(_char_idx)
	var ch: CharacterData = GameState.get_character(_char_idx)
	var st: CharacterStageData = GameState.get_stage_data(_char_idx, _stage_idx)
	var st_name: String = GameState.get_stage_name(_char_idx, _stage_idx)
	var req_pts: int = GameState.get_stage_min_points(_char_idx, _stage_idx)
	var req_plat: int = GameState.get_stage_min_platforms(_char_idx, _stage_idx)
	var discovered: bool = GameState.is_stage_discovered(_char_idx, _stage_idx)

	_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#0D1730"), st.aura_color, 18, 2, 28, 24, 20)
	)
	_header_lbl.text = "%s  •  %s  (%d / %d)" % [ch_name.to_upper(), ch.subtitle, _stage_idx + 1, GameState.get_stage_count(_char_idx)]
	_tier_lbl.text = st.tier_tag
	_tier_lbl.add_theme_color_override("font_color", st.aura_color)
	_stage_title_lbl.text = st_name

	if _stage_idx == 0:
		_req_lbl.text = "Starting Form  •  0 Points  &  0 Platforms"
	else:
		_req_lbl.text = "Evolves at  %s Points  •  %s Platforms Passed  (%s)" % [
			UiThemeFactory.format_int(req_pts),
			UiThemeFactory.format_int(req_plat),
			GameState.get_evolution_mode_short_label(),
		]

	if discovered:
		_status_lbl.text = "✓ DISCOVERED IN CLIMB"
		_status_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
	else:
		_status_lbl.text = "PREVIEW — Climb to this altitude in-run to mark Discovered!"
		_status_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)

	_caption_lbl.text = st.caption if not st.caption.is_empty() else "Custom evolution stage image."
	_img_rect.texture = GameState.get_stage_texture(_char_idx, _stage_idx)
	_img_mat.set_shader_parameter("frame_style", GameState.get_character_frame_style(_char_idx))
	_img_mat.set_shader_parameter("aura_color", st.aura_color)
	_img_mat.set_shader_parameter("flash_amount", _flash_t)

	for i in range(_dot_btns.size()):
		UiThemeFactory.style_pill_toggle(_dot_btns[i], i == _stage_idx, st.aura_color, 11, 8, 2)

	_cycle_btn.text = "■ STOP CYCLE" if _auto_cycle else "▶ PLAY EVOLUTION CYCLE"
	UiThemeFactory.style_primary_button(
		_cycle_btn,
		10,
		16,
		8,
		12,
		UiThemeFactory.ACCENT_PINK if _auto_cycle else st.aura_color
	)
