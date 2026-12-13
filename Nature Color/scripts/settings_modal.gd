class_name SettingsModal
extends Control

signal settings_updated

var _sfx_check: CheckButton
var _vol_slider: HSlider
var _vol_lbl: Label
var _guide_check: CheckButton
var _paper_btns: Dictionary = {}
var _line_btns: Dictionary = {}
var _reset_btn: Button
var _confirm_reset: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func open_modal() -> void:
	_confirm_reset = false
	_sync_from_state()
	visible = true
	SfxPlayer.play_click()


func close_modal() -> void:
	visible = false
	SfxPlayer.play_click()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.12, 0.09, 0.56)
	dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			close_modal()
	)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL, UIThemeFactory.COL_FOREST, 16, 2, 26, 22, true))
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 14)
	panel.add_child(root)

	# Header
	var hdr := HBoxContainer.new()
	root.add_child(hdr)
	var title := Label.new()
	title.text = "Studio Settings"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST_DEEP)
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	UIThemeFactory.style_button(close_btn, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 8, 12, 6)
	close_btn.pressed.connect(close_modal)
	hdr.add_child(close_btn)

	# Audio Section
	var aud_box := _make_section_box(root, "AUDIO")
	var sfx_row := HBoxContainer.new()
	aud_box.add_child(sfx_row)
	var sfx_lbl := Label.new()
	sfx_lbl.text = "Watercolor & Chime SFX"
	sfx_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	sfx_row.add_child(sfx_lbl)
	_sfx_check = CheckButton.new()
	_sfx_check.toggled.connect(func(v: bool):
		GameState.sfx_enabled = v
		GameState.save_game()
		if v:
			SfxPlayer.play_pick()
	)
	sfx_row.add_child(_sfx_check)

	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 12)
	aud_box.add_child(vol_row)
	var vl := Label.new()
	vl.text = "Volume"
	vl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	vol_row.add_child(vl)
	_vol_slider = HSlider.new()
	_vol_slider.min_value = 0.0
	_vol_slider.max_value = 1.0
	_vol_slider.step = 0.05
	_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vol_slider.value_changed.connect(func(v: float):
		GameState.sfx_volume = v
		_vol_lbl.text = "%d%%" % int(round(v * 100.0))
		GameState.save_game()
	)
	vol_row.add_child(_vol_slider)
	_vol_lbl = Label.new()
	_vol_lbl.custom_minimum_size = Vector2(42, 0)
	_vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_vol_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	vol_row.add_child(_vol_lbl)

	# Sketchbook Look Section
	var look_box := _make_section_box(root, "SKETCHBOOK STYLE")
	var paper_lbl := Label.new()
	paper_lbl.text = "Paper Tone"
	paper_lbl.add_theme_font_size_override("font_size", 13)
	paper_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	look_box.add_child(paper_lbl)

	var paper_row := HBoxContainer.new()
	paper_row.add_theme_constant_override("separation", 8)
	look_box.add_child(paper_row)
	for spec in [["warm_cotton", "Warm Cotton"], ["pure_white", "Pure White"], ["vintage_cream", "Vintage Cream"]]:
		var b := Button.new()
		b.text = spec[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = spec[0]
		b.pressed.connect(func():
			GameState.paper_style = key
			GameState.save_game()
			SfxPlayer.play_pick()
			_sync_from_state()
			settings_updated.emit()
		)
		paper_row.add_child(b)
		_paper_btns[key] = b

	var line_lbl := Label.new()
	line_lbl.text = "Ink Outline Weight"
	line_lbl.add_theme_font_size_override("font_size", 13)
	line_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	look_box.add_child(line_lbl)

	var line_row := HBoxContainer.new()
	line_row.add_theme_constant_override("separation", 8)
	look_box.add_child(line_row)
	for spec in [["fine", "Fine"], ["medium", "Medium"], ["bold", "Bold"]]:
		var b := Button.new()
		b.text = spec[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = spec[0]
		b.pressed.connect(func():
			GameState.outline_weight = key
			GameState.save_game()
			SfxPlayer.play_pick()
			_sync_from_state()
			settings_updated.emit()
		)
		line_row.add_child(b)
		_line_btns[key] = b

	var guide_row := HBoxContainer.new()
	look_box.add_child(guide_row)
	var gl := Label.new()
	gl.text = "Show Color Guide Dots by Default"
	gl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	guide_row.add_child(gl)
	_guide_check = CheckButton.new()
	_guide_check.toggled.connect(func(v: bool):
		GameState.show_guide_default = v
		GameState.save_game()
		settings_updated.emit()
	)
	guide_row.add_child(_guide_check)

	# Desktop Export Info
	var desk_box := _make_section_box(root, "DESKTOP EXPORT FOLDER")
	var desk_lbl := Label.new()
	desk_lbl.text = GameState.get_desktop_directory()
	desk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desk_lbl.add_theme_font_size_override("font_size", 12)
	desk_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	desk_box.add_child(desk_lbl)

	# Footer
	var ftr := HBoxContainer.new()
	ftr.add_theme_constant_override("separation", 12)
	root.add_child(ftr)

	_reset_btn = Button.new()
	_reset_btn.text = "Reset All Progress"
	UIThemeFactory.style_button(_reset_btn, Color(0.97, 0.91, 0.90), Color(0.95, 0.83, 0.81), Color(0.82, 0.45, 0.42), Color(0.65, 0.22, 0.20), 9, 14, 8)
	_reset_btn.pressed.connect(_on_reset_pressed)
	ftr.add_child(_reset_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftr.add_child(spacer)

	var done_btn := Button.new()
	done_btn.text = "Done"
	UIThemeFactory.style_primary_button(done_btn, 22, 9)
	done_btn.pressed.connect(close_modal)
	ftr.add_child(done_btn)


func _make_section_box(parent: VBoxContainer, heading: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_BORDER, 10, 1, 14, 10))
	parent.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var h := Label.new()
	h.text = heading
	h.add_theme_font_size_override("font_size", 11)
	h.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	v.add_child(h)
	return v


func _sync_from_state() -> void:
	_sfx_check.set_pressed_no_signal(GameState.sfx_enabled)
	_vol_slider.set_value_no_signal(GameState.sfx_volume)
	_vol_lbl.text = "%d%%" % int(round(GameState.sfx_volume * 100.0))
	_guide_check.set_pressed_no_signal(GameState.show_guide_default)
	for k in _paper_btns.keys():
		UIThemeFactory.style_toggle_button(_paper_btns[k], k == GameState.paper_style)
	for k in _line_btns.keys():
		UIThemeFactory.style_toggle_button(_line_btns[k], k == GameState.outline_weight)
	_reset_btn.text = "Confirm Reset?" if _confirm_reset else "Reset All Progress"


func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = "Click Again to Confirm"
		SfxPlayer.play_click()
		return
	_confirm_reset = false
	GameState.reset_all_progress()
	SfxPlayer.play_erase()
	_sync_from_state()
	settings_updated.emit()
