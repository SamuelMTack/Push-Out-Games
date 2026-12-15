extends Control
## Active Gameplay Scene for Dig a Capsule.
## Combines the interactive Left Depth Gauge & Capsule Strata Ruler, Center 2D Physics DigArena,
## Right Shovel Workshop & 6-Level Coin Ledger Dock, Shockwave Slam controls,
## and live Capsule Reveal, Gallery Lightbox, and Settings modals.

var _arena: DigArena
var _depth_gauge: Control

# Arena overlays
var _depth_lbl: Label
var _stratum_lbl: Label
var _streak_pill: PanelContainer
var _streak_lbl: Label
var _hint_panel: PanelContainer
var _hint_lbl: Label
var _hint_timer: float = 0.0

# Right Dock widgets
var _gallery_btn: Button
var _points_lbl: Label
var _lifetime_lbl: Label
var _coin_tier_labels: Array[Label] = []

var _shovel_name_lbl: Label
var _shovel_sub_lbl: Label
var _shovel_evolve_btn: Button
var _shovel_swatch: ColorRect

var _shockwave_bar: ProgressBar
var _shockwave_btn: Button
var _buy_mode_btn: Button
var _upgrade_cards: Array[Dictionary] = []

# Modals
var _reveal_modal: CapsuleRevealModal
var _gallery_overlay: GalleryOverlay
var _settings_modal: SettingsModal


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_connect_signals()
	_refresh_all_ui()
	_show_hint("Hold Left-Click (or WASD) to dig down with your shovel — unearth buried Capsules!", UiThemeFactory.ACCENT_GOLD, 5.5)


func _process(delta: float) -> void:
	if _hint_timer > 0.0:
		_hint_timer -= delta
		if _hint_timer <= 0.0:
			_hint_panel.visible = false
		elif _hint_timer < 0.5:
			_hint_panel.modulate.a = clampf(_hint_timer / 0.5, 0.0, 1.0)
	if _depth_gauge != null:
		_depth_gauge.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _is_any_modal_open():
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_1:
				_try_buy_upgrade(&"dig_power")
				get_viewport().set_input_as_handled()
			KEY_2:
				_try_buy_upgrade(&"scoop_radius")
				get_viewport().set_input_as_handled()
			KEY_3:
				_try_buy_upgrade(&"swing_speed")
				get_viewport().set_input_as_handled()
			KEY_4:
				_try_buy_upgrade(&"coin_value")
				get_viewport().set_input_as_handled()
			KEY_5:
				_try_buy_upgrade(&"magnet_reach")
				get_viewport().set_input_as_handled()
			KEY_6:
				_try_buy_upgrade(&"seismic_radar")
				get_viewport().set_input_as_handled()
			KEY_B:
				SfxPlayer.play_ui_click()
				GameState.cycle_buy_mode()
				get_viewport().set_input_as_handled()
			KEY_SPACE:
				if not _arena.trigger_shockwave():
					SfxPlayer.play_cant_afford()
				get_viewport().set_input_as_handled()
			KEY_R:
				_arena.trigger_radar_pulse()
				get_viewport().set_input_as_handled()
			KEY_G:
				SfxPlayer.play_ui_click()
				_open_gallery()
				get_viewport().set_input_as_handled()
			KEY_HOME:
				SfxPlayer.play_ui_click()
				_arena.jump_to_surface()
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				SfxPlayer.play_ui_click()
				GameState.go_to_menu(&"home")
				get_viewport().set_input_as_handled()


func _is_any_modal_open() -> bool:
	return (
		(_reveal_modal != null and _reveal_modal.visible)
		or (_gallery_overlay != null and _gallery_overlay.visible)
		or (_settings_modal != null and _settings_modal.visible)
	)


func _sync_arena_pause() -> void:
	if _arena != null:
		_arena.set_modal_paused(_is_any_modal_open())


# ===========================================================================
# UI Construction
# ===========================================================================

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UiThemeFactory.BG_VOID
	add_child(bg)

	var main_hbox := HBoxContainer.new()
	main_hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	main_hbox.add_theme_constant_override("separation", 0)
	add_child(main_hbox)

	# 1) Left Interactive Depth Gauge & Capsule Strata Ruler (66px)
	var gauge_panel := PanelContainer.new()
	gauge_panel.custom_minimum_size = Vector2(68.0, 0.0)
	gauge_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gauge_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#15110F"), UiThemeFactory.BORDER_SUBTLE, 0, 1, 0, 4, 8)
	)
	main_hbox.add_child(gauge_panel)

	_depth_gauge = Control.new()
	_depth_gauge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_depth_gauge.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_depth_gauge.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_depth_gauge.draw.connect(_draw_depth_gauge)
	_depth_gauge.gui_input.connect(_on_depth_gauge_input)
	gauge_panel.add_child(_depth_gauge)

	# 2) Center Excavation Viewport (DigArena + Floating Telemetry)
	var center_stack := Control.new()
	center_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_stack.clip_contents = true
	main_hbox.add_child(center_stack)

	_arena = DigArena.new()
	_arena.demo_mode = false
	_arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	center_stack.add_child(_arena)

	_build_arena_hud_overlays(center_stack)

	# 3) Right Shovel Workshop & Telemetry Dock (344px)
	var dock_panel := PanelContainer.new()
	dock_panel.custom_minimum_size = Vector2(344.0, 0.0)
	dock_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color("#181311"), UiThemeFactory.BORDER_SUBTLE, 0, 1, 0, 12, 10)
	)
	main_hbox.add_child(dock_panel)

	_build_workshop_dock(dock_panel)

	# 4) Modals layered cleanly over everything
	_reveal_modal = CapsuleRevealModal.new()
	_reveal_modal.open_in_gallery_requested.connect(func(idx: int) -> void:
		_open_gallery(idx)
	)
	_reveal_modal.closed.connect(_sync_arena_pause)
	add_child(_reveal_modal)

	_gallery_overlay = GalleryOverlay.new()
	_gallery_overlay.setup(true, false)
	_gallery_overlay.visible = false
	_gallery_overlay.closed.connect(_sync_arena_pause)
	add_child(_gallery_overlay)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_sync_arena_pause)
	_settings_modal.progress_reset.connect(func() -> void:
		_arena.start_fresh_shaft()
		_refresh_all_ui()
		_show_hint("Save data reset! Fresh shaft excavated.", UiThemeFactory.ACCENT_CORAL, 3.0)
	)
	add_child(_settings_modal)


func _build_arena_hud_overlays(parent: Control) -> void:
	# Top HUD bar overlaid across top of dig shaft
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 12)
	top_margin.add_theme_constant_override("margin_right", 12)
	top_margin.add_theme_constant_override("margin_top", 10)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(top_margin)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_hb)

	# Depth & Stratum pill
	var depth_card := PanelContainer.new()
	depth_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	depth_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.09, 0.07, 0.06, 0.86), UiThemeFactory.BORDER_STRONG, 10, 1, 8, 12, 6)
	)
	top_hb.add_child(depth_card)

	var dhb := HBoxContainer.new()
	dhb.add_theme_constant_override("separation", 10)
	dhb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	depth_card.add_child(dhb)

	_depth_lbl = Label.new()
	_depth_lbl.text = "0.0m"
	_depth_lbl.add_theme_font_size_override("font_size", 16)
	_depth_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	dhb.add_child(_depth_lbl)

	_stratum_lbl = Label.new()
	_stratum_lbl.text = "Sunlit Topsoil"
	_stratum_lbl.add_theme_font_size_override("font_size", 12)
	_stratum_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	dhb.add_child(_stratum_lbl)

	# Combo Streak Pill
	_streak_pill = PanelContainer.new()
	_streak_pill.visible = false
	_streak_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streak_pill.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.24, 0.17, 0.06, 0.92), UiThemeFactory.ACCENT_GOLD, 999, 1, 6, 11, 4)
	)
	_streak_lbl = Label.new()
	_streak_lbl.add_theme_font_size_override("font_size", 12)
	_streak_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	_streak_pill.add_child(_streak_lbl)
	top_hb.add_child(_streak_pill)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hb.add_child(sp)

	var radar_btn := Button.new()
	radar_btn.text = "SONAR [R]"
	UiThemeFactory.style_secondary_button(radar_btn, 9, 11, 5, 11, UiThemeFactory.ACCENT_VIOLET, Color(0.14, 0.10, 0.20, 0.90))
	radar_btn.pressed.connect(func() -> void:
		_arena.trigger_radar_pulse()
		_show_hint("Seismic Sonar pinged nearby Capsules!", UiThemeFactory.ACCENT_VIOLET, 2.4)
	)
	top_hb.add_child(radar_btn)

	var surf_btn := Button.new()
	surf_btn.text = "TOP"
	UiThemeFactory.style_secondary_button(surf_btn, 9, 10, 5, 11, UiThemeFactory.BORDER_STRONG, Color(0.12, 0.10, 0.09, 0.88))
	surf_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_arena.jump_to_surface()
	)
	top_hb.add_child(surf_btn)

	var new_shaft_btn := Button.new()
	new_shaft_btn.text = "NEW SHAFT"
	UiThemeFactory.style_secondary_button(new_shaft_btn, 9, 11, 5, 11, UiThemeFactory.ACCENT_COPPER, Color(0.18, 0.12, 0.09, 0.90))
	new_shaft_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.start_new_shaft()
		_arena.start_fresh_shaft()
		_show_hint("Shaft #%d generated! All upgrades & Gallery prints kept." % GameState.shaft_count, UiThemeFactory.ACCENT_EMERALD, 3.2)
	)
	top_hb.add_child(new_shaft_btn)

	# Bottom-Center Hint Banner
	var bot_box := CenterContainer.new()
	bot_box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_box.offset_top = -54.0
	bot_box.offset_bottom = -12.0
	bot_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bot_box)

	_hint_panel = PanelContainer.new()
	_hint_panel.visible = false
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.09, 0.07, 0.06, 0.90), UiThemeFactory.ACCENT_GOLD, 999, 1, 10, 16, 6)
	)
	bot_box.add_child(_hint_panel)

	_hint_lbl = Label.new()
	_hint_lbl.add_theme_font_size_override("font_size", 12)
	_hint_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	_hint_panel.add_child(_hint_lbl)


func _build_workshop_dock(parent: Control) -> void:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 9)
	parent.add_child(vb)

	# Top Nav Row (Menu, Gallery, Settings)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 6)
	vb.add_child(nav)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	UiThemeFactory.style_secondary_button(menu_btn, 8, 10, 6, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu(&"home")
	)
	nav.add_child(menu_btn)

	_gallery_btn = Button.new()
	_gallery_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gallery_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_gallery()
	)
	nav.add_child(_gallery_btn)

	var set_btn := Button.new()
	set_btn.text = "CFG"
	UiThemeFactory.style_secondary_button(set_btn, 8, 10, 6, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
		_sync_arena_pause()
	)
	nav.add_child(set_btn)

	# Points & 6-Level Coin Ledger Card
	var pts_card := PanelContainer.new()
	pts_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_accent_card(UiThemeFactory.BG_PANEL, UiThemeFactory.ACCENT_GOLD, UiThemeFactory.BORDER_SUBTLE, 11, 4, 12, 9)
	)
	vb.add_child(pts_card)

	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 5)
	pts_card.add_child(pvb)

	var p_top := HBoxContainer.new()
	pvb.add_child(p_top)

	var p_cap := Label.new()
	p_cap.text = "COIN POINTS"
	p_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_cap.add_theme_font_size_override("font_size", 10)
	p_cap.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	p_top.add_child(p_cap)

	_lifetime_lbl = Label.new()
	_lifetime_lbl.add_theme_font_size_override("font_size", 10)
	_lifetime_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	p_top.add_child(_lifetime_lbl)

	_points_lbl = Label.new()
	_points_lbl.text = "0 PTS"
	_points_lbl.add_theme_font_size_override("font_size", 24)
	_points_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	pvb.add_child(_points_lbl)

	# 6-Tier Coin Counters Strip
	var coin_grid := GridContainer.new()
	coin_grid.columns = 3
	coin_grid.add_theme_constant_override("h_separation", 8)
	coin_grid.add_theme_constant_override("v_separation", 2)
	pvb.add_child(coin_grid)
	_coin_tier_labels.clear()
	for i in range(GameState.COIN_TIERS.size()):
		var tdef: Dictionary = GameState.COIN_TIERS[i]
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 4)
		coin_grid.add_child(hb)

		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(8.0, 8.0)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = tdef["color"] as Color
		hb.add_child(dot)

		var clbl := Label.new()
		clbl.add_theme_font_size_override("font_size", 10)
		clbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
		hb.add_child(clbl)
		_coin_tier_labels.append(clbl)

	# Shovel Tier Evolution Card
	var tier_card := PanelContainer.new()
	tier_card.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_accent_card(UiThemeFactory.BG_PANEL_ALT, UiThemeFactory.ACCENT_COPPER, UiThemeFactory.BORDER_STRONG, 11, 4, 11, 9)
	)
	vb.add_child(tier_card)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 6)
	tier_card.add_child(tvb)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 8)
	tvb.add_child(t_row)

	_shovel_swatch = ColorRect.new()
	_shovel_swatch.custom_minimum_size = Vector2(14.0, 28.0)
	t_row.add_child(_shovel_swatch)

	var t_info := VBoxContainer.new()
	t_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_info.add_theme_constant_override("separation", 1)
	t_row.add_child(t_info)

	_shovel_name_lbl = Label.new()
	_shovel_name_lbl.add_theme_font_size_override("font_size", 14)
	_shovel_name_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	t_info.add_child(_shovel_name_lbl)

	_shovel_sub_lbl = Label.new()
	_shovel_sub_lbl.add_theme_font_size_override("font_size", 11)
	_shovel_sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	t_info.add_child(_shovel_sub_lbl)

	_shovel_evolve_btn = Button.new()
	_shovel_evolve_btn.pressed.connect(_on_evolve_shovel_pressed)
	tvb.add_child(_shovel_evolve_btn)

	# Shockwave Slam Ability Row
	var sw_box := VBoxContainer.new()
	sw_box.add_theme_constant_override("separation", 4)
	vb.add_child(sw_box)

	_shockwave_btn = Button.new()
	_shockwave_btn.pressed.connect(func() -> void:
		if not _arena.trigger_shockwave():
			SfxPlayer.play_cant_afford()
	)
	sw_box.add_child(_shockwave_btn)

	_shockwave_bar = ProgressBar.new()
	_shockwave_bar.custom_minimum_size = Vector2(0.0, 6.0)
	_shockwave_bar.min_value = 0.0
	_shockwave_bar.max_value = 1.0
	UiThemeFactory.style_progress_bar(_shockwave_bar, UiThemeFactory.ACCENT_GOLD, Color("#120E0C"), 999, UiThemeFactory.BORDER_SUBTLE)
	sw_box.add_child(_shockwave_bar)

	# Upgrades Section Header + Bulk Buy Mode Toggle
	var up_hdr := HBoxContainer.new()
	vb.add_child(up_hdr)

	var up_title := Label.new()
	up_title.text = "SHOVEL UPGRADES"
	up_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_title.add_theme_font_size_override("font_size", 12)
	up_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	up_hdr.add_child(up_title)

	_buy_mode_btn = Button.new()
	_buy_mode_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.cycle_buy_mode()
	)
	up_hdr.add_child(_buy_mode_btn)

	# Scrollable 6 Shovel Upgrades List
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var ulist := VBoxContainer.new()
	ulist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ulist.add_theme_constant_override("separation", 7)
	scroll.add_child(ulist)

	_upgrade_cards.clear()
	for def in GameState.UPGRADE_DEFS:
		var uid: StringName = def["id"]
		var accent: Color = def["accent"]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override(
			"panel",
			UiThemeFactory.make_accent_card(UiThemeFactory.BG_CARD, accent, UiThemeFactory.BORDER_SUBTLE, 10, 3, 10, 7)
		)
		ulist.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 6)
		cv.add_child(top_r)

		var hk := UiThemeFactory.make_badge("[%s]" % str(def["hotkey"]), Color("#1B1512"), accent, 9, 5, 1)
		top_r.add_child(hk)

		var name_l := Label.new()
		name_l.text = str(def["name"])
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_size_override("font_size", 13)
		name_l.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		top_r.add_child(name_l)

		var lvl_l := Label.new()
		lvl_l.add_theme_font_size_override("font_size", 11)
		lvl_l.add_theme_color_override("font_color", accent)
		top_r.add_child(lvl_l)

		var bot_r := HBoxContainer.new()
		bot_r.add_theme_constant_override("separation", 6)
		cv.add_child(bot_r)

		var desc_l := Label.new()
		desc_l.text = str(def["desc"])
		desc_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_size_override("font_size", 10)
		desc_l.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		bot_r.add_child(desc_l)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(96.0, 28.0)
		var id_copy: StringName = uid
		buy_btn.pressed.connect(func() -> void: _try_buy_upgrade(id_copy))
		bot_r.add_child(buy_btn)

		_upgrade_cards.append({
			"id": uid,
			"accent": accent,
			"max_level": int(def["max_level"]),
			"lvl_lbl": lvl_l,
			"buy_btn": buy_btn,
		})


# ===========================================================================
# Signal Wiring & Actions
# ===========================================================================

func _connect_signals() -> void:
	GameState.points_changed.connect(func(_c: float, _t: float) -> void: _refresh_economy_and_upgrades())
	GameState.shovel_changed.connect(_refresh_economy_and_upgrades)
	GameState.stats_changed.connect(_refresh_economy_and_upgrades)
	GameState.capsule_unlocked.connect(func(_i: int, _f: bool, _b: float) -> void: _refresh_gallery_btn())
	GameState.capsule_viewed.connect(func(_i: int) -> void: _refresh_gallery_btn())

	_arena.depth_changed.connect(func(d: float, sname: String, saccent: Color) -> void:
		_depth_lbl.text = "%.1fm" % d
		_stratum_lbl.text = sname
		_stratum_lbl.add_theme_color_override("font_color", saccent.lightened(0.20))
	)
	_arena.shockwave_charge_changed.connect(_refresh_shockwave)
	_arena.streak_changed.connect(func(streak: int, mult: float) -> void:
		if streak >= 2:
			_streak_pill.visible = true
			_streak_lbl.text = "STREAK %d  •  x%.1f" % [streak, mult]
		else:
			_streak_pill.visible = false
	)
	_arena.capsule_freed.connect(func(idx: int) -> void:
		_show_hint("Capsule #%02d unearthed! Click or scoop it to open!" % (idx + 1), UiThemeFactory.ACCENT_GOLD, 4.5)
	)
	_arena.capsule_opened.connect(_on_capsule_opened)
	_arena.status_hint.connect(func(msg: String, col: Color) -> void:
		_show_hint(msg, col, 3.2)
	)


func _on_capsule_opened(capsule_index: int, depth_m: float) -> void:
	var res: Dictionary = GameState.collect_capsule(capsule_index, depth_m)
	var first_time: bool = bool(res["first_time"])
	var bounty: float = float(res["bounty"])
	_reveal_modal.open_reveal(capsule_index, first_time, bounty, depth_m)
	_sync_arena_pause()
	_refresh_all_ui()


func _open_gallery(focus_idx: int = -1) -> void:
	_gallery_overlay.open_gallery(focus_idx)
	_sync_arena_pause()


func _on_evolve_shovel_pressed() -> void:
	if GameState.buy_next_shovel_tier():
		SfxPlayer.play_shovel_tier()
		var tdef: Dictionary = GameState.get_shovel_tier_data()
		_show_hint("SHOVEL EVOLVED: %s!" % str(tdef["name"]), tdef["blade_color"] as Color, 3.4)
		_refresh_economy_and_upgrades()
	else:
		SfxPlayer.play_cant_afford()


func _try_buy_upgrade(uid: StringName) -> void:
	var bought: int = GameState.buy_upgrade(uid)
	if bought > 0:
		SfxPlayer.play_upgrade()
		_refresh_economy_and_upgrades()
	else:
		SfxPlayer.play_cant_afford()


func _show_hint(msg: String, accent: Color, duration: float = 3.0) -> void:
	_hint_lbl.text = msg
	_hint_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.09, 0.07, 0.06, 0.92), accent, 999, 1, 10, 16, 6)
	)
	_hint_panel.modulate.a = 1.0
	_hint_panel.visible = true
	_hint_timer = duration


# ===========================================================================
# Refreshing Workshop HUD
# ===========================================================================

func _refresh_all_ui() -> void:
	_refresh_gallery_btn()
	_refresh_economy_and_upgrades()
	_refresh_shockwave(_arena.shockwave_charge if _arena != null else 0.0)


func _refresh_gallery_btn() -> void:
	var found: int = GameState.get_unlocked_capsule_count()
	var total: int = GameState.get_gallery_count()
	var unseen: int = GameState.get_unseen_capsule_count()
	if unseen > 0:
		_gallery_btn.text = "GALLERY %d/%d (%d NEW) [G]" % [found, total, unseen]
		UiThemeFactory.style_primary_button(_gallery_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_GOLD, true)
	else:
		_gallery_btn.text = "GALLERY %d/%d [G]" % [found, total]
		UiThemeFactory.style_secondary_button(_gallery_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_GOLD.darkened(0.15), Color("#2A211A"))


func _refresh_shockwave(charge: float) -> void:
	_shockwave_bar.value = clampf(charge, 0.0, 1.0)
	if charge >= 0.999:
		_shockwave_btn.text = "SHOCKWAVE SLAM READY! [Space]"
		_shockwave_btn.disabled = false
		UiThemeFactory.style_primary_button(_shockwave_btn, 9, 12, 7, 12, UiThemeFactory.ACCENT_GOLD, true)
	else:
		_shockwave_btn.text = "SHOCKWAVE SLAM (%d%%)" % int(floor(charge * 100.0))
		_shockwave_btn.disabled = true
		UiThemeFactory.style_secondary_button(_shockwave_btn, 9, 12, 7, 11, UiThemeFactory.BORDER_SUBTLE, UiThemeFactory.BG_CARD)


func _refresh_economy_and_upgrades() -> void:
	_points_lbl.text = "%s PTS" % NumberFormatter.exact(GameState.points)
	_lifetime_lbl.text = "Total: %s • Coins: %d" % [NumberFormatter.compact(GameState.lifetime_points), GameState.total_coins_collected]

	for i in range(mini(_coin_tier_labels.size(), GameState.COIN_TIERS.size())):
		var short_name: String = str(GameState.COIN_TIERS[i]["short"]).split(" ")[1]
		var cnt: int = GameState.coins_by_tier[i]
		_coin_tier_labels[i].text = "%s: %d" % [short_name, cnt]

	# Shovel Tier Evolution card
	var cur_t: Dictionary = GameState.get_shovel_tier_data()
	_shovel_swatch.color = cur_t["blade_color"] as Color
	_shovel_name_lbl.text = "Tier %d/%d • %s" % [GameState.shovel_tier + 1, GameState.SHOVEL_TIERS.size(), str(cur_t["name"])]
	_shovel_sub_lbl.text = str(cur_t["subtitle"])

	if GameState.has_next_shovel_tier():
		var next_t: Dictionary = GameState.get_shovel_tier_data(GameState.shovel_tier + 1)
		var cost: float = GameState.get_next_shovel_tier_cost()
		var afford: bool = GameState.can_afford_next_shovel_tier()
		_shovel_evolve_btn.disabled = not afford
		_shovel_evolve_btn.text = "UPGRADE: %s  (%s PTS)" % [str(next_t["name"]), NumberFormatter.compact(cost)]
		if afford:
			UiThemeFactory.style_primary_button(_shovel_evolve_btn, 9, 12, 7, 12, UiThemeFactory.ACCENT_EMERALD, true)
		else:
			UiThemeFactory.style_secondary_button(_shovel_evolve_btn, 9, 12, 7, 11, UiThemeFactory.BORDER_SUBTLE, UiThemeFactory.BG_CARD)
	else:
		_shovel_evolve_btn.disabled = true
		_shovel_evolve_btn.text = "MAX SHOVEL TIER REACHED!"
		UiThemeFactory.style_secondary_button(_shovel_evolve_btn, 9, 12, 7, 11, UiThemeFactory.ACCENT_GOLD, Color("#2B2316"))

	_buy_mode_btn.text = "BUY: %s [B]" % GameState.get_buy_mode_label()
	UiThemeFactory.style_pill_toggle(_buy_mode_btn, true, UiThemeFactory.ACCENT_COPPER, 10, 10, 3)

	# 6 Upgrade cards
	for uc in _upgrade_cards:
		var uid: StringName = uc["id"]
		var lvl: int = GameState.get_upgrade_level(uid)
		var max_l: int = int(uc["max_level"])
		var lvl_lbl: Label = uc["lvl_lbl"]
		var btn: Button = uc["buy_btn"]
		var accent: Color = uc["accent"]

		lvl_lbl.text = "Lv.%d/%d" % [lvl, max_l]
		var prev: Dictionary = GameState.get_bulk_purchase_preview(uid)
		if bool(prev["maxed"]):
			btn.text = "MAXED"
			btn.disabled = true
			UiThemeFactory.style_secondary_button(btn, 8, 8, 4, 10, accent.darkened(0.3), Color("#231D1A"))
		else:
			var cnt: int = int(prev["count"])
			var cost: float = float(prev["cost"])
			var afford: bool = bool(prev["affordable"])
			btn.text = "+%d  %s" % [cnt, NumberFormatter.compact(cost)]
			btn.disabled = not afford
			if afford:
				UiThemeFactory.style_primary_button(btn, 8, 8, 4, 11, accent, accent.get_luminance() > 0.48)
			else:
				UiThemeFactory.style_secondary_button(btn, 8, 8, 4, 10, UiThemeFactory.BORDER_SUBTLE, UiThemeFactory.BG_MID)


# ===========================================================================
# Interactive Left Depth Gauge & Capsule Strata Ruler
# ===========================================================================

func _on_depth_gauge_input(event: InputEvent) -> void:
	if _arena == null or _is_any_modal_open():
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var pad_top: float = 26.0
			var pad_bot: float = 16.0
			var track_h: float = maxf(20.0, _depth_gauge.size.y - pad_top - pad_bot)
			var frac: float = clampf((mb.position.y - pad_top) / track_h, 0.0, 1.0)
			_arena.jump_camera_to_depth(frac * DigTerrain.MAX_DEPTH_M)


func _draw_depth_gauge() -> void:
	if _arena == null:
		return
	var w: float = _depth_gauge.size.x
	var h: float = _depth_gauge.size.y
	var pad_top: float = 26.0
	var pad_bot: float = 16.0
	var track_h: float = maxf(20.0, h - pad_top - pad_bot)
	var track_x: float = 12.0
	var track_w: float = 18.0
	var font: Font = ThemeDB.fallback_font

	_depth_gauge.draw_string(font, Vector2(6.0, 16.0), "DEPTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiThemeFactory.TEXT_MUTED)

	# Draw 6 colored geological strata bands along the depth bar
	for s in DigTerrain.STRATA:
		var y0: float = pad_top + (float(s["min_m"]) / DigTerrain.MAX_DEPTH_M) * track_h
		var y1: float = pad_top + (minf(float(s["max_m"]), DigTerrain.MAX_DEPTH_M) / DigTerrain.MAX_DEPTH_M) * track_h
		_depth_gauge.draw_rect(Rect2(track_x, y0, track_w, maxf(2.0, y1 - y0)), s["color"] as Color)

	_depth_gauge.draw_rect(Rect2(track_x, pad_top, track_w, track_h), UiThemeFactory.BORDER_STRONG, false, 1.5)

	# Camera viewport bracket
	var cam_rng: Vector2 = _arena.get_camera_depth_range()
	var cy0: float = pad_top + (cam_rng.x / DigTerrain.MAX_DEPTH_M) * track_h
	var cy1: float = pad_top + (cam_rng.y / DigTerrain.MAX_DEPTH_M) * track_h
	_depth_gauge.draw_rect(Rect2(track_x - 3.0, cy0, track_w + 6.0, maxf(8.0, cy1 - cy0)), Color(1.0, 0.94, 0.76, 0.18))
	_depth_gauge.draw_rect(Rect2(track_x - 3.0, cy0, track_w + 6.0, maxf(8.0, cy1 - cy0)), Color(1.0, 0.92, 0.70, 0.72), false, 1.4)

	# Meter tick labels
	for m in [0, 45, 90, 135, 180]:
		var my: float = pad_top + (float(m) / DigTerrain.MAX_DEPTH_M) * track_h
		_depth_gauge.draw_string(font, Vector2(track_x + track_w + 5.0, my + 4.0), "%dm" % m, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiThemeFactory.TEXT_MUTED)

	# Capsule depth markers!
	var markers: Array[Dictionary] = _arena.get_capsule_markers()
	for mk in markers:
		var dm: float = float(mk["depth_m"])
		var my: float = pad_top + (dm / DigTerrain.MAX_DEPTH_M) * track_h
		var state: int = int(mk["state"])
		var unlocked: bool = bool(mk["unlocked"])
		var accent: Color = mk["accent"]
		var cx: float = track_x + track_w * 0.5
		if state == DigArena.CAPSULE_STATE_COLLECTED:
			_depth_gauge.draw_circle(Vector2(cx, my), 3.6, UiThemeFactory.ACCENT_EMERALD)
		elif state == DigArena.CAPSULE_STATE_FREE:
			_depth_gauge.draw_circle(Vector2(cx, my), 6.2, UiThemeFactory.ACCENT_GOLD)
			_depth_gauge.draw_circle(Vector2(cx, my), 3.2, accent)
		else:
			var col: Color = accent if not unlocked else accent.darkened(0.35)
			_depth_gauge.draw_circle(Vector2(cx, my), 4.6, Color("#120E0C"))
			_depth_gauge.draw_circle(Vector2(cx, my), 3.4, col)

	# Live Shovel Depth Arrow Marker
	var sh_m: float = _arena.get_current_depth_m()
	var sh_y: float = pad_top + (sh_m / DigTerrain.MAX_DEPTH_M) * track_h
	var tri := PackedVector2Array([
		Vector2(track_x - 2.0, sh_y),
		Vector2(2.0, sh_y - 5.0),
		Vector2(2.0, sh_y + 5.0),
	])
	_depth_gauge.draw_colored_polygon(tri, UiThemeFactory.ACCENT_GOLD)
