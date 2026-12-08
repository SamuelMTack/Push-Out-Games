class_name EnemyCustomizerModal
extends Control
## Flagship in-game Enemy Image Customizer modal!
## Swap ANY of the 10 distinct enemy images — or ALL 10 at once — with any uploaded
## .png / .jpg / .jpeg / .webp image via:
##   1) Native OS FileDialog (Desktop)
##   2) HTML5 <input type="file"> via JavaScriptBridge (Web export)
##   3) Drag & Drop image files directly onto the game window!
## Includes live 3D-style billboard framing preview (Cutout / Neon Card / Circle / Fit),
## one-click Solid-BG Auto-Remover w/ tolerance slider, sprite scale, custom enemy name,
## persistent save in user://custom_enemies/, and INSTANT mid-level live hot-swap!

signal closed
signal enemies_updated

var _selected_slot: int = 0
var _file_dialog: FileDialog
var _apply_all_pending: bool = false
var _loading_ui: bool = false
var _web_callback: Variant = null

var _slot_buttons: Array[Button] = []
var _slot_thumbs: Array[TextureRect] = []
var _slot_badges: Array[Label] = []
var _slot_names: Array[Label] = []

var _title_lbl: Label
var _role_lbl: Label
var _preview_canvas: _EnemyBillboardPreview
var _source_lbl: Label
var _name_edit: LineEdit
var _frame_btns: Array[Button] = []
var _remove_bg_check: CheckButton
var _tol_slider: HSlider
var _tol_val: Label
var _scale_slider: HSlider
var _scale_val: Label
var _status_lbl: Label
var _reset_all_armed: bool = false
var _reset_all_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	_file_dialog = FileDialog.new()
	_file_dialog.title = "Upload Custom Enemy Image (PNG, JPG, WEBP)"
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


func open_modal(slot_idx: int = 0) -> void:
	_selected_slot = clampi(slot_idx, 0, GameState.get_enemy_count() - 1)
	_reset_all_armed = false
	_update_reset_all_text()
	_refresh_slot_grid()
	_load_slot_into_editor(_selected_slot)
	_set_status("Tip: Click 'Upload Image...' OR drag & drop any PNG / JPG / WEBP onto the window!", UiThemeFactory.TEXT_MUTED)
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
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.015, 0.020, 0.048, 0.86)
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
	panel.custom_minimum_size = Vector2(1040.0, 620.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 2, 32, 22, 18)
	)
	center.add_child(panel)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 12)
	panel.add_child(root_v)

	# Header Row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var h_titles := VBoxContainer.new()
	h_titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_titles)
	var h1 := UiThemeFactory.make_label("ENEMY IMAGE CUSTOMIZER", 22, UiThemeFactory.TEXT_PRIMARY, true)
	var h2 := UiThemeFactory.make_label("Swap any of the 10 distinct enemies — or ALL 10 at once — with your own uploaded image (updates live in 3D!).", 12, UiThemeFactory.TEXT_MUTED)
	h_titles.add_child(h1)
	h_titles.add_child(h2)

	var upload_all_hdr := Button.new()
	upload_all_hdr.text = "UPLOAD TO ALL 10..."
	UiThemeFactory.style_primary_button(upload_all_hdr, 9, 14, 8, 12, UiThemeFactory.ACCENT_VIOLET)
	upload_all_hdr.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_file_picker(true)
	)
	hdr.add_child(upload_all_hdr)

	_reset_all_btn = Button.new()
	_reset_all_btn.text = "Reset All Defaults"
	UiThemeFactory.style_secondary_button(_reset_all_btn, 9, 12, 8, 12, UiThemeFactory.ACCENT_CRIMSON.darkened(0.15))
	_reset_all_btn.pressed.connect(_on_reset_all_pressed)
	hdr.add_child(_reset_all_btn)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36.0, 36.0)
	UiThemeFactory.style_secondary_button(close_btn, 9, 8, 4, 15)
	close_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	hdr.add_child(close_btn)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0.0, 1.0)
	sep.color = UiThemeFactory.BORDER_SUBTLE
	root_v.add_child(sep)

	# Body Split: Left 5x2 Slot Grid | Right Live Preview + Controls
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 18)
	root_v.add_child(body)

	# LEFT: 2x5 / 5x2 Grid -> 2 columns x 5 rows OR 2 rows x 5? With 560px width, 2 cols x 5 rows? Better: 5 cols x 2 rows is 106px each, super compact — or 2 cols x 5 rows feels cramped. Let's do a crisp 3-col? No, 10 slots -> 5x2! Wait: 580px / 5 = 110px wide cards x 195px tall, shows ALL 10 enemy portraits HUGE & side by side!
	var left_v := VBoxContainer.new()
	left_v.custom_minimum_size = Vector2(560.0, 0.0)
	left_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_v.add_theme_constant_override("separation", 8)
	body.add_child(left_v)

	var grid_lbl := UiThemeFactory.make_label("SELECT ENEMY SLOT (1–10)", 11, UiThemeFactory.ACCENT_CYAN, true)
	left_v.add_child(grid_lbl)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	left_v.add_child(grid)

	_slot_buttons.clear()
	_slot_thumbs.clear()
	_slot_badges.clear()
	_slot_names.clear()

	for i in range(10):
		var ed: FpsEnemyData = GameState.get_enemy_data(i)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(102.0, 175.0)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var slot_copy: int = i
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_nav()
			_select_slot(slot_copy)
		)
		grid.add_child(btn)
		_slot_buttons.append(btn)

		var mv := MarginContainer.new()
		mv.set_anchors_preset(Control.PRESET_FULL_RECT)
		mv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mv.add_theme_constant_override("margin_left", 6)
		mv.add_theme_constant_override("margin_right", 6)
		mv.add_theme_constant_override("margin_top", 6)
		mv.add_theme_constant_override("margin_bottom", 6)
		btn.add_child(mv)

		var cv := VBoxContainer.new()
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_theme_constant_override("separation", 4)
		mv.add_child(cv)

		var top_r := HBoxContainer.new()
		top_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.add_child(top_r)

		var lv_tag := UiThemeFactory.make_label("LV%d" % ed.intro_level, 10, ed.accent_color, true)
		lv_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lv_tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(lv_tag)

		var badge := UiThemeFactory.make_label("CUSTOM", 9, UiThemeFactory.ACCENT_LIME, true)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.visible = false
		top_r.add_child(badge)
		_slot_badges.append(badge)

		var thumb_bg := PanelContainer.new()
		thumb_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_bg.size_flags_vertical = Control.SIZE_EXPAND_FILL
		thumb_bg.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.035, 0.048, 0.09, 0.95), Color(0.18, 0.24, 0.38, 0.8), 8, 1, 0, 4, 4))
		cv.add_child(thumb_bg)

		var tr := TextureRect.new()
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tr.size_flags_vertical = Control.SIZE_EXPAND_FILL
		thumb_bg.add_child(tr)
		_slot_thumbs.append(tr)

		var nm := UiThemeFactory.make_label(ed.enemy_name, 10, UiThemeFactory.TEXT_PRIMARY, true)
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.clip_text = true
		cv.add_child(nm)
		_slot_names.append(nm)

		var rl := UiThemeFactory.make_label(ed.role_tag, 9, UiThemeFactory.TEXT_MUTED)
		rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(rl)

	# Drop-zone info bar under grid
	var drop_hint := PanelContainer.new()
	drop_hint.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.06, 0.11, 0.20, 0.72), UiThemeFactory.ACCENT_CYAN.darkened(0.35), 9, 1, 0, 12, 7))
	left_v.add_child(drop_hint)
	var drop_lbl := UiThemeFactory.make_label("Drag & drop any PNG, JPG, or WEBP onto this window to replace the selected enemy instantly!", 11, UiThemeFactory.TEXT_SECONDARY)
	drop_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drop_hint.add_child(drop_lbl)

	# RIGHT: Live Inspector & Upload Controls
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 14, 1, 8, 16, 14))
	body.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 9)
	right_panel.add_child(rv)

	var rh := HBoxContainer.new()
	rv.add_child(rh)
	_title_lbl = UiThemeFactory.make_label("Slot 1 — Scrap Drone", 16, UiThemeFactory.TEXT_PRIMARY, true)
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rh.add_child(_title_lbl)
	_role_lbl = UiThemeFactory.make_label("SCOUT • LV 1", 11, UiThemeFactory.ACCENT_ORANGE, true)
	rh.add_child(_role_lbl)

	# Live 3D-style billboard preview box
	_preview_canvas = _EnemyBillboardPreview.new()
	_preview_canvas.custom_minimum_size = Vector2(0.0, 198.0)
	_preview_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.add_child(_preview_canvas)

	_source_lbl = UiThemeFactory.make_label("Source: Default sprite (enemy_01.png)", 11, UiThemeFactory.TEXT_MUTED)
	_source_lbl.clip_text = true
	rv.add_child(_source_lbl)

	# Upload & Reset Row
	var up_row := HBoxContainer.new()
	up_row.add_theme_constant_override("separation", 8)
	rv.add_child(up_row)

	var up_btn := Button.new()
	up_btn.text = "UPLOAD IMAGE..."
	up_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(up_btn, 9, 14, 9, 13, UiThemeFactory.ACCENT_CYAN, true)
	up_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_file_picker(false)
	)
	up_row.add_child(up_btn)

	var clone_all_btn := Button.new()
	clone_all_btn.text = "Copy to All 10"
	UiThemeFactory.style_secondary_button(clone_all_btn, 9, 11, 9, 11, UiThemeFactory.ACCENT_VIOLET)
	clone_all_btn.pressed.connect(_on_copy_current_to_all)
	up_row.add_child(clone_all_btn)

	var reset_one := Button.new()
	reset_one.text = "Reset"
	UiThemeFactory.style_secondary_button(reset_one, 9, 11, 9, 11)
	reset_one.pressed.connect(_on_reset_slot)
	up_row.add_child(reset_one)

	# Custom Display Name
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	rv.add_child(name_row)
	name_row.add_child(UiThemeFactory.make_label("Name:", 12, UiThemeFactory.TEXT_SECONDARY))
	_name_edit = LineEdit.new()
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.placeholder_text = "Leave blank for default name..."
	_name_edit.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(Color(0.04, 0.06, 0.12, 0.95), UiThemeFactory.BORDER_SUBTLE, 7, 1, 0, 10, 5))
	_name_edit.add_theme_stylebox_override("focus", UiThemeFactory.make_panel(Color(0.05, 0.08, 0.16, 0.98), UiThemeFactory.ACCENT_CYAN, 7, 1, 0, 10, 5))
	_name_edit.add_theme_font_size_override("font_size", 12)
	_name_edit.text_changed.connect(_on_name_changed)
	name_row.add_child(_name_edit)

	# Frame Style Pills
	var fr_lbl := UiThemeFactory.make_label("3D Billboard Frame Style", 11, UiThemeFactory.TEXT_SECONDARY, true)
	rv.add_child(fr_lbl)
	var fr_row := HBoxContainer.new()
	fr_row.add_theme_constant_override("separation", 6)
	rv.add_child(fr_row)
	var mode_names: Array[String] = ["Cutout", "Neon Card", "Circle", "Fit Full"]
	_frame_btns.clear()
	for mi in range(mode_names.size()):
		var mb := Button.new()
		mb.text = mode_names[mi]
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mode_copy: int = mi
		mb.pressed.connect(func() -> void:
			SfxPlayer.play_nav()
			_set_frame_mode(mode_copy)
		)
		fr_row.add_child(mb)
		_frame_btns.append(mb)

	# Auto Remove Solid Background toggle + Tolerance slider
	var bg_row := HBoxContainer.new()
	bg_row.add_theme_constant_override("separation", 8)
	rv.add_child(bg_row)
	_remove_bg_check = CheckButton.new()
	_remove_bg_check.text = "Auto Remove Solid BG"
	_remove_bg_check.add_theme_font_size_override("font_size", 12)
	_remove_bg_check.toggled.connect(_on_remove_bg_toggled)
	bg_row.add_child(_remove_bg_check)

	_tol_slider = HSlider.new()
	_tol_slider.min_value = 0.05
	_tol_slider.max_value = 0.55
	_tol_slider.step = 0.01
	_tol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tol_slider.value_changed.connect(_on_tol_changed)
	bg_row.add_child(_tol_slider)
	_tol_val = UiThemeFactory.make_label("22%", 11, UiThemeFactory.TEXT_MUTED)
	_tol_val.custom_minimum_size = Vector2(34.0, 0.0)
	_tol_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bg_row.add_child(_tol_val)

	# Sprite Scale Slider
	var sc_row := HBoxContainer.new()
	sc_row.add_theme_constant_override("separation", 8)
	rv.add_child(sc_row)
	sc_row.add_child(UiThemeFactory.make_label("3D Size:", 12, UiThemeFactory.TEXT_SECONDARY))
	_scale_slider = HSlider.new()
	_scale_slider.min_value = 0.70
	_scale_slider.max_value = 1.60
	_scale_slider.step = 0.05
	_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scale_slider.value_changed.connect(_on_scale_changed)
	sc_row.add_child(_scale_slider)
	_scale_val = UiThemeFactory.make_label("1.00×", 11, UiThemeFactory.TEXT_PRIMARY)
	_scale_val.custom_minimum_size = Vector2(44.0, 0.0)
	_scale_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sc_row.add_child(_scale_val)

	# Footer bar
	var ftr := HBoxContainer.new()
	ftr.add_theme_constant_override("separation", 12)
	root_v.add_child(ftr)

	_status_lbl = UiThemeFactory.make_label("", 11, UiThemeFactory.TEXT_MUTED)
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.clip_text = true
	ftr.add_child(_status_lbl)

	var done_btn := Button.new()
	done_btn.text = "DONE — APPLY LIVE"
	UiThemeFactory.style_primary_button(done_btn, 10, 22, 9, 13, UiThemeFactory.ACCENT_LIME, true)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	ftr.add_child(done_btn)


func _select_slot(slot: int) -> void:
	_selected_slot = clampi(slot, 0, GameState.get_enemy_count() - 1)
	_refresh_slot_grid()
	_load_slot_into_editor(_selected_slot)


func _refresh_slot_grid() -> void:
	for i in range(10):
		var ed: FpsEnemyData = GameState.get_enemy_data(i)
		var is_sel: bool = (i == _selected_slot)
		var is_custom: bool = GameState.has_custom_enemy_image(i)
		var border_c: Color = ed.accent_color if is_sel else (UiThemeFactory.ACCENT_LIME.darkened(0.2) if is_custom else UiThemeFactory.BORDER_SUBTLE)
		var bg_c: Color = Color(0.14, 0.20, 0.36, 0.98) if is_sel else UiThemeFactory.BG_CARD
		var sb := UiThemeFactory.make_panel(bg_c, border_c, 10, 2 if is_sel else 1, 8 if is_sel else 2, 0, 0)
		var hsb := UiThemeFactory.make_panel(bg_c.lightened(0.10), border_c.lightened(0.25), 10, 2, 8, 0, 0)
		_slot_buttons[i].add_theme_stylebox_override("normal", sb)
		_slot_buttons[i].add_theme_stylebox_override("hover", hsb)
		_slot_buttons[i].add_theme_stylebox_override("pressed", sb)
		_slot_buttons[i].add_theme_stylebox_override("focus", hsb)
		_slot_thumbs[i].texture = GameState.get_effective_enemy_texture(i)
		_slot_badges[i].visible = is_custom
		_slot_names[i].text = GameState.get_effective_enemy_name(i)


func _load_slot_into_editor(slot: int) -> void:
	_loading_ui = true
	var ed: FpsEnemyData = GameState.get_enemy_data(slot)
	var ov: Dictionary = GameState.get_enemy_override(slot)
	var eff_name: String = GameState.get_effective_enemy_name(slot)
	_title_lbl.text = "Slot %d — %s" % [slot + 1, eff_name]
	_role_lbl.text = "%s • LV %d" % [ed.role_tag, ed.intro_level]
	_role_lbl.add_theme_color_override("font_color", ed.accent_color)

	if GameState.has_custom_enemy_image(slot):
		var src_lbl: String = String(ov.get("source_label", "Uploaded image"))
		_source_lbl.text = "Uploaded: %s" % src_lbl
		_source_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_LIME)
	else:
		_source_lbl.text = "Default: enemy_%02d.png" % (slot + 1)
		_source_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)

	_name_edit.text = String(ov.get("custom_name", ""))
	var fm: int = GameState.get_effective_enemy_frame_mode(slot)
	for mi in range(_frame_btns.size()):
		UiThemeFactory.style_pill_toggle(_frame_btns[mi], mi == fm, ed.accent_color, 11, 8, 5)

	var rbg: bool = GameState.get_effective_enemy_remove_bg(slot)
	var tol: float = GameState.get_effective_enemy_bg_tolerance(slot)
	var sc: float = GameState.get_effective_enemy_scale(slot)
	_remove_bg_check.button_pressed = rbg
	_tol_slider.value = tol
	_tol_slider.editable = rbg
	_tol_val.text = "%d%%" % int(round(tol * 100.0))
	_scale_slider.value = sc
	_scale_val.text = "%.2f×" % sc

	_preview_canvas.set_preview(
		GameState.get_effective_enemy_texture(slot),
		ed.accent_color,
		fm,
		sc,
		eff_name
	)
	_loading_ui = false


func _open_file_picker(apply_all: bool) -> void:
	_apply_all_pending = apply_all
	if OS.has_feature("web"):
		_trigger_web_upload()
		return
	_file_dialog.title = "Upload Image for ALL 10 Enemies" if apply_all else ("Upload Image for %s" % GameState.get_effective_enemy_name(_selected_slot))
	_file_dialog.popup_centered_ratio(0.68)


func _trigger_web_upload() -> void:
	if not OS.has_feature("web"):
		return
	_web_callback = JavaScriptBridge.create_callback(_on_web_file_loaded)
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if win == null:
		return
	win.set("_shatterSectorUploadCb", _web_callback)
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
					if (window._shatterSectorUploadCb) {
						window._shatterSectorUploadCb(f.name, b64);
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
	var ext: String = fname.get_extension().to_lower()
	var saved_path: String = ImageUploadUtil.save_uploaded_enemy_from_bytes(_selected_slot, bytes, ext)
	if saved_path.is_empty():
		_set_status("Unsupported image format. Please use PNG, JPG, or WEBP.", UiThemeFactory.ACCENT_CRIMSON)
		return
	_finish_apply_uploaded_path(saved_path, fname)


func _on_file_selected(path: String) -> void:
	if not ImageUploadUtil.is_supported_image_file(path):
		_set_status("Please choose a .png, .jpg, .jpeg, or .webp image file.", UiThemeFactory.ACCENT_CRIMSON)
		return
	var saved: String = ImageUploadUtil.save_uploaded_enemy_image(_selected_slot, path)
	if saved.is_empty():
		_set_status("Could not read image file: %s" % path.get_file(), UiThemeFactory.ACCENT_CRIMSON)
		return
	_finish_apply_uploaded_path(saved, path.get_file())


func _on_files_dropped(files: PackedStringArray) -> void:
	if not visible or files.is_empty():
		return
	for p in files:
		if ImageUploadUtil.is_supported_image_file(p):
			_apply_all_pending = false
			_on_file_selected(p)
			return
	_set_status("Dropped file is not a supported image (.png, .jpg, .webp).", UiThemeFactory.ACCENT_CRIMSON)


func _finish_apply_uploaded_path(saved_path: String, orig_label: String) -> void:
	# Detect whether uploaded image has transparent corners; if fully opaque photo, default to crisp Neon Card frame!
	var img: Image = ImageUploadUtil.load_image_from_path(saved_path)
	var has_alpha: bool = false
	if img != null and not img.is_empty():
		var w: int = img.get_width()
		var h: int = img.get_height()
		var corner_a: float = (img.get_pixel(0, 0).a + img.get_pixel(w - 1, 0).a + img.get_pixel(0, h - 1).a + img.get_pixel(w - 1, h - 1).a) * 0.25
		has_alpha = corner_a < 0.85

	var ov: Dictionary = GameState.get_enemy_override(_selected_slot)
	var chosen_frame: int = int(ov.get("frame_mode", GameState.FrameMode.CUTOUT if has_alpha else GameState.FrameMode.NEON_CARD))
	if not ov.has("image_path") and not has_alpha and not bool(ov.get("remove_bg", false)):
		chosen_frame = GameState.FrameMode.NEON_CARD

	if _apply_all_pending:
		var ok: bool = GameState.apply_enemy_override_to_all(
			saved_path, orig_label, chosen_frame,
			bool(ov.get("remove_bg", false)),
			float(ov.get("bg_tolerance", 0.22)),
			float(ov.get("scale_mult", 1.0))
		)
		_apply_all_pending = false
		if ok:
			_refresh_slot_grid()
			_load_slot_into_editor(_selected_slot)
			enemies_updated.emit()
			SfxPlayer.play_powerup()
			_set_status("Applied '%s' to ALL 10 enemies! Saved & live in 3D." % orig_label, UiThemeFactory.ACCENT_LIME)
		else:
			_set_status("Failed to apply image across all enemies.", UiThemeFactory.ACCENT_CRIMSON)
		return

	ov["image_path"] = saved_path
	ov["source_label"] = orig_label
	ov["frame_mode"] = chosen_frame
	GameState.set_enemy_override(_selected_slot, ov)
	_refresh_slot_grid()
	_load_slot_into_editor(_selected_slot)
	enemies_updated.emit()
	SfxPlayer.play_pickup()
	_set_status("Uploaded '%s' to Slot %d! Try Cutout / Neon Card / Circle or 'Auto Remove Solid BG'." % [orig_label, _selected_slot + 1], UiThemeFactory.ACCENT_LIME)


func _on_copy_current_to_all() -> void:
	SfxPlayer.play_ui_click()
	var ov: Dictionary = GameState.get_enemy_override(_selected_slot)
	var src_path: String = String(ov.get("image_path", ""))
	var src_lbl: String = String(ov.get("source_label", ""))
	if src_path.is_empty():
		var ed: FpsEnemyData = GameState.get_enemy_data(_selected_slot)
		src_path = ed.default_image_path
		src_lbl = "%s (default)" % ed.enemy_name
	var ok: bool = GameState.apply_enemy_override_to_all(
		src_path, src_lbl,
		GameState.get_effective_enemy_frame_mode(_selected_slot),
		GameState.get_effective_enemy_remove_bg(_selected_slot),
		GameState.get_effective_enemy_bg_tolerance(_selected_slot),
		GameState.get_effective_enemy_scale(_selected_slot)
	)
	if ok:
		_refresh_slot_grid()
		_load_slot_into_editor(_selected_slot)
		enemies_updated.emit()
		SfxPlayer.play_powerup()
		_set_status("Copied Slot %d image ('%s') to ALL 10 enemies!" % [_selected_slot + 1, src_lbl], UiThemeFactory.ACCENT_LIME)


func _on_name_changed(new_text: String) -> void:
	if _loading_ui:
		return
	var ov: Dictionary = GameState.get_enemy_override(_selected_slot)
	var clean: String = new_text.strip_edges()
	if clean.is_empty():
		ov.erase("custom_name")
	else:
		ov["custom_name"] = clean
	GameState.set_enemy_override(_selected_slot, ov)
	_slot_names[_selected_slot].text = GameState.get_effective_enemy_name(_selected_slot)
	_title_lbl.text = "Slot %d — %s" % [_selected_slot + 1, GameState.get_effective_enemy_name(_selected_slot)]
	_preview_canvas.enemy_label = GameState.get_effective_enemy_name(_selected_slot)
	_preview_canvas.queue_redraw()
	enemies_updated.emit()


func _set_frame_mode(mode: int) -> void:
	var ov: Dictionary = GameState.get_enemy_override(_selected_slot)
	ov["frame_mode"] = mode
	GameState.set_enemy_override(_selected_slot, ov)
	_load_slot_into_editor(_selected_slot)
	enemies_updated.emit()


func _on_remove_bg_toggled(pressed: bool) -> void:
	if _loading_ui:
		return
	var ov: Dictionary = GameState.get_enemy_override(_selected_slot)
	ov["remove_bg"] = pressed
	ov["bg_tolerance"] = _tol_slider.value
	if pressed and int(ov.get("frame_mode", 0)) == GameState.FrameMode.NEON_CARD:
		ov["frame_mode"] = GameState.FrameMode.CUTOUT
	GameState.set_enemy_override(_selected_slot, ov)
	_refresh_slot_grid()
	_load_slot_into_editor(_selected_slot)
	enemies_updated.emit()


func _on_tol_changed(val: float) -> void:
	if _loading_ui:
		return
	_tol_val.text = "%d%%" % int(round(val * 100.0))
	var ov: Dictionary = GameState.get_enemy_override(_selected_slot)
	ov["bg_tolerance"] = val
	GameState.set_enemy_override(_selected_slot, ov)
	_refresh_slot_grid()
	_load_slot_into_editor(_selected_slot)
	enemies_updated.emit()


func _on_scale_changed(val: float) -> void:
	if _loading_ui:
		return
	_scale_val.text = "%.2f×" % val
	var ov: Dictionary = GameState.get_enemy_override(_selected_slot)
	ov["scale_mult"] = val
	GameState.set_enemy_override(_selected_slot, ov)
	_preview_canvas.scale_mult = val
	_preview_canvas.queue_redraw()
	enemies_updated.emit()


func _on_reset_slot() -> void:
	SfxPlayer.play_ui_click()
	GameState.reset_enemy_override(_selected_slot)
	_refresh_slot_grid()
	_load_slot_into_editor(_selected_slot)
	enemies_updated.emit()
	_set_status("Restored Slot %d to default enemy artwork." % (_selected_slot + 1), UiThemeFactory.TEXT_SECONDARY)


func _on_reset_all_pressed() -> void:
	SfxPlayer.play_ui_click()
	if not _reset_all_armed:
		_reset_all_armed = true
		_update_reset_all_text()
		_set_status("Click 'Confirm Reset All?' again to restore all 10 default enemies.", UiThemeFactory.ACCENT_ORANGE)
		return
	_reset_all_armed = false
	_update_reset_all_text()
	GameState.reset_all_enemy_overrides()
	_refresh_slot_grid()
	_load_slot_into_editor(_selected_slot)
	enemies_updated.emit()
	_set_status("All 10 enemy images restored to defaults.", UiThemeFactory.TEXT_SECONDARY)


func _update_reset_all_text() -> void:
	if _reset_all_btn == null:
		return
	if _reset_all_armed:
		_reset_all_btn.text = "Confirm Reset All?"
		UiThemeFactory.style_primary_button(_reset_all_btn, 9, 12, 8, 12, UiThemeFactory.ACCENT_CRIMSON)
	else:
		_reset_all_btn.text = "Reset All Defaults"
		UiThemeFactory.style_secondary_button(_reset_all_btn, 9, 12, 8, 12, UiThemeFactory.ACCENT_CRIMSON.darkened(0.15))


func _set_status(msg: String, col: Color) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg
		_status_lbl.add_theme_color_override("font_color", col)


# Inner lightweight 2D live preview widget reproducing the 3D dungeon floor, aura ring,
# floating HP bar, and exact Cutout / Neon Card / Circle / Fit frame style!
class _EnemyBillboardPreview extends Control:
	var tex: Texture2D
	var accent: Color = Color("#FF8E2B")
	var frame_mode: int = 0
	var scale_mult: float = 1.0
	var enemy_label: String = ""

	func set_preview(p_tex: Texture2D, p_accent: Color, p_mode: int, p_scale: float, p_label: String) -> void:
		tex = p_tex
		accent = p_accent
		frame_mode = p_mode
		scale_mult = p_scale
		enemy_label = p_label
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# Dark dungeon backdrop gradient lines
		draw_rect(r, Color(0.032, 0.042, 0.082, 1.0), true)
		var floor_y: float = size.y * 0.78
		draw_rect(Rect2(0.0, floor_y, size.x, size.y - floor_y), Color(0.06, 0.08, 0.13, 1.0), true)
		for gx in range(9):
			var tx: float = size.x * (float(gx) / 8.0)
			draw_line(Vector2(lerpf(size.x * 0.5, tx, 0.35), floor_y), Vector2(tx, size.y), Color(accent.r, accent.g, accent.b, 0.16), 1.0)
		draw_line(Vector2(0.0, floor_y), Vector2(size.x, floor_y), Color(accent.r, accent.g, accent.b, 0.35), 1.5)

		# Grounded shadow + glowing aura ellipse
		var cx: float = size.x * 0.5
		var ay: float = size.y * 0.85
		draw_set_transform(Vector2(cx, ay), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, 60.0 * clampf(scale_mult, 0.75, 1.25), Color(0.0, 0.0, 0.0, 0.55))
		draw_arc(Vector2.ZERO, 64.0 * clampf(scale_mult, 0.75, 1.25), 0.0, TAU, 36, Color(accent.r, accent.g, accent.b, 0.72), 4.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# Sprite box sized by scale_mult
		var base_sz: float = clampf(124.0 * clampf(scale_mult, 0.72, 1.32), 82.0, size.y - 34.0)
		var box := Rect2(cx - base_sz * 0.5, ay - base_sz - 2.0, base_sz, base_sz)

		# Mock floating HP bar above enemy
		var hbw: float = clampf(base_sz * 0.68, 60.0, 120.0)
		var hbr := Rect2(cx - hbw * 0.5, maxf(8.0, box.position.y - 12.0), hbw, 7.0)
		draw_rect(hbr.grow(1.5), Color(0.02, 0.03, 0.06, 0.92), true)
		draw_rect(Rect2(hbr.position, Vector2(hbr.size.x * 0.78, hbr.size.y)), Color("#42F58D"), true)

		if tex != null:
			var tw: float = maxf(1.0, float(tex.get_width()))
			var th: float = maxf(1.0, float(tex.get_height()))
			var asp: float = tw / th
			if frame_mode == 0:
				var dr: Rect2 = _fit_rect(box, asp)
				draw_texture_rect(tex, dr, false)
			elif frame_mode == 1:
				draw_rect(box.grow(2.0), accent, true)
				draw_rect(box.grow(-3.0), Color(0.06, 0.08, 0.14, 1.0), true)
				var inner: Rect2 = box.grow(-4.0)
				draw_texture_rect_region(tex, inner, _cover_src(tw, th, 1.0))
			elif frame_mode == 2:
				var rad: float = base_sz * 0.48
				var cc: Vector2 = box.get_center()
				draw_circle(cc, rad + 3.0, accent)
				draw_circle(cc, rad - 2.5, Color(0.06, 0.08, 0.14, 1.0))
				# Approximate circular clip with textured polygon (28 segments)
				var pts := PackedVector2Array()
				var uvs := PackedVector2Array()
				var sr: Rect2 = _cover_src(tw, th, 1.0)
				for s in range(28):
					var ang: float = float(s) * TAU / 28.0
					var vx: float = cos(ang)
					var vy: float = sin(ang)
					pts.append(cc + Vector2(vx, vy) * (rad - 3.0))
					uvs.append(Vector2(
						(sr.position.x + (vx * 0.5 + 0.5) * sr.size.x) / tw,
						(sr.position.y + (vy * 0.5 + 0.5) * sr.size.y) / th
					))
				draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, tex)
				draw_arc(cc, rad, 0.0, TAU, 36, accent, 5.0, true)
			else:
				var dr: Rect2 = _fit_rect(box.grow(-3.0), asp)
				draw_rect(dr.grow(3.0), accent, true)
				draw_rect(dr, Color(0.06, 0.08, 0.14, 1.0), true)
				draw_texture_rect(tex, dr, false)

		draw_rect(r.grow(-0.5), UiThemeFactory.BORDER_SUBTLE, false, 1.5)

	func _fit_rect(bounds: Rect2, aspect: float) -> Rect2:
		var bw: float = bounds.size.x
		var bh: float = bounds.size.y
		var w: float = bw
		var h: float = bh
		if aspect > bw / bh:
			h = bw / aspect
		else:
			w = bh * aspect
		return Rect2(bounds.position.x + (bw - w) * 0.5, bounds.position.y + (bh - h) * 0.5, w, h)

	func _cover_src(tw: float, th: float, dst_aspect: float) -> Rect2:
		var src_aspect: float = tw / th
		if src_aspect > dst_aspect:
			var nw: float = th * dst_aspect
			return Rect2((tw - nw) * 0.5, 0.0, nw, th)
		var nh: float = tw / dst_aspect
		return Rect2(0.0, (th - nh) * 0.5, tw, nh)
