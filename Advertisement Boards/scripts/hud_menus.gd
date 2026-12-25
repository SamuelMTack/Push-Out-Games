class_name HudMenus
extends CanvasLayer
## Complete City-Builder HUD, Board Upgrade Inspector, 6-Level Campaign Select,
## Infinity Mode Dashboard, Title Screen & Summary Modals for Advertisement Boards.

signal open_levels_requested
signal start_level_requested(level_idx: int)
signal start_infinity_requested
signal back_to_title_requested
signal upgrade_board_requested
signal relocate_board_requested
signal deselect_board_requested
signal speed_selected(spd: float)
signal plan_pause_toggled
signal pause_menu_requested
signal resume_requested
signal restart_requested
signal next_level_requested
signal finish_infinity_requested
signal mute_toggled
signal fullscreen_toggled

# Live HUD
var _hud_root: Control
var _score_lbl: Label
var _score_bar_fill: ColorRect
var _timer_lbl: Label
var _boards_lbl: Label
var _upg_lbl: Label
var _upg_bar_fill: ColorRect
var _btn_plan_pause: Button
var _btn_spd1: Button
var _btn_spd2: Button
var _btn_spd3: Button
var _btn_finish_inf: Button

var _stats_lbl: Label
var _tip_lbl: Label
var _insp_box: HBoxContainer
var _insp_info_lbl: Label
var _insp_upg_btn: Button
var _insp_move_btn: Button

var _banner_lbl: Label
var _banner_t: float = 0.0

# Menu Overlays
var _title_root: Control
var _title_inf_lbl: Label
var _title_mute_btn: Button

var _levels_root: Control
var _levels_grid: GridContainer

var _pause_root: Control
var _pause_mute_btn: Button

var _end_root: Control
var _end_title_lbl: Label
var _end_stars_lbl: Label
var _end_stats_lbl: Label
var _end_next_btn: Button


func _ready() -> void:
	layer = 10
	_build_hud()
	_build_title_screen()
	_build_levels_screen()
	_build_pause_modal()
	_build_end_modal()
	show_title()


func _process(delta: float) -> void:
	if _banner_t > 0.0:
		_banner_t -= delta
		if _banner_t < 0.6:
			_banner_lbl.modulate.a = clampf(_banner_t / 0.6, 0.0, 1.0)
		if _banner_t <= 0.0:
			_banner_lbl.text = ""


# =============================================================================
# STYLE HELPERS (SLEEK NEON METROPOLIS & GOLD TYCOON THEME)
# =============================================================================
func _sb(bg: Color, brd: Color, bw: int = 2, rad: int = 8, px: int = 12, py: int = 7) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = brd
	s.border_width_left = bw; s.border_width_right = bw; s.border_width_top = bw; s.border_width_bottom = bw
	s.corner_radius_top_left = rad; s.corner_radius_top_right = rad; s.corner_radius_bottom_left = rad; s.corner_radius_bottom_right = rad
	s.content_margin_left = px; s.content_margin_right = px; s.content_margin_top = py; s.content_margin_bottom = py
	return s


func _lbl(l: Label, sz: int, col: Color, outline: int = 3) -> void:
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.07, 0.94))
	l.add_theme_constant_override("outline_size", outline)


func _btn(txt: String, kind: String = "blue", min_sz: Vector2 = Vector2(120, 36), fsz: int = 14) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	var bg := Color(0.11, 0.24, 0.42, 0.95)
	var hov := Color(0.18, 0.36, 0.60, 1.0)
	var brd := Color(0.42, 0.86, 1.0)
	if kind == "gold":
		bg = Color(0.76, 0.46, 0.10, 0.96); hov = Color(0.92, 0.58, 0.14, 1.0); brd = Color(1.0, 0.90, 0.42)
	elif kind == "neon":
		bg = Color(0.62, 0.18, 0.52, 0.96); hov = Color(0.78, 0.26, 0.66, 1.0); brd = Color(1.0, 0.58, 0.90)
	elif kind == "green":
		bg = Color(0.12, 0.48, 0.34, 0.96); hov = Color(0.18, 0.62, 0.44, 1.0); brd = Color(0.46, 0.96, 0.72)
	elif kind == "dark":
		bg = Color(0.10, 0.13, 0.20, 0.94); hov = Color(0.18, 0.22, 0.32, 0.98); brd = Color(0.46, 0.56, 0.72)
	b.add_theme_stylebox_override("normal", _sb(bg, brd, 2, 8, 10, 5))
	b.add_theme_stylebox_override("hover", _sb(hov, Color(1.0, 0.96, 0.72), 2, 8, 10, 5))
	b.add_theme_stylebox_override("pressed", _sb(bg.darkened(0.22), Color(1.0, 0.96, 0.72), 2, 8, 10, 5))
	b.add_theme_stylebox_override("focus", _sb(hov, Color(1.0, 0.96, 0.72), 2, 8, 10, 5))
	b.pressed.connect(func() -> void: AudioEngine.play("ui_click", 1.0, 0.72))
	return b


# =============================================================================
# 1. LIVE GAMEPLAY HUD (TOP 66px BAR + BOTTOM 50px INSPECTOR BAR)
# =============================================================================
func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# --- TOP BAR ---
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0; top_bar.anchor_right = 1.0
	top_bar.offset_left = 8; top_bar.offset_right = -8
	top_bar.offset_top = 6; top_bar.offset_bottom = 68
	top_bar.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.09, 0.15, 0.94), Color(0.36, 0.78, 0.96, 0.85), 2, 8, 12, 6))
	_hud_root.add_child(top_bar)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	top_bar.add_child(th)

	# Score & Target Gauge
	var sc_vb := VBoxContainer.new()
	sc_vb.custom_minimum_size = Vector2(248, 0)
	sc_vb.add_theme_constant_override("separation", 4)
	th.add_child(sc_vb)

	_score_lbl = Label.new()
	_lbl(_score_lbl, 15, Color(1.0, 0.90, 0.42), 3)
	sc_vb.add_child(_score_lbl)

	var sc_wrap := Control.new()
	sc_wrap.custom_minimum_size = Vector2(240, 12)
	sc_vb.add_child(sc_wrap)
	var sc_bg := ColorRect.new()
	sc_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	sc_bg.color = Color(0.12, 0.16, 0.24)
	sc_wrap.add_child(sc_bg)
	_score_bar_fill = ColorRect.new()
	_score_bar_fill.anchor_left = 0.0; _score_bar_fill.anchor_top = 0.0; _score_bar_fill.anchor_bottom = 1.0; _score_bar_fill.anchor_right = 0.0
	_score_bar_fill.color = Color(1.0, 0.82, 0.26)
	sc_wrap.add_child(_score_bar_fill)

	# Timer / Mode pill
	_timer_lbl = Label.new()
	_timer_lbl.custom_minimum_size = Vector2(138, 0)
	_timer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_timer_lbl, 16, Color(0.92, 0.96, 1.0), 3)
	th.add_child(_timer_lbl)

	# Limited Boards Stock Pill
	_boards_lbl = Label.new()
	_boards_lbl.custom_minimum_size = Vector2(142, 0)
	_boards_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_boards_lbl, 15, Color(0.46, 0.96, 0.72), 3)
	th.add_child(_boards_lbl)

	# Upgrade Point-Milestone Bar
	var up_vb := VBoxContainer.new()
	up_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_vb.add_theme_constant_override("separation", 4)
	th.add_child(up_vb)

	_upg_lbl = Label.new()
	_lbl(_upg_lbl, 13, Color(0.56, 0.94, 1.0), 3)
	up_vb.add_child(_upg_lbl)

	var up_wrap := Control.new()
	up_wrap.custom_minimum_size = Vector2(170, 12)
	up_vb.add_child(up_wrap)
	var up_bg := ColorRect.new()
	up_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	up_bg.color = Color(0.12, 0.16, 0.24)
	up_wrap.add_child(up_bg)
	_upg_bar_fill = ColorRect.new()
	_upg_bar_fill.anchor_left = 0.0; _upg_bar_fill.anchor_top = 0.0; _upg_bar_fill.anchor_bottom = 1.0; _upg_bar_fill.anchor_right = 0.0
	_upg_bar_fill.color = Color(0.36, 0.92, 1.0)
	up_wrap.add_child(_upg_bar_fill)

	# Speed & Menu Controls
	var spd_h := HBoxContainer.new()
	spd_h.add_theme_constant_override("separation", 5)
	th.add_child(spd_h)

	_btn_plan_pause = _btn("⏸", "dark", Vector2(40, 36), 14)
	_btn_plan_pause.tooltip_text = "Pause / Plan (Space)"
	_btn_plan_pause.pressed.connect(func() -> void: plan_pause_toggled.emit())
	spd_h.add_child(_btn_plan_pause)

	_btn_spd1 = _btn("1×", "blue", Vector2(40, 36), 13)
	_btn_spd1.pressed.connect(func() -> void: speed_selected.emit(1.0))
	spd_h.add_child(_btn_spd1)

	_btn_spd2 = _btn("2×", "dark", Vector2(40, 36), 13)
	_btn_spd2.pressed.connect(func() -> void: speed_selected.emit(2.0))
	spd_h.add_child(_btn_spd2)

	_btn_spd3 = _btn("3×", "dark", Vector2(40, 36), 13)
	_btn_spd3.pressed.connect(func() -> void: speed_selected.emit(3.0))
	spd_h.add_child(_btn_spd3)

	_btn_finish_inf = _btn("END ∞", "neon", Vector2(72, 36), 12)
	_btn_finish_inf.visible = false
	_btn_finish_inf.pressed.connect(func() -> void: finish_infinity_requested.emit())
	spd_h.add_child(_btn_finish_inf)

	var b_menu: Button = _btn("MENU", "dark", Vector2(72, 36), 12)
	b_menu.pressed.connect(func() -> void: pause_menu_requested.emit())
	spd_h.add_child(b_menu)

	# --- FLOATING EVENT BANNER ---
	_banner_lbl = Label.new()
	_banner_lbl.anchor_left = 0.5; _banner_lbl.anchor_right = 0.5
	_banner_lbl.offset_left = -460; _banner_lbl.offset_right = 460
	_banner_lbl.offset_top = 78; _banner_lbl.offset_bottom = 112
	_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl(_banner_lbl, 17, Color(1.0, 0.90, 0.36), 4)
	_hud_root.add_child(_banner_lbl)

	# --- BOTTOM BAR (LIVE TRAFFIC STATS + SELECTED BOARD UPGRADE INSPECTOR) ---
	var bot_bar := PanelContainer.new()
	bot_bar.anchor_left = 0.0; bot_bar.anchor_right = 1.0
	bot_bar.anchor_top = 1.0; bot_bar.anchor_bottom = 1.0
	bot_bar.offset_left = 8; bot_bar.offset_right = -8
	bot_bar.offset_top = -54; bot_bar.offset_bottom = -6
	bot_bar.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.09, 0.15, 0.94), Color(0.45, 0.58, 0.78, 0.80), 2, 8, 12, 4))
	_hud_root.add_child(bot_bar)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 14)
	bot_bar.add_child(bh)

	_stats_lbl = Label.new()
	_stats_lbl.custom_minimum_size = Vector2(345, 0)
	_lbl(_stats_lbl, 13, Color(0.84, 0.92, 1.0), 2)
	bh.add_child(_stats_lbl)

	_tip_lbl = Label.new()
	_tip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tip_lbl.text = "Click roadside lots or rooftops to place Boards · Click a placed Board to Upgrade [U] or Relocate · Space: Pause"
	_lbl(_tip_lbl, 13, Color(0.92, 0.88, 0.72), 2)
	bh.add_child(_tip_lbl)

	_insp_box = HBoxContainer.new()
	_insp_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_box.alignment = BoxContainer.ALIGNMENT_END
	_insp_box.add_theme_constant_override("separation", 8)
	_insp_box.visible = false
	bh.add_child(_insp_box)

	_insp_info_lbl = Label.new()
	_insp_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl(_insp_info_lbl, 13, Color(1.0, 0.95, 0.84), 2)
	_insp_box.add_child(_insp_info_lbl)

	_insp_upg_btn = _btn("⚡ UPGRADE (U)", "gold", Vector2(205, 34), 13)
	_insp_upg_btn.pressed.connect(func() -> void: upgrade_board_requested.emit())
	_insp_box.add_child(_insp_upg_btn)

	_insp_move_btn = _btn("⇄ MOVE", "blue", Vector2(96, 34), 13)
	_insp_move_btn.pressed.connect(func() -> void: relocate_board_requested.emit())
	_insp_box.add_child(_insp_move_btn)

	var b_x: Button = _btn("✕", "dark", Vector2(36, 34), 13)
	b_x.pressed.connect(func() -> void: deselect_board_requested.emit())
	_insp_box.add_child(b_x)


func update_hud(st: Dictionary) -> void:
	var sc: int = int(st["score"])
	var tgt: int = int(st["target_points"])
	var is_inf: bool = bool(st["is_infinity"])
	if is_inf:
		_score_lbl.text = "SCORE: %d  (∞)" % sc
		_score_bar_fill.anchor_right = 1.0
		_score_bar_fill.color = Color(0.42, 0.94, 1.0)
	else:
		_score_lbl.text = "SCORE: %d / %d" % [sc, tgt]
		_score_bar_fill.anchor_right = clampf(float(sc) / float(maxi(1, tgt)), 0.0, 1.0)
		_score_bar_fill.color = Color(0.36, 0.96, 0.64) if sc >= tgt else Color(1.0, 0.82, 0.26)

	var t_val: float = float(st["elapsed_time"]) if is_inf else float(st["time_left"])
	var mins: int = int(t_val) / 60
	var secs: int = int(t_val) % 60
	var rush: bool = bool(st["rush_active"])
	if rush:
		_timer_lbl.text = "🚦 RUSH %02d:%02d" % [mins, secs]
		_lbl(_timer_lbl, 16, Color(1.0, 0.82, 0.26), 3)
	else:
		_timer_lbl.text = ("∞ %02d:%02d" if is_inf else "⏱ %02d:%02d") % [mins, secs]
		_lbl(_timer_lbl, 16, Color(1.0, 0.42, 0.42) if (not is_inf and t_val <= 15.0) else Color(0.92, 0.96, 1.0), 3)

	var used: int = int(st["boards_used"])
	var max_b: int = int(st["max_boards"])
	_boards_lbl.text = "BOARDS: %d / %d" % [used, max_b]
	_lbl(_boards_lbl, 15, Color(0.46, 0.96, 0.72) if used < max_b else Color(0.95, 0.82, 0.56), 3)

	var chg: int = int(st["upgrade_charges"])
	var prev_m: int = int(st["prev_milestone"])
	var next_m: int = int(st["next_milestone"])
	var frac: float = clampf(float(sc - prev_m) / float(maxi(1, next_m - prev_m)), 0.0, 1.0)
	_upg_bar_fill.anchor_right = 1.0 if chg > 0 else frac
	if chg > 0:
		_upg_lbl.text = "⚡ %d UPGRADE%s READY! (Click any Board)" % [chg, "S" if chg > 1 else ""]
		_lbl(_upg_lbl, 13, Color(1.0, 0.90, 0.30), 3)
		_upg_bar_fill.color = Color(1.0, 0.86, 0.26)
	else:
		_upg_lbl.text = "NEXT UPGRADE AT %d PTS (%d left)" % [next_m, maxi(0, next_m - sc)]
		_lbl(_upg_lbl, 13, Color(0.58, 0.92, 1.0), 3)
		_upg_bar_fill.color = Color(0.36, 0.90, 1.0)

	_stats_lbl.text = "🚗 CARS: %d   ·   🚶 PEOPLE: %d   ·   🏙 BLDGS: %d" % [
		int(st["car_impressions"]),
		int(st["person_impressions"]),
		int(st["buildings_count"]),
	]

	_btn_finish_inf.visible = is_inf
	var spd: float = float(st["sim_speed"])
	var p_plan: bool = bool(st["plan_paused"])
	_btn_plan_pause.text = "▶" if p_plan else "⏸"
	_btn_spd1.modulate = Color(1.0, 0.94, 0.58) if (not p_plan and spd < 1.5) else Color(0.76, 0.82, 0.90)
	_btn_spd2.modulate = Color(1.0, 0.94, 0.58) if (not p_plan and spd >= 1.5 and spd < 2.5) else Color(0.76, 0.82, 0.90)
	_btn_spd3.modulate = Color(1.0, 0.94, 0.58) if (not p_plan and spd >= 2.5) else Color(0.76, 0.82, 0.90)


func show_board_inspector(info: Dictionary) -> void:
	_tip_lbl.visible = false
	_insp_box.visible = true
	_insp_info_lbl.text = "TIER %d: %s (%sx)  ·  %d views (%d pts)" % [
		int(info["tier"]),
		String(info["name"]),
		str(info["mult"]),
		int(info["impressions"]),
		int(info["points_earned"]),
	]
	if bool(info["is_max"]):
		_insp_upg_btn.text = "★ MAX HOLO-TOWER"
		_insp_upg_btn.disabled = true
	elif bool(info["can_upgrade"]):
		_insp_upg_btn.text = "⚡ UPGRADE → T%d (%sx) [U]" % [int(info["tier"]) + 1, str(info["next_mult"])]
		_insp_upg_btn.disabled = false
	else:
		_insp_upg_btn.text = "NEED %d PTS TO UPGRADE" % int(info["next_milestone"])
		_insp_upg_btn.disabled = true
	var rcd: float = float(info["relocate_cd"])
	_insp_move_btn.text = "⇄ MOVE" if rcd <= 0.0 else "MOVE (%ds)" % int(ceil(rcd))
	_insp_move_btn.disabled = rcd > 0.0


func hide_board_inspector() -> void:
	_insp_box.visible = false
	_tip_lbl.visible = true


func show_banner(text: String, col: Color) -> void:
	_banner_lbl.text = text
	_lbl(_banner_lbl, 17, col, 4)
	_banner_lbl.modulate.a = 1.0
	_banner_t = 3.2


# =============================================================================
# 2. TITLE SCREEN
# =============================================================================
func _build_title_screen() -> void:
	_title_root = ColorRect.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.color = Color(0.03, 0.05, 0.11, 0.68)
	add_child(_title_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.09, 0.16, 0.94), Color(1.0, 0.82, 0.32), 3, 14, 28, 22))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var eye := Label.new()
	eye.text = "✦  MEGA ADVERTISER CITY BUILDER  ✦"
	eye.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(eye, 15, Color(0.44, 0.94, 1.0), 3)
	vb.add_child(eye)

	var title := Label.new()
	title.text = "ADVERTISEMENT BOARDS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(title, 42, Color(1.0, 0.86, 0.34), 5)
	vb.add_child(title)

	var desc := Label.new()
	desc.text = "Place limited Advertisement Boards around a randomly generated, constantly growing city!\nScore points from every Car & Pedestrian passing your signs — hit point milestones to upgrade into Mega Holo-Towers!"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(desc, 14, Color(0.90, 0.94, 1.0), 3)
	vb.add_child(desc)

	# 4-Tier Billboard Upgrade Evolution Preview Strip!
	var tier_row := HBoxContainer.new()
	tier_row.alignment = BoxContainer.ALIGNMENT_CENTER
	tier_row.add_theme_constant_override("separation", 12)
	vb.add_child(tier_row)

	for ti in CityData.BOARD_TIERS:
		var tp := PanelContainer.new()
		tp.custom_minimum_size = Vector2(166, 0)
		tp.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.12, 0.22, 0.92), ti["col"], 2, 8, 8, 8))
		tier_row.add_child(tp)
		var tvb := VBoxContainer.new()
		tvb.alignment = BoxContainer.ALIGNMENT_CENTER
		tvb.add_theme_constant_override("separation", 3)
		tp.add_child(tvb)

		var img := TextureRect.new()
		img.texture = TextureLoader.tex(String(ti["sprite"]))
		img.custom_minimum_size = Vector2(58, 58)
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tvb.add_child(img)

		var tl1 := Label.new()
		tl1.text = "T%d · %s" % [int(ti["tier"]), String(ti["name"])]
		tl1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl(tl1, 11, ti["col"], 2)
		tvb.add_child(tl1)

		var tl2 := Label.new()
		tl2.text = "%sx PTS" % str(ti["mult"])
		tl2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl(tl2, 13, Color(1.0, 0.96, 0.88), 2)
		tvb.add_child(tl2)

	_title_inf_lbl = Label.new()
	_title_inf_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_title_inf_lbl, 14, Color(0.60, 0.94, 1.0), 3)
	vb.add_child(_title_inf_lbl)

	var row1 := HBoxContainer.new()
	row1.alignment = BoxContainer.ALIGNMENT_CENTER
	row1.add_theme_constant_override("separation", 14)
	vb.add_child(row1)

	var b_camp: Button = _btn("▶  CAMPAIGN LEVELS (6 CITIES)", "gold", Vector2(290, 50), 16)
	b_camp.pressed.connect(func() -> void: open_levels_requested.emit())
	row1.add_child(b_camp)

	var b_inf: Button = _btn("∞  INFINITY MEGA-CITY MODE", "neon", Vector2(280, 50), 16)
	b_inf.pressed.connect(func() -> void: start_infinity_requested.emit())
	row1.add_child(b_inf)

	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	vb.add_child(row2)

	_title_mute_btn = _btn("AUDIO: ON (M)", "dark", Vector2(180, 38), 14)
	_title_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	row2.add_child(_title_mute_btn)

	var b_fs: Button = _btn("FULLSCREEN (F11)", "dark", Vector2(180, 38), 14)
	b_fs.pressed.connect(func() -> void: fullscreen_toggled.emit())
	row2.add_child(b_fs)


# =============================================================================
# 3. 6-LEVEL CAMPAIGN SELECT SCREEN
# =============================================================================
func _build_levels_screen() -> void:
	_levels_root = ColorRect.new()
	_levels_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_levels_root.color = Color(0.03, 0.05, 0.11, 0.84)
	_levels_root.visible = false
	add_child(_levels_root)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 42)
	m.add_theme_constant_override("margin_right", 42)
	m.add_theme_constant_override("margin_top", 24)
	m.add_theme_constant_override("margin_bottom", 24)
	_levels_root.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	m.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var b_bk: Button = _btn("← TITLE", "dark", Vector2(130, 42), 14)
	b_bk.pressed.connect(func() -> void: back_to_title_requested.emit())
	hdr.add_child(b_bk)

	var tl := Label.new()
	tl.text = "SELECT CITY CAMPAIGN LEVEL"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(tl, 28, Color(1.0, 0.88, 0.38), 4)
	hdr.add_child(tl)

	var b_inf: Button = _btn("∞ INFINITY MODE", "neon", Vector2(190, 42), 14)
	b_inf.pressed.connect(func() -> void: start_infinity_requested.emit())
	hdr.add_child(b_inf)

	_levels_grid = GridContainer.new()
	_levels_grid.columns = 3
	_levels_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_levels_grid.add_theme_constant_override("h_separation", 16)
	_levels_grid.add_theme_constant_override("v_separation", 16)
	vb.add_child(_levels_grid)


func _rebuild_levels_grid() -> void:
	for ch in _levels_grid.get_children():
		ch.queue_free()
	for i in range(CityData.LEVELS.size()):
		var lv: Dictionary = CityData.LEVELS[i]
		var unlocked: bool = CityData.is_level_unlocked(i)
		var rec: Dictionary = CityData.get_level_record(i)
		var stars: int = int(rec.get("stars", 0))
		var best: int = int(rec.get("best_score", 0))
		var acc: Color = lv["accent"]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.10, 0.18, 0.95), acc if unlocked else Color(0.28, 0.34, 0.44), 2, 12, 16, 12))
		_levels_grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var tr := HBoxContainer.new()
		cvb.add_child(tr)

		var tag := Label.new()
		var theme_txt: String = String(lv["theme"]).to_upper()
		if bool(lv["has_river"]):
			theme_txt += " · RIVER"
		tag.text = "LEVEL %d · %s" % [i + 1, theme_txt]
		tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lbl(tag, 12, acc if unlocked else Color(0.56, 0.62, 0.72), 2)
		tr.add_child(tag)

		var st_s: String = ""
		for s in range(3):
			st_s += "★" if s < stars else "☆"
		var stl := Label.new()
		stl.text = st_s if unlocked else "🔒 LOCKED"
		_lbl(stl, 16 if unlocked else 13, Color(1.0, 0.86, 0.30) if stars > 0 else Color(0.58, 0.66, 0.76), 2)
		tr.add_child(stl)

		var nm := Label.new()
		nm.text = String(lv["name"])
		_lbl(nm, 20, Color(1.0, 0.98, 0.94), 3)
		cvb.add_child(nm)

		var dl := Label.new()
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		dl.text = String(lv["desc"])
		_lbl(dl, 12, Color(0.84, 0.90, 0.98), 2)
		cvb.add_child(dl)

		var meta := Label.new()
		meta.text = "Goal: %d pts  ·  %ds  ·  %d Boards" % [int(lv["target_points"]), int(float(lv["time_limit"])), int(lv["start_boards"])]
		if best > 0:
			meta.text += "\nBest Score: %d pts" % best
		_lbl(meta, 12, Color(0.95, 0.90, 0.68), 2)
		cvb.add_child(meta)

		var idx_c: int = i
		var b_go: Button = _btn("▶ PLAY LEVEL %d" % (i + 1) if unlocked else "🔒 BEAT LEVEL %d FIRST" % i, "gold" if unlocked else "dark", Vector2(0, 40), 14)
		b_go.disabled = not unlocked
		b_go.pressed.connect(func() -> void: start_level_requested.emit(idx_c))
		cvb.add_child(b_go)


# =============================================================================
# 4. PAUSE & END-OF-RUN SUMMARY MODALS
# =============================================================================
func _build_pause_modal() -> void:
	_pause_root = ColorRect.new()
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.color = Color(0.02, 0.04, 0.09, 0.76)
	_pause_root.visible = false
	add_child(_pause_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(340, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.10, 0.18, 0.96), Color(0.42, 0.88, 1.0), 3, 12, 22, 18))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "CITY PAUSED"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(hdr, 24, Color(1.0, 0.88, 0.38), 4)
	vb.add_child(hdr)

	var b_res: Button = _btn("RESUME (ESC)", "gold", Vector2(260, 42), 15)
	b_res.pressed.connect(func() -> void: resume_requested.emit())
	vb.add_child(b_res)

	var b_rst: Button = _btn("NEW RANDOM CITY (R)", "blue", Vector2(260, 42), 14)
	b_rst.pressed.connect(func() -> void: restart_requested.emit())
	vb.add_child(b_rst)

	var b_lv: Button = _btn("CAMPAIGN LEVELS", "dark", Vector2(260, 40), 14)
	b_lv.pressed.connect(func() -> void: open_levels_requested.emit())
	vb.add_child(b_lv)

	_pause_mute_btn = _btn("AUDIO: ON (M)", "dark", Vector2(260, 40), 14)
	_pause_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	vb.add_child(_pause_mute_btn)

	var b_fs: Button = _btn("FULLSCREEN (F11)", "dark", Vector2(260, 40), 14)
	b_fs.pressed.connect(func() -> void: fullscreen_toggled.emit())
	vb.add_child(b_fs)


func _build_end_modal() -> void:
	_end_root = ColorRect.new()
	_end_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_root.color = Color(0.02, 0.04, 0.10, 0.84)
	_end_root.visible = false
	add_child(_end_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.06, 0.10, 0.18, 0.96), Color(1.0, 0.84, 0.36), 3, 14, 24, 18))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_end_title_lbl = Label.new()
	_end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_end_title_lbl, 28, Color(1.0, 0.88, 0.36), 4)
	vb.add_child(_end_title_lbl)

	_end_stars_lbl = Label.new()
	_end_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_end_stars_lbl, 34, Color(1.0, 0.86, 0.28), 4)
	vb.add_child(_end_stars_lbl)

	var st_p := PanelContainer.new()
	st_p.add_theme_stylebox_override("panel", _sb(Color(0.09, 0.14, 0.24, 0.92), Color(0.40, 0.62, 0.82), 1, 8, 14, 10))
	vb.add_child(st_p)

	_end_stats_lbl = Label.new()
	_end_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_end_stats_lbl, 15, Color(0.92, 0.96, 1.0), 2)
	st_p.add_child(_end_stats_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 10)
	vb.add_child(bh)

	_end_next_btn = _btn("NEXT CITY ▶", "gold", Vector2(160, 44), 15)
	_end_next_btn.pressed.connect(func() -> void: next_level_requested.emit())
	bh.add_child(_end_next_btn)

	var b_rep: Button = _btn("↻ PLAY AGAIN", "blue", Vector2(150, 44), 14)
	b_rep.pressed.connect(func() -> void: restart_requested.emit())
	bh.add_child(b_rep)

	var b_lv: Button = _btn("LEVELS", "dark", Vector2(120, 44), 14)
	b_lv.pressed.connect(func() -> void: open_levels_requested.emit())
	bh.add_child(b_lv)


# =============================================================================
# PUBLIC SCREEN STATE HELPERS
# =============================================================================
func _hide_all() -> void:
	_hud_root.visible = false
	_title_root.visible = false
	_levels_root.visible = false
	_pause_root.visible = false
	_end_root.visible = false


func show_title() -> void:
	_hide_all()
	_title_inf_lbl.text = "INFINITY HIGH SCORE: %d PTS   ·   LIFETIME AD POINTS: %d" % [
		CityData.infinity_best_score,
		CityData.total_lifetime_points,
	]
	_title_root.visible = true


func show_levels() -> void:
	_hide_all()
	_rebuild_levels_grid()
	_levels_root.visible = true


func show_playing() -> void:
	_hide_all()
	hide_board_inspector()
	_hud_root.visible = true


func show_pause(muted: bool) -> void:
	_pause_root.visible = true
	update_mute_buttons(muted)


func hide_pause() -> void:
	_pause_root.visible = false


func update_mute_buttons(muted: bool) -> void:
	var t: String = "AUDIO: MUTED (M)" if muted else "AUDIO: ON (M)"
	if _title_mute_btn != null:
		_title_mute_btn.text = t
	if _pause_mute_btn != null:
		_pause_mute_btn.text = t


func show_end_summary(victory: bool, stars: int, summary: Dictionary) -> void:
	_hide_all()
	_end_root.visible = true
	var is_inf: bool = bool(summary["is_infinity"])
	if is_inf:
		_end_title_lbl.text = "∞ INFINITY MEGA-CITY RECORD!"
		_lbl(_end_title_lbl, 26, Color(0.45, 0.95, 1.0), 4)
		_end_stars_lbl.text = "HIGH SCORE: %d PTS" % CityData.infinity_best_score
		_end_next_btn.visible = false
	elif victory:
		_end_title_lbl.text = "🏙 %s CONQUERED!" % String(summary["level_name"]).to_upper()
		_lbl(_end_title_lbl, 26, Color(1.0, 0.88, 0.34), 4)
		var st_s: String = ""
		for s in range(3):
			st_s += "★ " if s < stars else "☆ "
		_end_stars_lbl.text = st_s.strip_edges()
		_end_next_btn.visible = (int(summary["level_id"]) + 1 < CityData.LEVELS.size())
	else:
		_end_title_lbl.text = "TIME'S UP — GOAL MISSED!"
		_lbl(_end_title_lbl, 26, Color(1.0, 0.45, 0.45), 4)
		_end_stars_lbl.text = "%d / %d PTS" % [int(summary["score"]), int(summary["target_points"])]
		_end_next_btn.visible = false

	var el: float = float(summary["elapsed_time"])
	_end_stats_lbl.text = "FINAL SCORE: %d PTS   ·   TIME: %02d:%02d\n🚗 CAR IMPRESSIONS: %d   ·   🚶 PEDESTRIAN IMPRESSIONS: %d\n⚡ BOARD UPGRADES: %d   ·   🏙 CITY BUILDINGS GROWN: %d" % [
		int(summary["score"]),
		int(el) / 60,
		int(el) % 60,
		int(summary["car_impressions"]),
		int(summary["person_impressions"]),
		int(summary["upgrades_done"]),
		int(summary["buildings_grown"]),
	]
