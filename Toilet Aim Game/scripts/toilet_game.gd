extends Control
## Main Gameplay Screen Controller for Toilet Aim Game.
## Connects ToiletArena with the Glassmorphic HUD, live Proximity/Combo Gauge,
## Random Pull Surge Banner, Quick Token Purchase + Skin Upload Studio, Upgrades,
## Settings, and the End-of-Round Flush Summary Card.

var _arena: ToiletArena

# Top HUD widgets
var _bank_pts_lbl: Label
var _round_score_lbl: Label
var _rate_lbl: Label
var _bladder_bar: ProgressBar
var _bladder_lbl: Label
var _focus_bar: ProgressBar
var _tokens_lbl: Label
var _quick_token_btn: Button
var _skins_btn: Button

# Left Side Live Proximity & Combo Panel
var _prox_pct_lbl: Label
var _prox_zone_lbl: Label
var _prox_bar: ProgressBar
var _combo_lbl: Label
var _acc_lbl: Label
var _active_skin_lbl: Label

# Pull Surge Alert Banner
var _surge_panel: PanelContainer
var _surge_lbl: Label
var _surge_hide_timer: float = 0.0

# Round Summary Overlay
var _summary_root: Control
var _sum_grade_lbl: Label
var _sum_score_lbl: Label
var _sum_acc_lbl: Label
var _sum_bull_lbl: Label
var _sum_combo_lbl: Label
var _sum_clean_lbl: Label
var _sum_buy_token_btn: Button

# Modals
var _skin_modal: SkinStudioModal
var _upgrades_modal: UpgradesModal
var _settings_modal: SettingsModal


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_scene()
	_arena.hud_updated.connect(_on_arena_hud_updated)
	_arena.round_started.connect(func() -> void: _summary_root.visible = false)
	_arena.round_finished.connect(_on_round_finished)
	_arena.pull_event_triggered.connect(_on_pull_event)
	GameState.economy_changed.connect(_refresh_economy_hud)
	GameState.skin_changed.connect(_refresh_skin_badge)
	GameState.settings_changed.connect(_refresh_mode_hud)
	_refresh_economy_hud()
	_refresh_skin_badge()
	_refresh_mode_hud()
	_arena.reset_to_ready()


func _process(delta: float) -> void:
	if _surge_hide_timer > 0.0:
		_surge_hide_timer = maxf(0.0, _surge_hide_timer - delta)
		if _surge_hide_timer <= 0.0 and _surge_panel != null:
			_surge_panel.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if _any_modal_open():
		return
	if event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo:
			if k.keycode == KEY_K:
				_open_skin_studio()
				get_viewport().set_input_as_handled()
			elif k.keycode == KEY_U:
				_open_upgrades()
				get_viewport().set_input_as_handled()
			elif k.keycode == KEY_F:
				SfxPlayer.play_ui_click()
				_summary_root.visible = false
				_arena.trigger_manual_flush()
				get_viewport().set_input_as_handled()
			elif k.keycode == KEY_ESCAPE:
				SfxPlayer.play_ui_click()
				SfxPlayer.stop_stream_audio()
				get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
				get_viewport().set_input_as_handled()


func _build_scene() -> void:
	# 1. Fullscreen Interactive Bathroom Arena
	_arena = ToiletArena.new()
	_arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_arena)

	# 2. Top Compact Glassmorphic HUD Bar
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_theme_constant_override("margin_left", 12)
	top_margin.add_theme_constant_override("margin_right", 12)
	top_margin.add_theme_constant_override("margin_top", 10)
	add_child(top_margin)

	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_SUBTLE, 12, 1, 8, 12, 7))
	top_margin.add_child(top_bar)

	var top_h := HBoxContainer.new()
	top_h.add_theme_constant_override("separation", 8)
	top_bar.add_child(top_h)

	var menu_btn := Button.new()
	menu_btn.text = "← MENU"
	UiThemeFactory.style_secondary_button(menu_btn, 8, 8, 6, 11)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		SfxPlayer.stop_stream_audio()
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	top_h.add_child(menu_btn)

	# Points & Round Score Cluster
	var score_box := VBoxContainer.new()
	score_box.custom_minimum_size = Vector2(188.0, 0.0)
	score_box.add_theme_constant_override("separation", 1)
	top_h.add_child(score_box)

	var s_row1 := HBoxContainer.new()
	s_row1.add_theme_constant_override("separation", 8)
	score_box.add_child(s_row1)
	_bank_pts_lbl = UiThemeFactory.make_label("BANK: 0", 13, UiThemeFactory.ACCENT_GOLD, true)
	s_row1.add_child(_bank_pts_lbl)
	_round_score_lbl = UiThemeFactory.make_label("RND: +0", 11, UiThemeFactory.TEXT_PRIMARY)
	s_row1.add_child(_round_score_lbl)

	_rate_lbl = UiThemeFactory.make_label("+0 pts/sec • Aim center!", 10, UiThemeFactory.TEXT_MUTED)
	score_box.add_child(_rate_lbl)

	# Bladder + Focus Bars
	var bars_v := VBoxContainer.new()
	bars_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_v.add_theme_constant_override("separation", 4)
	top_h.add_child(bars_v)

	var blad_h := HBoxContainer.new()
	blad_h.add_theme_constant_override("separation", 6)
	bars_v.add_child(blad_h)
	_bladder_lbl = UiThemeFactory.make_label("BLADDER 100%", 10, UiThemeFactory.ACCENT_GOLD, true)
	_bladder_lbl.custom_minimum_size = Vector2(82.0, 0.0)
	blad_h.add_child(_bladder_lbl)

	_bladder_bar = ProgressBar.new()
	_bladder_bar.min_value = 0.0
	_bladder_bar.max_value = 100.0
	_bladder_bar.value = 100.0
	_bladder_bar.show_percentage = false
	_bladder_bar.custom_minimum_size = Vector2(90.0, 12.0)
	_bladder_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bs: Dictionary = UiThemeFactory.make_progress_styles(UiThemeFactory.ACCENT_GOLD)
	_bladder_bar.add_theme_stylebox_override("background", bs["background"] as StyleBox)
	_bladder_bar.add_theme_stylebox_override("fill", bs["fill"] as StyleBox)
	blad_h.add_child(_bladder_bar)

	var foc_h := HBoxContainer.new()
	foc_h.add_theme_constant_override("separation", 6)
	bars_v.add_child(foc_h)
	var foc_lbl := UiThemeFactory.make_label("FOCUS (RMB)", 10, UiThemeFactory.ACCENT_MINT, true)
	foc_lbl.custom_minimum_size = Vector2(82.0, 0.0)
	foc_h.add_child(foc_lbl)

	_focus_bar = ProgressBar.new()
	_focus_bar.min_value = 0.0
	_focus_bar.max_value = 100.0
	_focus_bar.value = 100.0
	_focus_bar.show_percentage = false
	_focus_bar.custom_minimum_size = Vector2(90.0, 9.0)
	_focus_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fs: Dictionary = UiThemeFactory.make_progress_styles(UiThemeFactory.ACCENT_MINT)
	_focus_bar.add_theme_stylebox_override("background", fs["background"] as StyleBox)
	_focus_bar.add_theme_stylebox_override("fill", fs["fill"] as StyleBox)
	foc_h.add_child(_focus_bar)

	# Token Chip + Quick Buy + Skins Studio
	var tok_panel := PanelContainer.new()
	tok_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.08, 0.15, 0.25, 0.96), UiThemeFactory.BORDER_STRONG, 9, 1, 0, 8, 4))
	top_h.add_child(tok_panel)

	var tok_h := HBoxContainer.new()
	tok_h.add_theme_constant_override("separation", 6)
	tok_panel.add_child(tok_h)

	_tokens_lbl = UiThemeFactory.make_label("TOKENS: 0", 12, UiThemeFactory.ACCENT_AQUA, true)
	tok_h.add_child(_tokens_lbl)

	_quick_token_btn = Button.new()
	_quick_token_btn.text = "+1 TOK (1K)"
	UiThemeFactory.style_primary_button(_quick_token_btn, 7, 8, 4, 11, UiThemeFactory.ACCENT_GOLD, true)
	_quick_token_btn.pressed.connect(_on_quick_buy_token)
	tok_h.add_child(_quick_token_btn)

	_skins_btn = Button.new()
	_skins_btn.text = "SKINS [K]"
	UiThemeFactory.style_primary_button(_skins_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_VIOLET, false)
	_skins_btn.pressed.connect(_open_skin_studio)
	top_h.add_child(_skins_btn)

	var upg_btn := Button.new()
	upg_btn.text = "UPGRADES [U]"
	UiThemeFactory.style_secondary_button(upg_btn, 8, 8, 6, 11, UiThemeFactory.ACCENT_GOLD)
	upg_btn.pressed.connect(_open_upgrades)
	top_h.add_child(upg_btn)

	var flush_btn := Button.new()
	flush_btn.text = "FLUSH [F]"
	UiThemeFactory.style_secondary_button(flush_btn, 8, 8, 6, 11, UiThemeFactory.ACCENT_AQUA)
	flush_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_summary_root.visible = false
		_arena.trigger_manual_flush()
	)
	top_h.add_child(flush_btn)

	var set_btn := Button.new()
	set_btn.text = "⚙"
	set_btn.custom_minimum_size = Vector2(34.0, 0.0)
	UiThemeFactory.style_secondary_button(set_btn, 8, 6, 6, 14)
	set_btn.pressed.connect(_open_settings)
	top_h.add_child(set_btn)

	# 3. Left Floating Proximity & Combo Telemetry Card (non-blocking)
	var left_card := PanelContainer.new()
	left_card.position = Vector2(14.0, 86.0)
	left_card.custom_minimum_size = Vector2(188.0, 232.0)
	left_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.048, 0.09, 0.145, 0.84), UiThemeFactory.BORDER_SUBTLE, 12, 1, 6, 12, 10))
	add_child(left_card)

	var lv := VBoxContainer.new()
	lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_theme_constant_override("separation", 6)
	left_card.add_child(lv)

	var p_hdr := UiThemeFactory.make_label("BULLSEYE PROXIMITY", 10, UiThemeFactory.ACCENT_AQUA, true)
	p_hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(p_hdr)

	_prox_pct_lbl = UiThemeFactory.make_label("0%", 28, UiThemeFactory.ACCENT_GOLD, true)
	_prox_pct_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(_prox_pct_lbl)

	_prox_zone_lbl = UiThemeFactory.make_label("READY TO AIM", 12, UiThemeFactory.TEXT_SECONDARY, true)
	_prox_zone_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(_prox_zone_lbl)

	_prox_bar = ProgressBar.new()
	_prox_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prox_bar.min_value = 0.0
	_prox_bar.max_value = 100.0
	_prox_bar.value = 0.0
	_prox_bar.show_percentage = false
	_prox_bar.custom_minimum_size = Vector2(0.0, 12.0)
	var ps: Dictionary = UiThemeFactory.make_progress_styles(UiThemeFactory.ACCENT_GOLD)
	_prox_bar.add_theme_stylebox_override("background", ps["background"] as StyleBox)
	_prox_bar.add_theme_stylebox_override("fill", ps["fill"] as StyleBox)
	lv.add_child(_prox_bar)

	var sep1 := ColorRect.new()
	sep1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep1.custom_minimum_size = Vector2(0.0, 1.0)
	sep1.color = UiThemeFactory.BORDER_SUBTLE
	lv.add_child(sep1)

	_combo_lbl = UiThemeFactory.make_label("STREAK: ×1.00", 14, UiThemeFactory.ACCENT_MINT, true)
	_combo_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(_combo_lbl)

	_acc_lbl = UiThemeFactory.make_label("AVG ACCURACY: 0%", 11, UiThemeFactory.TEXT_MUTED)
	_acc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lv.add_child(_acc_lbl)

	_active_skin_lbl = UiThemeFactory.make_label("SKIN: Classic Porcelain", 11, UiThemeFactory.ACCENT_VIOLET)
	_active_skin_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_active_skin_lbl.clip_text = true
	lv.add_child(_active_skin_lbl)

	# 4. Right Mini Controls & Tip Card (non-blocking)
	var right_card := PanelContainer.new()
	right_card.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right_card.offset_left = -214.0
	right_card.offset_right = -14.0
	right_card.offset_top = 86.0
	right_card.offset_bottom = 260.0
	right_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.048, 0.09, 0.145, 0.80), UiThemeFactory.BORDER_SUBTLE, 12, 1, 6, 12, 10))
	add_child(right_card)

	var rv := VBoxContainer.new()
	rv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv.add_theme_constant_override("separation", 5)
	right_card.add_child(rv)

	var ch := UiThemeFactory.make_label("CONTROLS", 10, UiThemeFactory.ACCENT_GOLD, true)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv.add_child(ch)

	for tip in [
		"Mouse: Counter random pulls",
		"Hold LMB: Power Boost (+25%)",
		"Hold RMB/Space: Zen Focus",
		"K: Buy Tokens & Upload Skins",
		"F: Flush Bowl & Reset",
	]:
		var tl := UiThemeFactory.make_label(tip, 11, UiThemeFactory.TEXT_SECONDARY)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rv.add_child(tl)

	# 5. Center-Top Pull Surge Callout Banner (non-blocking)
	var surge_wrap := CenterContainer.new()
	surge_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	surge_wrap.offset_top = 82.0
	surge_wrap.offset_bottom = 122.0
	surge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(surge_wrap)

	_surge_panel = PanelContainer.new()
	_surge_panel.visible = false
	_surge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surge_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.32, 0.08, 0.13, 0.92), UiThemeFactory.ACCENT_CORAL, 10, 2, 10, 18, 6))
	surge_wrap.add_child(_surge_panel)

	_surge_lbl = UiThemeFactory.make_label("SUDDEN LEFT PULL!", 14, Color("#FFF4F4"), true)
	_surge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_surge_panel.add_child(_surge_lbl)

	# 6. End-of-Round Summary Overlay
	_build_summary_overlay()

	# 7. Modals (on top of everything)
	_skin_modal = SkinStudioModal.new()
	_skin_modal.closed.connect(_on_modal_closed)
	add_child(_skin_modal)

	_upgrades_modal = UpgradesModal.new()
	_upgrades_modal.closed.connect(_on_modal_closed)
	add_child(_upgrades_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_on_modal_closed)
	add_child(_settings_modal)


func _build_summary_overlay() -> void:
	_summary_root = Control.new()
	_summary_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_summary_root.visible = false
	add_child(_summary_root)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.02, 0.05, 0.09, 0.72)
	_summary_root.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_summary_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(520.0, 410.0)
	card.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.ACCENT_GOLD, 18, 2, 26, 26, 22))
	cc.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var top_l := UiThemeFactory.make_label("FLUSH COMPLETE — ROUND SUMMARY", 14, UiThemeFactory.ACCENT_AQUA, true)
	top_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(top_l)

	_sum_grade_lbl = UiThemeFactory.make_label("GRADE: S+", 40, UiThemeFactory.ACCENT_GOLD, true)
	_sum_grade_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_sum_grade_lbl)

	var stat_panel := PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.065, 0.115, 0.19, 0.96), UiThemeFactory.BORDER_SUBTLE, 12, 1, 0, 16, 12))
	v.add_child(stat_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	stat_panel.add_child(sv)

	_sum_score_lbl = UiThemeFactory.make_label("Points Earned: +0 PTS", 16, UiThemeFactory.ACCENT_GOLD, true)
	_sum_acc_lbl = UiThemeFactory.make_label("Average Bullseye Proximity: 0%", 13, UiThemeFactory.TEXT_PRIMARY)
	_sum_bull_lbl = UiThemeFactory.make_label("Dead-Center Bullseye Time: 0.0s", 13, UiThemeFactory.TEXT_SECONDARY)
	_sum_combo_lbl = UiThemeFactory.make_label("Peak Streak Multiplier: ×1.00", 13, UiThemeFactory.ACCENT_MINT)
	_sum_clean_lbl = UiThemeFactory.make_label("Floor Status: Spotless!", 13, UiThemeFactory.ACCENT_LIME)
	sv.add_child(_sum_score_lbl)
	sv.add_child(_sum_acc_lbl)
	sv.add_child(_sum_bull_lbl)
	sv.add_child(_sum_combo_lbl)
	sv.add_child(_sum_clean_lbl)

	_sum_buy_token_btn = Button.new()
	_sum_buy_token_btn.text = "BUY 1 SKIN TOKEN (%s PTS)" % NumberFormatter.format_int(GameState.TOKEN_COST_SINGLE)
	UiThemeFactory.style_primary_button(_sum_buy_token_btn, 10, 14, 9, 13, UiThemeFactory.ACCENT_GOLD, true)
	_sum_buy_token_btn.pressed.connect(func() -> void:
		_on_quick_buy_token()
		_sum_buy_token_btn.disabled = not GameState.can_buy_token(1)
	)
	v.add_child(_sum_buy_token_btn)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	v.add_child(btn_row)

	var skin_btn := Button.new()
	skin_btn.text = "SKIN STUDIO / UPLOAD"
	skin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(skin_btn, 10, 12, 10, 13, UiThemeFactory.ACCENT_VIOLET, false)
	skin_btn.pressed.connect(_open_skin_studio)
	btn_row.add_child(skin_btn)

	var next_btn := Button.new()
	next_btn.text = "NEXT ROUND ▶"
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(next_btn, 10, 12, 10, 14, UiThemeFactory.ACCENT_MINT, true)
	next_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_summary_root.visible = false
		_arena.start_round()
	)
	btn_row.add_child(next_btn)


func _on_arena_hud_updated(snap: Dictionary) -> void:
	if _round_score_lbl == null:
		return
	var r_score: int = int(snap.get("round_score", 0))
	var rate: float = float(snap.get("pts_per_sec", 0.0))
	var closeness: float = float(snap.get("closeness", 0.0))
	var zone: int = int(snap.get("zone", 0))
	var combo: float = float(snap.get("combo_mult", 1.0))
	var bladder: float = float(snap.get("bladder_pct", 1.0))
	var focus: float = float(snap.get("focus_energy", 1.0))
	var acc: float = float(snap.get("accuracy_pct", 0.0))
	var cur_phase: int = int(snap.get("phase", 0))

	_round_score_lbl.text = "RND: +%s" % NumberFormatter.format_compact(float(r_score))
	if cur_phase == ToiletArena.Phase.STREAMING:
		var p_tag: String = "  [POWER +25%]" if bool(snap.get("pressure_boost", false)) else ""
		var f_tag: String = "  [ZEN FOCUS]" if bool(snap.get("focus_active", false)) else ""
		_rate_lbl.text = "+%d pts/sec%s%s" % [int(round(rate)), p_tag, f_tag]
	elif cur_phase == ToiletArena.Phase.FLUSHING:
		_rate_lbl.text = "Flushing bowl & mopping floor..."
	else:
		_rate_lbl.text = "Click toilet or press Space to stream!"

	if GameState.endless_mode:
		_bladder_lbl.text = "ENDLESS ∞"
		_bladder_bar.value = 100.0
	else:
		_bladder_lbl.text = "BLADDER %d%%" % int(round(bladder * 100.0))
		_bladder_bar.value = bladder * 100.0

	_focus_bar.value = focus * 100.0

	var pct_int: int = int(round(closeness * 100.0))
	_prox_pct_lbl.text = "%d%%" % pct_int
	_prox_bar.value = float(pct_int)

	var z_txt: String = "READY TO AIM"
	var z_col: Color = UiThemeFactory.TEXT_SECONDARY
	if cur_phase == ToiletArena.Phase.STREAMING:
		match zone:
			ToiletArena.HitZone.BULLSEYE:
				z_txt = "★ GOLDEN BULLSEYE!"
				z_col = UiThemeFactory.ACCENT_GOLD
			ToiletArena.HitZone.WATER:
				z_txt = "SPLASH WATER"
				z_col = UiThemeFactory.ACCENT_MINT
			ToiletArena.HitZone.INNER_WALL:
				z_txt = "INNER PORCELAIN"
				z_col = UiThemeFactory.ACCENT_AQUA
			ToiletArena.HitZone.RIM:
				z_txt = "RIM GRAZE!"
				z_col = UiThemeFactory.ACCENT_AMBER
			_:
				z_txt = "FLOOR MISS!"
				z_col = UiThemeFactory.ACCENT_CORAL
	_prox_zone_lbl.text = z_txt
	_prox_zone_lbl.add_theme_color_override("font_color", z_col)
	_prox_pct_lbl.add_theme_color_override("font_color", z_col)

	_combo_lbl.text = "STREAK: ×%.2f" % combo
	_combo_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD if combo >= 3.0 else UiThemeFactory.ACCENT_MINT)
	_acc_lbl.text = "AVG ACCURACY: %d%%" % int(round(acc))


func _on_pull_event(label_txt: String, _dir: Vector2) -> void:
	_surge_lbl.text = "⚡ %s — COUNTER WITH MOUSE!" % label_txt
	_surge_panel.visible = true
	_surge_hide_timer = 1.9


func _on_round_finished(summary: Dictionary) -> void:
	var grade: String = String(summary.get("grade", "B"))
	var r_score: int = int(summary.get("round_score", 0))
	var acc: float = float(summary.get("accuracy_pct", 0.0))
	var bull_s: float = float(summary.get("bullseye_sec", 0.0))
	var peak_c: float = float(summary.get("peak_combo", 1.0))
	var clean: bool = bool(summary.get("clean_floor", false))
	var clean_b: int = int(summary.get("clean_bonus", 0))
	var splashes: int = int(summary.get("floor_splashes", 0))

	_sum_grade_lbl.text = "GRADE: %s" % grade
	var g_col: Color = UiThemeFactory.ACCENT_GOLD if (grade == "S+" or grade == "S") else (
		UiThemeFactory.ACCENT_MINT if grade == "A" else (
			UiThemeFactory.ACCENT_AQUA if grade == "B" else UiThemeFactory.ACCENT_AMBER
		)
	)
	_sum_grade_lbl.add_theme_color_override("font_color", g_col)

	_sum_score_lbl.text = "Points Earned: +%s PTS" % NumberFormatter.format_int(r_score)
	_sum_acc_lbl.text = "Average Bullseye Proximity: %.1f%%" % acc
	_sum_bull_lbl.text = "Dead-Center Bullseye Time: %.1fs" % bull_s
	_sum_combo_lbl.text = "Peak Streak Multiplier: ×%.2f" % peak_c
	if clean:
		_sum_clean_lbl.text = "Floor Status: SPOTLESS! (+%s PTS Bonus)" % NumberFormatter.format_int(clean_b)
		_sum_clean_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_LIME)
	else:
		_sum_clean_lbl.text = "Floor Status: %d stray floor splashes (mopped!)" % splashes
		_sum_clean_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CORAL)

	_sum_buy_token_btn.disabled = not GameState.can_buy_token(1)
	_summary_root.visible = true


func _refresh_economy_hud() -> void:
	if _bank_pts_lbl == null:
		return
	_bank_pts_lbl.text = "BANK: %s" % NumberFormatter.format_compact(float(GameState.points))
	_tokens_lbl.text = "TOKENS: %d" % GameState.skin_tokens
	_quick_token_btn.disabled = not GameState.can_buy_token(1)
	if GameState.skin_tokens > 0:
		_skins_btn.text = "UPLOAD (%d) [K]" % GameState.skin_tokens
		UiThemeFactory.style_primary_button(_skins_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_MINT, true)
	else:
		_skins_btn.text = "SKINS [K]"
		UiThemeFactory.style_primary_button(_skins_btn, 8, 10, 6, 11, UiThemeFactory.ACCENT_VIOLET, false)


func _refresh_skin_badge() -> void:
	if _active_skin_lbl != null:
		_active_skin_lbl.text = "SKIN: %s" % GameState.get_skin_display_name(GameState.active_skin_id)


func _refresh_mode_hud() -> void:
	if _bladder_lbl != null and GameState.endless_mode:
		_bladder_lbl.text = "ENDLESS ∞"
		_bladder_bar.value = 100.0


func _on_quick_buy_token() -> void:
	if GameState.buy_tokens(1):
		SfxPlayer.play_token_buy()
	else:
		SfxPlayer.play_ui_click()


func _open_skin_studio() -> void:
	SfxPlayer.play_ui_click()
	_arena.set_gameplay_paused(true)
	_skin_modal.open_modal()


func _open_upgrades() -> void:
	SfxPlayer.play_ui_click()
	_arena.set_gameplay_paused(true)
	_upgrades_modal.open_modal()


func _open_settings() -> void:
	SfxPlayer.play_ui_click()
	_arena.set_gameplay_paused(true)
	_settings_modal.open_modal()


func _on_modal_closed() -> void:
	if not _any_modal_open():
		_arena.set_gameplay_paused(false)
		_arena.refresh_toilet_skin()


func _any_modal_open() -> bool:
	return (_skin_modal != null and _skin_modal.visible) or (_upgrades_modal != null and _upgrades_modal.visible) or (_settings_modal != null and _settings_modal.visible)
