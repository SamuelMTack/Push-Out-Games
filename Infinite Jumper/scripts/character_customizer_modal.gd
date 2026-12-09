class_name CharacterCustomizerModal
extends Control
## Live in-game Character & Evolution Stage Image Customizer!
## Swap ANY stage image of ANY character using:
##   - Desktop native FileDialog (.png / .jpg / .jpeg / .webp)
##   - HTML5 Web export file upload (JavaScriptBridge)
##   - Drag & Drop directly onto the game window
## Also supports Auto-Remove Solid BG (flood-fill + tolerance), 4 Frame Styles
## (Cutout / Circle / Neon Card / Fit Full), custom names, custom Points & Platforms
## thresholds, Copy to All Stages, and live hot-swapping mid-run!

const CHAR_SHADER := preload("res://shaders/character_sprite.gdshader")

signal characters_updated()
signal closed()

var _char_idx: int = 0
var _stage_idx: int = 0
var _suppress_ui: bool = false

var _char_btns: Array[Button] = []
var _stage_btns: Array[Button] = []
var _stage_thumbs: Array[TextureRect] = []
var _stage_badges: Array[Label] = []

var _char_name_edit: LineEdit
var _frame_btns: Array[Button] = []
var _preview_rect: TextureRect
var _preview_mat: ShaderMaterial
var _stage_header_lbl: Label
var _status_lbl: Label
var _stage_name_edit: LineEdit
var _pts_spin: SpinBox
var _plat_spin: SpinBox
var _scale_slider: HSlider
var _scale_val_lbl: Label
var _remove_bg_btn: Button
var _tol_slider: HSlider
var _tol_val_lbl: Label

var _file_dialog: FileDialog
var _upload_apply_all: bool = false
var _web_cb_ref: Variant = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_ui()
	_setup_file_dialog()
	if get_viewport() != null and get_viewport().has_signal("files_dropped"):
		get_viewport().files_dropped.connect(_on_files_dropped)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
			close_modal()
			get_viewport().set_input_as_handled()


func open_modal(char_index: int = -1, stage_index: int = 0) -> void:
	if char_index >= 0:
		_char_idx = clampi(char_index, 0, GameState.get_character_count() - 1)
	else:
		_char_idx = GameState.selected_character_index
	_stage_idx = clampi(stage_index, 0, GameState.get_stage_count(_char_idx) - 1)
	visible = true
	_set_status("Tip: Upload any PNG/JPG/WEBP or drag & drop an image right onto this window!", UiThemeFactory.TEXT_MUTED)
	_rebuild_stage_strip()
	_refresh_all()


func close_modal() -> void:
	visible = false
	closed.emit()


func _setup_file_dialog() -> void:
	_file_dialog = FileDialog.new()
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.use_native_dialog = true
	_file_dialog.title = "Select Character Evolution Image (PNG / JPG / WEBP)"
	_file_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp ; Image Files"])
	_file_dialog.file_selected.connect(_on_desktop_file_selected)
	add_child(_file_dialog)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.012, 0.024, 0.06, 0.84)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(960.0, 610.0)
	panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#0C162E"), UiThemeFactory.BORDER_STRONG, 18, 1, 28, 22, 18)
	)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	# Header
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	root_vb.add_child(head)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 1)
	head.add_child(title_vb)

	var title := Label.new()
	title.text = "CHARACTER & EVOLUTION IMAGE CUSTOMIZER"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	title_vb.add_child(title)

	var sub := Label.new()
	sub.text = "Swap any character's 6 height-evolution images & tune Points / Platforms thresholds live!"
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	title_vb.add_child(sub)

	var done_btn := Button.new()
	done_btn.text = "DONE (ESC)"
	UiThemeFactory.style_primary_button(done_btn, 9, 16, 7, 12, UiThemeFactory.ACCENT_EMERALD)
	done_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		close_modal()
	)
	head.add_child(done_btn)

	# Character selector row
	var char_row := HBoxContainer.new()
	char_row.add_theme_constant_override("separation", 6)
	root_vb.add_child(char_row)
	for i in range(GameState.get_character_count()):
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ci: int = i
		b.pressed.connect(func() -> void:
			_char_idx = ci
			_stage_idx = clampi(_stage_idx, 0, GameState.get_stage_count(_char_idx) - 1)
			SfxPlayer.play_ui_click()
			_rebuild_stage_strip()
			_refresh_all()
		)
		char_row.add_child(b)
		_char_btns.append(b)

	# Character Name + Frame Style row
	var cmeta := PanelContainer.new()
	cmeta.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.125, 0.25, 0.92), UiThemeFactory.BORDER_SUBTLE, 10, 1, 0, 12, 7))
	root_vb.add_child(cmeta)

	var cmeta_hb := HBoxContainer.new()
	cmeta_hb.add_theme_constant_override("separation", 10)
	cmeta.add_child(cmeta_hb)

	var nm_lbl := Label.new()
	nm_lbl.text = "Name:"
	nm_lbl.add_theme_font_size_override("font_size", 12)
	nm_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	cmeta_hb.add_child(nm_lbl)

	_char_name_edit = LineEdit.new()
	_char_name_edit.custom_minimum_size = Vector2(175.0, 28.0)
	_char_name_edit.placeholder_text = "Character name..."
	_char_name_edit.text_submitted.connect(func(_t: String) -> void: _save_char_meta())
	_char_name_edit.focus_exited.connect(_save_char_meta)
	cmeta_hb.add_child(_char_name_edit)

	var fr_lbl := Label.new()
	fr_lbl.text = "Frame Style:"
	fr_lbl.add_theme_font_size_override("font_size", 12)
	fr_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	cmeta_hb.add_child(fr_lbl)

	var frame_names := ["Cutout", "Circle", "Neon Card", "Fit Full"]
	for fi in range(frame_names.size()):
		var fb := Button.new()
		fb.text = frame_names[fi]
		var f_copy: int = fi
		fb.pressed.connect(func() -> void:
			GameState.set_character_override(_char_idx, _char_name_edit.text, f_copy)
			SfxPlayer.play_ui_click()
			characters_updated.emit()
			_refresh_all()
		)
		cmeta_hb.add_child(fb)
		_frame_btns.append(fb)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmeta_hb.add_child(spacer)

	var reset_char_btn := Button.new()
	reset_char_btn.text = "Reset Character"
	UiThemeFactory.style_secondary_button(reset_char_btn, 8, 10, 4, 11, Color("#7A394C"), Color("#26131E"))
	reset_char_btn.pressed.connect(func() -> void:
		GameState.reset_character_overrides(_char_idx)
		SfxPlayer.play_ui_click()
		_set_status("Restored default images & thresholds for this character.", UiThemeFactory.ACCENT_GOLD)
		characters_updated.emit()
		_refresh_all()
	)
	cmeta_hb.add_child(reset_char_btn)

	# Stage thumbnail strip
	var strip_container := HBoxContainer.new()
	strip_container.name = "StageStrip"
	strip_container.add_theme_constant_override("separation", 8)
	root_vb.add_child(strip_container)

	# Main split body: Left large preview + Upload buttons | Right stage settings
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root_vb.add_child(body)

	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(315.0, 0.0)
	left_vb.add_theme_constant_override("separation", 8)
	body.add_child(left_vb)

	var pbox := PanelContainer.new()
	pbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pbox.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.09, 0.21, 0.94), UiThemeFactory.BORDER_SUBTLE, 14, 1, 6, 14, 14))
	left_vb.add_child(pbox)

	_preview_mat = ShaderMaterial.new()
	_preview_mat.shader = CHAR_SHADER

	_preview_rect = TextureRect.new()
	_preview_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview_rect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_preview_rect.material = _preview_mat
	pbox.add_child(_preview_rect)

	var up_btn := Button.new()
	up_btn.text = "UPLOAD IMAGE FOR THIS STAGE..."
	UiThemeFactory.style_primary_button(up_btn, 10, 14, 9, 13, UiThemeFactory.ACCENT_CYAN)
	up_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_begin_upload(false)
	)
	left_vb.add_child(up_btn)

	var up_all_hb := HBoxContainer.new()
	up_all_hb.add_theme_constant_override("separation", 8)
	left_vb.add_child(up_all_hb)

	var up_all_btn := Button.new()
	up_all_btn.text = "Upload to All 6..."
	up_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(up_all_btn, 9, 10, 6, 11, UiThemeFactory.ACCENT_VIOLET)
	up_all_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_begin_upload(true)
	)
	up_all_hb.add_child(up_all_btn)

	var rst_stage_btn := Button.new()
	rst_stage_btn.text = "Reset Stage"
	UiThemeFactory.style_secondary_button(rst_stage_btn, 9, 12, 6, 11, Color("#7A394C"), Color("#26131E"))
	rst_stage_btn.pressed.connect(func() -> void:
		GameState.reset_stage_override(_char_idx, _stage_idx)
		SfxPlayer.play_ui_click()
		_set_status("Stage reset to default sprite & threshold.", UiThemeFactory.ACCENT_GOLD)
		characters_updated.emit()
		_refresh_all()
	)
	up_all_hb.add_child(rst_stage_btn)

	# Right controls panel
	var right_pc := PanelContainer.new()
	right_pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_pc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.075, 0.12, 0.24, 0.90), UiThemeFactory.BORDER_SUBTLE, 14, 1, 4, 18, 14))
	body.add_child(right_pc)

	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 10)
	right_pc.add_child(rvb)

	_stage_header_lbl = Label.new()
	_stage_header_lbl.add_theme_font_size_override("font_size", 16)
	_stage_header_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	rvb.add_child(_stage_header_lbl)

	# Stage name
	var sn_row := HBoxContainer.new()
	sn_row.add_theme_constant_override("separation", 10)
	rvb.add_child(sn_row)
	var sn_lbl := Label.new()
	sn_lbl.text = "Stage Title:"
	sn_lbl.custom_minimum_size = Vector2(145.0, 0.0)
	sn_lbl.add_theme_font_size_override("font_size", 13)
	sn_row.add_child(sn_lbl)
	_stage_name_edit = LineEdit.new()
	_stage_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_name_edit.text_submitted.connect(func(_t: String) -> void: _save_stage_fields())
	_stage_name_edit.focus_exited.connect(_save_stage_fields)
	sn_row.add_child(_stage_name_edit)

	# Min Points
	var pts_row := HBoxContainer.new()
	pts_row.add_theme_constant_override("separation", 10)
	rvb.add_child(pts_row)
	var pts_lbl := Label.new()
	pts_lbl.text = "Points Required:"
	pts_lbl.custom_minimum_size = Vector2(145.0, 0.0)
	pts_lbl.add_theme_font_size_override("font_size", 13)
	pts_row.add_child(pts_lbl)
	_pts_spin = SpinBox.new()
	_pts_spin.min_value = 0
	_pts_spin.max_value = 100000
	_pts_spin.step = 20
	_pts_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pts_spin.value_changed.connect(func(_v: float) -> void: _save_stage_fields())
	pts_row.add_child(_pts_spin)

	# Min Platforms
	var pl_row := HBoxContainer.new()
	pl_row.add_theme_constant_override("separation", 10)
	rvb.add_child(pl_row)
	var pl_lbl := Label.new()
	pl_lbl.text = "Platforms Required:"
	pl_lbl.custom_minimum_size = Vector2(145.0, 0.0)
	pl_lbl.add_theme_font_size_override("font_size", 13)
	pl_row.add_child(pl_lbl)
	_plat_spin = SpinBox.new()
	_plat_spin.min_value = 0
	_plat_spin.max_value = 2000
	_plat_spin.step = 1
	_plat_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plat_spin.value_changed.connect(func(_v: float) -> void: _save_stage_fields())
	pl_row.add_child(_plat_spin)

	# Scale slider
	var sc_row := HBoxContainer.new()
	sc_row.add_theme_constant_override("separation", 10)
	rvb.add_child(sc_row)
	var sc_lbl := Label.new()
	sc_lbl.text = "In-Game Size:"
	sc_lbl.custom_minimum_size = Vector2(145.0, 0.0)
	sc_lbl.add_theme_font_size_override("font_size", 13)
	sc_row.add_child(sc_lbl)
	_scale_slider = HSlider.new()
	_scale_slider.min_value = 0.65
	_scale_slider.max_value = 1.65
	_scale_slider.step = 0.05
	_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scale_slider.value_changed.connect(func(_v: float) -> void: _save_stage_fields())
	sc_row.add_child(_scale_slider)
	_scale_val_lbl = Label.new()
	_scale_val_lbl.custom_minimum_size = Vector2(52.0, 0.0)
	_scale_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sc_row.add_child(_scale_val_lbl)

	var sep := HSeparator.new()
	sep.modulate = UiThemeFactory.BORDER_SUBTLE
	rvb.add_child(sep)

	# Auto-remove solid BG
	var bg_row := HBoxContainer.new()
	bg_row.add_theme_constant_override("separation", 10)
	rvb.add_child(bg_row)
	var bg_lvb := VBoxContainer.new()
	bg_lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bg_row.add_child(bg_lvb)
	var bg_lbl := Label.new()
	bg_lbl.text = "Auto Remove Solid Background"
	bg_lbl.add_theme_font_size_override("font_size", 13)
	bg_lvb.add_child(bg_lbl)
	var bg_sub := Label.new()
	bg_sub.text = "Flood-fills matching corner color for uploaded JPG/PNG photos"
	bg_sub.add_theme_font_size_override("font_size", 10)
	bg_sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	bg_lvb.add_child(bg_sub)

	_remove_bg_btn = Button.new()
	_remove_bg_btn.custom_minimum_size = Vector2(78.0, 30.0)
	_remove_bg_btn.pressed.connect(func() -> void:
		var ov: Dictionary = GameState.get_stage_override(_char_idx, _stage_idx)
		ov["remove_bg"] = not bool(ov.get("remove_bg", false))
		GameState.set_stage_override(_char_idx, _stage_idx, ov)
		SfxPlayer.play_ui_click()
		characters_updated.emit()
		_refresh_all()
	)
	bg_row.add_child(_remove_bg_btn)

	var tol_row := HBoxContainer.new()
	tol_row.add_theme_constant_override("separation", 10)
	rvb.add_child(tol_row)
	var tol_lbl := Label.new()
	tol_lbl.text = "Cutout Tolerance:"
	tol_lbl.custom_minimum_size = Vector2(145.0, 0.0)
	tol_lbl.add_theme_font_size_override("font_size", 12)
	tol_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	tol_row.add_child(tol_lbl)
	_tol_slider = HSlider.new()
	_tol_slider.min_value = 0.06
	_tol_slider.max_value = 0.55
	_tol_slider.step = 0.02
	_tol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tol_slider.value_changed.connect(func(_v: float) -> void: _save_stage_fields())
	tol_row.add_child(_tol_slider)
	_tol_val_lbl = Label.new()
	_tol_val_lbl.custom_minimum_size = Vector2(52.0, 0.0)
	_tol_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tol_row.add_child(_tol_val_lbl)

	var tip := Label.new()
	tip.text = "Inspector Tip: You can also edit res://config/jumper_pack.tres in Godot to replace default textures or even add MORE than 6 evolution stages per character!"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 11)
	tip.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	rvb.add_child(tip)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.add_theme_font_size_override("font_size", 11)
	root_vb.add_child(_status_lbl)


func _rebuild_stage_strip() -> void:
	var strip: HBoxContainer = find_child("StageStrip", true, false) as HBoxContainer
	if strip == null:
		return
	for c in strip.get_children():
		c.queue_free()
	_stage_btns.clear()
	_stage_thumbs.clear()
	_stage_badges.clear()

	var n: int = GameState.get_stage_count(_char_idx)
	for s in range(n):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 92.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var si: int = s
		btn.pressed.connect(func() -> void:
			_stage_idx = si
			SfxPlayer.play_ui_click()
			_refresh_all()
		)
		strip.add_child(btn)
		_stage_btns.append(btn)

		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 2)
		btn.add_child(vb)

		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(54.0, 54.0)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(tr)
		_stage_thumbs.append(tr)

		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lbl)
		_stage_badges.append(lbl)


func _refresh_all() -> void:
	_suppress_ui = true
	for i in range(_char_btns.size()):
		var c: CharacterData = GameState.get_character(i)
		_char_btns[i].text = GameState.get_character_display_name(i)
		UiThemeFactory.style_pill_toggle(_char_btns[i], i == _char_idx, c.accent_color, 11, 10, 6)

	var active_c: CharacterData = GameState.get_character(_char_idx)
	_char_name_edit.text = GameState.get_character_display_name(_char_idx)

	var fstyle: int = GameState.get_character_frame_style(_char_idx)
	for fi in range(_frame_btns.size()):
		UiThemeFactory.style_pill_toggle(_frame_btns[fi], fi == fstyle, active_c.accent_color, 10, 10, 4)

	for s in range(_stage_btns.size()):
		var st_d: CharacterStageData = GameState.get_stage_data(_char_idx, s)
		var is_sel: bool = (s == _stage_idx)
		var is_custom: bool = GameState.has_custom_stage_image(_char_idx, s)
		UiThemeFactory.style_secondary_button(
			_stage_btns[s],
			10,
			4,
			4,
			10,
			st_d.aura_color if is_sel else UiThemeFactory.BORDER_SUBTLE,
			Color(0.14, 0.22, 0.42, 0.96) if is_sel else Color(0.07, 0.11, 0.22, 0.88)
		)
		_stage_thumbs[s].texture = GameState.get_stage_texture(_char_idx, s)
		var req_p: int = GameState.get_stage_min_platforms(_char_idx, s)
		var req_pts: int = GameState.get_stage_min_points(_char_idx, s)
		_stage_badges[s].text = ("★ " if is_custom else "") + "S%d (%dp / %d)" % [s + 1, req_p, req_pts]
		_stage_badges[s].add_theme_color_override("font_color", st_d.aura_color.lightened(0.25) if is_sel else UiThemeFactory.TEXT_SECONDARY)

	var cur_st: CharacterStageData = GameState.get_stage_data(_char_idx, _stage_idx)
	var ov: Dictionary = GameState.get_stage_override(_char_idx, _stage_idx)
	_stage_header_lbl.text = "%s  •  EDITING STAGE %d OF %d" % [
		GameState.get_character_display_name(_char_idx).to_upper(),
		_stage_idx + 1,
		GameState.get_stage_count(_char_idx),
	]
	_stage_name_edit.text = GameState.get_stage_name(_char_idx, _stage_idx)
	_pts_spin.value = GameState.get_stage_min_points(_char_idx, _stage_idx)
	_plat_spin.value = GameState.get_stage_min_platforms(_char_idx, _stage_idx)
	_pts_spin.editable = (_stage_idx > 0)
	_plat_spin.editable = (_stage_idx > 0)

	var sc: float = GameState.get_stage_scale(_char_idx, _stage_idx)
	_scale_slider.value = sc
	_scale_val_lbl.text = "%.2fx" % sc

	var rm_bg: bool = bool(ov.get("remove_bg", false))
	_remove_bg_btn.text = "ON" if rm_bg else "OFF"
	UiThemeFactory.style_pill_toggle(_remove_bg_btn, rm_bg, UiThemeFactory.ACCENT_EMERALD if rm_bg else UiThemeFactory.ACCENT_CYAN, 11, 14, 4)

	var tol: float = float(ov.get("bg_tolerance", 0.22))
	_tol_slider.value = tol
	_tol_slider.editable = rm_bg
	_tol_val_lbl.text = "%d%%" % int(round(tol * 100.0))

	_preview_rect.texture = GameState.get_stage_texture(_char_idx, _stage_idx)
	_preview_mat.set_shader_parameter("frame_style", fstyle)
	_preview_mat.set_shader_parameter("aura_color", cur_st.aura_color)
	_suppress_ui = false


func _save_char_meta() -> void:
	if _suppress_ui:
		return
	GameState.set_character_override(_char_idx, _char_name_edit.text, GameState.get_character_frame_style(_char_idx))
	characters_updated.emit()
	_refresh_all()


func _save_stage_fields() -> void:
	if _suppress_ui:
		return
	var ov: Dictionary = GameState.get_stage_override(_char_idx, _stage_idx)
	ov["stage_name"] = _stage_name_edit.text.strip_edges()
	if _stage_idx > 0:
		ov["min_points"] = int(_pts_spin.value)
		ov["min_platforms"] = int(_plat_spin.value)
	ov["scale"] = float(_scale_slider.value)
	ov["bg_tolerance"] = float(_tol_slider.value)
	GameState.set_stage_override(_char_idx, _stage_idx, ov)
	characters_updated.emit()
	_refresh_all()


func _begin_upload(apply_all: bool) -> void:
	_upload_apply_all = apply_all
	if OS.has_feature("web"):
		_trigger_web_upload()
	else:
		_file_dialog.popup_centered_ratio(0.65)


func _on_desktop_file_selected(path: String) -> void:
	if not ImageUploadUtil.is_supported_image_file(path):
		_set_status("Unsupported file format. Please pick a PNG, JPG, or WEBP image.", UiThemeFactory.ACCENT_CORAL)
		return
	_import_image_from_path(path, _upload_apply_all)


func _on_files_dropped(files: PackedStringArray) -> void:
	if not visible or files.is_empty():
		return
	var path: String = files[0]
	if not ImageUploadUtil.is_supported_image_file(path):
		_set_status("Dropped file is not a supported image (.png / .jpg / .webp).", UiThemeFactory.ACCENT_CORAL)
		return
	_import_image_from_path(path, false)


func _import_image_from_path(path: String, apply_all: bool) -> void:
	var cur: Dictionary = GameState.get_stage_override(_char_idx, _stage_idx)
	var rm_bg: bool = bool(cur.get("remove_bg", false))
	var tol: float = float(cur.get("bg_tolerance", 0.22))
	if apply_all:
		if GameState.apply_image_to_all_stages(_char_idx, path, rm_bg, tol):
			SfxPlayer.play_powerup()
			_set_status("Applied uploaded image to ALL stages of %s!" % GameState.get_character_display_name(_char_idx), UiThemeFactory.ACCENT_EMERALD)
			characters_updated.emit()
			_refresh_all()
		else:
			_set_status("Failed to decode image file.", UiThemeFactory.ACCENT_CORAL)
		return

	var saved: String = ImageUploadUtil.save_uploaded_stage_image(_char_idx, _stage_idx, path)
	if saved.is_empty():
		_set_status("Failed to read or save image file.", UiThemeFactory.ACCENT_CORAL)
		return
	cur["image_path"] = saved
	GameState.set_stage_override(_char_idx, _stage_idx, cur)
	SfxPlayer.play_powerup()
	_set_status("Saved custom image to Stage %d! Changes are live immediately." % (_stage_idx + 1), UiThemeFactory.ACCENT_EMERALD)
	characters_updated.emit()
	_refresh_all()


func _trigger_web_upload() -> void:
	if not OS.has_feature("web"):
		return
	_web_cb_ref = JavaScriptBridge.create_callback(_on_web_image_loaded)
	var win: JavaScriptObject = JavaScriptBridge.get_interface("window")
	if win == null:
		return
	win.set("_skyAscendUploadCb", _web_cb_ref)
	JavaScriptBridge.eval("""
		(function() {
			var inp = document.createElement('input');
			inp.type = 'file';
			inp.accept = 'image/png,image/jpeg,image/webp';
			inp.onchange = function(e) {
				var file = e.target.files && e.target.files[0];
				if (!file) return;
				var reader = new FileReader();
				reader.onload = function() {
					var dataUrl = reader.result || '';
					var comma = dataUrl.indexOf(',');
					var b64 = comma >= 0 ? dataUrl.substring(comma + 1) : dataUrl;
					var ext = (file.name.split('.').pop() || 'png').toLowerCase();
					if (window._skyAscendUploadCb) {
						window._skyAscendUploadCb(b64, ext);
					}
				};
				reader.readAsDataURL(file);
			};
			inp.click();
		})();
	""")


func _on_web_image_loaded(args: Array) -> void:
	if args.size() < 2:
		return
	var b64: String = String(args[0])
	var ext: String = String(args[1])
	var bytes: PackedByteArray = Marshalls.base64_to_raw(b64)
	if bytes.is_empty():
		_set_status("Could not read uploaded browser image.", UiThemeFactory.ACCENT_CORAL)
		return
	var saved: String = ImageUploadUtil.save_uploaded_stage_from_bytes(_char_idx, _stage_idx, bytes, ext)
	if saved.is_empty():
		_set_status("Unsupported browser image format.", UiThemeFactory.ACCENT_CORAL)
		return
	if _upload_apply_all:
		var cur: Dictionary = GameState.get_stage_override(_char_idx, _stage_idx)
		GameState.apply_image_to_all_stages(_char_idx, saved, bool(cur.get("remove_bg", false)), float(cur.get("bg_tolerance", 0.22)))
		_set_status("Applied uploaded image to all 6 stages!", UiThemeFactory.ACCENT_EMERALD)
	else:
		var ov: Dictionary = GameState.get_stage_override(_char_idx, _stage_idx)
		ov["image_path"] = saved
		GameState.set_stage_override(_char_idx, _stage_idx, ov)
		_set_status("Uploaded custom image to Stage %d!" % (_stage_idx + 1), UiThemeFactory.ACCENT_EMERALD)
	SfxPlayer.play_powerup()
	characters_updated.emit()
	_refresh_all()


func _set_status(msg: String, color: Color) -> void:
	if _status_lbl == null:
		return
	_status_lbl.text = msg
	_status_lbl.add_theme_color_override("font_color", color)
