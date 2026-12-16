extends Control
## Main Gameplay Controller & HUD for Castle Tower Clicker (Skyward Citadel).
## Pairs the full-screen 2.5D TowerRenderer with a crisp Royal Telemetry top bar,
## Mason's Frenzy medallion, Spyglass camera controls, collapsible Royal Workshop Drawer
## (Masonry / Auto-Builders / Royal Decrees + x1/x10/x25/MAX), animated milestone toasts,
## and offline progress welcome banner.

var _tower: TowerRenderer

# Top Telemetry Widgets
var _gold_lbl: Label
var _rates_lbl: Label
var _alt_lbl: Label
var _realm_badge_lbl: Label
var _era_lbl: Label
var _era_bar: ProgressBar
var _crowns_lbl: Label
var _drawer_toggle_btn: Button

# Left Action Column Widgets
var _frenzy_btn: Button
var _frenzy_bar: ProgressBar
var _frenzy_lbl: Label
var _buff_box: VBoxContainer
var _buff_gold_lbl: Label
var _buff_speed_lbl: Label
var _buff_crit_lbl: Label
var _spyglass_snap_btn: Button
var _spyglass_alt_lbl: Label

# Right Collapsible Workshop Drawer
var _drawer_panel: PanelContainer
var _drawer_open: bool = true
var _active_tab: int = 1 # 0=Masonry, 1=Builders, 2=Decrees (Builders open by default so players immediately see Masons & Cranes!)
var _tab_btns: Array[Button] = []
var _mult_btns: Array[Button] = []
var _mult_row: HBoxContainer
var _cards_box: VBoxContainer
var _card_refs: Array[Dictionary] = []

# Animated Toast Notification & Offline Banner
var _toast_panel: PanelContainer
var _toast_title: Label
var _toast_body: Label
var _toast_timer: float = 0.0

var _offline_panel: PanelContainer

# Modals
var _blueprints_modal: BlueprintsModal
var _chronicles_modal: ChroniclesModal
var _settings_modal: SettingsModal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	GameState.set_simulation_active(true)
	_build_ui()

	GameState.state_changed.connect(_refresh_hud)
	GameState.era_changed.connect(_on_era_changed)
	GameState.realm_loop_reached.connect(_on_realm_loop)
	GameState.chronicle_unlocked.connect(_on_chronicle_unlocked)
	GameState.sky_treasure_claimed.connect(_on_treasure_claimed)
	GameState.tower_crowned.connect(_on_tower_crowned)
	_tower.spyglass_changed.connect(_on_spyglass_changed)

	_rebuild_workshop_cards()
	_refresh_hud()
	_check_offline_report()


func _exit_tree() -> void:
	GameState.set_simulation_active(false)


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
		elif _toast_timer < 0.55:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.55, 0.0, 1.0)
		else:
			_toast_panel.modulate.a = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if _blueprints_modal.visible or _chronicles_modal.visible or _settings_modal.visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed:
			return
		match k.keycode:
			KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				_tower.trigger_keyboard_build()
				get_viewport().set_input_as_handled()
			KEY_F:
				if not k.echo:
					GameState.activate_frenzy()
					get_viewport().set_input_as_handled()
			KEY_B:
				if not k.echo:
					SfxPlayer.play_ui_click()
					_blueprints_modal.open_modal()
					get_viewport().set_input_as_handled()
			KEY_C:
				if not k.echo:
					SfxPlayer.play_ui_click()
					_chronicles_modal.open_modal(0)
					get_viewport().set_input_as_handled()
			KEY_TAB:
				if not k.echo:
					SfxPlayer.play_ui_click()
					_toggle_drawer()
					get_viewport().set_input_as_handled()
			KEY_UP:
				_tower.adjust_spyglass(90.0)
				get_viewport().set_input_as_handled()
			KEY_DOWN:
				_tower.adjust_spyglass(-90.0)
				get_viewport().set_input_as_handled()
			KEY_HOME:
				_tower.snap_camera_to_top()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				if not k.echo and _tower.is_spyglass_panning():
					_tower.snap_camera_to_top()
					get_viewport().set_input_as_handled()


# ==============================================================================
# UI CONSTRUCTION
# ==============================================================================

func _build_ui() -> void:
	# 1. Full-screen 2.5D Tower & Endless Parallax Sky Renderer
	_tower = TowerRenderer.new()
	_tower.demo_mode = false
	_tower.tower_center_x_ratio = 0.365
	add_child(_tower)

	# 2. HUD Overlay Container (passes clicks straight through to TowerRenderer!)
	var hud_margin := MarginContainer.new()
	hud_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_margin.add_theme_constant_override("margin_left", 14)
	hud_margin.add_theme_constant_override("margin_right", 14)
	hud_margin.add_theme_constant_override("margin_top", 12)
	hud_margin.add_theme_constant_override("margin_bottom", 12)
	add_child(hud_margin)

	var hud_v := VBoxContainer.new()
	hud_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_v.add_theme_constant_override("separation", 10)
	hud_margin.add_child(hud_v)

	# --- TOP TELEMETRY BAR ---
	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.055, 0.075, 0.135, 0.88), UiThemeFactory.BORDER_GOLD, 12, 1, 10, 14, 8))
	hud_v.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 14)
	top_bar.add_child(top_h)

	var menu_btn := Button.new()
	menu_btn.text = "◀ MENU"
	UiThemeFactory.style_secondary_button(menu_btn, 8, 10, 6, 12)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.save_game()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	top_h.add_child(menu_btn)

	# Gold & Rates Block
	var gold_v := VBoxContainer.new()
	gold_v.add_theme_constant_override("separation", 0)
	top_h.add_child(gold_v)
	_gold_lbl = UiThemeFactory.make_label("0 G", 19, UiThemeFactory.ACCENT_GOLD, true)
	gold_v.add_child(_gold_lbl)
	_rates_lbl = UiThemeFactory.make_label("+0.0 G/s • 0.0 bricks/s • 1/click", 11, UiThemeFactory.TEXT_SECONDARY)
	gold_v.add_child(_rates_lbl)

	# Altitude & Endless Realm Loop Block
	var alt_v := VBoxContainer.new()
	alt_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alt_v.add_theme_constant_override("separation", 2)
	top_h.add_child(alt_v)

	var alt_top := HBoxContainer.new()
	alt_top.add_theme_constant_override("separation", 10)
	alt_v.add_child(alt_top)
	_alt_lbl = UiThemeFactory.make_label("0.0 m  (Story 0)", 16, UiThemeFactory.TEXT_PRIMARY, true)
	alt_top.add_child(_alt_lbl)
	_realm_badge_lbl = UiThemeFactory.make_label("REALM I • ×1.0", 12, UiThemeFactory.ACCENT_MINT, true)
	alt_top.add_child(_realm_badge_lbl)
	_era_lbl = UiThemeFactory.make_label("Mossy Fieldstone • Emerald Meadowlands", 12, UiThemeFactory.ACCENT_SKY)
	_era_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alt_top.add_child(_era_lbl)

	_era_bar = ProgressBar.new()
	_era_bar.custom_minimum_size = Vector2(0.0, 9.0)
	_era_bar.show_percentage = false
	_era_bar.min_value = 0.0
	_era_bar.max_value = 100.0
	var e_st: Dictionary = UiThemeFactory.make_progress_styles(UiThemeFactory.ACCENT_GOLD, Color(0.04, 0.06, 0.12, 0.92), 4)
	_era_bar.add_theme_stylebox_override("background", e_st["background"])
	_era_bar.add_theme_stylebox_override("fill", e_st["fill"])
	alt_v.add_child(_era_bar)

	# Royal Crowns Pill
	_crowns_lbl = UiThemeFactory.make_label("0 ♛", 15, UiThemeFactory.ACCENT_VIOLET, true)
	top_h.add_child(_crowns_lbl)

	# Quick Modal Buttons
	var bp_btn := Button.new()
	bp_btn.text = "BLUEPRINTS"
	UiThemeFactory.style_secondary_button(bp_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_SKY)
	bp_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_blueprints_modal.open_modal()
	)
	top_h.add_child(bp_btn)

	var ch_btn := Button.new()
	ch_btn.text = "CHRONICLES"
	UiThemeFactory.style_secondary_button(ch_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_VIOLET)
	ch_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_chronicles_modal.open_modal(0)
	)
	top_h.add_child(ch_btn)

	var set_btn := Button.new()
	set_btn.text = "⚙"
	set_btn.custom_minimum_size = Vector2(34.0, 34.0)
	UiThemeFactory.style_secondary_button(set_btn, 8, 6, 4, 15)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	top_h.add_child(set_btn)

	_drawer_toggle_btn = Button.new()
	_drawer_toggle_btn.text = "WORKSHOP ▸"
	UiThemeFactory.style_secondary_button(_drawer_toggle_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_GOLD)
	_drawer_toggle_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_drawer()
	)
	top_h.add_child(_drawer_toggle_btn)

	# --- MIDDLE PLAY AREA (Left Action Strip | Open Tower Sky | Right Workshop Drawer) ---
	var mid_h := HBoxContainer.new()
	mid_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_h.add_theme_constant_override("separation", 12)
	hud_v.add_child(mid_h)

	# Left Floating Action Strip (Frenzy Medallion, Active Buffs, Spyglass Camera)
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(215.0, 0.0)
	left_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_theme_constant_override("separation", 10)
	mid_h.add_child(left_col)

	# Mason's Frenzy Card
	var frenzy_card := PanelContainer.new()
	frenzy_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.06, 0.08, 0.145, 0.86), UiThemeFactory.BORDER_GOLD, 12, 1, 8, 12, 10))
	left_col.add_child(frenzy_card)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 6)
	frenzy_card.add_child(fv)
	_frenzy_lbl = UiThemeFactory.make_label("MASON'S FRENZY  0%", 11, UiThemeFactory.ACCENT_AMBER, true)
	fv.add_child(_frenzy_lbl)

	_frenzy_bar = ProgressBar.new()
	_frenzy_bar.custom_minimum_size = Vector2(0.0, 11.0)
	_frenzy_bar.show_percentage = false
	_frenzy_bar.min_value = 0.0
	_frenzy_bar.max_value = 100.0
	var f_st: Dictionary = UiThemeFactory.make_progress_styles(UiThemeFactory.ACCENT_AMBER, Color(0.05, 0.06, 0.11, 0.92), 5)
	_frenzy_bar.add_theme_stylebox_override("background", f_st["background"])
	_frenzy_bar.add_theme_stylebox_override("fill", f_st["fill"])
	fv.add_child(_frenzy_bar)

	_frenzy_btn = Button.new()
	_frenzy_btn.text = "CLICK TO CHARGE"
	_frenzy_btn.disabled = true
	UiThemeFactory.style_primary_button(_frenzy_btn, 8, 10, 6, 12, UiThemeFactory.ACCENT_GOLD, true)
	_frenzy_btn.pressed.connect(func() -> void:
		GameState.activate_frenzy()
	)
	fv.add_child(_frenzy_btn)

	# Active Sky Treasure Buffs Container
	_buff_box = VBoxContainer.new()
	_buff_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_box.add_theme_constant_override("separation", 6)
	left_col.add_child(_buff_box)
	_buff_gold_lbl = _make_buff_pill(UiThemeFactory.ACCENT_GOLD)
	_buff_speed_lbl = _make_buff_pill(UiThemeFactory.ACCENT_SKY)
	_buff_crit_lbl = _make_buff_pill(UiThemeFactory.ACCENT_CRIMSON)

	var left_sp := Control.new()
	left_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(left_sp)

	# Spyglass Tower Camera Control Card (scroll/admire your whole tower!)
	var spy_card := PanelContainer.new()
	spy_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.055, 0.075, 0.135, 0.84), UiThemeFactory.BORDER_SUBTLE, 11, 1, 6, 10, 8))
	left_col.add_child(spy_card)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 5)
	spy_card.add_child(sv)
	sv.add_child(UiThemeFactory.make_label("TOWER SPYGLASS CAM", 10, UiThemeFactory.ACCENT_SKY, true))
	_spyglass_alt_lbl = UiThemeFactory.make_label("Tracking Top Rim", 11, UiThemeFactory.TEXT_SECONDARY)
	sv.add_child(_spyglass_alt_lbl)

	var spy_btns := HBoxContainer.new()
	spy_btns.add_theme_constant_override("separation", 6)
	sv.add_child(spy_btns)

	var pan_down_btn := Button.new()
	pan_down_btn.text = "▼ LOOK DOWN"
	pan_down_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(pan_down_btn, 7, 6, 5, 10)
	pan_down_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_tower.adjust_spyglass(-220.0)
	)
	spy_btns.add_child(pan_down_btn)

	var pan_up_btn := Button.new()
	pan_up_btn.text = "▲ UP"
	UiThemeFactory.style_secondary_button(pan_up_btn, 7, 8, 5, 10)
	pan_up_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_tower.adjust_spyglass(220.0)
	)
	spy_btns.add_child(pan_up_btn)

	_spyglass_snap_btn = Button.new()
	_spyglass_snap_btn.text = "↑ SNAP TO TOP RIM"
	_spyglass_snap_btn.visible = false
	UiThemeFactory.style_primary_button(_spyglass_snap_btn, 7, 8, 5, 11, UiThemeFactory.ACCENT_SKY, true)
	_spyglass_snap_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_tower.snap_camera_to_top()
	)
	sv.add_child(_spyglass_snap_btn)

	# Open Tower Click Canvas Spacer (completely transparent & click-through!)
	var open_sky_sp := Control.new()
	open_sky_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open_sky_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_h.add_child(open_sky_sp)

	# --- RIGHT COLLAPSIBLE ROYAL WORKSHOP DRAWER ---
	_drawer_panel = PanelContainer.new()
	_drawer_panel.custom_minimum_size = Vector2(376.0, 0.0)
	_drawer_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_drawer_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.055, 0.075, 0.135, 0.90), UiThemeFactory.BORDER_GOLD, 14, 1, 14, 14, 12))
	mid_h.add_child(_drawer_panel)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 8)
	_drawer_panel.add_child(dv)

	var d_hdr := HBoxContainer.new()
	dv.add_child(d_hdr)
	var d_title := UiThemeFactory.make_label("ROYAL ARCHITECT WORKSHOP", 14, UiThemeFactory.ACCENT_GOLD, true)
	d_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_hdr.add_child(d_title)

	# Tabs: Masonry | Builders | Decrees
	var tabs_h := HBoxContainer.new()
	tabs_h.add_theme_constant_override("separation", 6)
	dv.add_child(tabs_h)
	var tab_names: Array[String] = ["MASONRY", "BUILDERS", "DECREES ♛"]
	_tab_btns.clear()
	for ti in range(tab_names.size()):
		var tb := Button.new()
		tb.text = tab_names[ti]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t_idx: int = ti
		tb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_active_tab = t_idx
			_rebuild_workshop_cards()
			_refresh_hud()
		)
		tabs_h.add_child(tb)
		_tab_btns.append(tb)

	# Bulk Buy Multiplier Bar (x1 | x10 | x25 | MAX)
	_mult_row = HBoxContainer.new()
	_mult_row.add_theme_constant_override("separation", 6)
	dv.add_child(_mult_row)
	var buy_lbl := UiThemeFactory.make_label("BUY:", 11, UiThemeFactory.TEXT_MUTED, true)
	_mult_row.add_child(buy_lbl)
	var mult_labels: Array[String] = ["×1", "×10", "×25", "MAX"]
	_mult_btns.clear()
	for mi in range(mult_labels.size()):
		var mb := Button.new()
		mb.text = mult_labels[mi]
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var m_idx: int = mi
		mb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.buy_multiplier_mode = m_idx
			GameState.save_game()
			_refresh_hud()
		)
		_mult_row.add_child(mb)
		_mult_btns.append(mb)

	# Scrollable Cards List
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dv.add_child(scroll)

	_cards_box = VBoxContainer.new()
	_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_box.add_theme_constant_override("separation", 8)
	scroll.add_child(_cards_box)

	# Subtle Bottom Prompt Strip
	var foot_lbl := UiThemeFactory.make_label("Click Anywhere or Press [Space] to Lay Bricks  •  Click Golden Keystones & Drifting Sky Treasures  •  Scroll Wheel to Inspect Lower Stories  •  [F] Royal Fever  •  [Tab] Toggle Workshop", 11, Color(0.95, 0.94, 0.88, 0.78), true)
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_v.add_child(foot_lbl)

	# --- ANIMATED TOP-CENTER TOAST BANNER ---
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -260.0
	_toast_panel.offset_right = 260.0
	_toast_panel.offset_top = 82.0
	_toast_panel.offset_bottom = 148.0
	_toast_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.11, 0.20, 0.95), UiThemeFactory.ACCENT_GOLD, 12, 2, 16, 16, 10))
	add_child(_toast_panel)

	var tv := VBoxContainer.new()
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_theme_constant_override("separation", 2)
	_toast_panel.add_child(tv)
	_toast_title = UiThemeFactory.make_label("", 14, UiThemeFactory.ACCENT_GOLD, true)
	_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tv.add_child(_toast_title)
	_toast_body = UiThemeFactory.make_label("", 12, UiThemeFactory.TEXT_PRIMARY)
	_toast_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tv.add_child(_toast_body)

	# --- OFFLINE PROGRESS WELCOME BANNER ---
	_offline_panel = PanelContainer.new()
	_offline_panel.visible = false
	_offline_panel.set_anchors_preset(Control.PRESET_CENTER)
	_offline_panel.offset_left = -240.0
	_offline_panel.offset_right = 240.0
	_offline_panel.offset_top = -110.0
	_offline_panel.offset_bottom = 110.0
	_offline_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.ACCENT_GOLD, 16, 2, 24, 22, 18))
	add_child(_offline_panel)

	# --- MODALS ---
	_blueprints_modal = BlueprintsModal.new()
	add_child(_blueprints_modal)

	_chronicles_modal = ChroniclesModal.new()
	add_child(_chronicles_modal)

	_settings_modal = SettingsModal.new()
	add_child(_settings_modal)


func _make_buff_pill(accent: Color) -> Label:
	var pc := PanelContainer.new()
	pc.visible = false
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(accent.r * 0.25, accent.g * 0.25, accent.b * 0.25, 0.90), accent, 9, 1, 6, 10, 6))
	_buff_box.add_child(pc)
	var lbl := UiThemeFactory.make_label("", 11, Color("#FFFFFF"), true)
	pc.add_child(lbl)
	return lbl


func _toggle_drawer() -> void:
	_drawer_open = not _drawer_open
	_drawer_panel.visible = _drawer_open
	_drawer_toggle_btn.text = "WORKSHOP ▸" if _drawer_open else "◂ WORKSHOP"
	_tower.tower_center_x_ratio = 0.365 if _drawer_open else 0.50


# ==============================================================================
# WORKSHOP CARDS BUILDER (PERSISTENT CARDS — ZERO FLICKER OR SCROLL RESET!)
# ==============================================================================

func _rebuild_workshop_cards() -> void:
	for ch in _cards_box.get_children():
		ch.queue_free()
	_card_refs.clear()

	_mult_row.visible = (_active_tab != 2)

	if _active_tab == 0:
		for u in GameState.CLICK_UPGRADES:
			_add_upgrade_card("click", u)
	elif _active_tab == 1:
		for b in GameState.BUILDERS:
			_add_upgrade_card("builder", b)
	else:
		# Coronation quick-link banner at top of Decrees tab
		var cor_card := PanelContainer.new()
		cor_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.14, 0.09, 0.24, 0.94), UiThemeFactory.ACCENT_VIOLET, 10, 1, 6, 12, 9))
		_cards_box.add_child(cor_card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 5)
		cor_card.add_child(cv)
		cv.add_child(UiThemeFactory.make_label("EARN ROYAL CROWNS (♛)", 12, UiThemeFactory.ACCENT_VIOLET, true))
		var info := UiThemeFactory.make_label("Cross 6,000 m Endless Sky Loops for automatic Crowns, or Crown a finished spire at 500 m+!", 11, UiThemeFactory.TEXT_SECONDARY)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(info)
		var open_cor := Button.new()
		open_cor.text = "OPEN SPIRE CORONATION & HALL OF SPIRES"
		UiThemeFactory.style_secondary_button(open_cor, 8, 10, 6, 11, UiThemeFactory.ACCENT_VIOLET)
		open_cor.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_chronicles_modal.open_modal(1)
		)
		cv.add_child(open_cor)

		for d in GameState.ROYAL_DECREES:
			_add_upgrade_card("decree", d)


func _add_upgrade_card(kind: String, def: Dictionary) -> void:
	var item_id: String = String(def["id"])
	var accent: Color = def["accent"]

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 11, 1, 5, 12, 9))
	_cards_box.add_child(card)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 5)
	card.add_child(cv)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	cv.add_child(top_h)

	var name_lbl := UiThemeFactory.make_label(String(def["name"]), 13, accent, true)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(name_lbl)

	var lv_lbl := UiThemeFactory.make_label("Lv. 0", 12, UiThemeFactory.TEXT_PRIMARY, true)
	top_h.add_child(lv_lbl)

	var desc_lbl := UiThemeFactory.make_label(String(def["desc"]), 11, UiThemeFactory.TEXT_SECONDARY)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(desc_lbl)

	var bot_h := HBoxContainer.new()
	bot_h.add_theme_constant_override("separation", 8)
	cv.add_child(bot_h)

	var stat_lbl := UiThemeFactory.make_label("", 11, UiThemeFactory.ACCENT_MINT)
	stat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_h.add_child(stat_lbl)

	var buy_btn := Button.new()
	buy_btn.custom_minimum_size = Vector2(128.0, 32.0)
	buy_btn.text = "BUY"
	buy_btn.pressed.connect(func() -> void:
		if kind == "click":
			GameState.buy_click_upgrade(item_id)
		elif kind == "builder":
			GameState.buy_builder(item_id)
		else:
			GameState.buy_decree(item_id)
	)
	bot_h.add_child(buy_btn)

	_card_refs.append({
		"kind": kind,
		"id": item_id,
		"accent": accent,
		"lv_lbl": lv_lbl,
		"stat_lbl": stat_lbl,
		"buy_btn": buy_btn,
		"last_afford": -1,
	})


# ==============================================================================
# LIVE HUD & CARD REFRESH
# ==============================================================================

func _refresh_hud() -> void:
	var alt: float = GameState.get_altitude_m()
	var stories: int = GameState.get_completed_stories()
	var era: Dictionary = GameState.get_current_era()
	var bps: float = GameState.get_auto_bricks_per_sec()
	var gps: float = GameState.get_estimated_gold_per_sec()

	_gold_lbl.text = "%s G" % NumberFormatter.compact(GameState.gold)
	_rates_lbl.text = "+%s G/s  •  %s bricks/s  •  %s/click" % [
		NumberFormatter.compact_rate(gps),
		NumberFormatter.compact_rate(bps),
		NumberFormatter.compact(float(GameState.get_bricks_per_click())),
	]

	_alt_lbl.text = "%s  (Story %s)" % [NumberFormatter.format_altitude(alt), NumberFormatter.exact(float(stories))]
	_realm_badge_lbl.text = "REALM %s  •  ×%.1f GOLD" % [NumberFormatter.to_roman(GameState.current_realm_loop), GameState.get_realm_gold_mult()]
	_era_lbl.text = "%s  •  %s" % [String(era["name"]), String(era["biome"])]
	_era_bar.value = TowerEras.get_era_progress(alt) * 100.0
	_crowns_lbl.text = "%d ♛" % GameState.royal_crowns

	# Mason's Frenzy Medallion
	_frenzy_bar.value = GameState.frenzy_charge
	if GameState.is_frenzy_active():
		_frenzy_lbl.text = "ROYAL FEVER!  %.1fs" % GameState.frenzy_active_timer
		_frenzy_btn.text = "×%.1f GOLD • ×2 SPEED" % GameState.get_frenzy_gold_mult()
		_frenzy_btn.disabled = true
	elif GameState.is_frenzy_ready():
		_frenzy_lbl.text = "ROYAL FEVER READY!"
		_frenzy_btn.text = "IGNITE FEVER [F]"
		_frenzy_btn.disabled = false
	else:
		_frenzy_lbl.text = "MASON'S FRENZY  %d%%" % int(round(GameState.frenzy_charge))
		_frenzy_btn.text = "CLICK TO CHARGE"
		_frenzy_btn.disabled = true

	# Active Sky Treasure Buff Pills
	_update_buff_pill(_buff_gold_lbl, GameState.buff_gold_timer, "✦ 2.5× GOLD RAIN  (%.0fs)")
	_update_buff_pill(_buff_speed_lbl, GameState.buff_speed_timer, "✦ 2× BUILD SPEED  (%.0fs)")
	_update_buff_pill(_buff_crit_lbl, GameState.buff_crit_timer, "✦ 100%% MASTERWORK CRITS  (%.0fs)")

	# Workshop Tabs & Bulk Multipliers
	var tab_accents: Array[Color] = [UiThemeFactory.ACCENT_GOLD, UiThemeFactory.ACCENT_MINT, UiThemeFactory.ACCENT_VIOLET]
	for ti in range(_tab_btns.size()):
		UiThemeFactory.style_pill_toggle(_tab_btns[ti], ti == _active_tab, tab_accents[ti], 11, 8, 6)

	for mi in range(_mult_btns.size()):
		UiThemeFactory.style_pill_toggle(_mult_btns[mi], mi == GameState.buy_multiplier_mode, UiThemeFactory.ACCENT_SKY, 11, 6, 4)

	# Refresh Workshop Card states smoothly without rebuilding nodes!
	for ref in _card_refs:
		var kind: String = String(ref["kind"])
		var item_id: String = String(ref["id"])
		var lv_lbl: Label = ref["lv_lbl"]
		var stat_lbl: Label = ref["stat_lbl"]
		var btn: Button = ref["buy_btn"]
		var can_aff: bool = false
		var tint: Color = UiThemeFactory.ACCENT_GOLD

		if kind == "click":
			var lv: int = GameState.get_upgrade_level(item_id)
			var q: Dictionary = GameState.get_click_upgrade_quote(item_id)
			can_aff = bool(q["can_afford"])
			lv_lbl.text = "Lv. %d" % lv
			stat_lbl.text = _click_upgrade_stat(item_id)
			btn.text = "+%d  •  %s G" % [int(q["qty"]), NumberFormatter.compact(float(q["cost"]))]
		elif kind == "builder":
			var lv: int = GameState.get_builder_level(item_id)
			var q: Dictionary = GameState.get_builder_quote(item_id)
			can_aff = bool(q["can_afford"])
			lv_lbl.text = "Lv. %d" % lv
			var cur_bps: float = GameState.get_builder_bps(item_id)
			var next_syn: String = _next_synergy_hint(lv)
			stat_lbl.text = "%s/s%s" % [NumberFormatter.compact_rate(cur_bps), next_syn]
			btn.text = "+%d  •  %s G" % [int(q["qty"]), NumberFormatter.compact(float(q["cost"]))]
			tint = UiThemeFactory.ACCENT_MINT
		else:
			var lv: int = GameState.get_decree_level(item_id)
			var cost_c: int = GameState.get_decree_cost(item_id)
			can_aff = GameState.royal_crowns >= cost_c
			lv_lbl.text = "Rank %d" % lv
			stat_lbl.text = "Permanent Royal Decree"
			btn.text = "%d ♛" % cost_c
			tint = UiThemeFactory.ACCENT_VIOLET

		btn.disabled = not can_aff
		var aff_code: int = 1 if can_aff else 0
		if int(ref["last_afford"]) != aff_code:
			ref["last_afford"] = aff_code
			UiThemeFactory.style_primary_button(btn, 8, 10, 5, 11, tint, tint != UiThemeFactory.ACCENT_VIOLET)


func _update_buff_pill(lbl: Label, timer_s: float, fmt: String) -> void:
	var pc: Control = lbl.get_parent() as Control
	if timer_s > 0.05:
		pc.visible = true
		lbl.text = fmt % ceil(timer_s)
	else:
		pc.visible = false


func _click_upgrade_stat(id: String) -> String:
	match id:
		"trowel": return "%s bricks/click" % NumberFormatter.compact(float(GameState.get_bricks_per_click()))
		"mortar": return "%d%% crit • %.1f× gold" % [int(round(GameState.get_crit_chance() * 100.0)), GameState.get_crit_multiplier()]
		"scaffolding": return "×%.2f story payouts" % GameState.get_completion_bonus_mult()
		"fervor": return "×%.2f gold • %.1fs" % [GameState.get_frenzy_gold_mult(), GameState.get_frenzy_duration()]
	return ""


func _next_synergy_hint(lv: int) -> String:
	if lv < 10:
		return "  (×2 at Lv.10)"
	if lv < 25:
		return "  (×2 at Lv.25)"
	if lv < 50:
		return "  (×2.5 at Lv.50)"
	if lv < 100:
		return "  (×3 at Lv.100)"
	return "  ★ MASTERED"


# ==============================================================================
# TOASTS, SPYGLASS & OFFLINE EARNINGS
# ==============================================================================

func _show_toast(title: String, body: String, border_col: Color = UiThemeFactory.ACCENT_GOLD, dur: float = 4.2) -> void:
	_toast_title.text = title
	_toast_title.add_theme_color_override("font_color", border_col)
	_toast_body.text = body
	_toast_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.07, 0.10, 0.19, 0.96), border_col, 12, 2, 16, 16, 10))
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = dur


func _on_era_changed(_idx: int, era_data: Dictionary) -> void:
	_show_toast("NEW ARCHITECTURAL ERA!", "%s — %s (×%.1f Era Gold!)" % [String(era_data["name"]), String(era_data["biome"]), float(era_data["gold_mult"])], era_data["accent"], 4.6)


func _on_realm_loop(new_loop: int, crowns_awarded: int) -> void:
	_show_toast("CELESTIAL SKY VEIL PIERCED! — REALM %s" % NumberFormatter.to_roman(new_loop), "Endless Sky Loop Unlocked! +%d ♛ Royal Crowns • ×%.1f Realm Gold Multiplier!" % [crowns_awarded, GameState.get_realm_gold_mult()], UiThemeFactory.ACCENT_GOLD, 6.2)


func _on_chronicle_unlocked(c: Dictionary) -> void:
	_show_toast("ROYAL CHRONICLE UNLOCKED!", "✦ %s — %s (+6%% Permanent Gold)" % [String(c["name"]), String(c["desc"])], UiThemeFactory.ACCENT_MINT, 4.4)


func _on_treasure_claimed(label: String, _gold_amt: float) -> void:
	_show_toast("SKY TREASURE CLAIMED!", label, UiThemeFactory.ACCENT_GOLD, 3.8)


func _on_tower_crowned(record: Dictionary, crowns_gained: int) -> void:
	_show_toast("SPIRE CROWNED IN HALL OF SPIRES!", "%s immortalized at %s! Earned +%d ♛ Royal Crowns!" % [String(record["title"]), NumberFormatter.format_altitude(float(record["altitude_m"])), crowns_gained], UiThemeFactory.ACCENT_VIOLET, 5.5)


func _on_spyglass_changed(is_panning: bool, viewed_alt_m: float) -> void:
	_spyglass_snap_btn.visible = is_panning
	if is_panning:
		_spyglass_alt_lbl.text = "Inspecting: %s" % NumberFormatter.format_altitude(viewed_alt_m)
	else:
		_spyglass_alt_lbl.text = "Tracking Top Rim"


func _check_offline_report() -> void:
	if GameState.pending_offline_report.is_empty():
		return
	var rep: Dictionary = GameState.pending_offline_report.duplicate()
	GameState.pending_offline_report.clear()

	for ch in _offline_panel.get_children():
		ch.queue_free()

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 10)
	_offline_panel.add_child(ov)
	var t_lbl := UiThemeFactory.make_label("WELCOME BACK, ROYAL ARCHITECT!", 18, UiThemeFactory.ACCENT_GOLD, true)
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ov.add_child(t_lbl)

	var mins: int = maxi(1, int(rep["seconds"]) / 60)
	var msg := UiThemeFactory.make_label(
		"While you were away (%d min), your masonry crews kept building skyward!\n\n+%s Stone Bricks Laid   •   +%s Gold Earned" % [
			mins,
			NumberFormatter.compact(float(rep["bricks"])),
			NumberFormatter.compact(float(rep["gold"])),
		],
		13,
		UiThemeFactory.TEXT_PRIMARY
	)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ov.add_child(msg)

	var ok_btn := Button.new()
	ok_btn.text = "COLLECT & CONTINUE BUILDING"
	UiThemeFactory.style_primary_button(ok_btn, 10, 18, 9, 13, UiThemeFactory.ACCENT_GOLD, true)
	ok_btn.pressed.connect(func() -> void:
		SfxPlayer.play_treasure_chime()
		_offline_panel.visible = false
	)
	ov.add_child(ok_btn)
	_offline_panel.visible = true
