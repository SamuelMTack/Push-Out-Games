class_name BottleUI
extends CanvasLayer
## Enchanted Apothecary UI for "Fairy Collector: Gallery in Bottles":
## - Title Screen over live fluttering fairies
## - 3 Enchanted Realms (Glade Select)
## - Live Mouse-Scoop Catching HUD + Nectar Bloom Gauge
## - New Bottled Fairy Capture Reveal Modal
## - Interactive Wooden Apothecary "GALLERY IN BOTTLES" Shelf & Full-Screen CG Viewer!

signal open_realms_requested
signal start_realm_requested(realm_idx: int)
signal open_gallery_requested
signal back_to_title_requested
signal gallery_back_requested
signal view_bottle_requested(fairy_id: String)
signal close_reveal_requested
signal mute_toggled
signal fullscreen_toggled

# Live Glade HUD
var _hud_root: Control
var _hud_realm_lbl: Label
var _hud_count_lbl: Label
var _hud_lure_lbl: Label
var _hud_lure_fill: ColorRect
var _hud_score_lbl: Label
var _hud_gal_btn: Button
var _hud_mute_btn: Button
var _callout_lbl: Label
var _callout_t: float = 0.0

# Screens
var _title_root: Control
var _title_shelf_row: HBoxContainer
var _title_prog_lbl: Label
var _title_mute_btn: Button

var _realms_root: Control
var _realms_row: HBoxContainer

var _gallery_root: Control
var _gallery_shelf_row: HBoxContainer
var _gallery_count_lbl: Label

var _viewer_root: Control
var _viewer_img: TextureRect
var _viewer_chrome: Control
var _viewer_rarity_lbl: Label
var _viewer_name_lbl: Label
var _viewer_meta_lbl: Label
var _viewer_quote_lbl: Label
var _viewer_hide_hint: Label
var _viewer_ids: Array[String] = []
var _viewer_idx: int = 0
var _viewer_hidden: bool = false

var _reveal_root: Control
var _rev_img: TextureRect
var _rev_name_lbl: Label
var _rev_rarity_lbl: Label
var _rev_quote_lbl: Label
var _rev_view_btn: Button
var _last_new_fid: String = "fairy_01"

var _tex_open_bottle: Texture2D
var _tex_corked_bottle: Texture2D


func _ready() -> void:
	layer = 10
	_tex_open_bottle = TextureLoader.tex("res://assets/sprites/bottle_open.png")
	_tex_corked_bottle = TextureLoader.tex("res://assets/sprites/bottle_corked.png")
	_build_hud()
	_build_title_screen()
	_build_realms_screen()
	_build_gallery_shelf()
	_build_cg_viewer()
	_build_reveal_modal()
	show_title()


func _process(delta: float) -> void:
	if _callout_t > 0.0:
		_callout_t -= delta
		if _callout_t < 0.6:
			_callout_lbl.modulate.a = clampf(_callout_t / 0.6, 0.0, 1.0)
		if _callout_t <= 0.0:
			_callout_lbl.text = ""


# =============================================================================
# ENCHANTED TWILIGHT APOTHECARY STYLES
# =============================================================================
func _sb(bg: Color, brd: Color, bw: int = 2, rad: int = 12, px: int = 14, py: int = 8) -> StyleBoxFlat:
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
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.09, 0.94))
	l.add_theme_constant_override("outline_size", out_sz)


func _btn(txt: String, kind: String = "violet", min_sz: Vector2 = Vector2(150, 42), fsz: int = 14) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(1.0, 0.98, 0.95))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	var bg := Color(0.24, 0.14, 0.42, 0.94)
	var hov := Color(0.36, 0.22, 0.58, 0.98)
	var brd := Color(0.84, 0.64, 1.0)
	if kind == "gold":
		bg = Color(0.76, 0.50, 0.14, 0.96); hov = Color(0.92, 0.64, 0.18, 1.0); brd = Color(1.0, 0.92, 0.50)
	elif kind == "rose":
		bg = Color(0.72, 0.22, 0.48, 0.96); hov = Color(0.88, 0.30, 0.58, 1.0); brd = Color(1.0, 0.78, 0.90)
	elif kind == "wood":
		bg = Color(0.24, 0.16, 0.12, 0.95); hov = Color(0.36, 0.24, 0.18, 0.98); brd = Color(0.88, 0.70, 0.40)
	elif kind == "dark":
		bg = Color(0.10, 0.08, 0.18, 0.92); hov = Color(0.18, 0.14, 0.30, 0.96); brd = Color(0.58, 0.54, 0.78)
	b.add_theme_stylebox_override("normal", _sb(bg, brd, 2, 10, 12, 6))
	b.add_theme_stylebox_override("hover", _sb(hov, Color(1.0, 0.96, 0.76), 2, 10, 12, 6))
	b.add_theme_stylebox_override("pressed", _sb(bg.darkened(0.22), Color(1.0, 0.96, 0.76), 2, 10, 12, 6))
	b.add_theme_stylebox_override("focus", _sb(hov, Color(1.0, 0.96, 0.76), 2, 10, 12, 6))
	b.pressed.connect(func() -> void: AudioEngine.play("ui_click", 1.0, 0.70))
	return b


# =============================================================================
# 1. LIVE CATCHING HUD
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
	top.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.06, 0.16, 0.86), Color(0.86, 0.68, 1.0, 0.80), 2, 10, 14, 6))
	_hud_root.add_child(top)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	top.add_child(h)

	var lv := VBoxContainer.new()
	lv.custom_minimum_size = Vector2(260, 0)
	lv.add_theme_constant_override("separation", 2)
	h.add_child(lv)

	_hud_realm_lbl = Label.new()
	_lbl(_hud_realm_lbl, 15, Color(1.0, 0.88, 0.56), 3)
	lv.add_child(_hud_realm_lbl)

	_hud_count_lbl = Label.new()
	_lbl(_hud_count_lbl, 12, Color(0.88, 0.86, 1.0), 2)
	lv.add_child(_hud_count_lbl)

	# Nectar Bloom Lure Gauge
	var lure_vb := VBoxContainer.new()
	lure_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lure_vb.add_theme_constant_override("separation", 3)
	h.add_child(lure_vb)

	_hud_lure_lbl = Label.new()
	_hud_lure_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_hud_lure_lbl, 13, Color(1.0, 0.90, 0.44), 3)
	lure_vb.add_child(_hud_lure_lbl)

	var lw := Control.new()
	lw.custom_minimum_size = Vector2(210, 12)
	lure_vb.add_child(lw)
	var lbg := ColorRect.new()
	lbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbg.color = Color(0.14, 0.10, 0.24)
	lw.add_child(lbg)
	_hud_lure_fill = ColorRect.new()
	_hud_lure_fill.anchor_left = 0.0; _hud_lure_fill.anchor_top = 0.0; _hud_lure_fill.anchor_bottom = 1.0; _hud_lure_fill.anchor_right = 0.5
	_hud_lure_fill.color = Color(1.0, 0.82, 0.28)
	lw.add_child(_hud_lure_fill)

	_hud_score_lbl = Label.new()
	_hud_score_lbl.custom_minimum_size = Vector2(150, 0)
	_hud_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl(_hud_score_lbl, 15, Color(1.0, 0.92, 0.58), 3)
	h.add_child(_hud_score_lbl)

	_hud_gal_btn = _btn("🧪 BOTTLES (0/5)", "rose", Vector2(156, 36), 13)
	_hud_gal_btn.pressed.connect(func() -> void: open_gallery_requested.emit())
	h.add_child(_hud_gal_btn)

	var b_rlm: Button = _btn("REALMS", "dark", Vector2(88, 36), 12)
	b_rlm.pressed.connect(func() -> void: open_realms_requested.emit())
	h.add_child(b_rlm)

	_hud_mute_btn = _btn("🔊", "dark", Vector2(40, 36), 13)
	_hud_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	h.add_child(_hud_mute_btn)

	_callout_lbl = Label.new()
	_callout_lbl.anchor_left = 0.5; _callout_lbl.anchor_right = 0.5
	_callout_lbl.offset_left = -460; _callout_lbl.offset_right = 460
	_callout_lbl.offset_top = 74; _callout_lbl.offset_bottom = 108
	_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl(_callout_lbl, 17, Color(1.0, 0.92, 0.44), 4)
	_hud_root.add_child(_callout_lbl)

	var tip := Label.new()
	tip.anchor_left = 0.5; tip.anchor_right = 0.5
	tip.anchor_top = 1.0; tip.anchor_bottom = 1.0
	tip.offset_left = -460; tip.offset_right = 460
	tip.offset_top = -30; tip.offset_bottom = -6
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.text = "Move Mouse to scoop Fairies into the OPEN TOP of your Bottle  ·  LMB: Scoop Surge  ·  RMB / Space: Nectar Lure  ·  Esc: Menu"
	_lbl(tip, 13, Color(0.92, 0.90, 1.0, 0.92), 3)
	_hud_root.add_child(tip)


func update_hud(st: Dictionary) -> void:
	_hud_realm_lbl.text = String(st["realm_name"])
	_hud_count_lbl.text = "Realm Fairies: %d / %d   ·   Shelf: %d / %d" % [
		int(st["realm_caught"]),
		int(st["realm_total"]),
		int(st["total_caught"]),
		int(st["total_fairies"]),
	]
	_hud_gal_btn.text = "🧪 BOTTLES (%d/%d)" % [int(st["total_caught"]), int(st["total_fairies"])]

	var chg: float = float(st["lure_charge"])
	var act: bool = bool(st["lure_active"])
	_hud_lure_fill.anchor_right = 1.0 if act else clampf(chg / 100.0, 0.0, 1.0)
	if act:
		_hud_lure_lbl.text = "🌸 NECTAR BLOOM ACTIVE!!"
		_hud_lure_fill.color = Color(1.0, 0.64, 0.88)
	elif chg >= 100.0:
		_hud_lure_lbl.text = "🌸 NECTAR LURE READY! [RMB / SPACE]"
		_hud_lure_fill.color = Color(1.0, 0.88, 0.30)
	else:
		_hud_lure_lbl.text = "NECTAR LURE: %d%%" % int(chg)
		_hud_lure_fill.color = Color(0.76, 0.64, 1.0)

	var cmb: int = int(st["combo"])
	_hud_score_lbl.text = ("%d PTS  (x%d)" % [int(st["score"]), cmb]) if cmb > 1 else ("%d PTS" % int(st["score"]))


func show_callout(text: String, col: Color) -> void:
	_callout_lbl.text = text
	_lbl(_callout_lbl, 17, col, 4)
	_callout_lbl.modulate.a = 1.0
	_callout_t = 3.2


# =============================================================================
# 2. TITLE SCREEN
# =============================================================================
func _build_title_screen() -> void:
	_title_root = ColorRect.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.color = Color(0.04, 0.03, 0.10, 0.58)
	add_child(_title_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(780, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.05, 0.16, 0.93), Color(1.0, 0.82, 0.44), 3, 18, 28, 22))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var eye := Label.new()
	eye.text = "✦  GALLERY IN BOTTLES  ✦"
	eye.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(eye, 15, Color(1.0, 0.74, 0.90), 3)
	vb.add_child(eye)

	var title := Label.new()
	title.text = "FAIRY COLLECTOR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(title, 44, Color(1.0, 0.90, 0.48), 5)
	vb.add_child(title)

	var desc := Label.new()
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.text = "Hold an enchanted open glass apothecary bottle with your mouse, sweep through moonlit glades\nto scoop fluttering Fairies right into the top of your bottle, and fill your Apothecary Shelf!"
	_lbl(desc, 14, Color(0.94, 0.90, 1.0), 3)
	vb.add_child(desc)

	# Mini Apothecary Bottle Row preview on Title Card
	_title_shelf_row = HBoxContainer.new()
	_title_shelf_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_title_shelf_row.add_theme_constant_override("separation", 12)
	vb.add_child(_title_shelf_row)

	_title_prog_lbl = Label.new()
	_title_prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_title_prog_lbl, 15, Color(0.84, 0.92, 1.0), 3)
	vb.add_child(_title_prog_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 14)
	vb.add_child(bh)

	var b_play: Button = _btn("✨  ENTER ENCHANTED GLADES", "gold", Vector2(280, 50), 16)
	b_play.pressed.connect(func() -> void: open_realms_requested.emit())
	bh.add_child(b_play)

	var b_gal: Button = _btn("🧪  GALLERY IN BOTTLES", "rose", Vector2(260, 50), 16)
	b_gal.pressed.connect(func() -> void: open_gallery_requested.emit())
	bh.add_child(b_gal)

	var uh := HBoxContainer.new()
	uh.alignment = BoxContainer.ALIGNMENT_CENTER
	uh.add_theme_constant_override("separation", 12)
	vb.add_child(uh)

	_title_mute_btn = _btn("AUDIO: ON (M)", "dark", Vector2(180, 38), 13)
	_title_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	uh.add_child(_title_mute_btn)

	var b_fs: Button = _btn("FULLSCREEN (F11)", "dark", Vector2(180, 38), 13)
	b_fs.pressed.connect(func() -> void: fullscreen_toggled.emit())
	uh.add_child(b_fs)


func _refresh_title_bottles() -> void:
	for ch in _title_shelf_row.get_children():
		ch.queue_free()
	for f in FairyData.FAIRIES:
		var fid: String = String(f["id"])
		var caught: bool = FairyData.is_caught(fid)
		var slot := PanelContainer.new()
		slot.custom_minimum_size = Vector2(118, 76)
		slot.add_theme_stylebox_override("panel", _sb(Color(0.10, 0.07, 0.20, 0.94), f["col"] if caught else Color(0.32, 0.30, 0.48), 2, 8, 3, 3))
		_title_shelf_row.add_child(slot)

		var tr := TextureRect.new()
		tr.texture = TextureLoader.tex(String(f["image"])) if caught else _tex_open_bottle
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if caught else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.modulate = Color.WHITE if caught else Color(0.55, 0.68, 0.90, 0.55)
		slot.add_child(tr)

	_title_prog_lbl.text = "APOTHECARY SHELF:  %d / %d BOTTLED FAIRIES COLLECTED   ·   TOTAL SCORE: %d" % [
		FairyData.caught_unique_count(),
		FairyData.FAIRIES.size(),
		FairyData.total_score,
	]


# =============================================================================
# 3. 3 ENCHANTED REALMS SELECT SCREEN
# =============================================================================
func _build_realms_screen() -> void:
	_realms_root = ColorRect.new()
	_realms_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_realms_root.color = Color(0.04, 0.03, 0.10, 0.84)
	_realms_root.visible = false
	add_child(_realms_root)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 42)
	m.add_theme_constant_override("margin_right", 42)
	m.add_theme_constant_override("margin_top", 26)
	m.add_theme_constant_override("margin_bottom", 26)
	_realms_root.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	m.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var b_bk: Button = _btn("← TITLE", "dark", Vector2(130, 42), 14)
	b_bk.pressed.connect(func() -> void: back_to_title_requested.emit())
	hdr.add_child(b_bk)

	var tl := Label.new()
	tl.text = "✨  CHOOSE AN ENCHANTED GLADE  ✨"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(tl, 28, Color(1.0, 0.90, 0.52), 4)
	hdr.add_child(tl)

	var b_gal: Button = _btn("🧪 GALLERY IN BOTTLES", "rose", Vector2(215, 42), 14)
	b_gal.pressed.connect(func() -> void: open_gallery_requested.emit())
	hdr.add_child(b_gal)

	_realms_row = HBoxContainer.new()
	_realms_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_realms_row.add_theme_constant_override("separation", 20)
	vb.add_child(_realms_row)


func _rebuild_realms() -> void:
	for ch in _realms_row.get_children():
		ch.queue_free()
	for i in range(FairyData.REALMS.size()):
		var rm: Dictionary = FairyData.REALMS[i]
		var unlocked: bool = FairyData.is_realm_unlocked(i)
		var acc: Color = rm["accent"]
		var fids: Array = rm["fairy_ids"]
		var caught_n: int = 0
		for fid in fids:
			if FairyData.is_caught(String(fid)):
				caught_n += 1

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.06, 0.16, 0.94), acc if unlocked else Color(0.32, 0.30, 0.44), 3, 14, 18, 16))
		_realms_row.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 10)
		card.add_child(cvb)

		var sub := Label.new()
		sub.text = String(rm["subtitle"])
		_lbl(sub, 12, acc if unlocked else Color(0.62, 0.60, 0.72), 2)
		cvb.add_child(sub)

		var nm := Label.new()
		nm.text = String(rm["name"])
		_lbl(nm, 22, Color(1.0, 0.98, 0.94), 3)
		cvb.add_child(nm)

		# Featured native Fairy Bottle preview
		var lead_f: Dictionary = FairyData.get_fairy(String(fids[0]))
		var lead_caught: bool = FairyData.is_caught(String(fids[0]))
		var pw := PanelContainer.new()
		pw.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pw.custom_minimum_size = Vector2(0, 175)
		pw.add_theme_stylebox_override("panel", _sb(Color(0.04, 0.03, 0.10, 1.0), acc.darkened(0.3), 2, 8, 3, 3))
		cvb.add_child(pw)

		var ptr := TextureRect.new()
		ptr.texture = TextureLoader.tex(String(lead_f["image"]))
		ptr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ptr.modulate = Color.WHITE if lead_caught else Color(0.14, 0.12, 0.26, 0.90)
		pw.add_child(ptr)

		var desc := Label.new()
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.text = String(rm["desc"])
		_lbl(desc, 13, Color(0.90, 0.88, 0.98), 2)
		cvb.add_child(desc)

		var stat := Label.new()
		stat.text = "Bottled from Realm: %d / %d" % [caught_n, fids.size()]
		_lbl(stat, 14, Color(1.0, 0.90, 0.46), 2)
		cvb.add_child(stat)

		var idx_c: int = i
		var b_go: Button = _btn("✨ ENTER GLADE" if unlocked else "🔒 CATCH 1 FAIRY IN REALM %d" % i, "gold" if unlocked else "dark", Vector2(0, 44), 15)
		b_go.disabled = not unlocked
		b_go.pressed.connect(func() -> void: start_realm_requested.emit(idx_c))
		cvb.add_child(b_go)


# =============================================================================
# 4. WOODEN APOTHECARY "GALLERY IN BOTTLES" SHELF & FULL-SCREEN CG VIEWER
# =============================================================================
func _build_gallery_shelf() -> void:
	_gallery_root = ColorRect.new()
	_gallery_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gallery_root.color = Color(0.06, 0.04, 0.09, 0.94)
	_gallery_root.visible = false
	add_child(_gallery_root)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 30)
	m.add_theme_constant_override("margin_right", 30)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 24)
	_gallery_root.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	m.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var b_bk: Button = _btn("← BACK", "dark", Vector2(126, 42), 14)
	b_bk.pressed.connect(func() -> void: gallery_back_requested.emit())
	hdr.add_child(b_bk)

	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(tvb)

	var t_lbl := Label.new()
	t_lbl.text = "🧪  GALLERY IN BOTTLES · APOTHECARY SHELF  🧪"
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(t_lbl, 26, Color(1.0, 0.88, 0.52), 4)
	tvb.add_child(t_lbl)

	_gallery_count_lbl = Label.new()
	_gallery_count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_gallery_count_lbl, 13, Color(0.92, 0.86, 1.0), 3)
	tvb.add_child(_gallery_count_lbl)

	var b_hunt: Button = _btn("✨ CATCH MORE", "gold", Vector2(168, 42), 14)
	b_hunt.pressed.connect(func() -> void: open_realms_requested.emit())
	hdr.add_child(b_hunt)

	# Warm Candlelit Oak Apothecary Shelf Backdrop Frame
	var shelf_frame := PanelContainer.new()
	shelf_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf_frame.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.09, 0.07, 0.96), Color(0.76, 0.56, 0.30), 4, 14, 18, 18))
	vb.add_child(shelf_frame)

	var shelf_vb := VBoxContainer.new()
	shelf_vb.add_theme_constant_override("separation", 10)
	shelf_frame.add_child(shelf_vb)

	_gallery_shelf_row = HBoxContainer.new()
	_gallery_shelf_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gallery_shelf_row.add_theme_constant_override("separation", 14)
	shelf_vb.add_child(_gallery_shelf_row)

	# Solid oak display shelf ledge sitting right underneath the 5 collector bottles!
	var plank := ColorRect.new()
	plank.custom_minimum_size = Vector2(0, 18)
	plank.color = Color(0.38, 0.24, 0.14)
	shelf_vb.add_child(plank)


func _rebuild_gallery_shelf() -> void:
	for ch in _gallery_shelf_row.get_children():
		ch.queue_free()
	_gallery_count_lbl.text = "BOTTLED FAIRIES COLLECTED:  %d / %d   ·   Click any corked Fairy Bottle to inspect full-screen!" % [
		FairyData.caught_unique_count(),
		FairyData.FAIRIES.size(),
	]

	for f in FairyData.FAIRIES:
		var fid: String = String(f["id"])
		var caught: bool = FairyData.is_caught(fid)
		var cnt: int = FairyData.get_catch_count(fid)
		var col: Color = f["col"]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _sb(Color(0.09, 0.06, 0.14, 0.95), col if caught else Color(0.36, 0.32, 0.44), 2, 12, 10, 10))
		_gallery_shelf_row.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var top_h := HBoxContainer.new()
		cvb.add_child(top_h)

		var r_l := Label.new()
		r_l.text = String(f["rarity"])
		_lbl(r_l, 12, col if caught else Color(0.58, 0.56, 0.68), 2)
		top_h.add_child(r_l)

		var c_l := Label.new()
		c_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		c_l.text = ("×%d" % cnt) if caught else "EMPTY"
		_lbl(c_l, 12, Color(1.0, 0.90, 0.54) if caught else Color(0.55, 0.56, 0.68), 2)
		top_h.add_child(c_l)

		# Bottle Display Niche
		var niche := PanelContainer.new()
		niche.size_flags_vertical = Control.SIZE_EXPAND_FILL
		niche.custom_minimum_size = Vector2(0, 260)
		niche.add_theme_stylebox_override("panel", _sb(Color(0.05, 0.04, 0.10, 1.0), col.darkened(0.3) if caught else Color(0.24, 0.22, 0.34), 2, 10, 4, 4))
		cvb.add_child(niche)

		var overlay_box := Control.new()
		overlay_box.set_anchors_preset(Control.PRESET_FULL_RECT)
		niche.add_child(overlay_box)

		if caught:
			var pic := TextureRect.new()
			pic.set_anchors_preset(Control.PRESET_FULL_RECT)
			pic.texture = TextureLoader.tex(String(f["image"]))
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			pic.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					AudioEngine.play("ui_click", 1.0, 0.72)
					view_bottle_requested.emit(fid)
			)
			overlay_box.add_child(pic)

			# Subtle corked glass crest badge in corner so every shelf card screams "Bottled Fairy!"
			var mini_b := TextureRect.new()
			mini_b.texture = _tex_corked_bottle
			mini_b.position = Vector2(6, 6)
			mini_b.size = Vector2(34, 42)
			mini_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			mini_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			mini_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
			overlay_box.add_child(mini_b)
		else:
			var empty_b := TextureRect.new()
			empty_b.set_anchors_preset(Control.PRESET_FULL_RECT)
			empty_b.texture = _tex_open_bottle
			empty_b.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			empty_b.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			empty_b.modulate = Color(0.55, 0.68, 0.90, 0.45)
			overlay_box.add_child(empty_b)

			var ql := Label.new()
			ql.set_anchors_preset(Control.PRESET_FULL_RECT)
			ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			ql.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			ql.text = "🔒\nEMPTY BOTTLE"
			_lbl(ql, 15, Color(0.76, 0.84, 1.0, 0.80), 3)
			overlay_box.add_child(ql)

		var nm := Label.new()
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm.text = String(f["name"]) if caught else "???"
		_lbl(nm, 17, Color(1.0, 0.96, 0.90) if caught else Color(0.62, 0.60, 0.72), 3)
		cvb.add_child(nm)

		var hint := Label.new()
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.text = String(f["title"]) if caught else String(f["hint"])
		_lbl(hint, 11, Color(0.88, 0.86, 0.98) if caught else Color(0.74, 0.72, 0.86), 2)
		cvb.add_child(hint)

		var b_v: Button = _btn("✦ INSPECT BOTTLE" if caught else "UNCAUGHT", "rose" if caught else "dark", Vector2(0, 34), 12)
		b_v.disabled = not caught
		b_v.pressed.connect(func() -> void: view_bottle_requested.emit(fid))
		cvb.add_child(b_v)


func _build_cg_viewer() -> void:
	_viewer_root = ColorRect.new()
	_viewer_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewer_root.color = Color(0.02, 0.015, 0.06, 0.98)
	_viewer_root.visible = false
	add_child(_viewer_root)

	_viewer_img = TextureRect.new()
	_viewer_img.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewer_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_viewer_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_viewer_img.gui_input.connect(func(ev: InputEvent) -> void:
		if _viewer_hidden and ev is InputEventMouseButton and ev.pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			toggle_viewer_chrome()
	)
	_viewer_root.add_child(_viewer_img)

	_viewer_chrome = Control.new()
	_viewer_chrome.set_anchors_preset(Control.PRESET_FULL_RECT)
	_viewer_chrome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewer_root.add_child(_viewer_chrome)

	var top_h := HBoxContainer.new()
	top_h.anchor_left = 0.0; top_h.anchor_right = 1.0
	top_h.offset_left = 20; top_h.offset_right = -20
	top_h.offset_top = 14; top_h.offset_bottom = 58
	_viewer_chrome.add_child(top_h)

	var b_cl: Button = _btn("← BOTTLE SHELF (ESC)", "dark", Vector2(205, 40), 13)
	b_cl.pressed.connect(func() -> void: open_gallery_requested.emit())
	top_h.add_child(b_cl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_h.add_child(sp)

	var b_hd: Button = _btn("HIDE UI (H)", "violet", Vector2(145, 40), 13)
	b_hd.pressed.connect(toggle_viewer_chrome)
	top_h.add_child(b_hd)

	var bot := PanelContainer.new()
	bot.anchor_left = 0.04; bot.anchor_right = 0.96
	bot.anchor_top = 1.0; bot.anchor_bottom = 1.0
	bot.offset_top = -132; bot.offset_bottom = -14
	bot.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.05, 0.16, 0.88), Color(1.0, 0.84, 0.48, 0.92), 2, 12, 18, 10))
	_viewer_chrome.add_child(bot)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 16)
	bot.add_child(bh)

	var b_pr: Button = _btn("◀ PREV", "violet", Vector2(115, 48), 14)
	b_pr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_pr.pressed.connect(func() -> void: step_viewer(-1))
	bh.add_child(b_pr)

	var ivb := VBoxContainer.new()
	ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ivb.add_theme_constant_override("separation", 3)
	bh.add_child(ivb)

	var nh := HBoxContainer.new()
	nh.add_theme_constant_override("separation", 12)
	ivb.add_child(nh)

	_viewer_rarity_lbl = Label.new()
	_lbl(_viewer_rarity_lbl, 15, Color(1.0, 0.84, 0.42), 3)
	nh.add_child(_viewer_rarity_lbl)

	_viewer_name_lbl = Label.new()
	_lbl(_viewer_name_lbl, 22, Color(1.0, 0.98, 0.94), 3)
	nh.add_child(_viewer_name_lbl)

	_viewer_meta_lbl = Label.new()
	_lbl(_viewer_meta_lbl, 13, Color(0.74, 0.92, 1.0), 2)
	ivb.add_child(_viewer_meta_lbl)

	_viewer_quote_lbl = Label.new()
	_viewer_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(_viewer_quote_lbl, 14, Color(1.0, 0.88, 0.96), 2)
	ivb.add_child(_viewer_quote_lbl)

	var b_nx: Button = _btn("NEXT ▶", "violet", Vector2(115, 48), 14)
	b_nx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b_nx.pressed.connect(func() -> void: step_viewer(1))
	bh.add_child(b_nx)

	_viewer_hide_hint = Label.new()
	_viewer_hide_hint.anchor_left = 1.0; _viewer_hide_hint.anchor_right = 1.0
	_viewer_hide_hint.offset_left = -260; _viewer_hide_hint.offset_right = -16
	_viewer_hide_hint.offset_top = 14; _viewer_hide_hint.offset_bottom = 36
	_viewer_hide_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_viewer_hide_hint.text = "Click or press [H] to restore UI"
	_lbl(_viewer_hide_hint, 13, Color(1.0, 1.0, 1.0, 0.55), 2)
	_viewer_hide_hint.visible = false
	_viewer_root.add_child(_viewer_hide_hint)


func open_bottle_viewer(fid: String) -> void:
	_viewer_ids.clear()
	for f in FairyData.FAIRIES:
		var id_s: String = String(f["id"])
		if FairyData.is_caught(id_s):
			_viewer_ids.append(id_s)
	if _viewer_ids.is_empty():
		return
	_viewer_idx = maxi(0, _viewer_ids.find(fid))
	_viewer_hidden = false
	_viewer_chrome.visible = true
	_viewer_hide_hint.visible = false
	_hide_all()
	_viewer_root.visible = true
	_refresh_viewer()


func step_viewer(delta_i: int) -> void:
	if _viewer_ids.is_empty():
		return
	_viewer_idx = (_viewer_idx + delta_i + _viewer_ids.size()) % _viewer_ids.size()
	_refresh_viewer()


func toggle_viewer_chrome() -> void:
	_viewer_hidden = not _viewer_hidden
	_viewer_chrome.visible = not _viewer_hidden
	_viewer_hide_hint.visible = _viewer_hidden


func _refresh_viewer() -> void:
	var fid: String = _viewer_ids[_viewer_idx]
	var f: Dictionary = FairyData.get_fairy(fid)
	_viewer_img.texture = TextureLoader.tex(String(f["image"]))
	_viewer_rarity_lbl.text = "[%s]  (%d / %d)" % [String(f["rarity"]), _viewer_idx + 1, _viewer_ids.size()]
	_lbl(_viewer_rarity_lbl, 15, f["col"], 3)
	_viewer_name_lbl.text = "%s — %s" % [String(f["name"]), String(f["title"])]
	_viewer_meta_lbl.text = "Wing Magic: %s   ·   %s   ·   Caught ×%d" % [String(f["magic"]), String(f["realm_name"]), FairyData.get_catch_count(fid)]
	_viewer_quote_lbl.text = String(f["quote"])


# =============================================================================
# 5. NEW BOTTLED FAIRY CAPTURED REVEAL MODAL
# =============================================================================
func _build_reveal_modal() -> void:
	_reveal_root = ColorRect.new()
	_reveal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reveal_root.color = Color(0.03, 0.02, 0.09, 0.84)
	_reveal_root.visible = false
	add_child(_reveal_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_reveal_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(740, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.09, 0.06, 0.18, 0.96), Color(1.0, 0.86, 0.42), 3, 16, 22, 18))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "✨  NEW BOTTLED FAIRY ADDED TO YOUR GALLERY!  ✨"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(hdr, 22, Color(1.0, 0.90, 0.42), 4)
	vb.add_child(hdr)

	var pw := PanelContainer.new()
	pw.custom_minimum_size = Vector2(540, 304)
	pw.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pw.add_theme_stylebox_override("panel", _sb(Color(0.04, 0.03, 0.10, 1.0), Color(1.0, 0.80, 0.92), 2, 10, 3, 3))
	vb.add_child(pw)

	_rev_img = TextureRect.new()
	_rev_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rev_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pw.add_child(_rev_img)

	var nh := HBoxContainer.new()
	nh.alignment = BoxContainer.ALIGNMENT_CENTER
	nh.add_theme_constant_override("separation", 12)
	vb.add_child(nh)

	_rev_rarity_lbl = Label.new()
	_lbl(_rev_rarity_lbl, 16, Color(1.0, 0.84, 0.36), 3)
	nh.add_child(_rev_rarity_lbl)

	_rev_name_lbl = Label.new()
	_lbl(_rev_name_lbl, 22, Color(1.0, 0.98, 0.94), 3)
	nh.add_child(_rev_name_lbl)

	_rev_quote_lbl = Label.new()
	_rev_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rev_quote_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_rev_quote_lbl, 14, Color(1.0, 0.88, 0.96), 2)
	vb.add_child(_rev_quote_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 12)
	vb.add_child(bh)

	var b_cont: Button = _btn("✨ KEEP SCOOPING", "gold", Vector2(200, 44), 15)
	b_cont.pressed.connect(func() -> void: close_reveal_requested.emit())
	bh.add_child(b_cont)

	_rev_view_btn = _btn("🧪 ADMIRE FULL CG", "rose", Vector2(200, 44), 15)
	_rev_view_btn.pressed.connect(func() -> void: view_bottle_requested.emit(_last_new_fid))
	bh.add_child(_rev_view_btn)

	var b_sh: Button = _btn("APOTHECARY SHELF", "violet", Vector2(180, 44), 14)
	b_sh.pressed.connect(func() -> void: open_gallery_requested.emit())
	bh.add_child(b_sh)


# =============================================================================
# SCREEN STATE MANAGEMENT
# =============================================================================
func _hide_all() -> void:
	_hud_root.visible = false
	_title_root.visible = false
	_realms_root.visible = false
	_gallery_root.visible = false
	_viewer_root.visible = false
	_reveal_root.visible = false


func show_title() -> void:
	_hide_all()
	_refresh_title_bottles()
	_title_root.visible = true


func show_realms() -> void:
	_hide_all()
	_rebuild_realms()
	_realms_root.visible = true


func show_gallery() -> void:
	_hide_all()
	_rebuild_gallery_shelf()
	_gallery_root.visible = true


func show_playing() -> void:
	_hide_all()
	_hud_root.visible = true


func show_new_bottle_reveal(fid: String) -> void:
	_last_new_fid = fid
	var f: Dictionary = FairyData.get_fairy(fid)
	_rev_img.texture = TextureLoader.tex(String(f["image"]))
	_rev_rarity_lbl.text = "[%s]" % String(f["rarity"])
	_lbl(_rev_rarity_lbl, 16, f["col"], 3)
	_rev_name_lbl.text = "%s — %s" % [String(f["name"]), String(f["title"])]
	_rev_quote_lbl.text = String(f["quote"])
	_reveal_root.visible = true


func hide_reveal() -> void:
	_reveal_root.visible = false


func update_mute_buttons(muted: bool) -> void:
	_title_mute_btn.text = "AUDIO: MUTED (M)" if muted else "AUDIO: ON (M)"
	_hud_mute_btn.text = "🔇" if muted else "🔊"
