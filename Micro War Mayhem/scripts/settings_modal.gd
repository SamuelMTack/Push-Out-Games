class_name SettingsModal
extends Control
## Tactical Settings, Difficulty, Map Biome selector, Audio & Save Reset modal.

signal progress_reset()
signal closed()

var _diff_btns: Array[Button] = []
var _biome_btns: Array[Button] = []
var _toggle_btns: Dictionary = {}
var _vol_slider: HSlider
var _vol_lbl: Label
var _reset_btn: Button
var _reset_armed: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	GameState.settings_changed.connect(refresh)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			SfxPlayer.play_ui_click()
			close_modal()
			get_viewport().set_input_as_handled()


func open_modal() -> void:
	_reset_armed = false
	visible = true
	refresh()


func close_modal() -> void:
	_reset_armed = false
	visible = false
	closed.emit()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.05, 0.84)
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

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 12, 1, 24, 24, 20))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)

	var title := Label.new()
	title.text = "COMMAND & BATTLE SETTINGS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(close_btn, 7, 12, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(close_btn)

	# Difficulty
	var d_lbl := Label.new()
	d_lbl.text = "AI COMMANDER DIFFICULTY"
	d_lbl.add_theme_font_size_override("font_size", 10)
	d_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(d_lbl)

	var d_row := HBoxContainer.new()
	d_row.add_theme_constant_override("separation", 8)
	vb.add_child(d_row)

	_diff_btns.clear()
	for i in range(GameState.DIFFICULTIES.size()):
		var d: Dictionary = GameState.DIFFICULTIES[i]
		var b := Button.new()
		b.text = str(d["name"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		var cap_i: int = i
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_difficulty(cap_i)
		)
		d_row.add_child(b)
		_diff_btns.append(b)

	# Biome Preference
	var b_lbl := Label.new()
	b_lbl.text = "MAP THEATER BIOME (APPLIES ON NEW / REROLL MAP)"
	b_lbl.add_theme_font_size_override("font_size", 10)
	b_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(b_lbl)

	var b_row := HBoxContainer.new()
	b_row.add_theme_constant_override("separation", 6)
	vb.add_child(b_row)

	var biome_names: Array[String] = ["RANDOM", "NORMANDY", "CROSSROADS", "CANYON"]
	_biome_btns.clear()
	for i in range(biome_names.size()):
		var bb := Button.new()
		bb.text = biome_names[i]
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.focus_mode = Control.FOCUS_NONE
		var cap_b: int = i - 1
		bb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_biome_choice(cap_b)
		)
		b_row.add_child(bb)
		_biome_btns.append(bb)

	# Volume Slider
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	vb.add_child(vol_row)

	var vl := Label.new()
	vl.text = "Combat SFX Volume"
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vl.add_theme_font_size_override("font_size", 13)
	vl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vol_row.add_child(vl)

	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.custom_minimum_size = Vector2(180.0, 20.0)
	_vol_slider.focus_mode = Control.FOCUS_NONE
	_vol_slider.value_changed.connect(func(v: float) -> void:
		GameState.sfx_volume = clampf(v, 0.0, 1.0)
		GameState.save_progress()
		if _vol_lbl != null:
			_vol_lbl.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
	)
	vol_row.add_child(_vol_slider)

	_vol_lbl = Label.new()
	_vol_lbl.custom_minimum_size = Vector2(40.0, 0.0)
	_vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_lbl.add_theme_font_size_override("font_size", 12)
	_vol_lbl.add_theme_color_override("font_color", UiThemeFactory.BRASS_GOLD)
	vol_row.add_child(_vol_lbl)

	_add_toggle_row(vb, &"sound", "Combat Audio", "Rifles, MG bursts, tripod clanks, grenades & bugles")
	_add_toggle_row(vb, &"particles", "Battle Sparks & Debris", "Shrapnel bursts, muzzle blasts & building rubble")
	_add_toggle_row(vb, &"screen_shake", "Explosion Screen Shake", "Camera punch on grenade blasts & building collapses")
	_add_toggle_row(vb, &"cover_hints", "Cover Preview Dots", "Show CoH cover snap dots when hovering tank traps/wrecks")
	_add_toggle_row(vb, &"mg_arcs", "MG Firing Cones", "Display 72° firing arcs for deployed Machine Gunners")

	var sep := HSeparator.new()
	vb.add_child(sep)

	var foot := HBoxContainer.new()
	vb.add_child(foot)

	var r_note := Label.new()
	r_note.text = "Reset Command Stars, Doctrine Upgrades & Career Record:"
	r_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_note.add_theme_font_size_override("font_size", 11)
	r_note.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	foot.add_child(r_note)

	_reset_btn = Button.new()
	_reset_btn.text = "RESET SAVE"
	_reset_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_reset_btn, 7, 12, 5, 11, UiThemeFactory.AXIS_RED, Color("#2A1417"))
	_reset_btn.pressed.connect(_on_reset_pressed)
	foot.add_child(_reset_btn)


func _add_toggle_row(parent: VBoxContainer, key: StringName, title_txt: String, sub_txt: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	row.add_child(info)

	var l1 := Label.new()
	l1.text = title_txt
	l1.add_theme_font_size_override("font_size", 12)
	l1.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	info.add_child(l1)

	var l2 := Label.new()
	l2.text = sub_txt
	l2.add_theme_font_size_override("font_size", 10)
	l2.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	info.add_child(l2)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(72.0, 26.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.toggle_setting(key)
	)
	row.add_child(btn)
	_toggle_btns[key] = btn


func _on_reset_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		SfxPlayer.play_ui_click()
		_reset_btn.text = "CONFIRM RESET?"
		UiThemeFactory.style_primary_button(_reset_btn, 7, 12, 5, 11, UiThemeFactory.AXIS_RED, false)
	else:
		_reset_armed = false
		SfxPlayer.play_defeat()
		GameState.reset_all_progress()
		progress_reset.emit()
		refresh()


func refresh() -> void:
	if _vol_slider == null:
		return
	for i in range(_diff_btns.size()):
		var d: Dictionary = GameState.DIFFICULTIES[i]
		UiThemeFactory.style_pill_toggle(_diff_btns[i], GameState.difficulty == i, d["accent"] as Color, 11, 10, 5)
	for i in range(_biome_btns.size()):
		UiThemeFactory.style_pill_toggle(_biome_btns[i], GameState.biome_choice == (i - 1), UiThemeFactory.BRASS_GOLD, 10, 8, 5)

	_vol_slider.set_value_no_signal(GameState.sfx_volume)
	_vol_lbl.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))

	_style_toggle(&"sound", GameState.sound_enabled)
	_style_toggle(&"particles", GameState.particles_enabled)
	_style_toggle(&"screen_shake", GameState.screen_shake_enabled)
	_style_toggle(&"cover_hints", GameState.show_cover_hints)
	_style_toggle(&"mg_arcs", GameState.show_mg_arcs)

	if not _reset_armed:
		_reset_btn.text = "RESET SAVE"
		UiThemeFactory.style_secondary_button(_reset_btn, 7, 12, 5, 11, UiThemeFactory.AXIS_RED, Color("#2A1417"))


func _style_toggle(key: StringName, active: bool) -> void:
	if not _toggle_btns.has(key):
		return
	var btn: Button = _toggle_btns[key] as Button
	btn.text = "ON" if active else "OFF"
	UiThemeFactory.style_pill_toggle(btn, active, UiThemeFactory.COVER_GREEN, 10, 10, 4)
