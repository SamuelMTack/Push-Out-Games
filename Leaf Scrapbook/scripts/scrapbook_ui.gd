class_name ScrapbookUI
extends CanvasLayer
## Warm Botanical Herbarium UI for "Leaf Scrapbook":
## - Cozy Title Screen with pressed-leaf bookmark preview
## - 4 Seasonal Wind Groves Select Screen
## - Live Breeze Catching HUD + Golden Gust Summon Gauge
## - Interactive "Press Leaf into Album" Washi-Tape & Wax-Seal Ceremony Modal
## - Open Hardcover 4-Spread Parchment Scrapbook Album + Magnifying Close-Up Viewer!

signal open_groves_requested
signal start_grove_requested(grove_idx: int)
signal open_album_requested(spread_idx: int)
signal album_back_requested
signal back_to_title_requested
signal close_press_modal_requested
signal summon_gust_requested
signal mute_toggled
signal fullscreen_toggled


# Custom Botanical Mounting Frame that draws translucent Washi Tape strips & Pressed Leaf Shadow!
class PressedLeafMount:
	extends Control
	var leaf_tex: Texture2D
	var wax_tex: Texture2D
	var pressed: bool = false
	var tape_col: Color = Color(0.84, 0.70, 0.52, 0.82)
	var tilt_rad: float = -0.10
	var show_seal: bool = false

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		# Soft recessed cream mounting card
		draw_rect(r, Color(0.99, 0.96, 0.89) if pressed else Color(0.93, 0.88, 0.78))
		draw_rect(r, Color(0.76, 0.66, 0.52) if pressed else Color(0.76, 0.68, 0.56, 0.75), false, 2.0)

		var cen: Vector2 = r.get_center()
		var leaf_sz: float = minf(size.x, size.y) * 0.76

		if pressed and leaf_tex != null:
			# Subtle flat pressed-specimen drop shadow on parchment
			draw_set_transform(cen + Vector2(4.0, 5.0), tilt_rad, Vector2.ONE)
			draw_texture_rect(leaf_tex, Rect2(-Vector2(leaf_sz, leaf_sz) * 0.5, Vector2(leaf_sz, leaf_sz)), false, Color(0.24, 0.16, 0.10, 0.20))
			draw_set_transform(cen, tilt_rad, Vector2.ONE)
			draw_texture_rect(leaf_tex, Rect2(-Vector2(leaf_sz, leaf_sz) * 0.5, Vector2(leaf_sz, leaf_sz)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

			# Translucent diagonal botanical Washi Tape strips taping the leaf onto the scrapbook page!
			draw_set_transform(Vector2(28.0, 22.0), -0.62, Vector2.ONE)
			draw_rect(Rect2(-24.0, -7.0, 48.0, 14.0), tape_col)
			draw_set_transform(Vector2(size.x - 28.0, size.y - 22.0), -0.62, Vector2.ONE)
			draw_rect(Rect2(-24.0, -7.0, 48.0, 14.0), tape_col)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

			if show_seal and wax_tex != null:
				draw_texture_rect(wax_tex, Rect2(Vector2(size.x - 42.0, 6.0), Vector2(36.0, 36.0)), false)
		else:
			# Delicate sepia dashed botanical outline placeholder for unpressed specimen
			draw_arc(cen, leaf_sz * 0.34, 0.0, TAU, 24, Color(0.68, 0.58, 0.44, 0.50), 2.0)
			if leaf_tex != null:
				draw_set_transform(cen, tilt_rad, Vector2.ONE)
				draw_texture_rect(leaf_tex, Rect2(-Vector2(leaf_sz, leaf_sz) * 0.42, Vector2(leaf_sz, leaf_sz) * 0.84), false, Color(0.45, 0.36, 0.26, 0.16))
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Live Meadow HUD
var _hud_root: Control
var _hud_grove_lbl: Label
var _hud_prog_lbl: Label
var _hud_gust_lbl: Label
var _hud_gust_fill: ColorRect
var _hud_score_lbl: Label
var _hud_album_btn: Button
var _hud_mute_btn: Button
var _callout_lbl: Label
var _callout_t: float = 0.0

# Screens
var _title_root: Control
var _title_strip: HBoxContainer
var _title_prog_lbl: Label
var _title_mute_btn: Button

var _groves_root: Control
var _groves_grid: GridContainer

var _album_root: Control
var _album_tabs: Array[Button] = []
var _left_page_vb: VBoxContainer
var _right_page_vb: VBoxContainer
var _album_page_lbl: Label
var _cur_spread: int = 0

var _inspect_root: Control
var _insp_mount: PressedLeafMount
var _insp_name_lbl: Label
var _insp_latin_lbl: Label
var _insp_meta_lbl: Label
var _insp_note_lbl: Label
var _insp_ids: Array[String] = []
var _insp_idx: int = 0

var _press_root: Control
var _press_mount: PressedLeafMount
var _press_name_lbl: Label
var _press_latin_lbl: Label
var _press_note_lbl: Label
var _press_grade_lbl: Label
var _press_seal_btn: Button
var _press_done_row: HBoxContainer
var _pending_press_lid: String = "leaf_01"

var _tex_wax: Texture2D


func _ready() -> void:
	layer = 10
	_tex_wax = TextureLoader.tex("res://assets/sprites/wax_seal.png")
	_build_hud()
	_build_title_screen()
	_build_groves_screen()
	_build_scrapbook_album()
	_build_closeup_inspector()
	_build_press_ceremony_modal()
	show_title()


func _process(delta: float) -> void:
	if _callout_t > 0.0:
		_callout_t -= delta
		if _callout_t < 0.6:
			_callout_lbl.modulate.a = clampf(_callout_t / 0.6, 0.0, 1.0)
		if _callout_t <= 0.0:
			_callout_lbl.text = ""


# =============================================================================
# COZY BOTANICAL HERBARIUM STYLES (LEATHER, PARCHMENT CREAM & SAGE)
# =============================================================================
func _sb(bg: Color, brd: Color, bw: int = 2, rad: int = 10, px: int = 14, py: int = 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = brd
	s.border_width_left = bw; s.border_width_right = bw; s.border_width_top = bw; s.border_width_bottom = bw
	s.corner_radius_top_left = rad; s.corner_radius_top_right = rad; s.corner_radius_bottom_left = rad; s.corner_radius_bottom_right = rad
	s.content_margin_left = px; s.content_margin_right = px; s.content_margin_top = py; s.content_margin_bottom = py
	return s


func _lbl(l: Label, sz: int, col: Color, out_sz: int = 3) -> void:
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	if out_sz > 0:
		l.add_theme_color_override("font_outline_color", Color(0.10, 0.07, 0.04, 0.90))
		l.add_theme_constant_override("outline_size", out_sz)


func _ink_lbl(l: Label, sz: int, col: Color = Color(0.22, 0.16, 0.11)) -> void:
	## Clean dark botanical ink label for cream parchment pages (zero harsh dark outline!)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)


func _btn(txt: String, kind: String = "wood", min_sz: Vector2 = Vector2(140, 40), fsz: int = 14) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(0.99, 0.96, 0.88))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.96))
	var bg := Color(0.32, 0.22, 0.14, 0.95)
	var hov := Color(0.44, 0.30, 0.19, 0.98)
	var brd := Color(0.86, 0.70, 0.42)
	if kind == "autumn":
		bg = Color(0.76, 0.34, 0.16, 0.96); hov = Color(0.90, 0.42, 0.20, 1.0); brd = Color(1.0, 0.86, 0.48)
	elif kind == "sage":
		bg = Color(0.22, 0.46, 0.32, 0.96); hov = Color(0.28, 0.58, 0.40, 1.0); brd = Color(0.68, 0.92, 0.72)
	elif kind == "wax":
		bg = Color(0.68, 0.18, 0.22, 0.96); hov = Color(0.84, 0.24, 0.28, 1.0); brd = Color(1.0, 0.82, 0.50)
	elif kind == "dark":
		bg = Color(0.18, 0.14, 0.10, 0.92); hov = Color(0.28, 0.22, 0.16, 0.96); brd = Color(0.62, 0.52, 0.38)
	b.add_theme_stylebox_override("normal", _sb(bg, brd, 2, 8, 12, 6))
	b.add_theme_stylebox_override("hover", _sb(hov, Color(1.0, 0.94, 0.72), 2, 8, 12, 6))
	b.add_theme_stylebox_override("pressed", _sb(bg.darkened(0.20), Color(1.0, 0.94, 0.72), 2, 8, 12, 6))
	b.add_theme_stylebox_override("focus", _sb(hov, Color(1.0, 0.94, 0.72), 2, 8, 12, 6))
	b.pressed.connect(func() -> void: AudioEngine.play("ui_click", 1.0, 0.68))
	return b


# =============================================================================
# 1. LIVE MEADOW CATCHING HUD
# =============================================================================
func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	var top := PanelContainer.new()
	top.anchor_left = 0.0; top.anchor_right = 1.0
	top.offset_left = 12; top.offset_right = -12
	top.offset_top = 10; top.offset_bottom = 66
	top.add_theme_stylebox_override("panel", _sb(Color(0.16, 0.12, 0.08, 0.88), Color(0.88, 0.70, 0.40, 0.88), 2, 10, 14, 6))
	_hud_root.add_child(top)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	top.add_child(h)

	var lv := VBoxContainer.new()
	lv.custom_minimum_size = Vector2(250, 0)
	lv.add_theme_constant_override("separation", 2)
	h.add_child(lv)

	_hud_grove_lbl = Label.new()
	_lbl(_hud_grove_lbl, 15, Color(1.0, 0.90, 0.60), 3)
	lv.add_child(_hud_grove_lbl)

	_hud_prog_lbl = Label.new()
	_lbl(_hud_prog_lbl, 12, Color(0.94, 0.90, 0.80), 2)
	lv.add_child(_hud_prog_lbl)

	# Golden Breeze Gust Summon Bar
	var gvb := VBoxContainer.new()
	gvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gvb.add_theme_constant_override("separation", 3)
	h.add_child(gvb)

	_hud_gust_lbl = Label.new()
	_hud_gust_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_hud_gust_lbl, 13, Color(1.0, 0.92, 0.50), 3)
	gvb.add_child(_hud_gust_lbl)

	var gw := Control.new()
	gw.custom_minimum_size = Vector2(200, 12)
	gvb.add_child(gw)
	var gbg := ColorRect.new()
	gbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	gbg.color = Color(0.24, 0.18, 0.12)
	gw.add_child(gbg)
	_hud_gust_fill = ColorRect.new()
	_hud_gust_fill.anchor_left = 0.0; _hud_gust_fill.anchor_top = 0.0; _hud_gust_fill.anchor_bottom = 1.0; _hud_gust_fill.anchor_right = 0.6
	_hud_gust_fill.color = Color(0.96, 0.80, 0.30)
	gw.add_child(_hud_gust_fill)

	var b_gust: Button = _btn("🌬 GUST", "sage", Vector2(92, 36), 12)
	b_gust.pressed.connect(func() -> void: summon_gust_requested.emit())
	h.add_child(b_gust)

	_hud_score_lbl = Label.new()
	_hud_score_lbl.custom_minimum_size = Vector2(138, 0)
	_hud_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl(_hud_score_lbl, 15, Color(1.0, 0.90, 0.52), 3)
	h.add_child(_hud_score_lbl)

	_hud_album_btn = _btn("📖 SCRAPBOOK (0/12)", "autumn", Vector2(174, 36), 13)
	_hud_album_btn.pressed.connect(func() -> void: open_album_requested.emit(-1))
	h.add_child(_hud_album_btn)

	var b_grv: Button = _btn("GROVES", "dark", Vector2(84, 36), 12)
	b_grv.pressed.connect(func() -> void: open_groves_requested.emit())
	h.add_child(b_grv)

	_hud_mute_btn = _btn("🔊", "dark", Vector2(40, 36), 13)
	_hud_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	h.add_child(_hud_mute_btn)

	_callout_lbl = Label.new()
	_callout_lbl.anchor_left = 0.5; _callout_lbl.anchor_right = 0.5
	_callout_lbl.offset_left = -460; _callout_lbl.offset_right = 460
	_callout_lbl.offset_top = 74; _callout_lbl.offset_bottom = 108
	_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl(_callout_lbl, 17, Color(1.0, 0.92, 0.52), 4)
	_hud_root.add_child(_callout_lbl)

	var tip := Label.new()
	tip.anchor_left = 0.5; tip.anchor_right = 0.5
	tip.anchor_top = 1.0; tip.anchor_bottom = 1.0
	tip.offset_left = -460; tip.offset_right = 460
	tip.offset_top = -28; tip.offset_bottom = -6
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.text = "Click or Hold & Sweep Mouse to catch Leaves in the wind  ·  Space / RMB: Summon Rare Breeze Gust  ·  Tab: Open Scrapbook  ·  Esc: Groves"
	_lbl(tip, 12, Color(0.98, 0.95, 0.86, 0.92), 3)
	_hud_root.add_child(tip)


func update_hud(st: Dictionary) -> void:
	_hud_grove_lbl.text = String(st["grove_name"])
	_hud_prog_lbl.text = "Grove Pressed: %d / 3   ·   Album: %d / %d" % [
		int(st["grove_pressed"]),
		int(st["total_pressed"]),
		int(st["total_leaves"]),
	]
	_hud_album_btn.text = "📖 SCRAPBOOK (%d/%d)" % [int(st["total_pressed"]), int(st["total_leaves"])]

	var chg: float = float(st["gust_charge"])
	var act: bool = bool(st["gust_active"])
	_hud_gust_fill.anchor_right = 1.0 if act else clampf(chg / 100.0, 0.0, 1.0)
	if act:
		_hud_gust_lbl.text = "🌬 GOLDEN GUST SWIRLING!"
		_hud_gust_fill.color = Color(0.56, 0.94, 0.66)
	elif chg >= 100.0:
		_hud_gust_lbl.text = "🌬 BREEZE GUST READY! [SPACE / RMB]"
		_hud_gust_fill.color = Color(1.0, 0.88, 0.30)
	else:
		_hud_gust_lbl.text = "BREEZE GUST: %d%%" % int(chg)
		_hud_gust_fill.color = Color(0.92, 0.72, 0.34)

	var ch: int = int(st["chain"])
	_hud_score_lbl.text = ("%d PTS (x%d)" % [int(st["score"]), ch]) if ch > 1 else ("%d PTS" % int(st["score"]))


func show_callout(text: String, col: Color) -> void:
	_callout_lbl.text = text
	_lbl(_callout_lbl, 17, col, 4)
	_callout_lbl.modulate.a = 1.0
	_callout_t = 3.2


# =============================================================================
# 2. TITLE SCREEN & 4 SEASONAL GROVES SELECT
# =============================================================================
func _build_title_screen() -> void:
	_title_root = ColorRect.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.color = Color(0.10, 0.07, 0.05, 0.56)
	add_child(_title_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.96, 0.92, 0.82, 0.96), Color(0.52, 0.34, 0.20), 4, 16, 28, 22))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var eye := Label.new()
	eye.text = "✦  BOTANICAL FIELD JOURNAL & ALBUM  ✦"
	eye.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_lbl(eye, 14, Color(0.64, 0.34, 0.16))
	vb.add_child(eye)

	var title := Label.new()
	title.text = "LEAF SCRAPBOOK"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_lbl(title, 44, Color(0.24, 0.16, 0.10))
	vb.add_child(title)

	var desc := Label.new()
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.text = "Step into four sunlit wind groves, catch fluttering seasonal leaves out of the breeze,\nand press all 12 botanical specimens with washi tape and wax seals into your Scrapbook Album!"
	_ink_lbl(desc, 14, Color(0.34, 0.24, 0.16))
	vb.add_child(desc)

	_title_strip = HBoxContainer.new()
	_title_strip.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_strip.add_theme_constant_override("separation", 8)
	vb.add_child(_title_strip)

	_title_prog_lbl = Label.new()
	_title_prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_lbl(_title_prog_lbl, 15, Color(0.46, 0.28, 0.14))
	vb.add_child(_title_prog_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 14)
	vb.add_child(bh)

	var b_play: Button = _btn("🍃  WALK INTO THE WIND GROVES", "autumn", Vector2(290, 50), 16)
	b_play.pressed.connect(func() -> void: open_groves_requested.emit())
	bh.add_child(b_play)

	var b_alb: Button = _btn("📖  OPEN LEAF SCRAPBOOK", "sage", Vector2(260, 50), 16)
	b_alb.pressed.connect(func() -> void: open_album_requested.emit(0))
	bh.add_child(b_alb)

	var uh := HBoxContainer.new()
	uh.alignment = BoxContainer.ALIGNMENT_CENTER
	uh.add_theme_constant_override("separation", 12)
	vb.add_child(uh)

	_title_mute_btn = _btn("AUDIO: ON (M)", "wood", Vector2(180, 38), 13)
	_title_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	uh.add_child(_title_mute_btn)

	var b_fs: Button = _btn("FULLSCREEN (F11)", "wood", Vector2(180, 38), 13)
	b_fs.pressed.connect(func() -> void: fullscreen_toggled.emit())
	uh.add_child(b_fs)


func _refresh_title_strip() -> void:
	for ch in _title_strip.get_children():
		ch.queue_free()
	for i in range(6):
		var lf: Dictionary = LeafData.LEAVES[i * 2]
		var lid: String = String(lf["id"])
		var got: bool = LeafData.is_pressed(lid)
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(96, 76)
		slot.add_theme_stylebox_override("panel", _sb(Color(0.99, 0.96, 0.88), Color(0.74, 0.62, 0.44), 2, 8, 4, 4))
		_title_strip.add_child(slot)

		var tr := TextureRect.new()
		tr.texture = TextureLoader.tex(String(lf["image"]))
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.modulate = Color.WHITE if got else Color(0.45, 0.36, 0.26, 0.22)
		slot.add_child(tr)

	_title_prog_lbl.text = "PRESSED ALBUM PROGRESS:  %d / %d LEAVES PRESSED   ·   BEST BREEZE CHAIN: ×%d" % [
		LeafData.pressed_unique_count(),
		LeafData.LEAVES.size(),
		LeafData.best_chain,
	]


func _build_groves_screen() -> void:
	_groves_root = ColorRect.new()
	_groves_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_groves_root.color = Color(0.10, 0.08, 0.06, 0.84)
	_groves_root.visible = false
	add_child(_groves_root)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 42); m.add_theme_constant_override("margin_right", 42)
	m.add_theme_constant_override("margin_top", 24); m.add_theme_constant_override("margin_bottom", 24)
	_groves_root.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	m.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var b_bk: Button = _btn("← TITLE", "dark", Vector2(126, 42), 14)
	b_bk.pressed.connect(func() -> void: back_to_title_requested.emit())
	hdr.add_child(b_bk)

	var tl := Label.new()
	tl.text = "🍃  SELECT A SEASONAL WIND GROVE  🍃"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(tl, 28, Color(1.0, 0.90, 0.58), 4)
	hdr.add_child(tl)

	var b_alb: Button = _btn("📖 OPEN SCRAPBOOK", "sage", Vector2(200, 42), 14)
	b_alb.pressed.connect(func() -> void: open_album_requested.emit(0))
	hdr.add_child(b_alb)

	_groves_grid = GridContainer.new()
	_groves_grid.columns = 2
	_groves_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_groves_grid.add_theme_constant_override("h_separation", 20)
	_groves_grid.add_theme_constant_override("v_separation", 18)
	vb.add_child(_groves_grid)


func _rebuild_groves() -> void:
	for ch in _groves_grid.get_children():
		ch.queue_free()
	for i in range(LeafData.GROVES.size()):
		var g: Dictionary = LeafData.GROVES[i]
		var unlocked: bool = LeafData.is_grove_unlocked(i)
		var got_n: int = LeafData.grove_pressed_count(i)
		var acc: Color = g["accent"]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _sb(Color(0.95, 0.91, 0.81, 0.96) if unlocked else Color(0.24, 0.20, 0.16, 0.92), acc if unlocked else Color(0.45, 0.40, 0.35), 3, 14, 18, 14))
		_groves_grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 8)
		card.add_child(cvb)

		var top_r := HBoxContainer.new()
		cvb.add_child(top_r)

		var sn := Label.new()
		sn.text = String(g["season"])
		sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_ink_lbl(sn, 13, Color(0.56, 0.32, 0.14) if unlocked else Color(0.70, 0.65, 0.58))
		top_r.add_child(sn)

		var st := Label.new()
		st.text = ("PRESSED: %d / 3" % got_n) if unlocked else "🔒 LOCKED"
		_ink_lbl(st, 13, Color(0.18, 0.48, 0.28) if got_n >= 3 else (Color(0.44, 0.28, 0.14) if unlocked else Color(0.75, 0.68, 0.60)))
		top_r.add_child(st)

		var nm := Label.new()
		nm.text = String(g["name"])
		_ink_lbl(nm, 22, Color(0.20, 0.14, 0.09) if unlocked else Color(0.84, 0.80, 0.74))
		cvb.add_child(nm)

		var j_l := Label.new()
		j_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		j_l.text = String(g["journal"])
		_ink_lbl(j_l, 13, Color(0.36, 0.26, 0.18) if unlocked else Color(0.72, 0.68, 0.62))
		cvb.add_child(j_l)

		# 3 Leaf Specimen Mini Badges for this Grove!
		var leaf_h := HBoxContainer.new()
		leaf_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
		leaf_h.add_theme_constant_override("separation", 10)
		cvb.add_child(leaf_h)
		for lid in g["leaf_ids"]:
			var lf: Dictionary = LeafData.get_leaf(String(lid))
			var p_ok: bool = LeafData.is_pressed(String(lid))
			var lp := PanelContainer.new()
			lp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lp.add_theme_stylebox_override("panel", _sb(Color(0.99, 0.97, 0.91) if unlocked else Color(0.18, 0.15, 0.12), Color(0.76, 0.64, 0.46), 1, 8, 4, 4))
			leaf_h.add_child(lp)
			var lvb := VBoxContainer.new()
			lvb.alignment = BoxContainer.ALIGNMENT_CENTER
			lp.add_child(lvb)
			var tr := TextureRect.new()
			tr.texture = TextureLoader.tex(String(lf["image"]))
			tr.custom_minimum_size = Vector2(54, 54)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.modulate = Color.WHITE if p_ok else Color(0.42, 0.34, 0.24, 0.26)
			lvb.add_child(tr)
			var ll := Label.new()
			ll.text = String(lf["name"]) if p_ok else "???"
			ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_ink_lbl(ll, 10, Color(0.28, 0.20, 0.14) if unlocked else Color(0.68, 0.64, 0.58))
			lvb.add_child(ll)

		var idx_c: int = i
		var b_go: Button = _btn("🍃 ENTER %s" % String(g["name"]).to_upper() if unlocked else "🔒 PRESS 2 LEAVES IN GROVE %d" % i, "autumn" if unlocked else "dark", Vector2(0, 42), 14)
		b_go.disabled = not unlocked
		b_go.pressed.connect(func() -> void: start_grove_requested.emit(idx_c))
		cvb.add_child(b_go)


# =============================================================================
# 3. OPEN HARDCOVER BOTANICAL SCRAPBOOK ALBUM (4 DOUBLE-PAGE SPREADS!)
# =============================================================================
func _build_scrapbook_album() -> void:
	_album_root = ColorRect.new()
	_album_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_album_root.color = Color(0.09, 0.07, 0.05, 0.94)
	_album_root.visible = false
	add_child(_album_root)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 32); m.add_theme_constant_override("margin_right", 32)
	m.add_theme_constant_override("margin_top", 16); m.add_theme_constant_override("margin_bottom", 18)
	_album_root.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	m.add_child(vb)

	# Top Book Navigation & Grove Bookmark Tabs
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var b_bk: Button = _btn("← CLOSE ALBUM (ESC)", "dark", Vector2(180, 38), 13)
	b_bk.pressed.connect(func() -> void: album_back_requested.emit())
	hdr.add_child(b_bk)

	_album_tabs.clear()
	for i in range(LeafData.GROVES.size()):
		var g: Dictionary = LeafData.GROVES[i]
		var idx_c: int = i
		var tb: Button = _btn("SPREAD %d · %s" % [i + 1, String(g["name"]).split(" ")[0]], "wood", Vector2(0, 38), 12)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(func() -> void: open_spread(idx_c))
		hdr.add_child(tb)
		_album_tabs.append(tb)

	# Leather Hardcover Book Frame holding Left & Right Cream Parchment Pages!
	var leather := PanelContainer.new()
	leather.size_flags_vertical = Control.SIZE_EXPAND_FILL
	leather.add_theme_stylebox_override("panel", _sb(Color(0.30, 0.18, 0.11), Color(0.76, 0.56, 0.30), 4, 14, 16, 14))
	vb.add_child(leather)

	var book_h := HBoxContainer.new()
	book_h.add_theme_constant_override("separation", 0)
	leather.add_child(book_h)

	# Left Parchment Page
	var left_pg := PanelContainer.new()
	left_pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_pg.add_theme_stylebox_override("panel", _sb(Color(0.96, 0.92, 0.82), Color(0.76, 0.66, 0.50), 2, 8, 22, 16))
	book_h.add_child(left_pg)
	_left_page_vb = VBoxContainer.new()
	_left_page_vb.add_theme_constant_override("separation", 10)
	left_pg.add_child(_left_page_vb)

	# Center Leather Spine Crease + Crimson Ribbon Bookmark!
	var spine := ColorRect.new()
	spine.custom_minimum_size = Vector2(14, 0)
	spine.color = Color(0.24, 0.15, 0.09)
	book_h.add_child(spine)

	# Right Parchment Page
	var right_pg := PanelContainer.new()
	right_pg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_pg.add_theme_stylebox_override("panel", _sb(Color(0.96, 0.92, 0.82), Color(0.76, 0.66, 0.50), 2, 8, 22, 16))
	book_h.add_child(right_pg)
	_right_page_vb = VBoxContainer.new()
	_right_page_vb.add_theme_constant_override("separation", 12)
	right_pg.add_child(_right_page_vb)

	# Bottom Page-Turn Bar
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 20)
	vb.add_child(foot)

	var bp: Button = _btn("◀ PREV SPREAD", "wood", Vector2(160, 38), 13)
	bp.pressed.connect(func() -> void: step_spread(-1))
	foot.add_child(bp)

	_album_page_lbl = Label.new()
	_album_page_lbl.custom_minimum_size = Vector2(360, 0)
	_album_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_album_page_lbl, 15, Color(1.0, 0.92, 0.64), 3)
	foot.add_child(_album_page_lbl)

	var bn: Button = _btn("NEXT SPREAD ▶", "wood", Vector2(160, 38), 13)
	bn.pressed.connect(func() -> void: step_spread(1))
	foot.add_child(bn)


func open_spread(spread_idx: int) -> void:
	_cur_spread = clampi(spread_idx, 0, LeafData.GROVES.size() - 1)
	AudioEngine.play("page_flip", randf_range(0.92, 1.08), 0.85)
	_rebuild_current_spread()


func step_spread(delta_i: int) -> void:
	open_spread((_cur_spread + delta_i + LeafData.GROVES.size()) % LeafData.GROVES.size())


func _rebuild_current_spread() -> void:
	for ch in _left_page_vb.get_children(): ch.queue_free()
	for ch2 in _right_page_vb.get_children(): ch2.queue_free()

	for i in range(_album_tabs.size()):
		var is_sel: bool = (i == _cur_spread)
		_album_tabs[i].add_theme_stylebox_override(
			"normal",
			_sb(Color(0.76, 0.36, 0.16) if is_sel else Color(0.28, 0.20, 0.13),
				Color(1.0, 0.88, 0.48) if is_sel else Color(0.66, 0.54, 0.38), 2, 8, 10, 5)
		)

	var g: Dictionary = LeafData.GROVES[_cur_spread]
	var lids: Array = g["leaf_ids"]

	# --- LEFT PAGE: Botanical Grove Journal Header + Featured Specimen #1 ---
	var s_lbl := Label.new()
	s_lbl.text = String(g["season"]).to_upper()
	_ink_lbl(s_lbl, 12, Color(0.58, 0.34, 0.18))
	_left_page_vb.add_child(s_lbl)

	var g_title := Label.new()
	g_title.text = String(g["name"])
	_ink_lbl(g_title, 26, Color(0.20, 0.14, 0.09))
	_left_page_vb.add_child(g_title)

	var j_lbl := Label.new()
	j_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	j_lbl.text = String(g["journal"])
	_ink_lbl(j_lbl, 13, Color(0.38, 0.28, 0.18))
	_left_page_vb.add_child(j_lbl)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(0.74, 0.62, 0.46, 0.72)
	_left_page_vb.add_child(rule)

	_left_page_vb.add_child(_make_album_specimen_card(String(lids[0]), -0.09, true))

	# --- RIGHT PAGE: Specimens #2 & #3 Taped onto Parchment! ---
	_right_page_vb.add_child(_make_album_specimen_card(String(lids[1]), 0.08, false))
	_right_page_vb.add_child(_make_album_specimen_card(String(lids[2]), -0.07, false))

	_album_page_lbl.text = "SPREAD %d / 4   ·   TOTAL PRESSED: %d / %d LEAVES" % [
		_cur_spread + 1,
		LeafData.pressed_unique_count(),
		LeafData.LEAVES.size(),
	]


func _make_album_specimen_card(lid: String, tilt: float, tall_feature: bool) -> Control:
	var lf: Dictionary = LeafData.get_leaf(lid)
	var pressed: bool = LeafData.is_pressed(lid)
	var cnt: int = LeafData.get_count(lid)
	var grade: String = LeafData.get_grade(lid)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)

	var mnt := PressedLeafMount.new()
	mnt.custom_minimum_size = Vector2(210, 210) if tall_feature else Vector2(184, 184)
	mnt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mnt.leaf_tex = TextureLoader.tex(String(lf["image"]))
	mnt.wax_tex = _tex_wax
	mnt.pressed = pressed
	mnt.tape_col = lf["tape_col"]
	mnt.tilt_rad = tilt
	mnt.show_seal = (pressed and (grade == "Pristine" or String(lf["rarity"]) == "Rare" or String(lf["rarity"]) == "Legendary"))
	if pressed:
		mnt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mnt.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				AudioEngine.play("ui_click", 1.05, 0.72)
				open_leaf_closeup(lid)
		)
	row.add_child(mnt)

	var ivb := VBoxContainer.new()
	ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ivb.alignment = BoxContainer.ALIGNMENT_CENTER
	ivb.add_theme_constant_override("separation", 5)
	row.add_child(ivb)

	var r_l := Label.new()
	r_l.text = "[%s]  %s" % [String(lf["rarity"]).to_upper(), ("· " + grade.to_upper() + " ×" + str(cnt)) if pressed else "· UNPRESSED"]
	_ink_lbl(r_l, 12, lf["rarity_col"] if pressed else Color(0.56, 0.48, 0.38))
	ivb.add_child(r_l)

	var nm := Label.new()
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.text = String(lf["name"]) if pressed else "Unpressed Specimen"
	_ink_lbl(nm, 20 if tall_feature else 18, Color(0.20, 0.14, 0.09) if pressed else Color(0.54, 0.46, 0.36))
	ivb.add_child(nm)

	var lat := Label.new()
	lat.text = String(lf["latin"]) if pressed else "Catch this leaf in the breeze to press it here!"
	lat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ink_lbl(lat, 13, Color(0.46, 0.32, 0.20))
	ivb.add_child(lat)

	if pressed:
		var nt := Label.new()
		nt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nt.text = String(lf["note"])
		_ink_lbl(nt, 12, Color(0.34, 0.25, 0.18))
		ivb.add_child(nt)

		var b_m: Button = _btn("🔍 MAGNIFY", "wood", Vector2(126, 30), 12)
		b_m.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		b_m.pressed.connect(func() -> void: open_leaf_closeup(lid))
		ivb.add_child(b_m)

	return row


# =============================================================================
# 4. MAGNIFYING-GLASS HERBARIUM CLOSE-UP INSPECTOR & PRESS CEREMONY MODAL
# =============================================================================
func _build_closeup_inspector() -> void:
	_inspect_root = ColorRect.new()
	_inspect_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_inspect_root.color = Color(0.08, 0.06, 0.04, 0.88)
	_inspect_root.visible = false
	add_child(_inspect_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_inspect_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(740, 440)
	card.add_theme_stylebox_override("panel", _sb(Color(0.97, 0.93, 0.84), Color(0.68, 0.48, 0.26), 4, 14, 24, 20))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 22)
	vb.add_child(h)

	_insp_mount = PressedLeafMount.new()
	_insp_mount.custom_minimum_size = Vector2(290, 290)
	_insp_mount.wax_tex = _tex_wax
	_insp_mount.pressed = true
	h.add_child(_insp_mount)

	var ivb := VBoxContainer.new()
	ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ivb.alignment = BoxContainer.ALIGNMENT_CENTER
	ivb.add_theme_constant_override("separation", 8)
	h.add_child(ivb)

	_insp_name_lbl = Label.new()
	_insp_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ink_lbl(_insp_name_lbl, 28, Color(0.20, 0.14, 0.09))
	ivb.add_child(_insp_name_lbl)

	_insp_latin_lbl = Label.new()
	_ink_lbl(_insp_latin_lbl, 16, Color(0.56, 0.34, 0.16))
	ivb.add_child(_insp_latin_lbl)

	_insp_meta_lbl = Label.new()
	_insp_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ink_lbl(_insp_meta_lbl, 14, Color(0.24, 0.44, 0.28))
	ivb.add_child(_insp_meta_lbl)

	_insp_note_lbl = Label.new()
	_insp_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ink_lbl(_insp_note_lbl, 15, Color(0.32, 0.23, 0.16))
	ivb.add_child(_insp_note_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 14)
	vb.add_child(bh)

	var bp: Button = _btn("◀ PREV LEAF", "wood", Vector2(140, 40), 13)
	bp.pressed.connect(func() -> void: step_closeup(-1))
	bh.add_child(bp)

	var bc: Button = _btn("← BACK TO PAGES", "autumn", Vector2(180, 40), 14)
	bc.pressed.connect(func() -> void: _inspect_root.visible = false)
	bh.add_child(bc)

	var bn: Button = _btn("NEXT LEAF ▶", "wood", Vector2(140, 40), 13)
	bn.pressed.connect(func() -> void: step_closeup(1))
	bh.add_child(bn)


func open_leaf_closeup(lid: String) -> void:
	_insp_ids.clear()
	for lf in LeafData.LEAVES:
		var id_s: String = String(lf["id"])
		if LeafData.is_pressed(id_s):
			_insp_ids.append(id_s)
	if _insp_ids.is_empty():
		return
	_insp_idx = maxi(0, _insp_ids.find(lid))
	_inspect_root.visible = true
	_refresh_closeup()


func step_closeup(delta_i: int) -> void:
	if _insp_ids.is_empty():
		return
	_insp_idx = (_insp_idx + delta_i + _insp_ids.size()) % _insp_ids.size()
	AudioEngine.play("page_flip", 1.1, 0.65)
	_refresh_closeup()


func _refresh_closeup() -> void:
	var lid: String = _insp_ids[_insp_idx]
	var lf: Dictionary = LeafData.get_leaf(lid)
	var g_name: String = String(LeafData.GROVES[int(lf["grove_idx"])]["name"])
	_insp_mount.leaf_tex = TextureLoader.tex(String(lf["image"]))
	_insp_mount.tape_col = lf["tape_col"]
	_insp_mount.show_seal = true
	_insp_mount.queue_redraw()
	_insp_name_lbl.text = String(lf["name"])
	_insp_latin_lbl.text = "Latin: %s   ·   [%s]" % [String(lf["latin"]), String(lf["rarity"])]
	_insp_meta_lbl.text = "Found in: %s\nBest Preservation: %s   ·   Collected ×%d" % [g_name, LeafData.get_grade(lid), LeafData.get_count(lid)]
	_insp_note_lbl.text = String(lf["note"])


func _build_press_ceremony_modal() -> void:
	_press_root = ColorRect.new()
	_press_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_press_root.color = Color(0.08, 0.06, 0.04, 0.80)
	_press_root.visible = false
	add_child(_press_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_press_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(560, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.97, 0.93, 0.84), Color(0.84, 0.60, 0.28), 4, 16, 26, 20))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "✦  NEW BOTANICAL LEAF DISCOVERED!  ✦"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_lbl(hdr, 20, Color(0.70, 0.28, 0.14))
	vb.add_child(hdr)

	_press_mount = PressedLeafMount.new()
	_press_mount.custom_minimum_size = Vector2(215, 215)
	_press_mount.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_press_mount.wax_tex = _tex_wax
	vb.add_child(_press_mount)

	_press_name_lbl = Label.new()
	_press_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_lbl(_press_name_lbl, 24, Color(0.20, 0.14, 0.09))
	vb.add_child(_press_name_lbl)

	_press_latin_lbl = Label.new()
	_press_latin_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_lbl(_press_latin_lbl, 14, Color(0.56, 0.34, 0.16))
	vb.add_child(_press_latin_lbl)

	_press_grade_lbl = Label.new()
	_press_grade_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_lbl(_press_grade_lbl, 14, Color(0.20, 0.48, 0.28))
	vb.add_child(_press_grade_lbl)

	_press_note_lbl = Label.new()
	_press_note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_press_note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ink_lbl(_press_note_lbl, 13, Color(0.36, 0.26, 0.18))
	vb.add_child(_press_note_lbl)

	_press_seal_btn = _btn("📖  PRESS & TAPE INTO SCRAPBOOK!", "wax", Vector2(320, 48), 16)
	_press_seal_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_press_seal_btn.pressed.connect(_on_press_seal_clicked)
	vb.add_child(_press_seal_btn)

	_press_done_row = HBoxContainer.new()
	_press_done_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_press_done_row.add_theme_constant_override("separation", 12)
	_press_done_row.visible = false
	vb.add_child(_press_done_row)

	var b_k: Button = _btn("🍃 KEEP CATCHING", "autumn", Vector2(185, 44), 14)
	b_k.pressed.connect(func() -> void: close_press_modal_requested.emit())
	_press_done_row.add_child(b_k)

	var b_v: Button = _btn("📖 VIEW IN ALBUM", "sage", Vector2(185, 44), 14)
	b_v.pressed.connect(func() -> void:
		var lf: Dictionary = LeafData.get_leaf(_pending_press_lid)
		open_album_requested.emit(int(lf["grove_idx"]))
	)
	_press_done_row.add_child(b_v)


func _on_press_seal_clicked() -> void:
	AudioEngine.play("wax_press", 1.0, 0.98)
	_press_mount.show_seal = true
	_press_mount.queue_redraw()
	_press_seal_btn.visible = false
	_press_done_row.visible = true


# =============================================================================
# PUBLIC SCREEN STATE MANAGEMENT
# =============================================================================
func _hide_all() -> void:
	_hud_root.visible = false
	_title_root.visible = false
	_groves_root.visible = false
	_album_root.visible = false
	_inspect_root.visible = false
	_press_root.visible = false


func show_title() -> void:
	_hide_all()
	_refresh_title_strip()
	_title_root.visible = true


func show_groves() -> void:
	_hide_all()
	_rebuild_groves()
	_groves_root.visible = true


func show_playing() -> void:
	_hide_all()
	_hud_root.visible = true


func show_album(spread_idx: int) -> void:
	_hide_all()
	_cur_spread = clampi(spread_idx, 0, LeafData.GROVES.size() - 1)
	_rebuild_current_spread()
	_album_root.visible = true


func show_press_ceremony(lid: String, grade: String) -> void:
	_pending_press_lid = lid
	var lf: Dictionary = LeafData.get_leaf(lid)
	_press_mount.leaf_tex = TextureLoader.tex(String(lf["image"]))
	_press_mount.tape_col = lf["tape_col"]
	_press_mount.pressed = true
	_press_mount.show_seal = false
	_press_mount.queue_redraw()
	_press_name_lbl.text = String(lf["name"])
	_press_latin_lbl.text = "%s   ·   [%s]" % [String(lf["latin"]), String(lf["rarity"])]
	_press_grade_lbl.text = "Preservation Grade: %s   ·   Album: %d / %d" % [grade, LeafData.pressed_unique_count(), LeafData.LEAVES.size()]
	_press_note_lbl.text = String(lf["note"])
	_press_seal_btn.visible = true
	_press_done_row.visible = false
	_press_root.visible = true


func hide_press_ceremony() -> void:
	_press_root.visible = false


func is_closeup_open() -> bool:
	return _inspect_root.visible


func close_closeup() -> void:
	_inspect_root.visible = false


func update_mute_buttons(muted: bool) -> void:
	_title_mute_btn.text = "AUDIO: MUTED (M)" if muted else "AUDIO: ON (M)"
	_hud_mute_btn.text = "🔇" if muted else "🔊"
