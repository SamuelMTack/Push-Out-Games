class_name SettingsModal
extends Control
## Responsive 4K Display (up to 3840x2160), UI Scale, Audio, Gameplay Visuals & Save modal for Geode Smasher.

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
var _sfx_lbl: Label
var _sfx_slider: HSlider
var _shake_chk: CheckButton
var _hints_chk: CheckButton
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
		clampf(vp.y * 0.86, minf(480.0, max_h), minf(640.0, max_h))
	)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.78)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(560, 560)
	_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.BG_PANEL, UiTheme.BORDER_GOLD, 16, 2, 18, 22, 18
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

	# DISPLAY SECTION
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
	var res_lbl := UiTheme.make_label("Window Resolution", 14, UiTheme.TEXT_IVORY)
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_row.add_child(res_lbl)

	_res_opt = OptionButton.new()
	_res_opt.custom_minimum_size = Vector2(250, 34)
	for i in range(GameState.RESOLUTION_PRESETS.size()):
		_res_opt.add_item(String(GameState.RESOLUTION_PRESETS[i]["label"]), i)
	UiTheme.style_option_button(_res_opt, UiTheme.BORDER_CYAN, 13)
	_res_opt.item_selected.connect(_on_res_selected)
	res_row.add_child(_res_opt)

	_res_note_lbl = UiTheme.make_label("Fullscreen renders natively at your monitor's full resolution (including 4K).", 11, UiTheme.TEXT_MUTED)
	_res_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_res_note_lbl)

	var scale_row := HBoxContainer.new()
	scale_row.add_theme_constant_override("separation", 10)
	body.add_child(scale_row)
	_ui_scale_lbl = UiTheme.make_label("UI Scale: 100%", 14, UiTheme.TEXT_IVORY)
	_ui_scale_lbl.custom_minimum_size = Vector2(138, 0)
	scale_row.add_child(_ui_scale_lbl)

	_ui_scale_slider = HSlider.new()
	_ui_scale_slider.min_value = GameState.MIN_UI_SCALE
	_ui_scale_slider.max_value = GameState.MAX_UI_SCALE
	_ui_scale_slider.step = 0.05
	_ui_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ui_scale_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_ui_scale_slider.value_changed.connect(_on_ui_scale_changed)
	scale_row.add_child(_ui_scale_slider)

	_ui_scale_reset_btn = Button.new()
	_ui_scale_reset_btn.text = "100%"
	_ui_scale_reset_btn.custom_minimum_size = Vector2(62, 30)
	UiTheme.style_button(_ui_scale_reset_btn, UiTheme.BORDER_SLATE, 12)
	_ui_scale_reset_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.set_ui_scale(1.0)
		_refresh_controls()
	)
	scale_row.add_child(_ui_scale_reset_btn)

	_output_lbl = UiTheme.make_label("", 11, UiTheme.ACCENT_EMERALD)
	body.add_child(_output_lbl)

	# AUDIO & GAMEPLAY SECTION
	body.add_child(HSeparator.new())
	body.add_child(UiTheme.make_label("AUDIO & LAPIDARY FEEL", 12, UiTheme.ACCENT_AMETHYST, true))

	var sfx_row := HBoxContainer.new()
	sfx_row.add_theme_constant_override("separation", 10)
	body.add_child(sfx_row)
	_sfx_lbl = UiTheme.make_label("Sound FX: 85%", 14, UiTheme.TEXT_IVORY)
	_sfx_lbl.custom_minimum_size = Vector2(138, 0)
	sfx_row.add_child(_sfx_lbl)

	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sfx_slider.value_changed.connect(_on_sfx_changed)
	sfx_row.add_child(_sfx_slider)

	var test_btn := Button.new()
	test_btn.text = "TEST"
	test_btn.custom_minimum_size = Vector2(62, 30)
	UiTheme.style_button(test_btn, UiTheme.BORDER_AMETHYST, 12)
	test_btn.pressed.connect(func() -> void:
		SfxPlayer.play_vein_crit(3)
	)
	sfx_row.add_child(test_btn)

	var shake_row := HBoxContainer.new()
	body.add_child(shake_row)
	var shake_lbl := UiTheme.make_label("Impact Screen Shake", 14, UiTheme.TEXT_IVORY)
	shake_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shake_row.add_child(shake_lbl)
	_shake_chk = CheckButton.new()
	_shake_chk.toggled.connect(func(on: bool) -> void:
		if _syncing:
			return
		GameState.screen_shake_enabled = on
		GameState.notify_settings_changed()
		SfxPlayer.play_ui_click()
	)
	shake_row.add_child(_shake_chk)

	var hints_row := HBoxContainer.new()
	body.add_child(hints_row)
	var hints_lbl := UiTheme.make_label("Show Click-Zone Guides on Geode", 14, UiTheme.TEXT_IVORY)
	hints_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hints_row.add_child(hints_lbl)
	_hints_chk = CheckButton.new()
	_hints_chk.toggled.connect(func(on: bool) -> void:
		if _syncing:
			return
		GameState.show_zone_hints = on
		GameState.notify_settings_changed()
		SfxPlayer.play_ui_click()
	)
	hints_row.add_child(_hints_chk)

	# SAVE DATA SECTION
	if show_reset_button:
		body.add_child(HSeparator.new())
		body.add_child(UiTheme.make_label("SAVE DATA", 12, UiTheme.ACCENT_ROSE, true))
		var reset_row := HBoxContainer.new()
		reset_row.add_theme_constant_override("separation", 10)
		body.add_child(reset_row)
		var r_desc := UiTheme.make_label("Wipe all Carat Coins, Upgrades, Gem Vault & Codex progress.", 12, UiTheme.TEXT_MUTED)
		r_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reset_row.add_child(r_desc)

		_reset_btn = Button.new()
		_reset_btn.text = "RESET SAVE"
		_reset_btn.custom_minimum_size = Vector2(142, 34)
		UiTheme.style_button(_reset_btn, UiTheme.BORDER_ROSE, 12)
		_reset_btn.pressed.connect(_on_reset_pressed)
		reset_row.add_child(_reset_btn)

	# Shortcuts footnote
	var foot := UiTheme.make_label("Shortcuts: [F11 / Alt+Enter] Fullscreen  •  [Space] Seismic Slam / Next Geode  •  [G] Gem Vault  •  [1–6] Upgrades", 11, UiTheme.TEXT_MUTED)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_v.add_child(foot)


func _refresh_controls() -> void:
	_syncing = true
	var mode_idx := _mode_opt.get_item_index(GameState.display_mode)
	if mode_idx >= 0:
		_mode_opt.select(mode_idx)
	var res_idx := GameState.get_resolution_preset_index()
	if res_idx >= 0:
		_res_opt.select(res_idx)
	_res_opt.disabled = (GameState.display_mode != GameState.DisplayMode.WINDOWED)
	_ui_scale_slider.value = GameState.ui_scale
	_ui_scale_lbl.text = "UI Scale: %d%%" % int(round(GameState.ui_scale * 100.0))
	_sfx_slider.value = GameState.sfx_volume
	_sfx_lbl.text = "Sound FX: %d%%" % int(round(GameState.sfx_volume * 100.0))
	_shake_chk.button_pressed = GameState.screen_shake_enabled
	_hints_chk.button_pressed = GameState.show_zone_hints
	_syncing = false
	_refresh_output_readout()


func _refresh_output_readout() -> void:
	if _output_lbl == null:
		return
	var phys := GameState.get_active_render_resolution()
	_output_lbl.text = "Active Output: %d × %d px  •  UI Scale %d%%" % [
		phys.x, phys.y, int(round(GameState.ui_scale * 100.0))
	]


func _on_mode_selected(index: int) -> void:
	if _syncing:
		return
	SfxPlayer.play_ui_click()
	var mode_id := _mode_opt.get_item_id(index)
	GameState.set_display_mode(mode_id)


func _on_res_selected(index: int) -> void:
	if _syncing:
		return
	SfxPlayer.play_ui_click()
	if index >= 0 and index < GameState.RESOLUTION_PRESETS.size():
		GameState.set_resolution(GameState.RESOLUTION_PRESETS[index]["size"])


func _on_ui_scale_changed(val: float) -> void:
	if _syncing:
		return
	_ui_scale_lbl.text = "UI Scale: %d%%" % int(round(val * 100.0))
	GameState.set_ui_scale(val)


func _on_sfx_changed(val: float) -> void:
	if _syncing:
		return
	GameState.sfx_volume = val
	_sfx_lbl.text = "Sound FX: %d%%" % int(round(val * 100.0))
	GameState.notify_settings_changed()


func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = "CONFIRM WIPE?"
		UiTheme.style_button(_reset_btn, UiTheme.BORDER_ROSE, 12, true)
		SfxPlayer.play_error()
		return
	SfxPlayer.play_ui_click()
	GameState.reset_progress()
	reset_requested.emit()
	_close()
