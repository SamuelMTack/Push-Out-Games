extends Control

const BG_SHADER := preload("res://shaders/studio_paper_bg.gdshader")
const MENU_SCENE := "res://scenes/main_menu.tscn"

var _canvas: ColoringCanvas
var _title_lbl: Label
var _chapter_lbl: Label
var _progress_bar: ProgressBar
var _progress_lbl: Label
var _prev_btn: Button
var _next_btn: Button
var _save_btn: Button

var _tool_btns: Dictionary = {}
var _guide_btn: Button
var _ref_btn: Button
var _undo_btn: Button
var _redo_btn: Button
var _clear_btn: Button
var _zoom_lbl: Label
var _hover_lbl: Label

var _ref_panel: PanelContainer
var _ref_thumb: LevelPreviewThumb

var _active_swatch: ColorRect
var _active_hex_lbl: Label
var _active_match_lbl: Label
var _palette_tab_btns: Dictionary = {}
var _palette_mode: String = "scene" # scene, studio, custom
var _swatch_container: VBoxContainer
var _custom_picker: ColorPicker
var _swatch_buttons: Array[Dictionary] = []

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_open_btn: Button
var _toast_timer: float = 0.0
var _last_saved_dir: String = ""

var _complete_overlay: Control
var _complete_title_lbl: Label
var _complete_sub_lbl: Label
var _complete_thumb: LevelPreviewThumb
var _complete_next_btn: Button

var _settings_modal: SettingsModal
var _clear_confirm: bool = false
var _confetti: Array[Dictionary] = []
var _fx_overlay: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_load_level(GameState.active_level)
	set_process(true)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false

	if not _confetti.is_empty():
		for i in range(_confetti.size() - 1, -1, -1):
			var c: Dictionary = _confetti[i]
			c["t"] = float(c["t"]) + delta
			c["pos"] = (c["pos"] as Vector2) + (c["vel"] as Vector2) * delta
			c["vel"] = (c["vel"] as Vector2) + Vector2(sin(float(c["t"]) * 4.0 + float(c["seed"])) * 32.0, 140.0) * delta
			c["rot"] = float(c["rot"]) + float(c["spin"]) * delta
			if float(c["t"]) > 3.2:
				_confetti.remove_at(i)
		if _fx_overlay != null:
			_fx_overlay.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _settings_modal != null and _settings_modal.visible:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		if ke.ctrl_pressed and ke.keycode == KEY_Z:
			if ke.shift_pressed:
				_canvas.redo()
			else:
				_canvas.undo()
			get_viewport().set_input_as_handled()
		elif ke.ctrl_pressed and ke.keycode == KEY_Y:
			_canvas.redo()
			get_viewport().set_input_as_handled()
		elif ke.ctrl_pressed and ke.keycode == KEY_S:
			_on_save_to_desktop()
			get_viewport().set_input_as_handled()
		elif ke.keycode == KEY_B or ke.keycode == KEY_1:
			_select_tool(ColoringCanvas.ToolMode.FILL)
		elif ke.keycode == KEY_I or ke.keycode == KEY_2:
			_select_tool(ColoringCanvas.ToolMode.EYEDROPPER)
		elif ke.keycode == KEY_E or ke.keycode == KEY_3:
			_select_tool(ColoringCanvas.ToolMode.ERASER)
		elif ke.keycode == KEY_G:
			_toggle_guide()
		elif ke.keycode == KEY_R:
			_toggle_reference()
		elif ke.keycode == KEY_0:
			_canvas.reset_view()
		elif ke.keycode == KEY_EQUAL or ke.keycode == KEY_KP_ADD:
			_canvas.zoom_in()
		elif ke.keycode == KEY_MINUS or ke.keycode == KEY_KP_SUBTRACT:
			_canvas.zoom_out()
		elif ke.keycode == KEY_ESCAPE:
			if _complete_overlay.visible:
				_complete_overlay.visible = false


func _build_ui() -> void:
	# Background
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = BG_SHADER
	bg.material = mat
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# ==================== TOP TOOLBAR ====================
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL, UIThemeFactory.COL_BORDER, 12, 2, 12, 8, true))
	root.add_child(top_panel)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top_panel.add_child(top)

	var back_btn := Button.new()
	back_btn.text = "← Gallery"
	UIThemeFactory.style_button(back_btn, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 9, 12, 7)
	back_btn.pressed.connect(func():
		SfxPlayer.play_click()
		get_tree().change_scene_to_file(MENU_SCENE)
	)
	top.add_child(back_btn)

	# Level Title & Chapter
	var title_v := VBoxContainer.new()
	title_v.add_theme_constant_override("separation", 1)
	top.add_child(title_v)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 18)
	_title_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST_DEEP)
	title_v.add_child(_title_lbl)

	_chapter_lbl = Label.new()
	_chapter_lbl.add_theme_font_size_override("font_size", 11)
	_chapter_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	title_v.add_child(_chapter_lbl)

	# Center Progress Meter
	var prog_v := VBoxContainer.new()
	prog_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prog_v.alignment = BoxContainer.ALIGNMENT_CENTER
	prog_v.add_theme_constant_override("separation", 4)
	top.add_child(prog_v)

	_progress_lbl = Label.new()
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lbl.add_theme_font_size_override("font_size", 12)
	_progress_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	prog_v.add_child(_progress_lbl)

	_progress_bar = ProgressBar.new()
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(180, 10)
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.86, 0.85, 0.80)
	pb_bg.set_corner_radius_all(5)
	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = UIThemeFactory.COL_FOREST
	pb_fill.set_corner_radius_all(5)
	_progress_bar.add_theme_stylebox_override("background", pb_bg)
	_progress_bar.add_theme_stylebox_override("fill", pb_fill)
	prog_v.add_child(_progress_bar)

	# Prev / Next Level
	_prev_btn = Button.new()
	_prev_btn.text = "‹ Prev"
	UIThemeFactory.style_button(_prev_btn, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 9, 10, 7)
	_prev_btn.pressed.connect(func():
		if _canvas.level_id > 1:
			SfxPlayer.play_click()
			_load_level(_canvas.level_id - 1)
	)
	top.add_child(_prev_btn)

	_next_btn = Button.new()
	_next_btn.text = "Next ›"
	UIThemeFactory.style_button(_next_btn, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 9, 10, 7)
	_next_btn.pressed.connect(func():
		if _canvas.level_id < 60:
			SfxPlayer.play_click()
			_load_level(_canvas.level_id + 1)
	)
	top.add_child(_next_btn)

	# Prominent Save Image to Desktop Button
	_save_btn = Button.new()
	_save_btn.text = "Save to Desktop"
	_save_btn.tooltip_text = "Export a crisp high-resolution PNG of your artwork directly to your Desktop (Ctrl+S)"
	UIThemeFactory.style_primary_button(_save_btn, 16, 8)
	_save_btn.pressed.connect(_on_save_to_desktop)
	top.add_child(_save_btn)

	var set_btn := Button.new()
	set_btn.text = "⚙"
	set_btn.tooltip_text = "Studio Settings"
	UIThemeFactory.style_button(set_btn, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 9, 11, 7)
	set_btn.pressed.connect(func():
		_settings_modal.open_modal()
	)
	top.add_child(set_btn)

	# ==================== MAIN WORKSPACE ROW ====================
	var work := HBoxContainer.new()
	work.size_flags_vertical = Control.SIZE_EXPAND_FILL
	work.add_theme_constant_override("separation", 12)
	root.add_child(work)

	# LEFT TOOL RAIL
	var rail_panel := PanelContainer.new()
	rail_panel.custom_minimum_size = Vector2(138, 0)
	rail_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL, UIThemeFactory.COL_BORDER, 12, 2, 10, 10, true))
	work.add_child(rail_panel)

	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 6)
	rail_panel.add_child(rail)

	var tools_hdr := Label.new()
	tools_hdr.text = "TOOLS"
	tools_hdr.add_theme_font_size_override("font_size", 11)
	tools_hdr.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	rail.add_child(tools_hdr)

	var tool_specs := [
		[ColoringCanvas.ToolMode.FILL, "Fill Bucket (B)", "Click any region to flood-fill with the active color"],
		[ColoringCanvas.ToolMode.EYEDROPPER, "Pick Color (I)", "Sample a color from the artwork (or Right-Click anytime)"],
		[ColoringCanvas.ToolMode.ERASER, "Eraser (E)", "Reset a region back to uncolored paper"],
		[ColoringCanvas.ToolMode.PAN, "Pan View", "Drag canvas when zoomed in (or hold Space / Middle-Click)"],
	]
	for ts in tool_specs:
		var mode: ColoringCanvas.ToolMode = ts[0]
		var b := Button.new()
		b.text = ts[1]
		b.tooltip_text = ts[2]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func():
			_select_tool(mode)
		)
		rail.add_child(b)
		_tool_btns[mode] = b

	rail.add_child(HSeparator.new())

	var assist_hdr := Label.new()
	assist_hdr.text = "ASSISTS"
	assist_hdr.add_theme_font_size_override("font_size", 11)
	assist_hdr.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	rail.add_child(assist_hdr)

	_guide_btn = Button.new()
	_guide_btn.text = "Color Guide (G)"
	_guide_btn.tooltip_text = "Show suggested color dots on uncolored regions"
	_guide_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_guide_btn.add_theme_font_size_override("font_size", 12)
	_guide_btn.pressed.connect(_toggle_guide)
	rail.add_child(_guide_btn)

	_ref_btn = Button.new()
	_ref_btn.text = "Reference (R)"
	_ref_btn.tooltip_text = "Toggle miniature suggested painting preview"
	_ref_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_ref_btn.add_theme_font_size_override("font_size", 12)
	_ref_btn.pressed.connect(_toggle_reference)
	rail.add_child(_ref_btn)

	rail.add_child(HSeparator.new())

	var edit_hdr := Label.new()
	edit_hdr.text = "HISTORY"
	edit_hdr.add_theme_font_size_override("font_size", 11)
	edit_hdr.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	rail.add_child(edit_hdr)

	var ur_row := HBoxContainer.new()
	ur_row.add_theme_constant_override("separation", 6)
	rail.add_child(ur_row)

	_undo_btn = Button.new()
	_undo_btn.text = "↶ Undo"
	_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_undo_btn.add_theme_font_size_override("font_size", 12)
	UIThemeFactory.style_button(_undo_btn, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 8, 6, 7)
	_undo_btn.pressed.connect(func(): _canvas.undo())
	ur_row.add_child(_undo_btn)

	_redo_btn = Button.new()
	_redo_btn.text = "Redo ↷"
	_redo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_redo_btn.add_theme_font_size_override("font_size", 12)
	UIThemeFactory.style_button(_redo_btn, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 8, 6, 7)
	_redo_btn.pressed.connect(func(): _canvas.redo())
	ur_row.add_child(_redo_btn)

	_clear_btn = Button.new()
	_clear_btn.text = "Clear Page"
	_clear_btn.add_theme_font_size_override("font_size", 12)
	UIThemeFactory.style_button(_clear_btn, Color(0.97, 0.92, 0.91), Color(0.95, 0.85, 0.83), Color(0.84, 0.56, 0.52), Color(0.62, 0.25, 0.22), 8, 8, 7)
	_clear_btn.pressed.connect(_on_clear_pressed)
	rail.add_child(_clear_btn)

	var rail_sp := Control.new()
	rail_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rail.add_child(rail_sp)

	# Zoom controls at bottom of tool rail
	var zoom_hdr := Label.new()
	zoom_hdr.text = "ZOOM"
	zoom_hdr.add_theme_font_size_override("font_size", 11)
	zoom_hdr.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	rail.add_child(zoom_hdr)

	var z_row := HBoxContainer.new()
	z_row.add_theme_constant_override("separation", 4)
	rail.add_child(z_row)

	var z_out := Button.new()
	z_out.text = "−"
	z_out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeFactory.style_button(z_out, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 7, 6, 5)
	z_out.pressed.connect(func(): _canvas.zoom_out())
	z_row.add_child(z_out)

	var z_fit := Button.new()
	z_fit.text = "Fit"
	z_fit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	z_fit.add_theme_font_size_override("font_size", 11)
	UIThemeFactory.style_button(z_fit, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 7, 6, 5)
	z_fit.pressed.connect(func(): _canvas.reset_view())
	z_row.add_child(z_fit)

	var z_in := Button.new()
	z_in.text = "+"
	z_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeFactory.style_button(z_in, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 7, 6, 5)
	z_in.pressed.connect(func(): _canvas.zoom_in())
	z_row.add_child(z_in)

	_zoom_lbl = Label.new()
	_zoom_lbl.text = "100%"
	_zoom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zoom_lbl.add_theme_font_size_override("font_size", 11)
	_zoom_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	rail.add_child(_zoom_lbl)

	# ==================== CENTER CANVAS STAGE ====================
	var stage := Control.new()
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	work.add_child(stage)

	var stage_v := VBoxContainer.new()
	stage_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_v.add_theme_constant_override("separation", 6)
	stage.add_child(stage_v)

	_canvas = ColoringCanvas.new()
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.fills_changed.connect(_on_fills_changed)
	_canvas.hovered_region_changed.connect(_on_hovered_region)
	_canvas.color_picked.connect(_on_color_picked)
	_canvas.zoom_changed.connect(func(z: float):
		_zoom_lbl.text = "%d%%" % int(round(z * 100.0))
	)
	_canvas.history_changed.connect(func(u: bool, r: bool):
		_undo_btn.disabled = not u
		_redo_btn.disabled = not r
	)
	stage_v.add_child(_canvas)

	# Hover & Shortcut Status Pill
	var status_panel := PanelContainer.new()
	status_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL, UIThemeFactory.COL_BORDER, 9, 1, 12, 5))
	stage_v.add_child(status_panel)

	_hover_lbl = Label.new()
	_hover_lbl.text = "Click any region to fill  •  Right-Click: Pick Color  •  Scroll: Zoom  •  Space+Drag: Pan"
	_hover_lbl.add_theme_font_size_override("font_size", 12)
	_hover_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	status_panel.add_child(_hover_lbl)

	# Floating Reference Preview Card (top-right inside stage)
	_ref_panel = PanelContainer.new()
	_ref_panel.visible = false
	_ref_panel.anchor_left = 1.0
	_ref_panel.anchor_right = 1.0
	_ref_panel.anchor_top = 0.0
	_ref_panel.anchor_bottom = 0.0
	_ref_panel.offset_left = -216.0
	_ref_panel.offset_right = -12.0
	_ref_panel.offset_top = 12.0
	_ref_panel.offset_bottom = 190.0
	_ref_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL, UIThemeFactory.COL_FOREST, 10, 2, 8, 8, true))
	stage.add_child(_ref_panel)

	var ref_v := VBoxContainer.new()
	ref_v.add_theme_constant_override("separation", 4)
	_ref_panel.add_child(ref_v)
	var ref_hdr := Label.new()
	ref_hdr.text = "COLOR REFERENCE"
	ref_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ref_hdr.add_theme_font_size_override("font_size", 10)
	ref_hdr.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	ref_v.add_child(ref_hdr)

	_ref_thumb = LevelPreviewThumb.new()
	_ref_thumb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ref_thumb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ref_v.add_child(_ref_thumb)

	# ==================== RIGHT COLOR PALETTE STUDIO ====================
	var pal_panel := PanelContainer.new()
	pal_panel.custom_minimum_size = Vector2(262, 0)
	pal_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL, UIThemeFactory.COL_BORDER, 12, 2, 12, 10, true))
	work.add_child(pal_panel)

	var pal_v := VBoxContainer.new()
	pal_v.add_theme_constant_override("separation", 10)
	pal_panel.add_child(pal_v)

	# Active Color Well Card
	var active_box := PanelContainer.new()
	active_box.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_BORDER, 10, 1, 10, 8))
	pal_v.add_child(active_box)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	active_box.add_child(act_row)

	var sw_frame := PanelContainer.new()
	sw_frame.custom_minimum_size = Vector2(46, 46)
	sw_frame.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color.WHITE, UIThemeFactory.COL_INK, 8, 2, 2, 2))
	act_row.add_child(sw_frame)

	_active_swatch = ColorRect.new()
	_active_swatch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_active_swatch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sw_frame.add_child(_active_swatch)

	var act_info := VBoxContainer.new()
	act_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	act_info.alignment = BoxContainer.ALIGNMENT_CENTER
	act_info.add_theme_constant_override("separation", 2)
	act_row.add_child(act_info)

	var ac_title := Label.new()
	ac_title.text = "ACTIVE FILL COLOR"
	ac_title.add_theme_font_size_override("font_size", 10)
	ac_title.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST)
	act_info.add_child(ac_title)

	_active_hex_lbl = Label.new()
	_active_hex_lbl.add_theme_font_size_override("font_size", 14)
	_active_hex_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	act_info.add_child(_active_hex_lbl)

	_active_match_lbl = Label.new()
	_active_match_lbl.add_theme_font_size_override("font_size", 11)
	_active_match_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	act_info.add_child(_active_match_lbl)

	# Palette Mode Tabs: Scene / Studio / Custom
	var ptab_row := HBoxContainer.new()
	ptab_row.add_theme_constant_override("separation", 5)
	pal_v.add_child(ptab_row)
	for spec in [["scene", "Scene"], ["studio", "Studio"], ["custom", "Custom"]]:
		var key: String = spec[0]
		var b := Button.new()
		b.text = spec[1]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func():
			_palette_mode = key
			SfxPlayer.play_click()
			_rebuild_palette_view()
		)
		ptab_row.add_child(b)
		_palette_tab_btns[key] = b

	# Scrollable Swatch Grid Area
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pal_v.add_child(scroll)

	_swatch_container = VBoxContainer.new()
	_swatch_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_swatch_container.add_theme_constant_override("separation", 8)
	scroll.add_child(_swatch_container)

	# ==================== TOAST NOTIFICATION (DESKTOP SAVE) ====================
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_left = -290.0
	_toast_panel.offset_right = 290.0
	_toast_panel.offset_top = -78.0
	_toast_panel.offset_bottom = -20.0
	_toast_panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_FOREST_DEEP, UIThemeFactory.COL_HONEY, 12, 2, 16, 10, true))
	add_child(_toast_panel)

	var toast_row := HBoxContainer.new()
	toast_row.add_theme_constant_override("separation", 12)
	_toast_panel.add_child(toast_row)

	_toast_lbl = Label.new()
	_toast_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toast_lbl.add_theme_font_size_override("font_size", 13)
	_toast_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_LIGHT_TEXT)
	_toast_lbl.clip_text = true
	toast_row.add_child(_toast_lbl)

	_toast_open_btn = Button.new()
	_toast_open_btn.text = "Open Desktop"
	_toast_open_btn.add_theme_font_size_override("font_size", 12)
	UIThemeFactory.style_accent_button(_toast_open_btn, 12, 6)
	_toast_open_btn.pressed.connect(func():
		if not _last_saved_dir.is_empty():
			OS.shell_open(_last_saved_dir)
	)
	toast_row.add_child(_toast_open_btn)

	# ==================== CELEBRATION FX & COMPLETE OVERLAY ====================
	_fx_overlay = Control.new()
	_fx_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx_overlay.draw.connect(_on_fx_draw)
	add_child(_fx_overlay)

	_build_complete_overlay()

	_settings_modal = SettingsModal.new()
	_settings_modal.settings_updated.connect(func():
		_canvas.queue_redraw()
		_ref_thumb.queue_redraw()
	)
	add_child(_settings_modal)


func _build_complete_overlay() -> void:
	_complete_overlay = Control.new()
	_complete_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_complete_overlay.visible = false
	add_child(_complete_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.08, 0.13, 0.09, 0.55)
	_complete_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_complete_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	panel.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(UIThemeFactory.COL_PANEL, UIThemeFactory.COL_FOREST, 16, 3, 26, 22, true))
	center.add_child(panel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	panel.add_child(v)

	var kick := Label.new()
	kick.text = "✦  MASTERPIECE COMPLETE  ✦"
	kick.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kick.add_theme_font_size_override("font_size", 12)
	kick.add_theme_color_override("font_color", UIThemeFactory.COL_TERRACOTTA)
	v.add_child(kick)

	_complete_title_lbl = Label.new()
	_complete_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_title_lbl.add_theme_font_size_override("font_size", 26)
	_complete_title_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_FOREST_DEEP)
	v.add_child(_complete_title_lbl)

	_complete_sub_lbl = Label.new()
	_complete_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_complete_sub_lbl.add_theme_font_size_override("font_size", 13)
	_complete_sub_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	v.add_child(_complete_sub_lbl)

	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(380, 265)
	frame.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(Color.WHITE, UIThemeFactory.COL_BORDER, 10, 2, 10, 10, true))
	v.add_child(frame)

	_complete_thumb = LevelPreviewThumb.new()
	_complete_thumb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_complete_thumb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(_complete_thumb)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	v.add_child(btn_row)

	var keep_btn := Button.new()
	keep_btn.text = "Keep Editing"
	keep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeFactory.style_button(keep_btn, UIThemeFactory.COL_PANEL_ALT, UIThemeFactory.COL_SAGE_SOFT, UIThemeFactory.COL_BORDER, UIThemeFactory.COL_TEXT, 10, 12, 9)
	keep_btn.pressed.connect(func():
		SfxPlayer.play_click()
		_complete_overlay.visible = false
	)
	btn_row.add_child(keep_btn)

	var exp_btn := Button.new()
	exp_btn.text = "Save to Desktop"
	exp_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeFactory.style_accent_button(exp_btn, 12, 9)
	exp_btn.pressed.connect(_on_save_to_desktop)
	btn_row.add_child(exp_btn)

	_complete_next_btn = Button.new()
	_complete_next_btn.text = "Next Level →"
	_complete_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UIThemeFactory.style_primary_button(_complete_next_btn, 12, 9)
	_complete_next_btn.pressed.connect(func():
		SfxPlayer.play_click()
		_complete_overlay.visible = false
		if _canvas.level_id < 60:
			_load_level(_canvas.level_id + 1)
		else:
			get_tree().change_scene_to_file(MENU_SCENE)
	)
	btn_row.add_child(_complete_next_btn)


func _load_level(lv: int) -> void:
	_clear_confirm = false
	_clear_btn.text = "Clear Page"
	_complete_overlay.visible = false

	GameState.active_level = clampi(lv, 1, 60)
	GameState.selected_chapter = int((GameState.active_level - 1) / 10)
	GameState.save_game()

	_canvas.load_level(GameState.active_level)
	_canvas.set_show_guide(GameState.show_guide_default)
	_ref_thumb.setup(GameState.active_level, true)

	var info := LevelCatalog.get_level_info(GameState.active_level)
	var ch := LevelCatalog.get_chapter_info(info["chapter"])
	_title_lbl.text = "LV %02d  •  %s" % [GameState.active_level, info["title"]]
	_chapter_lbl.text = "Chapter %d: %s (%s)  —  %s" % [int(ch["index"]) + 1, ch["name"], ch["tier"], info["subtitle"]]

	_prev_btn.disabled = (GameState.active_level <= 1)
	_next_btn.disabled = (GameState.active_level >= 60)

	_select_tool(ColoringCanvas.ToolMode.FILL, true)
	_sync_assist_buttons()
	_set_active_color(_canvas.active_color, false)
	_rebuild_palette_view()


func _select_tool(mode: ColoringCanvas.ToolMode, silent: bool = false) -> void:
	_canvas.set_tool_mode(mode)
	for m in _tool_btns.keys():
		UIThemeFactory.style_toggle_button(_tool_btns[m], m == mode)
	if not silent:
		SfxPlayer.play_click()


func _toggle_guide() -> void:
	_canvas.set_show_guide(not _canvas.show_guide)
	SfxPlayer.play_click()
	_sync_assist_buttons()
	_refresh_swatch_badges()
	_update_active_color_panel()


func _toggle_reference() -> void:
	_ref_panel.visible = not _ref_panel.visible
	SfxPlayer.play_click()
	_sync_assist_buttons()


func _sync_assist_buttons() -> void:
	UIThemeFactory.style_toggle_button(_guide_btn, _canvas.show_guide)
	UIThemeFactory.style_toggle_button(_ref_btn, _ref_panel.visible)


func _set_active_color(col: Color, record_recent: bool = false) -> void:
	_canvas.set_active_color(col)
	if record_recent:
		GameState.add_recent_color(col)
	_update_active_color_panel()
	_refresh_swatch_badges()


func _update_active_color_panel() -> void:
	var c := _canvas.active_color
	_active_swatch.color = c
	_active_hex_lbl.text = "#" + c.to_html(false).to_upper()
	if _canvas.show_guide:
		var rem := _canvas.count_unfilled_matching(c)
		_active_match_lbl.text = ("%d matching parts left" % rem) if rem > 0 else "No suggested parts left"
	else:
		_active_match_lbl.text = "Ready to fill any region"


func _rebuild_palette_view() -> void:
	for k in _palette_tab_btns.keys():
		UIThemeFactory.style_toggle_button(_palette_tab_btns[k], k == _palette_mode)

	for child in _swatch_container.get_children():
		child.queue_free()
	_swatch_buttons.clear()

	if _palette_mode == "scene":
		var hint := Label.new()
		hint.text = "Curated palette for this nature scene:"
		hint.add_theme_font_size_override("font_size", 11)
		hint.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
		_swatch_container.add_child(hint)
		var pal: Array = _canvas.scene_data.get("palette", [])
		_add_swatch_grid(pal, 3, 52)
	elif _palette_mode == "studio":
		var hint := Label.new()
		hint.text = "36 Botanical Studio Pigments:"
		hint.add_theme_font_size_override("font_size", 11)
		hint.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
		_swatch_container.add_child(hint)
		_add_swatch_grid(LevelCatalog.STUDIO_SWATCHES, 4, 42)
	else:
		_custom_picker = ColorPicker.new()
		_custom_picker.color = _canvas.active_color
		_custom_picker.edit_alpha = false
		_custom_picker.presets_visible = false
		_custom_picker.sampler_visible = false
		_custom_picker.color_modes_visible = false
		_custom_picker.sliders_visible = true
		_custom_picker.hex_visible = true
		_custom_picker.picker_shape = ColorPicker.SHAPE_HSV_RECTANGLE
		_custom_picker.color_changed.connect(func(c: Color):
			_set_active_color(c, false)
		)
		_swatch_container.add_child(_custom_picker)

		var add_btn := Button.new()
		add_btn.text = "Use & Save to Recent"
		UIThemeFactory.style_primary_button(add_btn, 10, 6)
		add_btn.pressed.connect(func():
			SfxPlayer.play_pick()
			_set_active_color(_custom_picker.color, true)
			_rebuild_palette_view()
		)
		_swatch_container.add_child(add_btn)

		if not GameState.recent_colors.is_empty():
			var rl := Label.new()
			rl.text = "Recent Custom Colors:"
			rl.add_theme_font_size_override("font_size", 11)
			rl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
			_swatch_container.add_child(rl)
			var cols: Array = []
			for h in GameState.recent_colors:
				cols.append(Color(h))
			_add_swatch_grid(cols, 4, 38)

	_refresh_swatch_badges()


func _add_swatch_grid(colors: Array, cols: int, btn_h: int) -> void:
	var grid := GridContainer.new()
	grid.columns = cols
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	_swatch_container.add_child(grid)

	for item in colors:
		var c: Color = item
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, btn_h)
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func():
			SfxPlayer.play_pick()
			_set_active_color(c, false)
			if _canvas.tool_mode == ColoringCanvas.ToolMode.ERASER or _canvas.tool_mode == ColoringCanvas.ToolMode.EYEDROPPER:
				_select_tool(ColoringCanvas.ToolMode.FILL, true)
		)
		grid.add_child(btn)
		_swatch_buttons.append({"btn": btn, "color": c})


func _refresh_swatch_badges() -> void:
	var cur := _canvas.active_color
	for entry in _swatch_buttons:
		var btn: Button = entry["btn"]
		var c: Color = entry["color"]
		var is_sel := absf(c.r - cur.r) < 0.02 and absf(c.g - cur.g) < 0.02 and absf(c.b - cur.b) < 0.02
		var border := UIThemeFactory.COL_FOREST_DEEP if is_sel else Color(0.24, 0.27, 0.25, 0.55)
		var bw := 4 if is_sel else 2
		var sb := UIThemeFactory.make_panel_style(c, border, 10, bw, 4, 4, is_sel)
		var hover_sb := UIThemeFactory.make_panel_style(c.lightened(0.06), UIThemeFactory.COL_INK, 10, 3, 4, 4, true)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", hover_sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)

		var luma := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
		var txt_col := Color(0.10, 0.12, 0.10) if luma > 0.56 else Color(0.98, 0.98, 0.96)
		btn.add_theme_color_override("font_color", txt_col)
		btn.add_theme_color_override("font_hover_color", txt_col)
		btn.add_theme_color_override("font_pressed_color", txt_col)

		if _canvas.show_guide and _palette_mode == "scene":
			var rem := _canvas.count_unfilled_matching(c)
			btn.text = ("✓" if rem == 0 else str(rem))
		else:
			btn.text = "●" if is_sel else ""


func _on_fills_changed(filled_count: int, total_count: int, newly_completed: bool) -> void:
	_clear_confirm = false
	_clear_btn.text = "Clear Page"
	_progress_bar.max_value = float(maxi(total_count, 1))
	_progress_bar.value = float(filled_count)
	var pct := int(round(100.0 * float(filled_count) / float(maxi(total_count, 1))))
	_progress_lbl.text = "Filled %d / %d Parts  (%d%%)" % [filled_count, total_count, pct]
	_refresh_swatch_badges()
	_update_active_color_panel()

	if newly_completed:
		_trigger_completion_celebration()


func _on_hovered_region(region_name: String, is_filled: bool) -> void:
	if region_name.is_empty():
		_hover_lbl.text = "Click any region to fill  •  Right-Click: Pick Color  •  Scroll: Zoom  •  Space+Drag: Pan"
	else:
		var state_txt := "Colored" if is_filled else "Uncolored"
		_hover_lbl.text = "Region: %s (%s)  •  Left-Click: Apply Tool  •  Right-Click: Pick Color" % [region_name, state_txt]


func _on_color_picked(col: Color) -> void:
	_set_active_color(col, false)
	if _canvas.tool_mode == ColoringCanvas.ToolMode.EYEDROPPER:
		_select_tool(ColoringCanvas.ToolMode.FILL, true)


func _on_clear_pressed() -> void:
	if _canvas.fills.is_empty():
		return
	if not _clear_confirm:
		_clear_confirm = true
		_clear_btn.text = "Confirm Clear?"
		SfxPlayer.play_click()
		return
	_clear_confirm = false
	_clear_btn.text = "Clear Page"
	_canvas.clear_canvas()


func _on_save_to_desktop() -> void:
	_save_btn.disabled = true
	_save_btn.text = "Saving..."
	var res: Dictionary = await _canvas.export_to_desktop()
	_save_btn.disabled = false
	_save_btn.text = "Save to Desktop"

	if bool(res.get("ok", false)):
		var path: String = str(res["path"])
		_last_saved_dir = path.get_base_dir()
		_toast_lbl.text = "Saved to Desktop: %s" % str(res["filename"])
		_toast_open_btn.visible = true
		_toast_panel.visible = true
		_toast_timer = 6.5
	else:
		_toast_lbl.text = "Export failed: %s" % str(res.get("error", "Unknown error"))
		_toast_open_btn.visible = false
		_toast_panel.visible = true
		_toast_timer = 5.0


func _trigger_completion_celebration() -> void:
	SfxPlayer.play_complete()
	var info := LevelCatalog.get_level_info(_canvas.level_id)
	_complete_title_lbl.text = "LV %02d • %s" % [_canvas.level_id, info["title"]]
	_complete_sub_lbl.text = "All %d regions colored! Save your artwork to the Desktop or continue to the next scene." % _canvas.regions.size()
	_complete_thumb.setup(_canvas.level_id, false)
	_complete_next_btn.text = "Next Level →" if _canvas.level_id < 60 else "Back to Gallery"
	_complete_overlay.visible = true

	# Spawn celebratory botanical petals confetti
	_confetti.clear()
	var cols := [Color("#F2798F"), Color("#FFD44D"), Color("#6BC46A"), Color("#58B3E0"), Color("#F59A42"), Color("#A67EE0")]
	for i in range(52):
		_confetti.append({
			"pos": Vector2(randf_range(80.0, maxf(size.x - 80.0, 200.0)), randf_range(-40.0, 80.0)),
			"vel": Vector2(randf_range(-90.0, 90.0), randf_range(40.0, 140.0)),
			"color": cols[i % cols.size()],
			"t": 0.0,
			"rot": randf_range(0.0, TAU),
			"spin": randf_range(-4.5, 4.5),
			"seed": randf_range(0.0, 6.28),
			"sz": randf_range(7.0, 13.0),
		})


func _on_fx_draw() -> void:
	for c in _confetti:
		var pos: Vector2 = c["pos"]
		var sz: float = c["sz"]
		var ang: float = c["rot"]
		var col: Color = c["color"]
		col.a = clampf(1.0 - maxf(float(c["t"]) - 2.2, 0.0), 0.0, 1.0)
		var d := Vector2(cos(ang), sin(ang)) * sz
		var p := Vector2(-d.y, d.x) * 0.55
		var poly := PackedVector2Array([pos + d, pos + p, pos - d, pos - p])
		_fx_overlay.draw_colored_polygon(poly, col)
