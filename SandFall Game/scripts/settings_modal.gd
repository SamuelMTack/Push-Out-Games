class_name SettingsModal
extends Control
## Workshop Settings modal: audio, SFX volume, bloom glow, blueprint grid, chunk debug,
## screen shake, grid quality mode, and safe 2-click progress reset.

signal closed
signal resolution_changed
signal progress_reset

var _sound_btn: Button
var _vol_slider: HSlider
var _vol_val: Label
var _bloom_slider: HSlider
var _bloom_val: Label
var _grid_btn: Button
var _chunks_btn: Button
var _shake_btn: Button
var _res_btn: Button
var _reset_btn: Button
var _reset_armed: bool = false


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.07, 0.78)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_modal()
	)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(490, 440)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 14, 2, 22, 24, 20
	))
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 13)
	card.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	var title := Label.new()
	title.text = "WORKSHOP SETTINGS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "DONE"
	UiThemeFactory.style_primary_button(close_btn, 8, 16, 6, 12, UiThemeFactory.ACCENT_GOLD)
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	# Sound toggle
	_sound_btn = _add_toggle_row(vbox, "Procedural Audio SFX", "Rate-limited fire, sizzle, water, firework & boom synth.")
	_sound_btn.pressed.connect(func() -> void:
		GameState.sound_enabled = not GameState.sound_enabled
		GameState.save_settings()
		SfxPlayer.play_ui()
		_refresh()
	)

	# Volume slider
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 10)
	vbox.add_child(vrow)
	var vl := Label.new()
	vl.text = "SFX Volume"
	vl.custom_minimum_size = Vector2(140, 0)
	vl.add_theme_font_size_override("font_size", 13)
	vl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	vrow.add_child(vl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(func(v: float) -> void:
		GameState.sfx_volume = v
		_vol_val.text = "%d%%" % int(round(v * 100.0))
		GameState.save_settings()
	)
	vrow.add_child(_vol_slider)
	_vol_val = Label.new()
	_vol_val.custom_minimum_size = Vector2(44, 0)
	_vol_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_val.add_theme_font_size_override("font_size", 12)
	_vol_val.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	vrow.add_child(_vol_val)

	# Bloom slider
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	vbox.add_child(brow)
	var bl := Label.new()
	bl.text = "Emissive Glow / Bloom"
	bl.custom_minimum_size = Vector2(140, 0)
	bl.add_theme_font_size_override("font_size", 13)
	bl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	brow.add_child(bl)
	_bloom_slider = HSlider.new()
	_bloom_slider.min_value = 0.0
	_bloom_slider.max_value = 2.0
	_bloom_slider.step = 0.05
	_bloom_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bloom_slider.value_changed.connect(func(v: float) -> void:
		GameState.bloom_strength = v
		_bloom_val.text = "%d%%" % int(round(v * 100.0))
		GameState.save_settings()
	)
	brow.add_child(_bloom_slider)
	_bloom_val = Label.new()
	_bloom_val.custom_minimum_size = Vector2(44, 0)
	_bloom_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bloom_val.add_theme_font_size_override("font_size", 12)
	_bloom_val.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	brow.add_child(_bloom_val)

	# Screen shake
	_shake_btn = _add_toggle_row(vbox, "Explosion Screen Shake", "Camera punch on TNT, Nitro, Meteor & Firework blasts.")
	_shake_btn.pressed.connect(func() -> void:
		GameState.screen_shake_enabled = not GameState.screen_shake_enabled
		GameState.save_settings()
		SfxPlayer.play_ui()
		_refresh()
	)

	# Blueprint grid
	_grid_btn = _add_toggle_row(vbox, "Blueprint Grid", "Subtle 16x16 alignment lines behind empty chamber air.")
	_grid_btn.pressed.connect(func() -> void:
		GameState.show_grid = not GameState.show_grid
		GameState.save_settings()
		SfxPlayer.play_ui()
		_refresh()
	)

	# Dirty chunk visualizer
	_chunks_btn = _add_toggle_row(vbox, "Active Chunk Overlay", "Highlight sleeping vs awake 16x16 physics regions.")
	_chunks_btn.pressed.connect(func() -> void:
		GameState.show_chunks = not GameState.show_chunks
		GameState.save_settings()
		SfxPlayer.play_ui()
		_refresh()
	)

	# Resolution preset
	_res_btn = _add_toggle_row(vbox, "Simulation Resolution", "Standard 256x144 (crisp) or 192x112 (ultra-fast web).")
	_res_btn.pressed.connect(func() -> void:
		GameState.high_res_grid = not GameState.high_res_grid
		GameState.save_settings()
		SfxPlayer.play_ui()
		_refresh()
		resolution_changed.emit()
	)

	var sep := HSeparator.new()
	vbox.add_child(sep)

	var rrow := HBoxContainer.new()
	vbox.add_child(rrow)
	var rl := Label.new()
	rl.text = "Reset Codex & Challenge Progress"
	rl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rl.add_theme_font_size_override("font_size", 12)
	rl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	rrow.add_child(rl)

	_reset_btn = Button.new()
	_reset_btn.text = "RESET PROGRESS"
	UiThemeFactory.style_secondary_button(_reset_btn, 8, 12, 6, 11, UiThemeFactory.ACCENT_CORAL)
	_reset_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui()
		if not _reset_armed:
			_reset_armed = true
			_reset_btn.text = "CLICK AGAIN TO CONFIRM"
			UiThemeFactory.style_primary_button(_reset_btn, 8, 12, 6, 11, UiThemeFactory.ACCENT_CORAL)
		else:
			_reset_armed = false
			GameState.reset_progress()
			_refresh()
			progress_reset.emit()
	)
	rrow.add_child(_reset_btn)


func _add_toggle_row(parent: VBoxContainer, label_txt: String, sub_txt: String) -> Button:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)

	var l := Label.new()
	l.text = label_txt
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	col.add_child(l)

	var s := Label.new()
	s.text = sub_txt
	s.add_theme_font_size_override("font_size", 10)
	s.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	col.add_child(s)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(96, 30)
	row.add_child(btn)
	return btn


func open_modal() -> void:
	_reset_armed = false
	SfxPlayer.play_ui()
	_refresh()
	visible = true


func close_modal() -> void:
	if visible:
		SfxPlayer.play_ui()
		visible = false
		closed.emit()


func _refresh() -> void:
	_sound_btn.text = "ON" if GameState.sound_enabled else "MUTED"
	UiThemeFactory.style_pill_toggle(_sound_btn, GameState.sound_enabled, UiThemeFactory.ACCENT_EMERALD, 11, 12, 5)

	_vol_slider.set_value_no_signal(GameState.sfx_volume)
	_vol_val.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))

	_bloom_slider.set_value_no_signal(GameState.bloom_strength)
	_bloom_val.text = "%d%%" % int(round(GameState.bloom_strength * 100.0))

	_shake_btn.text = "ON" if GameState.screen_shake_enabled else "OFF"
	UiThemeFactory.style_pill_toggle(_shake_btn, GameState.screen_shake_enabled, UiThemeFactory.ACCENT_GOLD, 11, 12, 5)

	_grid_btn.text = "ON" if GameState.show_grid else "OFF"
	UiThemeFactory.style_pill_toggle(_grid_btn, GameState.show_grid, UiThemeFactory.ACCENT_CYAN, 11, 12, 5)

	_chunks_btn.text = "ON" if GameState.show_chunks else "OFF"
	UiThemeFactory.style_pill_toggle(_chunks_btn, GameState.show_chunks, UiThemeFactory.ACCENT_LIME, 11, 12, 5)

	_res_btn.text = "256×144" if GameState.high_res_grid else "192×112"
	UiThemeFactory.style_pill_toggle(_res_btn, GameState.high_res_grid, UiThemeFactory.ACCENT_VIOLET, 11, 10, 5)

	if not _reset_armed:
		_reset_btn.text = "RESET PROGRESS"
		UiThemeFactory.style_secondary_button(_reset_btn, 8, 12, 6, 11, UiThemeFactory.ACCENT_CORAL)
