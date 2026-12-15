extends Control
## Main Trading Floor scene for Manga Exchange.
## Combines the real-time Market Board (left), Hero Manga Cover Showcase + Live Stock Chart
## + Rapid Order Desk (center), Advance Hype Briefs Insider Wire (right), scrolling LED Ticker Tape,
## Closing Bell Settlement report, floating P&L popups, and modal integrations.

const BACKDROP_SHADER_PATH := "res://shaders/exchange_backdrop.gdshader"
const QTY_MODES: Array[int] = [1, 5, 10, -1] # -1 = MAX

var _engine := MarketEngine.new()
var _bg_mat: ShaderMaterial
var _root_shake_wrap: Control
var _time_sec: float = 0.0
var _shake_trauma: float = 0.0

var _selected_slot: int = 0
var _qty_mode_idx: int = 1 # default x5 for snappy trading
var _manual_paused: bool = false
var _timer_phase_cached: int = -1
var _goal_passed_cached: int = -1
var _hero_hype_style_key: String = ""

# Top HUD references
var _day_pill_lbl: Label
var _cash_lbl: Label
var _holdings_lbl: Label
var _worth_lbl: Label
var _goal_lbl: Label
var _goal_bar: ProgressBar
var _timer_panel: PanelContainer
var _timer_style: StyleBoxFlat
var _timer_lbl: Label
var _timer_sub_lbl: Label
var _timer_bar: ProgressBar
var _ticker_tape: TickerTape

# Left column: Market Board rows
var _board_vbox: VBoxContainer
var _row_widgets: Array[Dictionary] = []

# Center column: Hero Cover + Chart + Execution Desk
var _hero_cover: MangaCoverSlab
var _hero_title_lbl: Label
var _hero_meta_lbl: Label
var _hero_formula_lbl: Label
var _hero_price_lbl: Label
var _hero_delta_lbl: Label
var _hero_range_lbl: Label
var _hero_hype_banner: PanelContainer
var _hero_hype_lbl: Label
var _stock_chart: StockChart

var _pos_owned_lbl: Label
var _pos_avg_lbl: Label
var _pos_val_lbl: Label
var _pos_pnl_lbl: Label
var _pos_fee_lbl: Label
var _qty_btns: Array[Button] = []
var _buy_btn: Button
var _allin_btn: Button
var _sell_btn: Button
var _dump_btn: Button
var _liquidate_btn: Button
var _holdings_bar: HBoxContainer

# Right column: Advance Hype Briefs
var _brief_count_lbl: Label
var _briefs_vbox: VBoxContainer
var _brief_cards: Array[Dictionary] = []
var _brief_signature: String = ""

# Floating popups layer
var _float_layer: Control
var _floats: Array[Dictionary] = []

# Overlays & Modals
var _pause_overlay: Control
var _settlement_overlay: Control
var _settle_grade_lbl: Label
var _settle_status_lbl: Label
var _settle_stats_lbl: Label
var _settle_flip_cover: TextureRect
var _settle_flip_lbl: Label
var _settle_vault_lbl: Label
var _settle_next_btn: Button
var _last_settlement: Dictionary = {}

var _gallery_modal: CoverGalleryModal
var _upgrades_modal: UpgradesModal
var _settings_modal: SettingsModal


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_connect_engine()
	_start_day(GameState.run_day, GameState.run_cash)


func _connect_engine() -> void:
	_engine.market_ticked.connect(_on_market_ticked)
	_engine.brief_arrived.connect(_on_brief_arrived)
	_engine.brief_triggered.connect(_on_brief_triggered)
	_engine.trade_executed.connect(_on_trade_executed)
	_engine.urgent_second.connect(_on_urgent_second)
	_engine.session_closed.connect(_on_session_closed)


func _start_day(day_num: int, start_cash: float) -> void:
	_manual_paused = false
	_pause_overlay.visible = false
	_settlement_overlay.visible = false
	_selected_slot = 0
	_brief_signature = ""

	_engine.setup_day(day_num, start_cash)
	_rebuild_market_board()
	_refresh_all_ui()
	_ticker_tape.update_from_engine(_engine)
	SfxPlayer.play_opening_bell()
	_spawn_float("DAY %d OPENING BELL!  GOAL: %s" % [day_num, NumberFormatter.cash(_engine.quota_target)], UiThemeFactory.ACCENT_GOLD, Vector2(size.x * 0.5, 130.0), 18)


func _is_any_modal_open() -> bool:
	return _gallery_modal.visible or _upgrades_modal.visible or _settings_modal.visible or _pause_overlay.visible or _settlement_overlay.visible


func _sync_pause_state() -> void:
	_engine.is_paused = _manual_paused or _is_any_modal_open()


func _unhandled_input(event: InputEvent) -> void:
	if _gallery_modal.visible or _upgrades_modal.visible or _settings_modal.visible:
		return

	if event is InputEventKey:
		var k := event as InputEventKey
		if not k.pressed or k.echo:
			return

		if _settlement_overlay.visible:
			if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
				_on_settlement_continue()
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
			KEY_G:
				SfxPlayer.play_ui_click()
				_gallery_modal.open_gallery()
				_sync_pause_state()
				get_viewport().set_input_as_handled()
			KEY_S:
				if not _pause_overlay.visible:
					SfxPlayer.play_ui_click()
					_settings_modal.open_modal()
					_sync_pause_state()
					get_viewport().set_input_as_handled()
			KEY_F:
				if not _pause_overlay.visible:
					_open_selected_cover_inspector()
					get_viewport().set_input_as_handled()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8:
				if not _pause_overlay.visible:
					var idx: int = int(k.keycode) - int(KEY_1)
					if idx >= 0 and idx < _engine.listings.size():
						_select_slot(idx)
						get_viewport().set_input_as_handled()
			KEY_UP, KEY_W:
				if not _pause_overlay.visible and not _engine.listings.is_empty():
					_select_slot(posmod(_selected_slot - 1, _engine.listings.size()))
					get_viewport().set_input_as_handled()
			KEY_DOWN:
				if not _pause_overlay.visible and not _engine.listings.is_empty():
					_select_slot(posmod(_selected_slot + 1, _engine.listings.size()))
					get_viewport().set_input_as_handled()
			KEY_Q, KEY_B:
				if not _pause_overlay.visible:
					_execute_buy_selected(false)
					get_viewport().set_input_as_handled()
			KEY_A:
				if not _pause_overlay.visible:
					_execute_buy_selected(true)
					get_viewport().set_input_as_handled()
			KEY_E, KEY_X:
				if not _pause_overlay.visible:
					_execute_sell_selected(false)
					get_viewport().set_input_as_handled()
			KEY_D:
				if not _pause_overlay.visible:
					_execute_sell_selected(true)
					get_viewport().set_input_as_handled()
			KEY_Z, KEY_TAB:
				if not _pause_overlay.visible:
					SfxPlayer.play_ui_click()
					_qty_mode_idx = (_qty_mode_idx + 1) % QTY_MODES.size()
					_refresh_order_desk()
					get_viewport().set_input_as_handled()
			KEY_L:
				if not _pause_overlay.visible:
					_execute_liquidate_all()
					get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_time_sec += delta
	_sync_pause_state()
	_engine.step(delta)

	# Backdrop shader updates
	var panic_amt: float = 0.0
	if _engine.is_running and _engine.time_left <= 15.0:
		panic_amt = clampf((15.0 - _engine.time_left) / 15.0, 0.25, 1.0)
	if _bg_mat != null:
		_bg_mat.set_shader_parameter("time_sec", _time_sec)
		_bg_mat.set_shader_parameter("bull_mood", _engine.market_mood)
		_bg_mat.set_shader_parameter("hype_glow", _engine.active_hype_intensity)
		_bg_mat.set_shader_parameter("panic_pulse", panic_amt)

	# Smooth screen shake
	if _shake_trauma > 0.001 and GameState.screen_shake_enabled:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.8)
		var mag: float = _shake_trauma * _shake_trauma * 8.5
		_root_shake_wrap.position = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	else:
		_root_shake_wrap.position = Vector2.ZERO

	# Live clock & brief countdown updates every frame
	_refresh_timer_hud()
	_refresh_briefs_panel(false)
	_refresh_hero_hype_banner()
	_update_floats(delta)


func _build_ui() -> void:
	# 1) Backdrop Shader
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = UiThemeFactory.BG_VOID
	if ResourceLoader.exists(BACKDROP_SHADER_PATH):
		var sh: Shader = ResourceLoader.load(BACKDROP_SHADER_PATH) as Shader
		if sh != null:
			_bg_mat = ShaderMaterial.new()
			_bg_mat.shader = sh
			bg.material = _bg_mat
	add_child(bg)

	# 2) Shake container holding full trading terminal layout
	_root_shake_wrap = Control.new()
	_root_shake_wrap.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root_shake_wrap)

	var vroot := VBoxContainer.new()
	vroot.set_anchors_preset(Control.PRESET_FULL_RECT)
	vroot.add_theme_constant_override("separation", 0)
	_root_shake_wrap.add_child(vroot)

	# --- TOP HUD BAR ---
	var hud_panel := PanelContainer.new()
	hud_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.06, 0.085, 0.145, 0.96), UiThemeFactory.BORDER_SUBTLE, 0, 0, 8, 14, 7))
	vroot.add_child(hud_panel)

	var hud := HBoxContainer.new()
	hud.add_theme_constant_override("separation", 10)
	hud_panel.add_child(hud)

	# Day Badge
	var day_pill := PanelContainer.new()
	day_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.ACCENT_MAGENTA, UiThemeFactory.ACCENT_MAGENTA.lightened(0.3), 8, 1, 0, 10, 4))
	hud.add_child(day_pill)
	_day_pill_lbl = Label.new()
	_day_pill_lbl.text = "TMX • DAY 1"
	_day_pill_lbl.add_theme_font_size_override("font_size", 12)
	_day_pill_lbl.add_theme_color_override("font_color", Color("#FFFFFF"))
	day_pill.add_child(_day_pill_lbl)

	# Cash + Holdings + Net Worth / Goal
	_cash_lbl = _add_hud_metric(hud, "CASH", "$1,000", UiThemeFactory.ACCENT_BULL)
	_holdings_lbl = _add_hud_metric(hud, "MANGA VALUE", "$0", UiThemeFactory.ACCENT_CYAN)

	var worth_box := PanelContainer.new()
	worth_box.custom_minimum_size = Vector2(204.0, 0.0)
	worth_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_STRONG, 9, 1, 0, 10, 4))
	hud.add_child(worth_box)

	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 2)
	worth_box.add_child(wvb)

	var wtop := HBoxContainer.new()
	wvb.add_child(wtop)

	_worth_lbl = Label.new()
	_worth_lbl.text = "NET: $1,000"
	_worth_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_worth_lbl.add_theme_font_size_override("font_size", 12)
	_worth_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	wtop.add_child(_worth_lbl)

	_goal_lbl = Label.new()
	_goal_lbl.text = "GOAL: $1,450"
	_goal_lbl.add_theme_font_size_override("font_size", 11)
	_goal_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	wtop.add_child(_goal_lbl)

	_goal_bar = ProgressBar.new()
	_goal_bar.custom_minimum_size = Vector2(0.0, 6.0)
	_goal_bar.min_value = 0.0
	_goal_bar.max_value = 100.0
	UiThemeFactory.style_progress_bar(_goal_bar, UiThemeFactory.ACCENT_GOLD)
	wvb.add_child(_goal_bar)

	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(sp_l)

	# CENTER HERO COUNTDOWN TIMER
	_timer_panel = PanelContainer.new()
	_timer_panel.custom_minimum_size = Vector2(198.0, 0.0)
	_timer_style = UiThemeFactory.make_panel(Color("#0E1A2C"), UiThemeFactory.ACCENT_CYAN, 10, 2, 10, 12, 4)
	_timer_panel.add_theme_stylebox_override("panel", _timer_style)
	hud.add_child(_timer_panel)

	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 2)
	_timer_panel.add_child(tvb)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 6)
	tvb.add_child(thb)

	_timer_sub_lbl = Label.new()
	_timer_sub_lbl.text = "CLOSING BELL"
	_timer_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timer_sub_lbl.add_theme_font_size_override("font_size", 10)
	_timer_sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	thb.add_child(_timer_sub_lbl)

	_timer_lbl = Label.new()
	_timer_lbl.text = "01:15"
	_timer_lbl.add_theme_font_size_override("font_size", 18)
	_timer_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	thb.add_child(_timer_lbl)

	_timer_bar = ProgressBar.new()
	_timer_bar.custom_minimum_size = Vector2(0.0, 5.0)
	_timer_bar.min_value = 0.0
	_timer_bar.max_value = 100.0
	UiThemeFactory.style_progress_bar(_timer_bar, UiThemeFactory.ACCENT_CYAN)
	tvb.add_child(_timer_bar)

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud.add_child(sp_r)

	# Right Utility Buttons
	var gal_btn := Button.new()
	gal_btn.text = "COVERS [G]"
	gal_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(gal_btn, 8, 10, 5, 11, UiThemeFactory.ACCENT_MAGENTA, UiThemeFactory.BG_CARD)
	gal_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_gallery_modal.open_gallery()
		_sync_pause_state()
	)
	hud.add_child(gal_btn)

	var pause_btn := Button.new()
	pause_btn.text = "PAUSE [P]"
	pause_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(pause_btn, 8, 10, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	pause_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_pause()
	)
	hud.add_child(pause_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS"
	set_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(set_btn, 8, 10, 5, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
		_sync_pause_state()
	)
	hud.add_child(set_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(menu_btn, 8, 10, 5, 11, UiThemeFactory.ACCENT_BEAR, Color("#24131B"))
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu()
	)
	hud.add_child(menu_btn)

	# --- LIVE SCROLLING LED TICKER TAPE ---
	_ticker_tape = TickerTape.new()
	vroot.add_child(_ticker_tape)

	# --- MAIN 3-COLUMN TRADING FLOOR ---
	var floor_margin := MarginContainer.new()
	floor_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	floor_margin.add_theme_constant_override("margin_left", 12)
	floor_margin.add_theme_constant_override("margin_right", 12)
	floor_margin.add_theme_constant_override("margin_top", 10)
	floor_margin.add_theme_constant_override("margin_bottom", 10)
	vroot.add_child(floor_margin)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 10)
	floor_margin.add_child(cols)

	# =========================================================
	# LEFT COLUMN: MARKET FLOOR LISTINGS [1–8]
	# =========================================================
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(318.0, 0.0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.075, 0.105, 0.175, 0.93), UiThemeFactory.BORDER_SUBTLE, 13, 1, 10, 10, 9))
	cols.add_child(left_panel)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 7)
	left_panel.add_child(lvb)

	var lh := HBoxContainer.new()
	lvb.add_child(lh)

	var l_title := Label.new()
	l_title.text = "MARKET BOARD  [1–8]"
	l_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_title.add_theme_font_size_override("font_size", 13)
	l_title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	lh.add_child(l_title)

	var l_sub := Label.new()
	l_sub.text = "ISSUE • RARITY • LIVE"
	l_sub.add_theme_font_size_override("font_size", 9)
	l_sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	lh.add_child(l_sub)

	var board_scroll := ScrollContainer.new()
	board_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lvb.add_child(board_scroll)

	_board_vbox = VBoxContainer.new()
	_board_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_vbox.add_theme_constant_override("separation", 6)
	board_scroll.add_child(_board_vbox)

	# =========================================================
	# CENTER COLUMN: HERO COVER + LIVE CHART + EXECUTION DESK
	# =========================================================
	var center_vb := VBoxContainer.new()
	center_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_vb.add_theme_constant_override("separation", 9)
	cols.add_child(center_vb)

	# TOP STAGE: Cover Slab + Identity + Live Chart
	var stage_panel := PanelContainer.new()
	stage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_panel.size_flags_stretch_ratio = 1.25
	stage_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.11, 0.19, 0.94), UiThemeFactory.BORDER_STRONG, 13, 1, 12, 12, 10))
	center_vb.add_child(stage_panel)

	var stage_hb := HBoxContainer.new()
	stage_hb.add_theme_constant_override("separation", 13)
	stage_panel.add_child(stage_hb)

	# Hero Graded Holo Cover Slab
	_hero_cover = MangaCoverSlab.new(true)
	_hero_cover.custom_minimum_size = Vector2(186.0, 276.0)
	_hero_cover.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_cover.cover_clicked.connect(_open_selected_cover_inspector)
	stage_hb.add_child(_hero_cover)

	# Right side of stage: Header + Valuation Formula + Live Price + Hype Alert + StockChart
	var chart_col := VBoxContainer.new()
	chart_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chart_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chart_col.add_theme_constant_override("separation", 5)
	stage_hb.add_child(chart_col)

	var id_row := HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 8)
	chart_col.add_child(id_row)

	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 1)
	id_row.add_child(title_box)

	_hero_title_lbl = Label.new()
	_hero_title_lbl.text = "KATANA RAMEN"
	_hero_title_lbl.clip_text = true
	_hero_title_lbl.add_theme_font_size_override("font_size", 21)
	_hero_title_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	title_box.add_child(_hero_title_lbl)

	_hero_meta_lbl = Label.new()
	_hero_meta_lbl.text = "KNTR  •  SHONEN BATTLE  •  BY CHEF KENJI BLADE"
	_hero_meta_lbl.clip_text = true
	_hero_meta_lbl.add_theme_font_size_override("font_size", 10)
	_hero_meta_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	title_box.add_child(_hero_meta_lbl)

	var price_box := VBoxContainer.new()
	price_box.add_theme_constant_override("separation", 0)
	id_row.add_child(price_box)

	_hero_price_lbl = Label.new()
	_hero_price_lbl.text = "$128.50"
	_hero_price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hero_price_lbl.add_theme_font_size_override("font_size", 24)
	_hero_price_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
	price_box.add_child(_hero_price_lbl)

	_hero_delta_lbl = Label.new()
	_hero_delta_lbl.text = "▲ +14.2%"
	_hero_delta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hero_delta_lbl.add_theme_font_size_override("font_size", 12)
	_hero_delta_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
	price_box.add_child(_hero_delta_lbl)

	# Valuation Formula Strip + High/Low
	var formula_row := HBoxContainer.new()
	formula_row.add_theme_constant_override("separation", 6)
	chart_col.add_child(formula_row)

	_hero_formula_lbl = Label.new()
	_hero_formula_lbl.text = "Vol. 1 DEBUT (×1.65)  •  1ST-PRINT FOIL (×4.25)  •  9.8 MINT (×1.16)"
	_hero_formula_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_formula_lbl.clip_text = true
	_hero_formula_lbl.add_theme_font_size_override("font_size", 10)
	_hero_formula_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	formula_row.add_child(_hero_formula_lbl)

	_hero_range_lbl = Label.new()
	_hero_range_lbl.text = "L:$110 H:$140"
	_hero_range_lbl.add_theme_font_size_override("font_size", 10)
	_hero_range_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	formula_row.add_child(_hero_range_lbl)

	# Inline Contextual Hype Alert Banner (only visible when a brief targets selected manga!)
	_hero_hype_banner = PanelContainer.new()
	_hero_hype_banner.visible = false
	_hero_hype_banner.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#241C0C"), UiThemeFactory.ACCENT_GOLD, 7, 1, 0, 8, 3))
	chart_col.add_child(_hero_hype_banner)

	_hero_hype_lbl = Label.new()
	_hero_hype_lbl.text = ""
	_hero_hype_lbl.clip_text = true
	_hero_hype_lbl.add_theme_font_size_override("font_size", 11)
	_hero_hype_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	_hero_hype_banner.add_child(_hero_hype_lbl)

	# Live Interactive Stock Chart
	_stock_chart = StockChart.new()
	_stock_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stock_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stock_chart.custom_minimum_size = Vector2(200.0, 155.0)
	chart_col.add_child(_stock_chart)

	# BOTTOM STAGE: Position Telemetry + Rapid Trade Order Desk + Portfolio Bar
	var desk_panel := PanelContainer.new()
	desk_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.11, 0.19, 0.94), UiThemeFactory.BORDER_SUBTLE, 13, 1, 10, 13, 10))
	center_vb.add_child(desk_panel)

	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 9)
	desk_panel.add_child(dvb)

	# Position Telemetry Row
	var pos_row := HBoxContainer.new()
	pos_row.add_theme_constant_override("separation", 8)
	dvb.add_child(pos_row)

	_pos_owned_lbl = _add_pos_chip(pos_row, "OWNED", "0 copies", UiThemeFactory.TEXT_PRIMARY)
	_pos_avg_lbl = _add_pos_chip(pos_row, "AVG COST", "—", UiThemeFactory.ACCENT_GOLD)
	_pos_val_lbl = _add_pos_chip(pos_row, "POSITION VAL", "$0", UiThemeFactory.ACCENT_CYAN)
	_pos_pnl_lbl = _add_pos_chip(pos_row, "UNREALIZED P&L", "$0", UiThemeFactory.TEXT_MUTED)

	# Quantity Selector Row + Fee + Liquidate All
	var qty_row := HBoxContainer.new()
	qty_row.add_theme_constant_override("separation", 6)
	dvb.add_child(qty_row)

	var q_hdr := Label.new()
	q_hdr.text = "ORDER QTY [Z]:"
	q_hdr.add_theme_font_size_override("font_size", 11)
	q_hdr.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	qty_row.add_child(q_hdr)

	_qty_btns.clear()
	var qty_labels: Array[String] = ["x1", "x5", "x10", "MAX"]
	for i in range(QTY_MODES.size()):
		var qb := Button.new()
		qb.text = qty_labels[i]
		qb.custom_minimum_size = Vector2(52.0, 26.0)
		qb.focus_mode = Control.FOCUS_NONE
		var captured_i: int = i
		qb.pressed.connect(func() -> void:
			SfxPlayer.play_ui_click()
			_qty_mode_idx = captured_i
			_refresh_order_desk()
		)
		qty_row.add_child(qb)
		_qty_btns.append(qb)

	_pos_fee_lbl = Label.new()
	_pos_fee_lbl.text = "FEE: 2.5%"
	_pos_fee_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pos_fee_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pos_fee_lbl.add_theme_font_size_override("font_size", 11)
	_pos_fee_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	qty_row.add_child(_pos_fee_lbl)

	_liquidate_btn = Button.new()
	_liquidate_btn.text = "LIQUIDATE ALL [L]"
	_liquidate_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_liquidate_btn, 8, 10, 4, 11, UiThemeFactory.ACCENT_AMBER, Color("#241B10"))
	_liquidate_btn.pressed.connect(_execute_liquidate_all)
	qty_row.add_child(_liquidate_btn)

	# Rapid BUY / SELL Execution Buttons Row
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	dvb.add_child(action_row)

	_buy_btn = Button.new()
	_buy_btn.text = "BUY x5  •  $500  [Q]"
	_buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_buy_btn.custom_minimum_size = Vector2(0.0, 48.0)
	_buy_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_primary_button(_buy_btn, 10, 12, 8, 14, UiThemeFactory.ACCENT_BULL, true)
	_buy_btn.pressed.connect(func() -> void: _execute_buy_selected(false))
	action_row.add_child(_buy_btn)

	_allin_btn = Button.new()
	_allin_btn.text = "ALL-IN\n[A]"
	_allin_btn.custom_minimum_size = Vector2(78.0, 48.0)
	_allin_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_allin_btn, 10, 6, 4, 11, UiThemeFactory.ACCENT_BULL, Color("#10271E"))
	_allin_btn.pressed.connect(func() -> void: _execute_buy_selected(true))
	action_row.add_child(_allin_btn)

	_sell_btn = Button.new()
	_sell_btn.text = "SELL x5  •  $0  [E]"
	_sell_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sell_btn.custom_minimum_size = Vector2(0.0, 48.0)
	_sell_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_primary_button(_sell_btn, 10, 12, 8, 13, UiThemeFactory.ACCENT_BEAR, false)
	_sell_btn.pressed.connect(func() -> void: _execute_sell_selected(false))
	action_row.add_child(_sell_btn)

	_dump_btn = Button.new()
	_dump_btn.text = "DUMP\n[D]"
	_dump_btn.custom_minimum_size = Vector2(78.0, 48.0)
	_dump_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(_dump_btn, 10, 6, 4, 11, UiThemeFactory.ACCENT_BEAR, Color("#2A131C"))
	_dump_btn.pressed.connect(func() -> void: _execute_sell_selected(true))
	action_row.add_child(_dump_btn)

	# Quick Portfolio Holdings Jump Strip
	var hold_panel := PanelContainer.new()
	hold_panel.custom_minimum_size = Vector2(0.0, 38.0)
	hold_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_SUBTLE, 9, 1, 0, 10, 5))
	dvb.add_child(hold_panel)

	var h_scroll := ScrollContainer.new()
	h_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	hold_panel.add_child(h_scroll)

	_holdings_bar = HBoxContainer.new()
	_holdings_bar.add_theme_constant_override("separation", 6)
	h_scroll.add_child(_holdings_bar)

	# =========================================================
	# RIGHT COLUMN: ADVANCE HYPE BRIEFS ("INSIDER WIRE")
	# =========================================================
	var right_panel := PanelContainer.new()
	right_panel.custom_minimum_size = Vector2(332.0, 0.0)
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.075, 0.105, 0.175, 0.93), UiThemeFactory.ACCENT_GOLD.lerp(UiThemeFactory.BORDER_SUBTLE, 0.45), 13, 1, 10, 10, 9))
	cols.add_child(right_panel)

	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 7)
	right_panel.add_child(rvb)

	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 6)
	rvb.add_child(rh)

	var r_title := Label.new()
	r_title.text = "⚡ ADVANCE HYPE BRIEFS"
	r_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_title.add_theme_font_size_override("font_size", 13)
	r_title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	rh.add_child(r_title)

	_brief_count_lbl = Label.new()
	_brief_count_lbl.text = "0 LEADS"
	_brief_count_lbl.add_theme_font_size_override("font_size", 10)
	_brief_count_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	rh.add_child(_brief_count_lbl)

	var r_tip := Label.new()
	r_tip.text = "Intel drops early! Click any brief to jump to that manga & buy cheap BEFORE the timer hits 0s."
	r_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r_tip.add_theme_font_size_override("font_size", 10)
	r_tip.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	rvb.add_child(r_tip)

	var brief_scroll := ScrollContainer.new()
	brief_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	brief_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rvb.add_child(brief_scroll)

	_briefs_vbox = VBoxContainer.new()
	_briefs_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_briefs_vbox.add_theme_constant_override("separation", 8)
	brief_scroll.add_child(_briefs_vbox)

	# --- FLOATING POPUP LAYER ---
	_float_layer = Control.new()
	_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_float_layer)

	# --- OVERLAYS & MODALS ---
	_build_pause_overlay()
	_build_settlement_overlay()

	_gallery_modal = CoverGalleryModal.new()
	_gallery_modal.closed.connect(_sync_pause_state)
	add_child(_gallery_modal)

	_upgrades_modal = UpgradesModal.new()
	_upgrades_modal.closed.connect(func() -> void:
		_sync_pause_state()
		_refresh_order_desk()
	)
	add_child(_upgrades_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_sync_pause_state)
	add_child(_settings_modal)


func _add_hud_metric(parent: HBoxContainer, caption: String, init_val: String, col: Color) -> Label:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_SUBTLE, 9, 1, 0, 10, 4))
	parent.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	pc.add_child(vb)

	var l1 := Label.new()
	l1.text = caption
	l1.add_theme_font_size_override("font_size", 9)
	l1.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(l1)

	var l2 := Label.new()
	l2.text = init_val
	l2.add_theme_font_size_override("font_size", 14)
	l2.add_theme_color_override("font_color", col)
	vb.add_child(l2)
	return l2


func _add_pos_chip(parent: HBoxContainer, caption: String, init_val: String, col: Color) -> Label:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_MID, UiThemeFactory.BORDER_SUBTLE, 8, 1, 0, 8, 5))
	parent.add_child(pc)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	pc.add_child(vb)

	var l1 := Label.new()
	l1.text = caption
	l1.add_theme_font_size_override("font_size", 9)
	l1.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(l1)

	var l2 := Label.new()
	l2.text = init_val
	l2.add_theme_font_size_override("font_size", 13)
	l2.add_theme_color_override("font_color", col)
	vb.add_child(l2)
	return l2


func _rebuild_market_board() -> void:
	for child in _board_vbox.get_children():
		child.queue_free()
	_row_widgets.clear()

	for i in range(_engine.listings.size()):
		var item: Dictionary = _engine.listings[i]
		var r_col: Color = item["rarity_color"] as Color

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var st: StyleBoxFlat = UiThemeFactory.make_accent_card(UiThemeFactory.BG_CARD, r_col, UiThemeFactory.BORDER_SUBTLE, 9, 4, 8, 6)
		card.add_theme_stylebox_override("panel", st)
		_board_vbox.add_child(card)

		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		# Mini Cover Art Thumbnail framed in rarity border!
		var thumb_frame := PanelContainer.new()
		thumb_frame.custom_minimum_size = Vector2(38.0, 54.0)
		thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#0A0D16"), r_col, 5, 2, 0, 1, 1))
		hb.add_child(thumb_frame)

		var thumb := TextureRect.new()
		thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
		thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.texture = MangaCatalog.get_cover_texture(item["series_id"])
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_frame.add_child(thumb)

		# Info column
		var mid_vb := VBoxContainer.new()
		mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mid_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mid_vb.add_theme_constant_override("separation", 1)
		hb.add_child(mid_vb)

		var top_line := HBoxContainer.new()
		top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_theme_constant_override("separation", 4)
		mid_vb.add_child(top_line)

		var key_lbl := Label.new()
		key_lbl.text = "[%d]" % (i + 1)
		key_lbl.add_theme_font_size_override("font_size", 10)
		key_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		top_line.add_child(key_lbl)

		var name_lbl := Label.new()
		name_lbl.text = str(item["title"])
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		top_line.add_child(name_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = "%s • %s" % [str(item["issue_code"]), str(item["rarity_label"])]
		sub_lbl.clip_text = true
		sub_lbl.add_theme_font_size_override("font_size", 9)
		sub_lbl.add_theme_color_override("font_color", r_col)
		mid_vb.add_child(sub_lbl)

		var tag_lbl := Label.new()
		tag_lbl.text = ""
		tag_lbl.clip_text = true
		tag_lbl.add_theme_font_size_override("font_size", 9)
		tag_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
		mid_vb.add_child(tag_lbl)

		# Right side: Price + Delta + Sparkline
		var right_vb := VBoxContainer.new()
		right_vb.custom_minimum_size = Vector2(74.0, 0.0)
		right_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		right_vb.add_theme_constant_override("separation", 1)
		hb.add_child(right_vb)

		var p_lbl := Label.new()
		p_lbl.text = NumberFormatter.cash_precise(float(item["price"]))
		p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		p_lbl.add_theme_font_size_override("font_size", 13)
		p_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		right_vb.add_child(p_lbl)

		var d_lbl := Label.new()
		d_lbl.text = "+0.0%"
		d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		d_lbl.add_theme_font_size_override("font_size", 10)
		d_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
		right_vb.add_child(d_lbl)

		var spark := MiniSparkline.new()
		spark.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right_vb.add_child(spark)

		var captured_i: int = i
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					_select_slot(captured_i)
		)

		_row_widgets.append({
			"panel": card,
			"style": st,
			"price_lbl": p_lbl,
			"delta_lbl": d_lbl,
			"tag_lbl": tag_lbl,
			"spark": spark,
			"rarity_color": r_col,
		})


func _select_slot(slot: int) -> void:
	if slot < 0 or slot >= _engine.listings.size():
		return
	_selected_slot = slot
	SfxPlayer.play_select(slot)
	_refresh_market_board()
	_refresh_hero_stage()
	_refresh_order_desk()


func _refresh_all_ui() -> void:
	_refresh_hud_stats()
	_refresh_timer_hud()
	_refresh_market_board()
	_refresh_hero_stage()
	_refresh_order_desk()
	_refresh_holdings_bar()
	_refresh_briefs_panel(true)


func _refresh_hud_stats() -> void:
	_day_pill_lbl.text = "TMX • DAY %d" % _engine.day_number
	var p_val: float = _engine.get_portfolio_value()
	var worth: float = _engine.get_net_worth()
	_cash_lbl.text = NumberFormatter.cash(_engine.cash)
	_holdings_lbl.text = NumberFormatter.cash(p_val)
	_worth_lbl.text = "NET: %s" % NumberFormatter.cash(worth)
	_goal_lbl.text = "GOAL: %s" % NumberFormatter.cash(_engine.quota_target)

	var ratio: float = clampf((worth / maxf(1.0, _engine.quota_target)) * 100.0, 0.0, 100.0)
	_goal_bar.value = ratio
	var passed_state: int = 1 if worth >= _engine.quota_target else 0
	if passed_state != _goal_passed_cached:
		_goal_passed_cached = passed_state
		var passed_now: bool = passed_state == 1
		_worth_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL if passed_now else UiThemeFactory.TEXT_PRIMARY)
		UiThemeFactory.style_progress_bar(_goal_bar, UiThemeFactory.ACCENT_BULL if passed_now else UiThemeFactory.ACCENT_GOLD)


func _refresh_timer_hud() -> void:
	var t_left: float = _engine.time_left
	var frac: float = clampf((t_left / maxf(1.0, _engine.day_duration)) * 100.0, 0.0, 100.0)
	_timer_lbl.text = NumberFormatter.clock(t_left)
	_timer_bar.value = frac

	var phase: int = 2 if t_left <= 15.0 else (1 if t_left <= 30.0 else 0)
	if phase == 2:
		var flash: float = 0.5 + 0.5 * sin(_time_sec * 12.0)
		var col: Color = UiThemeFactory.ACCENT_BEAR.lerp(Color("#FF8FA0"), flash * 0.4)
		_timer_sub_lbl.text = "PANIC BELL!"
		_timer_sub_lbl.add_theme_color_override("font_color", col)
		_timer_lbl.add_theme_color_override("font_color", col)
		_timer_style.border_color = col
		_timer_style.bg_color = Color("#240D16").lerp(Color("#36121F"), flash * 0.5)
	if phase != _timer_phase_cached:
		_timer_phase_cached = phase
		if phase == 2:
			UiThemeFactory.style_progress_bar(_timer_bar, UiThemeFactory.ACCENT_BEAR)
		elif phase == 1:
			_timer_sub_lbl.text = "FINAL 30s"
			_timer_sub_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
			_timer_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
			_timer_style.border_color = UiThemeFactory.ACCENT_GOLD
			_timer_style.bg_color = Color("#1F1A0E")
			UiThemeFactory.style_progress_bar(_timer_bar, UiThemeFactory.ACCENT_GOLD)
		else:
			_timer_sub_lbl.text = "CLOSING BELL"
			_timer_sub_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
			_timer_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
			_timer_style.border_color = UiThemeFactory.ACCENT_CYAN
			_timer_style.bg_color = Color("#0E1A2C")
			UiThemeFactory.style_progress_bar(_timer_bar, UiThemeFactory.ACCENT_CYAN)


func _refresh_market_board() -> void:
	for i in range(mini(_row_widgets.size(), _engine.listings.size())):
		var item: Dictionary = _engine.listings[i]
		var w: Dictionary = _row_widgets[i]
		var st: StyleBoxFlat = w["style"] as StyleBoxFlat
		var p_lbl: Label = w["price_lbl"] as Label
		var d_lbl: Label = w["delta_lbl"] as Label
		var tag_lbl: Label = w["tag_lbl"] as Label
		var spark: MiniSparkline = w["spark"] as MiniSparkline
		var r_col: Color = w["rarity_color"] as Color

		var selected: bool = (i == _selected_slot)
		var pct: float = _engine.get_listing_pct_change(i)
		var is_up: bool = pct >= 0.0
		var col: Color = UiThemeFactory.ACCENT_BULL if is_up else UiThemeFactory.ACCENT_BEAR

		var bg_base: Color = Color("#202D4B") if selected else UiThemeFactory.BG_CARD
		var flash_t: float = float(item["flash_timer"])
		if flash_t > 0.0:
			var f_col: Color = UiThemeFactory.ACCENT_BULL if int(item["flash_dir"]) > 0 else UiThemeFactory.ACCENT_BEAR
			bg_base = bg_base.lerp(f_col, clampf(flash_t * 0.55, 0.0, 0.24))
		st.bg_color = bg_base
		st.border_color = UiThemeFactory.ACCENT_CYAN if selected else r_col.lerp(UiThemeFactory.BORDER_SUBTLE, 0.45)
		st.border_width_top = 2 if selected else 1
		st.border_width_right = 2 if selected else 1
		st.border_width_bottom = 2 if selected else 1
		st.border_width_left = 5 if selected else 4

		p_lbl.text = NumberFormatter.cash_precise(float(item["price"]))
		d_lbl.text = "%s%s" % ["▲" if is_up else "▼", NumberFormatter.signed_pct(pct)]
		d_lbl.add_theme_color_override("font_color", col)
		spark.set_data(item["history"], float(item["open_price"]))

		# Status tag: combine Owned position + Active/Upcoming Brief alert!
		var parts: Array[String] = []
		var tag_col: Color = UiThemeFactory.TEXT_MUTED
		var owned: int = int(item["owned"])
		if owned > 0:
			var pnl: float = (float(item["price"]) - float(item["avg_cost"])) * float(owned)
			parts.append("OWN x%d (%s)" % [owned, NumberFormatter.signed_cash(pnl)])
			tag_col = UiThemeFactory.ACCENT_BULL if pnl >= 0.0 else UiThemeFactory.ACCENT_BEAR

		var brief: Dictionary = _engine.get_active_brief_for_slot(i)
		if not brief.is_empty():
			var bst: String = str(brief["state"])
			if bst == "ACTIVE":
				var b_up: bool = float(brief["actual_pct"]) >= 0.0
				parts.append("🔥 WAVE LIVE!" if b_up else "📉 CRASH LIVE!")
				tag_col = UiThemeFactory.ACCENT_GOLD if b_up else UiThemeFactory.ACCENT_BEAR
			elif bst == "UPCOMING":
				var cd: int = int(ceil(float(brief["countdown"])))
				parts.append("⚡ %s %ds" % ["HYPE" if bool(brief["is_bullish"]) else "DROP", cd])
				if owned == 0:
					tag_col = UiThemeFactory.ACCENT_CYAN if bool(brief["is_bullish"]) else UiThemeFactory.ACCENT_AMBER

		tag_lbl.text = " • ".join(parts) if not parts.is_empty() else str(item["ticker"])
		tag_lbl.add_theme_color_override("font_color", tag_col)


func _refresh_hero_stage() -> void:
	if _selected_slot < 0 or _selected_slot >= _engine.listings.size():
		return
	var item: Dictionary = _engine.listings[_selected_slot]
	var pct: float = _engine.get_listing_pct_change(_selected_slot)
	var is_up: bool = pct >= 0.0
	var p_col: Color = UiThemeFactory.ACCENT_BULL if is_up else UiThemeFactory.ACCENT_BEAR

	_hero_cover.set_from_listing(item)
	_hero_title_lbl.text = str(item["title"])
	_hero_meta_lbl.text = "%s  •  %s  •  BY %s  •  %s" % [
		str(item["ticker"]),
		str(item["genre"]),
		str(item["author"]).to_upper(),
		str(item["imprint"]),
	]
	_hero_formula_lbl.text = "%s %s (×%.2f)  •  %s (×%.2f)  •  %s (×%.2f)" % [
		str(item["issue_code"]),
		str(item["issue_tag"]),
		float(item["issue_mult"]),
		str(item["rarity_label"]),
		float(item["rarity_mult"]),
		str(item["condition_grade"]),
		float(item["condition_mult"]),
	]
	_hero_formula_lbl.add_theme_color_override("font_color", item["rarity_color"] as Color)

	_hero_price_lbl.text = NumberFormatter.cash_precise(float(item["price"]))
	_hero_price_lbl.add_theme_color_override("font_color", p_col)
	_hero_delta_lbl.text = "%s %s" % ["▲" if is_up else "▼", NumberFormatter.signed_pct(pct)]
	_hero_delta_lbl.add_theme_color_override("font_color", p_col)
	_hero_range_lbl.text = "L:%s  H:%s" % [
		NumberFormatter.cash_precise(float(item["session_low"])),
		NumberFormatter.cash_precise(float(item["session_high"])),
	]

	var active_b: Dictionary = _engine.get_active_brief_for_slot(_selected_slot)
	_stock_chart.set_listing_data(item, active_b)
	_refresh_hero_hype_banner()


func _refresh_hero_hype_banner() -> void:
	if _selected_slot < 0 or _selected_slot >= _engine.listings.size():
		_hero_hype_banner.visible = false
		return
	var b: Dictionary = _engine.get_active_brief_for_slot(_selected_slot)
	if b.is_empty():
		_hero_hype_banner.visible = false
		return
	var st: String = str(b["state"])
	if st == "UPCOMING":
		_hero_hype_banner.visible = true
		var bull: bool = bool(b["is_bullish"])
		var skey: String = "UP_B" if bull else "UP_S"
		if skey != _hero_hype_style_key:
			_hero_hype_style_key = skey
			var accent: Color = UiThemeFactory.ACCENT_CYAN if bull else UiThemeFactory.ACCENT_AMBER
			var bg: Color = Color("#0D2130") if bull else Color("#2B1D0C")
			_hero_hype_banner.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(bg, accent, 7, 1, 0, 8, 3))
			_hero_hype_lbl.add_theme_color_override("font_color", accent)
		var action_hint: String = "BUY BARGAIN NOW!" if bull else "SELL BEFORE CRASH!"
		_hero_hype_lbl.text = "⚡ %s IN %.1fs — %s (%s)" % [
			str(b["strength_label"]),
			float(b["countdown"]),
			action_hint,
			str(b["source_tag"]),
		]
	elif st == "ACTIVE":
		_hero_hype_banner.visible = true
		var bull_live: bool = float(b["actual_pct"]) >= 0.0
		var skey2: String = "ACT_B" if bull_live else "ACT_S"
		if skey2 != _hero_hype_style_key:
			_hero_hype_style_key = skey2
			var accent2: Color = UiThemeFactory.ACCENT_GOLD if bull_live else UiThemeFactory.ACCENT_BEAR
			var bg2: Color = Color("#28200A") if bull_live else Color("#2E0E18")
			_hero_hype_banner.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(bg2, accent2, 7, 1, 0, 8, 3))
			_hero_hype_lbl.add_theme_color_override("font_color", accent2)
		_hero_hype_lbl.text = "🔥 %s LIVE NOW! (%.1fs left) — %s" % [
			str(b["strength_label"]),
			float(b["active_left"]),
			"LOCK IN PROFIT NEAR PEAK!" if bull_live else "WAIT FOR BOTTOM OR CUT LOSSES!",
		]
	else:
		_hero_hype_banner.visible = false


func _refresh_order_desk() -> void:
	if _selected_slot < 0 or _selected_slot >= _engine.listings.size():
		return
	var item: Dictionary = _engine.listings[_selected_slot]
	var owned: int = int(item["owned"])
	var price: float = float(item["price"])
	var avg: float = float(item["avg_cost"])
	var mkt_val: float = price * float(owned)
	var unreal_pnl: float = (price - avg) * float(owned) if owned > 0 else 0.0
	var unreal_pct: float = ((price - avg) / maxf(0.01, avg)) * 100.0 if (owned > 0 and avg > 0.0) else 0.0

	_pos_owned_lbl.text = "%d %s" % [owned, "copy" if owned == 1 else "copies"]
	_pos_avg_lbl.text = NumberFormatter.cash_precise(avg) if owned > 0 else "—"
	_pos_val_lbl.text = NumberFormatter.cash(mkt_val)
	if owned > 0:
		_pos_pnl_lbl.text = "%s (%s)" % [NumberFormatter.signed_cash(unreal_pnl), NumberFormatter.signed_pct(unreal_pct)]
		_pos_pnl_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL if unreal_pnl >= 0.0 else UiThemeFactory.ACCENT_BEAR)
	else:
		_pos_pnl_lbl.text = "$0"
		_pos_pnl_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)

	var fee_pct: float = GameState.get_commission_rate() * 100.0
	var reb_pct: float = GameState.get_buy_rebate_rate() * 100.0
	if reb_pct > 0.05:
		_pos_fee_lbl.text = "FEE: 0% • REBATE: -%.1f%%" % reb_pct
		_pos_fee_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
	else:
		_pos_fee_lbl.text = "BROKER FEE: %.1f%%" % fee_pct
		_pos_fee_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)

	for i in range(_qty_btns.size()):
		UiThemeFactory.style_pill_toggle(_qty_btns[i], i == _qty_mode_idx, UiThemeFactory.ACCENT_CYAN, 11, 8, 4)

	var max_buy: int = _engine.get_max_affordable(_selected_slot)
	var q_mode: int = QTY_MODES[_qty_mode_idx]
	var buy_qty: int = max_buy if q_mode < 0 else mini(q_mode, max_buy)
	var buy_disp_qty: int = maxi(1, buy_qty) if q_mode < 0 else q_mode
	var buy_cost: float = _engine.get_buy_unit_cost(_selected_slot) * float(buy_qty if buy_qty > 0 else buy_disp_qty)

	_buy_btn.text = "BUY x%d  •  %s  [Q]" % [buy_qty if buy_qty > 0 else buy_disp_qty, NumberFormatter.cash(buy_cost)]
	_buy_btn.disabled = (max_buy <= 0)

	_allin_btn.text = "ALL-IN\nx%d [A]" % max_buy
	_allin_btn.disabled = (max_buy <= 0)

	var sell_qty: int = owned if q_mode < 0 else mini(q_mode, owned)
	var sell_net: float = _engine.get_sell_unit_net(_selected_slot) * float(sell_qty)
	var sell_profit: float = sell_net - (avg * float(sell_qty))
	if sell_qty > 0:
		_sell_btn.text = "SELL x%d  •  %s (%s)  [E]" % [sell_qty, NumberFormatter.cash(sell_net), NumberFormatter.signed_cash(sell_profit)]
	else:
		_sell_btn.text = "SELL  •  NO COPIES  [E]"
	_sell_btn.disabled = (owned <= 0)

	_dump_btn.text = "DUMP\nx%d [D]" % owned
	_dump_btn.disabled = (owned <= 0)

	var any_owned: bool = _engine.get_portfolio_value() > 0.01
	_liquidate_btn.disabled = not any_owned


func _refresh_holdings_bar() -> void:
	for c in _holdings_bar.get_children():
		c.queue_free()

	var count: int = 0
	for i in range(_engine.listings.size()):
		var item: Dictionary = _engine.listings[i]
		var owned: int = int(item["owned"])
		if owned <= 0:
			continue
		count += 1
		var pnl: float = (float(item["price"]) - float(item["avg_cost"])) * float(owned)
		var b := Button.new()
		b.text = "%s x%d (%s)" % [str(item["ticker"]), owned, NumberFormatter.signed_cash(pnl)]
		b.focus_mode = Control.FOCUS_NONE
		var col: Color = UiThemeFactory.ACCENT_BULL if pnl >= 0.0 else UiThemeFactory.ACCENT_BEAR
		UiThemeFactory.style_secondary_button(b, 999, 10, 3, 11, col, Color("#11211B") if pnl >= 0.0 else Color("#26121A"))
		var captured_i: int = i
		b.pressed.connect(func() -> void: _select_slot(captured_i))
		_holdings_bar.add_child(b)

	if count == 0:
		var empty_lbl := Label.new()
		empty_lbl.text = "NO OPEN POSITIONS — Watch the Advance Hype Briefs on the right & snag cheap copies before countdown hits 0s!"
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		_holdings_bar.add_child(empty_lbl)


func _refresh_briefs_panel(force_rebuild: bool) -> void:
	var sorted: Array[Dictionary] = _engine.get_sorted_briefs()
	var active_or_up: int = 0
	var sig_parts: Array[String] = []
	for b in sorted:
		var st: String = str(b["state"])
		if st == "UPCOMING" or st == "ACTIVE":
			active_or_up += 1
		sig_parts.append("%d:%s:%d" % [int(b["id"]), st, 1 if bool(b["debunked"]) else 0])
	var sig: String = "|".join(sig_parts)

	_brief_count_lbl.text = "%d ACTIVE" % active_or_up

	if force_rebuild or sig != _brief_signature:
		_brief_signature = sig
		_rebuild_brief_cards(sorted)
	else:
		_update_brief_cards_inplace(sorted)


func _rebuild_brief_cards(sorted: Array[Dictionary]) -> void:
	for c in _briefs_vbox.get_children():
		c.queue_free()
	_brief_cards.clear()

	if sorted.is_empty():
		var wait_lbl := Label.new()
		wait_lbl.text = "Scanning Akihabara insider wires for upcoming manga hype..."
		wait_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		wait_lbl.add_theme_font_size_override("font_size", 11)
		wait_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
		_briefs_vbox.add_child(wait_lbl)
		return

	var show_exact: bool = GameState.shows_exact_hype_pct()

	for b in sorted:
		var st: String = str(b["state"])
		var bull: bool = bool(b["is_bullish"])
		var debunked: bool = bool(b["debunked"])
		var slot: int = int(b["slot"])

		var accent: Color = UiThemeFactory.ACCENT_CYAN if bull else UiThemeFactory.ACCENT_AMBER
		var bg: Color = UiThemeFactory.BG_CARD
		if st == "ACTIVE":
			if debunked:
				accent = UiThemeFactory.TEXT_MUTED
				bg = Color("#181D2B")
			elif bull:
				accent = UiThemeFactory.ACCENT_GOLD
				bg = Color("#241F10")
			else:
				accent = UiThemeFactory.ACCENT_BEAR
				bg = Color("#291119")
		elif st == "COOLING" or st == "EXPIRED":
			accent = UiThemeFactory.BORDER_STRONG
			bg = Color("#111726")

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(bg, accent, UiThemeFactory.BORDER_SUBTLE, 10, 4, 9, 7))
		_briefs_vbox.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_theme_constant_override("separation", 5)
		card.add_child(cvb)

		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 8)
		cvb.add_child(top)

		# Mini Cover thumbnail right inside the Hype Brief card!
		var t_frame := PanelContainer.new()
		t_frame.custom_minimum_size = Vector2(32.0, 46.0)
		t_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_frame.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#0A0D16"), b["rarity_color"] as Color, 4, 1, 0, 1, 1))
		top.add_child(t_frame)

		var t_rect := TextureRect.new()
		t_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		t_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		t_rect.texture = MangaCatalog.get_cover_texture(b["series_id"])
		t_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_frame.add_child(t_rect)

		var meta_vb := VBoxContainer.new()
		meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meta_vb.add_theme_constant_override("separation", 2)
		top.add_child(meta_vb)

		var head_row := HBoxContainer.new()
		head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head_row.add_theme_constant_override("separation", 4)
		meta_vb.add_child(head_row)

		var target_lbl := Label.new()
		target_lbl.text = "%s • %s" % [str(b["ticker"]), str(b["issue_code"])]
		target_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		target_lbl.clip_text = true
		target_lbl.add_theme_font_size_override("font_size", 11)
		target_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
		head_row.add_child(target_lbl)

		var src_lbl := Label.new()
		src_lbl.text = str(b["source_tag"])
		src_lbl.add_theme_font_size_override("font_size", 9)
		var src_col: Color = UiThemeFactory.ACCENT_BULL if str(b["source_tag"]) == "OFFICIAL PRESS" else (UiThemeFactory.ACCENT_CYAN if str(b["source_tag"]) == "VERIFIED LEAK" else UiThemeFactory.ACCENT_AMBER)
		src_lbl.add_theme_color_override("font_color", src_col)
		head_row.add_child(src_lbl)

		var impact_lbl := Label.new()
		var arrow: String = "▲" if bull else "▼"
		if show_exact:
			var pct_val: float = float(b["projected_pct"]) * 100.0
			impact_lbl.text = "%s %s (%s est.)" % [arrow, str(b["strength_label"]), NumberFormatter.signed_pct(pct_val)]
		else:
			impact_lbl.text = "%s %s  •  %s" % [arrow, str(b["strength_label"]), str(b["title"])]
		impact_lbl.clip_text = true
		impact_lbl.add_theme_font_size_override("font_size", 11)
		impact_lbl.add_theme_color_override("font_color", accent)
		meta_vb.add_child(impact_lbl)

		var head_txt := Label.new()
		head_txt.text = str(b["headline"])
		head_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head_txt.add_theme_font_size_override("font_size", 10)
		head_txt.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
		cvb.add_child(head_txt)

		var status_lbl := Label.new()
		status_lbl.add_theme_font_size_override("font_size", 10)
		status_lbl.add_theme_color_override("font_color", accent)
		cvb.add_child(status_lbl)

		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0.0, 5.0)
		bar.min_value = 0.0
		bar.max_value = 100.0
		UiThemeFactory.style_progress_bar(bar, accent)
		cvb.add_child(bar)

		var captured_slot: int = slot
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb := ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					_select_slot(captured_slot)
		)

		_brief_cards.append({
			"id": int(b["id"]),
			"status_lbl": status_lbl,
			"bar": bar,
		})

	_update_brief_cards_inplace(sorted)


func _update_brief_cards_inplace(sorted: Array[Dictionary]) -> void:
	for i in range(mini(_brief_cards.size(), sorted.size())):
		var b: Dictionary = sorted[i]
		var card_info: Dictionary = _brief_cards[i]
		var status_lbl: Label = card_info["status_lbl"] as Label
		var bar: ProgressBar = card_info["bar"] as ProgressBar
		var st: String = str(b["state"])
		var bull: bool = bool(b["is_bullish"])

		if st == "UPCOMING":
			var cd: float = float(b["countdown"])
			var total: float = maxf(0.1, float(b["lead_total"]))
			bar.value = clampf((cd / total) * 100.0, 0.0, 100.0)
			if bull:
				status_lbl.text = "⏱ HITS IN %.1fs  —  CLICK TO BUY EARLY!" % cd
			else:
				status_lbl.text = "⚠️ DROPS IN %.1fs  —  SELL BEFORE CRASH!" % cd
		elif st == "ACTIVE":
			var rem: float = float(b["active_left"])
			var atot: float = maxf(0.1, float(b["active_total"]))
			bar.value = clampf((rem / atot) * 100.0, 0.0, 100.0)
			if bool(b["debunked"]):
				status_lbl.text = "RUMOR DEBUNKED — MINIMAL IMPACT (%.1fs)" % rem
			elif bull:
				status_lbl.text = "🔥 HYPE WAVE LIVE! SELL AT PEAK (%.1fs)" % rem
			else:
				status_lbl.text = "📉 CRASH WAVE LIVE! (%.1fs)" % rem
		elif st == "COOLING":
			bar.value = 0.0
			status_lbl.text = "COOLING OFF — Traders locking in profits"
		else:
			bar.value = 0.0
			status_lbl.text = "RESOLVED"


func _execute_buy_selected(all_in: bool) -> void:
	var max_q: int = _engine.get_max_affordable(_selected_slot)
	var q_mode: int = QTY_MODES[_qty_mode_idx]
	var req: int = max_q if (all_in or q_mode < 0) else q_mode
	var res: Dictionary = _engine.buy(_selected_slot, req)
	if not bool(res.get("ok", false)):
		SfxPlayer.play_error()
		_spawn_float(str(res.get("reason", "CANNOT BUY")), UiThemeFactory.ACCENT_BEAR, Vector2(size.x * 0.5, size.y * 0.52), 14)


func _execute_sell_selected(dump_all: bool) -> void:
	if _selected_slot < 0 or _selected_slot >= _engine.listings.size():
		return
	var owned: int = int(_engine.listings[_selected_slot]["owned"])
	var q_mode: int = QTY_MODES[_qty_mode_idx]
	var req: int = owned if (dump_all or q_mode < 0) else q_mode
	var res: Dictionary = _engine.sell(_selected_slot, req)
	if not bool(res.get("ok", false)):
		SfxPlayer.play_error()
		_spawn_float(str(res.get("reason", "NO COPIES OWNED")), UiThemeFactory.ACCENT_BEAR, Vector2(size.x * 0.5, size.y * 0.52), 14)


func _execute_liquidate_all() -> void:
	var res: Dictionary = _engine.liquidate_all()
	if bool(res.get("ok", false)):
		var prof: float = float(res["profit"])
		SfxPlayer.play_sell(15.0 if prof >= 0.0 else -10.0)
		_spawn_float("LIQUIDATED %d COPIES (%s)" % [int(res["sold"]), NumberFormatter.signed_cash(prof)], UiThemeFactory.ACCENT_GOLD if prof >= 0.0 else UiThemeFactory.ACCENT_BEAR, Vector2(size.x * 0.5, size.y * 0.44), 17)
		_refresh_all_ui()
	else:
		SfxPlayer.play_error()


func _open_selected_cover_inspector() -> void:
	if _selected_slot < 0 or _selected_slot >= _engine.listings.size():
		return
	var item: Dictionary = _engine.listings[_selected_slot]
	SfxPlayer.play_ui_click()
	_gallery_modal.open_inspect(
		item["series_id"],
		str(item["issue_code"]),
		int(item["rarity_id"]),
		str(item["condition_grade"])
	)
	_sync_pause_state()


func _on_market_ticked() -> void:
	_refresh_hud_stats()
	_refresh_market_board()
	_refresh_hero_stage()
	_refresh_order_desk()
	_refresh_holdings_bar()
	_ticker_tape.update_from_engine(_engine)


func _on_brief_arrived(brief: Dictionary) -> void:
	SfxPlayer.play_brief_incoming()
	_refresh_briefs_panel(true)
	_refresh_market_board()
	_ticker_tape.update_from_engine(_engine)
	var bull: bool = bool(brief["is_bullish"])
	var msg: String = "⚡ NEW BRIEF: %s %s IN %ds!" % [
		str(brief["ticker"]),
		str(brief["strength_label"]),
		int(ceil(float(brief["countdown"]))),
	]
	_spawn_float(msg, UiThemeFactory.ACCENT_CYAN if bull else UiThemeFactory.ACCENT_AMBER, Vector2(size.x - 190.0, 128.0), 13)


func _on_brief_triggered(brief: Dictionary) -> void:
	var bull: bool = float(brief["actual_pct"]) >= 0.0
	SfxPlayer.play_hype_trigger(bull)
	_add_shake(0.36)
	_refresh_briefs_panel(true)
	_refresh_market_board()
	_refresh_hero_stage()
	_ticker_tape.update_from_engine(_engine)
	var msg: String = "🔥 %s %s LIVE!" % [str(brief["ticker"]), str(brief["strength_label"])]
	if bool(brief["debunked"]):
		msg = "💨 %s RUMOR DEBUNKED!" % str(brief["ticker"])
	_spawn_float(msg, UiThemeFactory.ACCENT_GOLD if bull else UiThemeFactory.ACCENT_BEAR, Vector2(size.x * 0.5, 138.0), 17)


func _on_trade_executed(info: Dictionary) -> void:
	var action: String = str(info["action"])
	if action == "BUY":
		SfxPlayer.play_buy(int(info["qty"]))
		_spawn_float("BOUGHT x%d %s (-%s)" % [int(info["qty"]), str(info["ticker"]), NumberFormatter.cash(float(info["total"]))], UiThemeFactory.ACCENT_CYAN, Vector2(size.x * 0.44, size.y * 0.56), 14)
	else:
		var prof: float = float(info["profit"])
		var pct: float = float(info["profit_pct"])
		SfxPlayer.play_sell(pct)
		if prof >= 120.0 or pct >= 25.0:
			_add_shake(0.45)
		var col: Color = UiThemeFactory.ACCENT_BULL if prof >= 0.0 else UiThemeFactory.ACCENT_BEAR
		var banner: String = "SOLD x%d %s  %s (%s)" % [int(info["qty"]), str(info["ticker"]), NumberFormatter.signed_cash(prof), NumberFormatter.signed_pct(pct)]
		_spawn_float(banner, col, Vector2(size.x * 0.56, size.y * 0.54), 16 if absf(prof) >= 80.0 else 14)

	_refresh_hud_stats()
	_refresh_market_board()
	_refresh_hero_stage()
	_refresh_order_desk()
	_refresh_holdings_bar()


func _on_urgent_second(sec_left: int) -> void:
	SfxPlayer.play_urgent_tick(float(sec_left))
	if sec_left == 15:
		_add_shake(0.32)
		_spawn_float("⏱ 15 SECONDS TO CLOSING BELL!", UiThemeFactory.ACCENT_BEAR, Vector2(size.x * 0.5, 130.0), 19)


func _on_session_closed(summary: Dictionary) -> void:
	_last_settlement = summary
	SfxPlayer.play_closing_bell()
	var passed: bool = bool(summary["passed"])
	SfxPlayer.play_day_result(passed)
	_refresh_all_ui()

	_settle_grade_lbl.text = str(summary["grade"])
	var g_col: Color = UiThemeFactory.ACCENT_GOLD if (str(summary["grade"]).begins_with("S")) else (UiThemeFactory.ACCENT_BULL if passed else UiThemeFactory.ACCENT_BEAR)
	_settle_grade_lbl.add_theme_color_override("font_color", g_col)

	if passed:
		_settle_status_lbl.text = "CLOSING BELL  •  DAY %d QUOTA CLEARED!" % int(summary["day"])
		_settle_status_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
		_settle_next_btn.text = "ADVANCE TO DAY %d  ▶  [ENTER]" % (int(summary["day"]) + 1)
		UiThemeFactory.style_primary_button(_settle_next_btn, 10, 18, 10, 15, UiThemeFactory.ACCENT_BULL, true)
	else:
		_settle_status_lbl.text = "CLOSING BELL  •  QUOTA MISSED ON DAY %d" % int(summary["day"])
		_settle_status_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BEAR)
		_settle_next_btn.text = "START NEW TRADING RUN  [ENTER]"
		UiThemeFactory.style_primary_button(_settle_next_btn, 10, 18, 10, 15, UiThemeFactory.ACCENT_MAGENTA, false)

	_settle_stats_lbl.text = "Starting Capital: %s   →   Closing Net Worth: %s\nQuota Target: %s   •   Day Profit: %s (%s)\nTrades Executed: %d   •   Advance Briefs Capitalized: %d" % [
		NumberFormatter.cash(float(summary["starting_cash"])),
		NumberFormatter.cash(float(summary["final_worth"])),
		NumberFormatter.cash(float(summary["quota_target"])),
		NumberFormatter.signed_cash(float(summary["profit"])),
		NumberFormatter.signed_pct(float(summary["roi_pct"])),
		int(summary["trades"]),
		int(summary["briefs_hit"]),
	]

	var flip_sid: StringName = summary["best_flip_series_id"]
	if str(flip_sid).is_empty():
		_settle_flip_cover.texture = MangaCatalog.get_cover_texture(MangaCatalog.SERIES[0]["id"])
		_settle_flip_lbl.text = "Best Single Flip: No profitable flip logged this day."
	else:
		_settle_flip_cover.texture = MangaCatalog.get_cover_texture(flip_sid)
		_settle_flip_lbl.text = "TOP FLIP: %s\nProfit Locked: %s" % [
			str(summary["best_flip_label"]),
			NumberFormatter.signed_cash(float(summary["best_flip_profit"])),
		]

	_settle_vault_lbl.text = "+%s BANKED TO BROKER VAULT  (Total Vault: %s)" % [
		NumberFormatter.cash(float(summary["vault_award"])),
		NumberFormatter.cash(float(GameState.vault_cash)),
	]
	_settlement_overlay.visible = true
	_sync_pause_state()


func _on_settlement_continue() -> void:
	SfxPlayer.play_ui_click()
	if bool(_last_settlement.get("passed", false)):
		GameState.advance_to_next_day(float(_last_settlement.get("final_worth", GameState.get_starting_run_cash())))
		_start_day(GameState.run_day, GameState.run_cash)
	else:
		GameState.run_day = 1
		GameState.run_cash = GameState.get_starting_run_cash()
		_start_day(GameState.run_day, GameState.run_cash)


func _toggle_pause() -> void:
	if _settlement_overlay.visible:
		return
	_manual_paused = not _manual_paused
	_pause_overlay.visible = _manual_paused
	_sync_pause_state()


func _add_shake(amount: float) -> void:
	if GameState.screen_shake_enabled:
		_shake_trauma = minf(1.0, _shake_trauma + amount)


func _spawn_float(text: String, col: Color, pos: Vector2, fsize: int = 15) -> void:
	if not GameState.show_floating_text:
		return
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_stylebox_override("normal", UiThemeFactory.make_panel(Color(0.03, 0.047, 0.086, 0.88), col, 8, 1, 6, 10, 4))
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_float_layer.add_child(lbl)
	lbl.reset_size()
	var clamped_x: float = clampf(pos.x - lbl.size.x * 0.5, 24.0, maxf(24.0, size.x - lbl.size.x - 24.0))
	lbl.position = Vector2(clamped_x, pos.y)
	_floats.append({
		"node": lbl,
		"life": 1.45,
		"max_life": 1.45,
		"vel_y": -34.0,
	})


func _update_floats(delta: float) -> void:
	var kept: Array[Dictionary] = []
	for f in _floats:
		var node: Label = f["node"] as Label
		if not is_instance_valid(node):
			continue
		var life: float = float(f["life"]) - delta
		if life <= 0.0:
			node.queue_free()
			continue
		f["life"] = life
		node.position.y += float(f["vel_y"]) * delta
		var alpha: float = clampf(life / 0.45, 0.0, 1.0)
		node.modulate = Color(1.0, 1.0, 1.0, alpha)
		kept.append(f)
	_floats = kept


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.visible = false
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_pause_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.025, 0.035, 0.065, 0.80)
	_pause_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.ACCENT_CYAN, 16, 2, 24, 24, 20))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var t := Label.new()
	t.text = "TRADING FLOOR PAUSED"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	vb.add_child(t)

	var sub := Label.new()
	sub.text = "Exchange clock is frozen. Ready to jump back into the hype?"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 12)
	sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(sub)

	var resume_btn := Button.new()
	resume_btn.text = "RESUME TRADING [P]"
	resume_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_primary_button(resume_btn, 10, 14, 10, 14, UiThemeFactory.ACCENT_BULL, true)
	resume_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_pause()
	)
	vb.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "RESTART CURRENT DAY"
	restart_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(restart_btn, 10, 14, 9, 13, UiThemeFactory.ACCENT_GOLD, UiThemeFactory.BG_CARD)
	restart_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_day(GameState.run_day, GameState.run_cash)
	)
	vb.add_child(restart_btn)

	var menu_btn := Button.new()
	menu_btn.text = "RETURN TO MAIN MENU"
	menu_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(menu_btn, 10, 14, 9, 13, UiThemeFactory.ACCENT_BEAR, Color("#24131B"))
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu()
	)
	vb.add_child(menu_btn)


func _build_settlement_overlay() -> void:
	_settlement_overlay = Control.new()
	_settlement_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settlement_overlay.visible = false
	_settlement_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_settlement_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.06, 0.86)
	_settlement_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settlement_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_DARK, UiThemeFactory.ACCENT_GOLD, 18, 2, 28, 26, 22))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 13)
	panel.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	vb.add_child(top)

	var grade_box := PanelContainer.new()
	grade_box.custom_minimum_size = Vector2(82.0, 82.0)
	grade_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.ACCENT_GOLD, 14, 2, 8, 6, 6))
	top.add_child(grade_box)

	_settle_grade_lbl = Label.new()
	_settle_grade_lbl.text = "S"
	_settle_grade_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settle_grade_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_settle_grade_lbl.add_theme_font_size_override("font_size", 42)
	_settle_grade_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	grade_box.add_child(_settle_grade_lbl)

	var head_vb := VBoxContainer.new()
	head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_vb.add_theme_constant_override("separation", 4)
	top.add_child(head_vb)

	_settle_status_lbl = Label.new()
	_settle_status_lbl.text = "CLOSING BELL  •  DAY 1 QUOTA CLEARED!"
	_settle_status_lbl.add_theme_font_size_override("font_size", 20)
	_settle_status_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
	head_vb.add_child(_settle_status_lbl)

	_settle_stats_lbl = Label.new()
	_settle_stats_lbl.text = ""
	_settle_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settle_stats_lbl.add_theme_font_size_override("font_size", 13)
	_settle_stats_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	head_vb.add_child(_settle_stats_lbl)

	# Best Flip Showcase Box with Manga Cover Thumbnail
	var flip_panel := PanelContainer.new()
	flip_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_accent_card(UiThemeFactory.BG_PANEL, UiThemeFactory.ACCENT_MAGENTA, UiThemeFactory.BORDER_SUBTLE, 11, 4, 12, 10))
	vb.add_child(flip_panel)

	var fhb := HBoxContainer.new()
	fhb.add_theme_constant_override("separation", 12)
	flip_panel.add_child(fhb)

	_settle_flip_cover = TextureRect.new()
	_settle_flip_cover.custom_minimum_size = Vector2(54.0, 80.0)
	_settle_flip_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_settle_flip_cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fhb.add_child(_settle_flip_cover)

	_settle_flip_lbl = Label.new()
	_settle_flip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settle_flip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_settle_flip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settle_flip_lbl.add_theme_font_size_override("font_size", 14)
	_settle_flip_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	fhb.add_child(_settle_flip_lbl)

	var vault_bar := PanelContainer.new()
	vault_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#0F241C"), UiThemeFactory.ACCENT_BULL, 9, 1, 0, 12, 8))
	vb.add_child(vault_bar)

	_settle_vault_lbl = Label.new()
	_settle_vault_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settle_vault_lbl.add_theme_font_size_override("font_size", 13)
	_settle_vault_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_BULL)
	vault_bar.add_child(_settle_vault_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vb.add_child(btn_row)

	_settle_next_btn = Button.new()
	_settle_next_btn.text = "ADVANCE TO DAY 2  ▶  [ENTER]"
	_settle_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settle_next_btn.custom_minimum_size = Vector2(0.0, 44.0)
	_settle_next_btn.focus_mode = Control.FOCUS_NONE
	_settle_next_btn.pressed.connect(_on_settlement_continue)
	btn_row.add_child(_settle_next_btn)

	var upg_btn := Button.new()
	upg_btn.text = "DESK UPGRADES [U]"
	upg_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(upg_btn, 10, 14, 10, 13, UiThemeFactory.ACCENT_GOLD, UiThemeFactory.BG_PANEL)
	upg_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_upgrades_modal.open_modal()
	)
	btn_row.add_child(upg_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(menu_btn, 10, 14, 10, 13, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_PANEL)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu()
	)
	btn_row.add_child(menu_btn)
