class_name KingsCoinOptionsModal
extends Control
## Responsive Display (up to 4K 3840x2160), UI Scale, and Audio Options modal for Kings Coin.

signal closed()

const UI_THEME := preload("res://Themes/UI_Theme.tres")
const COL_GOLD := Color("#F5C84B")
const COL_IVORY := Color("#FFF5E0")
const COL_MUTED := Color("#C9B7A6")
const COL_CYAN := Color("#7CE0F5")

var _panel: PanelContainer
var _mode_opt: OptionButton
var _res_opt: OptionButton
var _res_note_lbl: Label
var _ui_scale_lbl: Label
var _ui_scale_slider: HSlider
var _ui_scale_reset_btn: Button
var _music_lbl: Label
var _music_slider: HSlider
var _sfx_lbl: Label
var _sfx_slider: HSlider
var _output_lbl: Label
var _syncing: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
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
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		return
	var max_w := maxf(360.0, vp.x - 40.0)
	var max_h := maxf(360.0, vp.y - 40.0)
	var target_w := clampf(vp.x * 0.48, minf(520.0, max_w), minf(640.0, max_w))
	var target_h := clampf(vp.y * 0.84, minf(480.0, max_h), minf(640.0, max_h))
	_panel.custom_minimum_size = Vector2(target_w, target_h)


func _make_label(txt: String, font_size: int = 15, col: Color = COL_IVORY) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _style_option_popup(opt: OptionButton) -> void:
	opt.theme = UI_THEME
	opt.add_theme_font_size_override("font_size", 14)
	var popup := opt.get_popup()
	if popup != null:
		var bg := StyleBoxFlat.new()
		bg.bg_color = Color(0.16, 0.06, 0.05, 0.98)
		bg.border_color = Color(0.75, 0.72, 0.70, 0.90)
		bg.set_border_width_all(2)
		bg.set_corner_radius_all(6)
		bg.content_margin_left = 8
		bg.content_margin_right = 8
		bg.content_margin_top = 6
		bg.content_margin_bottom = 6
		var hov := StyleBoxFlat.new()
		hov.bg_color = Color(0.38, 0.14, 0.09, 0.98)
		hov.border_color = COL_GOLD
		hov.set_border_width_all(1)
		hov.set_corner_radius_all(4)
		popup.add_theme_stylebox_override("panel", bg)
		popup.add_theme_stylebox_override("hover", hov)
		popup.add_theme_font_size_override("font_size", 14)
		popup.add_theme_color_override("font_color", COL_IVORY)
		popup.add_theme_color_override("font_hover_color", COL_GOLD)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.01, 0.01, 0.76)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel = PanelContainer.new()
	_panel.theme = UI_THEME
	_panel.custom_minimum_size = Vector2(560, 560)
	center.add_child(_panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	_panel.add_child(root_v)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 10)
	root_v.add_child(hdr)

	var title := _make_label("OPTIONS & 4K DISPLAY", 22, COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var done_btn := Button.new()
	done_btn.text = "Done"
	done_btn.theme = UI_THEME
	done_btn.custom_minimum_size = Vector2(104, 44)
	done_btn.pressed.connect(_close)
	hdr.add_child(done_btn)

	# Scroll body so nothing clips at any scale or aspect
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_v.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)

	# --- DISPLAY SECTION ---
	body.add_child(_make_label("DISPLAY & RESOLUTION (UP TO 4K)", 13, COL_GOLD))

	# Display Mode
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 10)
	body.add_child(mode_row)
	var mode_lbl := _make_label("Display Mode", 15, COL_IVORY)
	mode_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_row.add_child(mode_lbl)

	_mode_opt = OptionButton.new()
	_mode_opt.custom_minimum_size = Vector2(260, 44)
	_mode_opt.add_item("Windowed (Resizable)", DisplaySettings.DisplayMode.WINDOWED)
	_mode_opt.add_item("Borderless Fullscreen", DisplaySettings.DisplayMode.BORDERLESS_FULLSCREEN)
	if not OS.has_feature("web"):
		_mode_opt.add_item("Exclusive Fullscreen", DisplaySettings.DisplayMode.EXCLUSIVE_FULLSCREEN)
	_style_option_popup(_mode_opt)
	_mode_opt.item_selected.connect(_on_mode_selected)
	mode_row.add_child(_mode_opt)

	# Resolution Preset
	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 10)
	body.add_child(res_row)
	var res_lbl := _make_label("Resolution", 15, COL_IVORY)
	res_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_row.add_child(res_lbl)

	_res_opt = OptionButton.new()
	_res_opt.custom_minimum_size = Vector2(260, 44)
	for i in range(DisplaySettings.RESOLUTION_PRESETS.size()):
		_res_opt.add_item(String(DisplaySettings.RESOLUTION_PRESETS[i]["label"]), i)
	_style_option_popup(_res_opt)
	_res_opt.item_selected.connect(_on_resolution_selected)
	res_row.add_child(_res_opt)

	_res_note_lbl = _make_label("", 12, COL_MUTED)
	_res_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_res_note_lbl)

	# UI Scale
	var scale_v := VBoxContainer.new()
	scale_v.add_theme_constant_override("separation", 4)
	body.add_child(scale_v)

	var scale_hdr := HBoxContainer.new()
	scale_hdr.add_theme_constant_override("separation", 8)
	scale_v.add_child(scale_hdr)

	_ui_scale_lbl = _make_label("UI Scale: 100%", 14, COL_IVORY)
	_ui_scale_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale_hdr.add_child(_ui_scale_lbl)

	_ui_scale_reset_btn = Button.new()
	_ui_scale_reset_btn.text = "Reset 100%"
	_ui_scale_reset_btn.theme = UI_THEME
	_ui_scale_reset_btn.custom_minimum_size = Vector2(110, 38)
	_ui_scale_reset_btn.pressed.connect(func() -> void:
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

	# Live Output Readout
	var out_box := PanelContainer.new()
	var out_sb := StyleBoxFlat.new()
	out_sb.bg_color = Color(0.10, 0.04, 0.04, 0.86)
	out_sb.border_color = Color(0.68, 0.56, 0.32, 0.85)
	out_sb.set_border_width_all(1)
	out_sb.set_corner_radius_all(6)
	out_sb.content_margin_left = 10
	out_sb.content_margin_right = 10
	out_sb.content_margin_top = 6
	out_sb.content_margin_bottom = 6
	out_box.add_theme_stylebox_override("panel", out_sb)
	body.add_child(out_box)

	_output_lbl = _make_label("", 13, COL_CYAN)
	_output_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_output_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	out_box.add_child(_output_lbl)

	body.add_child(HSeparator.new())

	# --- AUDIO SECTION ---
	body.add_child(_make_label("AUDIO", 13, COL_GOLD))

	var mus_v := VBoxContainer.new()
	mus_v.add_theme_constant_override("separation", 4)
	body.add_child(mus_v)
	_music_lbl = _make_label("Music Volume: 80%", 14, COL_IVORY)
	mus_v.add_child(_music_lbl)
	_music_slider = HSlider.new()
	_music_slider.min_value = 0.0
	_music_slider.max_value = 1.0
	_music_slider.step = 0.05
	_music_slider.value = DisplaySettings.music_volume
	_music_slider.value_changed.connect(func(v: float) -> void:
		if _syncing:
			return
		DisplaySettings.set_music_volume(v)
		_music_lbl.text = "Music Volume: %d%%" % int(round(v * 100.0))
	)
	mus_v.add_child(_music_slider)

	var sfx_v := VBoxContainer.new()
	sfx_v.add_theme_constant_override("separation", 4)
	body.add_child(sfx_v)
	_sfx_lbl = _make_label("Coin SFX Volume: 90%", 14, COL_IVORY)
	sfx_v.add_child(_sfx_lbl)
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.value = DisplaySettings.sfx_volume
	_sfx_slider.value_changed.connect(func(v: float) -> void:
		if _syncing:
			return
		DisplaySettings.set_sfx_volume(v)
		_sfx_lbl.text = "Coin SFX Volume: %d%%" % int(round(v * 100.0))
	)
	sfx_v.add_child(_sfx_slider)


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
		_res_note_lbl.text = "Browser canvas scales automatically to your display."
	elif not is_windowed:
		_res_note_lbl.text = "Fullscreen uses your display's native resolution (up to 4K+). Press F11 or Alt+Enter anytime."
	else:
		_res_note_lbl.text = "Choose a preset up to 4K (3840×2160) or drag window edges freely. Press F11 / Alt+Enter for Fullscreen."

	_ui_scale_slider.set_value_no_signal(DisplaySettings.ui_scale)
	_ui_scale_lbl.text = "UI Scale: %d%%" % int(round(DisplaySettings.ui_scale * 100.0))
	_ui_scale_reset_btn.visible = absf(DisplaySettings.ui_scale - 1.0) > 0.01

	_music_slider.set_value_no_signal(DisplaySettings.music_volume)
	_music_lbl.text = "Music Volume: %d%%" % int(round(DisplaySettings.music_volume * 100.0))
	_sfx_slider.set_value_no_signal(DisplaySettings.sfx_volume)
	_sfx_lbl.text = "Coin SFX Volume: %d%%" % int(round(DisplaySettings.sfx_volume * 100.0))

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


func _on_mode_selected(index: int) -> void:
	if _syncing:
		return
	DisplaySettings.set_display_mode(_mode_opt.get_item_id(index))


func _on_resolution_selected(index: int) -> void:
	if _syncing:
		return
	if index >= 0 and index < DisplaySettings.RESOLUTION_PRESETS.size():
		DisplaySettings.set_resolution(DisplaySettings.RESOLUTION_PRESETS[index]["size"])


func _on_ui_scale_changed(val: float) -> void:
	if _syncing:
		return
	DisplaySettings.set_ui_scale(val)
