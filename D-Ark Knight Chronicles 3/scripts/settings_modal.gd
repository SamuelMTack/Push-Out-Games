class_name SettingsModal
extends Control
## Responsive Display (up to 4K 3840x2160), UI Scale, Audio, and Knight Save modal for D-Ark Knight Chronicles 3.

signal closed()
signal reset_requested()

var show_reset_button: bool = true

var _panel: PanelContainer
var _mode_opt: OptionButton
var _res_opt: OptionButton
var _res_note_lbl: Label
var _ui_scale_lbl: Label
var _ui_scale_slider: HSlider
var _ui_scale_reset_btn: Button
var _output_lbl: Label
var _reset_btn: Button
var _confirm_reset: bool = false
var _syncing: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	GameState.display_mode = GameState.get_synced_display_mode()
	_build_ui()
	_update_panel_size()
	_refresh_controls()
	resized.connect(_on_resized)
	GameState.display_changed.connect(_on_display_changed)


func _exit_tree() -> void:
	if GameState.display_changed.is_connected(_on_display_changed):
		GameState.display_changed.disconnect(_on_display_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		SfxPlayer.play_ui_click()
		_close()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _close() -> void:
	closed.emit()
	queue_free()


func _on_resized() -> void:
	_update_panel_size()
	_refresh_output_readout()


func _on_display_changed() -> void:
	_refresh_controls()
	call_deferred("_refresh_output_readout")


func _update_panel_size() -> void:
	if _panel == null:
		return
	var vp: Vector2 = get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w: float = maxf(360.0, vp.x - 40.0)
	var max_h: float = maxf(340.0, vp.y - 40.0)
	_panel.custom_minimum_size = Vector2(
		clampf(vp.x * 0.48, minf(520.0, max_w), minf(640.0, max_w)),
		clampf(vp.y * 0.86, minf(480.0, max_h), minf(650.0, max_h))
	)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.05, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(560, 560)
	_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 14, 2, 16, 22, 18
	))
	center.add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title := UiTheme.make_label("SETTINGS & 4K DISPLAY", 21, UiTheme.ACCENT_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var done_btn := Button.new()
	done_btn.text = "DONE"
	done_btn.custom_minimum_size = Vector2(96, 36)
	UiTheme.style_button(done_btn, UiTheme.BORDER_GOLD, 13, true)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close()
	)
	hdr.add_child(done_btn)

	# Scroll body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 11)
	scroll.add_child(body)

	# Display section
	body.add_child(UiTheme.make_label("DISPLAY & RESOLUTION (UP TO 4K UHD)", 12, UiTheme.ACCENT_CYAN, true))

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	body.add_child(mode_row)
	var mode_lbl := UiTheme.make_label("Display Mode", 14, UiTheme.TEXT_IVORY)
	mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(mode_lbl)

	_mode_opt = OptionButton.new()
	_mode_opt.custom_minimum_size = Vector2(250, 34)
	_mode_opt.add_item("Windowed (Resizable)", GameState.DisplayMode.WINDOWED)
	_mode_opt.add_item("Borderless Fullscreen", GameState.DisplayMode.BORDERLESS_FULLSCREEN)
	if not OS.has_feature("web"):
		_mode_opt.add_item("Exclusive Fullscreen", GameState.DisplayMode.EXCLUSIVE_FULLSCREEN)
	UiTheme.style_option_button(_mode_opt, UiTheme.BORDER_GOLD, 13)
	_mode_opt.item_selected.connect(_on_mode_selected)
	mode_row.add_child(_mode_opt)

	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 10)
	body.add_child(res_row)
	var res_lbl := UiTheme.make_label("Resolution", 14, UiTheme.TEXT_IVORY)
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_row.add_child(res_lbl)

	_res_opt = OptionButton.new()
	_res_opt.custom_minimum_size = Vector2(250, 34)
	for i in range(GameState.RESOLUTION_PRESETS.size()):
		_res_opt.add_item(String(GameState.RESOLUTION_PRESETS[i]["label"]), i)
	UiTheme.style_option_button(_res_opt, UiTheme.BORDER_GOLD, 13)
	_res_opt.item_selected.connect(_on_res_selected)
	res_row.add_child(_res_opt)

	_res_note_lbl = UiTheme.make_label("", 11, UiTheme.TEXT_MUTED)
	_res_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_res_note_lbl)

	# UI Scale
	var scale_v := VBoxContainer.new()
	scale_v.add_theme_constant_override("separation", 4)
	body.add_child(scale_v)

	var scale_hdr := HBoxContainer.new()
	scale_v.add_child(scale_hdr)
	_ui_scale_lbl = UiTheme.make_label("UI Scale: 100%", 14, UiTheme.TEXT_SOFT)
	_ui_scale_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_hdr.add_child(_ui_scale_lbl)

	_ui_scale_reset_btn = Button.new()
	_ui_scale_reset_btn.text = "Reset 100%"
	UiTheme.style_button(_ui_scale_reset_btn, UiTheme.BORDER_SLATE, 11, false, 6, 9, 3)
	_ui_scale_reset_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.set_ui_scale(1.0)
	)
	scale_hdr.add_child(_ui_scale_reset_btn)

	_ui_scale_slider = HSlider.new()
	_ui_scale_slider.min_value = GameState.MIN_UI_SCALE
	_ui_scale_slider.max_value = GameState.MAX_UI_SCALE
	_ui_scale_slider.step = 0.05
	_ui_scale_slider.value = GameState.ui_scale
	_ui_scale_slider.value_changed.connect(_on_ui_scale_changed)
	scale_v.add_child(_ui_scale_slider)

	# Active Output readout
	var out_panel := PanelContainer.new()
	out_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.BORDER_SLATE, 8, 1, 0, 10, 6
	))
	body.add_child(out_panel)
	_output_lbl = UiTheme.make_label("", 12, UiTheme.ACCENT_CYAN)
	_output_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	out_panel.add_child(_output_lbl)

	body.add_child(HSeparator.new())

	# Audio & Soundtrack section
	body.add_child(UiTheme.make_label("SOUNDTRACK, AUDIO & EFFECTS", 12, UiTheme.ACCENT_CYAN, true))

	var mus_check := CheckButton.new()
	mus_check.text = "Background Music Enabled"
	mus_check.button_pressed = GameState.music_enabled
	mus_check.add_theme_font_size_override("font_size", 14)
	mus_check.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
	mus_check.toggled.connect(func(v: bool) -> void:
		GameState.music_enabled = v
		GameState.notify_settings_changed()
		MusicManager.refresh_music()
	)
	body.add_child(mus_check)

	var trk_row := HBoxContainer.new()
	trk_row.add_theme_constant_override("separation", 10)
	body.add_child(trk_row)
	var trk_lbl := UiTheme.make_label("Soundtrack Mode", 14, UiTheme.TEXT_IVORY)
	trk_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trk_row.add_child(trk_lbl)

	var trk_opt := OptionButton.new()
	trk_opt.custom_minimum_size = Vector2(250, 34)
	var sel_idx: int = 0
	for i in range(MusicManager.TRACKS.size()):
		var t: Dictionary = MusicManager.TRACKS[i]
		trk_opt.add_item(String(t["label"]), i)
		if String(t["id"]) == GameState.music_mode:
			sel_idx = i
	trk_opt.select(sel_idx)
	UiTheme.style_option_button(trk_opt, UiTheme.BORDER_GOLD, 13)
	trk_opt.item_selected.connect(func(idx: int) -> void:
		SfxPlayer.play_ui_click()
		if idx >= 0 and idx < MusicManager.TRACKS.size():
			GameState.music_mode = String(MusicManager.TRACKS[idx]["id"])
			GameState.notify_settings_changed()
			MusicManager.refresh_music()
	)
	trk_row.add_child(trk_opt)

	var mvol_v := VBoxContainer.new()
	mvol_v.add_theme_constant_override("separation", 4)
	body.add_child(mvol_v)
	var mvol_lbl := UiTheme.make_label("Music Volume: %d%%" % int(round(GameState.music_volume * 100.0)), 14, UiTheme.TEXT_SOFT)
	mvol_v.add_child(mvol_lbl)
	var mvol_slider := HSlider.new()
	mvol_slider.min_value = 0.0
	mvol_slider.max_value = 1.0
	mvol_slider.step = 0.05
	mvol_slider.value = GameState.music_volume
	mvol_slider.value_changed.connect(func(val: float) -> void:
		GameState.music_volume = val
		mvol_lbl.text = "Music Volume: %d%%" % int(round(val * 100.0))
		GameState.notify_settings_changed()
	)
	mvol_v.add_child(mvol_slider)

	var snd_check := CheckButton.new()
	snd_check.text = "Sound Effects Enabled"
	snd_check.button_pressed = GameState.sound_enabled
	snd_check.add_theme_font_size_override("font_size", 14)
	snd_check.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
	snd_check.toggled.connect(func(v: bool) -> void:
		GameState.sound_enabled = v
		GameState.notify_settings_changed()
		if v:
			SfxPlayer.play_ui_click()
	)
	body.add_child(snd_check)

	var vol_v := VBoxContainer.new()
	vol_v.add_theme_constant_override("separation", 4)
	body.add_child(vol_v)
	var vol_lbl := UiTheme.make_label("SFX Volume: %d%%" % int(round(GameState.sfx_volume * 100.0)), 14, UiTheme.TEXT_SOFT)
	vol_v.add_child(vol_lbl)
	var vol_slider := HSlider.new()
	vol_slider.min_value = 0.0
	vol_slider.max_value = 1.0
	vol_slider.step = 0.05
	vol_slider.value = GameState.sfx_volume
	vol_slider.value_changed.connect(func(val: float) -> void:
		GameState.sfx_volume = val
		vol_lbl.text = "SFX Volume: %d%%" % int(round(val * 100.0))
		GameState.notify_settings_changed()
	)
	vol_v.add_child(vol_slider)

	var shake_check := CheckButton.new()
	shake_check.text = "Reduce Combat Screen Shake"
	shake_check.button_pressed = GameState.reduce_shake
	shake_check.add_theme_font_size_override("font_size", 14)
	shake_check.add_theme_color_override("font_color", UiTheme.TEXT_IVORY)
	shake_check.toggled.connect(func(v: bool) -> void:
		GameState.reduce_shake = v
		GameState.notify_settings_changed()
		SfxPlayer.play_ui_click()
	)
	body.add_child(shake_check)

	var ctrl_hint := UiTheme.make_label(
		"Keybinds: [D] Key = Substitute Click (Skill Surge / Knight Strike / D-Ark Overdrive!)  •  [F11] or [Alt+Enter] = Fullscreen  •  [Esc] = Settings",
		12, UiTheme.TEXT_MUTED
	)
	ctrl_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(ctrl_hint)

	# Lifetime stats & reset footer
	root_v.add_child(HSeparator.new())
	var stats_lbl := UiTheme.make_label(
		"Total Clicks: %s  •  'D' Key Presses: %s  •  Monsters Slain: %s  •  Overdrives: %s" % [
			GameData.format_number(GameState.total_clicks),
			GameData.format_number(GameState.total_d_presses),
			GameData.format_number(GameState.monsters_slain),
			GameData.format_number(GameState.overdrives_triggered),
		],
		12, UiTheme.TEXT_MUTED
	)
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_v.add_child(stats_lbl)

	if show_reset_button:
		_reset_btn = Button.new()
		_reset_btn.text = "Reset Character Save (Start Fresh)"
		UiTheme.style_button(_reset_btn, UiTheme.ACCENT_CRIMSON, 13, false)
		_reset_btn.pressed.connect(_on_reset_pressed)
		root_v.add_child(_reset_btn)


func _refresh_controls() -> void:
	if _mode_opt == null or _res_opt == null:
		return
	_syncing = true

	var active_mode: int = GameState.display_mode
	var m_idx: int = _mode_opt.get_item_index(active_mode)
	if m_idx != -1:
		_mode_opt.select(m_idx)

	var p_idx: int = GameState.get_resolution_preset_index()
	if p_idx != -1:
		_res_opt.select(p_idx)

	var is_web: bool = OS.has_feature("web")
	var is_windowed: bool = (active_mode == GameState.DisplayMode.WINDOWED)
	_res_opt.disabled = is_web or (not is_windowed)

	if is_web:
		_res_note_lbl.text = "Browser canvas scales automatically to your display resolution."
	elif not is_windowed:
		_res_note_lbl.text = "Fullscreen renders natively at your display resolution (up to 4K UHD+). Press F11 or Alt+Enter anytime."
	else:
		_res_note_lbl.text = "Pick a preset up to 4K (3840×2160) or drag window borders freely. Press F11 / Alt+Enter for Fullscreen."

	_ui_scale_slider.set_value_no_signal(GameState.ui_scale)
	_ui_scale_lbl.text = "UI Scale: %d%%" % int(round(GameState.ui_scale * 100.0))
	_ui_scale_reset_btn.visible = absf(GameState.ui_scale - 1.0) > 0.01

	_syncing = false
	_refresh_output_readout()


func _refresh_output_readout() -> void:
	if _output_lbl == null:
		return
	var phys: Vector2i = GameState.get_active_render_resolution()
	var eff: float = GameState.get_effective_scale()
	var tier: String = ""
	if phys.x >= 3840 or phys.y >= 2160:
		tier = " (4K UHD)"
	elif phys.x >= 2560 or phys.y >= 1440:
		tier = " (QHD)"
	elif phys.x >= 1920 or phys.y >= 1080:
		tier = " (Full HD)"
	_output_lbl.text = "Active Output: %d × %d%s  •  Render Scale: %.2f×" % [phys.x, phys.y, tier, eff]


func _on_mode_selected(index: int) -> void:
	if _syncing:
		return
	SfxPlayer.play_ui_click()
	GameState.set_display_mode(_mode_opt.get_item_id(index))


func _on_res_selected(index: int) -> void:
	if _syncing:
		return
	SfxPlayer.play_ui_click()
	if index >= 0 and index < GameState.RESOLUTION_PRESETS.size():
		GameState.set_resolution(GameState.RESOLUTION_PRESETS[index]["size"])


func _on_ui_scale_changed(val: float) -> void:
	if _syncing:
		return
	GameState.set_ui_scale(val)


func _on_reset_pressed() -> void:
	SfxPlayer.play_ui_click()
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = "CLICK AGAIN TO PERMANENTLY RESET SAVE"
		UiTheme.style_button(_reset_btn, UiTheme.ACCENT_CRIMSON, 13, true)
	else:
		GameState.start_new_character()
		reset_requested.emit()
		_close()
