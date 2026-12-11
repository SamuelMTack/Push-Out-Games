extends Control
## Main Battle Scene Controller for Click Battler.
## Hosts BattleArena + sleek non-intrusive HUD (Villain HP, Hero HP, Counter Overdrive Bar,
## Live Hero Opacity mini-slider, Combo Counter, Score/Accuracy/Rank, Between-Wave Perk Picker,
## Pause & Game Over overlays, Settings Modal, Enemy Image Studio Modal, and direct
## drag-and-drop mid-battle Villain image hot-swapping!).

const PERK_POOL: Array[Dictionary] = [
	{"id": "blade_edge", "name": "CRIMSON EDGE", "tag": "ATTACK", "desc": "+22% Attack & Counter base damage.", "col": "#FF4D6D"},
	{"id": "riposte_master", "name": "RIPOSTE MASTERY", "tag": "COUNTER", "desc": "+32% Counter Riposte burst damage.", "col": "#FFD54F"},
	{"id": "chrono_focus", "name": "CHRONO REFLEX", "tag": "TIMING", "desc": "+24ms wider Osu! Perfect & Great windows.", "col": "#38E8FF"},
	{"id": "vamp_counter", "name": "VAMPIRIC COUNTER", "tag": "SUSTAIN", "desc": "Heal +10 HP every time you land a Counter spot.", "col": "#4AE8A0"},
	{"id": "overdrive_core", "name": "OVERDRIVE CORE", "tag": "GAUGE", "desc": "+30% faster Counter Overdrive gauge charge.", "col": "#B87AFF"},
	{"id": "aegis_plate", "name": "AEGIS PLATING", "tag": "DEFENSE", "desc": "+25 Max HP, heal +35 HP, and -14% damage taken.", "col": "#5EC8FF"},
	{"id": "field_medic", "name": "PHOENIX TONIC", "tag": "HEAL", "desc": "Instantly restore 45% of your Maximum HP.", "col": "#52F2B0"},
]

var _arena: BattleArena

# Top HUD
var _wave_lbl: Label
var _score_lbl: Label
var _acc_lbl: Label
var _rank_lbl: Label
var _villain_name_lbl: Label
var _villain_title_lbl: Label
var _villain_hp_bar: ProgressBar
var _villain_hp_val: Label

# Combo Callout
var _combo_box: VBoxContainer
var _combo_num_lbl: Label
var _combo_sub_lbl: Label
var _combo_scale_punch: float = 0.0
var _last_combo: int = 0

# Bottom HUD
var _hero_hp_bar: ProgressBar
var _hero_hp_val: Label
var _counter_bar: ProgressBar
var _counter_val: Label
var _quick_op_slider: HSlider
var _quick_op_lbl: Label
var _syncing_op: bool = false

# Toast notification (for live drag & drop image swap!)
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_timer: float = 0.0

# Overlays & Modals
var _perk_overlay: Control
var _perk_subtitle: Label
var _perk_cards_box: HBoxContainer
var _pause_overlay: Control
var _gameover_overlay: Control
var _go_summary_lbl: Label
var _go_rank_lbl: Label

var _enemy_modal: EnemyCustomizerModal
var _settings_modal: SettingsModal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_arena = BattleArena.new()
	_arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_arena.state_updated.connect(_on_arena_state_updated)
	_arena.villain_defeated.connect(_on_villain_defeated)
	_arena.hero_defeated.connect(_on_hero_defeated)
	add_child(_arena)

	_build_hud()
	_build_perk_overlay()
	_build_pause_overlay()
	_build_gameover_overlay()

	_enemy_modal = EnemyCustomizerModal.new()
	_enemy_modal.closed.connect(_on_modal_closed)
	_enemy_modal.fight_villain_requested.connect(_on_fight_villain_requested)
	add_child(_enemy_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_on_modal_closed)
	add_child(_settings_modal)

	GameState.settings_changed.connect(_sync_quick_opacity_slider)
	if get_window() != null and not get_window().files_dropped.is_connected(_on_window_files_dropped):
		get_window().files_dropped.connect(_on_window_files_dropped)

	_sync_quick_opacity_slider()
	_arena.start_new_run()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	if _combo_scale_punch > 0.0:
		_combo_scale_punch = maxf(0.0, _combo_scale_punch - dt * 6.5)
		var sc: float = 1.0 + _combo_scale_punch * 0.28
		if _combo_box != null:
			_combo_box.scale = Vector2(sc, sc)
	if _toast_timer > 0.0:
		_toast_timer -= dt
		if _toast_panel != null:
			_toast_panel.visible = true
			_toast_panel.modulate.a = clampf(_toast_timer * 2.0, 0.0, 1.0)
			if _toast_timer <= 0.0:
				_toast_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		# Osu! Z / X keyboard tap triggers hit at cursor!
		if (k.keycode == KEY_Z or k.keycode == KEY_X) and _is_combat_unobstructed():
			_arena.trigger_key_hit()
			get_viewport().set_input_as_handled()
			return
		if k.keycode == KEY_ESCAPE:
			if _enemy_modal.visible or _settings_modal.visible:
				return
			if _perk_overlay.visible or _gameover_overlay.visible:
				return
			_toggle_pause()
			get_viewport().set_input_as_handled()


func _is_combat_unobstructed() -> bool:
	return (
		not _enemy_modal.visible
		and not _settings_modal.visible
		and not _perk_overlay.visible
		and not _pause_overlay.visible
		and not _gameover_overlay.visible
	)


func _build_hud() -> void:
	var hud_root := MarginContainer.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_theme_constant_override("margin_left", 16)
	hud_root.add_theme_constant_override("margin_right", 16)
	hud_root.add_theme_constant_override("margin_top", 12)
	hud_root.add_theme_constant_override("margin_bottom", 12)
	add_child(hud_root)

	var main_vb := VBoxContainer.new()
	main_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(main_vb)

	# ---- TOP BAR ----
	var top_bar := HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 12)
	main_vb.add_child(top_bar)

	# Left Score / Wave / Accuracy Card
	var score_panel := PanelContainer.new()
	score_panel.custom_minimum_size = Vector2(280.0, 0.0)
	score_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 12, 1, 8, 14, 8))
	top_bar.add_child(score_panel)

	var sc_hb := HBoxContainer.new()
	sc_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_hb.add_theme_constant_override("separation", 12)
	score_panel.add_child(sc_hb)

	var sc_vb := VBoxContainer.new()
	sc_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_vb.add_theme_constant_override("separation", 1)
	sc_hb.add_child(sc_vb)

	_wave_lbl = UiThemeFactory.make_label("WAVE 1", 11, UiThemeFactory.ACCENT_COUNTER)
	sc_vb.add_child(_wave_lbl)
	_score_lbl = UiThemeFactory.make_label("0", 20, UiThemeFactory.TEXT_PRIMARY, true)
	sc_vb.add_child(_score_lbl)
	_acc_lbl = UiThemeFactory.make_label("ACC 100.0%", 11, UiThemeFactory.TEXT_MUTED)
	sc_vb.add_child(_acc_lbl)

	_rank_lbl = UiThemeFactory.make_label("SS", 28, UiThemeFactory.ACCENT_COUNTER, true)
	_rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sc_hb.add_child(_rank_lbl)

	# Center Villain Nameplate & HP Bar
	var v_panel := PanelContainer.new()
	v_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 12, 1, 10, 16, 8))
	top_bar.add_child(v_panel)

	var v_vb := VBoxContainer.new()
	v_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v_vb.add_theme_constant_override("separation", 4)
	v_panel.add_child(v_vb)

	var v_head := HBoxContainer.new()
	v_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v_vb.add_child(v_head)

	_villain_name_lbl = UiThemeFactory.make_label("KUROGANE RONIN", 16, UiThemeFactory.TEXT_PRIMARY, true)
	_villain_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v_head.add_child(_villain_name_lbl)

	_villain_title_lbl = UiThemeFactory.make_label("Cyber-Oni Blademaster", 11, UiThemeFactory.ACCENT_ATTACK)
	v_head.add_child(_villain_title_lbl)

	var v_bar_row := HBoxContainer.new()
	v_bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v_bar_row.add_theme_constant_override("separation", 8)
	v_vb.add_child(v_bar_row)

	_villain_hp_bar = ProgressBar.new()
	_villain_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_villain_hp_bar.custom_minimum_size = Vector2(0.0, 18.0)
	_villain_hp_bar.show_percentage = false
	_villain_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_villain_hp_bar.add_theme_stylebox_override("background", UiThemeFactory.make_bar_bg())
	_villain_hp_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_bar_fill(UiThemeFactory.ACCENT_ATTACK))
	v_bar_row.add_child(_villain_hp_bar)

	_villain_hp_val = UiThemeFactory.make_label("240 / 240", 12, UiThemeFactory.TEXT_SECONDARY)
	_villain_hp_val.custom_minimum_size = Vector2(78.0, 0.0)
	_villain_hp_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v_bar_row.add_child(_villain_hp_val)

	# Right Action Buttons (including prominent ENEMY IMAGE hot-swap!)
	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 6)
	btn_hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_bar.add_child(btn_hb)

	var enemy_btn := Button.new()
	enemy_btn.text = "ENEMY IMAGE"
	enemy_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_primary_button(enemy_btn, 9, 12, 7, 12, UiThemeFactory.ACCENT_COUNTER, true)
	enemy_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_arena.is_paused = true
		_enemy_modal.open_modal(_arena.current_villain_idx, true)
	)
	btn_hb.add_child(enemy_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(set_btn, 9, 10, 7, 11)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_arena.is_paused = true
		_settings_modal.open_modal()
	)
	btn_hb.add_child(set_btn)

	var pause_btn := Button.new()
	pause_btn.text = "PAUSE"
	pause_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(pause_btn, 9, 10, 7, 11)
	pause_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_pause()
	)
	btn_hb.add_child(pause_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(menu_btn, 9, 10, 7, 11)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_hb.add_child(menu_btn)

	# ---- MIDDLE EXPANDER (holds floating Combo Counter + Toast) ----
	var mid_area := Control.new()
	mid_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vb.add_child(mid_area)

	_combo_box = VBoxContainer.new()
	_combo_box.position = Vector2(14.0, 26.0)
	_combo_box.pivot_offset = Vector2(60.0, 32.0)
	_combo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_box.visible = false
	_combo_box.add_theme_constant_override("separation", -4)
	mid_area.add_child(_combo_box)

	_combo_num_lbl = UiThemeFactory.make_label("0x", 42, UiThemeFactory.ACCENT_COUNTER, true)
	_combo_box.add_child(_combo_num_lbl)
	_combo_sub_lbl = UiThemeFactory.make_label("COMBO", 12, UiThemeFactory.TEXT_SECONDARY, true)
	_combo_box.add_child(_combo_sub_lbl)

	# Live Drag-and-Drop Toast Banner
	var toast_center := CenterContainer.new()
	toast_center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	toast_center.offset_top = 12.0
	toast_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_area.add_child(toast_center)

	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.05, 0.14, 0.12, 0.94), UiThemeFactory.ACCENT_MINT, 10, 1, 10, 18, 8))
	toast_center.add_child(_toast_panel)
	_toast_lbl = UiThemeFactory.make_label("", 13, UiThemeFactory.ACCENT_MINT, true)
	_toast_panel.add_child(_toast_lbl)

	# ---- BOTTOM BAR (Live Hero Opacity | Hero HP + Counter Overdrive | Combat Legend) ----
	var bot_bar := HBoxContainer.new()
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_bar.add_theme_constant_override("separation", 12)
	main_vb.add_child(bot_bar)

	# Left: Quick Foreground Hero Opacity Slider
	var op_panel := PanelContainer.new()
	op_panel.custom_minimum_size = Vector2(215.0, 0.0)
	op_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 11, 1, 6, 12, 7))
	bot_bar.add_child(op_panel)

	var op_vb := VBoxContainer.new()
	op_vb.add_theme_constant_override("separation", 3)
	op_panel.add_child(op_vb)

	var op_top := HBoxContainer.new()
	op_vb.add_child(op_top)
	var op_t := UiThemeFactory.make_label("HERO OPACITY", 10, UiThemeFactory.ACCENT_BLOCK)
	op_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	op_top.add_child(op_t)
	_quick_op_lbl = UiThemeFactory.make_label("48%", 10, UiThemeFactory.TEXT_PRIMARY)
	op_top.add_child(_quick_op_lbl)

	_quick_op_slider = HSlider.new()
	_quick_op_slider.min_value = 0.18
	_quick_op_slider.max_value = 0.90
	_quick_op_slider.step = 0.02
	_quick_op_slider.value_changed.connect(func(v: float) -> void:
		_quick_op_lbl.text = "%d%%" % int(round(v * 100.0))
		if not _syncing_op:
			GameState.set_hero_opacity(v)
	)
	op_vb.add_child(_quick_op_slider)

	# Center: Hero HP & Counter Overdrive Meter
	var hero_panel := PanelContainer.new()
	hero_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 12, 1, 8, 16, 8))
	bot_bar.add_child(hero_panel)

	var h_vb := VBoxContainer.new()
	h_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_vb.add_theme_constant_override("separation", 5)
	hero_panel.add_child(h_vb)

	var hp_row := HBoxContainer.new()
	hp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_theme_constant_override("separation", 8)
	h_vb.add_child(hp_row)
	var hp_tag := UiThemeFactory.make_label("HERO HP", 11, UiThemeFactory.ACCENT_MINT)
	hp_tag.custom_minimum_size = Vector2(72.0, 0.0)
	hp_row.add_child(hp_tag)

	_hero_hp_bar = ProgressBar.new()
	_hero_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_hp_bar.custom_minimum_size = Vector2(0.0, 15.0)
	_hero_hp_bar.show_percentage = false
	_hero_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_hp_bar.add_theme_stylebox_override("background", UiThemeFactory.make_bar_bg())
	_hero_hp_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_bar_fill(UiThemeFactory.ACCENT_MINT))
	hp_row.add_child(_hero_hp_bar)

	_hero_hp_val = UiThemeFactory.make_label("120 / 120", 11, UiThemeFactory.TEXT_PRIMARY)
	_hero_hp_val.custom_minimum_size = Vector2(74.0, 0.0)
	_hero_hp_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hp_row.add_child(_hero_hp_val)

	var ctr_row := HBoxContainer.new()
	ctr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctr_row.add_theme_constant_override("separation", 8)
	h_vb.add_child(ctr_row)
	var ctr_tag := UiThemeFactory.make_label("COUNTER", 11, UiThemeFactory.ACCENT_COUNTER)
	ctr_tag.custom_minimum_size = Vector2(72.0, 0.0)
	ctr_row.add_child(ctr_tag)

	_counter_bar = ProgressBar.new()
	_counter_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_counter_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_counter_bar.max_value = 100.0
	_counter_bar.show_percentage = false
	_counter_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_counter_bar.add_theme_stylebox_override("background", UiThemeFactory.make_bar_bg())
	_counter_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_bar_fill(UiThemeFactory.ACCENT_COUNTER))
	ctr_row.add_child(_counter_bar)

	_counter_val = UiThemeFactory.make_label("0%", 11, UiThemeFactory.ACCENT_COUNTER)
	_counter_val.custom_minimum_size = Vector2(74.0, 0.0)
	_counter_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ctr_row.add_child(_counter_val)

	# Right: Compact Spot Legend Card
	var leg_panel := PanelContainer.new()
	leg_panel.custom_minimum_size = Vector2(280.0, 0.0)
	leg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leg_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 11, 1, 6, 12, 7))
	bot_bar.add_child(leg_panel)

	var leg_vb := VBoxContainer.new()
	leg_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	leg_vb.add_theme_constant_override("separation", 2)
	leg_panel.add_child(leg_vb)

	var row1 := HBoxContainer.new()
	row1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row1.add_theme_constant_override("separation", 10)
	leg_vb.add_child(row1)
	row1.add_child(UiThemeFactory.make_label("● ATK Strike", 11, UiThemeFactory.ACCENT_ATTACK))
	row1.add_child(UiThemeFactory.make_label("● BLK Parry", 11, UiThemeFactory.ACCENT_BLOCK))
	row1.add_child(UiThemeFactory.make_label("★ CTR Burst", 11, UiThemeFactory.ACCENT_COUNTER))

	leg_vb.add_child(UiThemeFactory.make_label("Click / Z / X on ring lock • Drop image to swap Villain", 10, UiThemeFactory.TEXT_MUTED))


func _build_perk_overlay() -> void:
	_perk_overlay = Control.new()
	_perk_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_perk_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_perk_overlay.visible = false
	add_child(_perk_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.012, 0.018, 0.044, 0.84)
	_perk_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_perk_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(780.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_GOLD, 18, 2, 30, 26, 22))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var hdr := UiThemeFactory.make_label("VILLAIN DEFEATED!", 28, UiThemeFactory.ACCENT_COUNTER, true)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	_perk_subtitle = UiThemeFactory.make_label("Choose 1 Battle Upgrade before the next Random Villain arrives:", 13, UiThemeFactory.TEXT_SECONDARY)
	_perk_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_perk_subtitle)

	_perk_cards_box = HBoxContainer.new()
	_perk_cards_box.add_theme_constant_override("separation", 14)
	vb.add_child(_perk_cards_box)


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.012, 0.016, 0.04, 0.78)
	_pause_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 2, 28, 26, 22))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr := UiThemeFactory.make_label("PAUSED", 26, UiThemeFactory.ACCENT_BLOCK, true)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	var res_btn := Button.new()
	res_btn.text = "RESUME DUEL"
	UiThemeFactory.style_primary_button(res_btn, 10, 16, 10, 14, UiThemeFactory.ACCENT_BLOCK, true)
	res_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_pause()
	)
	vb.add_child(res_btn)

	var img_btn := Button.new()
	img_btn.text = "CHANGE ENEMY IMAGE"
	UiThemeFactory.style_primary_button(img_btn, 10, 16, 9, 13, UiThemeFactory.ACCENT_COUNTER, true)
	img_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_pause_overlay.visible = false
		_enemy_modal.open_modal(_arena.current_villain_idx, true)
	)
	vb.add_child(img_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(set_btn, 10, 16, 9, 13)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_pause_overlay.visible = false
		_settings_modal.open_modal()
	)
	vb.add_child(set_btn)

	var rest_btn := Button.new()
	rest_btn.text = "RESTART RUN"
	UiThemeFactory.style_secondary_button(rest_btn, 10, 16, 9, 13, UiThemeFactory.ACCENT_ATTACK)
	rest_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_pause_overlay.visible = false
		_arena.start_new_run()
	)
	vb.add_child(rest_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	UiThemeFactory.style_secondary_button(menu_btn, 10, 16, 9, 13)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	vb.add_child(menu_btn)


func _build_gameover_overlay() -> void:
	_gameover_overlay = Control.new()
	_gameover_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_gameover_overlay.visible = false
	add_child(_gameover_overlay)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.008, 0.02, 0.86)
	_gameover_overlay.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gameover_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.ACCENT_CRIMSON, 18, 2, 32, 28, 24))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var hdr := UiThemeFactory.make_label("DEFEATED", 32, UiThemeFactory.ACCENT_ATTACK, true)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hdr)

	_go_rank_lbl = UiThemeFactory.make_label("RANK S", 46, UiThemeFactory.ACCENT_COUNTER, true)
	_go_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_go_rank_lbl)

	_go_summary_lbl = UiThemeFactory.make_label("", 14, UiThemeFactory.TEXT_SECONDARY)
	_go_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_go_summary_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	var retry_btn := Button.new()
	retry_btn.text = "FIGHT AGAIN"
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(retry_btn, 10, 14, 10, 14, UiThemeFactory.ACCENT_ATTACK, false)
	retry_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gameover_overlay.visible = false
		_arena.start_new_run()
	)
	btn_row.add_child(retry_btn)

	var enemy_btn := Button.new()
	enemy_btn.text = "ENEMY STUDIO"
	enemy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(enemy_btn, 10, 14, 10, 13, UiThemeFactory.ACCENT_COUNTER, true)
	enemy_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_enemy_modal.open_modal(_arena.current_villain_idx, false)
	)
	btn_row.add_child(enemy_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	UiThemeFactory.style_secondary_button(menu_btn, 10, 14, 10, 13)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	btn_row.add_child(menu_btn)


func _on_arena_state_updated(info: Dictionary) -> void:
	_wave_lbl.text = "WAVE %d  •  %s" % [int(info["wave"]), GameState.DIFFICULTY_NAMES[GameState.difficulty].to_upper()]
	_score_lbl.text = NumberFormatter.format_int(int(info["score"]))
	_acc_lbl.text = "ACC %.1f%%" % float(info["accuracy"])
	var r_str: String = String(info["rank"])
	_rank_lbl.text = r_str
	_rank_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_COUNTER if (r_str == "SS" or r_str == "S") else UiThemeFactory.ACCENT_BLOCK)

	var v_name: String = String(info["villain_name"]).to_upper()
	if bool(info["villain_is_boss"]):
		v_name = "★ BOSS: " + v_name
	_villain_name_lbl.text = v_name
	_villain_title_lbl.text = String(info["villain_title"])
	_villain_title_lbl.add_theme_color_override("font_color", info["villain_color"] as Color)

	_villain_hp_bar.max_value = maxf(1.0, float(info["villain_max_hp"]))
	_villain_hp_bar.value = float(info["villain_hp"])
	_villain_hp_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_bar_fill(info["villain_color"] as Color))
	_villain_hp_val.text = "%d / %d" % [int(ceil(float(info["villain_hp"]))), int(round(float(info["villain_max_hp"])))]

	_hero_hp_bar.max_value = maxf(1.0, float(info["hero_max_hp"]))
	_hero_hp_bar.value = float(info["hero_hp"])
	var hp_ratio: float = float(info["hero_hp"]) / maxf(1.0, float(info["hero_max_hp"]))
	var hp_col: Color = UiThemeFactory.ACCENT_MINT if hp_ratio > 0.45 else (UiThemeFactory.ACCENT_COUNTER if hp_ratio > 0.25 else UiThemeFactory.ACCENT_CRIMSON)
	_hero_hp_bar.add_theme_stylebox_override("fill", UiThemeFactory.make_bar_fill(hp_col))
	_hero_hp_val.text = "%d / %d" % [int(ceil(float(info["hero_hp"]))), int(round(float(info["hero_max_hp"])))]

	var cg: float = float(info["counter_gauge"])
	_counter_bar.value = cg
	_counter_val.text = "READY!" if cg >= 99.0 else "%d%%" % int(round(cg))

	var cb: int = int(info["combo"])
	if cb >= 2:
		_combo_box.visible = true
		_combo_num_lbl.text = "%dx" % cb
		_combo_sub_lbl.text = "ON FIRE!" if cb >= 15 else "COMBO"
		if cb > _last_combo:
			_combo_scale_punch = 1.0
	else:
		_combo_box.visible = false
	_last_combo = cb


func _on_villain_defeated(villain_index: int, defeated_wave: int, stats: Dictionary) -> void:
	# Restore a small breather amount of HP automatically, then offer 3 Roguelite Perks!
	_arena.hero_hp = minf(_arena.hero_max_hp, _arena.hero_hp + 18.0)
	var vname: String = GameState.get_effective_villain_name(villain_index)
	_perk_subtitle.text = "You knocked out %s on Wave %d! (Score: %s  •  Acc: %.1f%%) — Pick 1 Upgrade:" % [
		vname, defeated_wave, NumberFormatter.format_int(int(stats["score"])), float(stats["accuracy"])
	]

	for ch in _perk_cards_box.get_children():
		ch.queue_free()

	var pool: Array[Dictionary] = PERK_POOL.duplicate()
	pool.shuffle()
	for i in range(mini(3, pool.size())):
		var pk: Dictionary = pool[i]
		var card_col := Color(String(pk["col"]))
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(215.0, 152.0)
		UiThemeFactory.style_secondary_button(btn, 14, 14, 14, 12, card_col, UiThemeFactory.BG_CARD)
		var pid: String = String(pk["id"])
		btn.pressed.connect(func() -> void:
			SfxPlayer.play_perk_select()
			_perk_overlay.visible = false
			_arena.apply_perk(pid)
			_arena.begin_wave(defeated_wave + 1)
		)
		_perk_cards_box.add_child(btn)

		var m := MarginContainer.new()
		m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 14)
		m.add_theme_constant_override("margin_right", 14)
		m.add_theme_constant_override("margin_top", 14)
		m.add_theme_constant_override("margin_bottom", 14)
		btn.add_child(m)

		var cvb := VBoxContainer.new()
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_theme_constant_override("separation", 8)
		m.add_child(cvb)

		var tag_l := UiThemeFactory.make_label(String(pk["tag"]), 11, card_col)
		tag_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(tag_l)

		var name_l := UiThemeFactory.make_label(String(pk["name"]), 16, UiThemeFactory.TEXT_PRIMARY, true)
		name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(name_l)

		var desc_l := UiThemeFactory.make_label(String(pk["desc"]), 12, UiThemeFactory.TEXT_SECONDARY)
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(desc_l)

	_perk_overlay.visible = true


func _on_hero_defeated(reached_wave: int, stats: Dictionary) -> void:
	_go_rank_lbl.text = "RANK %s" % String(stats["rank"])
	_go_summary_lbl.text = "Wave Reached: %d   •   KOs: %d\nFinal Score: %s   •   Max Combo: %dx\nAccuracy: %.1f%%   •   Perfects: %d   •   Parries: %d   •   Counters: %d" % [
		reached_wave,
		int(stats["kos"]),
		NumberFormatter.format_int(int(stats["score"])),
		int(stats["max_combo"]),
		float(stats["accuracy"]),
		int(stats["perfects"]),
		int(stats["parries"]),
		int(stats["counters"]),
	]
	_gameover_overlay.visible = true


func _toggle_pause() -> void:
	if _gameover_overlay.visible or _perk_overlay.visible:
		return
	var will_pause: bool = not _pause_overlay.visible
	_pause_overlay.visible = will_pause
	_arena.is_paused = will_pause


func _on_modal_closed() -> void:
	_sync_quick_opacity_slider()
	if not _pause_overlay.visible and not _perk_overlay.visible and not _gameover_overlay.visible:
		_arena.is_paused = false


func _on_fight_villain_requested(slot_idx: int) -> void:
	_arena.swap_to_specific_villain(slot_idx)
	_arena.is_paused = false
	_show_toast("Swapped live opponent to %s!" % GameState.get_effective_villain_name(slot_idx))


func _sync_quick_opacity_slider() -> void:
	if _quick_op_slider == null:
		return
	_syncing_op = true
	_quick_op_slider.value = GameState.hero_opacity
	_quick_op_lbl.text = "%d%%" % int(round(GameState.hero_opacity * 100.0))
	_syncing_op = false


func _on_window_files_dropped(files: PackedStringArray) -> void:
	# If Enemy Customizer modal is open, let it handle the drop itself.
	if _enemy_modal.visible or files.is_empty():
		return
	for path in files:
		if ImageUploadUtil.is_supported_image_file(path):
			var slot: int = _arena.current_villain_idx
			var saved: String = ImageUploadUtil.save_uploaded_enemy_image(slot, path)
			if not saved.is_empty():
				var has_alpha: bool = ImageUploadUtil.has_transparent_corners(saved)
				var fmode: int = GameState.FrameMode.CUTOUT if has_alpha else GameState.FrameMode.ARENA_CARD
				GameState.set_villain_override(slot, {
					"image_path": saved,
					"orig_name": path.get_file(),
					"frame_mode": fmode,
				})
				SfxPlayer.play_perk_select()
				_show_toast("Live-Swapped Enemy Image: %s" % path.get_file())
			return


func _show_toast(msg: String) -> void:
	if _toast_lbl != null and _toast_panel != null:
		_toast_lbl.text = msg
		_toast_panel.visible = true
		_toast_panel.modulate.a = 1.0
		_toast_timer = 2.8
