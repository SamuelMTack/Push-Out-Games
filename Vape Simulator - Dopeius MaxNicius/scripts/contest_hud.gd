extends Control
class_name ContestHUD

## Complete Tactical Contest HUD, Charge/Heat Gauge, 8-Trick Action Deck,
## Contest Selector, Trick Codex, and Animated Judge Podium Results Screen.

signal draw_hold_changed(holding: bool)
signal trick_button_pressed(trick_id: String)
signal exit_to_menu_pressed
signal open_workshop_pressed
signal start_contest_requested(contest_index: int, is_freestyle: bool)
signal retry_contest_requested
signal next_contest_requested

# Top Jumbotron refs
var _top_bar: PanelContainer
var _score_label: Label
var _combo_label: Label
var _timer_label: Label
var _venue_label: Label
var _rival_name_label: Label
var _rival_score_label: Label
var _vs_bar: ProgressBar
var _hype_bar: ProgressBar
var _hype_label: Label
var _cp_label: Label
var _mute_btn: Button

# Judge request banner
var _request_panel: PanelContainer
var _request_label: Label
var _request_bar: ProgressBar

# Bottom tactical deck
var _bottom_deck: PanelContainer
var _prompt_label: Label
var _draw_btn: Button
var _gauge_canvas: Control
var _trick_buttons: Dictionary = {}

# Live gauge render state
var gauge_charge: float = 0.0
var gauge_heat: float = 0.0
var gauge_sweet_min: float = 0.56
var gauge_sweet_max: float = 0.86
var gauge_vapor: float = 0.0
var gauge_cooldown: float = 0.0

# Modals
var _contest_modal: Control
var _contest_list: VBoxContainer
var _codex_modal: Control
var _results_modal: Control
var _results_box: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_hud()
	_build_contest_modal()
	_build_codex_modal()
	_build_results_modal()
	set_playing_hud_visible(false)


func _make_style(bg: Color, border: Color, radius: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _style_btn(btn: Button, bg: Color, border: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 8, 2))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.16), border.lightened(0.16), 8, 2))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.15), Color(1.0, 0.90, 0.32), 8, 2))
	btn.add_theme_stylebox_override("disabled", _make_style(Color(0.12, 0.10, 0.18, 0.72), Color(0.28, 0.25, 0.36), 8, 1))
	btn.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))


func _build_hud() -> void:
	# --- TOP JUMBOTRON BAR ---
	_top_bar = PanelContainer.new()
	_top_bar.anchor_left = 0.0
	_top_bar.anchor_right = 1.0
	_top_bar.anchor_top = 0.0
	_top_bar.anchor_bottom = 0.0
	_top_bar.offset_left = 16
	_top_bar.offset_right = -16
	_top_bar.offset_top = 10
	_top_bar.offset_bottom = 96
	_top_bar.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.03, 0.16, 0.90), Color(0.26, 0.92, 1.0, 0.85), 12, 2))
	add_child(_top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 16)
	_top_bar.add_child(top_hb)

	# Player Score + Combo
	var p_col := VBoxContainer.new()
	p_col.custom_minimum_size = Vector2(235, 0)
	top_hb.add_child(p_col)

	var p_hdr := Label.new()
	p_hdr.text = "DOPEIUS MAXNICIUS"
	p_hdr.add_theme_font_size_override("font_size", 12)
	p_hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	p_col.add_child(p_hdr)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 10)
	p_col.add_child(p_row)

	_score_label = Label.new()
	_score_label.text = "0"
	_score_label.add_theme_font_size_override("font_size", 28)
	_score_label.add_theme_color_override("font_color", Color(0.32, 0.98, 1.0))
	p_row.add_child(_score_label)

	_combo_label = Label.new()
	_combo_label.text = "x1.0"
	_combo_label.add_theme_font_size_override("font_size", 18)
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.40, 0.80))
	p_row.add_child(_combo_label)

	# Center Clock + VS Progress Bar + Hype Bar
	var mid_col := VBoxContainer.new()
	mid_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_col.add_theme_constant_override("separation", 4)
	top_hb.add_child(mid_col)

	var mid_top := HBoxContainer.new()
	mid_col.add_child(mid_top)

	_venue_label = Label.new()
	_venue_label.text = "STRIP MALL PARKING LOT JAM"
	_venue_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_venue_label.add_theme_font_size_override("font_size", 13)
	_venue_label.add_theme_color_override("font_color", Color(0.95, 0.82, 1.0))
	mid_top.add_child(_venue_label)

	_timer_label = Label.new()
	_timer_label.text = "60.0s"
	_timer_label.add_theme_font_size_override("font_size", 20)
	_timer_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.32))
	mid_top.add_child(_timer_label)

	_vs_bar = ProgressBar.new()
	_vs_bar.min_value = 0.0
	_vs_bar.max_value = 100.0
	_vs_bar.value = 0.0
	_vs_bar.show_percentage = false
	_vs_bar.custom_minimum_size = Vector2(0, 12)
	var vs_bg := StyleBoxFlat.new()
	vs_bg.bg_color = Color(0.28, 0.08, 0.22)
	vs_bg.set_corner_radius_all(5)
	var vs_fg := StyleBoxFlat.new()
	vs_fg.bg_color = Color(0.22, 0.94, 1.0)
	vs_fg.set_corner_radius_all(5)
	_vs_bar.add_theme_stylebox_override("background", vs_bg)
	_vs_bar.add_theme_stylebox_override("fill", vs_fg)
	mid_col.add_child(_vs_bar)

	var hype_row := HBoxContainer.new()
	hype_row.add_theme_constant_override("separation", 8)
	mid_col.add_child(hype_row)

	_hype_label = Label.new()
	_hype_label.text = "HYPE 0%"
	_hype_label.custom_minimum_size = Vector2(115, 0)
	_hype_label.add_theme_font_size_override("font_size", 12)
	_hype_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.28))
	hype_row.add_child(_hype_label)

	_hype_bar = ProgressBar.new()
	_hype_bar.min_value = 0.0
	_hype_bar.max_value = 100.0
	_hype_bar.show_percentage = false
	_hype_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hype_bar.custom_minimum_size = Vector2(0, 10)
	var h_bg := StyleBoxFlat.new()
	h_bg.bg_color = Color(0.16, 0.08, 0.24)
	h_bg.set_corner_radius_all(4)
	var h_fg := StyleBoxFlat.new()
	h_fg.bg_color = Color(1.0, 0.78, 0.18)
	h_fg.set_corner_radius_all(4)
	_hype_bar.add_theme_stylebox_override("background", h_bg)
	_hype_bar.add_theme_stylebox_override("fill", h_fg)
	hype_row.add_child(_hype_bar)

	# Rival Target + Controls
	var r_col := VBoxContainer.new()
	r_col.custom_minimum_size = Vector2(210, 0)
	top_hb.add_child(r_col)

	_rival_name_label = Label.new()
	_rival_name_label.text = "RIVAL TARGET"
	_rival_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rival_name_label.add_theme_font_size_override("font_size", 12)
	_rival_name_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.65))
	r_col.add_child(_rival_name_label)

	_rival_score_label = Label.new()
	_rival_score_label.text = "2,600"
	_rival_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_rival_score_label.add_theme_font_size_override("font_size", 24)
	_rival_score_label.add_theme_color_override("font_color", Color(1.0, 0.56, 0.72))
	r_col.add_child(_rival_score_label)

	var ctl_col := VBoxContainer.new()
	ctl_col.add_theme_constant_override("separation", 4)
	top_hb.add_child(ctl_col)

	_cp_label = Label.new()
	_cp_label.text = "120 CP"
	_cp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_cp_label.add_theme_font_size_override("font_size", 13)
	_cp_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30))
	ctl_col.add_child(_cp_label)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 6)
	ctl_col.add_child(btn_hb)

	_mute_btn = Button.new()
	_mute_btn.text = "SFX ON"
	_mute_btn.custom_minimum_size = Vector2(72, 28)
	_style_btn(_mute_btn, Color(0.14, 0.08, 0.26), Color(0.36, 0.84, 1.0))
	_mute_btn.pressed.connect(func() -> void:
		AudioEngine.set_muted(not AudioEngine.muted)
		_mute_btn.text = "MUTED" if AudioEngine.muted else "SFX ON"
	)
	btn_hb.add_child(_mute_btn)

	var shop_btn := Button.new()
	shop_btn.text = "MODS"
	shop_btn.custom_minimum_size = Vector2(64, 28)
	_style_btn(shop_btn, Color(0.45, 0.12, 0.42), Color(1.0, 0.84, 0.25))
	shop_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		open_workshop_pressed.emit()
	)
	btn_hb.add_child(shop_btn)

	var exit_btn := Button.new()
	exit_btn.text = "MENU"
	exit_btn.custom_minimum_size = Vector2(64, 28)
	_style_btn(exit_btn, Color(0.24, 0.10, 0.24), Color(1.0, 0.42, 0.62))
	exit_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		exit_to_menu_pressed.emit()
	)
	btn_hb.add_child(exit_btn)

	# --- FLOATING JUDGE CALLOUT BANNER ---
	_request_panel = PanelContainer.new()
	_request_panel.anchor_left = 0.5
	_request_panel.anchor_right = 0.5
	_request_panel.anchor_top = 0.0
	_request_panel.anchor_bottom = 0.0
	_request_panel.offset_left = -255
	_request_panel.offset_right = 255
	_request_panel.offset_top = 104
	_request_panel.offset_bottom = 152
	_request_panel.add_theme_stylebox_override("panel", _make_style(Color(0.24, 0.06, 0.34, 0.92), Color(1.0, 0.86, 0.22), 10, 2))
	add_child(_request_panel)

	var req_vb := VBoxContainer.new()
	req_vb.add_theme_constant_override("separation", 4)
	_request_panel.add_child(req_vb)

	_request_label = Label.new()
	_request_label.text = "JUDGE CALLOUT: HIT A JELLYFISH! (2.5x BONUS)"
	_request_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_request_label.add_theme_font_size_override("font_size", 15)
	_request_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.42))
	req_vb.add_child(_request_label)

	_request_bar = ProgressBar.new()
	_request_bar.min_value = 0.0
	_request_bar.max_value = 100.0
	_request_bar.show_percentage = false
	_request_bar.custom_minimum_size = Vector2(0, 6)
	var rb_fg := StyleBoxFlat.new()
	rb_fg.bg_color = Color(1.0, 0.82, 0.18)
	rb_fg.set_corner_radius_all(3)
	_request_bar.add_theme_stylebox_override("fill", rb_fg)
	req_vb.add_child(_request_bar)
	_request_panel.visible = false

	# --- BOTTOM TACTICAL TRICK & DRAW DECK ---
	_bottom_deck = PanelContainer.new()
	_bottom_deck.anchor_left = 0.0
	_bottom_deck.anchor_right = 1.0
	_bottom_deck.anchor_top = 1.0
	_bottom_deck.anchor_bottom = 1.0
	_bottom_deck.offset_left = 16
	_bottom_deck.offset_right = -16
	_bottom_deck.offset_top = -156
	_bottom_deck.offset_bottom = -12
	_bottom_deck.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.03, 0.16, 0.92), Color(0.95, 0.25, 0.72, 0.85), 14, 2))
	add_child(_bottom_deck)

	var deck_vb := VBoxContainer.new()
	deck_vb.add_theme_constant_override("separation", 8)
	_bottom_deck.add_child(deck_vb)

	_prompt_label = Label.new()
	_prompt_label.text = "HOLD [SPACE] OR [FIRE] TO DRAW VAPOR -> RELEASE IN GOLD SWEET SPOT -> HIT [1-8] FOR TRICKS!"
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 14)
	_prompt_label.add_theme_color_override("font_color", Color(0.48, 0.98, 1.0))
	deck_vb.add_child(_prompt_label)

	var deck_hb := HBoxContainer.new()
	deck_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_hb.add_theme_constant_override("separation", 12)
	deck_vb.add_child(deck_hb)

	# Left: Fire Button + Custom Charge/Heat Gauge
	var fire_col := VBoxContainer.new()
	fire_col.custom_minimum_size = Vector2(268, 0)
	fire_col.add_theme_constant_override("separation", 6)
	deck_hb.add_child(fire_col)

	_draw_btn = Button.new()
	_draw_btn.text = "HOLD TO FIRE VAPE  [SPACE]"
	_draw_btn.custom_minimum_size = Vector2(0, 44)
	_style_btn(_draw_btn, Color(0.68, 0.16, 0.56), Color(1.0, 0.86, 0.26))
	_draw_btn.button_down.connect(func() -> void: draw_hold_changed.emit(true))
	_draw_btn.button_up.connect(func() -> void: draw_hold_changed.emit(false))
	fire_col.add_child(_draw_btn)

	_gauge_canvas = Control.new()
	_gauge_canvas.custom_minimum_size = Vector2(0, 40)
	_gauge_canvas.draw.connect(_draw_gauges)
	fire_col.add_child(_gauge_canvas)

	# Right: 8-Trick Grid (2 rows of 4)
	var trick_grid := GridContainer.new()
	trick_grid.columns = 4
	trick_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trick_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	trick_grid.add_theme_constant_override("h_separation", 8)
	trick_grid.add_theme_constant_override("v_separation", 6)
	deck_hb.add_child(trick_grid)

	for t in VapeData.TRICKS:
		var tid: String = str(t["id"])
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.text = "[%s/%s] %s" % [str(t["key"]), str(t["alt_key"]), str(t["short"])]
		btn.tooltip_text = str(t["desc"])
		btn.add_theme_font_size_override("font_size", 14)
		var tc: Color = t["color"]
		_style_btn(btn, Color(0.14, 0.08, 0.28), tc)
		btn.pressed.connect(func() -> void: trick_button_pressed.emit(tid))
		trick_grid.add_child(btn)
		_trick_buttons[tid] = btn


func _draw_gauges() -> void:
	var sz := _gauge_canvas.size
	var font: Font = ThemeDB.fallback_font

	# Row 1: Cloud Charge / Loaded Vapor Bar with Golden Sweet Spot Band!
	var r1 := Rect2(0.0, 2.0, sz.x, 17.0)
	_gauge_canvas.draw_rect(r1, Color(0.10, 0.06, 0.20), true)
	# Golden Sweet Spot zone
	var sw_x: float = r1.size.x * gauge_sweet_min
	var sw_w: float = r1.size.x * (gauge_sweet_max - gauge_sweet_min)
	_gauge_canvas.draw_rect(Rect2(sw_x, r1.position.y, sw_w, r1.size.y), Color(1.0, 0.86, 0.20, 0.36), true)
	# Redline warning zone
	_gauge_canvas.draw_rect(Rect2(r1.size.x * 0.92, r1.position.y, r1.size.x * 0.08, r1.size.y), Color(1.0, 0.20, 0.24, 0.50), true)

	if gauge_vapor > 0.01:
		_gauge_canvas.draw_rect(Rect2(0.0, r1.position.y + 2.0, r1.size.x * clampf(gauge_vapor, 0.0, 1.0), r1.size.y - 4.0), Color(0.28, 0.96, 1.0, 0.92), true)
	elif gauge_charge > 0.01:
		var in_sw: bool = (gauge_charge >= gauge_sweet_min and gauge_charge <= gauge_sweet_max)
		var fill_c := Color(1.0, 0.24, 0.24) if gauge_charge > 0.92 else (Color(1.0, 0.90, 0.25) if in_sw else Color(0.75, 0.35, 1.0))
		_gauge_canvas.draw_rect(Rect2(0.0, r1.position.y + 2.0, r1.size.x * clampf(gauge_charge, 0.0, 1.0), r1.size.y - 4.0), fill_c, true)

	_gauge_canvas.draw_rect(r1, Color(0.45, 0.85, 1.0, 0.7), false, 1.5)
	if font:
		var lbl1 := "VAPOR LOADED" if gauge_vapor > 0.01 else ("COOLDOWN %.1fs" % gauge_cooldown if gauge_cooldown > 0.0 else "CLOUD CHARGE")
		_gauge_canvas.draw_string(font, Vector2(6.0, 15.0), lbl1, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 1.0, 1.0))

	# Row 2: Coil Heat Meter
	var r2 := Rect2(0.0, 23.0, sz.x, 14.0)
	_gauge_canvas.draw_rect(r2, Color(0.10, 0.05, 0.16), true)
	var heat_col := Color(0.28, 0.92, 0.65).lerp(Color(1.0, 0.22, 0.16), clampf(gauge_heat, 0.0, 1.0))
	_gauge_canvas.draw_rect(Rect2(0.0, r2.position.y + 2.0, r2.size.x * clampf(gauge_heat, 0.0, 1.0), r2.size.y - 4.0), heat_col, true)
	_gauge_canvas.draw_rect(r2, Color(1.0, 0.55, 0.25, 0.65), false, 1.2)
	if font:
		_gauge_canvas.draw_string(font, Vector2(6.0, 34.0), "COIL HEAT %d%%" % int(round(gauge_heat * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.95, 0.90))


func set_playing_hud_visible(vis: bool) -> void:
	_top_bar.visible = vis
	_bottom_deck.visible = vis
	if not vis:
		_request_panel.visible = false


func update_hud(state: Dictionary) -> void:
	var score: int = int(state.get("score", 0))
	var target: int = maxi(1, int(state.get("target_score", 2600)))
	var rival_live: int = int(state.get("rival_live_score", 0))
	var is_freestyle: bool = bool(state.get("is_freestyle", false))
	var combo_mult: float = float(state.get("combo_mult", 1.0))
	var combo_count: int = int(state.get("combo_count", 0))
	var hype: float = float(state.get("hype", 0.0))
	var time_left: float = float(state.get("time_left", 60.0))

	_score_label.text = "%d" % score
	if combo_count >= 2:
		_combo_label.text = "x%.1f (%d CHAIN)" % [combo_mult, combo_count]
		_combo_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.25) if combo_mult >= 2.5 else Color(1.0, 0.40, 0.85))
	else:
		_combo_label.text = "x1.0"
		_combo_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.88))

	_venue_label.text = str(state.get("venue_title", "FREESTYLE CLOUD ARENA"))
	if is_freestyle:
		_timer_label.text = "FREESTYLE"
		_rival_name_label.text = "PRACTICE EARNS CP"
		_rival_score_label.text = "+%d CP" % int(state.get("freestyle_cp", 0))
		_vs_bar.value = clampf(hype, 0.0, 100.0)
	else:
		_timer_label.text = "%.1fs" % maxf(0.0, time_left)
		_timer_label.add_theme_color_override("font_color", Color(1.0, 0.30, 0.30) if time_left <= 10.0 else Color(1.0, 0.92, 0.32))
		_rival_name_label.text = "%s (TARGET %d)" % [str(state.get("rival_name", "RIVAL")), target]
		_rival_score_label.text = "%d" % rival_live
		_vs_bar.value = clampf((float(score) / float(target)) * 100.0, 0.0, 100.0)

	_hype_bar.value = clampf(hype, 0.0, 100.0)
	_hype_label.text = "NOVA READY!" if hype >= 99.5 else ("HYPE %d%%" % int(round(hype)))
	_cp_label.text = "%d CP" % VapeData.cloud_points

	# Judge callout banner
	var req_id: String = str(state.get("request_trick", ""))
	if req_id != "":
		var rt: Dictionary = VapeData.get_trick(req_id)
		var r_left: float = float(state.get("request_time", 0.0))
		var r_max: float = maxf(float(state.get("request_max", 10.0)), 0.1)
		_request_panel.visible = true
		_request_label.text = "JUDGE CALLOUT: HIT %s! [2.5x BONUS — %.1fs]" % [str(rt["name"]).to_upper(), r_left]
		_request_bar.value = clampf((r_left / r_max) * 100.0, 0.0, 100.0)
	else:
		_request_panel.visible = false

	# Gauges
	gauge_charge = float(state.get("charge", 0.0))
	gauge_heat = float(state.get("heat", 0.0))
	gauge_sweet_min = float(state.get("sweet_min", 0.56))
	gauge_sweet_max = float(state.get("sweet_max", 0.86))
	gauge_vapor = float(state.get("vapor", 0.0))
	gauge_cooldown = float(state.get("cooldown", 0.0))
	_gauge_canvas.queue_redraw()

	_prompt_label.text = str(state.get("prompt", ""))
	_draw_btn.disabled = gauge_cooldown > 0.0

	# Update Trick buttons visual readiness + Judge Callout highlight!
	for t in VapeData.TRICKS:
		var tid: String = str(t["id"])
		var btn: Button = _trick_buttons[tid]
		var is_nova: bool = bool(t.get("requires_hype", false))
		var tc: Color = t["color"]
		if is_nova:
			var ready: bool = hype >= 99.5
			btn.disabled = not ready
			if ready:
				_style_btn(btn, Color(0.76, 0.52, 0.08), Color(1.0, 0.94, 0.35))
			else:
				_style_btn(btn, Color(0.14, 0.08, 0.22), Color(0.45, 0.36, 0.20))
		else:
			var has_vapor: bool = gauge_vapor > 0.04 and gauge_cooldown <= 0.0
			btn.disabled = not has_vapor
			if tid == req_id and has_vapor:
				_style_btn(btn, Color(0.62, 0.18, 0.58), Color(1.0, 0.92, 0.25))
			elif has_vapor:
				_style_btn(btn, Color(0.16, 0.10, 0.32), tc)
			else:
				_style_btn(btn, Color(0.10, 0.07, 0.18), Color(0.28, 0.26, 0.38))


# --- CONTEST SELECTOR MODAL ---
func _build_contest_modal() -> void:
	_contest_modal = Control.new()
	_contest_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_contest_modal.visible = false
	add_child(_contest_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.01, 0.09, 0.86)
	_contest_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_contest_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(880, 580)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.04, 0.20, 0.98), Color(0.28, 0.92, 1.0), 16, 3))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var title := Label.new()
	title.text = "VAPE NATION CONTEST CIRCUIT"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.26))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(96, 36)
	_style_btn(close_btn, Color(0.24, 0.10, 0.28), Color(1.0, 0.42, 0.68))
	close_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_contest_modal.visible = false
	)
	hdr.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_contest_list = VBoxContainer.new()
	_contest_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_contest_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_contest_list)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	vb.add_child(foot)

	var free_btn := Button.new()
	free_btn.text = "FREESTYLE CLOUD PRACTICE (EARN CP / NO TIMER)"
	free_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	free_btn.custom_minimum_size = Vector2(0, 44)
	_style_btn(free_btn, Color(0.14, 0.34, 0.46), Color(0.35, 0.96, 1.0))
	free_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_contest_modal.visible = false
		start_contest_requested.emit(0, true)
	)
	foot.add_child(free_btn)

	var shop_btn := Button.new()
	shop_btn.text = "OPEN MOD WORKSHOP"
	shop_btn.custom_minimum_size = Vector2(220, 44)
	_style_btn(shop_btn, Color(0.56, 0.14, 0.52), Color(1.0, 0.86, 0.28))
	shop_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_contest_modal.visible = false
		open_workshop_pressed.emit()
	)
	foot.add_child(shop_btn)


func open_contest_select() -> void:
	for ch in _contest_list.get_children():
		ch.queue_free()

	for i in range(VapeData.CONTESTS.size()):
		var c: Dictionary = VapeData.CONTESTS[i]
		var cid: String = str(c["id"])
		var unlocked: bool = VapeData.is_contest_unlocked(i)
		var cleared: bool = VapeData.cleared_contests.has(cid)
		var gold: bool = VapeData.gold_contests.has(cid)
		var best: int = int(VapeData.best_scores.get(cid, 0))

		var card := PanelContainer.new()
		var border := Color(1.0, 0.88, 0.25) if gold else (Color(0.32, 0.96, 0.65) if cleared else (Color(0.32, 0.88, 1.0) if unlocked else Color(0.30, 0.26, 0.38)))
		card.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.06, 0.24, 0.95), border, 10, 2))
		_contest_list.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 14)
		card.add_child(hb)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		hb.add_child(info)

		var badge := " [GOLD CROWN]" if gold else (" [WON]" if cleared else (" [LOCKED]" if not unlocked else ""))
		var t_lbl := Label.new()
		t_lbl.text = "TIER %d: %s%s" % [int(c["tier"]), str(c["name"]), badge]
		t_lbl.add_theme_font_size_override("font_size", 18)
		t_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30) if unlocked else Color(0.55, 0.55, 0.65))
		info.add_child(t_lbl)

		var sub := Label.new()
		sub.text = "Rival: %s  —  \"%s\"" % [str(c["rival_name"]), str(c["rival_quote"])]
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.add_theme_font_size_override("font_size", 13)
		sub.add_theme_color_override("font_color", Color(0.84, 0.86, 0.96))
		info.add_child(sub)

		var meta := Label.new()
		meta.text = "Target: %d pts  |  Gold: %d pts  |  Reward: +%d CP  |  Your Best: %d" % [
			int(c["target_score"]),
			int(c["gold_score"]),
			int(c["win_reward"]),
			best,
		]
		meta.add_theme_font_size_override("font_size", 12)
		meta.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0))
		info.add_child(meta)

		var play_btn := Button.new()
		play_btn.custom_minimum_size = Vector2(148, 52)
		play_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		play_btn.text = "COMPETE!" if unlocked else "LOCKED"
		play_btn.disabled = not unlocked
		_style_btn(play_btn, Color(0.68, 0.16, 0.56), Color(1.0, 0.88, 0.28))
		var idx := i
		play_btn.pressed.connect(func() -> void:
			AudioEngine.play_sfx("click")
			_contest_modal.visible = false
			start_contest_requested.emit(idx, false)
		)
		hb.add_child(play_btn)

	_contest_modal.visible = true


# --- TRICK CODEX MODAL ---
func _build_codex_modal() -> void:
	_codex_modal = Control.new()
	_codex_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_codex_modal.visible = false
	add_child(_codex_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.01, 0.09, 0.86)
	_codex_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_codex_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(820, 560)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.04, 0.20, 0.98), Color(1.0, 0.32, 0.78), 16, 3))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "IMPERIAL TRICK CODEX — HOW TO SCORE BIG"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "CLOSE"
	close_btn.custom_minimum_size = Vector2(96, 36)
	_style_btn(close_btn, Color(0.24, 0.10, 0.28), Color(0.32, 0.95, 1.0))
	close_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_codex_modal.visible = false
	)
	hdr.add_child(close_btn)

	var tip := Label.new()
	tip.text = "LOOP: 1) Hold SPACE or FIRE to draw vapor into the GOLD SWEET SPOT (don't overheat past 100%!).  2) Release to load your lungs, then fire tricks [1-8 / Q-R-A-S-D-F] or click buttons.  3) Mix tricks for huge Combos & answer Judge Callouts for 2.5x points!"
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 14)
	tip.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
	vb.add_child(tip)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for t in VapeData.TRICKS:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_style(Color(0.12, 0.06, 0.25), t["color"], 8, 2))
		list.add_child(card)
		var l := Label.new()
		l.text = "[%s / %s]  %s  (Base %d pts)  —  %s" % [str(t["key"]), str(t["alt_key"]), str(t["name"]), int(t["base_points"]), str(t["desc"])]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", Color(0.96, 0.97, 1.0))
		card.add_child(l)


func open_codex() -> void:
	_codex_modal.visible = true


# --- END-OF-CONTEST PODIUM RESULTS MODAL ---
func _build_results_modal() -> void:
	_results_modal = Control.new()
	_results_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results_modal.visible = false
	add_child(_results_modal)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.01, 0.10, 0.85)
	_results_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 480)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.09, 0.04, 0.22, 0.98), Color(1.0, 0.86, 0.24), 16, 3))
	center.add_child(panel)

	_results_box = VBoxContainer.new()
	_results_box.add_theme_constant_override("separation", 12)
	panel.add_child(_results_box)


func show_results(summary: Dictionary) -> void:
	for ch in _results_box.get_children():
		ch.queue_free()

	var won: bool = bool(summary.get("won", false))
	var gold: bool = bool(summary.get("gold", false))
	var is_champ: bool = bool(summary.get("won_finals", false))
	var score: int = int(summary.get("score", 0))
	var target: int = int(summary.get("target", 2600))
	var earned_cp: int = int(summary.get("earned_cp", 0))
	var first_clear: bool = bool(summary.get("first_clear", false))
	var judges: Array = summary.get("judge_scores", [8.5, 8.8, 9.0])
	var has_next: bool = bool(summary.get("has_next", false))

	var banner := Label.new()
	if is_champ:
		banner.text = "ALL HAIL DOPEIUS MAXNICIUS — VAPE NATION EMPEROR!"
		banner.add_theme_color_override("font_color", Color(1.0, 0.92, 0.25))
	elif gold:
		banner.text = "GOLD CROWN VICTORY!"
		banner.add_theme_color_override("font_color", Color(1.0, 0.88, 0.24))
	elif won:
		banner.text = "CONTEST VICTORY!"
		banner.add_theme_color_override("font_color", Color(0.32, 1.0, 0.68))
	else:
		banner.text = "OUT-CLOUDED! UPGRADE YOUR RIG & REMATCH!"
		banner.add_theme_color_override("font_color", Color(1.0, 0.42, 0.56))
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	banner.add_theme_font_size_override("font_size", 28)
	_results_box.add_child(banner)

	var contest_lbl := Label.new()
	contest_lbl.text = str(summary.get("contest_name", ""))
	contest_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contest_lbl.add_theme_font_size_override("font_size", 16)
	contest_lbl.add_theme_color_override("font_color", Color(0.45, 0.95, 1.0))
	_results_box.add_child(contest_lbl)

	# 3 Judge Scorecard Paddles
	var j_row := HBoxContainer.new()
	j_row.alignment = BoxContainer.ALIGNMENT_CENTER
	j_row.add_theme_constant_override("separation", 18)
	_results_box.add_child(j_row)

	var j_names := ["JUDGE CHAD", "LADY VAPORINA", "MC SUB-OHM"]
	for i in range(3):
		var jp := PanelContainer.new()
		jp.custom_minimum_size = Vector2(165, 82)
		var sc: float = float(judges[i]) if i < judges.size() else 8.0
		jp.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.08, 0.30), Color(1.0, 0.88, 0.26) if sc >= 9.5 else Color(0.36, 0.90, 1.0), 10, 2))
		j_row.add_child(jp)
		var jv := VBoxContainer.new()
		jp.add_child(jv)
		var jn := Label.new()
		jn.text = j_names[i]
		jn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		jn.add_theme_font_size_override("font_size", 12)
		jn.add_theme_color_override("font_color", Color(0.82, 0.84, 0.96))
		jv.add_child(jn)
		var js := Label.new()
		js.text = "10.0!" if sc >= 9.95 else ("%.1f / 10" % sc)
		js.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		js.add_theme_font_size_override("font_size", 26)
		js.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28))
		jv.add_child(js)

	# Breakdown Stats
	var stat_panel := PanelContainer.new()
	stat_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.03, 0.14), Color(0.50, 0.35, 0.78), 10, 2))
	_results_box.add_child(stat_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	stat_panel.add_child(sv)

	var lines := [
		"YOUR FINAL SCORE:   %d pts   (Rival Target: %d pts)" % [score, target],
		"TRICKS LANDED:   %d   |   MAX COMBO:   %d   |   CALLOUTS HIT:   %d" % [int(summary.get("tricks", 0)), int(summary.get("max_combo", 0)), int(summary.get("callouts", 0))],
		"CLOUD POINTS EARNED:   +%d CP%s   (Total Bank: %d CP)" % [earned_cp, "  [FIRST WIN BONUS!]" if first_clear else "", VapeData.cloud_points],
	]
	for idx in range(lines.size()):
		var l := Label.new()
		l.text = lines[idx]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 16 if idx != 1 else 14)
		l.add_theme_color_override("font_color", Color(1.0, 0.92, 0.32) if idx == 2 else Color(0.94, 0.96, 1.0))
		sv.add_child(l)

	# Action Buttons
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	_results_box.add_child(btn_row)

	var mod_btn := Button.new()
	mod_btn.text = "MOD WORKSHOP"
	mod_btn.custom_minimum_size = Vector2(180, 48)
	_style_btn(mod_btn, Color(0.56, 0.14, 0.54), Color(1.0, 0.86, 0.28))
	mod_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_results_modal.visible = false
		open_workshop_pressed.emit()
	)
	btn_row.add_child(mod_btn)

	var retry_btn := Button.new()
	retry_btn.text = "REMATCH"
	retry_btn.custom_minimum_size = Vector2(140, 48)
	_style_btn(retry_btn, Color(0.16, 0.34, 0.58), Color(0.32, 0.94, 1.0))
	retry_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_results_modal.visible = false
		retry_contest_requested.emit()
	)
	btn_row.add_child(retry_btn)

	if won and has_next:
		var next_btn := Button.new()
		next_btn.text = "NEXT CONTEST >>"
		next_btn.custom_minimum_size = Vector2(185, 48)
		_style_btn(next_btn, Color(0.16, 0.56, 0.32), Color(0.45, 1.0, 0.65))
		next_btn.pressed.connect(func() -> void:
			AudioEngine.play_sfx("click")
			_results_modal.visible = false
			next_contest_requested.emit()
		)
		btn_row.add_child(next_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MENU"
	menu_btn.custom_minimum_size = Vector2(110, 48)
	_style_btn(menu_btn, Color(0.22, 0.12, 0.28), Color(0.85, 0.45, 0.72))
	menu_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_results_modal.visible = false
		exit_to_menu_pressed.emit()
	)
	btn_row.add_child(menu_btn)

	_results_modal.visible = true


func hide_all_modals() -> void:
	_contest_modal.visible = false
	_codex_modal.visible = false
	_results_modal.visible = false
