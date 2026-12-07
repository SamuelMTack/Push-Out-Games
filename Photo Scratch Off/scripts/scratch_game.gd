extends Control
## Active gameplay screen: Polaroid photo scratch desk, Coin Charge meter,
## milestone progress tracker, floating point popups, live 6-upgrade Coin Workshop,
## Quick Photo Switcher, Completion modal, and Settings modal.

var _backdrop: _StudioBackdrop
var _canvas: ScratchCanvas
var _popup_layer: Control

# Top HUD controls
var _btn_gallery: Button
var _btn_prev_photo: Button
var _btn_next_photo: Button
var _lbl_photo_title: Label
var _badge_foil: PanelContainer
var _lbl_foil_badge: Label
var _badge_replay: PanelContainer
var _lbl_points: Label
var _points_pill: PanelContainer
var _btn_sfx: Button

# Polaroid caption & status controls
var _lbl_polaroid_caption: Label
var _lbl_glints_left: Label

# Progress & charge bars
var _lbl_progress_pct: Label
var _progress_bar: ProgressBar
var _milestone_ticks: Array[ColorRect] = []
var _badge_streak: PanelContainer
var _lbl_streak: Label
var _btn_peel_now: Button
var _completed_actions_row: HBoxContainer
var _btn_refoil_bar: Button
var _btn_next_bar: Button
var _btn_inspect_bar: Button

var _lbl_charge_status: Label
var _lbl_charge_val: Label
var _charge_bar: ProgressBar
var _btn_sharpen: Button
var _lbl_charge_hint: Label

# Upgrade Shop dock
var _lbl_shop_badge: Label
var _shop_badge_panel: PanelContainer
var _buy_mode_buttons: Dictionary = {}
var _upgrade_cards: Dictionary = {}
var _lbl_pressure_advice: Label
var _panel_pressure_advice: PanelContainer

# Overlays / Modals
var _modal_backdrop: ColorRect
var _modal_host: CenterContainer
var _active_modal_kind: StringName = &""

# Floating toast banner
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_tween: Tween

var _points_bounce_tween: Tween
var _last_points_display: float = -1.0
var _active_index: int = 0


func _ready() -> void:
	_active_index = clampi(GameState.active_photo_index, 0, GameState.get_photo_count() - 1)
	_build_ui()
	_connect_signals()
	_load_active_photo(_active_index)


func _exit_tree() -> void:
	if GameState.points_changed.is_connected(_on_points_changed):
		GameState.points_changed.disconnect(_on_points_changed)
	if GameState.upgrade_purchased.is_connected(_on_upgrade_purchased):
		GameState.upgrade_purchased.disconnect(_on_upgrade_purchased)
	if GameState.photo_state_changed.is_connected(_on_photo_state_changed):
		GameState.photo_state_changed.disconnect(_on_photo_state_changed)
	if GameState.settings_changed.is_connected(_on_settings_changed):
		GameState.settings_changed.disconnect(_on_settings_changed)
	if _canvas != null:
		_canvas.save_mask_now()
	GameState.save_progress()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if _canvas != null:
			_canvas.save_mask_now()
		GameState.save_progress()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event as InputEventKey
	if not ke.pressed or ke.echo:
		return

	if ke.keycode == KEY_ESCAPE:
		if _active_modal_kind != &"":
			_close_modal()
		else:
			SfxPlayer.play_ui_click()
			_canvas.save_mask_now()
			GameState.go_to_menu(&"home")
		get_viewport().set_input_as_handled()
		return

	if _active_modal_kind != &"":
		return

	match ke.keycode:
		KEY_SPACE:
			_canvas.sharpen_pulse()
			get_viewport().set_input_as_handled()
		KEY_B:
			_cycle_buy_mode()
			get_viewport().set_input_as_handled()
		KEY_P:
			if _btn_peel_now.visible and not _btn_peel_now.disabled:
				_canvas.start_peel_completion()
			get_viewport().set_input_as_handled()
		KEY_G:
			SfxPlayer.play_ui_click()
			_canvas.save_mask_now()
			GameState.go_to_menu(&"gallery")
			get_viewport().set_input_as_handled()
		KEY_BRACKETLEFT:
			_step_photo(-1)
			get_viewport().set_input_as_handled()
		KEY_BRACKETRIGHT:
			_step_photo(1)
			get_viewport().set_input_as_handled()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var idx: int = ke.keycode - KEY_1
			if idx >= 0 and idx < GameState.UPGRADE_ORDER.size():
				_on_buy_upgrade_pressed(GameState.UPGRADE_ORDER[idx])
			get_viewport().set_input_as_handled()


func _connect_signals() -> void:
	GameState.points_changed.connect(_on_points_changed)
	GameState.upgrade_purchased.connect(_on_upgrade_purchased)
	GameState.photo_state_changed.connect(_on_photo_state_changed)
	GameState.settings_changed.connect(_on_settings_changed)


func _build_ui() -> void:
	# Ambient radial studio backdrop
	_backdrop = _StudioBackdrop.new()
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)

	var root_margin := MarginContainer.new()
	root_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_margin.add_theme_constant_override("margin_left", 16)
	root_margin.add_theme_constant_override("margin_right", 16)
	root_margin.add_theme_constant_override("margin_top", 12)
	root_margin.add_theme_constant_override("margin_bottom", 12)
	add_child(root_margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 12)
	root_margin.add_child(root_vbox)

	# 1. Top HUD Bar
	root_vbox.add_child(_build_top_hud())

	# 2. Main Split Workspace
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	root_vbox.add_child(split)

	split.add_child(_build_left_desk())
	split.add_child(_build_upgrade_shop())

	# 3. Non-blocking floating point popups layer
	_popup_layer = Control.new()
	_popup_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup_layer)

	# 4. Toast banner (top-center below HUD)
	var toast_anchor := CenterContainer.new()
	toast_anchor.set_anchors_preset(Control.PRESET_TOP_WIDE)
	toast_anchor.offset_top = 74.0
	toast_anchor.offset_bottom = 114.0
	toast_anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_anchor)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#252B42"), UiThemeFactory.ACCENT_GOLD, 999, 1, 12, 18, 7))
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_anchor.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.add_theme_font_size_override("font_size", 14)
	_toast_label.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	_toast_panel.add_child(_toast_label)

	# 5. Modal Overlay Layer
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.03, 0.04, 0.08, 0.78)
	_modal_backdrop.visible = false
	_modal_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_backdrop.gui_input.connect(_on_modal_backdrop_input)
	add_child(_modal_backdrop)

	_modal_host = CenterContainer.new()
	_modal_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_modal_backdrop.add_child(_modal_host)


func _build_top_hud() -> PanelContainer:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0.0, 56.0)
	bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.10, 0.12, 0.18, 0.94), UiThemeFactory.BORDER_SUBTLE, 14, 1, 10, 12, 7))

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(hbox)

	var btn_menu := Button.new()
	btn_menu.text = "← Menu"
	UiThemeFactory.style_secondary_button(btn_menu, 10, 12, 7, 13)
	btn_menu.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_canvas.save_mask_now()
		GameState.go_to_menu(&"home")
	)
	hbox.add_child(btn_menu)

	_btn_gallery = Button.new()
	_btn_gallery.text = "Gallery (0/12)"
	UiThemeFactory.style_secondary_button(_btn_gallery, 10, 12, 7, 13, UiThemeFactory.ACCENT_GOLD.darkened(0.25))
	_btn_gallery.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_canvas.save_mask_now()
		GameState.go_to_menu(&"gallery")
	)
	hbox.add_child(_btn_gallery)

	var btn_photos := Button.new()
	btn_photos.text = "Photos ▾"
	UiThemeFactory.style_secondary_button(btn_photos, 10, 12, 7, 13)
	btn_photos.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_photo_switcher_modal()
	)
	hbox.add_child(btn_photos)

	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(sp_l)

	# Active Photo Switcher Arrows + Title
	_btn_prev_photo = Button.new()
	_btn_prev_photo.text = "‹"
	_btn_prev_photo.custom_minimum_size = Vector2(30.0, 32.0)
	UiThemeFactory.style_secondary_button(_btn_prev_photo, 9, 8, 4, 17)
	_btn_prev_photo.pressed.connect(func() -> void: _step_photo(-1))
	hbox.add_child(_btn_prev_photo)

	var title_box := HBoxContainer.new()
	title_box.add_theme_constant_override("separation", 8)
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_child(title_box)

	_lbl_photo_title = Label.new()
	_lbl_photo_title.add_theme_font_size_override("font_size", 16)
	_lbl_photo_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	title_box.add_child(_lbl_photo_title)

	_badge_foil = PanelContainer.new()
	_badge_foil.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#2B314A"), UiThemeFactory.BORDER_STRONG, 999, 1, 0, 10, 3))
	_lbl_foil_badge = Label.new()
	_lbl_foil_badge.add_theme_font_size_override("font_size", 11)
	_lbl_foil_badge.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	_badge_foil.add_child(_lbl_foil_badge)
	title_box.add_child(_badge_foil)

	_badge_replay = UiThemeFactory.make_badge("REPLAY 1.25×", Color("#1C4B3B"), UiThemeFactory.ACCENT_EMERALD, 11, 9, 3)
	_badge_replay.visible = false
	title_box.add_child(_badge_replay)

	_btn_next_photo = Button.new()
	_btn_next_photo.text = "›"
	_btn_next_photo.custom_minimum_size = Vector2(30.0, 32.0)
	UiThemeFactory.style_secondary_button(_btn_next_photo, 9, 8, 4, 17)
	_btn_next_photo.pressed.connect(func() -> void: _step_photo(1))
	hbox.add_child(_btn_next_photo)

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(sp_r)

	# Shimmer Points Pill
	_points_pill = PanelContainer.new()
	_points_pill.pivot_offset = Vector2(72.0, 18.0)
	_points_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#2D2514"), UiThemeFactory.ACCENT_GOLD, 999, 1, 8, 16, 6))
	_lbl_points = Label.new()
	_lbl_points.text = "✦ 0 PTS"
	_lbl_points.add_theme_font_size_override("font_size", 15)
	_lbl_points.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	_points_pill.add_child(_lbl_points)
	hbox.add_child(_points_pill)

	_btn_sfx = Button.new()
	UiThemeFactory.style_secondary_button(_btn_sfx, 10, 10, 7, 12)
	_btn_sfx.pressed.connect(func() -> void:
		GameState.set_sound_enabled(not GameState.sound_enabled)
		if GameState.sound_enabled:
			SfxPlayer.play_ui_click()
	)
	hbox.add_child(_btn_sfx)

	var btn_settings := Button.new()
	btn_settings.text = "⚙"
	btn_settings.tooltip_text = "Settings"
	UiThemeFactory.style_secondary_button(btn_settings, 10, 10, 7, 15)
	btn_settings.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_settings_modal()
	)
	hbox.add_child(btn_settings)

	return bar


func _build_left_desk() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)

	# Polaroid Collector Mount hosting the ScratchCanvas
	var polaroid_outer := PanelContainer.new()
	polaroid_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	polaroid_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	polaroid_outer.add_theme_stylebox_override("panel", UiThemeFactory.make_polaroid_frame(10, 26, 14, 14, 10))
	col.add_child(polaroid_outer)

	var pol_vbox := VBoxContainer.new()
	pol_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pol_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pol_vbox.add_theme_constant_override("separation", 8)
	polaroid_outer.add_child(pol_vbox)

	_canvas = ScratchCanvas.new()
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.progress_changed.connect(_on_canvas_progress)
	_canvas.points_earned.connect(_on_canvas_points_earned)
	_canvas.charge_changed.connect(_on_canvas_charge)
	_canvas.streak_changed.connect(_on_canvas_streak)
	_canvas.milestone_reached.connect(_on_canvas_milestone)
	_canvas.glint_popped.connect(_on_canvas_glint_popped)
	_canvas.photo_completed.connect(_on_canvas_completed)
	_canvas.coin_overheated.connect(_on_coin_overheated)
	pol_vbox.add_child(_canvas)

	# Cream paper Polaroid bottom strip
	var pol_footer := HBoxContainer.new()
	pol_footer.custom_minimum_size = Vector2(0.0, 24.0)
	pol_footer.add_theme_constant_override("separation", 10)
	pol_vbox.add_child(pol_footer)

	_lbl_polaroid_caption = Label.new()
	_lbl_polaroid_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_polaroid_caption.add_theme_font_size_override("font_size", 13)
	_lbl_polaroid_caption.add_theme_color_override("font_color", Color("#4B4740"))
	_lbl_polaroid_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pol_footer.add_child(_lbl_polaroid_caption)

	_lbl_glints_left = Label.new()
	_lbl_glints_left.add_theme_font_size_override("font_size", 12)
	_lbl_glints_left.add_theme_color_override("font_color", Color("#9B6B14"))
	pol_footer.add_child(_lbl_glints_left)

	# Bottom Instrument Deck (Reveal Progress + Coin Charge Meter)
	var deck := PanelContainer.new()
	deck.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.11, 0.13, 0.20, 0.94), UiThemeFactory.BORDER_SUBTLE, 14, 1, 10, 16, 10))
	col.add_child(deck)

	var deck_vbox := VBoxContainer.new()
	deck_vbox.add_theme_constant_override("separation", 8)
	deck.add_child(deck_vbox)

	# Row 1: Reveal Progress & Milestones
	var prog_top := HBoxContainer.new()
	prog_top.add_theme_constant_override("separation", 10)
	deck_vbox.add_child(prog_top)

	var lbl_rev := Label.new()
	lbl_rev.text = "REVEALED"
	lbl_rev.add_theme_font_size_override("font_size", 11)
	lbl_rev.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	prog_top.add_child(lbl_rev)

	_lbl_progress_pct = Label.new()
	_lbl_progress_pct.text = "0.0%"
	_lbl_progress_pct.add_theme_font_size_override("font_size", 15)
	_lbl_progress_pct.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	prog_top.add_child(_lbl_progress_pct)

	var bar_wrap := Control.new()
	bar_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_wrap.custom_minimum_size = Vector2(0.0, 18.0)
	prog_top.add_child(bar_wrap)

	_progress_bar = ProgressBar.new()
	_progress_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	UiThemeFactory.style_progress_bar(_progress_bar, UiThemeFactory.ACCENT_GOLD)
	bar_wrap.add_child(_progress_bar)

	# 25%, 50%, 75%, and auto-peel completion ticks
	_milestone_ticks.clear()
	var comp_thresh: float = GameState.pack.completion_threshold if GameState.pack != null else 0.92
	for frac in [0.25, 0.50, 0.75, comp_thresh]:
		var tick := ColorRect.new()
		tick.anchor_left = frac
		tick.anchor_right = frac
		tick.anchor_top = 0.0
		tick.anchor_bottom = 1.0
		tick.offset_left = -1.0
		tick.offset_right = 1.0
		tick.offset_top = 2.0
		tick.offset_bottom = -2.0
		tick.color = Color(1.0, 0.96, 0.84, 0.55) if frac < 0.85 else Color(0.26, 0.84, 0.58, 0.92)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_wrap.add_child(tick)
		_milestone_ticks.append(tick)

	_badge_streak = PanelContainer.new()
	_badge_streak.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#252B42"), UiThemeFactory.BORDER_SUBTLE, 999, 1, 0, 10, 3))
	_lbl_streak = Label.new()
	_lbl_streak.text = "1.0× STREAK"
	_lbl_streak.add_theme_font_size_override("font_size", 11)
	_lbl_streak.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	_badge_streak.add_child(_lbl_streak)
	prog_top.add_child(_badge_streak)

	_btn_peel_now = Button.new()
	_btn_peel_now.text = "✦ Peel Rest! [P]"
	_btn_peel_now.visible = false
	UiThemeFactory.style_primary_button(_btn_peel_now, 999, 14, 5, 12, UiThemeFactory.ACCENT_EMERALD, true)
	_btn_peel_now.pressed.connect(func() -> void: _canvas.start_peel_completion())
	prog_top.add_child(_btn_peel_now)

	# Row 2a: Coin Charge / Scratch Amount Meter (shown while photo still has foil)
	var charge_row := HBoxContainer.new()
	charge_row.name = "ChargeRow"
	charge_row.add_theme_constant_override("separation", 10)
	deck_vbox.add_child(charge_row)

	_lbl_charge_status = Label.new()
	_lbl_charge_status.text = "COIN EDGE"
	_lbl_charge_status.custom_minimum_size = Vector2(74.0, 0.0)
	_lbl_charge_status.add_theme_font_size_override("font_size", 11)
	_lbl_charge_status.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
	charge_row.add_child(_lbl_charge_status)

	_charge_bar = ProgressBar.new()
	_charge_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_charge_bar.custom_minimum_size = Vector2(0.0, 14.0)
	_charge_bar.min_value = 0.0
	_charge_bar.max_value = 100.0
	UiThemeFactory.style_progress_bar(_charge_bar, UiThemeFactory.ACCENT_EMERALD)
	charge_row.add_child(_charge_bar)

	_lbl_charge_val = Label.new()
	_lbl_charge_val.text = "14 / 14"
	_lbl_charge_val.custom_minimum_size = Vector2(68.0, 0.0)
	_lbl_charge_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_charge_val.add_theme_font_size_override("font_size", 12)
	_lbl_charge_val.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	charge_row.add_child(_lbl_charge_val)

	_btn_sharpen = Button.new()
	_btn_sharpen.text = "✦ Polish [Space]"
	UiThemeFactory.style_secondary_button(_btn_sharpen, 999, 12, 4, 12, UiThemeFactory.ACCENT_GOLD, Color("#292418"))
	_btn_sharpen.pressed.connect(func() -> void: _canvas.sharpen_pulse())
	charge_row.add_child(_btn_sharpen)

	_lbl_charge_hint = Label.new()
	_lbl_charge_hint.text = "Tip: Release mouse anytime to auto-refill Coin Edge • Press 1–6 to quick-buy upgrades"
	_lbl_charge_hint.add_theme_font_size_override("font_size", 11)
	_lbl_charge_hint.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	deck_vbox.add_child(_lbl_charge_hint)

	# Row 2b: Completed photo action bar (Re-Foil / Next / Inspect)
	_completed_actions_row = HBoxContainer.new()
	_completed_actions_row.add_theme_constant_override("separation", 10)
	_completed_actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_completed_actions_row.visible = false
	deck_vbox.add_child(_completed_actions_row)

	var done_badge := UiThemeFactory.make_badge("✓ SAVED TO GALLERY", Color("#1C4B3B"), UiThemeFactory.ACCENT_EMERALD, 12, 12, 5)
	_completed_actions_row.add_child(done_badge)

	_btn_refoil_bar = Button.new()
	_btn_refoil_bar.text = "↻ Re-Foil & Scratch Again (1.25×)"
	UiThemeFactory.style_secondary_button(_btn_refoil_bar, 10, 14, 7, 13, UiThemeFactory.ACCENT_GOLD)
	_btn_refoil_bar.pressed.connect(_on_refoil_pressed)
	_completed_actions_row.add_child(_btn_refoil_bar)

	_btn_inspect_bar = Button.new()
	_btn_inspect_bar.text = "Inspect Fullscreen"
	UiThemeFactory.style_secondary_button(_btn_inspect_bar, 10, 14, 7, 13)
	_btn_inspect_bar.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_open_fullscreen_inspect_modal()
	)
	_completed_actions_row.add_child(_btn_inspect_bar)

	_btn_next_bar = Button.new()
	_btn_next_bar.text = "Next Photo →"
	UiThemeFactory.style_primary_button(_btn_next_bar, 10, 16, 7, 13, UiThemeFactory.ACCENT_GOLD, true)
	_btn_next_bar.pressed.connect(func() -> void: _step_photo(1))
	_completed_actions_row.add_child(_btn_next_bar)

	return col


func _build_upgrade_shop() -> PanelContainer:
	var dock := PanelContainer.new()
	dock.custom_minimum_size = Vector2(348.0, 0.0)
	dock.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.10, 0.12, 0.19, 0.96), UiThemeFactory.BORDER_SUBTLE, 16, 1, 14, 13, 12))

	var vbox := VBoxContainer.new()
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 8)
	dock.add_child(vbox)

	# Shop Header + Buy Mode Pills
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	vbox.add_child(hdr)

	var lbl_title := Label.new()
	lbl_title.text = "COIN WORKSHOP"
	lbl_title.add_theme_font_size_override("font_size", 14)
	lbl_title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	hdr.add_child(lbl_title)

	_shop_badge_panel = PanelContainer.new()
	_shop_badge_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.ACCENT_GOLD, Color("#FFF3C4"), 999, 1, 0, 7, 2))
	_lbl_shop_badge = Label.new()
	_lbl_shop_badge.text = "0"
	_lbl_shop_badge.add_theme_font_size_override("font_size", 11)
	_lbl_shop_badge.add_theme_color_override("font_color", UiThemeFactory.TEXT_DARK)
	_shop_badge_panel.add_child(_lbl_shop_badge)
	_shop_badge_panel.visible = false
	hdr.add_child(_shop_badge_panel)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)

	for pair in [[1, "×1"], [5, "×5"], [-1, "MAX"]]:
		var mode_val: int = int(pair[0])
		var mode_txt: String = String(pair[1])
		var mb := Button.new()
		mb.text = mode_txt
		mb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			GameState.set_buy_mode(mode_val)
		)
		hdr.add_child(mb)
		_buy_mode_buttons[mode_val] = mb

	# Scrollable list of the 6 upgrades
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 7)
	scroll.add_child(list)

	_upgrade_cards.clear()
	for i in range(GameState.UPGRADE_ORDER.size()):
		var uid: StringName = GameState.UPGRADE_ORDER[i]
		list.add_child(_build_upgrade_card(uid, i + 1))

	# Foil Pressure advisory footer chip
	_panel_pressure_advice = PanelContainer.new()
	_panel_pressure_advice.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#1A2233"), UiThemeFactory.BORDER_SUBTLE, 10, 1, 0, 10, 6))
	vbox.add_child(_panel_pressure_advice)

	_lbl_pressure_advice = Label.new()
	_lbl_pressure_advice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_pressure_advice.add_theme_font_size_override("font_size", 11)
	_lbl_pressure_advice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_panel_pressure_advice.add_child(_lbl_pressure_advice)

	return dock


func _build_upgrade_card(uid: StringName, hotkey_num: int) -> PanelContainer:
	var def: Dictionary = GameState.get_upgrade_def(uid)
	var accent: Color = def.get("accent", UiThemeFactory.ACCENT_GOLD) as Color

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 12, 1, 4, 10, 8))

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 5)
	card.add_child(outer)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	outer.add_child(row)

	# Color-coded accent icon chip
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(36.0, 36.0)
	chip.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(accent.darkened(0.68), accent, 9, 1, 0, 2, 2))
	var icon_lbl := Label.new()
	icon_lbl.text = String(def.get("icon", "✦"))
	icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon_lbl.add_theme_font_size_override("font_size", 13)
	icon_lbl.add_theme_color_override("font_color", accent.lightened(0.25))
	chip.add_child(icon_lbl)
	row.add_child(chip)

	# Title, Level, Current -> Next stat
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 1)
	row.add_child(info)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 5)
	info.add_child(title_row)

	var lbl_name := Label.new()
	lbl_name.text = String(def.get("title", "Upgrade"))
	lbl_name.add_theme_font_size_override("font_size", 13)
	lbl_name.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	title_row.add_child(lbl_name)

	var lbl_lvl := Label.new()
	lbl_lvl.add_theme_font_size_override("font_size", 11)
	lbl_lvl.add_theme_color_override("font_color", accent)
	title_row.add_child(lbl_lvl)

	var lbl_stat := Label.new()
	lbl_stat.add_theme_font_size_override("font_size", 11)
	lbl_stat.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	info.add_child(lbl_stat)

	var lbl_desc := Label.new()
	lbl_desc.text = "[%d] %s" % [hotkey_num, String(def.get("desc", ""))]
	lbl_desc.add_theme_font_size_override("font_size", 10)
	lbl_desc.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	lbl_desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.add_child(lbl_desc)

	# Buy Button
	var btn_buy := Button.new()
	btn_buy.custom_minimum_size = Vector2(92.0, 42.0)
	btn_buy.pressed.connect(func() -> void: _on_buy_upgrade_pressed(uid))
	row.add_child(btn_buy)

	# Mini level progress bar
	var lvl_bar := ProgressBar.new()
	lvl_bar.custom_minimum_size = Vector2(0.0, 4.0)
	lvl_bar.min_value = 0.0
	lvl_bar.max_value = float(int(def.get("max_level", 20)))
	UiThemeFactory.style_progress_bar(lvl_bar, accent, Color("#121521"), 999, Color(0, 0, 0, 0))
	outer.add_child(lvl_bar)

	_upgrade_cards[uid] = {
		"card": card,
		"accent": accent,
		"lbl_lvl": lbl_lvl,
		"lbl_stat": lbl_stat,
		"btn_buy": btn_buy,
		"lvl_bar": lvl_bar,
	}
	return card


func _load_active_photo(index: int, force_fresh: bool = false) -> void:
	_active_index = clampi(index, 0, GameState.get_photo_count() - 1)
	GameState.active_photo_index = _active_index
	var data: ScratchPhotoData = GameState.get_photo_data(_active_index)
	_backdrop.set_accent(data.foil_color_a.lerp(UiThemeFactory.ACCENT_GOLD, 0.35))

	_canvas.load_photo(_active_index, force_fresh)
	_refresh_all_hud()


func _refresh_all_hud() -> void:
	var data: ScratchPhotoData = GameState.get_photo_data(_active_index)
	var total: int = GameState.get_photo_count()
	_lbl_photo_title.text = "#%02d/%d  %s" % [_active_index + 1, total, data.photo_title]
	_lbl_foil_badge.text = "%s • %.1f×" % [data.foil_name, data.foil_hardness]
	_badge_foil.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(data.foil_color_b.darkened(0.55), data.foil_color_a, 999, 1, 0, 10, 3))

	var is_replay: bool = GameState.photo_times_cleared[_active_index] > 0 and not _canvas.is_finished()
	_badge_replay.visible = is_replay
	if is_replay:
		var rm: float = GameState.get_photo_replay_multiplier(_active_index)
		var l: Label = _badge_replay.get_child(0) as Label
		l.text = "REPLAY %.2f×" % rm

	_btn_gallery.text = "Gallery (%d/%d)" % [GameState.get_completed_count(), total]
	_btn_prev_photo.disabled = _find_adjacent_playable(-1) == -1
	_btn_next_photo.disabled = _find_adjacent_playable(1) == -1
	_btn_sfx.text = "SFX: ON" if GameState.sound_enabled else "SFX: OFF"

	_refresh_points_label(false)
	_refresh_polaroid_footer()
	_refresh_progress_controls(_canvas.get_revealed_ratio())
	_refresh_buy_mode_buttons()
	_refresh_upgrade_shop()
	_refresh_pressure_advice()


func _refresh_points_label(bounce: bool) -> void:
	var p: float = GameState.points
	_lbl_points.text = "✦ %s PTS" % NumberFormatter.compact(p)
	if bounce and absf(p - _last_points_display) >= 1.0:
		if _points_bounce_tween != null:
			_points_bounce_tween.kill()
		_points_pill.pivot_offset = _points_pill.size * 0.5
		_points_pill.scale = Vector2(1.06, 1.06)
		_points_bounce_tween = create_tween()
		_points_bounce_tween.tween_property(_points_pill, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_last_points_display = p


func _refresh_polaroid_footer() -> void:
	var data: ScratchPhotoData = GameState.get_photo_data(_active_index)
	var ratio: float = _canvas.get_revealed_ratio()
	if _canvas.is_finished():
		_lbl_polaroid_caption.text = "%s — %s" % [data.photo_title, data.caption]
		_lbl_glints_left.text = "✓ Unlocked in Gallery"
		_lbl_glints_left.add_theme_color_override("font_color", Color("#1F7A53"))
	elif ratio < 0.03:
		_lbl_polaroid_caption.text = "%s  •  Click and drag slowly across the foil to reveal the photo!" % data.location_subtitle
		_update_glint_counter_label()
	else:
		_lbl_polaroid_caption.text = "%s  •  Keep dragging to earn Shimmer Points & uncover glints" % data.location_subtitle
		_update_glint_counter_label()


func _update_glint_counter_label() -> void:
	var left: int = _canvas.get_remaining_glint_count()
	if left > 0:
		_lbl_glints_left.text = "✦ %d Lucky Glint%s hidden" % [left, "" if left == 1 else "s"]
		_lbl_glints_left.add_theme_color_override("font_color", Color("#9B6B14"))
	else:
		_lbl_glints_left.text = "✦ All Glints Found!"
		_lbl_glints_left.add_theme_color_override("font_color", Color("#1F7A53"))


func _refresh_progress_controls(ratio: float) -> void:
	var pct: float = clampf(ratio * 100.0, 0.0, 100.0)
	_progress_bar.value = pct
	_lbl_progress_pct.text = "100%" if _canvas.is_finished() else "%.1f%%" % pct

	var comp_thresh: float = GameState.pack.completion_threshold if GameState.pack != null else 0.92
	var can_peel: bool = (not _canvas.is_finished()) and (not _canvas.is_peeling()) and (ratio >= maxf(0.84, comp_thresh - 0.06))
	_btn_peel_now.visible = can_peel

	var charge_row: Control = _charge_bar.get_parent() as Control
	var finished: bool = _canvas.is_finished()
	charge_row.visible = not finished
	_lbl_charge_hint.visible = (not finished) and (GameState.get_upgrade_level(&"capacity") < 4)
	_completed_actions_row.visible = finished

	if finished:
		var rm: float = GameState.pack.replay_bonus_multiplier if GameState.pack != null else 1.25
		_btn_refoil_bar.text = "↻ Re-Foil (%.2f× Bonus)" % rm
		var next_idx: int = _find_adjacent_playable(1)
		_btn_next_bar.visible = next_idx != -1


func _refresh_buy_mode_buttons() -> void:
	for mode_val in _buy_mode_buttons.keys():
		var btn: Button = _buy_mode_buttons[mode_val] as Button
		UiThemeFactory.style_pill_toggle(btn, GameState.buy_mode == int(mode_val), UiThemeFactory.ACCENT_GOLD, 11, 9, 3)


func _refresh_upgrade_shop() -> void:
	var affordable_cnt: int = GameState.get_affordable_upgrade_count()
	_shop_badge_panel.visible = affordable_cnt > 0
	_lbl_shop_badge.text = str(affordable_cnt)

	for uid in GameState.UPGRADE_ORDER:
		var entry: Dictionary = _upgrade_cards[uid] as Dictionary
		var card: PanelContainer = entry["card"] as PanelContainer
		var accent: Color = entry["accent"] as Color
		var lbl_lvl: Label = entry["lbl_lvl"] as Label
		var lbl_stat: Label = entry["lbl_stat"] as Label
		var btn_buy: Button = entry["btn_buy"] as Button
		var lvl_bar: ProgressBar = entry["lvl_bar"] as ProgressBar

		var cur: int = GameState.get_upgrade_level(uid)
		var max_lvl: int = GameState.get_upgrade_max_level(uid)
		var bundle: Dictionary = GameState.get_upgrade_bundle(uid)
		var maxed: bool = bool(bundle["maxed"])
		var affordable: bool = bool(bundle["affordable"])
		var buy_cnt: int = int(bundle["count"])
		var cost: float = float(bundle["cost"])

		lbl_lvl.text = "Lv %d/%d" % [cur, max_lvl]
		lvl_bar.value = float(cur)

		var cur_str: String = GameState.format_upgrade_stat(uid, cur)
		if maxed:
			lbl_stat.text = "%s  (MAX)" % cur_str
			btn_buy.text = "MAXED"
			btn_buy.disabled = true
			UiThemeFactory.style_secondary_button(btn_buy, 10, 8, 6, 12, accent.darkened(0.35), Color("#1A2030"))
			card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#1A202E"), accent.darkened(0.45), 12, 1, 2, 10, 8))
		else:
			var next_str: String = GameState.format_upgrade_stat(uid, cur + buy_cnt)
			lbl_stat.text = "%s → %s" % [cur_str, next_str]
			var prefix: String = "+%d\n" % buy_cnt if buy_cnt > 1 else ""
			btn_buy.text = "%s✦ %s" % [prefix, NumberFormatter.compact(cost)]
			btn_buy.disabled = not affordable
			if affordable:
				UiThemeFactory.style_primary_button(btn_buy, 10, 8, 5, 12 if buy_cnt == 1 else 11, accent, accent.get_luminance() > 0.48)
				card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#242B42"), accent, 12, 1, 8, 10, 8))
			else:
				UiThemeFactory.style_secondary_button(btn_buy, 10, 8, 5, 12 if buy_cnt == 1 else 11, UiThemeFactory.BORDER_SUBTLE, Color("#1A1E2D"))
				card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.BORDER_SUBTLE, 12, 1, 3, 10, 8))


func _refresh_pressure_advice() -> void:
	var data: ScratchPhotoData = GameState.get_photo_data(_active_index)
	var pressure: float = GameState.get_foil_pressure()
	var hardness: float = maxf(0.1, data.foil_hardness)
	var ratio: float = pressure / hardness
	if ratio >= 0.98:
		_lbl_pressure_advice.text = "✓ Pressure %.2f× vs %.1f× Foil — Crisp 1-pass reveal!" % [pressure, hardness]
		_lbl_pressure_advice.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
		_panel_pressure_advice.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#132A23"), UiThemeFactory.ACCENT_EMERALD.darkened(0.35), 10, 1, 0, 10, 6))
	elif ratio >= 0.52:
		var passes: int = int(ceilf(1.0 / ratio))
		_lbl_pressure_advice.text = "• Pressure %.2f× vs %.1f× Foil (~%d passes to clear)" % [pressure, hardness, passes]
		_lbl_pressure_advice.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
		_panel_pressure_advice.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#292314"), UiThemeFactory.ACCENT_GOLD.darkened(0.35), 10, 1, 0, 10, 6))
	else:
		var passes: int = int(ceilf(1.0 / maxf(0.08, ratio)))
		_lbl_pressure_advice.text = "▲ Thick %.1f× Foil (~%d passes) — Upgrade Foil Pressure!" % [hardness, passes]
		_lbl_pressure_advice.add_theme_color_override("font_color", UiThemeFactory.ACCENT_COPPER)
		_panel_pressure_advice.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#2D1A1C"), UiThemeFactory.ACCENT_COPPER.darkened(0.25), 10, 1, 0, 10, 6))


# --- Signal Handlers ---

func _on_points_changed(_new_pts: float, _lifetime: float) -> void:
	_refresh_points_label(true)
	_refresh_upgrade_shop()


func _on_upgrade_purchased(uid: StringName, new_level: int, levels_added: int) -> void:
	_canvas.refresh_upgrade_stats()
	_refresh_upgrade_shop()
	_refresh_pressure_advice()
	_refresh_progress_controls(_canvas.get_revealed_ratio())
	var def: Dictionary = GameState.get_upgrade_def(uid)
	var title: String = String(def.get("title", "Upgrade"))
	_show_toast("✦ %s upgraded +%d → Lv %d (%s)" % [title, levels_added, new_level, GameState.format_upgrade_stat(uid, new_level)])
	# Subtle pop animation on purchased card
	if _upgrade_cards.has(uid):
		var card: PanelContainer = (_upgrade_cards[uid] as Dictionary)["card"] as PanelContainer
		card.pivot_offset = card.size * 0.5
		card.scale = Vector2(1.035, 1.035)
		var tw := create_tween()
		tw.tween_property(card, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_photo_state_changed(_idx: int) -> void:
	_btn_gallery.text = "Gallery (%d/%d)" % [GameState.get_completed_count(), GameState.get_photo_count()]
	_btn_prev_photo.disabled = _find_adjacent_playable(-1) == -1
	_btn_next_photo.disabled = _find_adjacent_playable(1) == -1


func _on_settings_changed() -> void:
	_btn_sfx.text = "SFX: ON" if GameState.sound_enabled else "SFX: OFF"
	_refresh_buy_mode_buttons()
	_refresh_upgrade_shop()
	_btn_prev_photo.disabled = _find_adjacent_playable(-1) == -1
	_btn_next_photo.disabled = _find_adjacent_playable(1) == -1


func _on_buy_upgrade_pressed(uid: StringName) -> void:
	var added: int = GameState.buy_upgrade(uid)
	if added > 0:
		SfxPlayer.play_upgrade()
	else:
		SfxPlayer.play_cant_afford()


func _cycle_buy_mode() -> void:
	SfxPlayer.play_ui_click()
	if GameState.buy_mode == 1:
		GameState.set_buy_mode(5)
	elif GameState.buy_mode == 5:
		GameState.set_buy_mode(-1)
	else:
		GameState.set_buy_mode(1)


func _on_canvas_progress(ratio: float) -> void:
	_refresh_progress_controls(ratio)
	_refresh_polaroid_footer()


func _on_canvas_charge(current: float, maximum: float, overheated: bool) -> void:
	var frac: float = clampf(current / maxf(0.01, maximum), 0.0, 1.0)
	_charge_bar.value = frac * 100.0
	_lbl_charge_val.text = "%d / %d" % [int(roundf(current)), int(roundf(maximum))]
	if overheated:
		_lbl_charge_status.text = "POLISHING"
		_lbl_charge_status.add_theme_color_override("font_color", UiThemeFactory.ACCENT_COPPER)
		UiThemeFactory.style_progress_bar(_charge_bar, UiThemeFactory.ACCENT_COPPER)
	elif frac < 0.30:
		_lbl_charge_status.text = "LOW EDGE"
		_lbl_charge_status.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
		UiThemeFactory.style_progress_bar(_charge_bar, UiThemeFactory.ACCENT_GOLD)
	else:
		_lbl_charge_status.text = "COIN EDGE"
		_lbl_charge_status.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
		UiThemeFactory.style_progress_bar(_charge_bar, UiThemeFactory.ACCENT_EMERALD)


func _on_canvas_streak(mult: float) -> void:
	_lbl_streak.text = "%.2f× STREAK" % mult
	if mult >= 2.0:
		_lbl_streak.add_theme_color_override("font_color", UiThemeFactory.ACCENT_ROSE)
		_badge_streak.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#381B2C"), UiThemeFactory.ACCENT_ROSE, 999, 1, 0, 10, 3))
	elif mult >= 1.35:
		_lbl_streak.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
		_badge_streak.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#332915"), UiThemeFactory.ACCENT_GOLD, 999, 1, 0, 10, 3))
	else:
		_lbl_streak.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		_badge_streak.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#22273B"), UiThemeFactory.BORDER_SUBTLE, 999, 1, 0, 10, 3))


func _on_canvas_milestone(milestone_idx: int, bonus: float) -> void:
	var pct: int = (milestone_idx + 1) * 25
	_show_toast("✦ %d%% Revealed! Milestone Bonus: +%s PTS" % [pct, NumberFormatter.compact(bonus)])


func _on_canvas_glint_popped(bonus: float, _screen_pos: Vector2) -> void:
	_update_glint_counter_label()
	_show_toast("✦ Lucky Glint! +%s PTS  &  +25%% Coin Edge!" % NumberFormatter.compact(bonus))


func _on_coin_overheated() -> void:
	_show_toast("Coin edge dulled! Release briefly or tap [Space] Polish to recharge.")


func _on_canvas_points_earned(amount: float, canvas_local_pos: Vector2, is_bonus: bool, tag: String) -> void:
	var global_pt: Vector2 = _canvas.global_position + canvas_local_pos
	var local_in_layer: Vector2 = global_pt - _popup_layer.global_position
	var lbl := Label.new()
	if is_bonus and not tag.is_empty():
		lbl.text = "%s  +%s" % [tag, NumberFormatter.compact(amount)]
		lbl.add_theme_font_size_override("font_size", 17)
		lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD_HOVER)
	else:
		lbl.text = "+%s" % NumberFormatter.compact(amount)
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color("#FFF8DC"))
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.10, 0.92))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.position = local_in_layer + Vector2(randf_range(-18.0, 18.0) - (52.0 if is_bonus else 18.0), -14.0)
	_popup_layer.add_child(lbl)

	var rise: float = 68.0 if is_bonus else 44.0
	var dur: float = 1.15 if is_bonus else 0.72
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - rise, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, dur * 0.55).set_delay(dur * 0.45)
	tw.finished.connect(lbl.queue_free)


func _on_canvas_completed(result: Dictionary) -> void:
	_refresh_all_hud()
	var first_time: bool = bool(result.get("first_time", false))
	var bonus: float = float(result.get("bonus", 0.0))
	if first_time:
		_show_toast("★ Print Revealed & Saved to Gallery! +%s PTS" % NumberFormatter.compact(bonus))
	else:
		_show_toast("★ Re-Foil Completed! +%s PTS Bonus!" % NumberFormatter.compact(bonus))
	# Short pause so the player savors the clean full photo + confetti shower before modal enters
	var timer := get_tree().create_timer(0.85)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(self) and _canvas.is_finished() and _active_modal_kind == &"":
			_open_completion_modal(result)
	)


func _on_refoil_pressed() -> void:
	SfxPlayer.play_refoil()
	GameState.refoil_photo(_active_index)
	_close_modal()
	_load_active_photo(_active_index, true)
	var rm: float = GameState.get_photo_replay_multiplier(_active_index)
	_show_toast("Fresh foil applied! Earn %.2f× points on this replay." % rm)


func _find_adjacent_playable(dir: int) -> int:
	var total: int = GameState.get_photo_count()
	var i: int = _active_index + dir
	while i >= 0 and i < total:
		if GameState.is_photo_playable(i):
			return i
		i += dir
	return -1


func _step_photo(dir: int) -> void:
	var nxt: int = _find_adjacent_playable(dir)
	if nxt == -1:
		return
	SfxPlayer.play_ui_click()
	_canvas.save_mask_now()
	_close_modal()
	_load_active_photo(nxt)


func _show_toast(message: String) -> void:
	_toast_label.text = message
	_toast_panel.visible = true
	_toast_panel.modulate = Color(1, 1, 1, 0)
	if _toast_tween != null:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast_panel, "modulate:a", 1.0, 0.16)
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.32)
	_toast_tween.finished.connect(func() -> void: _toast_panel.visible = false)


# --- Modals ---

func _clear_modal_host() -> void:
	for child in _modal_host.get_children():
		child.queue_free()


func _close_modal() -> void:
	_active_modal_kind = &""
	_modal_backdrop.visible = false
	_clear_modal_host()


func _on_modal_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			# Close when clicking outside the modal card
			if _modal_host.get_child_count() > 0:
				var card: Control = _modal_host.get_child(0) as Control
				if card != null and not card.get_global_rect().has_point(mb.global_position):
					SfxPlayer.play_ui_click()
					_close_modal()


func _open_completion_modal(result: Dictionary) -> void:
	_clear_modal_host()
	_active_modal_kind = &"complete"
	_modal_backdrop.visible = true

	var data: ScratchPhotoData = GameState.get_photo_data(_active_index)
	var first_time: bool = bool(result.get("first_time", false))
	var bonus: float = float(result.get("bonus", 0.0))
	var unlocked_next: int = int(result.get("unlocked_next", -1))

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(540.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.ACCENT_GOLD, 20, 2, 28, 26, 22))
	_modal_host.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(vbox)

	var banner_row := CenterContainer.new()
	vbox.add_child(banner_row)
	var badge_txt: String = "★ SAVED TO GALLERY (%d / %d)" % [GameState.get_completed_count(), GameState.get_photo_count()] if first_time else "★ RE-FOIL PRINT CLEARED!"
	banner_row.add_child(UiThemeFactory.make_badge(badge_txt, Color("#332914"), UiThemeFactory.ACCENT_GOLD_HOVER, 12, 14, 5))

	var title := Label.new()
	title.text = data.photo_title
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = data.location_subtitle
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vbox.add_child(sub)

	# Mini Polaroid Preview
	var pol := PanelContainer.new()
	pol.add_theme_stylebox_override("panel", UiThemeFactory.make_polaroid_frame(8, 16, 10, 10, 10))
	var pol_center := CenterContainer.new()
	pol_center.add_child(pol)
	vbox.add_child(pol_center)

	var tex_rect := TextureRect.new()
	tex_rect.texture = GameState.get_photo_texture(_active_index)
	tex_rect.custom_minimum_size = Vector2(360.0, 240.0)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pol.add_child(tex_rect)

	var cap := Label.new()
	cap.text = "\"%s\"" % data.caption
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.add_theme_font_size_override("font_size", 13)
	cap.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	vbox.add_child(cap)

	var reward_panel := PanelContainer.new()
	reward_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#152A22"), UiThemeFactory.ACCENT_EMERALD, 12, 1, 0, 16, 10))
	vbox.add_child(reward_panel)
	var reward_lbl := Label.new()
	var unlock_note: String = ""
	if unlocked_next != -1:
		unlock_note = "\nUnlocked #%02d: %s!" % [unlocked_next + 1, GameState.get_photo_data(unlocked_next).photo_title]
	reward_lbl.text = "Completion Bonus:  +✦ %s PTS%s" % [NumberFormatter.compact(bonus), unlock_note]
	reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reward_lbl.add_theme_font_size_override("font_size", 15)
	reward_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_EMERALD)
	reward_panel.add_child(reward_lbl)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 10)
	vbox.add_child(btns)

	var next_idx: int = _find_adjacent_playable(1)
	if next_idx != -1:
		var btn_next := Button.new()
		btn_next.text = "Next Photo →"
		UiThemeFactory.style_primary_button(btn_next, 11, 20, 10, 15, UiThemeFactory.ACCENT_GOLD, true)
		btn_next.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_close_modal()
			_load_active_photo(next_idx)
		)
		btns.add_child(btn_next)

	var btn_gal := Button.new()
	btn_gal.text = "Open Gallery"
	UiThemeFactory.style_secondary_button(btn_gal, 11, 16, 10, 14, UiThemeFactory.ACCENT_GOLD)
	btn_gal.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu(&"gallery")
	)
	btns.add_child(btn_gal)

	var btn_refoil := Button.new()
	btn_refoil.text = "↻ Re-Foil"
	UiThemeFactory.style_secondary_button(btn_refoil, 11, 14, 10, 14)
	btn_refoil.pressed.connect(_on_refoil_pressed)
	btns.add_child(btn_refoil)

	var btn_stay := Button.new()
	btn_stay.text = "Admire"
	UiThemeFactory.style_secondary_button(btn_stay, 11, 14, 10, 14)
	btn_stay.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close_modal()
	)
	btns.add_child(btn_stay)

	panel.pivot_offset = Vector2(270.0, 240.0)
	panel.scale = Vector2(0.92, 0.92)
	panel.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "modulate:a", 1.0, 0.20)


func _open_fullscreen_inspect_modal() -> void:
	_clear_modal_host()
	_active_modal_kind = &"inspect"
	_modal_backdrop.visible = true

	var data: ScratchPhotoData = GameState.get_photo_data(_active_index)
	var wrap := VBoxContainer.new()
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	wrap.add_theme_constant_override("separation", 12)
	_modal_host.add_child(wrap)

	var pol := PanelContainer.new()
	pol.add_theme_stylebox_override("panel", UiThemeFactory.make_polaroid_frame(10, 30, 16, 16, 16))
	wrap.add_child(pol)

	var vp: Vector2 = get_viewport_rect().size
	var tr := TextureRect.new()
	tr.texture = GameState.get_photo_texture(_active_index)
	tr.custom_minimum_size = Vector2(minf(920.0, vp.x - 140.0), minf(560.0, vp.y - 170.0))
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pol.add_child(tr)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	wrap.add_child(foot)

	var info := Label.new()
	info.text = "#%02d  %s  —  %s" % [_active_index + 1, data.photo_title, data.location_subtitle]
	info.add_theme_font_size_override("font_size", 16)
	info.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	foot.add_child(info)

	var btn_close := Button.new()
	btn_close.text = "Close [Esc]"
	UiThemeFactory.style_secondary_button(btn_close, 999, 16, 7, 13)
	btn_close.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close_modal()
	)
	foot.add_child(btn_close)


func _open_photo_switcher_modal() -> void:
	_clear_modal_host()
	_active_modal_kind = &"switcher"
	_modal_backdrop.visible = true

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(860.0, 540.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 18, 1, 24, 22, 18))
	_modal_host.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	var title := Label.new()
	title.text = "Switch Photo Card  (%d / %d Unlocked in Gallery)" % [GameState.get_completed_count(), GameState.get_photo_count()]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	hdr.add_child(title)

	var btn_x := Button.new()
	btn_x.text = "Close"
	UiThemeFactory.style_secondary_button(btn_x, 999, 14, 6, 13)
	btn_x.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close_modal()
	)
	hdr.add_child(btn_x)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)

	for i in range(GameState.get_photo_count()):
		var data: ScratchPhotoData = GameState.get_photo_data(i)
		var playable: bool = GameState.is_photo_playable(i)
		var done: bool = GameState.photo_completed[i]
		var prog: float = GameState.photo_progress[i]
		var is_cur: bool = i == _active_index

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var border_c: Color = UiThemeFactory.ACCENT_GOLD if is_cur else (UiThemeFactory.ACCENT_EMERALD.darkened(0.25) if done else UiThemeFactory.BORDER_SUBTLE)
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, border_c, 12, 2 if is_cur else 1, 6, 10, 10))
		grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		# Thumbnail or metallic foil cover preview
		var thumb_frame := PanelContainer.new()
		thumb_frame.custom_minimum_size = Vector2(0.0, 92.0)
		thumb_frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(data.foil_color_b.darkened(0.15), data.foil_color_a, 8, 1, 0, 0, 0))
		thumb_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		cv.add_child(thumb_frame)

		if done:
			var tr := TextureRect.new()
			tr.texture = GameState.get_photo_texture(i)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.set_anchors_preset(Control.PRESET_FULL_RECT)
			thumb_frame.add_child(tr)
		else:
			var foil_lbl := Label.new()
			foil_lbl.text = "%s\n%.1f× Foil" % [data.foil_name, data.foil_hardness] if playable else "LOCKED\n%.1f× Foil" % data.foil_hardness
			foil_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			foil_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			foil_lbl.add_theme_font_size_override("font_size", 12)
			foil_lbl.add_theme_color_override("font_color", Color("#FFFFFF") if playable else Color("#C8CCE0"))
			thumb_frame.add_child(foil_lbl)

		var t_lbl := Label.new()
		t_lbl.text = "#%02d  %s" % [i + 1, data.photo_title if (done or playable) else "Mystery Print"]
		t_lbl.add_theme_font_size_override("font_size", 12)
		t_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		t_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		cv.add_child(t_lbl)

		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(0.0, 6.0)
		pb.value = 100.0 if (done and prog >= 0.999) else prog * 100.0
		UiThemeFactory.style_progress_bar(pb, UiThemeFactory.ACCENT_EMERALD if done else UiThemeFactory.ACCENT_GOLD)
		cv.add_child(pb)

		var btn := Button.new()
		var target_i: int = i
		if is_cur:
			btn.text = "Playing"
			btn.disabled = true
			UiThemeFactory.style_secondary_button(btn, 8, 8, 5, 11, UiThemeFactory.ACCENT_GOLD)
		elif playable:
			btn.text = "Cleared ✓" if (done and prog >= 0.999) else ("Resume %d%%" % int(roundf(prog * 100.0)) if prog > 0.01 else "Scratch")
			UiThemeFactory.style_primary_button(btn, 8, 8, 5, 11, UiThemeFactory.ACCENT_GOLD if not done else UiThemeFactory.ACCENT_EMERALD, true)
			btn.pressed.connect(func() -> void:
				SfxPlayer.play_ui_click()
				_canvas.save_mask_now()
				_close_modal()
				_load_active_photo(target_i)
			)
		elif data.early_unlock_cost > 0.0:
			var can_buy: bool = GameState.points >= data.early_unlock_cost
			btn.text = "Unlock ✦ %s" % NumberFormatter.compact(data.early_unlock_cost)
			btn.disabled = not can_buy
			if can_buy:
				UiThemeFactory.style_primary_button(btn, 8, 8, 5, 11, UiThemeFactory.ACCENT_VIOLET, false)
			else:
				UiThemeFactory.style_secondary_button(btn, 8, 8, 5, 11)
			btn.pressed.connect(func() -> void:
				if GameState.try_early_unlock_photo(target_i):
					SfxPlayer.play_upgrade()
					_canvas.save_mask_now()
					_close_modal()
					_load_active_photo(target_i)
			)
		else:
			btn.text = "Clear #%02d" % i
			btn.disabled = true
			UiThemeFactory.style_secondary_button(btn, 8, 8, 5, 11)
		cv.add_child(btn)


func _open_settings_modal() -> void:
	_clear_modal_host()
	_active_modal_kind = &"settings"
	_modal_backdrop.visible = true

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(440.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 18, 1, 24, 24, 20))
	_modal_host.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vbox.add_child(title)

	var thresh_pct: int = int(roundf((GameState.pack.completion_threshold if GameState.pack != null else 0.92) * 100.0))
	vbox.add_child(_make_toggle_row("Sound Effects (Procedural Foil SFX)", GameState.sound_enabled, GameState.set_sound_enabled))
	vbox.add_child(_make_toggle_row("Foil Shavings & Confetti Particles", GameState.particles_enabled, GameState.set_particles_enabled))
	vbox.add_child(_make_toggle_row("Auto-Peel Remaining Foil at %d%%" % thresh_pct, GameState.auto_peel_enabled, GameState.set_auto_peel_enabled))
	vbox.add_child(_make_toggle_row("Show Coin Drag Speed Tether", GameState.show_cursor_tether, GameState.set_show_cursor_tether))
	vbox.add_child(_make_toggle_row("Unlock All Photos Immediately", GameState.unlock_all_photos, GameState.set_unlock_all_photos))

	var shortcuts := Label.new()
	shortcuts.text = "Shortcuts:  [Space] Polish Coin  •  [1–6] Buy Upgrade  •  [B] Buy Mode  •  [P] Peel Rest  •  [ / ] Prev/Next Photo  •  [G] Gallery"
	shortcuts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shortcuts.add_theme_font_size_override("font_size", 11)
	shortcuts.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vbox.add_child(shortcuts)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	vbox.add_child(btn_row)

	var btn_done := Button.new()
	btn_done.text = "Done"
	UiThemeFactory.style_primary_button(btn_done, 10, 22, 8, 14, UiThemeFactory.ACCENT_GOLD, true)
	btn_done.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_close_modal()
	)
	btn_row.add_child(btn_done)


func _make_toggle_row(label_text: String, initial: bool, setter: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	row.add_child(lbl)

	var cb := CheckButton.new()
	cb.button_pressed = initial
	cb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cb.toggled.connect(func(v: bool) -> void:
		setter.call(v)
		SfxPlayer.play_ui_click()
	)
	row.add_child(cb)
	return row


class _StudioBackdrop extends Control:
	var _accent: Color = UiThemeFactory.ACCENT_GOLD

	func set_accent(c: Color) -> void:
		_accent = c
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, UiThemeFactory.BG_DARK)
		var desk_center := Vector2(size.x * 0.36, size.y * 0.48)
		for i in range(6, 0, -1):
			var frac: float = float(i) / 6.0
			var rad: float = maxf(size.x, size.y) * 0.56 * frac
			var col := Color(_accent.r, _accent.g, _accent.b, 0.022 * (1.15 - frac))
			draw_circle(desk_center, rad, col)
		# Subtle architectural grid dots
		var step: float = 42.0
		var dot_col := Color(0.75, 0.80, 0.95, 0.035)
		var y: float = 20.0
		while y < size.y:
			var x: float = 20.0
			while x < size.x:
				draw_circle(Vector2(x, y), 1.2, dot_col)
				x += step
			y += step
