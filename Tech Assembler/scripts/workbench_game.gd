extends Control

const WORKBENCH_SHADER := preload("res://shaders/workbench_bg.gdshader")

var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial

# HUD
var _device_title_lbl: Label
var _progress_lbl: Label
var _timer_lbl: Label
var _credits_lbl: Label
var _xray_btn: Button
var _rotate_btn: Button
var _power_btn: Button

# Left tray & bench canvas
var _tray_vbox: VBoxContainer
var _scope_pad: PanelContainer
var _bench_canvas: Control
var _toast_lbl: Label

# Overlays
var _pcb_modal: PCBEditorModal
var _victory_overlay: Control
var _victory_stars_lbl: Label
var _victory_stats_lbl: Label
var _victory_reward_lbl: Label
var _victory_next_btn: Button

# Active device & runtime assembly state
var _device: Dictionary = {}
var _components: Array = []
var _installed: Dictionary = {} # comp_id -> true
var _repaired: Dictionary = {} # comp_id -> true
var _rotations: Dictionary = {} # comp_id -> int (0, 90, 180, 270)
var _selected_comp_id: String = ""
var _dragging_comp_id: String = ""
var _drag_pos: Vector2 = Vector2.ZERO
var _drag_active: bool = false

# Telemetry & polish
var _elapsed: float = 0.0
var _mistakes: int = 0
var _hints_used: int = 0
var _xray_mode: bool = false
var _anim_time: float = 0.0
var _shake_amp: float = 0.0
var _toast_timer: float = 0.0
var _powered_on: bool = false
var _boot_progress: float = 0.0
var _boot_finished: bool = false
var _fan_spin: float = 0.0
var _particles: Array = [] # { "pos", "vel", "life", "col", "rad" }
var _float_texts: Array = [] # { "pos", "text", "col", "life" }


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_xray_mode = GameState.default_xray_hints
	_build_ui()
	GameState.state_changed.connect(_on_state_changed)

	if GameState.trace_lab_mode:
		_load_device(GameState.selected_device_id)
		_open_trace_lab(GameState.trace_lab_difficulty)
	else:
		_load_device(GameState.selected_device_id)


func _build_ui() -> void:
	# ESD Mat Shader Background
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = WORKBENCH_SHADER
	UIThemeFactory.apply_workbench_theme(_bg_mat)
	_bg_rect.material = _bg_mat
	add_child(_bg_rect)

	var root_vbox := VBoxContainer.new()
	root_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# TOP HUD BAR
	var hud_panel := PanelContainer.new()
	hud_panel.custom_minimum_size = Vector2(0, 58)
	hud_panel.add_theme_stylebox_override(
		"panel",
		UIThemeFactory.make_panel_style(Color(0.045, 0.072, 0.096, 0.96), UIThemeFactory.COL_BORDER, 0, 1, 14, 8)
	)
	root_vbox.add_child(hud_panel)

	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 12)
	hud_panel.add_child(hud)

	var menu_btn := Button.new()
	menu_btn.text = "← Menu"
	UIThemeFactory.style_button(menu_btn, UIThemeFactory.COL_MUTED, false, 14)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		GameState.trace_lab_mode = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	hud.add_child(menu_btn)

	_device_title_lbl = Label.new()
	_device_title_lbl.add_theme_font_size_override("font_size", 18)
	_device_title_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	hud.add_child(_device_title_lbl)

	var sep1 := Control.new()
	sep1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(sep1)

	_progress_lbl = Label.new()
	_progress_lbl.add_theme_font_size_override("font_size", 14)
	_progress_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_ACCENT)
	hud.add_child(_progress_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.add_theme_font_size_override("font_size", 14)
	_timer_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	hud.add_child(_timer_lbl)

	_xray_btn = Button.new()
	_xray_btn.text = "X-Ray [H]"
	UIThemeFactory.style_button(_xray_btn, UIThemeFactory.COL_ACCENT, _xray_mode, 13)
	_xray_btn.pressed.connect(_toggle_xray)
	hud.add_child(_xray_btn)

	_rotate_btn = Button.new()
	_rotate_btn.text = "Rotate [R]"
	UIThemeFactory.style_button(_rotate_btn, UIThemeFactory.COL_AMBER, false, 13)
	_rotate_btn.pressed.connect(_rotate_active_part)
	hud.add_child(_rotate_btn)

	_power_btn = Button.new()
	_power_btn.text = "POWER ON TEST"
	_power_btn.disabled = true
	UIThemeFactory.style_button(_power_btn, UIThemeFactory.COL_SUCCESS, true, 14)
	_power_btn.pressed.connect(_on_power_on_pressed)
	hud.add_child(_power_btn)

	_credits_lbl = Label.new()
	_credits_lbl.add_theme_font_size_override("font_size", 14)
	_credits_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_AMBER)
	hud.add_child(_credits_lbl)

	# MAIN SPLIT BODY
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root_vbox.add_child(body)

	# LEFT PARTS TRAY DOCK
	var tray_panel := PanelContainer.new()
	tray_panel.custom_minimum_size = Vector2(308, 0)
	tray_panel.add_theme_stylebox_override(
		"panel",
		UIThemeFactory.make_panel_style(Color(0.050, 0.078, 0.104, 0.92), UIThemeFactory.COL_BORDER, 0, 1, 12, 12)
	)
	body.add_child(tray_panel)

	var tray_outer := VBoxContainer.new()
	tray_outer.add_theme_constant_override("separation", 10)
	tray_panel.add_child(tray_outer)

	var tray_hdr := Label.new()
	tray_hdr.text = "COMPONENT TRAY  (DRAG TO CHASSIS)"
	tray_hdr.add_theme_font_size_override("font_size", 12)
	tray_hdr.add_theme_color_override("font_color", UIThemeFactory.COL_ACCENT)
	tray_outer.add_child(tray_hdr)

	var tray_hint := Label.new()
	tray_hint.text = "Match gold top tab  •  R / Right-Click rotates"
	tray_hint.add_theme_font_size_override("font_size", 11)
	tray_hint.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	tray_outer.add_child(tray_hint)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tray_outer.add_child(scroll)

	_tray_vbox = VBoxContainer.new()
	_tray_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tray_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_tray_vbox)

	# Microscope drop station at bottom of left dock
	_scope_pad = PanelContainer.new()
	_scope_pad.custom_minimum_size = Vector2(0, 68)
	_scope_pad.add_theme_stylebox_override(
		"panel",
		UIThemeFactory.make_panel_style(Color(0.06, 0.14, 0.16, 0.92), UIThemeFactory.COL_ACCENT, 10, 2, 10, 8)
	)
	tray_outer.add_child(_scope_pad)

	var scope_vbox := VBoxContainer.new()
	scope_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_scope_pad.add_child(scope_vbox)

	var scope_t := Label.new()
	scope_t.text = "MICROSCOPE TRACE PAD"
	scope_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scope_t.add_theme_font_size_override("font_size", 12)
	scope_t.add_theme_color_override("font_color", UIThemeFactory.COL_ACCENT)
	scope_vbox.add_child(scope_t)

	var scope_s := Label.new()
	scope_s.text = "Drop any Faulty PCB here (or click Repair)"
	scope_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	scope_s.add_theme_font_size_override("font_size", 11)
	scope_s.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	scope_vbox.add_child(scope_s)

	# RIGHT INTERACTIVE WORKBENCH CANVAS
	_bench_canvas = Control.new()
	_bench_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bench_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bench_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_bench_canvas.draw.connect(_on_bench_draw)
	_bench_canvas.gui_input.connect(_on_bench_gui_input)
	body.add_child(_bench_canvas)

	# Floating feedback toast at bottom of workbench
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_lbl.offset_top = -46
	_toast_lbl.offset_bottom = -12
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 15)
	_toast_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bench_canvas.add_child(_toast_lbl)

	# PCB MICROSCOPE MODAL OVERLAY
	_pcb_modal = PCBEditorModal.new()
	_pcb_modal.visible = false
	_pcb_modal.repaired.connect(_on_pcb_repaired)
	_pcb_modal.closed_cancelled.connect(_on_pcb_modal_closed)
	_pcb_modal.trace_lab_next_requested.connect(_open_trace_lab)
	add_child(_pcb_modal)

	# VICTORY OVERLAY
	_build_victory_overlay()


func _build_victory_overlay() -> void:
	_victory_overlay = Control.new()
	_victory_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_victory_overlay.visible = false
	add_child(_victory_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.08, 0.78)
	_victory_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(490, 355)
	card.add_theme_stylebox_override(
		"panel",
		UIThemeFactory.make_panel_style(Color(0.06, 0.10, 0.14, 0.98), UIThemeFactory.COL_SUCCESS, 16, 2, 28, 24)
	)
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(vb)

	var tag := Label.new()
	tag.text = "DIAGNOSTICS PASSED  //  DEVICE CERTIFIED"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 12)
	tag.add_theme_color_override("font_color", UIThemeFactory.COL_SUCCESS)
	vb.add_child(tag)

	var head := Label.new()
	head.text = "Assembly Complete!"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 28)
	head.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	vb.add_child(head)

	_victory_stars_lbl = Label.new()
	_victory_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stars_lbl.add_theme_font_size_override("font_size", 34)
	_victory_stars_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_AMBER)
	vb.add_child(_victory_stars_lbl)

	_victory_stats_lbl = Label.new()
	_victory_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_stats_lbl.add_theme_font_size_override("font_size", 14)
	_victory_stats_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_MUTED)
	vb.add_child(_victory_stats_lbl)

	_victory_reward_lbl = Label.new()
	_victory_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_reward_lbl.add_theme_font_size_override("font_size", 18)
	_victory_reward_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_AMBER)
	vb.add_child(_victory_reward_lbl)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 12)
	vb.add_child(btns)

	var replay_btn := Button.new()
	replay_btn.text = "Rebuild"
	UIThemeFactory.style_button(replay_btn, UIThemeFactory.COL_ACCENT, false, 15)
	replay_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		_victory_overlay.visible = false
		_load_device(str(_device["id"]))
	)
	btns.add_child(replay_btn)

	_victory_next_btn = Button.new()
	_victory_next_btn.text = "Next Device >>"
	UIThemeFactory.style_button(_victory_next_btn, UIThemeFactory.COL_SUCCESS, true, 15)
	_victory_next_btn.pressed.connect(_on_next_device_pressed)
	btns.add_child(_victory_next_btn)

	var home_btn := Button.new()
	home_btn.text = "Main Menu"
	UIThemeFactory.style_button(home_btn, UIThemeFactory.COL_MUTED, false, 15)
	home_btn.pressed.connect(func() -> void:
		SfxPlayer.play("click")
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btns.add_child(home_btn)


func _load_device(device_id: String) -> void:
	_device = TechData.get_device(device_id)
	GameState.selected_device_id = str(_device["id"])
	_components = _device["components"]
	_installed.clear()
	_repaired.clear()
	_rotations.clear()
	_selected_comp_id = ""
	_dragging_comp_id = ""
	_drag_active = false
	_elapsed = 0.0
	_mistakes = 0
	_hints_used = 0
	_powered_on = false
	_boot_progress = 0.0
	_boot_finished = false
	_particles.clear()
	_float_texts.clear()
	_victory_overlay.visible = false

	for c in _components:
		var cid := str(c["id"])
		_rotations[cid] = int(c.get("start_rot", 0))
		if not c.has("pcb_puzzle"):
			_repaired[cid] = true

	_device_title_lbl.text = "%s  —  %s" % [str(_device["name"]), str(_device["category"])]
	_power_btn.disabled = true
	_show_toast("Repair faulty PCBs under the Microscope, rotate parts [R], and assemble all layers!", UIThemeFactory.COL_ACCENT, 4.5)
	_rebuild_tray()
	_update_hud()
	_bench_canvas.queue_redraw()


func _open_trace_lab(diff: String) -> void:
	GameState.trace_lab_difficulty = diff
	var puzzle := TechData.generate_trace_lab_puzzle(diff)
	_pcb_modal.open_for_component("trace_lab", puzzle, true, diff)


func _on_pcb_modal_closed() -> void:
	if GameState.trace_lab_mode:
		GameState.trace_lab_mode = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_pcb_repaired(comp_id: String, hints_used: int) -> void:
	_repaired[comp_id] = true
	_hints_used += hints_used
	var comp := _get_comp(comp_id)
	_show_toast("%s traces verified! Now rotate [R] and install it into the chassis." % str(comp.get("name", "PCB")), UIThemeFactory.COL_SUCCESS, 3.6)
	_rebuild_tray()
	_update_hud()
	_bench_canvas.queue_redraw()


func _on_state_changed() -> void:
	UIThemeFactory.apply_workbench_theme(_bg_mat)
	_update_hud()


func _get_comp(comp_id: String) -> Dictionary:
	for c in _components:
		if str(c["id"]) == comp_id:
			return c
	return {}


func _needs_repair(comp: Dictionary) -> bool:
	var cid := str(comp["id"])
	return comp.has("pcb_puzzle") and not bool(_repaired.get(cid, false))


func _prereqs_met(comp: Dictionary) -> bool:
	for req_id in comp.get("requires", []):
		if not bool(_installed.get(str(req_id), false)):
			return false
	return true


func _missing_prereq_names(comp: Dictionary) -> String:
	var names: Array[String] = []
	for req_id in comp.get("requires", []):
		if not bool(_installed.get(str(req_id), false)):
			var rc := _get_comp(str(req_id))
			names.append(str(rc.get("name", req_id)))
	return ", ".join(names)


func _all_installed() -> bool:
	return _installed.size() >= _components.size()


func _chassis_origin() -> Vector2:
	var sz: Vector2 = _device.get("chassis_size", Vector2(300, 480))
	var shake := Vector2.ZERO
	if _shake_amp > 0.1:
		shake = Vector2(randf_range(-_shake_amp, _shake_amp), randf_range(-_shake_amp, _shake_amp))
	return (_bench_canvas.size - sz) * 0.5 + Vector2(0, -6.0) + shake


func _rebuild_tray() -> void:
	for ch in _tray_vbox.get_children():
		ch.queue_free()

	# Sort tray: Layer 0 first, then Layer 1, then Layer 2
	var remaining: Array = []
	for c in _components:
		if not bool(_installed.get(str(c["id"]), false)):
			remaining.append(c)
	remaining.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("layer", 0)) < int(b.get("layer", 0))
	)

	if remaining.is_empty():
		var done_card := PanelContainer.new()
		done_card.add_theme_stylebox_override(
			"panel",
			UIThemeFactory.make_panel_style(Color(0.06, 0.18, 0.12, 0.92), UIThemeFactory.COL_SUCCESS, 10, 2, 14, 16)
		)
		var lbl := Label.new()
		lbl.text = "ALL COMPONENTS SEATED!\n\nPress POWER ON TEST in the top bar to boot the device."
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", UIThemeFactory.COL_SUCCESS.lightened(0.25))
		done_card.add_child(lbl)
		_tray_vbox.add_child(done_card)
		return

	for c in remaining:
		_tray_vbox.add_child(_make_tray_card(c))


func _make_tray_card(comp: Dictionary) -> Control:
	var cid := str(comp["id"])
	var faulty := _needs_repair(comp)
	var ready_layer := _prereqs_met(comp)
	var selected := (cid == _selected_comp_id)

	var border_col := UIThemeFactory.COL_DANGER if faulty else (UIThemeFactory.COL_ACCENT if selected else UIThemeFactory.COL_BORDER)
	var bg_col := Color(0.11, 0.16, 0.21, 0.96) if selected else Color(0.075, 0.112, 0.142, 0.94)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UIThemeFactory.make_panel_style(bg_col, border_col, 10, 2 if (faulty or selected) else 1, 10, 8))
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_begin_drag_from_tray(cid)
			elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				_selected_comp_id = cid
				_rotate_part(cid)
	)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	card.add_child(hbox)

	# Mini live preview widget
	var preview := Control.new()
	preview.custom_minimum_size = Vector2(64, 54)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.draw.connect(func() -> void:
		var raw_sz: Vector2 = comp["rect"].size
		var sc := minf(52.0 / maxf(raw_sz.x, 1.0), 44.0 / maxf(raw_sz.y, 1.0))
		var draw_sz := raw_sz * sc
		draw_sz = Vector2(maxf(draw_sz.x, 18.0), maxf(draw_sz.y, 14.0))
		ComponentRenderer.draw_component(
			preview,
			ThemeDB.fallback_font,
			comp,
			preview.size * 0.5,
			draw_sz,
			float(_rotations.get(cid, 0)),
			faulty,
			comp.has("pcb_puzzle") and not faulty,
			_anim_time,
			0.0,
			false
		)
	)
	hbox.add_child(preview)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 3)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(info)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(name_row)

	var n_lbl := Label.new()
	n_lbl.text = str(comp["name"])
	n_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n_lbl.add_theme_font_size_override("font_size", 13)
	n_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_TEXT)
	name_row.add_child(n_lbl)

	var layer_lbl := Label.new()
	layer_lbl.text = "L%d" % int(comp.get("layer", 0))
	layer_lbl.add_theme_font_size_override("font_size", 11)
	layer_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_AMBER if int(comp.get("layer", 0)) > 0 else UIThemeFactory.COL_MUTED)
	name_row.add_child(layer_lbl)

	var sub_lbl := Label.new()
	sub_lbl.add_theme_font_size_override("font_size", 11)
	if faulty:
		sub_lbl.text = "SEVERED TRACES — Repair PCB first"
		sub_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_DANGER)
	elif not ready_layer:
		sub_lbl.text = "Needs: %s" % _missing_prereq_names(comp)
		sub_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_AMBER)
	else:
		var rot := int(_rotations.get(cid, 0))
		var rot_hint := "Aligned (0°)" if rot == 0 else "Rotated %d° (Press R)" % rot
		sub_lbl.text = rot_hint
		sub_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_SUCCESS if rot == 0 else UIThemeFactory.COL_MUTED)
	info.add_child(sub_lbl)

	if faulty:
		var rep_btn := Button.new()
		rep_btn.text = "REPAIR PCB TRACES"
		UIThemeFactory.style_button(rep_btn, UIThemeFactory.COL_DANGER, true, 12)
		rep_btn.pressed.connect(func() -> void:
			SfxPlayer.play("click")
			_pcb_modal.open_for_component(cid, comp["pcb_puzzle"], false)
		)
		info.add_child(rep_btn)
	elif comp.has("pcb_puzzle"):
		var ok_lbl := Label.new()
		ok_lbl.text = "✓ PCB TRACES VERIFIED"
		ok_lbl.add_theme_font_size_override("font_size", 10)
		ok_lbl.add_theme_color_override("font_color", UIThemeFactory.COL_SUCCESS)
		info.add_child(ok_lbl)

	return card


func _begin_drag_from_tray(comp_id: String) -> void:
	if _powered_on or _pcb_modal.visible:
		return
	_selected_comp_id = comp_id
	_dragging_comp_id = comp_id
	_drag_active = true
	_drag_pos = _bench_canvas.get_local_mouse_position()
	SfxPlayer.play("pickup")
	_rebuild_tray()
	_bench_canvas.queue_redraw()


func _rotate_active_part() -> void:
	var cid := _dragging_comp_id if _drag_active else _selected_comp_id
	if cid == "":
		# Pick first uninstalled component if none selected
		for c in _components:
			if not bool(_installed.get(str(c["id"]), false)):
				cid = str(c["id"])
				_selected_comp_id = cid
				break
	if cid != "":
		_rotate_part(cid)


func _rotate_part(comp_id: String) -> void:
	if _installed.get(comp_id, false) or _powered_on:
		return
	_rotations[comp_id] = (int(_rotations.get(comp_id, 0)) + 90) % 360
	SfxPlayer.play("rotate", 0.05)
	_rebuild_tray()
	_bench_canvas.queue_redraw()


func _toggle_xray() -> void:
	_xray_mode = not _xray_mode
	SfxPlayer.play("click")
	UIThemeFactory.style_button(_xray_btn, UIThemeFactory.COL_ACCENT, _xray_mode, 13)
	_bench_canvas.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _pcb_modal.visible or _victory_overlay.visible:
		return

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_rotate_active_part()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_H:
			_toggle_xray()
			get_viewport().set_input_as_handled()

	if _drag_active:
		if event is InputEventMouseMotion:
			_drag_pos = _bench_canvas.get_local_mouse_position()
			_bench_canvas.queue_redraw()
		elif event is InputEventMouseButton:
			var mb: InputEventMouseButton = event
			if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				_rotate_part(_dragging_comp_id)
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
				_finish_drag(get_viewport().get_mouse_position())


func _on_bench_gui_input(event: InputEvent) -> void:
	if _powered_on or _pcb_modal.visible or _victory_overlay.visible:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if _drag_active:
				_rotate_part(_dragging_comp_id)
			elif _selected_comp_id != "":
				_rotate_part(_selected_comp_id)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and not _drag_active and _selected_comp_id != "":
			if not bool(_installed.get(_selected_comp_id, false)):
				_attempt_place_at(_selected_comp_id, mb.position)


func _finish_drag(global_mouse: Vector2) -> void:
	var cid := _dragging_comp_id
	_drag_active = false
	_dragging_comp_id = ""

	if cid == "":
		return
	var comp := _get_comp(cid)
	if comp.is_empty():
		return

	# Check if dropped onto Microscope Trace Pad!
	var scope_global := _scope_pad.get_global_rect()
	if scope_global.has_point(global_mouse):
		if _needs_repair(comp):
			SfxPlayer.play("click")
			_pcb_modal.open_for_component(cid, comp["pcb_puzzle"], false)
		else:
			_show_toast("%s has no broken traces — drag it onto the device chassis!" % str(comp["name"]), UIThemeFactory.COL_MUTED, 2.8)
		_bench_canvas.queue_redraw()
		return

	var drop_local := _bench_canvas.get_local_mouse_position()
	_attempt_place_at(cid, drop_local)


func _attempt_place_at(cid: String, drop_local: Vector2) -> void:
	var comp := _get_comp(cid)
	if comp.is_empty():
		return

	# Check drop relative to its target bay in the chassis
	var origin := _chassis_origin()
	var bay_r: Rect2 = comp["rect"]
	var world_bay := Rect2(origin + bay_r.position, bay_r.size)
	var tol := 56.0 if GameState.has_upgrade("magnetic_calipers") else 40.0
	var dist := drop_local.distance_to(world_bay.get_center())
	var inside_bay := world_bay.grow(tol * 0.55).has_point(drop_local)

	if inside_bay or dist <= tol:
		# 1) Check if PCB still needs trace repair!
		if _needs_repair(comp):
			SfxPlayer.play("spark")
			_shake_amp = 6.0
			_spawn_particles(world_bay.get_center(), UIThemeFactory.COL_DANGER, 12)
			_show_toast("Severed traces detected! Opening Microscope Repair for %s..." % str(comp["name"]), UIThemeFactory.COL_AMBER, 3.0)
			_pcb_modal.open_for_component(cid, comp["pcb_puzzle"], false)
			_bench_canvas.queue_redraw()
			return

		# 2) Check prerequisite layer order!
		if not _prereqs_met(comp):
			_mistakes += 1
			SfxPlayer.play("error")
			_shake_amp = 8.0
			var req_txt := _missing_prereq_names(comp)
			_spawn_float_text(world_bay.get_center(), "Install %s first!" % req_txt, UIThemeFactory.COL_DANGER)
			_show_toast("Layer blocked: install %s before seating %s!" % [req_txt, str(comp["name"])], UIThemeFactory.COL_DANGER, 3.4)
			_update_hud()
			_bench_canvas.queue_redraw()
			return

		# 3) Check orientation!
		var rot := int(_rotations.get(cid, 0))
		if rot != 0:
			SfxPlayer.play("error")
			_shake_amp = 5.0
			_spawn_float_text(world_bay.get_center(), "Wrong Orientation! Press R", UIThemeFactory.COL_AMBER)
			_show_toast("Align the gold top connector tab with the bay notch (Press R or Right-Click to rotate).", UIThemeFactory.COL_AMBER, 3.4)
			_bench_canvas.queue_redraw()
			return

		# SUCCESSFUL SNAP!
		_installed[cid] = true
		SfxPlayer.play("snap")
		_shake_amp = 3.2
		_spawn_corner_lock_sparks(world_bay)
		_spawn_float_text(world_bay.get_center(), "LOCKED!", UIThemeFactory.COL_SUCCESS)

		if _all_installed():
			_power_btn.disabled = false
			_show_toast("All components assembled! Hit POWER ON TEST to verify the build!", UIThemeFactory.COL_SUCCESS, 5.0)
		else:
			_show_toast("%s snapped and fastened." % str(comp["name"]), UIThemeFactory.COL_ACCENT, 2.2)

		_rebuild_tray()
		_update_hud()
		_bench_canvas.queue_redraw()
		return

	# Dropped over a different chassis bay? Give helpful gentle nudge
	var chassis_r := Rect2(origin, _device["chassis_size"])
	if chassis_r.has_point(drop_local):
		_mistakes += 1
		SfxPlayer.play("error")
		_shake_amp = 5.5
		_spawn_float_text(drop_local, "Wrong Bay!", UIThemeFactory.COL_DANGER)
		_show_toast("Shape mismatch! Try another bay or press [H] for X-Ray Blueprint hints.", UIThemeFactory.COL_DANGER, 2.8)
		_update_hud()

	_bench_canvas.queue_redraw()


func _on_power_on_pressed() -> void:
	if not _all_installed() or _powered_on:
		return
	_powered_on = true
	_boot_progress = 0.0
	_boot_finished = false
	_power_btn.disabled = true
	SfxPlayer.play("power_switch")
	_show_toast("Supplying power rail... running hardware POST diagnostics!", UIThemeFactory.COL_SUCCESS, 3.5)

	# Play signature device boot chime slightly after switch click
	var chime_name := str(_device.get("boot_sfx", "boot_modern"))
	get_tree().create_timer(0.28).timeout.connect(func() -> void:
		if is_inside_tree():
			SfxPlayer.play(chime_name)
	)


func _finish_boot_and_show_victory() -> void:
	_boot_finished = true
	var par := float(_device.get("par_time", 120.0))
	var stars := 3
	if _mistakes > 2 or _hints_used > 1 or _elapsed > par * 1.45:
		stars = 1
	elif _mistakes > 0 or _hints_used > 0 or _elapsed > par:
		stars = 2

	var reward := GameState.record_device_completion(
		str(_device["id"]),
		stars,
		_elapsed,
		int(_device.get("reward", 150))
	)
	_update_hud()

	var star_str := ""
	for i in range(3):
		star_str += "★ " if i < stars else "☆ "
	_victory_stars_lbl.text = star_str.strip_edges()
	_victory_stats_lbl.text = "Device: %s\nBuild Time: %s (Par %s)  •  Mistakes: %d  •  Hints: %d" % [
		str(_device["name"]),
		_format_time(_elapsed),
		_format_time(par),
		_mistakes,
		_hints_used,
	]
	_victory_reward_lbl.text = "+%d Workshop Credits Earned!" % reward

	var ids := TechData.get_device_ids()
	var idx := ids.find(str(_device["id"]))
	_victory_next_btn.visible = (idx >= 0 and idx + 1 < ids.size())
	_victory_overlay.visible = true


func _on_next_device_pressed() -> void:
	SfxPlayer.play("click")
	var ids := TechData.get_device_ids()
	var idx := ids.find(str(_device["id"]))
	if idx >= 0 and idx + 1 < ids.size():
		_load_device(ids[idx + 1])


func _spawn_corner_lock_sparks(r: Rect2) -> void:
	for pt in [
		r.position + Vector2(8, 8),
		r.position + Vector2(r.size.x - 8, 8),
		r.position + Vector2(8, r.size.y - 8),
		r.position + Vector2(r.size.x - 8, r.size.y - 8),
	]:
		_spawn_particles(pt, UIThemeFactory.COL_SUCCESS, 5)


func _spawn_particles(pos: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		var ang := randf() * TAU
		var spd := randf_range(36.0, 145.0)
		_particles.append({
			"pos": pos,
			"vel": Vector2.from_angle(ang) * spd,
			"life": randf_range(0.28, 0.58),
			"col": col.lightened(0.25),
			"rad": randf_range(2.0, 4.2),
		})


func _spawn_float_text(pos: Vector2, text: String, col: Color) -> void:
	_float_texts.append({"pos": pos, "text": text, "col": col, "life": 1.15})


func _show_toast(msg: String, col: Color, duration: float = 3.0) -> void:
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_timer = duration


func _update_hud() -> void:
	var total_parts := _components.size()
	var placed := _installed.size()
	var total_pcbs := 0
	var fixed_pcbs := 0
	for c in _components:
		if c.has("pcb_puzzle"):
			total_pcbs += 1
			if bool(_repaired.get(str(c["id"]), false)):
				fixed_pcbs += 1
	_progress_lbl.text = "Parts: %d/%d   •   PCBs Repaired: %d/%d" % [placed, total_parts, fixed_pcbs, total_pcbs]
	_timer_lbl.text = "Time %s" % _format_time(_elapsed)
	_credits_lbl.text = "⚡ %d" % GameState.credits


func _format_time(sec: float) -> String:
	var s := int(sec)
	return "%02d:%02d" % [s / 60, s % 60]


func _process(delta: float) -> void:
	_anim_time += delta
	if not _powered_on and not _pcb_modal.visible and not _victory_overlay.visible:
		_elapsed += delta
		_timer_lbl.text = "Time %s" % _format_time(_elapsed)

	if _shake_amp > 0.05:
		_shake_amp = lerpf(_shake_amp, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	else:
		_shake_amp = 0.0

	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_lbl.text = ""

	if _powered_on:
		_fan_spin += delta * 14.0
		if not _boot_finished:
			_boot_progress = minf(1.0, _boot_progress + delta * 0.48)
			if _boot_progress >= 1.0:
				_finish_boot_and_show_victory()

	# Update particles
	var alive_p: Array = []
	for p in _particles:
		p["life"] -= delta
		if p["life"] > 0.0:
			p["pos"] += p["vel"] * delta
			p["vel"] *= 0.92
			alive_p.append(p)
	_particles = alive_p

	var alive_t: Array = []
	for ft in _float_texts:
		ft["life"] -= delta
		if ft["life"] > 0.0:
			ft["pos"] += Vector2(0, -34.0 * delta)
			alive_t.append(ft)
	_float_texts = alive_t

	# Animate tray previews & bench canvas smoothly
	_bench_canvas.queue_redraw()
	for card in _tray_vbox.get_children():
		if card is PanelContainer and card.get_child_count() > 0:
			var hb := card.get_child(0)
			if hb.get_child_count() > 0:
				(hb.get_child(0) as Control).queue_redraw()


func _on_bench_draw() -> void:
	if _device.is_empty():
		return
	var font := ThemeDB.fallback_font
	var origin := _chassis_origin()

	# Draw physical device chassis
	ComponentRenderer.draw_chassis(_bench_canvas, _device, origin, _anim_time, _powered_on)

	var show_jig := GameState.has_upgrade("auto_orient_jig")

	# Draw layers 0 -> 1 -> 2 in clean depth order
	for layer_idx in range(3):
		# First draw empty bays on this layer (only if their prerequisites are met OR xray is on OR dragging that specific component)
		for c in _components:
			if int(c.get("layer", 0)) != layer_idx:
				continue
			var cid := str(c["id"])
			if bool(_installed.get(cid, false)):
				continue
			var can_place := _prereqs_met(c)
			if layer_idx > 0 and not can_place and not _xray_mode and _dragging_comp_id != cid:
				continue
			var bay_r: Rect2 = c["rect"]
			var world_bay := Rect2(origin + bay_r.position, bay_r.size)
			var is_hl := _drag_active and _dragging_comp_id == cid and world_bay.grow(36.0).has_point(_drag_pos)
			ComponentRenderer.draw_bay(
				_bench_canvas,
				font,
				c,
				origin,
				can_place,
				is_hl,
				_xray_mode,
				show_jig,
				_anim_time
			)

		# Next draw already-installed components on this layer
		for c in _components:
			if int(c.get("layer", 0)) != layer_idx:
				continue
			var cid := str(c["id"])
			if not bool(_installed.get(cid, false)):
				continue
			var bay_r: Rect2 = c["rect"]
			var world_center := origin + bay_r.position + bay_r.size * 0.5
			ComponentRenderer.draw_component(
				_bench_canvas,
				font,
				c,
				world_center,
				bay_r.size,
				0.0,
				false,
				c.has("pcb_puzzle"),
				_anim_time,
				_fan_spin,
				true
			)

	# Draw live animated boot screen over the assembled device when powered on!
	if _powered_on:
		ComponentRenderer.draw_boot_screen(_bench_canvas, font, _device, origin, _boot_progress, _anim_time)

	# Draw currently dragged component floating smoothly under cursor
	if _drag_active and _dragging_comp_id != "":
		var dc := _get_comp(_dragging_comp_id)
		if not dc.is_empty():
			var dsz: Vector2 = dc["rect"].size
			var drot := float(_rotations.get(_dragging_comp_id, 0))
			var faulty := _needs_repair(dc)
			ComponentRenderer.draw_component(
				_bench_canvas,
				font,
				dc,
				_drag_pos,
				dsz,
				drot,
				faulty,
				dc.has("pcb_puzzle") and not faulty,
				_anim_time,
				0.0,
				false
			)
			# Crisp floating orientation helper pill right above dragged part
			var pill_txt := "FAULTY PCB — Drop on Microscope!" if faulty else ("ALIGNED (0°)" if int(drot) == 0 else "ROTATED %d°  [R / RMB]" % int(drot))
			var pill_col := UIThemeFactory.COL_DANGER if faulty else (UIThemeFactory.COL_SUCCESS if int(drot) == 0 else UIThemeFactory.COL_AMBER)
			var pr := Rect2(_drag_pos + Vector2(-95, -maxf(dsz.x, dsz.y) * 0.5 - 32.0), Vector2(190, 24))
			ComponentRenderer.draw_rounded_box(_bench_canvas, pr, Color(0.04, 0.07, 0.10, 0.92), pill_col, 6.0, 1.5)
			_bench_canvas.draw_string(font, Vector2(pr.position.x + 6, pr.position.y + 16), pill_txt, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 12, 11, pill_col.lightened(0.25))

	# Particles
	for p in _particles:
		_bench_canvas.draw_circle(p["pos"], float(p["rad"]) * clampf(float(p["life"]) * 2.0, 0.2, 1.0), p["col"])

	# Floating feedback texts
	for ft in _float_texts:
		var a := clampf(float(ft["life"]), 0.0, 1.0)
		var col: Color = ft["col"]
		_bench_canvas.draw_string(
			font,
			ft["pos"] + Vector2(-90, 0),
			str(ft["text"]),
			HORIZONTAL_ALIGNMENT_CENTER,
			180,
			16,
			col * Color(1, 1, 1, a)
		)
