class_name OptionsModal
extends Control
## Responsive Display (up to 4K 3840x2160), UI Scale, Music Track, and Audio Options modal.

signal closed()
signal restart_requested()

var show_restart_button: bool = true

var _panel: PanelContainer
var _mode_opt: OptionButton
var _res_opt: OptionButton
var _res_note_lbl: Label
var _ui_scale_lbl: Label
var _ui_scale_slider: HSlider
var _ui_scale_reset_btn: Button
var _output_lbl: Label
var _track_opt: OptionButton
var _music_lbl: Label
var _music_slider: HSlider
var _sfx_lbl: Label
var _sfx_slider: HSlider
var _restart_btn: Button
var _confirm_restart: bool = false
var _syncing: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	DisplaySettings.display_mode = DisplaySettings.get_synced_display_mode()
	_build_ui()
	_update_panel_size()
	_refresh_controls()
	resized.connect(_on_resized)
	DisplaySettings.display_changed.connect(_on_display_changed)


func _exit_tree() -> void:
	if DisplaySettings.display_changed.is_connected(_on_display_changed):
		DisplaySettings.display_changed.disconnect(_on_display_changed)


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
	var target_w: float = clampf(vp.x * 0.50, minf(520.0, max_w), minf(640.0, max_w))
	var target_h: float = clampf(vp.y * 0.86, minf(480.0, max_h), minf(660.0, max_h))
	_panel.custom_minimum_size = Vector2(target_w, target_h)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.04, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(560, 560)
	_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_PURPLE, 14, 2, 16, 22, 18
	))
	center.add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_v.add_child(hdr)

	var title := UiTheme.make_label("OPTIONS & 4K DISPLAY", 22, UiTheme.ACCENT_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var done_btn := Button.new()
	done_btn.text = "DONE"
	done_btn.custom_minimum_size = Vector2(96, 38)
	UiTheme.style_button(done_btn, UiTheme.BORDER_GOLD, 14, true)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close()
	)
	hdr.add_child(done_btn)

	# Scrollable body so controls never clip at any scale or aspect ratio
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 11)
	scroll.add_child(body)

	# --- DISPLAY & 4K SCALING ---
	body.add_child(UiTheme.make_label("DISPLAY & RESOLUTION (UP TO 4K UHD)", 12, UiTheme.ACCENT_CYAN, true))

	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	body.add_child(mode_row)
	var mode_lbl := UiTheme.make_label("Display Mode", 14, UiTheme.TEXT_PRIMARY)
	mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(mode_lbl)

	_mode_opt = OptionButton.new()
	_mode_opt.custom_minimum_size = Vector2(250, 34)
	_mode_opt.add_item("Windowed (Resizable)", DisplaySettings.DisplayMode.WINDOWED)
	_mode_opt.add_item("Borderless Fullscreen", DisplaySettings.DisplayMode.BORDERLESS_FULLSCREEN)
	if not OS.has_feature("web"):
		_mode_opt.add_item("Exclusive Fullscreen", DisplaySettings.DisplayMode.EXCLUSIVE_FULLSCREEN)
	UiTheme.style_option_button(_mode_opt, UiTheme.BORDER_PURPLE, 13)
	_mode_opt.item_selected.connect(_on_display_mode_selected)
	mode_row.add_child(_mode_opt)

	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 10)
	body.add_child(res_row)
	var res_lbl := UiTheme.make_label("Resolution", 14, UiTheme.TEXT_PRIMARY)
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_row.add_child(res_lbl)

	_res_opt = OptionButton.new()
	_res_opt.custom_minimum_size = Vector2(250, 34)
	for i in range(DisplaySettings.RESOLUTION_PRESETS.size()):
		_res_opt.add_item(String(DisplaySettings.RESOLUTION_PRESETS[i]["label"]), i)
	UiTheme.style_option_button(_res_opt, UiTheme.BORDER_PURPLE, 13)
	_res_opt.item_selected.connect(_on_resolution_selected)
	res_row.add_child(_res_opt)

	_res_note_lbl = UiTheme.make_label("", 12, UiTheme.TEXT_MUTED)
	_res_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_res_note_lbl)

	# UI Scale slider
	var scale_v := VBoxContainer.new()
	scale_v.add_theme_constant_override("separation", 4)
	body.add_child(scale_v)

	var scale_hdr := HBoxContainer.new()
	scale_hdr.add_theme_constant_override("separation", 8)
	scale_v.add_child(scale_hdr)

	_ui_scale_lbl = UiTheme.make_label("UI Scale: 100%", 14, UiTheme.TEXT_SOFT)
	_ui_scale_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_hdr.add_child(_ui_scale_lbl)

	_ui_scale_reset_btn = Button.new()
	_ui_scale_reset_btn.text = "Reset 100%"
	UiTheme.style_button(_ui_scale_reset_btn, UiTheme.BORDER_SLATE, 11, false, 6, 9, 3)
	_ui_scale_reset_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		DisplaySettings.set_ui_scale(1.0)
	)
	scale_hdr.add_child(_ui_scale_reset_btn)

	_ui_scale_slider = HSlider.new()
	_ui_scale_slider.min_value = DisplaySettings.MIN_UI_SCALE
	_ui_scale_slider.max_value = DisplaySettings.MAX_UI_SCALE
	_ui_scale_slider.step = 0.05
	_ui_scale_slider.value = DisplaySettings.ui_scale
	_ui_scale_slider.value_changed.connect(_on_ui_scale_changed)
	scale_v.add_child(_ui_scale_slider)

	var scale_hint := UiTheme.make_label(
		"Lower for wider arena space on 1440p / 4K displays; raise for larger HUD text.",
		11, UiTheme.TEXT_MUTED
	)
	scale_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scale_v.add_child(scale_hint)

	# Live output strip
	var out_panel := PanelContainer.new()
	out_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_CARD, UiTheme.BORDER_SLATE, 8, 1, 0, 10, 6
	))
	body.add_child(out_panel)
	_output_lbl = UiTheme.make_label("", 12, UiTheme.ACCENT_CYAN)
	_output_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_output_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out_panel.add_child(_output_lbl)

	body.add_child(HSeparator.new())

	# --- AUDIO & SOUNDTRACK ---
	body.add_child(UiTheme.make_label("AUDIO & SOUNDTRACK", 12, UiTheme.ACCENT_CYAN, true))

	var track_row := HBoxContainer.new()
	track_row.add_theme_constant_override("separation", 10)
	body.add_child(track_row)
	var track_lbl := UiTheme.make_label("Music Track", 14, UiTheme.TEXT_PRIMARY)
	track_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_row.add_child(track_lbl)

	_track_opt = OptionButton.new()
	_track_opt.custom_minimum_size = Vector2(250, 34)
	for i in range(DisplaySettings.MUSIC_TRACKS.size()):
		_track_opt.add_item(String(DisplaySettings.MUSIC_TRACKS[i]["label"]), i)
	UiTheme.style_option_button(_track_opt, UiTheme.BORDER_PURPLE, 13)
	_track_opt.item_selected.connect(_on_track_selected)
	track_row.add_child(_track_opt)

	var music_v := VBoxContainer.new()
	music_v.add_theme_constant_override("separation", 4)
	body.add_child(music_v)
	_music_lbl = UiTheme.make_label("Music Volume: 70%", 14, UiTheme.TEXT_SOFT)
	music_v.add_child(_music_lbl)
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value = DisplaySettings.music_volume
	_music_slider.value_changed.connect(_on_music_volume_changed)
	music_v.add_child(_music_slider)

	var sfx_v := VBoxContainer.new()
	sfx_v.add_theme_constant_override("separation", 4)
	body.add_child(sfx_v)
	_sfx_lbl = UiTheme.make_label("SFX Volume: 85%", 14, UiTheme.TEXT_SOFT)
	sfx_v.add_child(_sfx_lbl)
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value = DisplaySettings.sfx_volume
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	sfx_v.add_child(_sfx_slider)

	body.add_child(HSeparator.new())

	# Controls summary
	var controls_lbl := UiTheme.make_label(
		"Controls: Drag pin-to-pin to weave silk  •  Click trapped bugs to collect  •  Right-Click strand to snip  •  S = Shop  •  F11 / Alt+Enter = Fullscreen",
		12, UiTheme.TEXT_MUTED
	)
	controls_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(controls_lbl)

	# Footer
	if show_restart_button:
		root_v.add_child(HSeparator.new())
		_restart_btn = Button.new()
		_restart_btn.text = "Restart Run (Reset to Level 1)"
		UiTheme.style_button(_restart_btn, UiTheme.ACCENT_CRIMSON, 13, false)
		_restart_btn.pressed.connect(_on_restart_pressed)
		root_v.add_child(_restart_btn)


func _refresh_controls() -> void:
	if _mode_opt == null or _res_opt == null:
		return
	_syncing = true

	var active_mode: int = DisplaySettings.display_mode
	var mode_idx: int = _mode_opt.get_item_index(active_mode)
	if mode_idx != -1:
		_mode_opt.select(mode_idx)

	var preset_idx: int = DisplaySettings.get_resolution_preset_index()
	if preset_idx != -1:
		_res_opt.select(preset_idx)

	var is_web: bool = OS.has_feature("web")
	var is_windowed: bool = (active_mode == DisplaySettings.DisplayMode.WINDOWED)
	_res_opt.disabled = is_web or (not is_windowed)

	if is_web:
		_res_note_lbl.text = "Browser canvas scales automatically to your display resolution."
	elif not is_windowed:
		_res_note_lbl.text = "Fullscreen renders natively at your display resolution (up to 4K UHD+). Press F11 or Alt+Enter anytime."
	else:
		_res_note_lbl.text = "Choose a preset up to 4K (3840×2160) or drag window edges freely. Press F11 / Alt+Enter for Fullscreen."

	_ui_scale_slider.set_value_no_signal(DisplaySettings.ui_scale)
	_ui_scale_lbl.text = "UI Scale: %d%%" % int(round(DisplaySettings.ui_scale * 100.0))
	_ui_scale_reset_btn.visible = absf(DisplaySettings.ui_scale - 1.0) > 0.01

	if _track_opt != null:
		var t_idx: int = _track_opt.get_item_index(DisplaySettings.music_track_index)
		if t_idx != -1:
			_track_opt.select(t_idx)

	_music_slider.set_value_no_signal(DisplaySettings.music_volume)
	_music_lbl.text = "Music Volume: %d%%" % int(round(DisplaySettings.music_volume * 100.0))
	_sfx_slider.set_value_no_signal(DisplaySettings.sfx_volume)
	_sfx_lbl.text = "SFX Volume: %d%%" % int(round(DisplaySettings.sfx_volume * 100.0))

	_syncing = false
	_refresh_output_readout()


func _refresh_output_readout() -> void:
	if _output_lbl == null:
		return
	var phys: Vector2i = DisplaySettings.get_active_render_resolution()
	var eff_scale: float = DisplaySettings.get_effective_scale()
	var tier_tag: String = ""
	if phys.x >= 3840 or phys.y >= 2160:
		tier_tag = " (4K UHD)"
	elif phys.x >= 2560 or phys.y >= 1440:
		tier_tag = " (QHD)"
	elif phys.x >= 1920 or phys.y >= 1080:
		tier_tag = " (Full HD)"
	_output_lbl.text = "Active Output: %d × %d%s  •  Render Scale: %.2f×" % [phys.x, phys.y, tier_tag, eff_scale]


func _on_display_mode_selected(index: int) -> void:
	if _syncing:
		return
	SfxPlayer.play_ui_click()
	var mode_id: int = _mode_opt.get_item_id(index)
	DisplaySettings.set_display_mode(mode_id)


func _on_resolution_selected(index: int) -> void:
	if _syncing:
		return
	SfxPlayer.play_ui_click()
	if index >= 0 and index < DisplaySettings.RESOLUTION_PRESETS.size():
		var target_size: Vector2i = DisplaySettings.RESOLUTION_PRESETS[index]["size"]
		DisplaySettings.set_resolution(target_size)


func _on_ui_scale_changed(val: float) -> void:
	if _syncing:
		return
	DisplaySettings.set_ui_scale(val)


func _on_track_selected(index: int) -> void:
	if _syncing:
		return
	SfxPlayer.play_ui_click()
	DisplaySettings.set_music_track(index)


func _on_music_volume_changed(val: float) -> void:
	if _syncing:
		return
	_music_lbl.text = "Music Volume: %d%%" % int(round(val * 100.0))
	DisplaySettings.set_music_volume(val)


func _on_sfx_volume_changed(val: float) -> void:
	if _syncing:
		return
	_sfx_lbl.text = "SFX Volume: %d%%" % int(round(val * 100.0))
	DisplaySettings.set_sfx_volume(val)
	SfxPlayer.play_ui_click()


func _on_restart_pressed() -> void:
	SfxPlayer.play_ui_click()
	if not _confirm_restart:
		_confirm_restart = true
		_restart_btn.text = "Click Again to Confirm Restart"
		UiTheme.style_button(_restart_btn, UiTheme.ACCENT_CRIMSON, 13, true)
	else:
		restart_requested.emit()
		_close()
