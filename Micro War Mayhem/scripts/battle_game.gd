extends Control
## Main playable skirmish scene for Micro War Mayhem.
## Frames the interactive BattlefieldView between a sleek Company of Heroes style
## Victory Ticket / Sector Bar (top) and Reinforcement & Tactical Order Deck (bottom).

var _field: BattlefieldView
var _manual_paused: bool = false
var _fast_speed: bool = false

# Top HUD references
var _allied_tkt_lbl: Label
var _allied_tkt_bar: ProgressBar
var _axis_tkt_lbl: Label
var _axis_tkt_bar: ProgressBar
var _sector_pips: Array[PanelContainer] = []
var _sector_pip_styles: Array[StyleBoxFlat] = []
var _sector_pip_lbls: Array[Label] = []
var _req_lbl: Label
var _pop_lbl: Label
var _map_lbl: Label
var _speed_btn: Button
var _pause_btn: Button

# Bottom Command Deck references
var _recruit_btns: Array[Dictionary] = []
var _sel_title_lbl: Label
var _sel_detail_lbl: Label
var _atk_move_btn: Button
var _deploy_btn: Button
var _exit_bldg_btn: Button
var _toast_lbl: Label
var _toast_timer: float = 0.0

# Overlays & Modals
var _pause_overlay: Control
var _result_overlay: Control
var _res_title_lbl: Label
var _res_sub_lbl: Label
var _res_stats_lbl: Label
var _res_stars_lbl: Label
var _upgrades_modal: UpgradesModal
var _settings_modal: SettingsModal


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_field.engine.match_ended.connect(_on_match_ended)
	_field.selection_changed.connect(_on_selection_changed)
	_field.state_refreshed.connect(_refresh_hud)
	_refresh_hud()


func _sync_pause() -> void:
	var modal_open: bool = _upgrades_modal.visible or _settings_modal.visible or _pause_overlay.visible or _result_overlay.visible
	_field.engine.is_paused = _manual_paused or modal_open


func _process(delta: float) -> void:
	_sync_pause()
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_lbl.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _upgrades_modal.visible or _settings_modal.visible:
		return

	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return

		if _result_overlay.visible:
			if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
				SfxPlayer.play_order_confirm()
				_start_fresh_map()
				get_viewport().set_input_as_handled()
			elif k.keycode == KEY_U:
				SfxPlayer.play_ui_click()
				_upgrades_modal.open_modal()
				get_viewport().set_input_as_handled()
			return

		match k.keycode:
			KEY_ESCAPE, KEY_P:
				SfxPlayer.play_ui_click()
				_toggle_pause()
				get_viewport().set_input_as_handled()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
				if not _pause_overlay.visible:
					var idx: int = int(k.keycode) - int(KEY_1)
					if idx >= 0 and idx < UnitCatalog.UNIT_ORDER.size():
						_try_recruit(UnitCatalog.UNIT_ORDER[idx])
						get_viewport().set_input_as_handled()
			KEY_A:
				if not _pause_overlay.visible:
					_field.select_all_allied()
					get_viewport().set_input_as_handled()
			KEY_SPACE, KEY_H:
				if not _pause_overlay.visible:
					_field.command_stop_deploy()
					_show_toast("HOLD & DEPLOY MG!", UiThemeFactory.BRASS_GOLD)
					get_viewport().set_input_as_handled()
			KEY_F:
				if not _pause_overlay.visible and not _field.selected_unit_ids.is_empty():
					SfxPlayer.play_ui_click()
					_field.attack_move_armed = not _field.attack_move_armed
					_refresh_action_buttons()
					get_viewport().set_input_as_handled()
			KEY_E, KEY_U:
				if not _pause_overlay.visible:
					_field.command_ungarrison_selected()
					get_viewport().set_input_as_handled()
			KEY_R:
				if not _pause_overlay.visible:
					SfxPlayer.play_ui_click()
					_start_fresh_map()
					get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var vroot := VBoxContainer.new()
	vroot.set_anchors_preset(Control.PRESET_FULL_RECT)
	vroot.add_theme_constant_override("separation", 0)
	add_child(vroot)

	# =========================================================
	# TOP TACTICAL BAR (Tickets, 3 Sectors, Requisition, Map)
	# =========================================================
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.07, 0.095, 0.12, 0.98), UiThemeFactory.BORDER_SUBTLE, 0, 0, 8, 12, 6))
	vroot.add_child(top_panel)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 10)
	top_panel.add_child(thb)

	# Allied Victory Tickets
	var a_box := VBoxContainer.new()
	a_box.custom_minimum_size = Vector2(128.0, 0.0)
	a_box.add_theme_constant_override("separation", 2)
	thb.add_child(a_box)

	_allied_tkt_lbl = Label.new()
	_allied_tkt_lbl.text = "ALLIED: 200"
	_allied_tkt_lbl.add_theme_font_size_override("font_size", 11)
	_allied_tkt_lbl.add_theme_color_override("font_color", UiThemeFactory.ALLIED_BLUE)
	a_box.add_child(_allied_tkt_lbl)

	_allied_tkt_bar = ProgressBar.new()
	_allied_tkt_bar.custom_minimum_size = Vector2(0.0, 8.0)
	_allied_tkt_bar.min_value = 0.0
	_allied_tkt_bar.max_value = 200.0
	UiThemeFactory.style_progress_bar(_allied_tkt_bar, UiThemeFactory.ALLIED_BLUE)
	a_box.add_child(_allied_tkt_bar)

	# 3 Live Sector Pips (N / C / S)
	var sec_row := HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 4)
	thb.add_child(sec_row)

	_sector_pips.clear()
	_sector_pip_styles.clear()
	_sector_pip_lbls.clear()
	var sec_tags: Array[String] = ["N", "C", "S"]
	for i in range(3):
		var pip := PanelContainer.new()
		pip.custom_minimum_size = Vector2(26.0, 26.0)
		var pst: StyleBoxFlat = UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_STRONG, 6, 1, 0, 2, 2)
		pip.add_theme_stylebox_override("panel", pst)
		sec_row.add_child(pip)
		var pl := Label.new()
		pl.text = sec_tags[i]
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pl.add_theme_font_size_override("font_size", 11)
		pl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		pip.add_child(pl)
		_sector_pips.append(pip)
		_sector_pip_styles.append(pst)
		_sector_pip_lbls.append(pl)

	# Axis Victory Tickets
	var x_box := VBoxContainer.new()
	x_box.custom_minimum_size = Vector2(128.0, 0.0)
	x_box.add_theme_constant_override("separation", 2)
	thb.add_child(x_box)

	_axis_tkt_lbl = Label.new()
	_axis_tkt_lbl.text = "ENEMY: 200"
	_axis_tkt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_axis_tkt_lbl.add_theme_font_size_override("font_size", 11)
	_axis_tkt_lbl.add_theme_color_override("font_color", UiThemeFactory.AXIS_RED)
	x_box.add_child(_axis_tkt_lbl)

	_axis_tkt_bar = ProgressBar.new()
	_axis_tkt_bar.custom_minimum_size = Vector2(0.0, 8.0)
	_axis_tkt_bar.min_value = 0.0
	_axis_tkt_bar.max_value = 200.0
	UiThemeFactory.style_progress_bar(_axis_tkt_bar, UiThemeFactory.AXIS_RED)
	x_box.add_child(_axis_tkt_bar)

	# Requisition & Pop Cap Pills
	var req_pill := PanelContainer.new()
	req_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#252010"), UiThemeFactory.BRASS_GOLD, 8, 1, 0, 10, 4))
	thb.add_child(req_pill)
	_req_lbl = Label.new()
	_req_lbl.text = "REQ: $175 (+8/s)"
	_req_lbl.add_theme_font_size_override("font_size", 12)
	_req_lbl.add_theme_color_override("font_color", UiThemeFactory.BRASS_GOLD)
	req_pill.add_child(_req_lbl)

	var pop_pill := PanelContainer.new()
	pop_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_SUBTLE, 8, 1, 0, 9, 4))
	thb.add_child(pop_pill)
	_pop_lbl = Label.new()
	_pop_lbl.text = "SQUAD: 4/22"
	_pop_lbl.add_theme_font_size_override("font_size", 11)
	_pop_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	pop_pill.add_child(_pop_lbl)

	var sp_mid := Control.new()
	sp_mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thb.add_child(sp_mid)

	_map_lbl = Label.new()
	_map_lbl.text = "NORMANDY #123456"
	_map_lbl.add_theme_font_size_override("font_size", 10)
	_map_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	thb.add_child(_map_lbl)

	var reroll_btn := Button.new()
	reroll_btn.text = "NEW MAP [R]"
	reroll_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(reroll_btn, 7, 9, 4, 11, UiThemeFactory.BRASS_GOLD, UiThemeFactory.BG_CARD)
	reroll_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_fresh_map()
	)
	thb.add_child(reroll_btn)

	_speed_btn = Button.new()
	_speed_btn.text = "1.0x"
	_speed_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_speed_btn, 7, 9, 4, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	_speed_btn.pressed.connect(_toggle_speed)
	thb.add_child(_speed_btn)

	_pause_btn = Button.new()
	_pause_btn.text = "PAUSE [P]"
	_pause_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_pause_btn, 7, 9, 4, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	_pause_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_pause()
	)
	thb.add_child(_pause_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(set_btn, 7, 9, 4, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
		_sync_pause()
	)
	thb.add_child(set_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(menu_btn, 7, 9, 4, 11, UiThemeFactory.AXIS_RED, Color("#261316"))
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu()
	)
	thb.add_child(menu_btn)

	# =========================================================
	# CENTER STAGE: STYLIZED BATTLEFIELD VIEW
	# =========================================================
	var field_wrap := Control.new()
	field_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	field_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vroot.add_child(field_wrap)

	_field = BattlefieldView.new()
	_field.set_anchors_preset(Control.PRESET_FULL_RECT)
	field_wrap.add_child(_field)

	# Non-blocking Toast Banner at top-center of battlefield
	_toast_lbl = Label.new()
	_toast_lbl.visible = false
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_left = -160.0
	_toast_lbl.offset_right = 160.0
	_toast_lbl.offset_top = 10.0
	_toast_lbl.offset_bottom = 36.0
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_lbl.add_theme_font_size_override("font_size", 13)
	_toast_lbl.add_theme_color_override("font_color", UiThemeFactory.BRASS_GOLD)
	_toast_lbl.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(Color(0.06, 0.08, 0.11, 0.90), UiThemeFactory.BRASS_GOLD, 8, 1, 6, 10, 4))
	field_wrap.add_child(_toast_lbl)

	# =========================================================
	# BOTTOM COMMAND DECK (Recruit [1–5] + Squad Inspector)
	# =========================================================
	var bot_panel := PanelContainer.new()
	bot_panel.custom_minimum_size = Vector2(0.0, 98.0)
	bot_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.07, 0.095, 0.12, 0.98), UiThemeFactory.BORDER_STRONG, 0, 1, 10, 12, 7))
	vroot.add_child(bot_panel)

	var bhb := HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 10)
	bot_panel.add_child(bhb)

	# Left: 5 Asymmetric Unit Reinforcement Cards [1]–[5]
	var rec_row := HBoxContainer.new()
	rec_row.add_theme_constant_override("separation", 6)
	bhb.add_child(rec_row)

	_recruit_btns.clear()
	for u_type in UnitCatalog.UNIT_ORDER:
		var spec: Dictionary = UnitCatalog.get_unit(u_type)
		var accent: Color = spec["accent"] as Color

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(118.0, 82.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = "[%s] %s\n$%d\n%s" % [str(spec["hotkey"]), str(spec["name"]), int(spec["cost"]), str(spec["tag"])]
		btn.tooltip_text = str(spec["desc"])
		UiThemeFactory.style_secondary_button(btn, 8, 6, 5, 11, accent, UiThemeFactory.BG_CARD)
		var cap_t: StringName = u_type
		btn.pressed.connect(func() -> void: _try_recruit(cap_t))
		rec_row.add_child(btn)
		_recruit_btns.append({"btn": btn, "type": u_type, "cost": int(spec["cost"]), "accent": accent})

	# Center: Selected Squad / Garrison Inspector + Quick Tactical Commands
	var sel_panel := PanelContainer.new()
	sel_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sel_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_SUBTLE, 9, 1, 0, 11, 7))
	bhb.add_child(sel_panel)

	var svb := VBoxContainer.new()
	svb.add_theme_constant_override("separation", 5)
	sel_panel.add_child(svb)

	var s_head := HBoxContainer.new()
	s_head.add_theme_constant_override("separation", 8)
	svb.add_child(s_head)

	_sel_title_lbl = Label.new()
	_sel_title_lbl.text = "NO SQUAD SELECTED — DRAG BOX OR PRESS [A]"
	_sel_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_title_lbl.clip_text = true
	_sel_title_lbl.add_theme_font_size_override("font_size", 12)
	_sel_title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	s_head.add_child(_sel_title_lbl)

	_sel_detail_lbl = Label.new()
	_sel_detail_lbl.text = "R-Click: Move / Cover Snap / Occupy Building / Attack"
	_sel_detail_lbl.clip_text = true
	_sel_detail_lbl.add_theme_font_size_override("font_size", 10)
	_sel_detail_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	svb.add_child(_sel_detail_lbl)

	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	svb.add_child(act_row)

	var all_btn := Button.new()
	all_btn.text = "ALL TROOPS [A]"
	all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(all_btn, 7, 8, 5, 11, UiThemeFactory.ALLIED_BLUE, UiThemeFactory.BG_CARD)
	all_btn.pressed.connect(func() -> void: _field.select_all_allied())
	act_row.add_child(all_btn)

	_deploy_btn = Button.new()
	_deploy_btn.text = "STOP / DEPLOY [SPC]"
	_deploy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deploy_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_deploy_btn, 7, 8, 5, 11, UiThemeFactory.BRASS_GOLD, UiThemeFactory.BG_CARD)
	_deploy_btn.pressed.connect(func() -> void:
		_field.command_stop_deploy()
		_show_toast("HOLD & DEPLOY MG!", UiThemeFactory.BRASS_GOLD)
	)
	act_row.add_child(_deploy_btn)

	_atk_move_btn = Button.new()
	_atk_move_btn.text = "ATK-MOVE [F]"
	_atk_move_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_atk_move_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_atk_move_btn, 7, 8, 5, 11, UiThemeFactory.BLAST_ORANGE, UiThemeFactory.BG_CARD)
	_atk_move_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_field.attack_move_armed = not _field.attack_move_armed
		_refresh_action_buttons()
	)
	act_row.add_child(_atk_move_btn)

	_exit_bldg_btn = Button.new()
	_exit_bldg_btn.text = "EXIT BLDG [E]"
	_exit_bldg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_exit_bldg_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_exit_bldg_btn, 7, 8, 5, 11, UiThemeFactory.COVER_GREEN, UiThemeFactory.BG_CARD)
	_exit_bldg_btn.pressed.connect(func() -> void: _field.command_ungarrison_selected())
	act_row.add_child(_exit_bldg_btn)

	# --- OVERLAYS & MODALS ---
	_build_pause_overlay()
	_build_result_overlay()

	_upgrades_modal = UpgradesModal.new()
	_upgrades_modal.closed.connect(_sync_pause)
	add_child(_upgrades_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_sync_pause)
	add_child(_settings_modal)


func _try_recruit(u_type: StringName) -> void:
	var res: Dictionary = _field.engine.recruit_unit(0, u_type)
	if not bool(res.get("ok", false)):
		SfxPlayer.play_error()
		_show_toast(str(res.get("reason", "CANNOT RECRUIT")), UiThemeFactory.AXIS_RED)


func _show_toast(msg: String, col: Color) -> void:
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_lbl.visible = true
	_toast_timer = 1.6


func _toggle_speed() -> void:
	SfxPlayer.play_ui_click()
	_fast_speed = not _fast_speed
	_field.engine.time_scale = 1.5 if _fast_speed else 1.0
	_speed_btn.text = "1.5x" if _fast_speed else "1.0x"
	UiThemeFactory.style_pill_toggle(_speed_btn, _fast_speed, UiThemeFactory.BRASS_GOLD, 11, 9, 4)


func _toggle_pause() -> void:
	if _result_overlay.visible:
		return
	_manual_paused = not _manual_paused
	_pause_overlay.visible = _manual_paused
	_sync_pause()


func _start_fresh_map() -> void:
	_manual_paused = false
	_pause_overlay.visible = false
	_result_overlay.visible = false
	_field.start_new_battle(0)
	_show_toast("NEW RANDOMIZED MAP DEPLOYED!", UiThemeFactory.BRASS_GOLD)


func _on_selection_changed(_ids: Array[int], _bid: int) -> void:
	_refresh_selection_panel()
	_refresh_action_buttons()


func _refresh_hud() -> void:
	var eng: BattleEngine = _field.engine
	if eng.map_data.is_empty():
		return

	_allied_tkt_bar.max_value = eng.max_tickets
	_axis_tkt_bar.max_value = eng.max_tickets
	_allied_tkt_bar.value = eng.tickets[0]
	_axis_tkt_bar.value = eng.tickets[1]
	_allied_tkt_lbl.text = "ALLIED: %d" % int(ceil(eng.tickets[0]))
	_axis_tkt_lbl.text = "ENEMY: %d" % int(ceil(eng.tickets[1]))

	var sectors: Array = eng.map_data["sectors"]
	for i in range(mini(3, sectors.size())):
		var owner: int = int(sectors[i]["owner"])
		var pst: StyleBoxFlat = _sector_pip_styles[i]
		if owner == 0:
			pst.bg_color = UiThemeFactory.ALLIED_BLUE
			pst.border_color = Color("#FFFFFF")
			_sector_pip_lbls[i].add_theme_color_override("font_color", UiThemeFactory.TEXT_DARK)
		elif owner == 1:
			pst.bg_color = UiThemeFactory.AXIS_RED
			pst.border_color = Color("#FFFFFF")
			_sector_pip_lbls[i].add_theme_color_override("font_color", Color("#FFFFFF"))
		else:
			pst.bg_color = UiThemeFactory.BG_MID
			pst.border_color = UiThemeFactory.BORDER_STRONG
			_sector_pip_lbls[i].add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)

	var inc: float = eng.get_income_rate(0)
	_req_lbl.text = "REQ: $%d (+%.1f/s)" % [int(floor(eng.req[0])), inc]
	var pop: int = eng.count_team_units(0)
	_pop_lbl.text = "SQUAD: %d/%d" % [pop, BattleEngine.MAX_UNITS_PER_TEAM]
	_map_lbl.text = "%s #%d" % [str(eng.map_data["biome"]["name"]), int(eng.map_data["seed"])]

	var at_cap: bool = pop >= BattleEngine.MAX_UNITS_PER_TEAM
	for rb in _recruit_btns:
		var btn: Button = rb["btn"] as Button
		btn.disabled = at_cap or eng.req[0] < float(rb["cost"]) - 0.01

	_refresh_selection_panel()


func _refresh_selection_panel() -> void:
	var eng: BattleEngine = _field.engine
	if _field.selected_building_id != -1:
		var b: Dictionary = eng.find_building_by_id(_field.selected_building_id)
		if not b.is_empty():
			var occ: Array = b["occupants"]
			_sel_title_lbl.text = "OCCUPIED %s  (%d / %d TROOPS)" % [str(b["label"]), occ.size(), int(b["capacity"])]
			_sel_title_lbl.add_theme_color_override("font_color", UiThemeFactory.ALLIED_BLUE)
			_sel_detail_lbl.text = "Integrity: %d/%d HP  •  FORTIFIED COVER (-65%% bullet dmg, +22%% range)  •  Right-Click ground or press [E] to exit!" % [int(b["hp"]), int(b["max_hp"])]
			return

	var ids: Array[int] = _field.selected_unit_ids
	if ids.is_empty():
		_sel_title_lbl.text = "NO TROOPS SELECTED  —  L-DRAG BOX OR PRESS [A]"
		_sel_title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		_sel_detail_lbl.text = "Right-Click ground to Move • Hover Tank Traps/Wrecks for Cover Snap • Right-Click Buildings to Occupy!"
		return

	if ids.size() == 1:
		var u: Dictionary = eng.find_unit_by_id(ids[0])
		if not u.is_empty():
			var st_parts: Array[String] = []
			st_parts.append("HP %d/%d" % [int(ceil(float(u["hp"]))), int(u["max_hp"])])
			if bool(u["needs_setup"]):
				var st_i: int = int(u["setup_state"])
				st_parts.append("MG DEPLOYED (READY)" if st_i == 2 else ("DEPLOYING TRIPOD..." if st_i == 1 else "PACKED (STOP TO SHOOT)"))
			var cov: int = int(u["cover_level"])
			if cov >= 2:
				st_parts.append("HEAVY COVER")
			elif cov == 1:
				st_parts.append("LIGHT COVER")
			var sup: float = float(u["suppression"])
			if sup >= 80.0:
				st_parts.append("PINNED!")
			elif sup >= 40.0:
				st_parts.append("SUPPRESSED")
			_sel_title_lbl.text = "%s SELECTED" % str(u["name"])
			_sel_title_lbl.add_theme_color_override("font_color", u["accent"] as Color)
			_sel_detail_lbl.text = "  •  ".join(st_parts)
			return

	# Multi-unit squad summary
	var counts: Dictionary = {}
	var in_cov: int = 0
	var dep_mg: int = 0
	for uid in ids:
		var u2: Dictionary = eng.find_unit_by_id(uid)
		if u2.is_empty():
			continue
		var sh: String = str(u2["short"])
		counts[sh] = int(counts.get(sh, 0)) + 1
		if int(u2["cover_level"]) >= 1:
			in_cov += 1
		if bool(u2["needs_setup"]) and int(u2["setup_state"]) == 2:
			dep_mg += 1
	var comp: Array[String] = []
	for k in counts.keys():
		comp.append("%dx %s" % [int(counts[k]), str(k)])
	_sel_title_lbl.text = "SQUAD OF %d  (%s)" % [ids.size(), ", ".join(comp)]
	_sel_title_lbl.add_theme_color_override("font_color", UiThemeFactory.COVER_GREEN)
	_sel_detail_lbl.text = "In Cover: %d  •  Deployed MGs: %d  •  Right-Click ground/cover/building or press [Space] to deploy MGs" % [in_cov, dep_mg]


func _refresh_action_buttons() -> void:
	var has_units: bool = not _field.selected_unit_ids.is_empty()
	_deploy_btn.disabled = not has_units
	_atk_move_btn.disabled = not has_units
	UiThemeFactory.style_pill_toggle(_atk_move_btn, _field.attack_move_armed, UiThemeFactory.BLAST_ORANGE, 11, 8, 5)


func _on_match_ended(summary: Dictionary) -> void:
	var vic: bool = bool(summary["victory"])
	if vic:
		SfxPlayer.play_victory()
		_res_title_lbl.text = "VICTORY!  BATTLEFIELD SECURED"
		_res_title_lbl.add_theme_color_override("font_color", UiThemeFactory.BRASS_GOLD)
	else:
		SfxPlayer.play_defeat()
		_res_title_lbl.text = "DEFEAT  •  LINE OVERRUN"
		_res_title_lbl.add_theme_color_override("font_color", UiThemeFactory.AXIS_RED)

	_res_sub_lbl.text = "%s  •  %s (#%d)" % [str(summary["reason"]), str(summary["biome_name"]), int(summary["seed"])]
	var dur: float = float(summary["duration"])
	var mins: int = int(dur) / 60
	var secs: int = int(dur) % 60
	_res_stats_lbl.text = "Battle Duration: %02d:%02d\nEnemies Neutralized: %d   •   Allied Losses: %d\nBuildings Occupied: %d   •   Buildings Collapsed: %d\nGrenadier AOE Hits: %d" % [
		mins,
		secs,
		int(summary["player_ko"]),
		int(summary["player_losses"]),
		int(summary["buildings_occupied"]),
		int(summary["buildings_destroyed"]),
		int(summary["grenade_hits"]),
	]
	_res_stars_lbl.text = "+★ %d COMMAND STARS EARNED  (Total: ★ %d)" % [int(summary["stars_award"]), GameState.command_stars]
	_result_overlay.visible = true
	_sync_pause()


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_pause_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.05, 0.78)
	_pause_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BRASS_GOLD, 12, 2, 22, 24, 20))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var t := Label.new()
	t.text = "TACTICAL PAUSE"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 21)
	t.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vb.add_child(t)

	var resume := Button.new()
	resume.text = "RESUME BATTLE [P]"
	resume.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_primary_button(resume, 8, 14, 9, 14, UiThemeFactory.BRASS_GOLD, true)
	resume.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_pause()
	)
	vb.add_child(resume)

	var reroll := Button.new()
	reroll.text = "DEPLOY NEW RANDOM MAP [R]"
	reroll.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(reroll, 8, 14, 8, 13, UiThemeFactory.ALLIED_BLUE, UiThemeFactory.BG_CARD)
	reroll.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_fresh_map()
	)
	vb.add_child(reroll)

	var upg := Button.new()
	upg.text = "HQ ARMORY UPGRADES"
	upg.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(upg, 8, 14, 8, 13, UiThemeFactory.BRASS_GOLD, UiThemeFactory.BG_CARD)
	upg.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_upgrades_modal.open_modal()
	)
	vb.add_child(upg)

	var menu := Button.new()
	menu.text = "RETURN TO MAIN MENU"
	menu.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(menu, 8, 14, 8, 13, UiThemeFactory.AXIS_RED, Color("#261316"))
	menu.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu()
	)
	vb.add_child(menu)


func _build_result_overlay() -> void:
	_result_overlay = Control.new()
	_result_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.visible = false
	_result_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_result_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.04, 0.84)
	_result_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_DARK, UiThemeFactory.BRASS_GOLD, 14, 2, 26, 26, 22))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	_res_title_lbl = Label.new()
	_res_title_lbl.text = "VICTORY!"
	_res_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_title_lbl.add_theme_font_size_override("font_size", 28)
	_res_title_lbl.add_theme_color_override("font_color", UiThemeFactory.BRASS_GOLD)
	vb.add_child(_res_title_lbl)

	_res_sub_lbl = Label.new()
	_res_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_sub_lbl.add_theme_font_size_override("font_size", 12)
	_res_sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	vb.add_child(_res_sub_lbl)

	var stat_box := PanelContainer.new()
	stat_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 9, 1, 0, 14, 12))
	vb.add_child(stat_box)

	_res_stats_lbl = Label.new()
	_res_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_stats_lbl.add_theme_font_size_override("font_size", 13)
	_res_stats_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	stat_box.add_child(_res_stats_lbl)

	var star_box := PanelContainer.new()
	star_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#292211"), UiThemeFactory.BRASS_GOLD, 9, 1, 0, 12, 8))
	vb.add_child(star_box)

	_res_stars_lbl = Label.new()
	_res_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_res_stars_lbl.add_theme_font_size_override("font_size", 14)
	_res_stars_lbl.add_theme_color_override("font_color", UiThemeFactory.BRASS_GOLD)
	star_box.add_child(_res_stars_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	var next_btn := Button.new()
	next_btn.text = "NEXT RANDOM BATTLE  ▶  [ENTER]"
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_btn.custom_minimum_size = Vector2(0.0, 44.0)
	next_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_primary_button(next_btn, 9, 16, 10, 14, UiThemeFactory.BRASS_GOLD, true)
	next_btn.pressed.connect(func() -> void:
		SfxPlayer.play_order_confirm()
		_start_fresh_map()
	)
	btn_row.add_child(next_btn)

	var upg_btn := Button.new()
	upg_btn.text = "HQ ARMORY [U]"
	upg_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(upg_btn, 9, 14, 10, 13, UiThemeFactory.ALLIED_BLUE, UiThemeFactory.BG_PANEL)
	upg_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_upgrades_modal.open_modal()
	)
	btn_row.add_child(upg_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(menu_btn, 9, 14, 10, 13, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_PANEL)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu()
	)
	btn_row.add_child(menu_btn)
