extends Control
## Main active gameplay scene for Space Ship Idle Shooter (Starfall Arsenal).
## Left: Live deep-space idle shooter arena with boss bar, wave banners, unlock toasts, and Overdrive bar.
## Right: Command Dock with Next Gallery Unlock tracker, quick Bullet Type switcher, Upgrades & Arsenal tabs.

const SIDE_DOCK_WIDTH := 396.0

var _arena: SpaceArena
var _gallery_overlay: GalleryOverlay
var _settings_modal: SettingsModal

# Top HUD telemetry labels
var _pts_lbl: Label
var _total_pts_lbl: Label
var _dps_lbl: Label
var _wave_lbl: Label
var _wave_prev_btn: Button
var _wave_next_btn: Button
var _retry_boss_btn: Button
var _gallery_btn: Button
var _gallery_new_dot: PanelContainer

# Arena HUD overlays
var _boss_panel: PanelContainer
var _boss_name_lbl: Label
var _boss_hp_lbl: Label
var _boss_time_lbl: Label
var _boss_hp_bar: ProgressBar
var _boss_time_bar: ProgressBar

var _banner_panel: PanelContainer
var _banner_title_lbl: Label
var _banner_sub_lbl: Label
var _banner_timer: float = 0.0

var _toast_panel: PanelContainer
var _toast_thumb: TextureRect
var _toast_title_lbl: Label
var _toast_sub_lbl: Label
var _toast_btn: Button
var _toast_queue: Array[int] = []
var _toast_active_index: int = -1
var _toast_timer: float = 0.0

var _wave_prog_lbl: Label
var _wave_prog_bar: ProgressBar
var _combo_lbl: Label
var _mode_lbl: Label
var _fire_cd_bar: ProgressBar
var _fire_cd_lbl: Label
var _od_btn: Button
var _od_bar: ProgressBar
var _od_auto_btn: Button

# Right Command Dock — Next Gallery Image Progress card
var _next_gal_panel: PanelContainer
var _next_gal_thumb: TextureRect
var _next_gal_lock: ColorRect
var _next_gal_title: Label
var _next_gal_sub: Label
var _next_gal_bar: ProgressBar
var _next_gal_pct: Label
var _next_gal_btn: Button

# Right Command Dock — Quick Bullet Strip + Tabs
var _quick_bullet_btns: Dictionary = {}
var _active_tab: StringName = &"upgrades"
var _tab_upgrades_btn: Button
var _tab_bullets_btn: Button
var _buy_mode_btn: Button
var _upgrades_scroll: ScrollContainer
var _bullets_scroll: ScrollContainer
var _mastery_lbl: Label

var _upgrade_cards: Dictionary = {}
var _bullet_cards: Dictionary = {}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_layout()
	_connect_signals()
	_refresh_economy_ui()
	_refresh_upgrade_cards()
	_refresh_bullet_ui()
	_refresh_next_gallery_card()
	_refresh_gallery_button()
	UiThemeFactory.style_progress_bar(_fire_cd_bar, GameState.get_bullet_def()["color"])


func _process(delta: float) -> void:
	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			_banner_panel.visible = false
		elif _banner_timer < 0.35:
			_banner_panel.modulate.a = clampf(_banner_timer / 0.35, 0.0, 1.0)
		else:
			_banner_panel.modulate.a = 1.0

	if _toast_active_index != -1:
		_toast_timer -= delta
		if _toast_timer <= 0.0:
			_toast_active_index = -1
			_toast_panel.visible = false
			_pump_toast_queue()
		elif _toast_timer < 0.45:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.45, 0.0, 1.0)
		else:
			_toast_panel.modulate.a = 1.0


func _unhandled_input(event: InputEvent) -> void:
	if _gallery_overlay.visible or _settings_modal.visible:
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return
		match k.keycode:
			KEY_SPACE:
				if not _arena.trigger_overdrive():
					SfxPlayer.play_cant_afford()
				get_viewport().set_input_as_handled()
			KEY_B:
				GameState.cycle_buy_mode()
				SfxPlayer.play_ui_click()
				get_viewport().set_input_as_handled()
			KEY_G:
				SfxPlayer.play_ui_click()
				_gallery_overlay.open_gallery()
				get_viewport().set_input_as_handled()
			KEY_TAB:
				SfxPlayer.play_ui_click()
				_set_dock_tab(&"bullets" if _active_tab == &"upgrades" else &"upgrades")
				get_viewport().set_input_as_handled()
			KEY_ESCAPE:
				SfxPlayer.play_ui_click()
				GameState.go_to_menu(&"home")
				get_viewport().set_input_as_handled()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
				var idx: int = k.keycode - KEY_1
				if idx >= 0 and idx < GameState.UPGRADE_ORDER.size():
					_buy_upgrade(GameState.UPGRADE_ORDER[idx])
					get_viewport().set_input_as_handled()
			KEY_Q:
				_cycle_unlocked_bullet(-1)
				get_viewport().set_input_as_handled()
			KEY_E:
				_cycle_unlocked_bullet(1)
				get_viewport().set_input_as_handled()


func _connect_signals() -> void:
	GameState.points_changed.connect(_on_points_changed)
	GameState.upgrade_purchased.connect(_on_upgrade_purchased)
	GameState.bullet_unlocked.connect(_on_bullet_unlocked)
	GameState.bullet_equipped.connect(_on_bullet_equipped)
	GameState.gallery_unlocked.connect(_on_gallery_unlocked)
	GameState.gallery_viewed.connect(func(_i: int) -> void: _refresh_gallery_button())
	GameState.wave_changed.connect(_on_wave_changed)
	GameState.settings_changed.connect(_on_settings_changed)


func _build_layout() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UiThemeFactory.BG_VOID
	add_child(bg)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 10)
	outer.add_theme_constant_override("margin_right", 10)
	outer.add_theme_constant_override("margin_top", 10)
	outer.add_theme_constant_override("margin_bottom", 10)
	add_child(outer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	outer.add_child(root_vb)

	_build_top_bar(root_vb)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root_vb.add_child(body)

	_build_arena_column(body)
	_build_command_dock(body)

	# Full-screen shared overlays (idle ship keeps auto-fighting behind them!)
	_gallery_overlay = GalleryOverlay.new()
	_gallery_overlay.setup(true, false)
	_gallery_overlay.visible = false
	add_child(_gallery_overlay)

	_settings_modal = SettingsModal.new()
	_settings_modal.progress_reset.connect(func() -> void:
		_arena.start_wave(1, false)
		_refresh_economy_ui()
		_refresh_upgrade_cards()
		_refresh_bullet_ui()
		_refresh_next_gallery_card()
		_refresh_gallery_button()
	)
	add_child(_settings_modal)


func _build_top_bar(parent: VBoxContainer) -> void:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0.0, 56.0)
	bar.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_DARK, UiThemeFactory.BORDER_SUBTLE, 13, 1, 10, 14, 7)
	)
	parent.add_child(bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	bar.add_child(hb)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	UiThemeFactory.style_secondary_button(menu_btn, 9, 12, 6, 12, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_PANEL)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu(&"home")
	)
	hb.add_child(menu_btn)

	# Spendable Points Pill
	var pts_card := _make_stat_pill("POINTS (SPEND)", UiThemeFactory.ACCENT_EMERALD)
	_pts_lbl = pts_card["value"]
	hb.add_child(pts_card["node"])

	# Lifetime Total Points Pill (Unlocks the 10 Gallery Images!)
	var tot_card := _make_stat_pill("TOTAL POINTS (GALLERY)", UiThemeFactory.ACCENT_GOLD)
	_total_pts_lbl = tot_card["value"]
	hb.add_child(tot_card["node"])

	# Live DPS Pill
	var dps_card := _make_stat_pill("FIREPOWER", UiThemeFactory.ACCENT_CYAN)
	_dps_lbl = dps_card["value"]
	hb.add_child(dps_card["node"])

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sp)

	# Wave selector strip
	var wave_panel := PanelContainer.new()
	wave_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 10, 1, 0, 8, 4))
	hb.add_child(wave_panel)

	var whb := HBoxContainer.new()
	whb.add_theme_constant_override("separation", 6)
	wave_panel.add_child(whb)

	_wave_prev_btn = Button.new()
	_wave_prev_btn.text = "<"
	UiThemeFactory.style_secondary_button(_wave_prev_btn, 7, 8, 2, 12, UiThemeFactory.BORDER_SUBTLE, UiThemeFactory.BG_CARD)
	_wave_prev_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_arena.step_wave(-1)
	)
	whb.add_child(_wave_prev_btn)

	_wave_lbl = Label.new()
	_wave_lbl.custom_minimum_size = Vector2(96.0, 0.0)
	_wave_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wave_lbl.add_theme_font_size_override("font_size", 13)
	_wave_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	whb.add_child(_wave_lbl)

	_wave_next_btn = Button.new()
	_wave_next_btn.text = ">"
	UiThemeFactory.style_secondary_button(_wave_next_btn, 7, 8, 2, 12, UiThemeFactory.BORDER_SUBTLE, UiThemeFactory.BG_CARD)
	_wave_next_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_arena.step_wave(1)
	)
	whb.add_child(_wave_next_btn)

	_retry_boss_btn = Button.new()
	_retry_boss_btn.text = "RETRY BOSS"
	_retry_boss_btn.visible = false
	UiThemeFactory.style_primary_button(_retry_boss_btn, 9, 12, 6, 12, UiThemeFactory.ACCENT_CORAL, false)
	_retry_boss_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_arena.challenge_boss_wave()
	)
	hb.add_child(_retry_boss_btn)

	# Gallery Button with unseen badge
	var gal_wrap := Control.new()
	gal_wrap.custom_minimum_size = Vector2(146.0, 38.0)
	hb.add_child(gal_wrap)

	_gallery_btn = Button.new()
	_gallery_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gallery_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gallery_overlay.open_gallery()
	)
	gal_wrap.add_child(_gallery_btn)

	_gallery_new_dot = UiThemeFactory.make_badge("NEW", UiThemeFactory.ACCENT_GOLD, UiThemeFactory.TEXT_DARK, 9, 6, 1)
	_gallery_new_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gallery_new_dot.position = Vector2(106.0, -5.0)
	_gallery_new_dot.visible = false
	gal_wrap.add_child(_gallery_new_dot)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	UiThemeFactory.style_secondary_button(set_btn, 9, 12, 6, 12, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_PANEL)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	hb.add_child(set_btn)


func _make_stat_pill(caption: String, accent: Color) -> Dictionary:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(UiThemeFactory.BG_PANEL, accent, UiThemeFactory.BORDER_SUBTLE, 9, 3, 12, 4))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	pc.add_child(vb)

	var cap := Label.new()
	cap.text = caption
	cap.add_theme_font_size_override("font_size", 9)
	cap.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(cap)

	var val := Label.new()
	val.text = "0"
	val.add_theme_font_size_override("font_size", 16)
	val.add_theme_color_override("font_color", accent.lightened(0.20))
	vb.add_child(val)
	return {"node": pc, "value": val}


func _build_arena_column(parent: HBoxContainer) -> void:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	parent.add_child(col)

	var arena_frame := PanelContainer.new()
	arena_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena_frame.clip_contents = true
	arena_frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_VOID, UiThemeFactory.BORDER_STRONG, 14, 1, 14, 0, 0))
	col.add_child(arena_frame)

	var stack := Control.new()
	stack.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.clip_contents = true
	arena_frame.add_child(stack)

	_arena = SpaceArena.new()
	_arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	_arena.status_updated.connect(_on_arena_status)
	_arena.banner_requested.connect(_show_banner)
	stack.add_child(_arena)

	# Boss HP & Countdown Bar (top center inside arena)
	_boss_panel = PanelContainer.new()
	_boss_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_panel.offset_left = -220.0
	_boss_panel.offset_right = 220.0
	_boss_panel.offset_top = 14.0
	_boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_panel.visible = false
	_boss_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.11, 0.05, 0.10, 0.90), UiThemeFactory.ACCENT_CORAL, 12, 2, 12, 14, 8))
	stack.add_child(_boss_panel)

	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(bvb)

	var btop := HBoxContainer.new()
	bvb.add_child(btop)

	_boss_name_lbl = Label.new()
	_boss_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_name_lbl.add_theme_font_size_override("font_size", 13)
	_boss_name_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	btop.add_child(_boss_name_lbl)

	_boss_hp_lbl = Label.new()
	_boss_hp_lbl.add_theme_font_size_override("font_size", 12)
	_boss_hp_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	btop.add_child(_boss_hp_lbl)

	_boss_hp_bar = ProgressBar.new()
	_boss_hp_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_boss_hp_bar.max_value = 1.0
	UiThemeFactory.style_progress_bar(_boss_hp_bar, UiThemeFactory.ACCENT_CORAL, Color("#1A0810"), 999, Color("#7A2B3F"))
	bvb.add_child(_boss_hp_bar)

	var bt_row := HBoxContainer.new()
	bt_row.add_theme_constant_override("separation", 8)
	bvb.add_child(bt_row)

	_boss_time_bar = ProgressBar.new()
	_boss_time_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_time_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_boss_time_bar.custom_minimum_size = Vector2(0.0, 5.0)
	_boss_time_bar.max_value = 1.0
	UiThemeFactory.style_progress_bar(_boss_time_bar, UiThemeFactory.ACCENT_GOLD, Color("#120E08"), 999, Color("#5C4A22"))
	bt_row.add_child(_boss_time_bar)

	_boss_time_lbl = Label.new()
	_boss_time_lbl.add_theme_font_size_override("font_size", 10)
	_boss_time_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	bt_row.add_child(_boss_time_lbl)

	# Wave / Overdrive floating banner
	_banner_panel = PanelContainer.new()
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_banner_panel.offset_left = -205.0
	_banner_panel.offset_right = 205.0
	_banner_panel.offset_top = 88.0
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner_panel.visible = false
	stack.add_child(_banner_panel)

	var ban_vb := VBoxContainer.new()
	ban_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	ban_vb.add_theme_constant_override("separation", 2)
	_banner_panel.add_child(ban_vb)

	_banner_title_lbl = Label.new()
	_banner_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_title_lbl.add_theme_font_size_override("font_size", 18)
	ban_vb.add_child(_banner_title_lbl)

	_banner_sub_lbl = Label.new()
	_banner_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_sub_lbl.add_theme_font_size_override("font_size", 12)
	_banner_sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	ban_vb.add_child(_banner_sub_lbl)

	# Celebratory Clickable Gallery Unlock Toast (top-right inside arena!)
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_toast_panel.offset_left = -336.0
	_toast_panel.offset_right = -14.0
	_toast_panel.offset_top = 14.0
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.08, 0.12, 0.24, 0.96), UiThemeFactory.ACCENT_GOLD, 13, 2, 18, 11, 9)
	)
	stack.add_child(_toast_panel)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 10)
	_toast_panel.add_child(thb)

	var thumb_box := PanelContainer.new()
	thumb_box.custom_minimum_size = Vector2(68.0, 46.0)
	thumb_box.clip_contents = true
	thumb_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#050811"), UiThemeFactory.ACCENT_GOLD, 7, 1, 0, 0, 0))
	thb.add_child(thumb_box)

	_toast_thumb = TextureRect.new()
	_toast_thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
	_toast_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_toast_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_box.add_child(_toast_thumb)

	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tvb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tvb.add_theme_constant_override("separation", 1)
	thb.add_child(tvb)

	var tkick := Label.new()
	tkick.text = "GALLERY IMAGE UNLOCKED!"
	tkick.add_theme_font_size_override("font_size", 10)
	tkick.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	tvb.add_child(tkick)

	_toast_title_lbl = Label.new()
	_toast_title_lbl.add_theme_font_size_override("font_size", 13)
	_toast_title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	_toast_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tvb.add_child(_toast_title_lbl)

	_toast_sub_lbl = Label.new()
	_toast_sub_lbl.add_theme_font_size_override("font_size", 10)
	_toast_sub_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
	tvb.add_child(_toast_sub_lbl)

	_toast_btn = Button.new()
	_toast_btn.text = "VIEW"
	_toast_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiThemeFactory.style_primary_button(_toast_btn, 8, 12, 6, 11, UiThemeFactory.ACCENT_GOLD, true)
	_toast_btn.pressed.connect(func() -> void:
		if _toast_active_index >= 0:
			var idx := _toast_active_index
			SfxPlayer.play_ui_click()
			_toast_active_index = -1
			_toast_panel.visible = false
			_gallery_overlay.open_gallery(idx)
			_pump_toast_queue()
	)
	thb.add_child(_toast_btn)

	# Subtle corner combo & autopilot readout
	var top_left_info := VBoxContainer.new()
	top_left_info.offset_left = 14.0
	top_left_info.offset_top = 12.0
	top_left_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_left_info.add_theme_constant_override("separation", 3)
	stack.add_child(top_left_info)

	_mode_lbl = Label.new()
	_mode_lbl.text = "AUTO-PILOT  •  Click/Drag to steer & focus fire"
	_mode_lbl.add_theme_font_size_override("font_size", 11)
	_mode_lbl.add_theme_color_override("font_color", Color(0.75, 0.85, 1.0, 0.72))
	top_left_info.add_child(_mode_lbl)

	_combo_lbl = Label.new()
	_combo_lbl.text = ""
	_combo_lbl.add_theme_font_size_override("font_size", 13)
	_combo_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	top_left_info.add_child(_combo_lbl)

	# Bottom Combat Telemetry Strip (Wave Progress, Shot Cooldown Gauge, Overdrive Trigger)
	var foot := PanelContainer.new()
	foot.custom_minimum_size = Vector2(0.0, 58.0)
	foot.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_DARK, UiThemeFactory.BORDER_SUBTLE, 13, 1, 8, 14, 8))
	col.add_child(foot)

	var fhb := HBoxContainer.new()
	fhb.add_theme_constant_override("separation", 14)
	foot.add_child(fhb)

	# Wave progress
	var wp_vb := VBoxContainer.new()
	wp_vb.custom_minimum_size = Vector2(150.0, 0.0)
	wp_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wp_vb.add_theme_constant_override("separation", 4)
	fhb.add_child(wp_vb)

	_wave_prog_lbl = Label.new()
	_wave_prog_lbl.text = "WAVE 1  •  0/7"
	_wave_prog_lbl.add_theme_font_size_override("font_size", 11)
	_wave_prog_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	wp_vb.add_child(_wave_prog_lbl)

	_wave_prog_bar = ProgressBar.new()
	_wave_prog_bar.custom_minimum_size = Vector2(0.0, 8.0)
	_wave_prog_bar.max_value = 1.0
	UiThemeFactory.style_progress_bar(_wave_prog_bar, UiThemeFactory.ACCENT_EMERALD)
	wp_vb.add_child(_wave_prog_bar)

	# Shot Cooldown live meter
	var cd_vb := VBoxContainer.new()
	cd_vb.custom_minimum_size = Vector2(150.0, 0.0)
	cd_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cd_vb.add_theme_constant_override("separation", 4)
	fhb.add_child(cd_vb)

	_fire_cd_lbl = Label.new()
	_fire_cd_lbl.text = "SHOT CD: 0.62s"
	_fire_cd_lbl.add_theme_font_size_override("font_size", 11)
	_fire_cd_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	cd_vb.add_child(_fire_cd_lbl)

	_fire_cd_bar = ProgressBar.new()
	_fire_cd_bar.custom_minimum_size = Vector2(0.0, 8.0)
	_fire_cd_bar.max_value = 1.0
	UiThemeFactory.style_progress_bar(_fire_cd_bar, UiThemeFactory.ACCENT_CYAN)
	cd_vb.add_child(_fire_cd_bar)

	# Overdrive Hyper-Barrage Bar + Trigger + Auto toggle
	var od_vb := VBoxContainer.new()
	od_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	od_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	od_vb.add_theme_constant_override("separation", 4)
	fhb.add_child(od_vb)

	var od_top := HBoxContainer.new()
	od_top.add_theme_constant_override("separation", 8)
	od_vb.add_child(od_top)

	_od_btn = Button.new()
	_od_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_od_btn.text = "OVERDRIVE [Space]"
	_od_btn.pressed.connect(func() -> void:
		if not _arena.trigger_overdrive():
			SfxPlayer.play_cant_afford()
	)
	od_top.add_child(_od_btn)

	_od_auto_btn = Button.new()
	_od_auto_btn.text = "AUTO"
	_od_auto_btn.tooltip_text = "Auto-activate Overdrive when cooldown finishes"
	_od_auto_btn.pressed.connect(func() -> void:
		GameState.toggle_setting(&"auto_overdrive")
		SfxPlayer.play_ui_click()
	)
	od_top.add_child(_od_auto_btn)

	_od_bar = ProgressBar.new()
	_od_bar.custom_minimum_size = Vector2(0.0, 7.0)
	_od_bar.max_value = 1.0
	UiThemeFactory.style_progress_bar(_od_bar, UiThemeFactory.ACCENT_GOLD)
	od_vb.add_child(_od_bar)


func _build_command_dock(parent: HBoxContainer) -> void:
	var dock := PanelContainer.new()
	dock.custom_minimum_size = Vector2(SIDE_DOCK_WIDTH, 0.0)
	dock.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_DARK, UiThemeFactory.BORDER_SUBTLE, 14, 1, 12, 12, 12))
	parent.add_child(dock)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 9)
	dock.add_child(dvb)

	# 1) Next Gallery Image Unlock Tracker Card
	_next_gal_panel = PanelContainer.new()
	_next_gal_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(UiThemeFactory.BG_PANEL, UiThemeFactory.ACCENT_GOLD, UiThemeFactory.BORDER_STRONG, 11, 4, 10, 8))
	dvb.add_child(_next_gal_panel)

	var ngh := HBoxContainer.new()
	ngh.add_theme_constant_override("separation", 10)
	_next_gal_panel.add_child(ngh)

	var thumb_wrap := PanelContainer.new()
	thumb_wrap.custom_minimum_size = Vector2(66.0, 44.0)
	thumb_wrap.clip_contents = true
	thumb_wrap.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#050914"), UiThemeFactory.BORDER_STRONG, 7, 1, 0, 0, 0))
	ngh.add_child(thumb_wrap)

	var ts := Control.new()
	ts.set_anchors_preset(Control.PRESET_FULL_RECT)
	ts.clip_contents = true
	thumb_wrap.add_child(ts)

	_next_gal_thumb = TextureRect.new()
	_next_gal_thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
	_next_gal_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_next_gal_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	ts.add_child(_next_gal_thumb)

	_next_gal_lock = ColorRect.new()
	_next_gal_lock.set_anchors_preset(Control.PRESET_FULL_RECT)
	_next_gal_lock.color = Color(0.03, 0.05, 0.13, 0.92)
	ts.add_child(_next_gal_lock)

	var qlbl := Label.new()
	qlbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	qlbl.text = "?"
	qlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qlbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	qlbl.add_theme_font_size_override("font_size", 20)
	qlbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	_next_gal_lock.add_child(qlbl)

	var ngv := VBoxContainer.new()
	ngv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ngv.add_theme_constant_override("separation", 3)
	ngh.add_child(ngv)

	var ng_top := HBoxContainer.new()
	ngv.add_child(ng_top)

	_next_gal_title = Label.new()
	_next_gal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_gal_title.add_theme_font_size_override("font_size", 11)
	_next_gal_title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	_next_gal_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ng_top.add_child(_next_gal_title)

	_next_gal_pct = Label.new()
	_next_gal_pct.add_theme_font_size_override("font_size", 11)
	_next_gal_pct.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	ng_top.add_child(_next_gal_pct)

	_next_gal_bar = ProgressBar.new()
	_next_gal_bar.custom_minimum_size = Vector2(0.0, 7.0)
	_next_gal_bar.max_value = 1.0
	UiThemeFactory.style_progress_bar(_next_gal_bar, UiThemeFactory.ACCENT_GOLD)
	ngv.add_child(_next_gal_bar)

	var ng_bot := HBoxContainer.new()
	ngv.add_child(ng_bot)

	_next_gal_sub = Label.new()
	_next_gal_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next_gal_sub.add_theme_font_size_override("font_size", 10)
	_next_gal_sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	ng_bot.add_child(_next_gal_sub)

	_next_gal_btn = Button.new()
	_next_gal_btn.text = "OPEN"
	UiThemeFactory.style_secondary_button(_next_gal_btn, 6, 8, 1, 9, UiThemeFactory.ACCENT_GOLD, Color("#241F12"))
	_next_gal_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gallery_overlay.open_gallery()
	)
	ng_bot.add_child(_next_gal_btn)

	# 2) Always-Visible Quick Bullet Type Switcher Strip (Q / E or 1-click!)
	var ammo_box := VBoxContainer.new()
	ammo_box.add_theme_constant_override("separation", 4)
	dvb.add_child(ammo_box)

	var ammo_head := HBoxContainer.new()
	ammo_box.add_child(ammo_head)

	var ammo_lbl := Label.new()
	ammo_lbl.text = "ACTIVE BULLET TYPE  [Q / E]"
	ammo_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ammo_lbl.add_theme_font_size_override("font_size", 10)
	ammo_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	ammo_head.add_child(ammo_lbl)

	var ammo_row := HBoxContainer.new()
	ammo_row.add_theme_constant_override("separation", 4)
	ammo_box.add_child(ammo_row)

	for bid in GameState.BULLET_ORDER:
		var def: Dictionary = GameState.BULLET_DEFS[bid]
		var btn := Button.new()
		btn.text = def["short"]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.tooltip_text = "%s — %s" % [def["title"], def["summary"]]
		var bid_copy: StringName = bid
		btn.pressed.connect(func() -> void: _on_quick_bullet_pressed(bid_copy))
		ammo_row.add_child(btn)
		_quick_bullet_btns[bid] = btn

	# 3) Dock Tabs (Upgrades | Bullet Arsenal) + Buy Mode (x1 / x5 / MAX)
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	dvb.add_child(tab_row)

	_tab_upgrades_btn = Button.new()
	_tab_upgrades_btn.text = "UPGRADES"
	_tab_upgrades_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_upgrades_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_set_dock_tab(&"upgrades")
	)
	tab_row.add_child(_tab_upgrades_btn)

	_tab_bullets_btn = Button.new()
	_tab_bullets_btn.text = "BULLETS (1/6)"
	_tab_bullets_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_bullets_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_set_dock_tab(&"bullets")
	)
	tab_row.add_child(_tab_bullets_btn)

	_buy_mode_btn = Button.new()
	_buy_mode_btn.custom_minimum_size = Vector2(62.0, 0.0)
	_buy_mode_btn.tooltip_text = "Cycle bulk purchase mode [B]"
	_buy_mode_btn.pressed.connect(func() -> void:
		GameState.cycle_buy_mode()
		SfxPlayer.play_ui_click()
	)
	tab_row.add_child(_buy_mode_btn)

	# 4) Upgrades Scroll Area
	_upgrades_scroll = ScrollContainer.new()
	_upgrades_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_upgrades_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dvb.add_child(_upgrades_scroll)

	var up_list := VBoxContainer.new()
	up_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_list.add_theme_constant_override("separation", 7)
	_upgrades_scroll.add_child(up_list)

	for i in range(GameState.UPGRADE_ORDER.size()):
		var uid: StringName = GameState.UPGRADE_ORDER[i]
		up_list.add_child(_build_upgrade_card(uid, i + 1))

	# 5) Bullet Types Arsenal Scroll Area
	_bullets_scroll = ScrollContainer.new()
	_bullets_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bullets_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bullets_scroll.visible = false
	dvb.add_child(_bullets_scroll)

	var b_list := VBoxContainer.new()
	b_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_list.add_theme_constant_override("separation", 8)
	_bullets_scroll.add_child(b_list)

	var mastery_card := PanelContainer.new()
	mastery_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#121D38"), UiThemeFactory.ACCENT_VIOLET, 9, 1, 0, 10, 6))
	_mastery_lbl = Label.new()
	_mastery_lbl.add_theme_font_size_override("font_size", 11)
	_mastery_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_VIOLET.lightened(0.25))
	_mastery_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mastery_card.add_child(_mastery_lbl)
	b_list.add_child(mastery_card)

	for bid in GameState.BULLET_ORDER:
		b_list.add_child(_build_bullet_card(bid))

	_set_dock_tab(&"upgrades")


func _build_upgrade_card(uid: StringName, hotkey_num: int) -> PanelContainer:
	var def: Dictionary = GameState.UPGRADE_DEFS[uid]
	var accent: Color = def["accent"]

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(UiThemeFactory.BG_CARD, accent, UiThemeFactory.BORDER_SUBTLE, 10, 4, 10, 8))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 9)
	card.add_child(hb)

	# Badge icon column
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(44.0, 44.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(accent.darkened(0.72), accent, 9, 1, 0, 2, 2))
	hb.add_child(badge)

	var bvb := VBoxContainer.new()
	bvb.alignment = BoxContainer.ALIGNMENT_CENTER
	bvb.add_theme_constant_override("separation", 0)
	badge.add_child(bvb)

	var tag_lbl := Label.new()
	tag_lbl.text = def["tag"]
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 11)
	tag_lbl.add_theme_color_override("font_color", accent.lightened(0.28))
	bvb.add_child(tag_lbl)

	var key_lbl := Label.new()
	key_lbl.text = "[%d]" % hotkey_num
	key_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_lbl.add_theme_font_size_override("font_size", 9)
	key_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	bvb.add_child(key_lbl)

	# Center details
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hb.add_child(info)

	var top := HBoxContainer.new()
	info.add_child(top)

	var name_lbl := Label.new()
	name_lbl.text = def["title"]
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	top.add_child(name_lbl)

	var lv_lbl := Label.new()
	lv_lbl.add_theme_font_size_override("font_size", 10)
	lv_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	top.add_child(lv_lbl)

	var stat_lbl := Label.new()
	stat_lbl.add_theme_font_size_override("font_size", 11)
	stat_lbl.add_theme_color_override("font_color", accent.lightened(0.25))
	info.add_child(stat_lbl)

	var lv_bar := ProgressBar.new()
	lv_bar.custom_minimum_size = Vector2(0.0, 4.0)
	lv_bar.max_value = float(def["max_level"])
	UiThemeFactory.style_progress_bar(lv_bar, accent, Color("#0A1020"), 999, Color("#1E2B4C"))
	info.add_child(lv_bar)

	# Buy button
	var buy_btn := Button.new()
	buy_btn.custom_minimum_size = Vector2(88.0, 42.0)
	buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var uid_copy: StringName = uid
	buy_btn.pressed.connect(func() -> void: _buy_upgrade(uid_copy))
	hb.add_child(buy_btn)

	card.tooltip_text = def["desc"]
	_upgrade_cards[uid] = {
		"card": card,
		"lv_lbl": lv_lbl,
		"stat_lbl": stat_lbl,
		"lv_bar": lv_bar,
		"buy_btn": buy_btn,
		"accent": accent,
	}
	return card


func _build_bullet_card(bid: StringName) -> PanelContainer:
	var def: Dictionary = GameState.BULLET_DEFS[bid]
	var col: Color = def["color"]

	var card := PanelContainer.new()
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	card.add_child(hb)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(54.0, 54.0)
	icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_frame.clip_contents = true
	icon_frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#0A1022"), col, 10, 1, 0, 0, 0))
	hb.add_child(icon_frame)

	var icon := BulletIcon.new()
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_frame.add_child(icon)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hb.add_child(info)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	info.add_child(top)

	var title := Label.new()
	title.text = "T%d  %s" % [int(def["tier"]), def["title"]]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	top.add_child(title)

	var mult_lbl := Label.new()
	mult_lbl.text = "%.2fx DMG  •  %.2fx CD" % [float(def["dmg_mult"]), float(def["cd_mult"])]
	mult_lbl.add_theme_font_size_override("font_size", 10)
	mult_lbl.add_theme_color_override("font_color", col.lightened(0.25))
	info.add_child(mult_lbl)

	var desc := Label.new()
	desc.text = def["summary"]
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 10)
	desc.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	info.add_child(desc)

	var mech := Label.new()
	mech.text = def["mechanic"]
	mech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mech.add_theme_font_size_override("font_size", 9)
	mech.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	info.add_child(mech)

	var act_btn := Button.new()
	act_btn.custom_minimum_size = Vector2(88.0, 44.0)
	act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bid_copy: StringName = bid
	act_btn.pressed.connect(func() -> void: _activate_bullet(bid_copy))
	hb.add_child(act_btn)

	_bullet_cards[bid] = {
		"card": card,
		"icon": icon,
		"btn": act_btn,
		"color": col,
	}
	return card


func _set_dock_tab(tab: StringName) -> void:
	_active_tab = tab
	_upgrades_scroll.visible = (tab == &"upgrades")
	_bullets_scroll.visible = (tab == &"bullets")
	_buy_mode_btn.visible = (tab == &"upgrades")
	_refresh_tab_styles()


func _refresh_tab_styles() -> void:
	var unlocked_b: int = GameState.get_unlocked_bullet_count()
	var can_buy_b: bool = GameState.can_afford_any_bullet()
	_tab_bullets_btn.text = "BULLETS (%d/%d)%s" % [unlocked_b, GameState.BULLET_ORDER.size(), " !" if can_buy_b else ""]
	UiThemeFactory.style_pill_toggle(_tab_upgrades_btn, _active_tab == &"upgrades", UiThemeFactory.ACCENT_CYAN, 12, 10, 6)
	var b_accent: Color = UiThemeFactory.ACCENT_GOLD if can_buy_b else UiThemeFactory.ACCENT_VIOLET
	UiThemeFactory.style_pill_toggle(_tab_bullets_btn, _active_tab == &"bullets", b_accent, 12, 10, 6)
	_buy_mode_btn.text = GameState.get_buy_mode_label()
	UiThemeFactory.style_secondary_button(_buy_mode_btn, 999, 10, 6, 11, UiThemeFactory.ACCENT_GOLD, Color("#1D233B"))


func _buy_upgrade(uid: StringName) -> void:
	var bought: int = GameState.purchase_upgrade(uid)
	if bought > 0:
		SfxPlayer.play_upgrade()
		_arena.on_upgrade_bought(uid)
	else:
		SfxPlayer.play_cant_afford()


func _on_quick_bullet_pressed(bid: StringName) -> void:
	if GameState.is_bullet_unlocked(bid):
		_activate_bullet(bid)
		return
	var cost: float = float(GameState.BULLET_DEFS[bid]["cost"])
	if GameState.points + 0.001 >= cost:
		_activate_bullet(bid)
	else:
		SfxPlayer.play_ui_click()
		_set_dock_tab(&"bullets")


func _activate_bullet(bid: StringName) -> void:
	var res: StringName = GameState.unlock_or_equip_bullet(bid)
	match res:
		&"unlocked":
			var title: String = GameState.BULLET_DEFS[bid]["title"]
			var col: Color = GameState.BULLET_DEFS[bid]["color"]
			SfxPlayer.play_weapon_unlock()
			_arena.on_weapon_changed()
			_show_banner("WEAPON UNLOCKED: %s" % title.to_upper(), "Equipped  •  +20% Permanent Arsenal Mastery Damage!", col, 2.3)
		&"equipped":
			SfxPlayer.play_ui_click()
			_arena.on_weapon_changed()
		&"cant_afford":
			SfxPlayer.play_cant_afford()


func _cycle_unlocked_bullet(step: int) -> void:
	var unlocked: Array[StringName] = []
	for bid in GameState.BULLET_ORDER:
		if GameState.is_bullet_unlocked(bid):
			unlocked.append(bid)
	if unlocked.size() <= 1:
		return
	var idx: int = unlocked.find(GameState.active_bullet)
	if idx == -1:
		idx = 0
	var next_bid: StringName = unlocked[posmod(idx + step, unlocked.size())]
	_activate_bullet(next_bid)


# ---------------------------------------------------------------------------
# UI Refresh & Signal Handlers
# ---------------------------------------------------------------------------

func _refresh_economy_ui() -> void:
	_pts_lbl.text = NumberFormatter.compact(GameState.points)
	_total_pts_lbl.text = NumberFormatter.compact(GameState.lifetime_points)
	_wave_lbl.text = "WAVE %d" % GameState.current_wave
	_wave_prev_btn.disabled = (GameState.current_wave <= 1)
	_wave_next_btn.disabled = (GameState.current_wave >= GameState.highest_wave)
	_retry_boss_btn.visible = (GameState.boss_farm_hold_wave > 0 and GameState.current_wave < GameState.boss_farm_hold_wave)
	if _retry_boss_btn.visible:
		_retry_boss_btn.text = "BOSS W%d" % GameState.boss_farm_hold_wave
	UiThemeFactory.style_pill_toggle(_od_auto_btn, GameState.auto_overdrive, UiThemeFactory.ACCENT_GOLD, 10, 10, 4)


func _refresh_upgrade_cards() -> void:
	for uid in GameState.UPGRADE_ORDER:
		var c: Dictionary = _upgrade_cards[uid]
		var lv: int = GameState.get_upgrade_level(uid)
		var max_lv: int = GameState.get_upgrade_max_level(uid)
		var quote: Dictionary = GameState.get_bulk_purchase_quote(uid)
		var maxed: bool = bool(quote["maxed"])
		var afford: bool = bool(quote["affordable"])
		var count: int = int(quote["count"])
		var cost: float = float(quote["cost"])
		var accent: Color = c["accent"]

		c["lv_lbl"].text = "Lv %d / %d" % [lv, max_lv]
		c["lv_bar"].value = float(lv)
		c["stat_lbl"].text = GameState.get_upgrade_stat_preview(uid, count)

		var btn: Button = c["buy_btn"]
		if maxed:
			btn.text = "MAXED"
			btn.disabled = true
			UiThemeFactory.style_secondary_button(btn, 9, 8, 4, 11, UiThemeFactory.ACCENT_EMERALD, Color("#102920"))
		else:
			var prefix: String = "+%d\n" % count if count > 1 else ""
			btn.text = "%s%s" % [prefix, NumberFormatter.compact(cost)]
			btn.disabled = not afford
			if afford:
				UiThemeFactory.style_primary_button(btn, 9, 6, 4, 12 if count == 1 else 10, accent, accent.get_luminance() > 0.45)
			else:
				UiThemeFactory.style_secondary_button(btn, 9, 6, 4, 12 if count == 1 else 10, UiThemeFactory.BORDER_SUBTLE, Color("#121A30"))
	_refresh_tab_styles()


func _refresh_bullet_ui() -> void:
	var unlocked_cnt: int = GameState.get_unlocked_bullet_count()
	var bonus_pct: int = int(round((GameState.get_arsenal_mastery_multiplier() - 1.0) * 100.0))
	_mastery_lbl.text = "Arsenal Mastery: +%d%% All-Weapon Damage (%d/6 unlocked)" % [bonus_pct, unlocked_cnt]

	for bid in GameState.BULLET_ORDER:
		var def: Dictionary = GameState.BULLET_DEFS[bid]
		var col: Color = def["color"]
		var is_open: bool = GameState.is_bullet_unlocked(bid)
		var is_eq: bool = (GameState.active_bullet == bid)
		var cost: float = float(def["cost"])
		var can_buy: bool = (not is_open) and (GameState.points + 0.001 >= cost)

		# Quick strip button
		var qbtn: Button = _quick_bullet_btns[bid]
		if is_eq:
			qbtn.text = def["short"]
			UiThemeFactory.style_primary_button(qbtn, 7, 3, 4, 9, col, col.get_luminance() > 0.44)
		elif is_open:
			qbtn.text = def["short"]
			UiThemeFactory.style_secondary_button(qbtn, 7, 3, 4, 9, col.darkened(0.25), Color("#15203E"))
		elif can_buy:
			qbtn.text = "%s+" % def["short"]
			UiThemeFactory.style_primary_button(qbtn, 7, 3, 4, 9, UiThemeFactory.ACCENT_GOLD, true)
		else:
			qbtn.text = def["short"]
			UiThemeFactory.style_secondary_button(qbtn, 7, 3, 4, 9, Color("#243050"), Color("#0C1223"))
			qbtn.add_theme_color_override("font_color", Color("#56668C"))

		# Full Arsenal card
		var c: Dictionary = _bullet_cards[bid]
		var card: PanelContainer = c["card"]
		var icon: BulletIcon = c["icon"]
		var btn: Button = c["btn"]
		icon.setup(bid, not is_open)

		if is_eq:
			card.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(Color("#1A294D"), col, col, 10, 5, 10, 8))
			btn.text = "ACTIVE"
			btn.disabled = true
			UiThemeFactory.style_primary_button(btn, 9, 6, 4, 11, col, col.get_luminance() > 0.44)
			btn.add_theme_color_override("font_disabled_color", UiThemeFactory.TEXT_DARK if col.get_luminance() > 0.44 else Color("#FFFFFF"))
			btn.add_theme_stylebox_override("disabled", btn.get_theme_stylebox("normal"))
		elif is_open:
			card.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(UiThemeFactory.BG_CARD, col, UiThemeFactory.BORDER_STRONG, 10, 4, 10, 8))
			btn.text = "EQUIP"
			btn.disabled = false
			UiThemeFactory.style_secondary_button(btn, 9, 6, 4, 11, col, Color("#172545"))
		else:
			var border_c: Color = UiThemeFactory.ACCENT_GOLD if can_buy else UiThemeFactory.BORDER_SUBTLE
			card.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(Color("#0F162A"), border_c, border_c, 10, 4, 10, 8))
			btn.text = "UNLOCK\n%s" % NumberFormatter.compact(cost)
			btn.disabled = not can_buy
			if can_buy:
				UiThemeFactory.style_primary_button(btn, 9, 5, 4, 10, UiThemeFactory.ACCENT_GOLD, true)
			else:
				UiThemeFactory.style_secondary_button(btn, 9, 5, 4, 10, UiThemeFactory.BORDER_SUBTLE, Color("#10172B"))

	_refresh_tab_styles()


func _refresh_next_gallery_card() -> void:
	var next_idx: int = GameState.get_next_locked_gallery_index()
	var total: int = GameState.get_gallery_count()
	if next_idx == -1:
		var last_idx: int = total - 1
		_next_gal_thumb.texture = GameState.get_gallery_texture(last_idx)
		_next_gal_lock.visible = false
		_next_gal_title.text = "GALLERY COMPLETE! (%d/%d)" % [total, total]
		_next_gal_pct.text = "100%"
		_next_gal_bar.value = 1.0
		_next_gal_sub.text = "All 10 collector images unlocked!"
		_next_gal_btn.text = "VIEW ALL"
		return

	var req: float = GameState.get_gallery_unlock_points(next_idx)
	var ratio: float = GameState.get_gallery_progress_ratio(next_idx)
	var data: GalleryImageData = GameState.get_gallery_data(next_idx)
	_next_gal_thumb.texture = GameState.get_gallery_texture(next_idx)
	_next_gal_lock.visible = true
	_next_gal_title.text = "NEXT GALLERY #%02d / %02d" % [next_idx + 1, total]
	_next_gal_pct.text = "%d%%" % int(floor(ratio * 100.0))
	_next_gal_bar.value = ratio
	UiThemeFactory.style_progress_bar(_next_gal_bar, data.accent_color)
	_next_gal_sub.text = "%s / %s Total Pts" % [NumberFormatter.compact(GameState.lifetime_points), NumberFormatter.compact(req)]
	_next_gal_btn.text = "GALLERY"


func _refresh_gallery_button() -> void:
	var open_cnt: int = GameState.get_unlocked_gallery_count()
	var total: int = GameState.get_gallery_count()
	var unseen: int = GameState.get_unseen_gallery_count()
	_gallery_btn.text = "GALLERY (%d/%d)" % [open_cnt, total]
	_gallery_new_dot.visible = unseen > 0
	if unseen > 0:
		UiThemeFactory.style_primary_button(_gallery_btn, 9, 12, 6, 12, UiThemeFactory.ACCENT_GOLD, true)
	else:
		UiThemeFactory.style_secondary_button(_gallery_btn, 9, 12, 6, 12, UiThemeFactory.ACCENT_GOLD.darkened(0.15), Color("#1E2036"))


func _on_arena_status(s: Dictionary) -> void:
	var dps: float = float(s["theoretical_dps"])
	_dps_lbl.text = "%s DPS" % NumberFormatter.compact_rate(dps)

	var w: int = int(s["wave"])
	var is_boss: bool = bool(s["is_boss"])
	var killed: int = int(s["wave_killed"])
	var total: int = maxi(1, int(s["wave_total"]))

	_boss_panel.visible = is_boss
	if is_boss:
		_boss_name_lbl.text = "BOSS  •  %s" % str(s["boss_name"])
		var bhp: float = float(s["boss_hp"])
		var bmax: float = maxf(1.0, float(s["boss_max_hp"]))
		_boss_hp_lbl.text = "%s / %s" % [NumberFormatter.compact(bhp), NumberFormatter.compact(bmax)]
		_boss_hp_bar.value = clampf(bhp / bmax, 0.0, 1.0)
		var bt: float = float(s["boss_time"])
		var bt_max: float = maxf(1.0, float(s["boss_time_max"]))
		_boss_time_bar.value = clampf(bt / bt_max, 0.0, 1.0)
		_boss_time_lbl.text = "%.1fs" % bt
		_wave_prog_lbl.text = "BOSS WAVE %d" % w
		_wave_prog_bar.value = 1.0 - clampf(bhp / bmax, 0.0, 1.0)
	else:
		_wave_prog_lbl.text = "WAVE %d  •  %d / %d" % [w, killed, total]
		_wave_prog_bar.value = clampf(float(killed) / float(total), 0.0, 1.0)

	var cd_sec: float = float(s["fire_cd_sec"])
	_fire_cd_lbl.text = "SHOT CD: %.2fs (%.1f/s)" % [cd_sec, 1.0 / maxf(0.01, cd_sec)]
	_fire_cd_bar.value = float(s["fire_cd_ratio"])

	var od_on: bool = bool(s["overdrive_active"])
	if od_on:
		var ot: float = float(s["overdrive_timer"])
		var od_dur: float = maxf(0.1, float(s["overdrive_duration"]))
		_od_btn.text = "OVERDRIVE ACTIVE!  %.1fs" % ot
		_od_btn.disabled = true
		UiThemeFactory.style_primary_button(_od_btn, 8, 10, 4, 11, UiThemeFactory.ACCENT_GOLD, true)
		_od_btn.add_theme_stylebox_override("disabled", _od_btn.get_theme_stylebox("normal"))
		_od_btn.add_theme_color_override("font_disabled_color", UiThemeFactory.TEXT_DARK)
		_od_bar.value = clampf(ot / od_dur, 0.0, 1.0)
	else:
		var ocd: float = float(s["overdrive_cd"])
		var ocd_tot: float = maxf(0.1, float(s["overdrive_cd_total"]))
		var ready: bool = ocd <= 0.05
		_od_bar.value = 1.0 - clampf(ocd / ocd_tot, 0.0, 1.0)
		if ready:
			_od_btn.text = "LAUNCH OVERDRIVE [Space]"
			_od_btn.disabled = false
			UiThemeFactory.style_primary_button(_od_btn, 8, 10, 4, 11, UiThemeFactory.ACCENT_GOLD, true)
		else:
			_od_btn.text = "OVERDRIVE CD: %.1fs" % ocd
			_od_btn.disabled = true
			UiThemeFactory.style_secondary_button(_od_btn, 8, 10, 4, 11, UiThemeFactory.BORDER_SUBTLE, UiThemeFactory.BG_CARD)

	var combo: int = int(s["combo"])
	if combo >= 3:
		_combo_lbl.text = "STREAK x%d  (+%d%% PTS)" % [combo, int(round((float(s["combo_mult"]) - 1.0) * 100.0))]
	else:
		_combo_lbl.text = ""

	if bool(s["manual_control"]):
		_mode_lbl.text = "MANUAL ASSIST  •  Release to resume Auto-Pilot"
	else:
		_mode_lbl.text = "AUTO-PILOT  •  Click/Drag to steer & charge Overdrive"


func _show_banner(title: String, subtitle: String, accent: Color, duration: float) -> void:
	_banner_title_lbl.text = title
	_banner_title_lbl.add_theme_color_override("font_color", accent.lightened(0.20))
	_banner_sub_lbl.text = subtitle
	_banner_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.05, 0.08, 0.17, 0.88), accent, 12, 1, 14, 18, 9)
	)
	_banner_panel.modulate.a = 1.0
	_banner_panel.visible = true
	_banner_timer = duration


func _on_gallery_unlocked(idx: int) -> void:
	SfxPlayer.play_gallery_unlock()
	_refresh_gallery_button()
	_refresh_next_gallery_card()
	_toast_queue.append(idx)
	if _toast_active_index == -1:
		_pump_toast_queue()


func _pump_toast_queue() -> void:
	if _toast_queue.is_empty():
		return
	var idx: int = _toast_queue.pop_front()
	_toast_active_index = idx
	var data: GalleryImageData = GameState.get_gallery_data(idx)
	_toast_thumb.texture = GameState.get_gallery_texture(idx)
	_toast_title_lbl.text = "#%02d — %s" % [idx + 1, data.image_title]
	_toast_sub_lbl.text = "%d / %d Gallery Unlocked" % [GameState.get_unlocked_gallery_count(), GameState.get_gallery_count()]
	_toast_panel.modulate.a = 1.0
	_toast_panel.visible = true
	_toast_timer = 5.5


func _on_points_changed(_cur: float, _tot: float) -> void:
	_pts_lbl.text = NumberFormatter.compact(GameState.points)
	_total_pts_lbl.text = NumberFormatter.compact(GameState.lifetime_points)
	_refresh_upgrade_cards()
	_refresh_bullet_ui()
	_refresh_next_gallery_card()


func _on_upgrade_purchased(_uid: StringName, _lv: int, _added: int) -> void:
	_refresh_upgrade_cards()


func _on_bullet_unlocked(_bid: StringName) -> void:
	_refresh_bullet_ui()


func _on_bullet_equipped(_bid: StringName) -> void:
	_refresh_bullet_ui()
	var wcol: Color = GameState.get_bullet_def()["color"]
	UiThemeFactory.style_progress_bar(_fire_cd_bar, wcol)


func _on_wave_changed(_cur: int, _high: int) -> void:
	_refresh_economy_ui()


func _on_settings_changed() -> void:
	_refresh_economy_ui()
	_refresh_upgrade_cards()
