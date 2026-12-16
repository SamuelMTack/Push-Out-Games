class_name SettingsModal
extends Control
## Display & 4K scaling, audio, motion, fast-roll pacing, and save-reset modal for Kings Chamber.

signal closed()

var _panel: PanelContainer
var _mode_opt: OptionButton
var _res_opt: OptionButton
var _res_note_lbl: Label
var _ui_scale_lbl: Label
var _ui_scale_slider: HSlider
var _ui_scale_reset_btn: Button
var _output_lbl: Label
var _confirm_reset: bool = false
var _reset_btn: Button
var _syncing_controls: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	GameState.display_mode = GameState.get_synced_display_mode()
	_build_ui()
	_update_panel_size()
	_refresh_display_controls()
	resized.connect(_on_resized)
	GameState.display_changed.connect(_on_display_changed)


func _exit_tree() -> void:
	if GameState.display_changed.is_connected(_on_display_changed):
		GameState.display_changed.disconnect(_on_display_changed)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		SfxPlayer.play_ui_click()
		closed.emit()
		queue_free()
		var vp := get_viewport()
		if vp != null:
			vp.set_input_as_handled()


func _on_resized() -> void:
	_update_panel_size()
	_refresh_output_readout()


func _on_display_changed() -> void:
	_refresh_display_controls()
	call_deferred("_refresh_output_readout")


func _update_panel_size() -> void:
	if _panel == null:
		return
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w := maxf(320.0, vp.x - 32.0)
	var max_h := maxf(320.0, vp.y - 32.0)
	var target_w := clampf(vp.x * 0.46, minf(520.0, max_w), minf(620.0, max_w))
	var target_h := clampf(vp.y * 0.86, minf(520.0, max_h), minf(660.0, max_h))
	_panel.custom_minimum_size = Vector2(target_w, target_h)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.80)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(540, 580)
	_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_OBSIDIAN, UiThemeFactory.BORDER_GOLD, 16, 2, 18, 22, 18
	))
	center.add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	root_v.add_child(hdr)
	var title := UiThemeFactory.make_label("CHAMBER SETTINGS", 21, UiThemeFactory.ACCENT_GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "DONE"
	UiThemeFactory.style_secondary_button(close_btn, UiThemeFactory.BORDER_GOLD, 13, 8, 14, 7)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		closed.emit()
		queue_free()
	)
	hdr.add_child(close_btn)

	# Scrollable settings body so modal never clips on any scale/aspect
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var body_v := VBoxContainer.new()
	body_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_v.add_theme_constant_override("separation", 11)
	scroll.add_child(body_v)

	# --- DISPLAY & 4K RESOLUTION SECTION ---
	body_v.add_child(UiThemeFactory.make_label("DISPLAY & RESOLUTION (UP TO 4K)", 12, UiThemeFactory.ACCENT_GOLD, true))

	# Display Mode Row
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	body_v.add_child(mode_row)
	var mode_lbl := UiThemeFactory.make_label("Display Mode", 14, UiThemeFactory.TEXT_IVORY)
	mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(mode_lbl)

	_mode_opt = OptionButton.new()
	_mode_opt.custom_minimum_size = Vector2(250, 34)
	_mode_opt.add_item("Windowed (Resizable)", GameState.DisplayMode.WINDOWED)
	_mode_opt.add_item("Borderless Fullscreen", GameState.DisplayMode.BORDERLESS_FULLSCREEN)
	if not OS.has_feature("web"):
		_mode_opt.add_item("Exclusive Fullscreen", GameState.DisplayMode.EXCLUSIVE_FULLSCREEN)
	UiThemeFactory.style_option_button(_mode_opt, UiThemeFactory.BORDER_GOLD, 13, 8, 12, 6)
	_mode_opt.item_selected.connect(_on_display_mode_selected)
	mode_row.add_child(_mode_opt)

	# Window Resolution Row
	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 10)
	body_v.add_child(res_row)
	var res_lbl := UiThemeFactory.make_label("Resolution", 14, UiThemeFactory.TEXT_IVORY)
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_row.add_child(res_lbl)

	_res_opt = OptionButton.new()
	_res_opt.custom_minimum_size = Vector2(250, 34)
	for i in range(GameState.RESOLUTION_PRESETS.size()):
		_res_opt.add_item(String(GameState.RESOLUTION_PRESETS[i]["label"]), i)
	UiThemeFactory.style_option_button(_res_opt, UiThemeFactory.BORDER_GOLD, 13, 8, 12, 6)
	_res_opt.item_selected.connect(_on_resolution_selected)
	res_row.add_child(_res_opt)

	_res_note_lbl = UiThemeFactory.make_label("", 11, UiThemeFactory.TEXT_MUTED)
	_res_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_v.add_child(_res_note_lbl)

	# UI Scale Slider
	var scale_v := VBoxContainer.new()
	scale_v.add_theme_constant_override("separation", 4)
	body_v.add_child(scale_v)

	var scale_hdr := HBoxContainer.new()
	scale_hdr.add_theme_constant_override("separation", 8)
	scale_v.add_child(scale_hdr)

	_ui_scale_lbl = UiThemeFactory.make_label("UI Scale: %d%%" % int(round(GameState.ui_scale * 100.0)), 14, UiThemeFactory.TEXT_WARM)
	_ui_scale_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_hdr.add_child(_ui_scale_lbl)

	_ui_scale_reset_btn = Button.new()
	_ui_scale_reset_btn.text = "Reset 100%"
	UiThemeFactory.style_secondary_button(_ui_scale_reset_btn, UiThemeFactory.BORDER_IRON, 11, 7, 9, 3)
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

	var scale_hint := UiThemeFactory.make_label(
		"Lower for extra workspace on 1440p / 4K screens; raise for larger text.",
		11, UiThemeFactory.TEXT_MUTED
	)
	scale_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scale_v.add_child(scale_hint)

	# Live Active Output Strip
	var out_panel := PanelContainer.new()
	out_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(
		UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_IRON, 9, 1, 0, 10, 6
	))
	body_v.add_child(out_panel)
	_output_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.ACCENT_CYAN)
	_output_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_output_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out_panel.add_child(_output_lbl)

	body_v.add_child(HSeparator.new())

	# --- AUDIO & GAMEPLAY SECTION ---
	body_v.add_child(UiThemeFactory.make_label("AUDIO & GAMEPLAY", 12, UiThemeFactory.ACCENT_GOLD, true))

	# Sound Toggle
	var snd_check := CheckButton.new()
	snd_check.text = "Sound Effects Enabled"
	snd_check.button_pressed = GameState.sound_enabled
	snd_check.add_theme_font_size_override("font_size", 14)
	snd_check.add_theme_color_override("font_color", UiThemeFactory.TEXT_IVORY)
	snd_check.toggled.connect(func(v: bool) -> void:
		GameState.sound_enabled = v
		GameState.notify_settings_changed()
		if v:
			SfxPlayer.play_ui_click()
	)
	body_v.add_child(snd_check)

	# Volume Slider
	var vol_v := VBoxContainer.new()
	vol_v.add_theme_constant_override("separation", 4)
	body_v.add_child(vol_v)
	var vol_lbl := UiThemeFactory.make_label("SFX Volume: %d%%" % int(round(GameState.sfx_volume * 100.0)), 14, UiThemeFactory.TEXT_WARM)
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

	# Fast Tumbler Rolls
	var fast_check := CheckButton.new()
	fast_check.text = "Fast Tumbler Rolls (Snappier Pacing)"
	fast_check.button_pressed = GameState.fast_rolls
	fast_check.add_theme_font_size_override("font_size", 14)
	fast_check.add_theme_color_override("font_color", UiThemeFactory.TEXT_IVORY)
	fast_check.toggled.connect(func(v: bool) -> void:
		GameState.fast_rolls = v
		GameState.notify_settings_changed()
		SfxPlayer.play_ui_click()
	)
	body_v.add_child(fast_check)

	# Reduce Screen Shake
	var shake_check := CheckButton.new()
	shake_check.text = "Reduce Screen Shake"
	shake_check.button_pressed = GameState.reduce_shake
	shake_check.add_theme_font_size_override("font_size", 14)
	shake_check.add_theme_color_override("font_color", UiThemeFactory.TEXT_IVORY)
	shake_check.toggled.connect(func(v: bool) -> void:
		GameState.reduce_shake = v
		GameState.notify_settings_changed()
		SfxPlayer.play_ui_click()
	)
	body_v.add_child(shake_check)

	# Footer
	root_v.add_child(HSeparator.new())

	# Lifetime stats line
	var stats_lbl := UiThemeFactory.make_label(
		"Best Doorway: %d  •  Total Runs: %d  •  Locks Picked: %d" % [GameState.best_doorway, GameState.total_runs, GameState.total_unlocks],
		12, UiThemeFactory.TEXT_MUTED
	)
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(stats_lbl)

	# Reset Save (2-click confirm)
	_reset_btn = Button.new()
	_reset_btn.text = "Reset Permanent Progress & Tokens"
	UiThemeFactory.style_secondary_button(_reset_btn, UiThemeFactory.ACCENT_CRIMSON, 13, 8, 12, 8)
	_reset_btn.pressed.connect(_on_reset_pressed)
	root_v.add_child(_reset_btn)


func _refresh_display_controls() -> void:
	if _mode_opt == null or _res_opt == null:
		return
	_syncing_controls = true

	var active_mode: int = GameState.display_mode
	var mode_idx: int = _mode_opt.get_item_index(active_mode)
	if mode_idx != -1:
		_mode_opt.select(mode_idx)

	var preset_idx: int = GameState.get_resolution_preset_index()
	if preset_idx != -1:
		_res_opt.select(preset_idx)

	var is_web: bool = OS.has_feature("web")
	var is_windowed: bool = (active_mode == GameState.DisplayMode.WINDOWED)
	_res_opt.disabled = is_web or (not is_windowed)

	if is_web:
		_res_note_lbl.text = "Browser canvas scales automatically to your display resolution."
	elif not is_windowed:
		_res_note_lbl.text = "Fullscreen renders at native display resolution (up to 4K+). Press F11 or Alt+Enter anytime."
	else:
		_res_note_lbl.text = "Select a preset up to 4K (3840×2160) or drag window edges freely. Press F11 / Alt+Enter for Fullscreen."

	_ui_scale_slider.set_value_no_signal(GameState.ui_scale)
	_ui_scale_lbl.text = "UI Scale: %d%%" % int(round(GameState.ui_scale * 100.0))
	_ui_scale_reset_btn.visible = absf(GameState.ui_scale - 1.0) > 0.01

	_syncing_controls = false
	_refresh_output_readout()


func _refresh_output_readout() -> void:
	if _output_lbl == null:
		return
	var phys: Vector2i = GameState.get_active_render_resolution()
	var eff_scale: float = GameState.get_effective_scale()
	var tier_tag: String = ""
	if phys.x >= 3840 or phys.y >= 2160:
		tier_tag = " (4K UHD)"
	elif phys.x >= 2560 or phys.y >= 1440:
		tier_tag = " (QHD)"
	elif phys.x >= 1920 or phys.y >= 1080:
		tier_tag = " (Full HD)"
	_output_lbl.text = "Active Output: %d × %d%s  •  Render Scale: %.2f×" % [phys.x, phys.y, tier_tag, eff_scale]


func _on_display_mode_selected(index: int) -> void:
	if _syncing_controls:
		return
	SfxPlayer.play_ui_click()
	var mode_id: int = _mode_opt.get_item_id(index)
	GameState.set_display_mode(mode_id)


func _on_resolution_selected(index: int) -> void:
	if _syncing_controls:
		return
	SfxPlayer.play_ui_click()
	if index >= 0 and index < GameState.RESOLUTION_PRESETS.size():
		var target_size: Vector2i = GameState.RESOLUTION_PRESETS[index]["size"]
		GameState.set_resolution(target_size)


func _on_ui_scale_changed(val: float) -> void:
	if _syncing_controls:
		return
	GameState.set_ui_scale(val)


func _on_reset_pressed() -> void:
	SfxPlayer.play_ui_click()
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = "CLICK AGAIN TO CONFIRM FULL RESET"
		UiThemeFactory.style_primary_button(_reset_btn, UiThemeFactory.ACCENT_CRIMSON, 13, 8, 12, 8)
	else:
		GameState.reset_progress()
		_confirm_reset = false
		_reset_btn.text = "Progress Cleared!"
		UiThemeFactory.style_secondary_button(_reset_btn, UiThemeFactory.BORDER_IRON, 13, 8, 12, 8)
