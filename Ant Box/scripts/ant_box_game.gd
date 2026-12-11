extends Control
## Main playable Ant Box screen.
## Combines the interactive sunlit terrarium simulation, top colony telemetry bar,
## right-side Tamagotchi Ant Inspector + Giant Bug Challenger panel, and bottom
## Summon Ant / Drop Treats dock!

var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial
var _arena: AntBoxArena

# Top HUD labels
var _nectar_lbl: Label
var _alive_lbl: Label
var _lost_lbl: Label
var _wave_lbl: Label
var _mood_lbl: Label
var _speed_btn: Button
var _autowave_btn: Button

# Right Inspector UI
var _insp_name_lbl: Label
var _insp_mood_lbl: Label
var _insp_stats_lbl: Label
var _bar_hp: ProgressBar
var _bar_hunger: ProgressBar
var _bar_energy: ProgressBar
var _bar_fun: ProgressBar
var _pet_btn: Button
var _emergency_btn: Button
var _next_wave_btn: Button
var _log_lbl: Label
var _log_lines: Array[String] = []

# Bottom Dock buttons
var _summon_btns: Dictionary = {}
var _tool_btns: Dictionary = {}

# Banner overlay
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_sub: Label
var _banner_timer: float = 0.0

var _settings_modal: SettingsModal
var _guide_modal: FieldGuideModal

var _time: float = 0.0
var _ui_refresh_accum: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh: Shader = load("res://shaders/terrarium_backdrop.gdshader") as Shader
	if sh != null:
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = sh
		_bg_rect.material = _bg_mat
	add_child(_bg_rect)

	_build_layout()
	_build_banner()

	_settings_modal = SettingsModal.new()
	_settings_modal.colony_reset_requested.connect(_on_colony_reset)
	add_child(_settings_modal)

	_guide_modal = FieldGuideModal.new()
	add_child(_guide_modal)

	GameState.state_changed.connect(_refresh_hud)
	GameState.settings_changed.connect(_refresh_hud)

	call_deferred("_start_colony")


func _start_colony() -> void:
	_arena.setup_starting_colony()
	_append_log("Welcome to your Ant Box! Drop treats or release a giant bug!")
	_refresh_hud()


func _on_colony_reset() -> void:
	_arena.setup_starting_colony()
	_log_lines.clear()
	_append_log("Started a fresh Ant Box colony!")
	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE:
			if not _arena.bugs.is_empty():
				_arena.trigger_swarm_rally(_arena.bugs[0].pos)
			else:
				_arena.trigger_swarm_rally(_arena.size * 0.5)
		elif event.keycode == KEY_1:
			_set_tool(AntBoxArena.ToolMode.HAND)
		elif event.keycode == KEY_2:
			_set_tool(AntBoxArena.ToolMode.DROP_FLOWER)
		elif event.keycode == KEY_3:
			_set_tool(AntBoxArena.ToolMode.DROP_COOKIE)
		elif event.keycode == KEY_4:
			_set_tool(AntBoxArena.ToolMode.DROP_HONEY)
		elif event.keycode == KEY_5:
			_set_tool(AntBoxArena.ToolMode.DROP_BERRY)


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time += dt

	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _time)
		_bg_mat.set_shader_parameter("battle_tension", _arena.get_battle_tension())

	if _banner_timer > 0.0:
		_banner_timer -= dt
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
		elif _banner_timer < 0.6:
			_banner_panel.modulate.a = clampf(_banner_timer / 0.6, 0.0, 1.0)
		else:
			_banner_panel.modulate.a = 1.0

	_ui_refresh_accum += dt
	if _ui_refresh_accum >= 0.20:
		_ui_refresh_accum = 0.0
		_refresh_hud()


func _build_layout() -> void:
	var root_margin := MarginContainer.new()
	root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 10)
	root_margin.add_theme_constant_override("margin_right", 10)
	root_margin.add_theme_constant_override("margin_top", 8)
	root_margin.add_theme_constant_override("margin_bottom", 8)
	add_child(root_margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	root_margin.add_child(root_vb)

	# 1. TOP TELEMETRY BAR
	root_vb.add_child(_build_top_bar())

	# 2. MIDDLE ROW: Terrarium Arena + Right Tamagotchi/Bug Panel
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 10)
	root_vb.add_child(mid)

	_arena = AntBoxArena.new()
	_arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_arena.stats_updated.connect(_refresh_hud)
	_arena.ant_selected.connect(func(_a: AntEntity) -> void: _refresh_hud())
	_arena.banner_requested.connect(_show_banner)
	_arena.log_event.connect(_append_log)
	mid.add_child(_arena)

	mid.add_child(_build_right_panel())

	# 3. BOTTOM INTERACTIVE DOCK (Summon Ants + Drop Treats/Tools)
	root_vb.add_child(_build_bottom_dock())


func _build_top_bar() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_WOOD_DARK, UiThemeFactory.BORDER_BRASS, 12, 2, 6, 12, 6)
	)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	bar.add_child(hb)

	hb.add_child(UiThemeFactory.make_label("ANT BOX", 18, UiThemeFactory.ACCENT_HONEY, true))

	_nectar_lbl = _make_pill(hb, "Nectar: 120", UiThemeFactory.ACCENT_HONEY)
	_alive_lbl = _make_pill(hb, "Ants: 8", UiThemeFactory.ACCENT_MOSS)
	_lost_lbl = _make_pill(hb, "Lost: 0", UiThemeFactory.ACCENT_CORAL)
	_wave_lbl = _make_pill(hb, "Wave: 0", UiThemeFactory.ACCENT_SKY)

	_mood_lbl = UiThemeFactory.make_label("Colony: Happy", 12, UiThemeFactory.TEXT_WARM)
	_mood_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_mood_lbl)

	_speed_btn = Button.new()
	_speed_btn.text = "1x"
	_speed_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		if GameState.sim_speed < 1.2:
			GameState.sim_speed = 1.5
		elif GameState.sim_speed < 1.8:
			GameState.sim_speed = 2.0
		else:
			GameState.sim_speed = 1.0
		GameState.save_data()
		_refresh_hud()
	)
	hb.add_child(_speed_btn)

	_autowave_btn = Button.new()
	_autowave_btn.text = "Auto-Waves: OFF"
	_autowave_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.auto_waves = not GameState.auto_waves
		GameState.save_data()
		_refresh_hud()
	)
	hb.add_child(_autowave_btn)

	var guide_btn := Button.new()
	guide_btn.text = "Guide"
	UiThemeFactory.style_card_button(guide_btn, false, UiThemeFactory.ACCENT_MOSS, 12, 8, 10, 5)
	guide_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_guide_modal.open_modal()
	)
	hb.add_child(guide_btn)

	var set_btn := Button.new()
	set_btn.text = "Settings"
	UiThemeFactory.style_card_button(set_btn, false, UiThemeFactory.BORDER_BRASS, 12, 8, 10, 5)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	hb.add_child(set_btn)

	var menu_btn := Button.new()
	menu_btn.text = "Menu"
	UiThemeFactory.style_card_button(menu_btn, false, UiThemeFactory.BORDER_WOOD, 12, 8, 10, 5)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.save_data()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	hb.add_child(menu_btn)

	return bar


func _make_pill(parent: HBoxContainer, txt: String, col: Color) -> Label:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, col.darkened(0.25), 8, 1, 0, 9, 4)
	)
	var lbl := UiThemeFactory.make_label(txt, 13, col.lightened(0.18), true)
	pc.add_child(lbl)
	parent.add_child(pc)
	return lbl


func _build_right_panel() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(276.0, 0.0)
	col.add_theme_constant_override("separation", 8)

	# A. Tamagotchi Ant Inspector Card
	var insp := PanelContainer.new()
	insp.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_WOOD_PANEL, UiThemeFactory.BORDER_BRASS, 12, 2, 6, 12, 10)
	)
	col.add_child(insp)

	var iv := VBoxContainer.new()
	iv.add_theme_constant_override("separation", 5)
	insp.add_child(iv)

	iv.add_child(UiThemeFactory.make_label("TAMAGOTCHI ANT CARE", 11, UiThemeFactory.ACCENT_HONEY, true))
	_insp_name_lbl = UiThemeFactory.make_label("Click any ant to inspect!", 14, UiThemeFactory.TEXT_CREAM, true)
	iv.add_child(_insp_name_lbl)
	_insp_mood_lbl = UiThemeFactory.make_label("Tip: Watch thought bubbles & pet ants!", 11, UiThemeFactory.TEXT_WARM)
	_insp_mood_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	iv.add_child(_insp_mood_lbl)

	_bar_hp = _add_stat_bar(iv, "HP", Color("#5BD95E"))
	_bar_hunger = _add_stat_bar(iv, "Hunger", Color("#F09436"))
	_bar_energy = _add_stat_bar(iv, "Energy", Color("#5B9AF0"))
	_bar_fun = _add_stat_bar(iv, "Fun", Color("#F06C9B"))

	_insp_stats_lbl = UiThemeFactory.make_label("Kills: 0   |   Snacks: 0", 11, UiThemeFactory.TEXT_MUTED)
	iv.add_child(_insp_stats_lbl)

	_pet_btn = Button.new()
	_pet_btn.text = "Pet Selected Ant  <3"
	UiThemeFactory.style_primary_button(_pet_btn, UiThemeFactory.ACCENT_BLOSSOM, 12, 8, 10, 6)
	_pet_btn.pressed.connect(func() -> void:
		_arena.pet_selected_ant()
		_refresh_hud()
	)
	iv.add_child(_pet_btn)

	_emergency_btn = Button.new()
	_emergency_btn.text = "Queen's Emergency Egg (FREE Worker!)"
	UiThemeFactory.style_primary_button(_emergency_btn, UiThemeFactory.ACCENT_MOSS, 12, 8, 10, 7)
	_emergency_btn.visible = false
	_emergency_btn.pressed.connect(func() -> void:
		_arena.summon_ant("worker", true)
		_refresh_hud()
	)
	iv.add_child(_emergency_btn)

	# B. Giant Bug Challenger Card
	var bug_card := PanelContainer.new()
	bug_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_WOOD_PANEL, UiThemeFactory.ACCENT_CORAL.darkened(0.25), 12, 2, 6, 12, 10)
	)
	col.add_child(bug_card)

	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 6)
	bug_card.add_child(bv)

	bv.add_child(UiThemeFactory.make_label("RELEASE GIANT BUGS", 11, UiThemeFactory.ACCENT_CORAL, true))

	_next_wave_btn = Button.new()
	_next_wave_btn.text = "LAUNCH WAVE 1!"
	UiThemeFactory.style_primary_button(_next_wave_btn, UiThemeFactory.ACCENT_CORAL, 14, 9, 12, 8)
	_next_wave_btn.pressed.connect(func() -> void:
		_arena.launch_next_wave()
		_refresh_hud()
	)
	bv.add_child(_next_wave_btn)

	var bug_grid := GridContainer.new()
	bug_grid.columns = 2
	bug_grid.add_theme_constant_override("h_separation", 6)
	bug_grid.add_theme_constant_override("v_separation", 6)
	bv.add_child(bug_grid)

	for b in GameState.BUG_TYPES:
		var bid: String = String(b["id"])
		var btn := Button.new()
		btn.text = "%s (+%d)" % [String(b["short"]), int(b["reward"])]
		btn.tooltip_text = "%s — %s" % [String(b["name"]), String(b["desc"])]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeFactory.style_card_button(btn, false, b["accent"], 11, 7, 6, 5)
		btn.pressed.connect(func() -> void:
			_arena.spawn_bug(bid, 1.0 + float(GameState.current_wave) * 0.08)
			_refresh_hud()
		)
		bug_grid.add_child(btn)

	# C. Colony Activity Log
	var log_card := PanelContainer.new()
	log_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_WOOD_DARK, UiThemeFactory.BORDER_WOOD, 10, 1, 4, 10, 8)
	)
	col.add_child(log_card)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 4)
	log_card.add_child(lv)
	lv.add_child(UiThemeFactory.make_label("COLONY LOG", 10, UiThemeFactory.TEXT_MUTED, true))
	_log_lbl = UiThemeFactory.make_label("", 11, UiThemeFactory.TEXT_WARM)
	_log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(_log_lbl)

	return col


func _add_stat_bar(parent: VBoxContainer, label_txt: String, fill_col: Color) -> ProgressBar:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)

	var lbl := UiThemeFactory.make_label(label_txt, 11, UiThemeFactory.TEXT_WARM)
	lbl.custom_minimum_size = Vector2(48.0, 0.0)
	row.add_child(lbl)

	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = 100.0
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0.0, 12.0)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var styles := UiThemeFactory.make_bar_style(fill_col)
	pb.add_theme_stylebox_override("background", styles[0])
	pb.add_theme_stylebox_override("fill", styles[1])
	row.add_child(pb)
	return pb


func _build_bottom_dock() -> PanelContainer:
	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_WOOD_DARK, UiThemeFactory.BORDER_BRASS, 12, 2, 8, 12, 8)
	)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	dock.add_child(hb)

	# Left half: Summon Ants
	var summon_vb := VBoxContainer.new()
	summon_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summon_vb.add_theme_constant_override("separation", 4)
	hb.add_child(summon_vb)
	summon_vb.add_child(UiThemeFactory.make_label("SUMMON ANTS (Hatches from Ant Nest)", 11, UiThemeFactory.ACCENT_HONEY, true))

	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 6)
	summon_vb.add_child(s_row)

	for a in GameState.ANT_TYPES:
		var aid: String = String(a["id"])
		var btn := Button.new()
		btn.text = "%s\n%d Nectar" % [String(a["short"]), int(a["cost"])]
		btn.tooltip_text = "%s — %s" % [String(a["name"]), String(a["role"])]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiThemeFactory.style_card_button(btn, false, a["accent"], 12, 9, 6, 6)
		btn.pressed.connect(func() -> void:
			_arena.summon_ant(aid)
			_refresh_hud()
		)
		_summon_btns[aid] = btn
		s_row.add_child(btn)

	# Divider
	var vsep := VSeparator.new()
	hb.add_child(vsep)

	# Right half: Drop Treats & Interactive Tools
	var tool_vb := VBoxContainer.new()
	tool_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tool_vb.add_theme_constant_override("separation", 4)
	hb.add_child(tool_vb)
	tool_vb.add_child(UiThemeFactory.make_label("DROP TREATS & CARE TOOLS (Click/Drag in Box  •  Keys 1-5  •  Space = Swarm)", 11, UiThemeFactory.ACCENT_BLOSSOM, true))

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 6)
	tool_vb.add_child(t_row)

	var tools: Array[Dictionary] = [
		{"mode": AntBoxArena.ToolMode.HAND, "label": "Pet / Rally\n[1] Free", "tip": "Click an ant to Pet (<3) & inspect it, or click sand/bugs to Rally!", "col": UiThemeFactory.ACCENT_SKY},
		{"mode": AntBoxArena.ToolMode.DROP_FLOWER, "label": "Flower\n[2] 8 Nectar", "tip": "Drops a fragrant Wildflower! Cures Boredom & relaxes Tired ants.", "col": UiThemeFactory.ACCENT_BLOSSOM},
		{"mode": AntBoxArena.ToolMode.DROP_COOKIE, "label": "Snack\n[3] 6 Nectar", "tip": "Drops a Cookie Crumb snack! Fills Hungry ants & restores HP.", "col": Color("#E3A857")},
		{"mode": AntBoxArena.ToolMode.DROP_HONEY, "label": "Honey\n[4] 14 Nectar", "tip": "Drops sweet Honeycomb! Wakes Tired ants & grants Sugar Rush speed!", "col": UiThemeFactory.ACCENT_HONEY},
		{"mode": AntBoxArena.ToolMode.DROP_BERRY, "label": "Berry\n[5] 18 Nectar", "tip": "Drops a Juicy Berry! Big mid-battle healing & all-around care!", "col": UiThemeFactory.ACCENT_BERRY}
	]

	for td in tools:
		var mode_val: int = int(td["mode"])
		var btn := Button.new()
		btn.text = String(td["label"])
		btn.tooltip_text = String(td["tip"])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_set_tool(mode_val)
		)
		_tool_btns[mode_val] = {"btn": btn, "col": td["col"]}
		t_row.add_child(btn)

	return dock


func _build_banner() -> void:
	_banner_panel = PanelContainer.new()
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_top = 68.0
	_banner_panel.offset_left = -240.0
	_banner_panel.offset_right = 240.0
	_banner_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_WOOD_DARK, UiThemeFactory.ACCENT_HONEY, 14, 2, 14, 18, 10)
	)
	add_child(_banner_panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_panel.add_child(vb)

	_banner_title = UiThemeFactory.make_label("WAVE 1", 18, UiThemeFactory.ACCENT_HONEY, true)
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_banner_title)

	_banner_sub = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_CREAM)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_banner_sub)


func _show_banner(title_txt: String, sub_txt: String, tint: Color) -> void:
	_banner_title.text = title_txt
	_banner_title.add_theme_color_override("font_color", tint)
	_banner_sub.text = sub_txt
	_banner_panel.visible = true
	_banner_panel.modulate.a = 1.0
	_banner_timer = 3.2


func _set_tool(mode_val: int) -> void:
	_arena.tool_mode = mode_val
	_refresh_hud()


func _append_log(msg: String) -> void:
	_log_lines.append("• " + msg)
	if _log_lines.size() > 5:
		_log_lines.pop_front()
	if _log_lbl != null:
		_log_lbl.text = "\n".join(_log_lines)


func _refresh_hud() -> void:
	if _arena == null or _nectar_lbl == null:
		return

	var summary: Dictionary = _arena.get_colony_mood_summary()
	_nectar_lbl.text = "Nectar: %d" % GameState.nectar
	_alive_lbl.text = "Ants: %d" % int(summary["alive"])
	_lost_lbl.text = "Lost: %d" % GameState.total_ants_lost
	_wave_lbl.text = "Wave: %d" % GameState.current_wave

	var mood_parts: Array[String] = []
	mood_parts.append("Happy: %d" % int(summary["happy"]))
	if int(summary["hungry"]) > 0:
		mood_parts.append("Hungry: %d" % int(summary["hungry"]))
	if int(summary["tired"]) > 0:
		mood_parts.append("Tired: %d" % int(summary["tired"]))
	if int(summary["bored"]) > 0:
		mood_parts.append("Bored: %d" % int(summary["bored"]))
	if int(summary["bugs"]) > 0:
		mood_parts.append("INTRUDERS: %d!" % int(summary["bugs"]))
	_mood_lbl.text = "   |   ".join(mood_parts)

	var spd_txt: String = "%.1fx" % GameState.sim_speed if GameState.sim_speed == 1.5 else "%dx" % int(GameState.sim_speed)
	_speed_btn.text = spd_txt
	UiThemeFactory.style_card_button(_speed_btn, GameState.sim_speed > 1.05, UiThemeFactory.ACCENT_HONEY, 12, 8, 9, 5)

	if GameState.auto_waves:
		var cd_str: String = " (%ds)" % int(ceil(_arena.auto_wave_timer)) if _arena.bugs.is_empty() else " (LIVE)"
		_autowave_btn.text = "Auto-Waves: ON" + cd_str
	else:
		_autowave_btn.text = "Auto-Waves: OFF"
	UiThemeFactory.style_card_button(_autowave_btn, GameState.auto_waves, UiThemeFactory.ACCENT_CORAL, 12, 8, 9, 5)

	_next_wave_btn.text = "LAUNCH WAVE %d!" % (GameState.current_wave + 1)

	# Summon affordability state
	for a in GameState.ANT_TYPES:
		var aid: String = String(a["id"])
		var btn: Button = _summon_btns[aid]
		btn.disabled = GameState.nectar < int(a["cost"])

	# Active Tool styling
	for m_key in _tool_btns.keys():
		var info: Dictionary = _tool_btns[m_key]
		var btn: Button = info["btn"]
		var col: Color = info["col"]
		UiThemeFactory.style_card_button(btn, _arena.tool_mode == int(m_key), col, 11, 9, 6, 6)

	# Emergency Free Worker button when colony drops to 0 ants!
	_emergency_btn.visible = _arena.ants.is_empty()

	# Tamagotchi Ant Inspector
	var sel: AntEntity = _arena.get_selected_ant()
	if sel == null:
		_insp_name_lbl.text = "Click an Ant in the Box"
		_insp_mood_lbl.text = "Pet ants (<3), inspect their Hunger / Energy / Fun, or drop Flowers & Snacks!"
		_bar_hp.value = 0.0
		_bar_hunger.value = 0.0
		_bar_energy.value = 0.0
		_bar_fun.value = 0.0
		_insp_stats_lbl.text = "Active Bugs: %d  |  Defeated: %d" % [_arena.bugs.size(), GameState.total_bugs_defeated]
		_pet_btn.disabled = true
	else:
		var def: Dictionary = GameState.get_ant_def(sel.type_id)
		_insp_name_lbl.text = "%s  (%s)" % [sel.ant_name, String(def["short"])]
		_insp_mood_lbl.text = "Mood: %s" % sel.get_mood_label()
		_bar_hp.value = clampf((sel.hp / sel.max_hp) * 100.0, 0.0, 100.0)
		_bar_hunger.value = sel.hunger
		_bar_energy.value = sel.energy
		_bar_fun.value = sel.fun
		_insp_stats_lbl.text = "HP %d/%d  |  Kills: %d  |  Snacks: %d" % [int(ceil(sel.hp)), int(sel.max_hp), sel.kills, sel.snacks_eaten]
		_pet_btn.disabled = false
