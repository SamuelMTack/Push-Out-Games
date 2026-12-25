class_name UiScreens
extends CanvasLayer
## Complete Anime Ocean UI Suite for "Sea Babes Gravity Catcher" (Isekai Fisher):
## - Live Dive HUD (Depth bar, Anime Speedometer, Hearts, Combo, Pearls, Score)
## - Vibrant Title Screen with Gallery progress & unlocked Sea Babe showcase
## - 6-Stage Level Select with Best Rank / Best Speed cards
## - 8-Card Collectible Sea Babes Gallery Grid + Full-Screen CG Viewer (with Hide UI toggle!)
## - Celebratory Catch Victory Reveal Modal (with instant CG preview!) & Retry/Pause Modals

signal open_levels_requested
signal open_gallery_requested
signal back_to_title_requested
signal start_level_requested(level_idx: int)
signal retry_level_requested
signal next_level_requested
signal resume_requested
signal mute_toggled
signal fullscreen_toggled
signal view_gallery_item_requested(gallery_id: String)

# Live Dive HUD
var _hud_root: Control
var _hud_stage_lbl: Label
var _hud_hearts_lbl: Label
var _hud_score_lbl: Label
var _hud_depth_fill: ColorRect
var _hud_depth_lbl: Label
var _hud_speed_lbl: Label
var _hud_speed_fill: ColorRect
var _hud_speed_status: Label
var _hud_combo_lbl: Label
var _hud_callout_lbl: Label
var _callout_t: float = 0.0

# Screens
var _title_root: Control
var _title_progress_lbl: Label
var _title_mute_btn: Button
var _title_preview_row: HBoxContainer

var _levels_root: Control
var _levels_grid: GridContainer
var _levels_gal_btn: Button

var _gallery_root: Control
var _gallery_grid: GridContainer
var _gallery_count_lbl: Label
var _gallery_bar_fill: ColorRect

var _viewer_root: Control
var _viewer_img: TextureRect
var _viewer_ui_chrome: Control
var _viewer_rarity_lbl: Label
var _viewer_name_lbl: Label
var _viewer_meta_lbl: Label
var _viewer_quote_lbl: Label
var _viewer_hide_hint: Label
var _viewer_ids: Array[String] = []
var _viewer_idx: int = 0
var _viewer_chrome_hidden: bool = false

var _result_root: Control
var _res_banner_lbl: Label
var _res_rank_lbl: Label
var _res_img: TextureRect
var _res_name_lbl: Label
var _res_quote_lbl: Label
var _res_stats_lbl: Label
var _res_bonus_lbl: Label
var _res_next_btn: Button
var _res_view_cg_btn: Button
var _last_caught_gid: String = "babe_01"

var _fail_root: Control
var _fail_reason_lbl: Label
var _fail_stats_lbl: Label

var _pause_root: Control
var _pause_mute_btn: Button


func _ready() -> void:
	layer = 10
	_build_dive_hud()
	_build_title_screen()
	_build_levels_screen()
	_build_gallery_screen()
	_build_cg_viewer()
	_build_result_modal()
	_build_fail_modal()
	_build_pause_modal()
	show_title()


func _process(delta: float) -> void:
	if _callout_t > 0.0:
		_callout_t -= delta
		if _callout_t < 0.55:
			_hud_callout_lbl.modulate.a = clampf(_callout_t / 0.55, 0.0, 1.0)
		if _callout_t <= 0.0:
			_hud_callout_lbl.text = ""


# =============================================================================
# STYLING HELPERS (VIBRANT ANIME OCEAN SAPPHIRE, CORAL & GOLD THEME)
# =============================================================================
func _panel_sb(bg: Color, border: Color, bw: int = 2, rad: int = 10, pad_x: int = 14, pad_y: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = bw
	sb.corner_radius_top_left = rad
	sb.corner_radius_top_right = rad
	sb.corner_radius_bottom_left = rad
	sb.corner_radius_bottom_right = rad
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


func _style_lbl(lbl: Label, sz: int, col: Color, outline: int = 4) -> void:
	lbl.add_theme_font_size_override("font_size", sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.12, 0.94))
	lbl.add_theme_constant_override("outline_size", outline)


func _make_btn(text: String, style_kind: String = "blue", min_sz: Vector2 = Vector2(230, 44)) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = min_sz
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))

	var bg := Color(0.08, 0.24, 0.44, 0.94)
	var hov := Color(0.14, 0.36, 0.62, 0.98)
	var brd := Color(0.45, 0.88, 1.0)
	if style_kind == "gold":
		bg = Color(0.84, 0.46, 0.14, 0.96)
		hov = Color(0.96, 0.58, 0.18, 1.0)
		brd = Color(1.0, 0.90, 0.48)
	elif style_kind == "pink":
		bg = Color(0.76, 0.22, 0.48, 0.96)
		hov = Color(0.92, 0.30, 0.58, 1.0)
		brd = Color(1.0, 0.78, 0.88)
	elif style_kind == "dark":
		bg = Color(0.07, 0.10, 0.18, 0.92)
		hov = Color(0.14, 0.20, 0.32, 0.96)
		brd = Color(0.55, 0.72, 0.88)

	btn.add_theme_stylebox_override("normal", _panel_sb(bg, brd, 2, 10, 14, 8))
	btn.add_theme_stylebox_override("hover", _panel_sb(hov, Color(1.0, 0.96, 0.72), 2, 10, 14, 8))
	btn.add_theme_stylebox_override("pressed", _panel_sb(bg.darkened(0.22), Color(1.0, 0.96, 0.72), 2, 10, 14, 8))
	btn.add_theme_stylebox_override("focus", _panel_sb(hov, Color(1.0, 0.96, 0.72), 2, 10, 14, 8))
	btn.pressed.connect(func() -> void: AudioEngine.play("ui_click", 1.0, 0.72))
	return btn


# =============================================================================
# 1. LIVE DIVE HUD
# =============================================================================
func _build_dive_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# Top-Left: Stage, Hearts, Pearls & Score
	var tl := PanelContainer.new()
	tl.position = Vector2(16, 12)
	tl.custom_minimum_size = Vector2(276, 0)
	tl.add_theme_stylebox_override("panel", _panel_sb(Color(0.03, 0.10, 0.22, 0.82), Color(0.45, 0.88, 1.0, 0.85), 2, 10, 12, 8))
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(tl)

	var tl_vb := VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 3)
	tl.add_child(tl_vb)

	_hud_stage_lbl = Label.new()
	_style_lbl(_hud_stage_lbl, 14, Color(1.0, 0.90, 0.46), 3)
	tl_vb.add_child(_hud_stage_lbl)

	_hud_hearts_lbl = Label.new()
	_style_lbl(_hud_hearts_lbl, 17, Color(1.0, 0.42, 0.64), 3)
	tl_vb.add_child(_hud_hearts_lbl)

	_hud_score_lbl = Label.new()
	_style_lbl(_hud_score_lbl, 13, Color(0.86, 0.96, 1.0), 3)
	tl_vb.add_child(_hud_score_lbl)

	# Top-Center: Depth Progress Bar
	var tc := PanelContainer.new()
	tc.anchor_left = 0.5; tc.anchor_right = 0.5
	tc.offset_left = -210; tc.offset_right = 210
	tc.offset_top = 12; tc.offset_bottom = 66
	tc.add_theme_stylebox_override("panel", _panel_sb(Color(0.03, 0.10, 0.22, 0.82), Color(1.0, 0.84, 0.42, 0.85), 2, 10, 12, 6))
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(tc)

	var tc_vb := VBoxContainer.new()
	tc_vb.add_theme_constant_override("separation", 4)
	tc.add_child(tc_vb)

	_hud_depth_lbl = Label.new()
	_hud_depth_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(_hud_depth_lbl, 13, Color(0.96, 0.98, 1.0), 3)
	tc_vb.add_child(_hud_depth_lbl)

	var d_wrap := Control.new()
	d_wrap.custom_minimum_size = Vector2(380, 14)
	tc_vb.add_child(d_wrap)
	var d_bg := ColorRect.new()
	d_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	d_bg.color = Color(0.05, 0.14, 0.28, 0.95)
	d_wrap.add_child(d_bg)
	_hud_depth_fill = ColorRect.new()
	_hud_depth_fill.anchor_left = 0.0; _hud_depth_fill.anchor_top = 0.0; _hud_depth_fill.anchor_bottom = 1.0; _hud_depth_fill.anchor_right = 0.0
	_hud_depth_fill.color = Color(0.32, 0.92, 1.0)
	d_wrap.add_child(_hud_depth_fill)

	# Top-Right: Anime Velocity Speedometer & Combo
	var tr := PanelContainer.new()
	tr.anchor_left = 1.0; tr.anchor_right = 1.0
	tr.offset_left = -286; tr.offset_right = -16
	tr.offset_top = 12; tr.offset_bottom = 104
	tr.add_theme_stylebox_override("panel", _panel_sb(Color(0.03, 0.10, 0.22, 0.82), Color(1.0, 0.72, 0.34, 0.90), 2, 10, 12, 6))
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(tr)

	var tr_vb := VBoxContainer.new()
	tr_vb.add_theme_constant_override("separation", 3)
	tr.add_child(tr_vb)

	var sp_hb := HBoxContainer.new()
	tr_vb.add_child(sp_hb)

	_hud_speed_lbl = Label.new()
	_hud_speed_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_lbl(_hud_speed_lbl, 20, Color(1.0, 0.92, 0.42), 3)
	sp_hb.add_child(_hud_speed_lbl)

	_hud_combo_lbl = Label.new()
	_style_lbl(_hud_combo_lbl, 15, Color(1.0, 0.52, 0.78), 3)
	sp_hb.add_child(_hud_combo_lbl)

	var s_wrap := Control.new()
	s_wrap.custom_minimum_size = Vector2(236, 14)
	tr_vb.add_child(s_wrap)
	var s_bg := ColorRect.new()
	s_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	s_bg.color = Color(0.08, 0.10, 0.20, 0.95)
	s_wrap.add_child(s_bg)
	_hud_speed_fill = ColorRect.new()
	_hud_speed_fill.anchor_left = 0.0; _hud_speed_fill.anchor_top = 0.0; _hud_speed_fill.anchor_bottom = 1.0; _hud_speed_fill.anchor_right = 0.2
	_hud_speed_fill.color = Color(0.32, 0.94, 1.0)
	s_wrap.add_child(_hud_speed_fill)

	_hud_speed_status = Label.new()
	_style_lbl(_hud_speed_status, 11, Color(0.84, 0.95, 1.0), 2)
	tr_vb.add_child(_hud_speed_status)

	# Floating Callout Banner
	_hud_callout_lbl = Label.new()
	_hud_callout_lbl.anchor_left = 0.5; _hud_callout_lbl.anchor_right = 0.5
	_hud_callout_lbl.anchor_top = 0.14; _hud_callout_lbl.anchor_bottom = 0.14
	_hud_callout_lbl.offset_left = -420; _hud_callout_lbl.offset_right = 420
	_hud_callout_lbl.offset_top = -18; _hud_callout_lbl.offset_bottom = 26
	_hud_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(_hud_callout_lbl, 19, Color(1.0, 0.92, 0.44), 4)
	_hud_root.add_child(_hud_callout_lbl)

	# Bottom Controls Bar
	var b_ctrl := Label.new()
	b_ctrl.anchor_left = 0.5; b_ctrl.anchor_right = 0.5
	b_ctrl.anchor_top = 1.0; b_ctrl.anchor_bottom = 1.0
	b_ctrl.offset_left = -390; b_ctrl.offset_right = 390
	b_ctrl.offset_top = -28; b_ctrl.offset_bottom = -6
	b_ctrl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_ctrl.text = "A / D or Mouse: Steer Net   ·   Hold Space / Click: Streamline Boost Dive   ·   R: Quick Retry   ·   Esc: Pause"
	_style_lbl(b_ctrl, 12, Color(0.90, 0.96, 1.0, 0.90), 3)
	_hud_root.add_child(b_ctrl)


func update_dive_hud(d: Dictionary) -> void:
	_hud_stage_lbl.text = "%s  →  %s" % [String(d["level_name"]), String(d["babe_name"])]
	var hp_n: int = int(d["hp"])
	var max_n: int = int(d["max_hp"])
	var hearts_s: String = ""
	for i in range(max_n):
		hearts_s += "♥ " if i < hp_n else "♡ "
	_hud_hearts_lbl.text = "NET: %s" % hearts_s.strip_edges()
	_hud_score_lbl.text = "PEARLS: %d   ·   SCORE: %d" % [int(d["pearls"]), int(d["score"])]

	var dm: float = float(d["depth_m"])
	var max_dm: float = maxf(1.0, float(d["max_depth_m"]))
	_hud_depth_lbl.text = "DEPTH  %dm / %dm   (TARGET: %s)" % [int(dm), int(max_dm), String(d["babe_name"]).to_upper()]
	_hud_depth_fill.anchor_right = clampf(dm / max_dm, 0.0, 1.0)

	var spd: float = float(d["speed"])
	var tgt: float = float(d["target_speed"])
	var s_spd: float = float(d["s_rank_speed"])
	_hud_speed_lbl.text = "%d KTS" % int(spd)
	_hud_speed_fill.anchor_right = clampf(spd / maxf(1.0, s_spd * 1.12), 0.0, 1.0)

	if spd >= s_spd:
		_hud_speed_fill.color = Color(1.0, 0.84, 0.24)
		_hud_speed_status.text = "★ S-RANK VELOCITY!! (TARGET %d)" % int(tgt)
		_style_lbl(_hud_speed_status, 11, Color(1.0, 0.92, 0.42), 2)
	elif spd >= tgt:
		_hud_speed_fill.color = Color(0.32, 0.96, 0.72)
		_hud_speed_status.text = "CATCH SPEED READY!  S-RANK AT %d KTS" % int(s_spd)
		_style_lbl(_hud_speed_status, 11, Color(0.50, 1.0, 0.80), 2)
	else:
		_hud_speed_fill.color = Color(0.36, 0.84, 1.0)
		_hud_speed_status.text = "BUILD SPEED! TARGET: %d KTS · S-RANK: %d" % [int(tgt), int(s_spd)]
		_style_lbl(_hud_speed_status, 11, Color(0.84, 0.95, 1.0), 2)

	var cmb: int = int(d["combo"])
	_hud_combo_lbl.text = "x%d SURGE!" % cmb if cmb > 0 else ("STREAMLINE!" if bool(d["is_tucking"]) else "")


func show_callout(text: String, col: Color) -> void:
	_hud_callout_lbl.text = text
	_style_lbl(_hud_callout_lbl, 19, col, 4)
	_hud_callout_lbl.modulate.a = 1.0
	_callout_t = 3.0


# =============================================================================
# 2. TITLE SCREEN
# =============================================================================
func _build_title_screen() -> void:
	_title_root = ColorRect.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.color = Color(0.02, 0.08, 0.18, 0.56)
	add_child(_title_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 0)
	card.add_theme_stylebox_override("panel", _panel_sb(Color(0.04, 0.12, 0.26, 0.92), Color(1.0, 0.82, 0.36), 3, 16, 26, 20))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var sub_tag := Label.new()
	sub_tag.text = "✦  ISEKAI FISHER PRESENTS  ✦"
	sub_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(sub_tag, 15, Color(0.52, 0.96, 1.0), 3)
	vb.add_child(sub_tag)

	var main_t := Label.new()
	main_t.text = "SEA BABES GRAVITY CATCHER"
	main_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(main_t, 40, Color(1.0, 0.86, 0.36), 5)
	vb.add_child(main_t)

	var blurb := Label.new()
	blurb.text = "Drop your enchanted Gravity Net · Weave past sea hazards · Ride slipstream rings to blistering speed\nand catch all 6 mythical Anime Sea Babes to unlock 8 collectible Gallery illustrations!"
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(blurb, 14, Color(0.92, 0.96, 1.0), 3)
	vb.add_child(blurb)

	# Mini Gallery Showcase Strip right on the Title Card!
	_title_preview_row = HBoxContainer.new()
	_title_preview_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_preview_row.add_theme_constant_override("separation", 8)
	vb.add_child(_title_preview_row)

	_title_progress_lbl = Label.new()
	_title_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(_title_progress_lbl, 15, Color(1.0, 0.72, 0.88), 3)
	vb.add_child(_title_progress_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	var b_play: Button = _make_btn("▶  SET SAIL · SELECT STAGE", "gold", Vector2(280, 50))
	b_play.pressed.connect(func() -> void: open_levels_requested.emit())
	btn_row.add_child(b_play)

	var b_gal: Button = _make_btn("★  SEA BABES GALLERY", "pink", Vector2(250, 50))
	b_gal.pressed.connect(func() -> void: open_gallery_requested.emit())
	btn_row.add_child(b_gal)

	var util_row := HBoxContainer.new()
	util_row.alignment = BoxContainer.ALIGNMENT_CENTER
	util_row.add_theme_constant_override("separation", 12)
	vb.add_child(util_row)

	_title_mute_btn = _make_btn("AUDIO: ON (M)", "dark", Vector2(180, 38))
	_title_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	util_row.add_child(_title_mute_btn)

	var b_fs: Button = _make_btn("FULLSCREEN (F11)", "dark", Vector2(180, 38))
	b_fs.pressed.connect(func() -> void: fullscreen_toggled.emit())
	util_row.add_child(b_fs)


func _refresh_title_showcase() -> void:
	for ch in _title_preview_row.get_children():
		ch.queue_free()
	for i in range(6):
		var item: Dictionary = GameData.GALLERY_ITEMS[i]
		var unlocked: bool = GameData.is_gallery_unlocked(String(item["id"]))
		var frm := PanelContainer.new()
		frm.custom_minimum_size = Vector2(106, 68)
		var brd: Color = (item["rarity_col"] as Color) if unlocked else Color(0.26, 0.42, 0.58)
		frm.add_theme_stylebox_override("panel", _panel_sb(Color(0.05, 0.14, 0.28, 0.92), brd, 2, 6, 3, 3))
		_title_preview_row.add_child(frm)

		var tr := TextureRect.new()
		tr.texture = TextureLoader.tex(String(item["image"]))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.modulate = Color.WHITE if unlocked else Color(0.08, 0.16, 0.28, 0.85)
		frm.add_child(tr)

	_title_progress_lbl.text = "GALLERY COLLECTION:  %d / %d UNLOCKED   ·   S-RANKS: %d / 6" % [
		GameData.unlocked_gallery_count(),
		GameData.GALLERY_ITEMS.size(),
		GameData.count_s_ranks(),
	]


# =============================================================================
# 3. 6-STAGE OCEAN LEVEL SELECT SCREEN
# =============================================================================
func _build_levels_screen() -> void:
	_levels_root = ColorRect.new()
	_levels_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_levels_root.color = Color(0.02, 0.08, 0.18, 0.84)
	_levels_root.visible = false
	add_child(_levels_root)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_levels_root.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var b_back: Button = _make_btn("← TITLE", "dark", Vector2(140, 42))
	b_back.pressed.connect(func() -> void: back_to_title_requested.emit())
	hdr.add_child(b_back)

	var title_l := Label.new()
	title_l.text = "SELECT OCEAN DEPTH STAGE"
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(title_l, 28, Color(1.0, 0.88, 0.42), 4)
	hdr.add_child(title_l)

	_levels_gal_btn = _make_btn("★ GALLERY (0/8)", "pink", Vector2(200, 42))
	_levels_gal_btn.pressed.connect(func() -> void: open_gallery_requested.emit())
	hdr.add_child(_levels_gal_btn)

	_levels_grid = GridContainer.new()
	_levels_grid.columns = 3
	_levels_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_levels_grid.add_theme_constant_override("h_separation", 18)
	_levels_grid.add_theme_constant_override("v_separation", 16)
	vb.add_child(_levels_grid)


func _rebuild_levels_grid() -> void:
	for ch in _levels_grid.get_children():
		ch.queue_free()
	_levels_gal_btn.text = "★ GALLERY (%d/%d)" % [GameData.unlocked_gallery_count(), GameData.GALLERY_ITEMS.size()]

	for i in range(GameData.LEVELS.size()):
		var lv: Dictionary = GameData.LEVELS[i]
		var babe: Dictionary = GameData.get_gallery_item(String(lv["babe_gallery_id"]))
		var unlocked: bool = GameData.is_level_unlocked(i)
		var caught: bool = GameData.is_gallery_unlocked(String(lv["babe_gallery_id"]))
		var rec: Dictionary = GameData.get_level_record(i)
		var acc: Color = lv["accent_col"]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var brd: Color = acc if unlocked else Color(0.28, 0.36, 0.46)
		card.add_theme_stylebox_override("panel", _panel_sb(Color(0.05, 0.13, 0.26, 0.94), brd, 2, 12, 14, 10))
		_levels_grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var top_r := HBoxContainer.new()
		cvb.add_child(top_r)

		var st_lbl := Label.new()
		st_lbl.text = "STAGE %d · %dm" % [i + 1, int(lv["depth_m"])]
		st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_lbl(st_lbl, 14, acc if unlocked else Color(0.58, 0.66, 0.74), 3)
		top_r.add_child(st_lbl)

		var rk_str: String = String(rec.get("best_rank", ""))
		var rk_lbl := Label.new()
		rk_lbl.text = ("★ RANK %s" % rk_str) if rk_str != "" else ("UNLOCKED" if unlocked else "🔒 LOCKED")
		_style_lbl(rk_lbl, 13, Color(1.0, 0.88, 0.36) if rk_str == "S" else (Color(0.55, 0.96, 0.76) if rk_str != "" else Color(0.75, 0.82, 0.90)), 3)
		top_r.add_child(rk_lbl)

		var nm := Label.new()
		nm.text = String(lv["name"])
		_style_lbl(nm, 18, Color(1.0, 0.98, 0.92), 3)
		cvb.add_child(nm)

		# Sea Babe Thumbnail preview (clear if caught, mysterious silhouette if not yet caught!)
		var pic_wrap := PanelContainer.new()
		pic_wrap.custom_minimum_size = Vector2(0, 108)
		pic_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pic_wrap.add_theme_stylebox_override("panel", _panel_sb(Color(0.03, 0.08, 0.18, 1.0), brd.darkened(0.25), 1, 6, 2, 2))
		cvb.add_child(pic_wrap)

		var pic := TextureRect.new()
		pic.texture = TextureLoader.tex(String(babe["image"]))
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.modulate = Color.WHITE if caught else Color(0.09, 0.18, 0.30, 0.90)
		pic_wrap.add_child(pic)

		var b_cap := Label.new()
		var best_spd: int = int(float(rec.get("best_speed", 0.0)))
		if caught:
			b_cap.text = "Sea Babe: %s (%s) · Best: %d kts" % [String(babe["name"]), String(babe["rarity"]), best_spd]
		else:
			b_cap.text = "Target: %s · Speed Goal: %d+ kts" % [String(babe["name"]), int(lv["target_speed"])]
		_style_lbl(b_cap, 12, Color(0.88, 0.94, 1.0), 2)
		cvb.add_child(b_cap)

		var idx_copy: int = i
		var dive_btn: Button = _make_btn("▶ DIVE FOR %s!" % String(babe["name"]).to_upper() if unlocked else "🔒 CATCH STAGE %d FIRST" % i, "gold" if unlocked else "dark", Vector2(0, 38))
		dive_btn.disabled = not unlocked
		dive_btn.pressed.connect(func() -> void: start_level_requested.emit(idx_copy))
		cvb.add_child(dive_btn)


# =============================================================================
# 4. 8-CARD COLLECTIBLE SEA BABES GALLERY + FULL-SCREEN CG VIEWER
# =============================================================================
func _build_gallery_screen() -> void:
	_gallery_root = ColorRect.new()
	_gallery_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gallery_root.color = Color(0.02, 0.07, 0.16, 0.90)
	_gallery_root.visible = false
	add_child(_gallery_root)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_gallery_root.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	vb.add_child(hdr)

	var b_back: Button = _make_btn("← BACK", "dark", Vector2(130, 42))
	b_back.pressed.connect(func() -> void: back_to_title_requested.emit())
	hdr.add_child(b_back)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title_vb)

	var t_lbl := Label.new()
	t_lbl.text = "★  SEA BABES COLLECTIBLE GALLERY  ★"
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(t_lbl, 26, Color(1.0, 0.82, 0.92), 4)
	title_vb.add_child(t_lbl)

	_gallery_count_lbl = Label.new()
	_gallery_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(_gallery_count_lbl, 13, Color(0.84, 0.95, 1.0), 3)
	title_vb.add_child(_gallery_count_lbl)

	var b_stages: Button = _make_btn("▶ DIVE STAGES", "gold", Vector2(180, 42))
	b_stages.pressed.connect(func() -> void: open_levels_requested.emit())
	hdr.add_child(b_stages)

	# Collection progress bar
	var bar_w := Control.new()
	bar_w.custom_minimum_size = Vector2(0, 10)
	vb.add_child(bar_w)
	var bar_bg := ColorRect.new()
	bar_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bar_bg.color = Color(0.08, 0.16, 0.28)
	bar_w.add_child(bar_bg)
	_gallery_bar_fill = ColorRect.new()
	_gallery_bar_fill.anchor_left = 0.0; _gallery_bar_fill.anchor_top = 0.0; _gallery_bar_fill.anchor_bottom = 1.0; _gallery_bar_fill.anchor_right = 0.0
	_gallery_bar_fill.color = Color(1.0, 0.56, 0.80)
	bar_w.add_child(_gallery_bar_fill)

	_gallery_grid = GridContainer.new()
	_gallery_grid.columns = 4
	_gallery_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gallery_grid.add_theme_constant_override("h_separation", 14)
	_gallery_grid.add_theme_constant_override("v_separation", 14)
	vb.add_child(_gallery_grid)


func _rebuild_gallery_grid() -> void:
	for ch in _gallery_grid.get_children():
		ch.queue_free()
	var cnt: int = GameData.unlocked_gallery_count()
	var tot: int = GameData.GALLERY_ITEMS.size()
	_gallery_count_lbl.text = "UNLOCKED %d / %d ANIME ILLUSTRATIONS  ·  Click any unlocked card for Full-Screen CG Viewer!" % [cnt, tot]
	_gallery_bar_fill.anchor_right = float(cnt) / float(maxi(1, tot))

	for item in GameData.GALLERY_ITEMS:
		var gid: String = String(item["id"])
		var unlocked: bool = GameData.is_gallery_unlocked(gid)
		var r_col: Color = item["rarity_col"]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var brd: Color = r_col if unlocked else Color(0.24, 0.34, 0.48)
		card.add_theme_stylebox_override("panel", _panel_sb(Color(0.05, 0.12, 0.24, 0.95), brd, 2, 10, 10, 8))
		_gallery_grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 5)
		card.add_child(cvb)

		var top_h := HBoxContainer.new()
		cvb.add_child(top_h)

		var r_lbl := Label.new()
		r_lbl.text = String(item["rarity"])
		_style_lbl(r_lbl, 12, r_col if unlocked else Color(0.58, 0.68, 0.78), 2)
		top_h.add_child(r_lbl)

		var nm_l := Label.new()
		nm_l.text = String(item["name"]) if unlocked else "???"
		nm_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_style_lbl(nm_l, 15, Color(1.0, 0.96, 0.90) if unlocked else Color(0.58, 0.68, 0.78), 3)
		top_h.add_child(nm_l)

		var img_wrap := PanelContainer.new()
		img_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		img_wrap.custom_minimum_size = Vector2(0, 138)
		img_wrap.add_theme_stylebox_override("panel", _panel_sb(Color(0.02, 0.06, 0.14, 1.0), brd.darkened(0.3), 1, 6, 2, 2))
		cvb.add_child(img_wrap)

		var tr := TextureRect.new()
		tr.texture = TextureLoader.tex(String(item["image"]))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.modulate = Color.WHITE if unlocked else Color(0.06, 0.12, 0.22, 0.92)
		if unlocked:
			tr.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			tr.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					AudioEngine.play("ui_click", 1.0, 0.72)
					view_gallery_item_requested.emit(gid)
			)
		img_wrap.add_child(tr)

		if not unlocked:
			var lock_l := Label.new()
			lock_l.set_anchors_preset(Control.PRESET_FULL_RECT)
			lock_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lock_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lock_l.text = "🔒 LOCKED"
			_style_lbl(lock_l, 18, Color(0.75, 0.88, 1.0, 0.85), 3)
			img_wrap.add_child(lock_l)

		var sub_l := Label.new()
		sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_l.text = String(item["title"]) if unlocked else String(item["hint"])
		_style_lbl(sub_l, 11, Color(0.88, 0.94, 1.0) if unlocked else Color(0.72, 0.84, 0.96), 2)
		cvb.add_child(sub_l)

		var btn: Button = _make_btn("✦ VIEW FULL CG" if unlocked else "LOCKED", "pink" if unlocked else "dark", Vector2(0, 32))
		btn.disabled = not unlocked
		btn.pressed.connect(func() -> void: view_gallery_item_requested.emit(gid))
		cvb.add_child(btn)


func _build_cg_viewer() -> void:
	_viewer_root = ColorRect.new()
	_viewer_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewer_root.color = Color(0.01, 0.03, 0.08, 0.98)
	_viewer_root.visible = false
	add_child(_viewer_root)

	_viewer_img = TextureRect.new()
	_viewer_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewer_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_viewer_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_viewer_img.gui_input.connect(func(ev: InputEvent) -> void:
		if _viewer_chrome_hidden and ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			toggle_viewer_chrome()
	)
	_viewer_root.add_child(_viewer_img)

	_viewer_ui_chrome = Control.new()
	_viewer_ui_chrome.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewer_ui_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewer_root.add_child(_viewer_ui_chrome)

	# Top bar with Close & Hide UI toggle
	var top_h := HBoxContainer.new()
	top_h.anchor_left = 0.0; top_h.anchor_right = 1.0
	top_h.offset_left = 20; top_h.offset_right = -20
	top_h.offset_top = 14; top_h.offset_bottom = 58
	_viewer_ui_chrome.add_child(top_h)

	var b_close: Button = _make_btn("← GALLERY (ESC)", "dark", Vector2(175, 40))
	b_close.pressed.connect(func() -> void: open_gallery_requested.emit())
	top_h.add_child(b_close)

	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(spc)

	var b_hide: Button = _make_btn("HIDE UI (H)", "blue", Vector2(150, 40))
	b_hide.pressed.connect(toggle_viewer_chrome)
	top_h.add_child(b_hide)

	# Bottom Bio & Navigation Banner
	var bot_p := PanelContainer.new()
	bot_p.anchor_left = 0.04; bot_p.anchor_right = 0.96
	bot_p.anchor_top = 1.0; bot_p.anchor_bottom = 1.0
	bot_p.offset_top = -132; bot_p.offset_bottom = -14
	bot_p.add_theme_stylebox_override("panel", _panel_sb(Color(0.03, 0.09, 0.20, 0.86), Color(1.0, 0.82, 0.44, 0.90), 2, 12, 18, 10))
	_viewer_ui_chrome.add_child(bot_p)

	var bot_h := HBoxContainer.new()
	bot_h.add_theme_constant_override("separation", 16)
	bot_p.add_child(bot_h)

	var b_prev: Button = _make_btn("◀ PREV", "blue", Vector2(115, 48))
	b_prev.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_prev.pressed.connect(func() -> void: step_viewer(-1))
	bot_h.add_child(b_prev)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 3)
	bot_h.add_child(info_vb)

	var nm_h := HBoxContainer.new()
	nm_h.add_theme_constant_override("separation", 12)
	info_vb.add_child(nm_h)

	_viewer_rarity_lbl = Label.new()
	_style_lbl(_viewer_rarity_lbl, 15, Color(1.0, 0.82, 0.36), 3)
	nm_h.add_child(_viewer_rarity_lbl)

	_viewer_name_lbl = Label.new()
	_style_lbl(_viewer_name_lbl, 22, Color(1.0, 0.98, 0.94), 3)
	nm_h.add_child(_viewer_name_lbl)

	_viewer_meta_lbl = Label.new()
	_style_lbl(_viewer_meta_lbl, 13, Color(0.60, 0.92, 1.0), 2)
	info_vb.add_child(_viewer_meta_lbl)

	_viewer_quote_lbl = Label.new()
	_viewer_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_lbl(_viewer_quote_lbl, 14, Color(1.0, 0.90, 0.95), 2)
	info_vb.add_child(_viewer_quote_lbl)

	var b_next: Button = _make_btn("NEXT ▶", "blue", Vector2(115, 48))
	b_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_next.pressed.connect(func() -> void: step_viewer(1))
	bot_h.add_child(b_next)

	_viewer_hide_hint = Label.new()
	_viewer_hide_hint.anchor_left = 1.0; _viewer_hide_hint.anchor_right = 1.0
	_viewer_hide_hint.offset_left = -240; _viewer_hide_hint.offset_right = -16
	_viewer_hide_hint.offset_top = 12; _viewer_hide_hint.offset_bottom = 36
	_viewer_hide_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_viewer_hide_hint.text = "Press [H] to restore UI"
	_style_lbl(_viewer_hide_hint, 13, Color(1.0, 1.0, 1.0, 0.55), 2)
	_viewer_hide_hint.visible = false
	_viewer_root.add_child(_viewer_hide_hint)


func open_cg_viewer(gallery_id: String) -> void:
	_viewer_ids.clear()
	for item in GameData.GALLERY_ITEMS:
		var gid: String = String(item["id"])
		if GameData.is_gallery_unlocked(gid):
			_viewer_ids.append(gid)
	if _viewer_ids.is_empty():
		return
	_viewer_idx = maxi(0, _viewer_ids.find(gallery_id))
	_viewer_chrome_hidden = false
	_viewer_ui_chrome.visible = true
	_viewer_hide_hint.visible = false
	_hide_all_screens()
	_viewer_root.visible = true
	_refresh_viewer_slide()


func step_viewer(delta_idx: int) -> void:
	if _viewer_ids.is_empty():
		return
	_viewer_idx = (_viewer_idx + delta_idx + _viewer_ids.size()) % _viewer_ids.size()
	_refresh_viewer_slide()


func toggle_viewer_chrome() -> void:
	_viewer_chrome_hidden = not _viewer_chrome_hidden
	_viewer_ui_chrome.visible = not _viewer_chrome_hidden
	_viewer_hide_hint.visible = _viewer_chrome_hidden


func _refresh_viewer_slide() -> void:
	var gid: String = _viewer_ids[_viewer_idx]
	var item: Dictionary = GameData.get_gallery_item(gid)
	_viewer_img.texture = TextureLoader.tex(String(item["image"]))
	_viewer_rarity_lbl.text = "[%s]  (%d / %d)" % [String(item["rarity"]), _viewer_idx + 1, _viewer_ids.size()]
	_style_lbl(_viewer_rarity_lbl, 15, item["rarity_col"], 3)
	_viewer_name_lbl.text = "%s — %s" % [String(item["name"]), String(item["title"])]
	_viewer_meta_lbl.text = "%s   ·   %s" % [String(item["species"]), String(item["depth_label"])]
	_viewer_quote_lbl.text = String(item["quote"])


# =============================================================================
# 5. CATCH VICTORY REVEAL, DIVE FAILED & PAUSE MODALS
# =============================================================================
func _build_result_modal() -> void:
	_result_root = ColorRect.new()
	_result_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_root.color = Color(0.02, 0.07, 0.16, 0.84)
	_result_root.visible = false
	add_child(_result_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_result_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 0)
	card.add_theme_stylebox_override("panel", _panel_sb(Color(0.05, 0.12, 0.26, 0.96), Color(1.0, 0.84, 0.36), 3, 14, 22, 16))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var top_h := HBoxContainer.new()
	vb.add_child(top_h)

	_res_banner_lbl = Label.new()
	_res_banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_lbl(_res_banner_lbl, 24, Color(1.0, 0.88, 0.38), 4)
	top_h.add_child(_res_banner_lbl)

	_res_rank_lbl = Label.new()
	_style_lbl(_res_rank_lbl, 30, Color(1.0, 0.86, 0.32), 4)
	top_h.add_child(_res_rank_lbl)

	var mid_h := HBoxContainer.new()
	mid_h.add_theme_constant_override("separation", 16)
	vb.add_child(mid_h)

	var img_p := PanelContainer.new()
	img_p.custom_minimum_size = Vector2(400, 232)
	img_p.add_theme_stylebox_override("panel", _panel_sb(Color(0.02, 0.06, 0.14, 1.0), Color(1.0, 0.78, 0.88), 2, 8, 3, 3))
	mid_h.add_child(img_p)

	_res_img = TextureRect.new()
	_res_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_res_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img_p.add_child(_res_img)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 8)
	mid_h.add_child(info_vb)

	_res_name_lbl = Label.new()
	_res_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_lbl(_res_name_lbl, 20, Color(1.0, 0.96, 0.92), 3)
	info_vb.add_child(_res_name_lbl)

	_res_quote_lbl = Label.new()
	_res_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_lbl(_res_quote_lbl, 13, Color(1.0, 0.84, 0.94), 2)
	info_vb.add_child(_res_quote_lbl)

	_res_stats_lbl = Label.new()
	_style_lbl(_res_stats_lbl, 14, Color(0.84, 0.96, 1.0), 2)
	info_vb.add_child(_res_stats_lbl)

	_res_bonus_lbl = Label.new()
	_res_bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(_res_bonus_lbl, 15, Color(1.0, 0.88, 0.36), 3)
	vb.add_child(_res_bonus_lbl)

	var btn_h := HBoxContainer.new()
	btn_h.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_h.add_theme_constant_override("separation", 10)
	vb.add_child(btn_h)

	_res_view_cg_btn = _make_btn("★ VIEW FULL CG", "pink", Vector2(185, 44))
	_res_view_cg_btn.pressed.connect(func() -> void: view_gallery_item_requested.emit(_last_caught_gid))
	btn_h.add_child(_res_view_cg_btn)

	_res_next_btn = _make_btn("NEXT STAGE ▶", "gold", Vector2(185, 44))
	_res_next_btn.pressed.connect(func() -> void: next_level_requested.emit())
	btn_h.add_child(_res_next_btn)

	var b_rep: Button = _make_btn("↻ REPLAY", "blue", Vector2(130, 44))
	b_rep.pressed.connect(func() -> void: retry_level_requested.emit())
	btn_h.add_child(b_rep)

	var b_lv: Button = _make_btn("STAGES", "dark", Vector2(120, 44))
	b_lv.pressed.connect(func() -> void: open_levels_requested.emit())
	btn_h.add_child(b_lv)


func _build_fail_modal() -> void:
	_fail_root = ColorRect.new()
	_fail_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fail_root.color = Color(0.03, 0.05, 0.14, 0.82)
	_fail_root.visible = false
	add_child(_fail_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fail_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", _panel_sb(Color(0.06, 0.10, 0.22, 0.96), Color(1.0, 0.42, 0.52), 3, 14, 24, 18))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "SHE GOT AWAY!"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(hdr, 28, Color(1.0, 0.52, 0.62), 4)
	vb.add_child(hdr)

	_fail_reason_lbl = Label.new()
	_fail_reason_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fail_reason_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_lbl(_fail_reason_lbl, 15, Color(0.95, 0.96, 1.0), 3)
	vb.add_child(_fail_reason_lbl)

	_fail_stats_lbl = Label.new()
	_fail_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(_fail_stats_lbl, 14, Color(0.76, 0.92, 1.0), 2)
	vb.add_child(_fail_stats_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 12)
	vb.add_child(bh)

	var b_try: Button = _make_btn("↻ RETRY DIVE (R)", "gold", Vector2(210, 46))
	b_try.pressed.connect(func() -> void: retry_level_requested.emit())
	bh.add_child(b_try)

	var b_lv: Button = _make_btn("STAGE SELECT", "dark", Vector2(180, 46))
	b_lv.pressed.connect(func() -> void: open_levels_requested.emit())
	bh.add_child(b_lv)


func _build_pause_modal() -> void:
	_pause_root = ColorRect.new()
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.color = Color(0.02, 0.06, 0.14, 0.76)
	_pause_root.visible = false
	add_child(_pause_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(340, 0)
	card.add_theme_stylebox_override("panel", _panel_sb(Color(0.05, 0.12, 0.24, 0.96), Color(0.45, 0.88, 1.0), 3, 14, 22, 18))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "DIVE PAUSED"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_lbl(hdr, 24, Color(1.0, 0.88, 0.40), 4)
	vb.add_child(hdr)

	var b_res: Button = _make_btn("RESUME (ESC)", "gold", Vector2(260, 42))
	b_res.pressed.connect(func() -> void: resume_requested.emit())
	vb.add_child(b_res)

	var b_ret: Button = _make_btn("RETRY STAGE (R)", "blue", Vector2(260, 42))
	b_ret.pressed.connect(func() -> void: retry_level_requested.emit())
	vb.add_child(b_ret)

	var b_st: Button = _make_btn("STAGE SELECT", "dark", Vector2(260, 42))
	b_st.pressed.connect(func() -> void: open_levels_requested.emit())
	vb.add_child(b_st)

	_pause_mute_btn = _make_btn("AUDIO: ON (M)", "dark", Vector2(260, 40))
	_pause_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	vb.add_child(_pause_mute_btn)

	var b_fs: Button = _make_btn("FULLSCREEN (F11)", "dark", Vector2(260, 40))
	b_fs.pressed.connect(func() -> void: fullscreen_toggled.emit())
	vb.add_child(b_fs)


# =============================================================================
# SCREEN SWITCHING API
# =============================================================================
func _hide_all_screens() -> void:
	_hud_root.visible = false
	_title_root.visible = false
	_levels_root.visible = false
	_gallery_root.visible = false
	_viewer_root.visible = false
	_result_root.visible = false
	_fail_root.visible = false
	_pause_root.visible = false


func show_title() -> void:
	_hide_all_screens()
	_refresh_title_showcase()
	_title_root.visible = true


func show_level_select() -> void:
	_hide_all_screens()
	_rebuild_levels_grid()
	_levels_root.visible = true


func show_gallery() -> void:
	_hide_all_screens()
	_rebuild_gallery_grid()
	_gallery_root.visible = true


func show_playing() -> void:
	_hide_all_screens()
	_hud_root.visible = true


func show_pause(muted: bool) -> void:
	_pause_root.visible = true
	update_mute_buttons(muted)


func hide_pause() -> void:
	_pause_root.visible = false


func update_mute_buttons(muted: bool) -> void:
	var lbl: String = "AUDIO: MUTED (M)" if muted else "AUDIO: ON (M)"
	if _title_mute_btn != null:
		_title_mute_btn.text = lbl
	if _pause_mute_btn != null:
		_pause_mute_btn.text = lbl


func show_catch_victory(res: Dictionary, newly_unlocked: Array[String]) -> void:
	_hide_all_screens()
	_result_root.visible = true
	var gid: String = String(res["babe_id"])
	_last_caught_gid = gid
	var item: Dictionary = GameData.get_gallery_item(gid)
	var rank: String = String(res["rank"])
	var is_new: bool = newly_unlocked.has(gid)

	_res_banner_lbl.text = "★ NEW SEA BABE ADDED TO GALLERY! ★" if is_new else "★ SEA BABE CAUGHT! ★"
	_res_rank_lbl.text = "RANK %s" % rank
	_style_lbl(_res_rank_lbl, 30, Color(1.0, 0.88, 0.28) if rank == "S" else Color(0.54, 0.96, 1.0), 4)
	_res_img.texture = TextureLoader.tex(String(item["image"]))
	_res_name_lbl.text = "%s — %s [%s]" % [String(item["name"]), String(item["title"]), String(item["rarity"])]
	_res_quote_lbl.text = String(item["quote"])
	_res_stats_lbl.text = "Impact Speed: %d kts   (Peak: %d kts)\nRings Hit: %d   ·   Grazes: %d   ·   Pearls: %d\nTotal Score: %d   ·   Gallery: %d / %d" % [
		int(float(res["impact_speed"])),
		int(float(res["peak_speed"])),
		int(res["rings"]),
		int(res["grazes"]),
		int(res["pearls"]),
		int(res["score"]),
		GameData.unlocked_gallery_count(),
		GameData.GALLERY_ITEMS.size(),
	]

	var bonus_notes := PackedStringArray()
	if newly_unlocked.has("babe_07"):
		bonus_notes.append("✦ BONUS CG UNLOCKED: Sunset Beach Victory! (2 S-Ranks)")
	if newly_unlocked.has("babe_08"):
		bonus_notes.append("✦ SECRET FINALE CG UNLOCKED: Moonlit Lagoon Celebration! (All 6 Sea Babes!)")
	if bonus_notes.size() > 0:
		_res_bonus_lbl.text = "\n".join(bonus_notes)
		_res_bonus_lbl.visible = true
	else:
		_res_bonus_lbl.visible = false

	var lvl_idx: int = int(res["level_idx"])
	_res_next_btn.visible = (lvl_idx + 1 < GameData.LEVELS.size())


func show_dive_failed(reason: String, stats: Dictionary) -> void:
	_hide_all_screens()
	_fail_root.visible = true
	_fail_reason_lbl.text = reason
	_fail_stats_lbl.text = "Peak Speed: %d kts   ·   Rings Hit: %d   ·   Grazes: %d   ·   Pearls: %d" % [
		int(float(stats["peak_speed"])),
		int(stats["rings"]),
		int(stats["grazes"]),
		int(stats["pearls"]),
	]
