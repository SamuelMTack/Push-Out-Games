class_name EnemyCustomizerModal
extends Control
## Flagship In-Game Enemy Image Studio!
## Swap ANY of the 8 Villain images (or ALL 8 at once) with custom .png / .jpg / .webp files via:
##   1) Native OS FileDialog (Desktop)
##   2) HTML5 <input type="file"> via JavaScriptBridge (Web export)
##   3) Drag & Drop image files straight onto the game window!
## Features live stage preview WITH the translucent foreground Hero in front,
## 4 framing modes (Cutout / Arena Card / Emblem / Full Fit), 1-click Solid-BG Auto-Remover,
## scale / vertical offset / flip controls, custom Villain name & title, Pin-to-Fight option,
## and instant live hot-swap mid-battle!

signal closed
signal fight_villain_requested(slot_index: int)

var _selected_slot: int = 0
var _loading_ui: bool = false
var _apply_all_pending: bool = false
var _reset_all_armed: bool = false
var _web_callback: Variant = null

var _file_dialog: FileDialog

var _slot_btns: Array[Button] = []
var _slot_thumbs: Array[TextureRect] = []
var _slot_names: Array[Label] = []
var _slot_badges: Array[Label] = []

var _preview_bg: ColorRect
var _preview_bg_mat: ShaderMaterial
var _preview_villain: TextureRect
var _preview_villain_mat: ShaderMaterial
var _preview_hero: HeroFighterView
var _preview_time: float = 0.0

var _slot_title_lbl: Label
var _slot_desc_lbl: Label
var _source_lbl: Label
var _name_edit: LineEdit
var _title_edit: LineEdit
var _frame_btns: Array[Button] = []
var _remove_bg_chk: CheckButton
var _tol_slider: HSlider
var _tol_val: Label
var _scale_slider: HSlider
var _scale_val: Label
var _yoff_slider: HSlider
var _yoff_val: Label
var _flip_chk: CheckButton
var _pin_btn: Button
var _fight_now_btn: Button
var _reset_all_btn: Button
var _status_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_file_dialog = FileDialog.new()
	_file_dialog.title = "Choose Custom Enemy Image (PNG, JPG, WEBP)"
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


func open_modal(slot_idx: int = 0, show_fight_now: bool = false) -> void:
	_selected_slot = clampi(slot_idx, 0, GameState.get_villain_count() - 1)
	_reset_all_armed = false
	_apply_all_pending = false
	if _fight_now_btn != null:
		_fight_now_btn.visible = show_fight_now
	_update_reset_all_label()
	_refresh_slot_list()
	_load_slot_to_editor(_selected_slot)
	_set_status("Click 'Upload Enemy Image...' or drag & drop any PNG / JPG / WEBP onto this window!", UiThemeFactory.TEXT_MUTED)
	visible = true


func close_modal() -> void:
	visible = false
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_preview_time += minf(delta, 0.05)
	if _preview_bg_mat != null:
		_preview_bg_mat.set_shader_parameter("time_sec", _preview_time)
	if _preview_villain_mat != null:
		_preview_villain_mat.set_shader_parameter("time_sec", _preview_time)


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
	backdrop.color = Color(0.012, 0.016, 0.042, 0.88)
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
	panel.custom_minimum_size = Vector2(1080.0, 636.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 2, 34, 20, 16)
	)
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	panel.add_child(root)

	# Header Row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root.add_child(hdr)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	hdr.add_child(title_vb)

	var hdr_lbl := UiThemeFactory.make_label("ENEMY IMAGE STUDIO", 20, UiThemeFactory.ACCENT_COUNTER, true)
	title_vb.add_child(hdr_lbl)

	var sub_lbl := UiThemeFactory.make_label(
		"Swap any Villain's artwork with your own PNG / JPG / WEBP — live previewed behind the translucent foreground Hero.",
		12,
		UiThemeFactory.TEXT_MUTED
	)
	title_vb.add_child(sub_lbl)

	_reset_all_btn = Button.new()
	_reset_all_btn.text = "Reset All"
	UiThemeFactory.style_secondary_button(_reset_all_btn, 9, 12, 6, 11, UiThemeFactory.ACCENT_CRIMSON)
	_reset_all_btn.pressed.connect(_on_reset_all_pressed)
	hdr.add_child(_reset_all_btn)

	var done_btn := Button.new()
	done_btn.text = "DONE"
	UiThemeFactory.style_primary_button(done_btn, 10, 20, 7, 13, UiThemeFactory.ACCENT_BLOCK, true)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	hdr.add_child(done_btn)

	var sep := HSeparator.new()
	sep.modulate = UiThemeFactory.BORDER_SUBTLE
	root.add_child(sep)

	# Three-Column Studio Body: [Left: 8 Villain Slots] [Center: Live Arena Preview] [Right: Upload & Styling]
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)

	# ---- COLUMN 1: 8 VILLAIN ROSTER LIST ----
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(248.0, 0.0)
	left_vb.add_theme_constant_override("separation", 6)
	body.add_child(left_vb)

	left_vb.add_child(UiThemeFactory.make_label("VILLAIN ROSTER (8)", 12, UiThemeFactory.ACCENT_BLOCK))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vb.add_child(scroll)

	var slot_list := VBoxContainer.new()
	slot_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slot_list.add_theme_constant_override("separation", 6)
	scroll.add_child(slot_list)

	for i in range(GameState.get_villain_count()):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(232.0, 56.0)
		btn.clip_contents = true
		var idx_copy: int = i
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_selected_slot = idx_copy
			_refresh_slot_list()
			_load_slot_to_editor(idx_copy)
		)
		slot_list.add_child(btn)
		_slot_btns.append(btn)

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 8)
		m.add_theme_constant_override("margin_right", 8)
		m.add_theme_constant_override("margin_top", 5)
		m.add_theme_constant_override("margin_bottom", 5)
		btn.add_child(m)
		m.add_child(row)

		var thumb := TextureRect.new()
		thumb.custom_minimum_size = Vector2(44.0, 44.0)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(thumb)
		_slot_thumbs.append(thumb)

		var txt_vb := VBoxContainer.new()
		txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_vb.add_theme_constant_override("separation", 1)
		row.add_child(txt_vb)

		var n_lbl := UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_PRIMARY)
		n_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		n_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_vb.add_child(n_lbl)
		_slot_names.append(n_lbl)

		var b_lbl := UiThemeFactory.make_label("", 10, UiThemeFactory.TEXT_MUTED)
		b_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		txt_vb.add_child(b_lbl)
		_slot_badges.append(b_lbl)

	# ---- COLUMN 2: LIVE STAGE PREVIEW (VILLAIN + FOREGROUND TRANSLUCENT HERO!) ----
	var mid_vb := VBoxContainer.new()
	mid_vb.custom_minimum_size = Vector2(360.0, 0.0)
	mid_vb.add_theme_constant_override("separation", 8)
	body.add_child(mid_vb)

	_slot_title_lbl = UiThemeFactory.make_label("KUROGANE RONIN", 16, UiThemeFactory.TEXT_PRIMARY, true)
	mid_vb.add_child(_slot_title_lbl)

	_slot_desc_lbl = UiThemeFactory.make_label("", 11, UiThemeFactory.TEXT_MUTED)
	_slot_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid_vb.add_child(_slot_desc_lbl)

	var preview_frame := PanelContainer.new()
	preview_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_frame.custom_minimum_size = Vector2(360.0, 340.0)
	preview_frame.clip_contents = true
	preview_frame.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#050712"), UiThemeFactory.BORDER_STRONG, 14, 2, 12, 0, 0)
	)
	mid_vb.add_child(preview_frame)

	var stage_box := Control.new()
	stage_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_box.clip_contents = true
	preview_frame.add_child(stage_box)

	_preview_bg = ColorRect.new()
	_preview_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg_sh: Shader = load("res://shaders/battle_arena.gdshader") as Shader
	if bg_sh != null:
		_preview_bg_mat = ShaderMaterial.new()
		_preview_bg_mat.shader = bg_sh
		_preview_bg.material = _preview_bg_mat
	stage_box.add_child(_preview_bg)

	_preview_villain = TextureRect.new()
	_preview_villain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_villain.stretch_mode = TextureRect.STRETCH_SCALE
	var v_sh: Shader = load("res://shaders/enemy_portrait.gdshader") as Shader
	if v_sh != null:
		_preview_villain_mat = ShaderMaterial.new()
		_preview_villain_mat.shader = v_sh
		_preview_villain.material = _preview_villain_mat
	stage_box.add_child(_preview_villain)

	stage_box.resized.connect(_refresh_preview)

	# Translucent Foreground Hero miniature preview so you can judge visibility immediately!
	_preview_hero = HeroFighterView.new()
	_preview_hero.anchor_left = 0.24
	_preview_hero.anchor_right = 0.76
	_preview_hero.anchor_top = 0.44
	_preview_hero.anchor_bottom = 1.06
	stage_box.add_child(_preview_hero)

	var cap_lbl := UiThemeFactory.make_label("LIVE STAGE PREVIEW (HERO IN FOREGROUND)", 10, Color(1.0, 1.0, 1.0, 0.72), true)
	cap_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap_lbl.offset_top = 8.0
	stage_box.add_child(cap_lbl)

	# Quick Pin & Fight Now Row below preview
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	mid_vb.add_child(action_row)

	_pin_btn = Button.new()
	_pin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pin_btn.pressed.connect(_on_toggle_pin)
	action_row.add_child(_pin_btn)

	_fight_now_btn = Button.new()
	_fight_now_btn.text = "FIGHT NOW"
	UiThemeFactory.style_primary_button(_fight_now_btn, 9, 14, 7, 12, UiThemeFactory.ACCENT_ATTACK, false)
	_fight_now_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		var idx: int = _selected_slot
		close_modal()
		fight_villain_requested.emit(idx)
	)
	action_row.add_child(_fight_now_btn)

	# ---- COLUMN 3: UPLOAD, FRAMING, BG REMOVAL & ADJUSTMENTS ----
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 9)
	body.add_child(right_vb)

	right_vb.add_child(UiThemeFactory.make_label("UPLOAD CUSTOM ENEMY IMAGE", 12, UiThemeFactory.ACCENT_COUNTER))

	_source_lbl = UiThemeFactory.make_label("Source: Built-in Villain Art", 11, UiThemeFactory.TEXT_SECONDARY)
	_source_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right_vb.add_child(_source_lbl)

	var up_btns := HBoxContainer.new()
	up_btns.add_theme_constant_override("separation", 8)
	right_vb.add_child(up_btns)

	var upload_btn := Button.new()
	upload_btn.text = "Upload Enemy Image..."
	upload_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(upload_btn, 10, 14, 8, 13, UiThemeFactory.ACCENT_COUNTER, true)
	upload_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_apply_all_pending = false
		_open_image_picker()
	)
	up_btns.add_child(upload_btn)

	var apply_all_btn := Button.new()
	apply_all_btn.text = "Apply to ALL 8"
	UiThemeFactory.style_secondary_button(apply_all_btn, 10, 11, 8, 12, UiThemeFactory.ACCENT_VIOLET)
	apply_all_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_apply_all_pending = true
		_open_image_picker()
	)
	up_btns.add_child(apply_all_btn)

	var reset_slot_btn := Button.new()
	reset_slot_btn.text = "Reset"
	UiThemeFactory.style_secondary_button(reset_slot_btn, 10, 10, 8, 12)
	reset_slot_btn.pressed.connect(_on_reset_slot_pressed)
	up_btns.add_child(reset_slot_btn)

	# Custom Name & Title Row
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(name_row)

	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.placeholder_text = "Custom Villain Name..."
	_name_edit.add_theme_font_size_override("font_size", 13)
	_name_edit.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 8, 1, 0, 10, 6))
	_name_edit.text_changed.connect(_on_text_edited)
	name_row.add_child(_name_edit)

	_title_edit = LineEdit.new()
	_title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_edit.placeholder_text = "Subtitle / Title..."
	_title_edit.add_theme_font_size_override("font_size", 13)
	_title_edit.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 8, 1, 0, 10, 6))
	_title_edit.text_changed.connect(_on_text_edited)
	name_row.add_child(_title_edit)

	# Framing Mode Buttons
	right_vb.add_child(UiThemeFactory.make_label("IMAGE FRAMING STYLE", 11, UiThemeFactory.TEXT_MUTED))
	var frame_row := HBoxContainer.new()
	frame_row.add_theme_constant_override("separation", 6)
	right_vb.add_child(frame_row)

	var frame_names: Array[String] = ["Cutout", "Arena Card", "Emblem", "Full Fit"]
	for f_idx in range(frame_names.size()):
		var fb := Button.new()
		fb.text = frame_names[f_idx]
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mode_copy: int = f_idx
		fb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_villain_override(_selected_slot, {"frame_mode": mode_copy})
			_refresh_frame_buttons(mode_copy)
			_refresh_preview()
		)
		frame_row.add_child(fb)
		_frame_btns.append(fb)

	# Solid Background Auto-Remover Card
	var bg_card := PanelContainer.new()
	bg_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 10, 1, 0, 12, 8))
	right_vb.add_child(bg_card)

	var bg_vb := VBoxContainer.new()
	bg_vb.add_theme_constant_override("separation", 6)
	bg_card.add_child(bg_vb)

	_remove_bg_chk = CheckButton.new()
	_remove_bg_chk.text = "Auto-Remove Solid Background (for JPG / white-BG photos)"
	_remove_bg_chk.add_theme_font_size_override("font_size", 12)
	_remove_bg_chk.toggled.connect(func(on: bool) -> void:
		if _loading_ui:
			return
		SfxPlayer.play_ui_click()
		var patch: Dictionary = {"remove_bg": on}
		if on:
			patch["frame_mode"] = GameState.FrameMode.CUTOUT
		GameState.set_villain_override(_selected_slot, patch)
		_refresh_frame_buttons(GameState.get_villain_frame_mode(_selected_slot))
		_refresh_slot_list()
		_refresh_preview()
	)
	bg_vb.add_child(_remove_bg_chk)

	var tol_row := HBoxContainer.new()
	tol_row.add_theme_constant_override("separation", 8)
	bg_vb.add_child(tol_row)
	tol_row.add_child(UiThemeFactory.make_label("Cutout Tolerance:", 11, UiThemeFactory.TEXT_MUTED))

	_tol_slider = HSlider.new()
	_tol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tol_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tol_slider.min_value = 0.06
	_tol_slider.max_value = 0.52
	_tol_slider.step = 0.02
	_tol_slider.value_changed.connect(func(v: float) -> void:
		_tol_val.text = "%d%%" % int(round(v * 100.0))
		if _loading_ui:
			return
		GameState.set_villain_override(_selected_slot, {"bg_tolerance": v})
		_refresh_preview()
	)
	tol_row.add_child(_tol_slider)

	_tol_val = UiThemeFactory.make_label("22%", 11, UiThemeFactory.ACCENT_BLOCK)
	_tol_val.custom_minimum_size = Vector2(36.0, 0.0)
	_tol_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tol_row.add_child(_tol_val)

	# Scale, Vertical Offset & Flip Controls
	var sc_row := HBoxContainer.new()
	sc_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(sc_row)
	sc_row.add_child(UiThemeFactory.make_label("Enemy Scale:", 12, UiThemeFactory.TEXT_MUTED))

	_scale_slider = HSlider.new()
	_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scale_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_scale_slider.min_value = 0.60
	_scale_slider.max_value = 1.45
	_scale_slider.step = 0.05
	_scale_slider.value_changed.connect(func(v: float) -> void:
		_scale_val.text = "%d%%" % int(round(v * 100.0))
		if _loading_ui:
			return
		GameState.set_villain_override(_selected_slot, {"scale": v})
		_refresh_preview()
	)
	sc_row.add_child(_scale_slider)

	_scale_val = UiThemeFactory.make_label("100%", 12, UiThemeFactory.ACCENT_COUNTER)
	_scale_val.custom_minimum_size = Vector2(44.0, 0.0)
	_scale_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sc_row.add_child(_scale_val)

	var y_row := HBoxContainer.new()
	y_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(y_row)
	y_row.add_child(UiThemeFactory.make_label("Vertical Shift:", 12, UiThemeFactory.TEXT_MUTED))

	_yoff_slider = HSlider.new()
	_yoff_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_yoff_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_yoff_slider.min_value = -100.0
	_yoff_slider.max_value = 100.0
	_yoff_slider.step = 4.0
	_yoff_slider.value_changed.connect(func(v: float) -> void:
		_yoff_val.text = "%+dpx" % int(round(v))
		if _loading_ui:
			return
		GameState.set_villain_override(_selected_slot, {"y_offset": v})
		_refresh_preview()
	)
	y_row.add_child(_yoff_slider)

	_yoff_val = UiThemeFactory.make_label("+0px", 12, UiThemeFactory.TEXT_SECONDARY)
	_yoff_val.custom_minimum_size = Vector2(48.0, 0.0)
	_yoff_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	y_row.add_child(_yoff_val)

	_flip_chk = CheckButton.new()
	_flip_chk.text = "Flip Image Horizontally"
	_flip_chk.add_theme_font_size_override("font_size", 12)
	_flip_chk.toggled.connect(func(on: bool) -> void:
		if _loading_ui:
			return
		SfxPlayer.play_ui_click()
		GameState.set_villain_override(_selected_slot, {"flip_h": on})
		_refresh_preview()
	)
	right_vb.add_child(_flip_chk)

	# Status Footer
	_status_lbl = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_MUTED)
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status_lbl)


func _refresh_slot_list() -> void:
	for i in range(GameState.get_villain_count()):
		var selected: bool = (i == _selected_slot)
		var customized: bool = GameState.is_villain_customized(i)
		var pinned: bool = (GameState.pinned_villain_index == i)
		var vd: VillainData = GameState.get_villain_data(i)

		var border: Color = UiThemeFactory.ACCENT_COUNTER if selected else (UiThemeFactory.ACCENT_BLOCK if customized else UiThemeFactory.BORDER_SUBTLE)
		var bg: Color = UiThemeFactory.BG_CARD_HOVER if selected else UiThemeFactory.BG_CARD
		UiThemeFactory.style_secondary_button(_slot_btns[i], 10, 4, 4, 12, border, bg)

		_slot_thumbs[i].texture = GameState.get_villain_texture(i)
		_slot_names[i].text = "%d. %s" % [i + 1, GameState.get_effective_villain_name(i)]

		var tags: PackedStringArray = PackedStringArray()
		if customized:
			tags.append("CUSTOM")
		if pinned:
			tags.append("PINNED")
		if vd.is_boss:
			tags.append("BOSS")
		if tags.is_empty():
			_slot_badges[i].text = vd.villain_title
			_slot_badges[i].add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		else:
			_slot_badges[i].text = " • ".join(tags)
			_slot_badges[i].add_theme_color_override("font_color", UiThemeFactory.ACCENT_COUNTER if customized else UiThemeFactory.ACCENT_BLOCK)


func _load_slot_to_editor(idx: int) -> void:
	_loading_ui = true
	var vd: VillainData = GameState.get_villain_data(idx)
	var ov: Dictionary = GameState.get_villain_override(idx)

	_slot_title_lbl.text = "%s — %s" % [GameState.get_effective_villain_name(idx).to_upper(), GameState.get_effective_villain_title(idx)]
	_slot_desc_lbl.text = vd.archetype_desc

	var orig_name: String = String(ov.get("orig_name", ""))
	var img_path: String = String(ov.get("image_path", ""))
	if not img_path.is_empty():
		_source_lbl.text = "Custom Image: %s" % (orig_name if not orig_name.is_empty() else img_path.get_file())
		_source_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_MINT)
	else:
		_source_lbl.text = "Source: Built-in %s Art" % vd.villain_name
		_source_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)

	_name_edit.text = String(ov.get("custom_name", ""))
	_name_edit.placeholder_text = vd.villain_name
	_title_edit.text = String(ov.get("custom_title", ""))
	_title_edit.placeholder_text = vd.villain_title

	_refresh_frame_buttons(GameState.get_villain_frame_mode(idx))
	_remove_bg_chk.button_pressed = GameState.get_villain_remove_bg(idx)
	_tol_slider.value = GameState.get_villain_bg_tolerance(idx)
	_tol_val.text = "%d%%" % int(round(_tol_slider.value * 100.0))
	_scale_slider.value = GameState.get_villain_scale(idx)
	_scale_val.text = "%d%%" % int(round(_scale_slider.value * 100.0))
	_yoff_slider.value = GameState.get_villain_y_offset(idx)
	_yoff_val.text = "%+dpx" % int(round(_yoff_slider.value))
	_flip_chk.button_pressed = GameState.get_villain_flip_h(idx)

	_refresh_pin_button()
	_refresh_preview()
	_loading_ui = false


func _refresh_frame_buttons(active_mode: int) -> void:
	for i in range(_frame_btns.size()):
		if i == active_mode:
			UiThemeFactory.style_primary_button(_frame_btns[i], 8, 8, 5, 11, UiThemeFactory.ACCENT_BLOCK, true)
		else:
			UiThemeFactory.style_secondary_button(_frame_btns[i], 8, 8, 5, 11)


func _refresh_pin_button() -> void:
	var is_pinned: bool = (GameState.pinned_villain_index == _selected_slot)
	if is_pinned:
		_pin_btn.text = "PINNED (Always Fight)"
		UiThemeFactory.style_primary_button(_pin_btn, 9, 12, 7, 12, UiThemeFactory.ACCENT_MINT, true)
	else:
		_pin_btn.text = "Pin This Villain (Currently Random)"
		UiThemeFactory.style_secondary_button(_pin_btn, 9, 12, 7, 12, UiThemeFactory.BORDER_GOLD)


func _refresh_preview() -> void:
	if _preview_villain == null or _preview_bg == null:
		return
	var vd: VillainData = GameState.get_villain_data(_selected_slot)
	var tex: Texture2D = GameState.get_villain_texture(_selected_slot)
	_preview_villain.texture = tex

	var sc: float = GameState.get_villain_scale(_selected_slot)
	var yoff: float = GameState.get_villain_y_offset(_selected_slot) * 0.55
	var box_sz: Vector2 = _preview_bg.size
	if box_sz.x < 40.0 or box_sz.y < 40.0:
		box_sz = Vector2(360.0, 340.0)
	var dim: float = minf(box_sz.x, box_sz.y) * 0.74 * sc
	_preview_villain.size = Vector2(dim, dim)
	_preview_villain.position = Vector2((box_sz.x - dim) * 0.5, box_sz.y * 0.45 - dim * 0.50 + yoff)

	if _preview_villain_mat != null:
		var aspect: float = 1.0
		if tex != null and tex.get_height() > 0:
			aspect = float(tex.get_width()) / float(tex.get_height())
		_preview_villain_mat.set_shader_parameter("frame_mode", GameState.get_villain_frame_mode(_selected_slot))
		_preview_villain_mat.set_shader_parameter("tex_aspect", aspect)
		_preview_villain_mat.set_shader_parameter("flip_h", GameState.get_villain_flip_h(_selected_slot))
		_preview_villain_mat.set_shader_parameter("rim_color", vd.primary_color)
		_preview_villain_mat.set_shader_parameter("secondary_color", vd.secondary_color)

	if _preview_bg_mat != null:
		_preview_bg_mat.set_shader_parameter("top_color", vd.arena_tint_top)
		_preview_bg_mat.set_shader_parameter("bottom_color", vd.arena_tint_bottom)
		_preview_bg_mat.set_shader_parameter("accent_color", vd.primary_color)
		_preview_bg_mat.set_shader_parameter("secondary_color", vd.secondary_color)


func _on_text_edited(_new_text: String) -> void:
	if _loading_ui:
		return
	GameState.set_villain_override(_selected_slot, {
		"custom_name": _name_edit.text.strip_edges(),
		"custom_title": _title_edit.text.strip_edges(),
	})
	_slot_title_lbl.text = "%s — %s" % [GameState.get_effective_villain_name(_selected_slot).to_upper(), GameState.get_effective_villain_title(_selected_slot)]
	_refresh_slot_list()


func _on_toggle_pin() -> void:
	SfxPlayer.play_ui_click()
	if GameState.pinned_villain_index == _selected_slot:
		GameState.set_pinned_villain(-1)
		_set_status("Opponent mode set back to Random Villain each wave!", UiThemeFactory.ACCENT_BLOCK)
	else:
		GameState.set_pinned_villain(_selected_slot)
		_set_status("Pinned %s! Every wave will duel this Villain until unpinned." % GameState.get_effective_villain_name(_selected_slot), UiThemeFactory.ACCENT_MINT)
	_refresh_pin_button()
	_refresh_slot_list()


func _on_reset_slot_pressed() -> void:
	SfxPlayer.play_ui_click()
	GameState.reset_villain_override(_selected_slot)
	_refresh_slot_list()
	_load_slot_to_editor(_selected_slot)
	_set_status("Restored default Villain art & settings for slot %d." % (_selected_slot + 1), UiThemeFactory.TEXT_SECONDARY)


func _on_reset_all_pressed() -> void:
	SfxPlayer.play_ui_click()
	if not _reset_all_armed:
		_reset_all_armed = true
		_update_reset_all_label()
		_set_status("Click 'Confirm Reset All' again to clear ALL 8 custom Villain images.", UiThemeFactory.ACCENT_ORANGE)
		return
	_reset_all_armed = false
	GameState.reset_all_villain_overrides()
	_update_reset_all_label()
	_refresh_slot_list()
	_load_slot_to_editor(_selected_slot)
	_set_status("All 8 Villains reset to their built-in artwork.", UiThemeFactory.TEXT_SECONDARY)


func _update_reset_all_label() -> void:
	if _reset_all_btn == null:
		return
	_reset_all_btn.text = "Confirm Reset All?" if _reset_all_armed else "Reset All"


func _open_image_picker() -> void:
	if OS.has_feature("web"):
		_trigger_web_upload()
		return
	_file_dialog.popup_centered_ratio(0.68)


func _trigger_web_upload() -> void:
	if not OS.has_feature("web"):
		return
	_web_callback = JavaScriptBridge.create_callback(_on_web_file_loaded)
	var win: Variant = JavaScriptBridge.get_interface("window")
	if win != null:
		win._clickBattlerUploadCb = _web_callback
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
					if (window._clickBattlerUploadCb) {
						window._clickBattlerUploadCb(f.name, b64);
					}
				};
				reader.readAsDataURL(f);
			};
			inp.click();
		})();
	""", true)


func _on_web_file_loaded(args: Array) -> void:
	if args.size() < 2:
		return
	var fname: String = String(args[0])
	var b64: String = String(args[1])
	var bytes: PackedByteArray = Marshalls.base64_to_raw(b64)
	if bytes.is_empty():
		_set_status("Could not decode uploaded image.", UiThemeFactory.ACCENT_CRIMSON)
		return
	var saved: String = ImageUploadUtil.save_uploaded_enemy_from_bytes(_selected_slot, bytes, fname.get_extension().to_lower())
	if saved.is_empty():
		_set_status("Unsupported format — please choose a PNG, JPG, or WEBP image.", UiThemeFactory.ACCENT_CRIMSON)
		return
	_finish_apply_uploaded_image(saved, fname)


func _on_file_selected(path: String) -> void:
	if not ImageUploadUtil.is_supported_image_file(path):
		_set_status("Unsupported file. Please select a .png, .jpg, .jpeg, or .webp image.", UiThemeFactory.ACCENT_CRIMSON)
		return
	var saved: String = ImageUploadUtil.save_uploaded_enemy_image(_selected_slot, path)
	if saved.is_empty():
		_set_status("Could not read image: %s" % path.get_file(), UiThemeFactory.ACCENT_CRIMSON)
		return
	_finish_apply_uploaded_image(saved, path.get_file())


func _on_files_dropped(files: PackedStringArray) -> void:
	if not visible or files.is_empty():
		return
	for p in files:
		if ImageUploadUtil.is_supported_image_file(p):
			_apply_all_pending = false
			_on_file_selected(p)
			return
	_set_status("Dropped file is not a supported image (.png, .jpg, .webp).", UiThemeFactory.ACCENT_CRIMSON)


func _finish_apply_uploaded_image(saved_path: String, orig_label: String) -> void:
	var has_alpha: bool = ImageUploadUtil.has_transparent_corners(saved_path)
	var chosen_frame: int = GameState.FrameMode.CUTOUT if has_alpha else GameState.FrameMode.ARENA_CARD
	var remove_bg: bool = GameState.get_villain_remove_bg(_selected_slot)
	if remove_bg:
		chosen_frame = GameState.FrameMode.CUTOUT

	if _apply_all_pending:
		_apply_all_pending = false
		var ok: bool = GameState.apply_image_to_all_villains(
			saved_path,
			chosen_frame,
			remove_bg,
			GameState.get_villain_bg_tolerance(_selected_slot),
			GameState.get_villain_scale(_selected_slot),
			orig_label
		)
		if ok:
			_refresh_slot_list()
			_load_slot_to_editor(_selected_slot)
			_set_status("Applied '%s' to ALL 8 Villains!" % orig_label, UiThemeFactory.ACCENT_MINT)
		else:
			_set_status("Failed applying image to all villains.", UiThemeFactory.ACCENT_CRIMSON)
		return

	GameState.set_villain_override(_selected_slot, {
		"image_path": saved_path,
		"orig_name": orig_label,
		"frame_mode": chosen_frame,
	})
	_refresh_slot_list()
	_load_slot_to_editor(_selected_slot)
	_set_status("Loaded '%s'! Saved permanently & live-updated in battle." % orig_label, UiThemeFactory.ACCENT_MINT)


func _set_status(msg: String, col: Color) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg
		_status_lbl.add_theme_color_override("font_color", col)
