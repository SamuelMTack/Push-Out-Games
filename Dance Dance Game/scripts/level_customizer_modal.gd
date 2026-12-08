class_name LevelCustomizerModal
extends Control
## Interactive in-game Stage Customizer allowing players/creators to swap the
## custom background image (.png/.jpg/.webp) and custom music track (.wav/.ogg/.mp3),
## adjust title, dim, Fit/Fill framing, BPM (with live Tap BPM!), and sync offset
## for ANY of the 10 levels, persisted automatically to the user's save file.

signal saved(level_index: int)
signal closed

var _level_index: int = 0
var _draft_bg_path: String = ""
var _draft_music_path: String = ""
var _draft_crop: int = 1

var _preview_player: AudioStreamPlayer
var _bg_dialog: FileDialog
var _music_dialog: FileDialog

var _level_picker: OptionButton
var _title_edit: LineEdit
var _bg_preview: TextureRect
var _bg_dim_rect: ColorRect
var _bg_path_lbl: Label
var _fit_btn: Button
var _dim_slider: HSlider
var _dim_val: Label
var _music_path_lbl: Label
var _music_dur_lbl: Label
var _preview_btn: Button
var _bpm_spin: SpinBox
var _tap_btn: Button
var _tap_info: Label
var _offset_spin: SpinBox
var _status_lbl: Label

var _tap_times: Array[float] = []
var _is_previewing: bool = false
var _loading_ui: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_preview_player = AudioStreamPlayer.new()
	_preview_player.bus = &"Master"
	_preview_player.finished.connect(_stop_preview)
	add_child(_preview_player)

	_bg_dialog = FileDialog.new()
	_bg_dialog.title = "Choose Custom Background Image"
	_bg_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_bg_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_bg_dialog.use_native_dialog = true
	_bg_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files (PNG, JPG, WEBP)"])
	_bg_dialog.file_selected.connect(_on_bg_file_selected)
	add_child(_bg_dialog)

	_music_dialog = FileDialog.new()
	_music_dialog.title = "Choose Custom Level Music Track"
	_music_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_music_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_music_dialog.use_native_dialog = true
	_music_dialog.filters = PackedStringArray(["*.wav, *.ogg, *.mp3 ; Audio Files (WAV, OGG, MP3)"])
	_music_dialog.file_selected.connect(_on_music_file_selected)
	add_child(_music_dialog)

	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()


func open_for_level(index: int) -> void:
	_level_index = clampi(index, 0, GameState.get_level_count() - 1)
	_populate_level_picker()
	_load_level_into_draft(_level_index)
	visible = true


func close_modal() -> void:
	_stop_preview()
	visible = false
	closed.emit()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.012, 0.018, 0.05, 0.84)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_modal()
	)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720.0, 0.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 1, 30, 24, 20)
	)
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	panel.add_child(root)

	# Header bar with level selector dropdown
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root.add_child(head)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "CUSTOMIZE STAGE"
	hdr_lbl.add_theme_font_size_override("font_size", 18)
	hdr_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	head.add_child(hdr_lbl)

	_level_picker = OptionButton.new()
	_level_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_level_picker.item_selected.connect(func(idx: int) -> void:
		if _loading_ui:
			return
		_stop_preview()
		_level_index = idx
		_load_level_into_draft(idx)
	)
	head.add_child(_level_picker)

	var close_btn := Button.new()
	close_btn.text = "CANCEL"
	UiThemeFactory.style_secondary_button(close_btn, 8, 12, 5, 11)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(close_btn)

	var tip := Label.new()
	tip.text = "Swap any level's background image & music live here — or drag assets into config/dance_pack.tres in the Godot Inspector."
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	root.add_child(tip)

	var sep := HSeparator.new()
	sep.modulate = UiThemeFactory.BORDER_SUBTLE
	root.add_child(sep)

	# Two-column body: Left = Background Image preview & controls, Right = Title, Music, BPM & Sync
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	root.add_child(cols)

	# ---- LEFT COLUMN: CUSTOM BACKGROUND IMAGE ----
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(318.0, 0.0)
	left_vb.add_theme_constant_override("separation", 8)
	cols.add_child(left_vb)

	var bg_hdr := Label.new()
	bg_hdr.text = "CUSTOM BACKGROUND IMAGE"
	bg_hdr.add_theme_font_size_override("font_size", 12)
	bg_hdr.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	left_vb.add_child(bg_hdr)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(318.0, 179.0)
	frame.clip_contents = true
	frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#050711"), UiThemeFactory.BORDER_STRONG, 12, 1, 6, 0, 0))
	left_vb.add_child(frame)

	var preview_holder := Control.new()
	preview_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	preview_holder.clip_contents = true
	frame.add_child(preview_holder)

	_bg_preview = TextureRect.new()
	_bg_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	preview_holder.add_child(_bg_preview)

	_bg_dim_rect = ColorRect.new()
	_bg_dim_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_dim_rect.color = Color(0.02, 0.03, 0.08, 0.32)
	preview_holder.add_child(_bg_dim_rect)

	# Mini translucent highway guide inside preview so creators can judge legibility!
	var guide := ColorRect.new()
	guide.anchor_left = 0.34
	guide.anchor_right = 0.66
	guide.anchor_top = 0.08
	guide.anchor_bottom = 0.96
	guide.color = Color(0.02, 0.035, 0.09, 0.56)
	preview_holder.add_child(guide)

	var guide_lbl := Label.new()
	guide_lbl.text = "← ↓ ↑ →"
	guide_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	guide_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	guide_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	guide_lbl.add_theme_font_size_override("font_size", 11)
	guide_lbl.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0, 0.72))
	guide.add_child(guide_lbl)

	_bg_path_lbl = Label.new()
	_bg_path_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_bg_path_lbl.add_theme_font_size_override("font_size", 11)
	_bg_path_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	left_vb.add_child(_bg_path_lbl)

	var bg_btns := HBoxContainer.new()
	bg_btns.add_theme_constant_override("separation", 8)
	left_vb.add_child(bg_btns)

	var pick_bg_btn := Button.new()
	pick_bg_btn.text = "Browse Image..."
	pick_bg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(pick_bg_btn, 9, 12, 7, 12, UiThemeFactory.ACCENT_CYAN, true)
	pick_bg_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_bg_dialog.popup_centered_ratio(0.68)
	)
	bg_btns.add_child(pick_bg_btn)

	var clear_bg_btn := Button.new()
	clear_bg_btn.text = "Default"
	UiThemeFactory.style_secondary_button(clear_bg_btn, 9, 10, 7, 11)
	clear_bg_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_draft_bg_path = ""
		_refresh_bg_preview()
		_set_status("Background reverted to built-in stage art.", UiThemeFactory.TEXT_SECONDARY)
	)
	bg_btns.add_child(clear_bg_btn)

	# Fit/Fill + Dim slider
	var framing_row := HBoxContainer.new()
	framing_row.add_theme_constant_override("separation", 8)
	left_vb.add_child(framing_row)

	var fr_lbl := Label.new()
	fr_lbl.text = "Framing:"
	fr_lbl.add_theme_font_size_override("font_size", 12)
	fr_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	framing_row.add_child(fr_lbl)

	_fit_btn = Button.new()
	_fit_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_draft_crop = 0 if _draft_crop == 1 else 1
		_refresh_bg_preview()
	)
	framing_row.add_child(_fit_btn)

	var dim_row := HBoxContainer.new()
	dim_row.add_theme_constant_override("separation", 8)
	left_vb.add_child(dim_row)

	var d_lbl := Label.new()
	d_lbl.text = "Dim:"
	d_lbl.add_theme_font_size_override("font_size", 12)
	d_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	dim_row.add_child(d_lbl)

	_dim_slider = HSlider.new()
	_dim_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dim_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_dim_slider.min_value = 0.10
	_dim_slider.max_value = 0.80
	_dim_slider.step = 0.02
	_dim_slider.value_changed.connect(func(v: float) -> void:
		_dim_val.text = "%d%%" % int(round(v * 100.0))
		_bg_dim_rect.color.a = v
	)
	dim_row.add_child(_dim_slider)

	_dim_val = Label.new()
	_dim_val.custom_minimum_size = Vector2(40.0, 0.0)
	_dim_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_dim_val.add_theme_font_size_override("font_size", 11)
	_dim_val.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	dim_row.add_child(_dim_val)

	# ---- RIGHT COLUMN: TITLE, CUSTOM MUSIC, BPM & SYNC ----
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 9)
	cols.add_child(right_vb)

	var title_hdr := Label.new()
	title_hdr.text = "STAGE TITLE"
	title_hdr.add_theme_font_size_override("font_size", 12)
	title_hdr.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	right_vb.add_child(title_hdr)

	_title_edit = LineEdit.new()
	_title_edit.placeholder_text = "Enter custom level name..."
	_title_edit.add_theme_font_size_override("font_size", 14)
	_title_edit.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 8, 1, 0, 10, 7))
	_title_edit.add_theme_stylebox_override("focus", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD_HOVER, UiThemeFactory.ACCENT_CYAN, 8, 1, 0, 10, 7))
	right_vb.add_child(_title_edit)

	var mus_hdr := Label.new()
	mus_hdr.text = "CUSTOM MUSIC TRACK (WAV / OGG / MP3)"
	mus_hdr.add_theme_font_size_override("font_size", 12)
	mus_hdr.add_theme_color_override("font_color", UiThemeFactory.ACCENT_PINK)
	right_vb.add_child(mus_hdr)

	var mus_card := PanelContainer.new()
	mus_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 10, 1, 0, 12, 9))
	right_vb.add_child(mus_card)

	var mcv := VBoxContainer.new()
	mcv.add_theme_constant_override("separation", 6)
	mus_card.add_child(mcv)

	_music_path_lbl = Label.new()
	_music_path_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_music_path_lbl.add_theme_font_size_override("font_size", 12)
	_music_path_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	mcv.add_child(_music_path_lbl)

	_music_dur_lbl = Label.new()
	_music_dur_lbl.add_theme_font_size_override("font_size", 11)
	_music_dur_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	mcv.add_child(_music_dur_lbl)

	var m_btns := HBoxContainer.new()
	m_btns.add_theme_constant_override("separation", 6)
	mcv.add_child(m_btns)

	var pick_mus_btn := Button.new()
	pick_mus_btn.text = "Browse Audio..."
	pick_mus_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(pick_mus_btn, 8, 10, 6, 12, UiThemeFactory.ACCENT_PINK, false)
	pick_mus_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_music_dialog.popup_centered_ratio(0.68)
	)
	m_btns.add_child(pick_mus_btn)

	_preview_btn = Button.new()
	_preview_btn.text = "▶ Test"
	UiThemeFactory.style_secondary_button(_preview_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_LIME)
	_preview_btn.pressed.connect(_toggle_preview)
	m_btns.add_child(_preview_btn)

	var clear_mus_btn := Button.new()
	clear_mus_btn.text = "Default"
	UiThemeFactory.style_secondary_button(clear_mus_btn, 8, 9, 6, 11)
	clear_mus_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_stop_preview()
		_draft_music_path = ""
		_bpm_spin.value = GameState.get_level_data(_level_index).bpm
		_offset_spin.value = round(GameState.get_level_data(_level_index).music_offset_sec * 1000.0)
		_refresh_music_info()
		_set_status("Music reverted to built-in track.", UiThemeFactory.TEXT_SECONDARY)
	)
	m_btns.add_child(clear_mus_btn)

	# BPM & Tap BPM row
	var bpm_hdr := Label.new()
	bpm_hdr.text = "TEMPO (BPM) & SYNC OFFSET"
	bpm_hdr.add_theme_font_size_override("font_size", 12)
	bpm_hdr.add_theme_color_override("font_color", UiThemeFactory.ACCENT_LIME)
	right_vb.add_child(bpm_hdr)

	var bpm_row := HBoxContainer.new()
	bpm_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(bpm_row)

	var blbl := Label.new()
	blbl.text = "BPM:"
	blbl.add_theme_font_size_override("font_size", 12)
	blbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	bpm_row.add_child(blbl)

	_bpm_spin = SpinBox.new()
	_bpm_spin.min_value = 60.0
	_bpm_spin.max_value = 240.0
	_bpm_spin.step = 0.5
	_bpm_spin.custom_minimum_size = Vector2(92.0, 30.0)
	bpm_row.add_child(_bpm_spin)

	_tap_btn = Button.new()
	_tap_btn.text = "TAP BPM"
	_tap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(_tap_btn, 8, 12, 6, 12, UiThemeFactory.ACCENT_GOLD)
	_tap_btn.pressed.connect(_on_tap_bpm)
	bpm_row.add_child(_tap_btn)

	_tap_info = Label.new()
	_tap_info.text = "Hit ▶ Test and tap 'TAP BPM' on the beat to match any custom song!"
	_tap_info.add_theme_font_size_override("font_size", 10)
	_tap_info.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	right_vb.add_child(_tap_info)

	var off_row := HBoxContainer.new()
	off_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(off_row)

	var olbl := Label.new()
	olbl.text = "Song Offset (ms):"
	olbl.add_theme_font_size_override("font_size", 12)
	olbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	off_row.add_child(olbl)

	_offset_spin = SpinBox.new()
	_offset_spin.min_value = -1000.0
	_offset_spin.max_value = 1000.0
	_offset_spin.step = 5.0
	_offset_spin.suffix = " ms"
	_offset_spin.custom_minimum_size = Vector2(115.0, 30.0)
	off_row.add_child(_offset_spin)

	# Status feedback strip
	_status_lbl = Label.new()
	_status_lbl.add_theme_font_size_override("font_size", 11)
	_status_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	_status_lbl.text = "Arrows automatically re-sync to your song's BPM & full duration."
	root.add_child(_status_lbl)

	var sep2 := HSeparator.new()
	sep2.modulate = UiThemeFactory.BORDER_SUBTLE
	root.add_child(sep2)

	# Footer action bar
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	root.add_child(foot)

	var reset_btn := Button.new()
	reset_btn.text = "Reset Level Defaults"
	UiThemeFactory.style_secondary_button(reset_btn, 9, 14, 8, 12, Color("#6E3242"), Color("#221118"))
	reset_btn.pressed.connect(_on_reset_level)
	foot.add_child(reset_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(spacer)

	var save_btn := Button.new()
	save_btn.text = "SAVE STAGE CHANGES"
	UiThemeFactory.style_primary_button(save_btn, 10, 22, 9, 13, UiThemeFactory.ACCENT_LIME, true)
	save_btn.pressed.connect(_on_save)
	foot.add_child(save_btn)


func _populate_level_picker() -> void:
	_loading_ui = true
	_level_picker.clear()
	for i in range(GameState.get_level_count()):
		var tag: String = " ★" if GameState.has_any_custom_override(i) else ""
		_level_picker.add_item("LV %02d — %s%s" % [i + 1, GameState.get_effective_title(i), tag], i)
	_level_picker.select(_level_index)
	_loading_ui = false


func _load_level_into_draft(index: int) -> void:
	var data: DanceLevelData = GameState.get_level_data(index)
	var ov: Dictionary = GameState.get_override(index)
	_draft_bg_path = String(ov.get("bg_path", ""))
	_draft_music_path = String(ov.get("music_path", ""))
	_draft_crop = 1 if GameState.get_effective_crop_to_fill(index) else 0
	_tap_times.clear()

	_title_edit.text = String(ov.get("title", data.level_title))
	_bpm_spin.value = float(ov.get("bpm", data.bpm))
	var off_ms: int = int(ov.get("offset_ms", int(round(data.music_offset_sec * 1000.0))))
	_offset_spin.value = float(off_ms)
	var base_dim: float = float(ov.get("bg_dim", data.background_dim))
	_dim_slider.value = clampf(base_dim, 0.10, 0.80)
	_dim_val.text = "%d%%" % int(round(_dim_slider.value * 100.0))
	_bg_dim_rect.color.a = _dim_slider.value

	_refresh_bg_preview()
	_refresh_music_info()
	_set_status("Editing Stage %02d. Arrows automatically sync to your BPM & song length." % (index + 1), UiThemeFactory.TEXT_MUTED)


func _refresh_bg_preview() -> void:
	var tex: Texture2D = null
	if not _draft_bg_path.is_empty():
		tex = AudioLoaderUtil.load_image_texture_from_path(_draft_bg_path)
		if tex != null:
			_bg_path_lbl.text = "Custom: %s" % _draft_bg_path.get_file()
		else:
			_bg_path_lbl.text = "Missing file: %s (using default)" % _draft_bg_path.get_file()
	else:
		_bg_path_lbl.text = "Built-in: level_%02d_bg.png" % (_level_index + 1)

	if tex == null:
		tex = GameState.pack.get_pack_background(_level_index) if GameState.pack != null else GameState.get_level_data(_level_index).get_resolved_background()

	_bg_preview.texture = tex
	_bg_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if _draft_crop == 1 else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_fit_btn.text = "FILL FRAME (COVER)" if _draft_crop == 1 else "FIT FULL IMAGE"
	UiThemeFactory.style_pill_toggle(_fit_btn, _draft_crop == 1, UiThemeFactory.ACCENT_CYAN, 10, 12, 4)


func _refresh_music_info() -> void:
	var stream: AudioStream = _resolve_draft_music()
	if not _draft_music_path.is_empty():
		_music_path_lbl.text = "Custom: %s" % _draft_music_path.get_file()
	else:
		var data: DanceLevelData = GameState.get_level_data(_level_index)
		_music_path_lbl.text = "Built-in: level_%02d.wav (%s)" % [_level_index + 1, data.genre_label]

	if stream != null:
		var dur: float = stream.get_length()
		var mins: int = int(dur) / 60
		var secs: int = int(dur) % 60
		_music_dur_lbl.text = "Length: %d:%02d  •  Ready to play" % [mins, secs]
		_preview_btn.disabled = false
	else:
		_music_dur_lbl.text = "Could not decode audio file — try WAV, OGG, or MP3."
		_preview_btn.disabled = true


func _resolve_draft_music() -> AudioStream:
	if not _draft_music_path.is_empty():
		var custom: AudioStream = AudioLoaderUtil.load_audio_stream_from_path(_draft_music_path)
		if custom != null:
			return custom
	if GameState.pack != null:
		return GameState.pack.get_pack_music(_level_index)
	return GameState.get_level_data(_level_index).get_resolved_music()


func _on_bg_file_selected(path: String) -> void:
	var test_tex: ImageTexture = AudioLoaderUtil.load_image_texture_from_path(path)
	if test_tex == null:
		_set_status("Could not load image '%s'. Please choose PNG, JPG, or WEBP." % path.get_file(), UiThemeFactory.ACCENT_CORAL)
		return
	_draft_bg_path = path
	_refresh_bg_preview()
	_set_status("Loaded custom background: %s (%dx%d)" % [path.get_file(), test_tex.get_width(), test_tex.get_height()], UiThemeFactory.ACCENT_LIME)


func _on_music_file_selected(path: String) -> void:
	_stop_preview()
	var test_stream: AudioStream = AudioLoaderUtil.load_audio_stream_from_path(path)
	if test_stream == null:
		_set_status("Could not decode '%s'. Supported: WAV (PCM/Float), OGG Vorbis, MP3." % path.get_file(), UiThemeFactory.ACCENT_CORAL)
		return
	_draft_music_path = path
	_refresh_music_info()
	_set_status("Loaded custom song: %s — press ▶ Test & TAP BPM to dial in tempo!" % path.get_file(), UiThemeFactory.ACCENT_LIME)


func _toggle_preview() -> void:
	if _is_previewing:
		_stop_preview()
		return
	var stream: AudioStream = _resolve_draft_music()
	if stream == null:
		return
	_preview_player.stream = stream
	_preview_player.volume_db = linear_to_db(maxf(0.01, GameState.music_volume)) - 2.0
	var start_pos: float = 0.0
	if _draft_music_path.is_empty():
		start_pos = clampf(GameState.get_level_data(_level_index).preview_start_sec, 0.0, maxf(0.0, stream.get_length() - 6.0))
	_preview_player.play(start_pos)
	_is_previewing = true
	_preview_btn.text = "■ Stop"
	UiThemeFactory.style_primary_button(_preview_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_LIME, true)


func _stop_preview() -> void:
	_is_previewing = false
	if _preview_player != null:
		_preview_player.stop()
	if _preview_btn != null:
		_preview_btn.text = "▶ Test"
		UiThemeFactory.style_secondary_button(_preview_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_LIME)


func _on_tap_bpm() -> void:
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if not _tap_times.is_empty() and now - _tap_times[_tap_times.size() - 1] > 2.2:
		_tap_times.clear()
	_tap_times.append(now)
	if _tap_times.size() > 10:
		_tap_times.remove_at(0)
	if _tap_times.size() >= 2:
		var span: float = _tap_times[_tap_times.size() - 1] - _tap_times[0]
		if span > 0.15:
			var avg_spb: float = span / float(_tap_times.size() - 1)
			var measured: float = clampf(round((60.0 / avg_spb) * 2.0) * 0.5, 60.0, 240.0)
			_bpm_spin.value = measured
			_tap_info.text = "Measured %.1f BPM (%d taps) — keep tapping to refine!" % [measured, _tap_times.size()]
	else:
		_tap_info.text = "Tap 1 recorded — keep tapping along with the beat..."


func _on_reset_level() -> void:
	SfxPlayer.play_ui_click()
	_stop_preview()
	GameState.reset_level_override(_level_index)
	_populate_level_picker()
	_load_level_into_draft(_level_index)
	_set_status("Stage %02d restored to built-in background, music, and BPM." % (_level_index + 1), UiThemeFactory.ACCENT_GOLD)
	saved.emit(_level_index)


func _on_save() -> void:
	SfxPlayer.play_ui_click()
	_stop_preview()
	GameState.set_level_override(_level_index, {
		"title": _title_edit.text.strip_edges(),
		"bg_path": _draft_bg_path,
		"music_path": _draft_music_path,
		"bpm": _bpm_spin.value,
		"offset_ms": int(round(_offset_spin.value)),
		"bg_dim": _dim_slider.value,
		"crop_to_fill": _draft_crop,
	})
	_populate_level_picker()
	saved.emit(_level_index)
	close_modal()


func _set_status(msg: String, col: Color) -> void:
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override("font_color", col)
