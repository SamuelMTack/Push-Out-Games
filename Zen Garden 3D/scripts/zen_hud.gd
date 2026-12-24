class_name ZenHud
extends CanvasLayer
## Non-intrusive, 100% Centered 4K Zen Garden Studio HUD.
## - Centered Top Bar (always fits cleanly inside 1280px+ viewports) + centered Tool Hint strip
## - Tabbed Garden Features Drawer (All / Stones / Water / Plants / Moss / Accents)
## - 7 Courtyard Premade Gardens selector, Save/Load, Settings modal, and H-key Photo Mode.

signal tool_selected(tool_idx: int)
signal rake_config_changed(tines: int, width: float, ring_assist: bool)
signal shovel_mode_changed(pour_mode: bool)
signal smoother_width_changed(width: float)
signal water_mode_changed(drain_mode: bool)
signal water_flow_changed(flow_mult: float)
signal clear_water_requested
signal growth_speed_changed(mult: float)
signal grow_all_now_requested
signal prop_selected(prop_id: String)
signal prop_transform_requested(rot_delta: float, scale_delta: float)
signal prop_delete_requested
signal fresh_sand_requested
signal undo_requested
signal sand_palette_cycled
signal time_preset_selected(idx: int)
signal camera_preset_selected(preset_id: String)
signal garden_preset_requested(preset_name: String)
signal save_requested
signal load_requested
signal outline_shape_selected(shape_id: String)
signal outline_size_changed(scale_val: float)
signal outline_aspect_changed(aspect_val: float)
signal outline_rotation_changed(rot_rad: float)
signal outline_winding_changed(width_val: float, length_val: float, curve_val: float, waves_val: float)
signal outline_handles_toggled(enabled: bool)
signal outline_delete_handle_requested
signal outline_reset_requested
signal outline_fit_camera_requested

var _root: Control
var _ui_container: Control
var _hint_lbl: Label
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0

var _tool_btns: Array[Button] = []
var _time_btns: Array[Button] = []
var _sand_btn: Button

# Contextual sub-panels above bottom dock
var _ctx_panel: PanelContainer
var _rake_ctx: HBoxContainer
var _shovel_ctx: HBoxContainer
var _smoother_ctx: HBoxContainer
var _hand_ctx: HBoxContainer
var _water_ctx: HBoxContainer
var _shears_ctx: HBoxContainer

var _tine_btns: Dictionary = {}
var _ring_assist_btn: Button
var _shovel_dig_btn: Button
var _shovel_pour_btn: Button
var _shovel_bar: ProgressBar
var _shovel_pct_lbl: Label
var _hand_info_lbl: Label
var _water_pour_btn: Button
var _water_drain_btn: Button
var _shears_status_lbl: Label
var _growth_speed_btns: Dictionary = {}
var _cur_growth_speed: float = 1.0

# Right-side Tabbed Stones, Water, Plants, Moss & Accents Drawer
var _place_drawer: PanelContainer
var _cat_tab_btns: Dictionary = {}
var _prop_list_box: VBoxContainer
var _prop_btns: Dictionary = {}
var _place_spec_lbl: Label
var _active_cat_filter: String = "all"

# Right-side Garden Exterior Outline & Size Studio Drawer (Tool 8 · Shape)
var _outline_drawer: PanelContainer
var _outline_info_lbl: Label
var _outline_shape_btns: Dictionary = {}
var _outline_size_btns: Dictionary = {}
var _outline_wave_btns: Dictionary = {}
var _outline_scale_sl: HSlider
var _outline_scale_lbl: Label
var _outline_aspect_box: VBoxContainer
var _outline_aspect_sl: HSlider
var _outline_aspect_lbl: Label
var _outline_rot_sl: HSlider
var _outline_rot_lbl: Label
var _outline_winding_box: VBoxContainer
var _outline_pw_sl: HSlider
var _outline_pw_lbl: Label
var _outline_pl_sl: HSlider
var _outline_pl_lbl: Label
var _outline_pc_sl: HSlider
var _outline_pc_lbl: Label
var _outline_handles_btn: Button
var _outline_handles_on: bool = true
var _outline_sync_guard: bool = false
var _cur_outline_waves: float = 1.0

# State mirrored in HUD
var _cur_tool: int = ZenTools3D.ToolType.RAKE
var _cur_tines: int = 5
var _cur_rake_w: float = 0.82
var _ring_assist: bool = false
var _shovel_pour: bool = false
var _shovel_was_full: bool = false
var _cur_prop_id: String = "monolith"
var _ui_hidden: bool = false
var _active_modal: Control = null


func _ready() -> void:
	layer = 5
	_build_hud()
	set_active_tool(ZenTools3D.ToolType.RAKE)
	set_time_preset(0)
	set_sand_palette_label("Shirakawa Ivory")


func _build_hud() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_ui_container = Control.new()
	_ui_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ui_container)

	_build_top_bar()
	_build_bottom_dock()
	_build_place_drawer()
	_build_outline_drawer()

	# Floating Toast Notification (centered neatly below the top hint strip)
	var toast_center := CenterContainer.new()
	toast_center.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_center.offset_top = 96
	toast_center.offset_bottom = 136
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.09, 0.09, 0.11, 0.92), UiTheme.COL_GOLD, 12, 1, 18, 6, 8))
	_toast_panel.visible = false
	toast_center.add_child(_toast_panel)
	_toast_lbl = UiTheme.make_label("", 13, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_panel.add_child(_toast_lbl)


func _style_compact_btn(btn: Button, accent: Color, active: bool = false, font_size: int = 12) -> void:
	UiTheme.style_button(btn, accent, active, font_size, 7)
	var bg_norm: Color = Color(accent.r * 0.34, accent.g * 0.29, accent.b * 0.20, 0.94) if active else Color(0.14, 0.14, 0.16, 0.86)
	var bg_hov: Color = Color(accent.r * 0.46, accent.g * 0.39, accent.b * 0.27, 0.98) if active else Color(0.21, 0.20, 0.22, 0.95)
	var bg_prs: Color = Color(accent.r * 0.24, accent.g * 0.20, accent.b * 0.14, 0.98)
	var b_norm: Color = accent if active else Color(accent.r, accent.g, accent.b, 0.38)
	btn.add_theme_stylebox_override("normal", UiTheme.make_box(bg_norm, b_norm, 7, 2 if active else 1, 9, 5, 3 if active else 1))
	btn.add_theme_stylebox_override("hover", UiTheme.make_box(bg_hov, accent.lightened(0.2), 7, 2, 9, 5, 4))
	btn.add_theme_stylebox_override("pressed", UiTheme.make_box(bg_prs, accent, 7, 2, 9, 5, 1))


func _build_top_bar() -> void:
	# Strictly centered top stack so every button is 100% centered and visible at 720p..4K!
	var top_wrap := CenterContainer.new()
	top_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_wrap.offset_top = 10
	top_wrap.offset_bottom = 94
	top_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_container.add_child(top_wrap)

	var top_stack := VBoxContainer.new()
	top_stack.alignment = BoxContainer.ALIGNMENT_BEGIN
	top_stack.add_theme_constant_override("separation", 5)
	top_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_wrap.add_child(top_stack)

	var bar_center := CenterContainer.new()
	bar_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stack.add_child(bar_center)

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_BG, UiTheme.COL_GOLD_SOFT, 14, 1, 14, 6, 8))
	bar_center.add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	bar.add_child(hbox)

	# Compact Title Emblem
	hbox.add_child(UiTheme.make_label("KARESANSUI", 14, UiTheme.COL_GOLD))
	hbox.add_child(_make_sep())

	# Time-of-Day atmosphere pills
	var time_names := ["Golden", "Morning", "Dusk", "Moonlit"]
	for i in range(time_names.size()):
		var b := Button.new()
		b.text = time_names[i]
		_style_compact_btn(b, UiTheme.COL_GOLD, i == 0, 12)
		var captured_i: int = i
		b.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			set_time_preset(captured_i)
			time_preset_selected.emit(captured_i)
		)
		hbox.add_child(b)
		_time_btns.append(b)

	hbox.add_child(_make_sep())

	# Camera preset pills
	for cam_entry in [["3D", "iso"], ["Top", "top"], ["Low", "low"]]:
		var cb := Button.new()
		cb.text = String(cam_entry[0])
		_style_compact_btn(cb, UiTheme.COL_SKY, false, 12)
		var pid: String = String(cam_entry[1])
		cb.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			camera_preset_selected.emit(pid)
		)
		hbox.add_child(cb)

	hbox.add_child(_make_sep())

	# Gardens / Save / Load / Settings / Hide UI
	var pre_btn := Button.new()
	pre_btn.text = "Gardens (11)"
	_style_compact_btn(pre_btn, UiTheme.COL_MOSS, false, 12)
	pre_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		_open_presets_modal()
	)
	hbox.add_child(pre_btn)

	var save_btn := Button.new()
	save_btn.text = "Save"
	_style_compact_btn(save_btn, UiTheme.COL_GOLD, false, 12)
	save_btn.pressed.connect(func() -> void:
		save_requested.emit()
	)
	hbox.add_child(save_btn)

	var load_btn := Button.new()
	load_btn.text = "Load"
	_style_compact_btn(load_btn, UiTheme.COL_GOLD, false, 12)
	load_btn.pressed.connect(func() -> void:
		load_requested.emit()
	)
	hbox.add_child(load_btn)

	var set_btn := Button.new()
	set_btn.text = "Settings"
	_style_compact_btn(set_btn, UiTheme.COL_MUTED, false, 12)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		_open_settings_modal()
	)
	hbox.add_child(set_btn)

	var hide_btn := Button.new()
	hide_btn.text = "Hide [H]"
	_style_compact_btn(hide_btn, UiTheme.COL_MUTED, false, 12)
	hide_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		set_ui_hidden(true)
	)
	hbox.add_child(hide_btn)

	# Sleek centered contextual hint pill directly beneath the top bar
	var hint_center := CenterContainer.new()
	hint_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_stack.add_child(hint_center)

	var hint_pill := PanelContainer.new()
	hint_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_pill.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.07, 0.07, 0.09, 0.72), Color(0.92, 0.78, 0.48, 0.25), 10, 1, 14, 3, 2))
	hint_center.add_child(hint_pill)
	_hint_lbl = UiTheme.make_label("", 12, UiTheme.COL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	hint_pill.add_child(_hint_lbl)


func _build_bottom_dock() -> void:
	var bottom_anchor := VBoxContainer.new()
	bottom_anchor.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_anchor.offset_top = -126
	bottom_anchor.offset_bottom = -12
	bottom_anchor.alignment = BoxContainer.ALIGNMENT_END
	bottom_anchor.add_theme_constant_override("separation", 6)
	bottom_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_container.add_child(bottom_anchor)

	# Row 1: Contextual Tool Control Pill (centered)
	var ctx_center := CenterContainer.new()
	ctx_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_anchor.add_child(ctx_center)

	_ctx_panel = PanelContainer.new()
	_ctx_panel.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.10, 0.10, 0.12, 0.88), UiTheme.COL_GOLD_SOFT, 12, 1, 14, 6, 6))
	ctx_center.add_child(_ctx_panel)

	var ctx_stack := VBoxContainer.new()
	_ctx_panel.add_child(ctx_stack)

	# 1a. Rake controls
	_rake_ctx = HBoxContainer.new()
	_rake_ctx.add_theme_constant_override("separation", 8)
	ctx_stack.add_child(_rake_ctx)
	_rake_ctx.add_child(UiTheme.make_label("Tines:", 12, UiTheme.COL_MUTED))
	for t_cnt in [3, 5, 7]:
		var tb := Button.new()
		tb.text = "%d" % t_cnt
		_style_compact_btn(tb, UiTheme.COL_GOLD, t_cnt == 5, 12)
		var cap_t: int = t_cnt
		tb.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			_cur_tines = cap_t
			_refresh_rake_ctx()
			rake_config_changed.emit(_cur_tines, _cur_rake_w, _ring_assist)
		)
		_rake_ctx.add_child(tb)
		_tine_btns[t_cnt] = tb

	_rake_ctx.add_child(UiTheme.make_label("Width:", 12, UiTheme.COL_MUTED))
	var rw_sl := HSlider.new()
	rw_sl.min_value = 0.54
	rw_sl.max_value = 1.32
	rw_sl.step = 0.04
	rw_sl.value = _cur_rake_w
	rw_sl.custom_minimum_size = Vector2(115, 22)
	rw_sl.value_changed.connect(func(v: float) -> void:
		_cur_rake_w = v
		rake_config_changed.emit(_cur_tines, _cur_rake_w, _ring_assist)
	)
	_rake_ctx.add_child(rw_sl)

	_ring_assist_btn = Button.new()
	_ring_assist_btn.text = "◎ Stone Ripple Assist (Shift)"
	_style_compact_btn(_ring_assist_btn, UiTheme.COL_SKY, false, 12)
	_ring_assist_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		_ring_assist = not _ring_assist
		_refresh_rake_ctx()
		rake_config_changed.emit(_cur_tines, _cur_rake_w, _ring_assist)
	)
	_rake_ctx.add_child(_ring_assist_btn)

	# 1b. Shovel controls
	_shovel_ctx = HBoxContainer.new()
	_shovel_ctx.add_theme_constant_override("separation", 10)
	ctx_stack.add_child(_shovel_ctx)

	_shovel_dig_btn = Button.new()
	_shovel_dig_btn.text = "Dig & Scoop [F]"
	_style_compact_btn(_shovel_dig_btn, UiTheme.COL_GOLD, true, 12)
	_shovel_dig_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		set_shovel_pour_mode(false)
		shovel_mode_changed.emit(false)
	)
	_shovel_ctx.add_child(_shovel_dig_btn)

	_shovel_pour_btn = Button.new()
	_shovel_pour_btn.text = "Pour & Mound [F]"
	_style_compact_btn(_shovel_pour_btn, UiTheme.COL_MOSS, false, 12)
	_shovel_pour_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		set_shovel_pour_mode(true)
		shovel_mode_changed.emit(true)
	)
	_shovel_ctx.add_child(_shovel_pour_btn)

	_shovel_ctx.add_child(UiTheme.make_label("Scoop:", 12, UiTheme.COL_MUTED))
	_shovel_bar = ProgressBar.new()
	_shovel_bar.min_value = 0.0
	_shovel_bar.max_value = 100.0
	_shovel_bar.value = 0.0
	_shovel_bar.show_percentage = false
	_shovel_bar.custom_minimum_size = Vector2(126, 14)
	var sbg := StyleBoxFlat.new(); sbg.bg_color = Color(0.06, 0.06, 0.08, 0.9); sbg.set_corner_radius_all(6)
	var sfl := StyleBoxFlat.new(); sfl.bg_color = UiTheme.COL_GOLD; sfl.set_corner_radius_all(6)
	_shovel_bar.add_theme_stylebox_override("background", sbg)
	_shovel_bar.add_theme_stylebox_override("fill", sfl)
	_shovel_ctx.add_child(_shovel_bar)

	_shovel_pct_lbl = UiTheme.make_label("0%", 12, UiTheme.COL_GOLD)
	_shovel_pct_lbl.custom_minimum_size = Vector2(40, 0)
	_shovel_ctx.add_child(_shovel_pct_lbl)

	# 1c. Smoothing Stick controls
	_smoother_ctx = HBoxContainer.new()
	_smoother_ctx.add_theme_constant_override("separation", 10)
	ctx_stack.add_child(_smoother_ctx)
	_smoother_ctx.add_child(UiTheme.make_label("Bar Width:", 12, UiTheme.COL_MUTED))
	var sm_sl := HSlider.new()
	sm_sl.min_value = 0.65
	sm_sl.max_value = 1.85
	sm_sl.step = 0.05
	sm_sl.value = 1.15
	sm_sl.custom_minimum_size = Vector2(130, 22)
	sm_sl.value_changed.connect(func(v: float) -> void:
		smoother_width_changed.emit(v)
	)
	_smoother_ctx.add_child(sm_sl)

	var fresh_btn := Button.new()
	fresh_btn.text = "✦ Plane Entire Bed Smooth"
	_style_compact_btn(fresh_btn, UiTheme.COL_GOLD, false, 12)
	fresh_btn.pressed.connect(func() -> void:
		fresh_sand_requested.emit()
	)
	_smoother_ctx.add_child(fresh_btn)

	# 1d. Hand / Move controls
	_hand_ctx = HBoxContainer.new()
	_hand_ctx.add_theme_constant_override("separation", 10)
	ctx_stack.add_child(_hand_ctx)
	_hand_info_lbl = UiTheme.make_label("Click features to interact · Drag to move · Delete to remove", 12, UiTheme.COL_CREAM)
	_hand_ctx.add_child(_hand_info_lbl)
	var del_btn := Button.new()
	del_btn.text = "Remove Selected [Del]"
	_style_compact_btn(del_btn, UiTheme.COL_VERMILION, false, 12)
	del_btn.pressed.connect(func() -> void:
		prop_delete_requested.emit()
	)
	_hand_ctx.add_child(del_btn)

	# 1e. Water Ladle controls (fill dug holes with live simulated water!)
	_water_ctx = HBoxContainer.new()
	_water_ctx.add_theme_constant_override("separation", 8)
	ctx_stack.add_child(_water_ctx)

	_water_pour_btn = Button.new()
	_water_pour_btn.text = "Pour Water [F]"
	_style_compact_btn(_water_pour_btn, UiTheme.COL_SKY, true, 12)
	_water_pour_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		set_water_drain_mode(false)
		water_mode_changed.emit(false)
	)
	_water_ctx.add_child(_water_pour_btn)

	_water_drain_btn = Button.new()
	_water_drain_btn.text = "Drain / Sponge [F]"
	_style_compact_btn(_water_drain_btn, UiTheme.COL_GOLD, false, 12)
	_water_drain_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		set_water_drain_mode(true)
		water_mode_changed.emit(true)
	)
	_water_ctx.add_child(_water_drain_btn)

	_water_ctx.add_child(UiTheme.make_label("Flow:", 12, UiTheme.COL_MUTED))
	var wf_sl := HSlider.new()
	wf_sl.min_value = 0.4
	wf_sl.max_value = 2.2
	wf_sl.step = 0.1
	wf_sl.value = 1.0
	wf_sl.custom_minimum_size = Vector2(100, 22)
	wf_sl.value_changed.connect(func(v: float) -> void:
		water_flow_changed.emit(v)
	)
	_water_ctx.add_child(wf_sl)

	var clr_w_btn := Button.new()
	clr_w_btn.text = "✦ Drain All Custom Water"
	_style_compact_btn(clr_w_btn, UiTheme.COL_VERMILION, false, 12)
	clr_w_btn.pressed.connect(func() -> void:
		clear_water_requested.emit()
	)
	_water_ctx.add_child(clr_w_btn)

	# 1f. Trimming Shears & 5-Minute Growth controls
	_shears_ctx = HBoxContainer.new()
	_shears_ctx.add_theme_constant_override("separation", 8)
	ctx_stack.add_child(_shears_ctx)

	_shears_status_lbl = UiTheme.make_label("Hover Moss or Bonsai to inspect 5m growth · Click/Drag to trim!", 12, UiTheme.COL_CREAM)
	_shears_ctx.add_child(_shears_status_lbl)
	_shears_ctx.add_child(_make_sep())
	_shears_ctx.add_child(UiTheme.make_label("Growth:", 12, UiTheme.COL_MUTED))

	for sp_entry in [[1.0, "1× (5m)"], [10.0, "10× (30s)"], [30.0, "30× (10s)"]]:
		var mult: float = float(sp_entry[0])
		var sb := Button.new()
		sb.text = String(sp_entry[1])
		_style_compact_btn(sb, UiTheme.COL_MOSS, mult == 1.0, 11)
		sb.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			_cur_growth_speed = mult
			_refresh_growth_speed_btns()
			growth_speed_changed.emit(mult)
		)
		_shears_ctx.add_child(sb)
		_growth_speed_btns[mult] = sb

	var grow_now_btn := Button.new()
	grow_now_btn.text = "✿ Grow Now"
	_style_compact_btn(grow_now_btn, UiTheme.COL_GOLD, false, 11)
	grow_now_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		grow_all_now_requested.emit()
	)
	_shears_ctx.add_child(grow_now_btn)

	# Row 2: Main Tool Selector Dock (centered cleanly inside 1280px+)
	var dock_center := CenterContainer.new()
	dock_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_anchor.add_child(dock_center)

	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_BG, UiTheme.COL_GOLD, 15, 2, 10, 7, 10))
	dock_center.add_child(dock)

	var dbox := HBoxContainer.new()
	dbox.add_theme_constant_override("separation", 5)
	dock.add_child(dbox)

	var tools := [
		"1 · Rake",
		"2 · Shovel",
		"3 · Smooth",
		"4 · Features",
		"5 · Hand",
		"6 · Water",
		"7 · Shears",
		"8 · Shape",
	]
	for i in range(tools.size()):
		var tool_btn := Button.new()
		tool_btn.text = tools[i]
		tool_btn.custom_minimum_size = Vector2(0, 34)
		var t_acc: Color = UiTheme.COL_GOLD
		if i == 5:
			t_acc = UiTheme.COL_SKY
		elif i == 6:
			t_acc = UiTheme.COL_MOSS
		elif i == 7:
			t_acc = UiTheme.COL_VERMILION
		_style_compact_btn(tool_btn, t_acc, i == 0, 12)
		var cap_idx: int = i
		tool_btn.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			set_active_tool(cap_idx)
			tool_selected.emit(cap_idx)
		)
		dbox.add_child(tool_btn)
		_tool_btns.append(tool_btn)

	dbox.add_child(_make_sep())

	_sand_btn = Button.new()
	_sand_btn.text = "Sand: Shirakawa Ivory"
	_sand_btn.custom_minimum_size = Vector2(0, 34)
	_style_compact_btn(_sand_btn, UiTheme.COL_MOSS, false, 12)
	_sand_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		sand_palette_cycled.emit()
	)
	dbox.add_child(_sand_btn)

	var undo_btn := Button.new()
	undo_btn.text = "Undo [Ctrl+Z]"
	undo_btn.custom_minimum_size = Vector2(0, 34)
	_style_compact_btn(undo_btn, UiTheme.COL_SKY, false, 12)
	undo_btn.pressed.connect(func() -> void:
		undo_requested.emit()
	)
	dbox.add_child(undo_btn)


func _build_place_drawer() -> void:
	_place_drawer = PanelContainer.new()
	_place_drawer.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_place_drawer.offset_left = -336
	_place_drawer.offset_right = -16
	_place_drawer.offset_top = 92
	_place_drawer.offset_bottom = -84
	_place_drawer.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_BG, UiTheme.COL_GOLD, 16, 1, 12, 10, 10))
	_place_drawer.visible = false
	_ui_container.add_child(_place_drawer)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	_place_drawer.add_child(v)

	v.add_child(UiTheme.make_label("Garden Features (27)", 16, UiTheme.COL_GOLD))
	_place_spec_lbl = UiTheme.make_label("Click sand to drop · Q/E Rotate · [/] Scale", 11, UiTheme.COL_MUTED)
	_place_spec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_place_spec_lbl)

	# Category Filter Tabs (Stones, Water, Fire, Plants, Moss, Accents)
	var cat_grid := GridContainer.new()
	cat_grid.columns = 3
	cat_grid.add_theme_constant_override("h_separation", 4)
	cat_grid.add_theme_constant_override("v_separation", 4)
	v.add_child(cat_grid)

	var cats := [
		{"id": "all", "label": "All (27)", "col": UiTheme.COL_GOLD},
		{"id": "stone", "label": "Stones (4)", "col": UiTheme.COL_GOLD},
		{"id": "water", "label": "Water (5)", "col": UiTheme.COL_SKY},
		{"id": "fire", "label": "Fire (4)", "col": UiTheme.COL_VERMILION},
		{"id": "plant", "label": "Plants (7)", "col": UiTheme.COL_MOSS},
		{"id": "moss", "label": "Moss (4)", "col": UiTheme.COL_MOSS},
		{"id": "accent", "label": "Accents (3)", "col": UiTheme.COL_GOLD},
	]
	for c in cats:
		var cid: String = String(c["id"])
		var cbtn := Button.new()
		cbtn.text = String(c["label"])
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_compact_btn(cbtn, c["col"], cid == "all", 11)
		cbtn.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			_active_cat_filter = cid
			_refresh_place_drawer_list()
		)
		cat_grid.add_child(cbtn)
		_cat_tab_btns[cid] = {"btn": cbtn, "col": c["col"]}

	# Quick rotate / scale buttons
	var xf_row := HBoxContainer.new()
	xf_row.add_theme_constant_override("separation", 5)
	v.add_child(xf_row)
	for entry in [["⟲ Q", -0.35, 0.0], ["⟳ E", 0.35, 0.0], ["− [", 0.0, -0.12], ["+ ]", 0.0, 0.12]]:
		var b := Button.new()
		b.text = String(entry[0])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_compact_btn(b, UiTheme.COL_SKY, false, 11)
		var dr: float = float(entry[1])
		var ds: float = float(entry[2])
		b.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			prop_transform_requested.emit(dr, ds)
		)
		xf_row.add_child(b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	_prop_list_box = VBoxContainer.new()
	_prop_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prop_list_box.add_theme_constant_override("separation", 5)
	scroll.add_child(_prop_list_box)

	_refresh_place_drawer_list()


func _build_outline_drawer() -> void:
	_outline_drawer = PanelContainer.new()
	_outline_drawer.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_outline_drawer.offset_left = -344
	_outline_drawer.offset_right = -16
	_outline_drawer.offset_top = 92
	_outline_drawer.offset_bottom = -84
	_outline_drawer.add_theme_stylebox_override("panel", UiTheme.make_box(UiTheme.COL_BG, UiTheme.COL_VERMILION, 16, 1, 12, 10, 10))
	_outline_drawer.visible = false
	_ui_container.add_child(_outline_drawer)

	var outer_v := VBoxContainer.new()
	outer_v.add_theme_constant_override("separation", 6)
	_outline_drawer.add_child(outer_v)

	outer_v.add_child(UiTheme.make_label("Garden Outline & Size", 16, UiTheme.COL_GOLD))
	_outline_info_lbl = UiTheme.make_label("Rectangle · 10.0m × 8.0m · Drag gold 3D orbs to shape", 11, UiTheme.COL_MUTED)
	_outline_info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer_v.add_child(_outline_info_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer_v.add_child(scroll)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	scroll.add_child(v)

	# 1. Exterior Shape Presets (8 shapes: Rectangle, Triangle, Octagon, Winding Path, Hexagon, Circle, L-Courtyard, Diamond)
	v.add_child(UiTheme.make_label("— EXTERIOR SHAPE —", 11, UiTheme.COL_GOLD))
	var shape_grid := GridContainer.new()
	shape_grid.columns = 2
	shape_grid.add_theme_constant_override("h_separation", 5)
	shape_grid.add_theme_constant_override("v_separation", 5)
	v.add_child(shape_grid)

	for sh in GardenOutline.SHAPES:
		var sid: String = String(sh["id"])
		var sbtn := Button.new()
		sbtn.text = String(sh["label"])
		sbtn.tooltip_text = "%s (%s) — %s" % [String(sh["label"]), String(sh["jp"]), String(sh["desc"])]
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var s_acc: Color = UiTheme.COL_SKY if sid == "winding_path" else UiTheme.COL_GOLD
		_style_compact_btn(sbtn, s_acc, sid == "rectangle", 12)
		sbtn.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			outline_shape_selected.emit(sid)
		)
		shape_grid.add_child(sbtn)
		_outline_shape_btns[sid] = {"btn": sbtn, "col": s_acc}

	# 2. Garden Size Presets + Continuous Scale Slider
	v.add_child(UiTheme.make_label("— GARDEN SIZE —", 11, UiTheme.COL_MOSS))
	var size_row := HBoxContainer.new()
	size_row.add_theme_constant_override("separation", 4)
	v.add_child(size_row)
	for sp in GardenOutline.SIZE_PRESETS:
		var sp_id: String = String(sp["id"])
		var sp_sc: float = float(sp["scale"])
		var sz_b := Button.new()
		sz_b.text = String(sp["label"])
		sz_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_compact_btn(sz_b, UiTheme.COL_MOSS, sp_id == "medium", 11)
		sz_b.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			outline_size_changed.emit(sp_sc)
		)
		size_row.add_child(sz_b)
		_outline_size_btns[sp_id] = sz_b

	var sc_head := HBoxContainer.new()
	v.add_child(sc_head)
	var sc_t := UiTheme.make_label("Overall Scale", 12, UiTheme.COL_CREAM)
	sc_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_head.add_child(sc_t)
	_outline_scale_lbl = UiTheme.make_label("100%", 12, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	sc_head.add_child(_outline_scale_lbl)

	_outline_scale_sl = HSlider.new()
	_outline_scale_sl.min_value = 0.50
	_outline_scale_sl.max_value = 1.65
	_outline_scale_sl.step = 0.02
	_outline_scale_sl.value = 1.0
	_outline_scale_sl.value_changed.connect(func(val: float) -> void:
		_outline_scale_lbl.text = "%d%%" % int(round(val * 100.0))
		if not _outline_sync_guard:
			outline_size_changed.emit(val)
	)
	v.add_child(_outline_scale_sl)

	# Proportion / Width-Depth Stretch (for polygon & circle shapes)
	_outline_aspect_box = VBoxContainer.new()
	_outline_aspect_box.add_theme_constant_override("separation", 3)
	v.add_child(_outline_aspect_box)
	var asp_head := HBoxContainer.new()
	_outline_aspect_box.add_child(asp_head)
	var asp_t := UiTheme.make_label("Width / Depth Stretch", 12, UiTheme.COL_CREAM)
	asp_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	asp_head.add_child(asp_t)
	_outline_aspect_lbl = UiTheme.make_label("1.00×", 12, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	asp_head.add_child(_outline_aspect_lbl)

	_outline_aspect_sl = HSlider.new()
	_outline_aspect_sl.min_value = 0.55
	_outline_aspect_sl.max_value = 1.65
	_outline_aspect_sl.step = 0.05
	_outline_aspect_sl.value = 1.0
	_outline_aspect_sl.value_changed.connect(func(val: float) -> void:
		_outline_aspect_lbl.text = "%.2f×" % val
		if not _outline_sync_guard:
			outline_aspect_changed.emit(val)
	)
	_outline_aspect_box.add_child(_outline_aspect_sl)

	# 3. Winding Path Dedicated Controls (visible when Winding Path is active!)
	_outline_winding_box = VBoxContainer.new()
	_outline_winding_box.add_theme_constant_override("separation", 5)
	_outline_winding_box.visible = false
	v.add_child(_outline_winding_box)
	_outline_winding_box.add_child(UiTheme.make_label("— WINDING PATH CONTROLS —", 11, UiTheme.COL_SKY))

	var pw_head := HBoxContainer.new()
	_outline_winding_box.add_child(pw_head)
	var pw_t := UiTheme.make_label("Path Width", 12, UiTheme.COL_CREAM)
	pw_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pw_head.add_child(pw_t)
	_outline_pw_lbl = UiTheme.make_label("2.7m", 12, UiTheme.COL_SKY, HORIZONTAL_ALIGNMENT_RIGHT)
	pw_head.add_child(_outline_pw_lbl)
	_outline_pw_sl = HSlider.new()
	_outline_pw_sl.min_value = 1.50
	_outline_pw_sl.max_value = 4.40
	_outline_pw_sl.step = 0.10
	_outline_pw_sl.value = 2.65
	_outline_pw_sl.value_changed.connect(func(val: float) -> void:
		_outline_pw_lbl.text = "%.1fm" % val
		if not _outline_sync_guard:
			outline_winding_changed.emit(_outline_pw_sl.value, _outline_pl_sl.value, _outline_pc_sl.value, _cur_outline_waves)
	)
	_outline_winding_box.add_child(_outline_pw_sl)

	var pl_head := HBoxContainer.new()
	_outline_winding_box.add_child(pl_head)
	var pl_t := UiTheme.make_label("Path Length", 12, UiTheme.COL_CREAM)
	pl_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pl_head.add_child(pl_t)
	_outline_pl_lbl = UiTheme.make_label("11.2m", 12, UiTheme.COL_SKY, HORIZONTAL_ALIGNMENT_RIGHT)
	pl_head.add_child(_outline_pl_lbl)
	_outline_pl_sl = HSlider.new()
	_outline_pl_sl.min_value = 6.50
	_outline_pl_sl.max_value = 15.80
	_outline_pl_sl.step = 0.30
	_outline_pl_sl.value = 11.20
	_outline_pl_sl.value_changed.connect(func(val: float) -> void:
		_outline_pl_lbl.text = "%.1fm" % val
		if not _outline_sync_guard:
			outline_winding_changed.emit(_outline_pw_sl.value, _outline_pl_sl.value, _outline_pc_sl.value, _cur_outline_waves)
	)
	_outline_winding_box.add_child(_outline_pl_sl)

	var pc_head := HBoxContainer.new()
	_outline_winding_box.add_child(pc_head)
	var pc_t := UiTheme.make_label("Meander Curve", 12, UiTheme.COL_CREAM)
	pc_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc_head.add_child(pc_t)
	_outline_pc_lbl = UiTheme.make_label("2.0m", 12, UiTheme.COL_SKY, HORIZONTAL_ALIGNMENT_RIGHT)
	pc_head.add_child(_outline_pc_lbl)
	_outline_pc_sl = HSlider.new()
	_outline_pc_sl.min_value = 0.0
	_outline_pc_sl.max_value = 3.40
	_outline_pc_sl.step = 0.15
	_outline_pc_sl.value = 1.95
	_outline_pc_sl.value_changed.connect(func(val: float) -> void:
		_outline_pc_lbl.text = "%.1fm" % val
		if not _outline_sync_guard:
			outline_winding_changed.emit(_outline_pw_sl.value, _outline_pl_sl.value, _outline_pc_sl.value, _cur_outline_waves)
	)
	_outline_winding_box.add_child(_outline_pc_sl)

	var wave_row := HBoxContainer.new()
	wave_row.add_theme_constant_override("separation", 4)
	_outline_winding_box.add_child(wave_row)
	for w_entry in [[0.5, "Arch"], [1.0, "S-Bend"], [1.5, "Meander"], [2.0, "Serpent"]]:
		var wv: float = float(w_entry[0])
		var wb := Button.new()
		wb.text = String(w_entry[1])
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_compact_btn(wb, UiTheme.COL_SKY, absf(wv - 1.0) < 0.05, 11)
		wb.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			_cur_outline_waves = wv
			outline_winding_changed.emit(_outline_pw_sl.value, _outline_pl_sl.value, _outline_pc_sl.value, _cur_outline_waves)
		)
		wave_row.add_child(wb)
		_outline_wave_btns[wv] = wb

	# 4. Orientation / Rotation Controls
	v.add_child(UiTheme.make_label("— ORIENTATION —", 11, UiTheme.COL_GOLD))
	var rot_head := HBoxContainer.new()
	v.add_child(rot_head)
	var rot_t := UiTheme.make_label("Outline Rotation", 12, UiTheme.COL_CREAM)
	rot_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot_head.add_child(rot_t)
	_outline_rot_lbl = UiTheme.make_label("0°", 12, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	rot_head.add_child(_outline_rot_lbl)

	_outline_rot_sl = HSlider.new()
	_outline_rot_sl.min_value = -180.0
	_outline_rot_sl.max_value = 180.0
	_outline_rot_sl.step = 5.0
	_outline_rot_sl.value = 0.0
	_outline_rot_sl.value_changed.connect(func(deg: float) -> void:
		_outline_rot_lbl.text = "%d°" % int(round(deg))
		if not _outline_sync_guard:
			outline_rotation_changed.emit(deg_to_rad(deg))
	)
	v.add_child(_outline_rot_sl)

	var rot_btns := HBoxContainer.new()
	rot_btns.add_theme_constant_override("separation", 5)
	v.add_child(rot_btns)
	for r_entry in [["⟲ -45°", -45.0], ["0°", 0.0], ["⟳ +45°", 45.0]]:
		var rb := Button.new()
		rb.text = String(r_entry[0])
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_compact_btn(rb, UiTheme.COL_SKY, false, 11)
		var deg_d: float = float(r_entry[1])
		rb.pressed.connect(func() -> void:
			SfxPlayer.play("ui_click")
			var next_deg: float = 0.0 if absf(deg_d) < 0.1 else wrapf(_outline_rot_sl.value + deg_d, -180.0, 180.0)
			outline_rotation_changed.emit(deg_to_rad(next_deg))
		)
		rot_btns.add_child(rb)

	# 5. Direct 3D Handle Sculpting Controls
	v.add_child(UiTheme.make_label("— 3D HANDLE SCULPTING —", 11, UiTheme.COL_VERMILION))
	var h_tip := UiTheme.make_label("Drag gold orbs to reshape walls or path bends. Click green (+) orbs to add corners.", 11, UiTheme.COL_MUTED)
	h_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(h_tip)

	var h_row1 := HBoxContainer.new()
	h_row1.add_theme_constant_override("separation", 5)
	v.add_child(h_row1)

	_outline_handles_btn = Button.new()
	_outline_handles_btn.text = "3D Handles: ON"
	_outline_handles_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_compact_btn(_outline_handles_btn, UiTheme.COL_MOSS, true, 11)
	_outline_handles_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		_outline_handles_on = not _outline_handles_on
		_outline_handles_btn.text = "3D Handles: ON" if _outline_handles_on else "3D Handles: OFF"
		_style_compact_btn(_outline_handles_btn, UiTheme.COL_MOSS, _outline_handles_on, 11)
		outline_handles_toggled.emit(_outline_handles_on)
	)
	h_row1.add_child(_outline_handles_btn)

	var del_h_btn := Button.new()
	del_h_btn.text = "Delete Node [Del]"
	del_h_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_compact_btn(del_h_btn, UiTheme.COL_VERMILION, false, 11)
	del_h_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		outline_delete_handle_requested.emit()
	)
	h_row1.add_child(del_h_btn)

	var h_row2 := HBoxContainer.new()
	h_row2.add_theme_constant_override("separation", 5)
	v.add_child(h_row2)

	var rst_btn := Button.new()
	rst_btn.text = "Reset Shape"
	rst_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_compact_btn(rst_btn, UiTheme.COL_GOLD, false, 11)
	rst_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		outline_reset_requested.emit()
	)
	h_row2.add_child(rst_btn)

	var fit_btn := Button.new()
	fit_btn.text = "Fit Camera"
	fit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_compact_btn(fit_btn, UiTheme.COL_SKY, false, 11)
	fit_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		outline_fit_camera_requested.emit()
	)
	h_row2.add_child(fit_btn)


func sync_outline_ui(outline: GardenOutline) -> void:
	if outline == null or _outline_drawer == null:
		return
	_outline_sync_guard = true

	var bb: Rect2 = outline.get_bounds()
	var custom_tag: String = " (Custom)" if outline.is_custom_edited else ""
	_outline_info_lbl.text = "%s%s · %.1fm × %.1fm (%.0f m²)" % [
		outline.get_shape_label(), custom_tag, bb.size.x, bb.size.y, outline.get_area_m2()
	]

	for sid in _outline_shape_btns.keys():
		var info: Dictionary = _outline_shape_btns[sid]
		_style_compact_btn(info["btn"], info["col"], String(sid) == outline.shape_id, 12)

	var active_sz: String = outline.get_size_preset_id()
	for sp_id in _outline_size_btns.keys():
		_style_compact_btn(_outline_size_btns[sp_id], UiTheme.COL_MOSS, String(sp_id) == active_sz, 11)

	_outline_scale_sl.value = outline.size_scale
	_outline_scale_lbl.text = "%d%%" % int(round(outline.size_scale * 100.0))

	_outline_aspect_box.visible = not outline.is_winding_path()
	_outline_aspect_sl.value = outline.aspect
	_outline_aspect_lbl.text = "%.2f×" % outline.aspect

	_outline_winding_box.visible = outline.is_winding_path()
	_outline_pw_sl.value = outline.path_width
	_outline_pw_lbl.text = "%.1fm" % outline.path_width
	_outline_pl_sl.value = outline.path_length
	_outline_pl_lbl.text = "%.1fm" % outline.path_length
	_outline_pc_sl.value = outline.path_curve
	_outline_pc_lbl.text = "%.1fm" % outline.path_curve
	_cur_outline_waves = outline.path_waves
	for wv in _outline_wave_btns.keys():
		_style_compact_btn(_outline_wave_btns[wv], UiTheme.COL_SKY, absf(float(wv) - outline.path_waves) < 0.06, 11)

	var deg: float = round(rad_to_deg(outline.rotation_rad))
	_outline_rot_sl.value = deg
	_outline_rot_lbl.text = "%d°" % int(deg)

	_outline_sync_guard = false


func _category_accent(cat: String) -> Color:
	match cat:
		"water":
			return UiTheme.COL_SKY
		"fire":
			return UiTheme.COL_VERMILION
		"plant", "moss":
			return UiTheme.COL_MOSS
		_:
			return UiTheme.COL_GOLD


func _refresh_place_drawer_list() -> void:
	for cid in _cat_tab_btns.keys():
		var info: Dictionary = _cat_tab_btns[cid]
		_style_compact_btn(info["btn"], info["col"], String(cid) == _active_cat_filter, 11)

	for ch in _prop_list_box.get_children():
		ch.queue_free()
	_prop_btns.clear()

	var sections := [
		{"id": "stone", "title": "— ZEN STONES —"},
		{"id": "water", "title": "— WATER FEATURES —"},
		{"id": "fire", "title": "— FIRE FEATURES (PHYSICS) —"},
		{"id": "plant", "title": "— PLANT & BONSAI FEATURES —"},
		{"id": "moss", "title": "— LIVING MOSS FEATURES —"},
		{"id": "accent", "title": "— ARCHITECTURAL ACCENTS —"},
	]
	for sec in sections:
		var sid: String = String(sec["id"])
		if _active_cat_filter != "all" and _active_cat_filter != sid:
			continue
		var col: Color = _category_accent(sid)
		_prop_list_box.add_child(UiTheme.make_label(String(sec["title"]), 11, col))
		for item in ZenProps.CATALOG:
			if String(item["category"]) == sid:
				_add_prop_button(_prop_list_box, item, col)


func _add_prop_button(parent: Control, item: Dictionary, accent: Color) -> void:
	var pid: String = String(item["id"])
	var btn := Button.new()
	btn.text = "%s (%s)" % [String(item["name"]), String(item["jp"])]
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.tooltip_text = String(item["desc"])
	_style_compact_btn(btn, accent, pid == _cur_prop_id, 12)
	btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		set_selected_prop(pid)
		prop_selected.emit(pid)
	)
	parent.add_child(btn)
	_prop_btns[pid] = btn


func _make_sep() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0.92, 0.78, 0.48, 0.25)
	r.custom_minimum_size = Vector2(1, 22)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func set_active_tool(tool_idx: int) -> void:
	_cur_tool = tool_idx
	for i in range(_tool_btns.size()):
		var t_acc: Color = UiTheme.COL_GOLD
		if i == 5:
			t_acc = UiTheme.COL_SKY
		elif i == 6:
			t_acc = UiTheme.COL_MOSS
		elif i == 7:
			t_acc = UiTheme.COL_VERMILION
		_style_compact_btn(_tool_btns[i], t_acc, i == tool_idx, 12)

	_rake_ctx.visible = (tool_idx == ZenTools3D.ToolType.RAKE)
	_shovel_ctx.visible = (tool_idx == ZenTools3D.ToolType.SHOVEL)
	_smoother_ctx.visible = (tool_idx == ZenTools3D.ToolType.SMOOTHER)
	_hand_ctx.visible = (tool_idx == ZenTools3D.ToolType.HAND)
	_water_ctx.visible = (tool_idx == ZenTools3D.ToolType.WATER)
	_shears_ctx.visible = (tool_idx == ZenTools3D.ToolType.SHEARS)
	_ctx_panel.visible = (tool_idx != ZenTools3D.ToolType.PLACE and tool_idx != ZenTools3D.ToolType.OUTLINE)
	_place_drawer.visible = (tool_idx == ZenTools3D.ToolType.PLACE)
	if _outline_drawer != null:
		_outline_drawer.visible = (tool_idx == ZenTools3D.ToolType.OUTLINE)

	match tool_idx:
		ZenTools3D.ToolType.RAKE:
			_hint_lbl.text = "Bamboo Rake: Left-Drag to carve ridges · Hold Shift to ripple around nearest stone · Right-Drag to orbit"
		ZenTools3D.ToolType.SHOVEL:
			_hint_lbl.text = "Wooden Shovel: Dig deep basins & channels for water · Press [F] or Shift to Pour sand · Stops when FULL"
		ZenTools3D.ToolType.SMOOTHER:
			_hint_lbl.text = "Cedar Smoothing Stick: Left-Drag to plane ridges & holes silky-flat · Right-Drag to orbit"
		ZenTools3D.ToolType.PLACE:
			_hint_lbl.text = "Place Stones, Water, Fire, Plants, Moss & Accents: Left-Click to drop · Q/E Rotate · [/] Scale"
		ZenTools3D.ToolType.HAND:
			_hint_lbl.text = "Hand / Move: Click fires to stoke/rekindle, fountains to tip · Drag to move · Del to remove"
		ZenTools3D.ToolType.WATER:
			_hint_lbl.text = "Water Ladle: Left-Hold to fill dug holes (extinguishes fires with steam!) · Press [F] or Shift to Drain"
		ZenTools3D.ToolType.SHEARS:
			_hint_lbl.text = "Trimming Shears (Hasami): Click or drag over overgrown Moss & Bonsai (5m growth cycle) to prune neatly!"
		ZenTools3D.ToolType.OUTLINE:
			_hint_lbl.text = "Shape Garden Outline: Pick any shape & size · Drag gold 3D orbs to sculpt corners/path bends · Click green (+) to add · Del to remove"


func _refresh_growth_speed_btns() -> void:
	for k in _growth_speed_btns.keys():
		_style_compact_btn(_growth_speed_btns[k], UiTheme.COL_MOSS, absf(float(k) - _cur_growth_speed) < 0.01, 11)


func set_shears_status(txt: String) -> void:
	if _shears_status_lbl != null:
		_shears_status_lbl.text = txt


func set_water_drain_mode(drain: bool) -> void:
	_style_compact_btn(_water_pour_btn, UiTheme.COL_SKY, not drain, 12)
	_style_compact_btn(_water_drain_btn, UiTheme.COL_GOLD, drain, 12)


func _refresh_rake_ctx() -> void:
	for k in _tine_btns.keys():
		_style_compact_btn(_tine_btns[k], UiTheme.COL_GOLD, int(k) == _cur_tines, 12)
	_style_compact_btn(_ring_assist_btn, UiTheme.COL_SKY, _ring_assist, 12)


func set_shovel_pour_mode(pour: bool) -> void:
	_shovel_pour = pour
	_style_compact_btn(_shovel_dig_btn, UiTheme.COL_GOLD, not pour, 12)
	_style_compact_btn(_shovel_pour_btn, UiTheme.COL_MOSS, pour, 12)


func update_shovel_fill(fill01: float) -> void:
	var pct: int = clampi(int(round(fill01 * 100.0)), 0, 100)
	_shovel_bar.value = float(pct)
	var is_full: bool = fill01 >= 0.995
	_shovel_pct_lbl.text = "FULL" if is_full else ("%d%%" % pct)
	if is_full != _shovel_was_full:
		_shovel_was_full = is_full
		_shovel_pct_lbl.add_theme_color_override("font_color", UiTheme.COL_MOSS if is_full else UiTheme.COL_GOLD)
		var sfl := StyleBoxFlat.new()
		sfl.bg_color = UiTheme.COL_MOSS if is_full else UiTheme.COL_GOLD
		sfl.set_corner_radius_all(6)
		_shovel_bar.add_theme_stylebox_override("fill", sfl)


func set_selected_prop(pid: String) -> void:
	_cur_prop_id = pid
	var spec: Dictionary = ZenProps.get_spec(pid)
	_place_spec_lbl.text = "%s — %s" % [String(spec["name"]), String(spec["desc"])]
	for item in ZenProps.CATALOG:
		var id_str: String = String(item["id"])
		if _prop_btns.has(id_str):
			var accent: Color = _category_accent(String(item["category"]))
			_style_compact_btn(_prop_btns[id_str], accent, id_str == pid, 12)


func set_time_preset(idx: int) -> void:
	for i in range(_time_btns.size()):
		_style_compact_btn(_time_btns[i], UiTheme.COL_GOLD, i == idx, 12)


func set_sand_palette_label(label_txt: String) -> void:
	if _sand_btn != null:
		_sand_btn.text = "Sand: " + label_txt


func set_ui_hidden(hidden: bool) -> void:
	_ui_hidden = hidden
	_ui_container.visible = not hidden
	if hidden:
		show_toast("Zen Photo Mode — Press [H] or [Esc] to restore HUD")


func is_ui_hidden() -> bool:
	return _ui_hidden


func has_open_modal() -> bool:
	return is_instance_valid(_active_modal)


func close_open_modal() -> void:
	if is_instance_valid(_active_modal):
		_active_modal.queue_free()
		_active_modal = null


func show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = 3.2


func _process(delta: float) -> void:
	if _toast_panel.visible:
		_toast_timer -= delta
		if _toast_timer < 0.55:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.55, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast_panel.visible = false


func _open_presets_modal() -> void:
	close_open_modal()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	_active_modal = dim

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(640, 520)
	card.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.09, 0.09, 0.11, 0.96), UiTheme.COL_GOLD, 18, 2, 24, 20, 18))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var top := HBoxContainer.new()
	v.add_child(top)
	var title := UiTheme.make_label("Premade Zen Gardens (11)", 22, UiTheme.COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close_b := Button.new()
	close_b.text = "Close"
	UiTheme.style_button(close_b, UiTheme.COL_MUTED, false, 13)
	close_b.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		close_open_modal()
	)
	top.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	var presets := [
		{"id": "kyoto_classic", "col": UiTheme.COL_GOLD, "title": "1 · Kyoto Courtyard Classic", "desc": "Shirakawa ivory sand with parallel wave lines, mossy stone islands, red maple bonsai, stone lantern & bamboo fountain."},
		{"id": "firelight_bonsai", "col": UiTheme.COL_VERMILION, "title": "2 · Firelight & Living Bonsai Hearth", "desc": "Dusk courtyard lit by a Stone Hearth Firepit, Iron Fire Braziers & Bamboo Torches beside a lush Living Zen Bonsai & Moss Carpet (ready to prune!)."},
		{"id": "emerald_koi", "col": UiTheme.COL_SKY, "title": "3 · Emerald Moss & Koi Oasis", "desc": "Morning Mist oasis with swimming Koi Lotus Pond, Tiered Waterfall, Bamboo Grove, velvet moss carpets & golden sand ripples."},
		{"id": "sakura_dusk", "col": UiTheme.COL_VERMILION, "title": "4 · Sakura Blossoms at Dusk", "desc": "Tranquil Dusk sanctuary framed by blooming Cherry Blossom trees, Flowering Azaleas, Moss Stepping Path, Shrine Gate & warm lanterns."},
		{"id": "mountain_pine", "col": UiTheme.COL_GOLD, "title": "5 · Dry Mountain & Pine Monastery", "desc": "Golden Hour sculpture featuring tall 3D sculpted sand mountains, Windswept Black Pines, standing monoliths & sweeping ocean waves."},
		{"id": "bamboo_waterfall", "col": UiTheme.COL_MOSS, "title": "6 · Bamboo Waterfall Retreat", "desc": "Misty woodland courtyard with Tiered Stone Waterfall feeding a live flowing water lagoon beneath a vermilion footbridge, bamboo & ferns."},
		{"id": "moonlit_bridge", "col": UiTheme.COL_SKY, "title": "7 · Moonlit Lantern Sanctuary", "desc": "Volcanic basalt sand under silver moonlight with a vermilion arch bridge over a curved sand river, iron fire braziers & lotus basin."},
		{"id": "winding_path_trail", "col": UiTheme.COL_SKY, "title": "8 · Kairo Winding Path Sanctuary", "desc": "Meandering S-curve garden trail framed in curved cedar with cherry blossoms, stone stepping path, warm lanterns & flowing sand ripples."},
		{"id": "octagon_pavilion", "col": UiTheme.COL_GOLD, "title": "9 · Hakkaku Octagon Pavilion", "desc": "Grand 8-sided Japanese temple pavilion surrounding a central Koi Lotus Pond, symmetrical fire braziers, maple bonsai & radial waves."},
		{"id": "triangle_peak", "col": UiTheme.COL_VERMILION, "title": "10 · Sacred Triangle Mountain", "desc": "Architectural 3-sided Kyoto triangle courtyard crowning a sculpted 3D sand peak, standing monolith triad, black pines & mossy boulders."},
		{"id": "blank_canvas", "col": UiTheme.COL_MUTED, "title": "11 · Pristine Blank Sand Bed", "desc": "Silky-smooth fresh sand with zero obstacles—begin sculpting your own Zen garden from pure stillness."},
	]
	for p in presets:
		var btn := Button.new()
		btn.text = "%s\n%s" % [String(p["title"]), String(p["desc"])]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.custom_minimum_size = Vector2(0, 68)
		UiTheme.style_button(btn, p["col"], false, 13, 10)
		var pid: String = String(p["id"])
		btn.pressed.connect(func() -> void:
			SfxPlayer.play("singing_bowl", 0.0, 0.72)
			close_open_modal()
			garden_preset_requested.emit(pid)
		)
		list.add_child(btn)


func _open_settings_modal() -> void:
	close_open_modal()
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)
	_active_modal = dim

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 420)
	card.add_theme_stylebox_override("panel", UiTheme.make_box(Color(0.09, 0.09, 0.11, 0.96), UiTheme.COL_GOLD, 18, 2, 26, 22, 18))
	center.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var top := HBoxContainer.new()
	v.add_child(top)
	var title := UiTheme.make_label("Courtyard Audio & Controls", 22, UiTheme.COL_GOLD)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close_b := Button.new()
	close_b.text = "Close"
	UiTheme.style_button(close_b, UiTheme.COL_MUTED, false, 13)
	close_b.pressed.connect(func() -> void:
		SfxPlayer.play("ui_click")
		close_open_modal()
	)
	top.add_child(close_b)

	_add_slider(v, "Master Volume", GameSettings.master_volume, func(val: float) -> void:
		GameSettings.master_volume = val
		GameSettings.notify_settings_changed()
	)
	_add_slider(v, "Ambient Music", GameSettings.music_volume, func(val: float) -> void:
		GameSettings.music_volume = val
		GameSettings.notify_settings_changed()
	)
	_add_slider(v, "Sand & Foley SFX", GameSettings.sfx_volume, func(val: float) -> void:
		GameSettings.sfx_volume = val
		GameSettings.notify_settings_changed()
	)

	var tr_row := HBoxContainer.new()
	v.add_child(tr_row)
	var tr_lbl := UiTheme.make_label("Ambient Soundtrack", 15, UiTheme.COL_CREAM)
	tr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr_row.add_child(tr_lbl)
	var tr_opt := OptionButton.new()
	tr_opt.custom_minimum_size = Vector2(240, 32)
	var sel: int = 0
	for i in range(MusicManager.TRACKS.size()):
		tr_opt.add_item(String(MusicManager.TRACKS[i]["label"]), i)
		if String(MusicManager.TRACKS[i]["id"]) == GameSettings.music_mode:
			sel = i
	tr_opt.selected = sel
	tr_opt.item_selected.connect(func(idx: int) -> void:
		SfxPlayer.play("ui_click")
		GameSettings.music_mode = String(MusicManager.TRACKS[idx]["id"])
		GameSettings.notify_settings_changed()
	)
	tr_row.add_child(tr_opt)

	var fs_chk := CheckButton.new()
	fs_chk.text = "Fullscreen Display (F11)"
	fs_chk.button_pressed = GameSettings.fullscreen_enabled
	fs_chk.focus_mode = Control.FOCUS_NONE
	fs_chk.toggled.connect(func(on: bool) -> void:
		GameSettings.set_fullscreen(on)
	)
	v.add_child(fs_chk)

	var inv_chk := CheckButton.new()
	inv_chk.text = "Invert Vertical Camera Orbit"
	inv_chk.button_pressed = GameSettings.invert_orbit
	inv_chk.focus_mode = Control.FOCUS_NONE
	inv_chk.toggled.connect(func(on: bool) -> void:
		GameSettings.invert_orbit = on
		GameSettings.notify_settings_changed()
	)
	v.add_child(inv_chk)

	var help_lbl := UiTheme.make_label("Keys: 1-8 Tools (8 Shape Outline) · F Dig/Pour · Shift Ripple/Pour · Q/E Rotate · [/] Scale · WASD Pan · Right-Drag Orbit · Wheel Zoom · Ctrl+Z Undo · H Hide UI", 12, UiTheme.COL_MUTED)
	help_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(help_lbl)


func _add_slider(parent: Control, label_txt: String, initial: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var lbl := UiTheme.make_label(label_txt, 15, UiTheme.COL_CREAM)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	var pct := UiTheme.make_label("%d%%" % int(round(initial * 100.0)), 14, UiTheme.COL_GOLD, HORIZONTAL_ALIGNMENT_RIGHT)
	pct.custom_minimum_size = Vector2(46, 0)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.02
	sl.value = initial
	sl.custom_minimum_size = Vector2(200, 22)
	sl.value_changed.connect(func(val: float) -> void:
		pct.text = "%d%%" % int(round(val * 100.0))
		cb.call(val)
	)
	row.add_child(sl)
	row.add_child(pct)
