class_name SkinStudioModal
extends Control
## Token Shop & Custom Toilet Opacity Skin Upload Studio!
## Players spend earned Points to buy Skin Tokens, then spend 1 Token to upload any
## PNG / JPG / WEBP image (via OS FileDialog, Drag & Drop, or Web HTML5 picker) that
## reimages the Toilet texture while strictly retaining the 3D Toilet shape & porcelain shading.

signal closed

var _selected_skin_id: String = "classic_porcelain"
var _loading_ui: bool = false
var _delete_armed: bool = false
var _web_callback: Variant = null

var _file_dialog: FileDialog

# Top economy bar controls
var _points_lbl: Label
var _tokens_lbl: Label
var _buy_1_btn: Button
var _buy_5_btn: Button
var _upload_btn: Button
var _status_lbl: Label

# Wardrobe list
var _wardrobe_vbox: VBoxContainer
var _wardrobe_buttons: Dictionary = {} # skin_id -> Button

# Live Toilet Opacity Skin Preview
var _preview_water: ColorRect
var _preview_water_mat: ShaderMaterial
var _preview_toilet: TextureRect
var _preview_toilet_mat: ShaderMaterial
var _preview_title: Label
var _preview_sub: Label
var _equip_or_unlock_btn: Button

# Opacity & Framing Controls
var _controls_box: VBoxContainer
var _name_row: HBoxContainer
var _name_edit: LineEdit
var _delete_btn: Button
var _opacity_slider: HSlider
var _opacity_val: Label
var _relief_slider: HSlider
var _relief_val: Label
var _zoom_slider: HSlider
var _zoom_val: Label
var _off_x_slider: HSlider
var _off_y_slider: HSlider
var _blend_btns: Array[Button] = []
var _fit_btns: Array[Button] = []
var _cover_bowl_chk: CheckButton
var _preview_time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_file_dialog = FileDialog.new()
	_file_dialog.title = "Upload Toilet Opacity Skin Image (PNG, JPG, WEBP)"
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.use_native_dialog = true
	_file_dialog.filters = PackedStringArray([
		"*.png, *.jpg, *.jpeg, *.webp ; Image Files (PNG, JPG, WEBP)"
	])
	_file_dialog.file_selected.connect(_on_file_selected)
	add_child(_file_dialog)

	if get_window() != null and not get_window().files_dropped.is_connected(_on_files_dropped):
		get_window().files_dropped.connect(_on_files_dropped)

	_build_ui()
	GameState.economy_changed.connect(_refresh_economy_bar)
	GameState.skin_changed.connect(_on_global_skin_changed)


func _process(delta: float) -> void:
	if not visible:
		return
	_preview_time += minf(delta, 0.05)
	if _preview_water_mat != null:
		_preview_water_mat.set_shader_parameter("time_sec", _preview_time)
		_preview_water_mat.set_shader_parameter("bullseye_glow", 0.35 + 0.25 * sin(_preview_time * 3.0))
	if _preview_toilet_mat != null:
		_preview_toilet_mat.set_shader_parameter("time_sec", _preview_time)


func open_modal() -> void:
	_selected_skin_id = GameState.active_skin_id
	_delete_armed = false
	_refresh_economy_bar()
	_rebuild_wardrobe_list()
	_select_skin(_selected_skin_id)
	_set_status(
		"Tip: Buy a Token for %s PTS, then click 'Upload Skin (1 Token)' or drag & drop any PNG/JPG/WEBP!" % NumberFormatter.format_int(GameState.TOKEN_COST_SINGLE),
		UiThemeFactory.TEXT_MUTED
	)
	visible = true


func close_modal() -> void:
	visible = false
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.05, 0.09, 0.86)
	backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				close_modal()
	)
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1090.0, 646.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 2, 28, 20, 16)
	)
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 10)
	panel.add_child(root_v)

	# --- HEADER ROW ---
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var title_v := VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	hdr.add_child(title_v)
	title_v.add_child(UiThemeFactory.make_label("TOILET SKIN STUDIO & TOKEN SHOP", 21, UiThemeFactory.ACCENT_GOLD, true))
	title_v.add_child(UiThemeFactory.make_label("Buy Skin Tokens with Points, then upload any image to reimage the toilet as a 3D glazed opacity skin!", 12, UiThemeFactory.TEXT_MUTED))

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36.0, 36.0)
	UiThemeFactory.style_secondary_button(close_btn, 9, 8, 4, 15)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	hdr.add_child(close_btn)

	# --- ECONOMY & UPLOAD ACTION STRIP ---
	var econ_bar := PanelContainer.new()
	econ_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.075, 0.135, 0.215, 0.96), UiThemeFactory.BORDER_SUBTLE, 12, 1, 4, 14, 10))
	root_v.add_child(econ_bar)

	var econ_h := HBoxContainer.new()
	econ_h.add_theme_constant_override("separation", 12)
	econ_bar.add_child(econ_h)

	var bal_v := HBoxContainer.new()
	bal_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bal_v.add_theme_constant_override("separation", 18)
	econ_h.add_child(bal_v)

	_points_lbl = UiThemeFactory.make_label("PTS: 0", 16, UiThemeFactory.ACCENT_GOLD, true)
	bal_v.add_child(_points_lbl)
	_tokens_lbl = UiThemeFactory.make_label("SKIN TOKENS: 0", 16, UiThemeFactory.ACCENT_AQUA, true)
	bal_v.add_child(_tokens_lbl)

	_buy_1_btn = Button.new()
	_buy_1_btn.text = "BUY 1 TOKEN (%s PTS)" % NumberFormatter.format_int(GameState.TOKEN_COST_SINGLE)
	UiThemeFactory.style_primary_button(_buy_1_btn, 9, 14, 8, 12, UiThemeFactory.ACCENT_GOLD, true)
	_buy_1_btn.pressed.connect(_on_buy_single_token)
	econ_h.add_child(_buy_1_btn)

	_buy_5_btn = Button.new()
	_buy_5_btn.text = "BUY 5 PACK (%s PTS)" % NumberFormatter.format_int(GameState.TOKEN_COST_PACK5)
	UiThemeFactory.style_secondary_button(_buy_5_btn, 9, 12, 8, 12, UiThemeFactory.ACCENT_GOLD)
	_buy_5_btn.pressed.connect(_on_buy_pack_tokens)
	econ_h.add_child(_buy_5_btn)

	_upload_btn = Button.new()
	_upload_btn.text = "UPLOAD CUSTOM SKIN (1 TOKEN)"
	UiThemeFactory.style_primary_button(_upload_btn, 9, 16, 8, 13, UiThemeFactory.ACCENT_VIOLET, false)
	_upload_btn.pressed.connect(_on_upload_skin_pressed)
	econ_h.add_child(_upload_btn)

	# --- MAIN BODY SPLIT: LEFT WARDROBE | CENTER LIVE TOILET PREVIEW | RIGHT OPACITY SKIN TUNER ---
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root_v.add_child(body)

	# LEFT: Wardrobe Scroll List
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(288.0, 0.0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.065, 0.115, 0.19, 0.96), UiThemeFactory.BORDER_SUBTLE, 12, 1, 0, 10, 10))
	body.add_child(left_panel)

	var left_v := VBoxContainer.new()
	left_v.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_v)

	left_v.add_child(UiThemeFactory.make_label("TOILET SKIN WARDROBE", 12, UiThemeFactory.ACCENT_AQUA, true))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_v.add_child(scroll)

	_wardrobe_vbox = VBoxContainer.new()
	_wardrobe_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wardrobe_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(_wardrobe_vbox)

	# CENTER: Big Live Shaded Toilet Opacity Preview
	var mid_panel := PanelContainer.new()
	mid_panel.custom_minimum_size = Vector2(360.0, 0.0)
	mid_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.15, 0.23, 0.96), UiThemeFactory.BORDER_STRONG, 14, 1, 8, 12, 12))
	body.add_child(mid_panel)

	var mid_v := VBoxContainer.new()
	mid_v.add_theme_constant_override("separation", 8)
	mid_panel.add_child(mid_v)

	_preview_title = UiThemeFactory.make_label("Classic Porcelain", 17, UiThemeFactory.TEXT_PRIMARY, true)
	_preview_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid_v.add_child(_preview_title)

	_preview_sub = UiThemeFactory.make_label("Retains exact 3D Toilet shape & glaze", 11, UiThemeFactory.TEXT_MUTED)
	_preview_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid_v.add_child(_preview_sub)

	var stage := CenterContainer.new()
	stage.custom_minimum_size = Vector2(316.0, 344.0)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_v.add_child(stage)

	# Fit 440:520 toilet preview cleanly centered in stage
	var toilet_holder := Control.new()
	toilet_holder.custom_minimum_size = Vector2(280.0, 332.0)
	stage.add_child(toilet_holder)

	_preview_water_mat = ShaderMaterial.new()
	_preview_water_mat.shader = GameState.get_toilet_water_shader()
	_preview_water_mat.set_shader_parameter("show_target_rings", 0.55)
	_preview_water = ColorRect.new()
	_preview_water.material = _preview_water_mat
	var pw: float = ToiletArtBuilder.WATER_RADII_UV.x * 2.0 * 1.12 * 280.0
	var ph: float = ToiletArtBuilder.WATER_RADII_UV.y * 2.0 * 1.12 * 332.0
	_preview_water.position = Vector2(ToiletArtBuilder.WATER_CENTER_UV.x * 280.0 - pw * 0.5, ToiletArtBuilder.WATER_CENTER_UV.y * 332.0 - ph * 0.5)
	_preview_water.size = Vector2(pw, ph)
	toilet_holder.add_child(_preview_water)

	_preview_toilet_mat = ShaderMaterial.new()
	_preview_toilet_mat.shader = GameState.get_toilet_skin_shader()
	_preview_toilet = TextureRect.new()
	_preview_toilet.texture = GameState.base_porcelain_tex
	_preview_toilet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_toilet.stretch_mode = TextureRect.STRETCH_SCALE
	_preview_toilet.position = Vector2.ZERO
	_preview_toilet.size = Vector2(280.0, 332.0)
	_preview_toilet.material = _preview_toilet_mat
	toilet_holder.add_child(_preview_toilet)

	_equip_or_unlock_btn = Button.new()
	_equip_or_unlock_btn.text = "EQUIPPED"
	UiThemeFactory.style_primary_button(_equip_or_unlock_btn, 10, 14, 10, 14, UiThemeFactory.ACCENT_MINT, true)
	_equip_or_unlock_btn.pressed.connect(_on_equip_or_unlock_pressed)
	mid_v.add_child(_equip_or_unlock_btn)

	# RIGHT: Opacity Skin Shader Controls (Scrollable so it never clips on any DPI!)
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.065, 0.115, 0.19, 0.96), UiThemeFactory.BORDER_SUBTLE, 12, 1, 0, 14, 12))
	body.add_child(right_panel)

	var right_scroll := ScrollContainer.new()
	right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_panel.add_child(right_scroll)

	_controls_box = VBoxContainer.new()
	_controls_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_controls_box.add_theme_constant_override("separation", 7)
	right_scroll.add_child(_controls_box)

	_controls_box.add_child(UiThemeFactory.make_label("OPACITY SKIN TUNER (LIVE)", 12, UiThemeFactory.ACCENT_AQUA, true))

	# Custom Skin Rename + Delete Row
	_name_row = HBoxContainer.new()
	_name_row.add_theme_constant_override("separation", 8)
	_controls_box.add_child(_name_row)

	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Custom Skin Name..."
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_line_edit(_name_edit)
	_name_edit.text_submitted.connect(_on_rename_submitted)
	_name_edit.focus_exited.connect(func() -> void: _on_rename_submitted(_name_edit.text))
	_name_row.add_child(_name_edit)

	_delete_btn = Button.new()
	_delete_btn.text = "Delete"
	UiThemeFactory.style_secondary_button(_delete_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_CORAL)
	_delete_btn.pressed.connect(_on_delete_pressed)
	_name_row.add_child(_delete_btn)

	# Opacity Slider
	var op_hdr := HBoxContainer.new()
	_controls_box.add_child(op_hdr)
	var op_t := UiThemeFactory.make_label("Skin Opacity (Porcelain Blend)", 12, UiThemeFactory.TEXT_SECONDARY)
	op_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	op_hdr.add_child(op_t)
	_opacity_val = UiThemeFactory.make_label("78%", 12, UiThemeFactory.ACCENT_GOLD, true)
	op_hdr.add_child(_opacity_val)

	_opacity_slider = HSlider.new()
	_opacity_slider.min_value = 0.10
	_opacity_slider.max_value = 1.0
	_opacity_slider.step = 0.01
	_opacity_slider.value_changed.connect(_on_slider_changed)
	_controls_box.add_child(_opacity_slider)

	# 3D Ceramic Relief Slider
	var rel_hdr := HBoxContainer.new()
	_controls_box.add_child(rel_hdr)
	var rel_t := UiThemeFactory.make_label("3D Toilet Shape Shading & Glaze", 12, UiThemeFactory.TEXT_SECONDARY)
	rel_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rel_hdr.add_child(rel_t)
	_relief_val = UiThemeFactory.make_label("78%", 12, UiThemeFactory.ACCENT_AQUA, true)
	rel_hdr.add_child(_relief_val)

	_relief_slider = HSlider.new()
	_relief_slider.min_value = 0.0
	_relief_slider.max_value = 1.0
	_relief_slider.step = 0.01
	_relief_slider.value_changed.connect(_on_slider_changed)
	_controls_box.add_child(_relief_slider)

	# Blend Mode Pills
	_controls_box.add_child(UiThemeFactory.make_label("Ceramic Blend Style", 12, UiThemeFactory.TEXT_SECONDARY))
	var blend_grid := GridContainer.new()
	blend_grid.columns = 2
	blend_grid.add_theme_constant_override("h_separation", 6)
	blend_grid.add_theme_constant_override("v_separation", 6)
	_controls_box.add_child(blend_grid)
	_blend_btns.clear()
	for bi in range(GameState.BLEND_MODE_NAMES.size()):
		var b := Button.new()
		b.text = GameState.BLEND_MODE_NAMES[bi]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b_idx: int = bi
		b.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_set_blend_mode(b_idx)
		)
		blend_grid.add_child(b)
		_blend_btns.append(b)

	# Fit Mode Pills
	_controls_box.add_child(UiThemeFactory.make_label("Image Framing", 12, UiThemeFactory.TEXT_SECONDARY))
	var fit_h := HBoxContainer.new()
	fit_h.add_theme_constant_override("separation", 6)
	_controls_box.add_child(fit_h)
	_fit_btns.clear()
	for fi in range(GameState.FIT_MODE_NAMES.size()):
		var fb := Button.new()
		fb.text = GameState.FIT_MODE_NAMES[fi]
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var f_idx: int = fi
		fb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_set_fit_mode(f_idx)
		)
		fit_h.add_child(fb)
		_fit_btns.append(fb)

	# Zoom + Offset X / Y
	var zm_hdr := HBoxContainer.new()
	_controls_box.add_child(zm_hdr)
	var zm_t := UiThemeFactory.make_label("Image Zoom", 12, UiThemeFactory.TEXT_SECONDARY)
	zm_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zm_hdr.add_child(zm_t)
	_zoom_val = UiThemeFactory.make_label("1.00×", 12, UiThemeFactory.TEXT_PRIMARY)
	zm_hdr.add_child(_zoom_val)

	_zoom_slider = HSlider.new()
	_zoom_slider.min_value = 0.40
	_zoom_slider.max_value = 3.00
	_zoom_slider.step = 0.05
	_zoom_slider.value_changed.connect(_on_slider_changed)
	_controls_box.add_child(_zoom_slider)

	var off_row := HBoxContainer.new()
	off_row.add_theme_constant_override("separation", 10)
	_controls_box.add_child(off_row)

	var ox_v := VBoxContainer.new()
	ox_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ox_v.add_child(UiThemeFactory.make_label("Pan X", 11, UiThemeFactory.TEXT_MUTED))
	_off_x_slider = HSlider.new()
	_off_x_slider.min_value = -0.50
	_off_x_slider.max_value = 0.50
	_off_x_slider.step = 0.01
	_off_x_slider.value_changed.connect(_on_slider_changed)
	ox_v.add_child(_off_x_slider)
	off_row.add_child(ox_v)

	var oy_v := VBoxContainer.new()
	oy_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	oy_v.add_child(UiThemeFactory.make_label("Pan Y", 11, UiThemeFactory.TEXT_MUTED))
	_off_y_slider = HSlider.new()
	_off_y_slider.min_value = -0.50
	_off_y_slider.max_value = 0.50
	_off_y_slider.step = 0.01
	_off_y_slider.value_changed.connect(_on_slider_changed)
	oy_v.add_child(_off_y_slider)
	off_row.add_child(oy_v)

	# Cover Inner Bowl Toggle + Reset Framing
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 8)
	_controls_box.add_child(bot_row)

	_cover_bowl_chk = CheckButton.new()
	_cover_bowl_chk.text = "Wrap Inner Bowl Wall"
	_cover_bowl_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cover_bowl_chk.add_theme_font_size_override("font_size", 12)
	_cover_bowl_chk.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	_cover_bowl_chk.toggled.connect(func(_on: bool) -> void: _on_slider_changed(0.0))
	bot_row.add_child(_cover_bowl_chk)

	var rst_btn := Button.new()
	rst_btn.text = "Reset Framing"
	UiThemeFactory.style_secondary_button(rst_btn, 7, 10, 5, 11)
	rst_btn.pressed.connect(_on_reset_framing)
	bot_row.add_child(rst_btn)

	# Footer status line
	_status_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_MUTED)
	root_v.add_child(_status_lbl)


func _refresh_economy_bar() -> void:
	if _points_lbl == null:
		return
	_points_lbl.text = "PTS: %s" % NumberFormatter.format_int(GameState.points)
	_tokens_lbl.text = "SKIN TOKENS: %d" % GameState.skin_tokens

	_buy_1_btn.disabled = not GameState.can_buy_token(1)
	_buy_5_btn.disabled = not GameState.can_buy_token(GameState.TOKEN_PACK5_AMOUNT)

	if GameState.skin_tokens >= 1:
		_upload_btn.text = "UPLOAD CUSTOM SKIN (1 TOKEN)"
		UiThemeFactory.style_primary_button(_upload_btn, 9, 16, 8, 13, UiThemeFactory.ACCENT_MINT, true)
	else:
		_upload_btn.text = "NEED 1 TOKEN TO UPLOAD"
		UiThemeFactory.style_secondary_button(_upload_btn, 9, 14, 8, 12, UiThemeFactory.ACCENT_VIOLET)


func _on_global_skin_changed() -> void:
	if not visible:
		return
	_rebuild_wardrobe_list()
	_refresh_preview_and_controls()


func _rebuild_wardrobe_list() -> void:
	if _wardrobe_vbox == null:
		return
	for ch in _wardrobe_vbox.get_children():
		ch.queue_free()
	_wardrobe_buttons.clear()

	# Section 1: Custom Uploaded Skins
	if not GameState.custom_skins.is_empty():
		_wardrobe_vbox.add_child(UiThemeFactory.make_label("YOUR UPLOADED SKINS (%d)" % GameState.custom_skins.size(), 10, UiThemeFactory.ACCENT_LIME, true))
		for entry in GameState.custom_skins:
			var sid: String = String(entry.get("id", ""))
			var sname: String = String(entry.get("name", "Custom Skin"))
			_add_wardrobe_card(sid, sname, "Uploaded Opacity Skin", true, true)

	# Section 2: Built-In Designer Skins
	_wardrobe_vbox.add_child(UiThemeFactory.make_label("PORCELAIN & DESIGNER SKINS", 10, UiThemeFactory.TEXT_MUTED, true))
	for pdef in GameState.PRESET_DEFS:
		var sid: String = String(pdef["id"])
		var sname: String = String(pdef["name"])
		var tag: String = String(pdef["tagline"])
		var unlocked: bool = GameState.is_preset_unlocked(sid)
		_add_wardrobe_card(sid, sname, tag, unlocked, false)


func _add_wardrobe_card(skin_id: String, title: String, subtitle: String, unlocked: bool, is_custom: bool) -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0.0, 56.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sid_copy: String = skin_id
	btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_select_skin(sid_copy)
	)
	_wardrobe_vbox.add_child(btn)
	_wardrobe_buttons[skin_id] = btn

	var is_sel: bool = (skin_id == _selected_skin_id)
	var is_eq: bool = (skin_id == GameState.active_skin_id)
	var accent: Color = UiThemeFactory.ACCENT_GOLD if is_eq else (UiThemeFactory.ACCENT_AQUA if is_sel else UiThemeFactory.BORDER_SUBTLE)
	var bg: Color = Color(0.11, 0.21, 0.34, 0.96) if is_sel else Color(0.075, 0.135, 0.22, 0.92)
	btn.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(bg, accent, 9, 2 if is_sel else 1, 4 if is_sel else 0, 8, 6))
	btn.add_theme_stylebox_override("hover", UiThemeFactory.make_panel(bg.lightened(0.10), accent.lightened(0.20), 9, 2, 5, 8, 6))
	btn.add_theme_stylebox_override("pressed", UiThemeFactory.make_panel(bg, accent, 9, 2, 2, 8, 6))
	btn.add_theme_stylebox_override("focus", UiThemeFactory.make_panel(bg, accent, 9, 2, 4, 8, 6))

	var mg := MarginContainer.new()
	mg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mg.add_theme_constant_override("margin_left", 8)
	mg.add_theme_constant_override("margin_right", 8)
	mg.add_theme_constant_override("margin_top", 6)
	mg.add_theme_constant_override("margin_bottom", 6)
	btn.add_child(mg)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	mg.add_child(row)

	# Swatch preview thumbnail
	var thumb_box := PanelContainer.new()
	thumb_box.custom_minimum_size = Vector2(38.0, 38.0)
	thumb_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#DCEAF6"), UiThemeFactory.BORDER_STRONG, 6, 1, 0, 2, 2))
	row.add_child(thumb_box)

	var tr := TextureRect.new()
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stex: Texture2D = GameState.get_skin_texture(skin_id)
	tr.texture = stex if stex != null else GameState.base_porcelain_tex
	thumb_box.add_child(tr)

	var txt_v := VBoxContainer.new()
	txt_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_v.add_theme_constant_override("separation", 1)
	row.add_child(txt_v)

	var top_r := HBoxContainer.new()
	top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_v.add_child(top_r)

	var nl := UiThemeFactory.make_label(title, 12, UiThemeFactory.TEXT_PRIMARY, true)
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nl.clip_text = true
	top_r.add_child(nl)

	var badge_txt: String = "EQUIPPED" if is_eq else ("CUSTOM" if is_custom else ("OWNED" if unlocked else "1 TOKEN"))
	var badge_col: Color = UiThemeFactory.ACCENT_GOLD if is_eq else (UiThemeFactory.ACCENT_LIME if is_custom else (UiThemeFactory.ACCENT_MINT if unlocked else UiThemeFactory.ACCENT_AMBER))
	var bl := UiThemeFactory.make_label(badge_txt, 9, badge_col, true)
	bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_r.add_child(bl)

	var sub := UiThemeFactory.make_label(subtitle, 10, UiThemeFactory.TEXT_MUTED)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.clip_text = true
	txt_v.add_child(sub)


func _select_skin(skin_id: String) -> void:
	_selected_skin_id = skin_id
	_delete_armed = false
	_delete_btn.text = "Delete"
	# Auto-equip if already unlocked so gameplay immediately reflects selection!
	if GameState.is_preset_unlocked(skin_id) or GameState.is_custom_skin(skin_id):
		if GameState.active_skin_id != skin_id:
			GameState.equip_skin(skin_id)
			SfxPlayer.play_skin_apply()
	_rebuild_wardrobe_list()
	_refresh_preview_and_controls()


func _refresh_preview_and_controls() -> void:
	_loading_ui = true
	var sid: String = _selected_skin_id
	var is_custom: bool = GameState.is_custom_skin(sid)
	var is_classic: bool = (sid == "classic_porcelain")
	var unlocked: bool = is_custom or GameState.is_preset_unlocked(sid)

	_preview_title.text = GameState.get_skin_display_name(sid)
	if is_custom:
		var cdef: Dictionary = GameState.get_custom_skin(sid)
		_preview_sub.text = "Uploaded file: %s" % String(cdef.get("source_label", "image"))
	elif is_classic:
		_preview_sub.text = "Original crisp white porcelain (always free)"
	else:
		var pdef: Dictionary = GameState.get_preset_def(sid)
		_preview_sub.text = String(pdef.get("tagline", "Designer Toilet Skin"))

	# Live preview renders the selected skin even if locked so player can inspect before unlocking!
	GameState.apply_skin_to_material(_preview_toilet_mat, sid)

	if sid == GameState.active_skin_id:
		_equip_or_unlock_btn.text = "ACTIVE ON TOILET"
		_equip_or_unlock_btn.disabled = true
		UiThemeFactory.style_primary_button(_equip_or_unlock_btn, 10, 14, 10, 13, UiThemeFactory.ACCENT_MINT, true)
	elif unlocked:
		_equip_or_unlock_btn.text = "EQUIP THIS TOILET SKIN"
		_equip_or_unlock_btn.disabled = false
		UiThemeFactory.style_primary_button(_equip_or_unlock_btn, 10, 14, 10, 13, UiThemeFactory.ACCENT_AQUA, true)
	else:
		_equip_or_unlock_btn.text = "UNLOCK SKIN (1 TOKEN)"
		_equip_or_unlock_btn.disabled = GameState.skin_tokens < 1
		UiThemeFactory.style_primary_button(_equip_or_unlock_btn, 10, 14, 10, 13, UiThemeFactory.ACCENT_GOLD, true)

	# Populate right-side tuner controls
	_name_row.visible = is_custom
	if is_custom:
		_name_edit.text = GameState.get_skin_display_name(sid)

	var st: Dictionary = GameState.get_skin_settings(sid)
	var editable: bool = not is_classic
	_opacity_slider.editable = editable
	_relief_slider.editable = editable
	_zoom_slider.editable = editable
	_off_x_slider.editable = editable
	_off_y_slider.editable = editable
	_cover_bowl_chk.disabled = not editable

	var op: float = float(st.get("opacity", 0.78))
	var rel: float = float(st.get("relief", 0.78))
	var zm: float = float(st.get("uv_scale", 1.0))
	var bm: int = int(st.get("blend_mode", 0))
	var fm: int = int(st.get("fit_mode", 0))

	_opacity_slider.value = op if editable else 0.10
	_opacity_val.text = "%d%%" % int(round(op * 100.0)) if editable else "Base"
	_relief_slider.value = rel
	_relief_val.text = "%d%%" % int(round(rel * 100.0))
	_zoom_slider.value = zm
	_zoom_val.text = "%.2f×" % zm
	_off_x_slider.value = float(st.get("uv_offset_x", 0.0))
	_off_y_slider.value = float(st.get("uv_offset_y", 0.0))
	_cover_bowl_chk.button_pressed = bool(st.get("cover_inner_bowl", true))

	for bi in range(_blend_btns.size()):
		_blend_btns[bi].disabled = not editable
		UiThemeFactory.style_pill_toggle(_blend_btns[bi], editable and bi == bm, UiThemeFactory.ACCENT_GOLD, 11, 8, 5)
	for fi in range(_fit_btns.size()):
		_fit_btns[fi].disabled = not editable
		UiThemeFactory.style_pill_toggle(_fit_btns[fi], editable and fi == fm, UiThemeFactory.ACCENT_AQUA, 11, 8, 5)

	_loading_ui = false


func _on_slider_changed(_val: float) -> void:
	if _loading_ui or _selected_skin_id == "classic_porcelain":
		return
	var updates: Dictionary = {
		"opacity": _opacity_slider.value,
		"relief": _relief_slider.value,
		"uv_scale": _zoom_slider.value,
		"uv_offset_x": _off_x_slider.value,
		"uv_offset_y": _off_y_slider.value,
		"cover_inner_bowl": _cover_bowl_chk.button_pressed,
	}
	_opacity_val.text = "%d%%" % int(round(_opacity_slider.value * 100.0))
	_relief_val.text = "%d%%" % int(round(_relief_slider.value * 100.0))
	_zoom_val.text = "%.2f×" % _zoom_slider.value
	GameState.update_skin_settings(_selected_skin_id, updates, true)
	GameState.apply_skin_to_material(_preview_toilet_mat, _selected_skin_id)


func _set_blend_mode(mode_idx: int) -> void:
	if _selected_skin_id == "classic_porcelain":
		return
	GameState.update_skin_settings(_selected_skin_id, {"blend_mode": mode_idx}, true)
	_refresh_preview_and_controls()


func _set_fit_mode(mode_idx: int) -> void:
	if _selected_skin_id == "classic_porcelain":
		return
	GameState.update_skin_settings(_selected_skin_id, {"fit_mode": mode_idx}, true)
	_refresh_preview_and_controls()


func _on_reset_framing() -> void:
	if _selected_skin_id == "classic_porcelain":
		return
	SfxPlayer.play_ui_click()
	GameState.update_skin_settings(_selected_skin_id, {
		"opacity": 0.78,
		"relief": 0.78,
		"blend_mode": 0,
		"fit_mode": 0,
		"uv_scale": 1.0,
		"uv_offset_x": 0.0,
		"uv_offset_y": 0.0,
		"cover_inner_bowl": true,
	}, true)
	_refresh_preview_and_controls()


func _on_rename_submitted(new_text: String) -> void:
	if _loading_ui or not GameState.is_custom_skin(_selected_skin_id):
		return
	GameState.rename_custom_skin(_selected_skin_id, new_text)
	_rebuild_wardrobe_list()
	_preview_title.text = GameState.get_skin_display_name(_selected_skin_id)


func _on_delete_pressed() -> void:
	if not GameState.is_custom_skin(_selected_skin_id):
		return
	if not _delete_armed:
		_delete_armed = true
		_delete_btn.text = "Confirm?"
		SfxPlayer.play_ui_click()
		return
	SfxPlayer.play_ui_click()
	GameState.delete_custom_skin(_selected_skin_id)
	_selected_skin_id = GameState.active_skin_id
	_delete_armed = false
	_delete_btn.text = "Delete"
	_rebuild_wardrobe_list()
	_refresh_preview_and_controls()
	_set_status("Custom skin removed.", UiThemeFactory.TEXT_MUTED)


func _on_buy_single_token() -> void:
	if GameState.buy_tokens(1):
		SfxPlayer.play_token_buy()
		_set_status("Purchased +1 Skin Token! Click 'Upload Custom Skin' or unlock a Designer Skin.", UiThemeFactory.ACCENT_GOLD)
		_refresh_preview_and_controls()
	else:
		_set_status("Need %s PTS to buy 1 Skin Token — aim for Bullseyes to earn fast!" % NumberFormatter.format_int(GameState.TOKEN_COST_SINGLE), UiThemeFactory.ACCENT_CORAL)


func _on_buy_pack_tokens() -> void:
	if GameState.buy_tokens(GameState.TOKEN_PACK5_AMOUNT):
		SfxPlayer.play_token_buy()
		_set_status("Purchased 5× Skin Token Pack! Upload up to 5 custom toilet skins!", UiThemeFactory.ACCENT_GOLD)
		_refresh_preview_and_controls()
	else:
		_set_status("Need %s PTS for the 5× Skin Token Pack." % NumberFormatter.format_int(GameState.TOKEN_COST_PACK5), UiThemeFactory.ACCENT_CORAL)


func _on_equip_or_unlock_pressed() -> void:
	var sid: String = _selected_skin_id
	if GameState.is_preset_unlocked(sid) or GameState.is_custom_skin(sid):
		GameState.equip_skin(sid)
		SfxPlayer.play_skin_apply()
		_set_status("Equipped '%s' onto your toilet!" % GameState.get_skin_display_name(sid), UiThemeFactory.ACCENT_MINT)
	else:
		if GameState.unlock_preset_skin(sid):
			SfxPlayer.play_skin_apply()
			_set_status("Unlocked & equipped '%s' for 1 Skin Token!" % GameState.get_skin_display_name(sid), UiThemeFactory.ACCENT_GOLD)
		else:
			_set_status("You need 1 Skin Token! Buy one with Points above.", UiThemeFactory.ACCENT_CORAL)
	_rebuild_wardrobe_list()
	_refresh_preview_and_controls()


func _on_upload_skin_pressed() -> void:
	SfxPlayer.play_ui_click()
	if GameState.skin_tokens < 1:
		_set_status(
			"You need at least 1 Skin Token to upload a custom toilet skin! Buy 1 Token for %s PTS above." % NumberFormatter.format_int(GameState.TOKEN_COST_SINGLE),
			UiThemeFactory.ACCENT_CORAL
		)
		return
	if OS.has_feature("web"):
		_trigger_web_upload()
		return
	_file_dialog.popup_centered_ratio(0.68)


func _trigger_web_upload() -> void:
	if not OS.has_feature("web"):
		return
	_web_callback = JavaScriptBridge.create_callback(_on_web_file_loaded)
	var win: Variant = JavaScriptBridge.get_interface("window")
	if win == null:
		return
	win.set("_toiletAimSkinUploadCb", _web_callback)
	JavaScriptBridge.eval("""
		(function() {
			var inp = document.createElement('input');
			inp.type = 'file';
			inp.accept = 'image/png,image/jpeg,image/webp';
			inp.onchange = function(e) {
				var f = e.target.files && e.target.files[0];
				if (!f) return;
				var reader = new FileReader();
				reader.onload = function(ev) {
					var res = String(ev.target.result || '');
					var b64 = res.indexOf(',') >= 0 ? res.split(',')[1] : res;
					if (window._toiletAimSkinUploadCb) {
						window._toiletAimSkinUploadCb(f.name, b64);
					}
				};
				reader.readAsDataURL(f);
			};
			inp.click();
		})();
	""", true)


func _on_web_file_loaded(args: Array) -> void:
	if args.size() < 2 or GameState.skin_tokens < 1:
		return
	var fname: String = String(args[0])
	var b64: String = String(args[1])
	var bytes: PackedByteArray = Marshalls.base64_to_raw(b64)
	if bytes.is_empty():
		_set_status("Could not decode uploaded image.", UiThemeFactory.ACCENT_CORAL)
		return
	var temp_id: String = "skin_%d_%d" % [Time.get_unix_time_from_system(), randi() % 9999]
	var saved: String = ImageUploadUtil.save_uploaded_skin_from_bytes(temp_id, bytes, fname.get_extension().to_lower())
	if saved.is_empty():
		_set_status("Unsupported image format. Please upload PNG, JPG, or WEBP.", UiThemeFactory.ACCENT_CORAL)
		return
	_finalize_uploaded_skin(saved, fname)


func _on_file_selected(path: String) -> void:
	if GameState.skin_tokens < 1:
		_set_status("Need 1 Skin Token before uploading!", UiThemeFactory.ACCENT_CORAL)
		return
	if not ImageUploadUtil.is_supported_image_file(path):
		_set_status("Unsupported file type. Choose PNG, JPG, JPEG, or WEBP.", UiThemeFactory.ACCENT_CORAL)
		return
	var temp_id: String = "skin_%d_%d" % [Time.get_unix_time_from_system(), randi() % 9999]
	var saved: String = ImageUploadUtil.save_uploaded_skin_from_path(temp_id, path)
	if saved.is_empty():
		_set_status("Could not read image file: %s" % path.get_file(), UiThemeFactory.ACCENT_CORAL)
		return
	_finalize_uploaded_skin(saved, path.get_file())


func _on_files_dropped(files: PackedStringArray) -> void:
	if not visible or files.is_empty():
		return
	if GameState.skin_tokens < 1:
		_set_status("Buy 1 Skin Token first, then drop your image onto the window!", UiThemeFactory.ACCENT_CORAL)
		return
	for p in files:
		if ImageUploadUtil.is_supported_image_file(p):
			_on_file_selected(p)
			return
	_set_status("Dropped file is not a supported image (.png, .jpg, .webp).", UiThemeFactory.ACCENT_CORAL)


func _finalize_uploaded_skin(saved_path: String, orig_name: String) -> void:
	var new_id: String = GameState.register_uploaded_custom_skin(saved_path, orig_name)
	if new_id.is_empty():
		ImageUploadUtil.delete_custom_skin_file(saved_path)
		_set_status("Failed to mint custom toilet skin.", UiThemeFactory.ACCENT_CORAL)
		return
	_selected_skin_id = new_id
	SfxPlayer.play_skin_apply()
	_rebuild_wardrobe_list()
	_refresh_preview_and_controls()
	_set_status("Uploaded '%s' for 1 Token! Use the sliders on the right to tune Opacity & 3D Glaze!" % orig_name, UiThemeFactory.ACCENT_LIME)


func _set_status(msg: String, col: Color) -> void:
	if _status_lbl == null:
		return
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override("font_color", col)
