class_name StudioUI
extends CanvasLayer
## Warm Artisan Pottery Workshop UI for "Clay Pottery Art Studio":
## - Title Screen alongside live spinning 3D showcase amphora
## - 8 Artisan Orders Board with live procedural 2D silhouette previews
## - Sculpting HUD (6 Tools tray, Clay Material shop/picker, Undo/Reset, Ghost toggle, Live Match %)
## - Kiln Firing Banner & 360° Glaze/Pattern Painting Workshop
## - Appraisal Modal & 3D Studio Shelf Browser!

signal open_orders_requested
signal start_free_studio_requested
signal open_shelf_requested
signal start_order_requested(order_idx: int)
signal back_to_title_requested
signal tool_selected(tool_id: int)
signal clay_selected(clay_id: String)
signal glaze_selected(glaze_id: String)
signal pattern_selected(pattern_id: String)
signal glossy_toggled(is_glossy: bool)
signal undo_requested
signal reset_blob_requested
signal ghost_toggled
signal fire_kiln_requested
signal clear_glaze_requested
signal finish_pot_requested
signal appraise_next_requested
signal shelf_step_requested(delta: int)
signal mute_toggled
signal fullscreen_toggled


# Helper Control that draws a crisp golden pottery silhouette preview on each Order Card!
class SilhouettePreview:
	extends Control
	var profile := PackedFloat32Array()
	var pot_height: float = 1.5
	var accent: Color = Color(0.95, 0.72, 0.42)

	func _draw() -> void:
		if profile.is_empty():
			return
		var w: float = size.x
		var h: float = size.y
		var cx: float = w * 0.5
		var draw_h: float = clampf(pot_height / 2.2, 0.42, 0.92) * (h - 16.0)
		var bot_y: float = h - 8.0
		var scale_r: float = minf(w * 0.42, (h - 18.0) * 0.42)
		var pts := PackedVector2Array()
		var n: int = profile.size()
		for i in range(n):
			var u: float = float(i) / float(n - 1)
			pts.append(Vector2(cx - profile[i] * scale_r, bot_y - u * draw_h))
		for i in range(n - 1, -1, -1):
			var u2: float = float(i) / float(n - 1)
			pts.append(Vector2(cx + profile[i] * scale_r, bot_y - u2 * draw_h))
		draw_colored_polygon(pts, Color(accent.r, accent.g, accent.b, 0.34))
		pts.append(pts[0])
		draw_polyline(pts, accent, 2.2, true)


const TOOL_INFO := [
	{"id": 0, "key": "1", "name": "Shape", "hint": "Drag OUT/IN to widen or pinch · Drag UP/DOWN to stretch height!"},
	{"id": 1, "key": "2", "name": "Push In", "hint": "Carve sleek waists, vase necks & narrow chalice stems inward."},
	{"id": 2, "key": "3", "name": "Pull Out", "hint": "Swell plump bellies, flared lips & wide bowls outward."},
	{"id": 3, "key": "4", "name": "Stretch", "hint": "Drag UP or DOWN to raise tall amphoras or flatten shallow bowls."},
	{"id": 4, "key": "5", "name": "Smooth", "hint": "Wet sea-sponge — gently polishes bumps into silky ceramic curves."},
	{"id": 5, "key": "6", "name": "Carve", "hint": "Fine stylus — etches crisp horizontal decorative grooves."},
]

# Top Bar
var _top_bar: PanelContainer
var _top_mode_lbl: Label
var _match_box: HBoxContainer
var _match_lbl: Label
var _match_fill: ColorRect
var _ghost_btn: Button
var _coins_lbl: Label
var _top_mute_btn: Button

# Sculpt HUD
var _sculpt_left: PanelContainer
var _clay_list_vb: VBoxContainer
var _sculpt_bottom: PanelContainer
var _tool_btns: Array[Button] = []
var _tool_hint_lbl: Label

# Firing Banner
var _firing_banner: PanelContainer
var _firing_lbl: Label

# Paint HUD
var _paint_left: PanelContainer
var _glaze_grid: GridContainer
var _pattern_vb: VBoxContainer
var _gloss_btn: Button
var _paint_bottom: PanelContainer

# Title, Orders, Appraise & Shelf Overlays
var _title_root: Control
var _title_coins_lbl: Label
var _title_shelf_btn: Button
var _title_mute_btn: Button

var _orders_root: Control
var _orders_grid: GridContainer
var _orders_coins_lbl: Label

var _appraise_root: Control
var _app_title_lbl: Label
var _app_stars_lbl: Label
var _app_details_lbl: Label
var _app_next_btn: Button

var _shelf_root: Control
var _shelf_title_lbl: Label
var _shelf_meta_lbl: Label
var _shelf_empty_lbl: Label

var _toast_lbl: Label
var _toast_t: float = 0.0
var _active_tool_idx: int = 0
var _active_clay_id: String = "terracotta"
var _active_glaze_id: String = "cobalt"
var _active_pattern_id: String = "solid"
var _is_glossy: bool = true


func _ready() -> void:
	layer = 10
	_build_top_bar()
	_build_sculpt_ui()
	_build_firing_banner()
	_build_paint_ui()
	_build_title_screen()
	_build_orders_screen()
	_build_appraise_modal()
	_build_shelf_hud()
	_build_toast()
	show_title()


func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t < 0.6:
			_toast_lbl.modulate.a = clampf(_toast_t / 0.6, 0.0, 1.0)
		if _toast_t <= 0.0:
			_toast_lbl.text = ""


# =============================================================================
# WARM SUNLIT ARTISAN POTTERY STUDIO STYLES
# =============================================================================
func _sb(bg: Color, brd: Color, bw: int = 2, rad: int = 10, px: int = 12, py: int = 8) -> StyleBoxFlat:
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
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.03, 0.92))
	l.add_theme_constant_override("outline_size", out_sz)


func _btn(txt: String, kind: String = "wood", min_sz: Vector2 = Vector2(120, 38), fsz: int = 14) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(0.98, 0.95, 0.88))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.99, 0.94))
	var bg := Color(0.24, 0.16, 0.11, 0.94)
	var hov := Color(0.36, 0.24, 0.16, 0.98)
	var brd := Color(0.76, 0.56, 0.34)
	if kind == "terracotta":
		bg = Color(0.72, 0.30, 0.16, 0.96); hov = Color(0.86, 0.38, 0.20, 1.0); brd = Color(1.0, 0.82, 0.48)
	elif kind == "gold":
		bg = Color(0.72, 0.50, 0.14, 0.96); hov = Color(0.86, 0.62, 0.18, 1.0); brd = Color(1.0, 0.90, 0.46)
	elif kind == "cobalt":
		bg = Color(0.16, 0.32, 0.58, 0.95); hov = Color(0.24, 0.44, 0.74, 1.0); brd = Color(0.62, 0.84, 1.0)
	elif kind == "dark":
		bg = Color(0.15, 0.11, 0.09, 0.92); hov = Color(0.24, 0.18, 0.14, 0.96); brd = Color(0.54, 0.44, 0.34)
	b.add_theme_stylebox_override("normal", _sb(bg, brd, 2, 8, 10, 6))
	b.add_theme_stylebox_override("hover", _sb(hov, Color(1.0, 0.92, 0.66), 2, 8, 10, 6))
	b.add_theme_stylebox_override("pressed", _sb(bg.darkened(0.22), Color(1.0, 0.92, 0.66), 2, 8, 10, 6))
	b.add_theme_stylebox_override("focus", _sb(hov, Color(1.0, 0.92, 0.66), 2, 8, 10, 6))
	b.pressed.connect(func() -> void: AudioEngine.play("ui_click", 1.0, 0.70))
	return b


# =============================================================================
# TOP STUDIO BAR, SCULPT TRAY, KILN BANNER & PAINT WORKSHOP
# =============================================================================
func _build_top_bar() -> void:
	_top_bar = PanelContainer.new()
	_top_bar.anchor_left = 0.0; _top_bar.anchor_right = 1.0
	_top_bar.offset_left = 12; _top_bar.offset_right = -12
	_top_bar.offset_top = 10; _top_bar.offset_bottom = 64
	_top_bar.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.10, 0.07, 0.90), Color(0.80, 0.60, 0.34, 0.88), 2, 10, 14, 6))
	_top_bar.visible = false
	add_child(_top_bar)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_top_bar.add_child(h)

	var b_home: Button = _btn("← STUDIO", "dark", Vector2(110, 36), 13)
	b_home.pressed.connect(func() -> void: back_to_title_requested.emit())
	h.add_child(b_home)

	_top_mode_lbl = Label.new()
	_top_mode_lbl.custom_minimum_size = Vector2(220, 0)
	_lbl(_top_mode_lbl, 16, Color(1.0, 0.90, 0.66), 3)
	h.add_child(_top_mode_lbl)

	_match_box = HBoxContainer.new()
	_match_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_match_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_match_box.add_theme_constant_override("separation", 10)
	h.add_child(_match_box)

	var m_vb := VBoxContainer.new()
	m_vb.custom_minimum_size = Vector2(270, 0)
	m_vb.add_theme_constant_override("separation", 3)
	_match_box.add_child(m_vb)

	_match_lbl = Label.new()
	_match_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_match_lbl, 13, Color(1.0, 0.88, 0.44), 3)
	m_vb.add_child(_match_lbl)

	var mw := Control.new()
	mw.custom_minimum_size = Vector2(260, 11)
	m_vb.add_child(mw)
	var mbg := ColorRect.new()
	mbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	mbg.color = Color(0.22, 0.16, 0.12)
	mw.add_child(mbg)
	_match_fill = ColorRect.new()
	_match_fill.anchor_left = 0.0; _match_fill.anchor_top = 0.0; _match_fill.anchor_bottom = 1.0; _match_fill.anchor_right = 0.0
	_match_fill.color = Color(0.42, 0.90, 0.56)
	mw.add_child(_match_fill)

	_ghost_btn = _btn("👁 GUIDE: ON", "wood", Vector2(118, 34), 12)
	_ghost_btn.pressed.connect(func() -> void: ghost_toggled.emit())
	_match_box.add_child(_ghost_btn)

	_coins_lbl = Label.new()
	_coins_lbl.custom_minimum_size = Vector2(110, 0)
	_coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl(_coins_lbl, 16, Color(1.0, 0.86, 0.34), 3)
	h.add_child(_coins_lbl)

	_top_mute_btn = _btn("🔊", "dark", Vector2(42, 36), 14)
	_top_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	h.add_child(_top_mute_btn)

	var b_fs: Button = _btn("⛶", "dark", Vector2(42, 36), 14)
	b_fs.pressed.connect(func() -> void: fullscreen_toggled.emit())
	h.add_child(b_fs)


func _build_sculpt_ui() -> void:
	# Left Panel: Clay Materials Selector & Unlock Shop
	_sculpt_left = PanelContainer.new()
	_sculpt_left.position = Vector2(14, 82)
	_sculpt_left.custom_minimum_size = Vector2(215, 0)
	_sculpt_left.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.10, 0.07, 0.88), Color(0.76, 0.56, 0.34, 0.85), 2, 10, 12, 10))
	_sculpt_left.visible = false
	add_child(_sculpt_left)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 8)
	_sculpt_left.add_child(lvb)

	var l_hdr := Label.new()
	l_hdr.text = "CLAY MATERIALS"
	l_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(l_hdr, 14, Color(1.0, 0.86, 0.54), 3)
	lvb.add_child(l_hdr)

	_clay_list_vb = VBoxContainer.new()
	_clay_list_vb.add_theme_constant_override("separation", 6)
	lvb.add_child(_clay_list_vb)

	# Bottom Sculpting Tools Tray (6 classic tools + Undo/Reset + Fire in Kiln!)
	_sculpt_bottom = PanelContainer.new()
	_sculpt_bottom.anchor_left = 0.0; _sculpt_bottom.anchor_right = 1.0
	_sculpt_bottom.anchor_top = 1.0; _sculpt_bottom.anchor_bottom = 1.0
	_sculpt_bottom.offset_left = 14; _sculpt_bottom.offset_right = -14
	_sculpt_bottom.offset_top = -104; _sculpt_bottom.offset_bottom = -12
	_sculpt_bottom.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.10, 0.07, 0.92), Color(0.82, 0.62, 0.36, 0.90), 2, 12, 14, 8))
	_sculpt_bottom.visible = false
	add_child(_sculpt_bottom)

	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 6)
	_sculpt_bottom.add_child(bvb)

	var top_r := HBoxContainer.new()
	top_r.add_theme_constant_override("separation", 8)
	bvb.add_child(top_r)

	_tool_btns.clear()
	for ti in TOOL_INFO:
		var tid: int = int(ti["id"])
		var tb: Button = _btn("[%s] %s" % [String(ti["key"]), String(ti["name"])], "wood", Vector2(118, 42), 13)
		tb.pressed.connect(func() -> void: tool_selected.emit(tid))
		top_r.add_child(tb)
		_tool_btns.append(tb)

	var spc := Control.new()
	spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(spc)

	var b_un: Button = _btn("↶ UNDO", "dark", Vector2(92, 42), 13)
	b_un.pressed.connect(func() -> void: undo_requested.emit())
	top_r.add_child(b_un)

	var b_rst: Button = _btn("↺ BLOB", "dark", Vector2(92, 42), 13)
	b_rst.pressed.connect(func() -> void: reset_blob_requested.emit())
	top_r.add_child(b_rst)

	var b_fire: Button = _btn("🔥 FIRE IN KILN ▶", "terracotta", Vector2(178, 42), 15)
	b_fire.pressed.connect(func() -> void: fire_kiln_requested.emit())
	top_r.add_child(b_fire)

	_tool_hint_lbl = Label.new()
	_tool_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_tool_hint_lbl, 13, Color(0.95, 0.88, 0.74), 2)
	bvb.add_child(_tool_hint_lbl)


func _build_firing_banner() -> void:
	_firing_banner = PanelContainer.new()
	_firing_banner.anchor_left = 0.5; _firing_banner.anchor_right = 0.5
	_firing_banner.anchor_top = 1.0; _firing_banner.anchor_bottom = 1.0
	_firing_banner.offset_left = -260; _firing_banner.offset_right = 260
	_firing_banner.offset_top = -94; _firing_banner.offset_bottom = -28
	_firing_banner.add_theme_stylebox_override("panel", _sb(Color(0.38, 0.12, 0.05, 0.94), Color(1.0, 0.66, 0.22), 3, 12, 20, 10))
	_firing_banner.visible = false
	add_child(_firing_banner)

	_firing_lbl = Label.new()
	_firing_lbl.text = "🔥 FIRING POTTERY IN THE BRICK KILN (1,050°C)..."
	_firing_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_firing_lbl, 18, Color(1.0, 0.88, 0.44), 4)
	_firing_banner.add_child(_firing_lbl)


func _build_paint_ui() -> void:
	# Left Panel: Glaze Swatches + Ceramic Band Patterns
	_paint_left = PanelContainer.new()
	_paint_left.position = Vector2(14, 78)
	_paint_left.custom_minimum_size = Vector2(246, 0)
	_paint_left.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.10, 0.08, 0.90), Color(0.84, 0.64, 0.36, 0.88), 2, 10, 12, 10))
	_paint_left.visible = false
	add_child(_paint_left)

	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 8)
	_paint_left.add_child(pvb)

	var gh := Label.new()
	gh.text = "CERAMIC GLAZES"
	gh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(gh, 14, Color(1.0, 0.88, 0.54), 3)
	pvb.add_child(gh)

	_glaze_grid = GridContainer.new()
	_glaze_grid.columns = 2
	_glaze_grid.add_theme_constant_override("h_separation", 6)
	_glaze_grid.add_theme_constant_override("v_separation", 6)
	pvb.add_child(_glaze_grid)

	var ph := Label.new()
	ph.text = "BAND PATTERNS"
	ph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(ph, 14, Color(1.0, 0.88, 0.54), 3)
	pvb.add_child(ph)

	_pattern_vb = VBoxContainer.new()
	_pattern_vb.add_theme_constant_override("separation", 5)
	pvb.add_child(_pattern_vb)

	# Bottom Paint Controls Bar
	_paint_bottom = PanelContainer.new()
	_paint_bottom.anchor_left = 0.0; _paint_bottom.anchor_right = 1.0
	_paint_bottom.anchor_top = 1.0; _paint_bottom.anchor_bottom = 1.0
	_paint_bottom.offset_left = 276; _paint_bottom.offset_right = -14
	_paint_bottom.offset_top = -78; _paint_bottom.offset_bottom = -14
	_paint_bottom.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.10, 0.07, 0.92), Color(0.84, 0.64, 0.36, 0.90), 2, 12, 14, 8))
	_paint_bottom.visible = false
	add_child(_paint_bottom)

	var pbh := HBoxContainer.new()
	pbh.add_theme_constant_override("separation", 10)
	_paint_bottom.add_child(pbh)

	var phint := Label.new()
	phint.text = "Drag along the spinning pot to paint glaze bands & patterns!"
	phint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl(phint, 14, Color(0.96, 0.90, 0.78), 3)
	pbh.add_child(phint)

	_gloss_btn = _btn("✨ FINISH: GLOSSY", "cobalt", Vector2(158, 42), 13)
	_gloss_btn.pressed.connect(func() -> void:
		_is_glossy = not _is_glossy
		_gloss_btn.text = "✨ FINISH: GLOSSY" if _is_glossy else "🏺 FINISH: MATTE"
		glossy_toggled.emit(_is_glossy)
	)
	pbh.add_child(_gloss_btn)

	var b_clr: Button = _btn("↺ CLEAR", "dark", Vector2(96, 42), 13)
	b_clr.pressed.connect(func() -> void: clear_glaze_requested.emit())
	pbh.add_child(b_clr)

	var b_fin: Button = _btn("✦ FINISH & APPRAISE ▶", "gold", Vector2(204, 42), 15)
	b_fin.pressed.connect(func() -> void: finish_pot_requested.emit())
	pbh.add_child(b_fin)


# =============================================================================
# TITLE SCREEN, ARTISAN ORDERS BOARD, APPRAISAL MODAL & STUDIO SHELF
# =============================================================================
func _build_title_screen() -> void:
	_title_root = Control.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_title_root)

	# Left-aligned warm Artisan Card so the live spinning 3D Amphora shines on the right!
	var card := PanelContainer.new()
	card.position = Vector2(46, 86)
	card.custom_minimum_size = Vector2(476, 540)
	card.add_theme_stylebox_override("panel", _sb(Color(0.12, 0.085, 0.06, 0.92), Color(0.90, 0.68, 0.36), 3, 16, 26, 22))
	_title_root.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var tag := Label.new()
	tag.text = "✦  HANDCRAFTED 3D WHEEL SIMULATOR  ✦"
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(tag, 13, Color(0.96, 0.78, 0.46), 3)
	vb.add_child(tag)

	var title := Label.new()
	title.text = "CLAY POTTERY\nART STUDIO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(title, 38, Color(1.0, 0.90, 0.62), 5)
	vb.add_child(title)

	var desc := Label.new()
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.text = "Shape wet clay blobs on a spinning 3D potter's wheel with 6 tactile tools, fire them in a glowing kiln, glaze them with classic ceramic patterns, fulfill 8 Artisan Orders, and build your personal pottery shelf!"
	_lbl(desc, 14, Color(0.94, 0.88, 0.78), 3)
	vb.add_child(desc)

	_title_coins_lbl = Label.new()
	_title_coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_title_coins_lbl, 16, Color(1.0, 0.86, 0.34), 3)
	vb.add_child(_title_coins_lbl)

	var b_ord: Button = _btn("📜  ARTISAN ORDERS (8 COMMISSIONS)", "terracotta", Vector2(0, 50), 16)
	b_ord.pressed.connect(func() -> void: open_orders_requested.emit())
	vb.add_child(b_ord)

	var b_free: Button = _btn("🏺  FREE CLAY STUDIO (SANDBOX)", "gold", Vector2(0, 48), 16)
	b_free.pressed.connect(func() -> void: start_free_studio_requested.emit())
	vb.add_child(b_free)

	_title_shelf_btn = _btn("🪵  MY STUDIO SHELF (0 POTS)", "cobalt", Vector2(0, 46), 15)
	_title_shelf_btn.pressed.connect(func() -> void: open_shelf_requested.emit())
	vb.add_child(_title_shelf_btn)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	vb.add_child(row)

	_title_mute_btn = _btn("AUDIO: ON (M)", "dark", Vector2(180, 38), 13)
	_title_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	row.add_child(_title_mute_btn)

	var b_fs: Button = _btn("FULLSCREEN (F11)", "dark", Vector2(180, 38), 13)
	b_fs.pressed.connect(func() -> void: fullscreen_toggled.emit())
	row.add_child(b_fs)


func _build_orders_screen() -> void:
	_orders_root = ColorRect.new()
	_orders_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_orders_root.color = Color(0.08, 0.06, 0.04, 0.86)
	_orders_root.visible = false
	add_child(_orders_root)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 36)
	m.add_theme_constant_override("margin_right", 36)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	_orders_root.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	m.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var b_bk: Button = _btn("← STUDIO", "dark", Vector2(126, 40), 14)
	b_bk.pressed.connect(func() -> void: back_to_title_requested.emit())
	hdr.add_child(b_bk)

	var tl := Label.new()
	tl.text = "📜  ARTISAN POTTERY COMMISSIONS"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(tl, 26, Color(1.0, 0.88, 0.50), 4)
	hdr.add_child(tl)

	_orders_coins_lbl = Label.new()
	_orders_coins_lbl.custom_minimum_size = Vector2(130, 0)
	_orders_coins_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl(_orders_coins_lbl, 18, Color(1.0, 0.86, 0.34), 3)
	hdr.add_child(_orders_coins_lbl)

	_orders_grid = GridContainer.new()
	_orders_grid.columns = 4
	_orders_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_orders_grid.add_theme_constant_override("h_separation", 14)
	_orders_grid.add_theme_constant_override("v_separation", 14)
	vb.add_child(_orders_grid)


func _rebuild_orders_grid() -> void:
	for ch in _orders_grid.get_children():
		ch.queue_free()
	_orders_coins_lbl.text = "🪙 %d" % PotteryData.coins

	for i in range(PotteryData.ORDERS.size()):
		var ord: Dictionary = PotteryData.ORDERS[i]
		var stars: int = int(PotteryData.order_stars.get(str(i), 0))
		var best: int = int(PotteryData.order_best_pct.get(str(i), 0))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var brd := Color(1.0, 0.82, 0.36) if stars > 0 else Color(0.72, 0.52, 0.32)
		card.add_theme_stylebox_override("panel", _sb(Color(0.15, 0.10, 0.08, 0.95), brd, 2, 12, 12, 10))
		_orders_grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 5)
		card.add_child(cvb)

		var tr := HBoxContainer.new()
		cvb.add_child(tr)

		var r_lbl := Label.new()
		r_lbl.text = "🪙 %d" % int(ord["reward"])
		r_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lbl(r_lbl, 13, Color(1.0, 0.86, 0.34), 2)
		tr.add_child(r_lbl)

		var st_s: String = ""
		for s in range(3):
			st_s += "★" if s < stars else "☆"
		var stl := Label.new()
		stl.text = st_s
		_lbl(stl, 15, Color(1.0, 0.86, 0.30) if stars > 0 else Color(0.58, 0.48, 0.38), 2)
		tr.add_child(stl)

		var nm := Label.new()
		nm.text = String(ord["name"])
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl(nm, 16, Color(1.0, 0.96, 0.86), 3)
		cvb.add_child(nm)

		# Live procedural 2D silhouette preview of the target pottery shape!
		var sil := SilhouettePreview.new()
		sil.custom_minimum_size = Vector2(0, 108)
		sil.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sil.profile = PotteryData.sample_target_profile(String(ord["shape"]))
		sil.pot_height = float(ord["target_height"])
		sil.accent = Color(1.0, 0.80, 0.40) if stars > 0 else Color(0.92, 0.64, 0.42)
		cvb.add_child(sil)

		var cl := Label.new()
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.text = "%s\n%s" % [String(ord["client"]), ("Best Match: %d%%" % best) if best > 0 else String(ord["note"])]
		_lbl(cl, 11, Color(0.88, 0.82, 0.72), 2)
		cvb.add_child(cl)

		var idx_c: int = i
		var b_go: Button = _btn("🏺 SCULPT THIS ORDER", "terracotta", Vector2(0, 36), 13)
		b_go.pressed.connect(func() -> void: start_order_requested.emit(idx_c))
		cvb.add_child(b_go)


func _build_appraise_modal() -> void:
	_appraise_root = Control.new()
	_appraise_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_appraise_root.visible = false
	add_child(_appraise_root)

	# Right-aligned appraisal plaque so you can admire your rotating finished 3D pot on the left/center!
	var card := PanelContainer.new()
	card.anchor_left = 1.0; card.anchor_right = 1.0
	card.offset_left = -435; card.offset_right = -24
	card.offset_top = 110; card.offset_bottom = 590
	card.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.095, 0.07, 0.94), Color(1.0, 0.84, 0.36), 3, 14, 22, 18))
	_appraise_root.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_app_title_lbl = Label.new()
	_app_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_app_title_lbl, 24, Color(1.0, 0.90, 0.44), 4)
	vb.add_child(_app_title_lbl)

	_app_stars_lbl = Label.new()
	_app_stars_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_app_stars_lbl, 34, Color(1.0, 0.86, 0.28), 4)
	vb.add_child(_app_stars_lbl)

	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", _sb(Color(0.18, 0.13, 0.09, 0.92), Color(0.68, 0.52, 0.34), 1, 8, 14, 10))
	vb.add_child(box)

	_app_details_lbl = Label.new()
	_app_details_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_app_details_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_app_details_lbl, 15, Color(0.96, 0.92, 0.84), 2)
	box.add_child(_app_details_lbl)

	var saved_note := Label.new()
	saved_note.text = "✦ Automatically displayed on your Studio Shelf!"
	saved_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(saved_note, 13, Color(0.54, 0.94, 0.70), 2)
	vb.add_child(saved_note)

	_app_next_btn = _btn("📜 NEXT COMMISSION ▶", "terracotta", Vector2(0, 46), 15)
	_app_next_btn.pressed.connect(func() -> void: appraise_next_requested.emit())
	vb.add_child(_app_next_btn)

	var b_sh: Button = _btn("🪵 VIEW STUDIO SHELF", "cobalt", Vector2(0, 42), 14)
	b_sh.pressed.connect(func() -> void: open_shelf_requested.emit())
	vb.add_child(b_sh)

	var b_hm: Button = _btn("← BACK TO STUDIO MENU", "dark", Vector2(0, 40), 14)
	b_hm.pressed.connect(func() -> void: back_to_title_requested.emit())
	vb.add_child(b_hm)


func _build_shelf_hud() -> void:
	_shelf_root = Control.new()
	_shelf_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shelf_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf_root.visible = false
	add_child(_shelf_root)

	_shelf_empty_lbl = Label.new()
	_shelf_empty_lbl.anchor_left = 0.5; _shelf_empty_lbl.anchor_right = 0.5
	_shelf_empty_lbl.anchor_top = 0.5; _shelf_empty_lbl.anchor_bottom = 0.5
	_shelf_empty_lbl.offset_left = -280; _shelf_empty_lbl.offset_right = 280
	_shelf_empty_lbl.offset_top = -30; _shelf_empty_lbl.offset_bottom = 30
	_shelf_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shelf_empty_lbl.text = "Your Studio Shelf is empty — sculpt & fire your first piece of pottery!"
	_lbl(_shelf_empty_lbl, 20, Color(1.0, 0.90, 0.68), 4)
	_shelf_root.add_child(_shelf_empty_lbl)

	var bot := PanelContainer.new()
	bot.anchor_left = 0.5; bot.anchor_right = 0.5
	bot.anchor_top = 1.0; bot.anchor_bottom = 1.0
	bot.offset_left = -360; bot.offset_right = 360
	bot.offset_top = -102; bot.offset_bottom = -16
	bot.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.10, 0.07, 0.92), Color(0.88, 0.68, 0.36), 2, 12, 18, 10))
	_shelf_root.add_child(bot)

	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 14)
	bot.add_child(bh)

	var bp: Button = _btn("◀ PREV POT", "wood", Vector2(128, 46), 14)
	bp.pressed.connect(func() -> void: shelf_step_requested.emit(-1))
	bh.add_child(bp)

	var ivb := VBoxContainer.new()
	ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ivb.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_child(ivb)

	_shelf_title_lbl = Label.new()
	_shelf_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_shelf_title_lbl, 18, Color(1.0, 0.90, 0.54), 3)
	ivb.add_child(_shelf_title_lbl)

	_shelf_meta_lbl = Label.new()
	_shelf_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_shelf_meta_lbl, 13, Color(0.92, 0.88, 0.78), 2)
	ivb.add_child(_shelf_meta_lbl)

	var bn: Button = _btn("NEXT POT ▶", "wood", Vector2(128, 46), 14)
	bn.pressed.connect(func() -> void: shelf_step_requested.emit(1))
	bh.add_child(bn)


func _build_toast() -> void:
	_toast_lbl = Label.new()
	_toast_lbl.anchor_left = 0.5; _toast_lbl.anchor_right = 0.5
	_toast_lbl.offset_left = -360; _toast_lbl.offset_right = 360
	_toast_lbl.offset_top = 74; _toast_lbl.offset_bottom = 110
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl(_toast_lbl, 18, Color(1.0, 0.90, 0.44), 4)
	add_child(_toast_lbl)


# =============================================================================
# DYNAMIC REFRESH & SCREEN MANAGEMENT
# =============================================================================
func _hide_all() -> void:
	_top_bar.visible = false
	_sculpt_left.visible = false
	_sculpt_bottom.visible = false
	_firing_banner.visible = false
	_paint_left.visible = false
	_paint_bottom.visible = false
	_title_root.visible = false
	_orders_root.visible = false
	_appraise_root.visible = false
	_shelf_root.visible = false


func show_toast(txt: String, col: Color = Color(1.0, 0.90, 0.44)) -> void:
	_toast_lbl.text = txt
	_lbl(_toast_lbl, 18, col, 4)
	_toast_lbl.modulate.a = 1.0
	_toast_t = 2.6


func refresh_coins() -> void:
	_coins_lbl.text = "🪙 %d" % PotteryData.coins
	_title_coins_lbl.text = "STUDIO COINS: 🪙 %d   ·   ORDERS COMPLETED: %d / %d" % [
		PotteryData.coins,
		PotteryData.order_stars.size(),
		PotteryData.ORDERS.size(),
	]
	_title_shelf_btn.text = "🪵  MY STUDIO SHELF (%d POTS)" % PotteryData.shelf_pots.size()


func update_mute_buttons(muted: bool) -> void:
	_title_mute_btn.text = "AUDIO: MUTED (M)" if muted else "AUDIO: ON (M)"
	_top_mute_btn.text = "🔇" if muted else "🔊"


func show_title() -> void:
	_hide_all()
	refresh_coins()
	_title_root.visible = true


func show_orders() -> void:
	_hide_all()
	_rebuild_orders_grid()
	_orders_root.visible = true


func show_sculpt_hud(mode_title: String, is_order: bool, clay_id: String) -> void:
	_hide_all()
	_active_clay_id = clay_id
	_top_bar.visible = true
	_top_mode_lbl.text = mode_title
	_match_box.visible = is_order
	_sculpt_left.visible = true
	_sculpt_bottom.visible = true
	refresh_coins()
	_rebuild_clay_buttons()
	set_selected_tool(0)


func show_firing_hud() -> void:
	_sculpt_left.visible = false
	_sculpt_bottom.visible = false
	_firing_banner.visible = true


func show_paint_hud(glaze_id: String, pattern_id: String, is_gloss: bool) -> void:
	_active_glaze_id = glaze_id
	_active_pattern_id = pattern_id
	_is_glossy = is_gloss
	_firing_banner.visible = false
	_match_box.visible = false
	_paint_left.visible = true
	_paint_bottom.visible = true
	_gloss_btn.text = "✨ FINISH: GLOSSY" if _is_glossy else "🏺 FINISH: MATTE"
	refresh_coins()
	_rebuild_glaze_and_pattern_buttons()


func show_appraise_modal(pot_name: String, is_order: bool, match_pct: int, stars: int, earned: int, has_next_order: bool) -> void:
	_paint_left.visible = false
	_paint_bottom.visible = false
	_appraise_root.visible = true
	refresh_coins()

	_app_title_lbl.text = "✦ %s COMPLETE! ✦" % pot_name.to_upper()
	var st_s: String = ""
	for s in range(3):
		st_s += "★ " if s < stars else "☆ "
	_app_stars_lbl.text = st_s.strip_edges()

	var metric_lbl: String = "ORDER SHAPE MATCH: %d%%" % match_pct if is_order else "SCULPTURAL ELEGANCE: %d%%" % match_pct
	_app_details_lbl.text = "%s\n\nAPPRAISED VALUE EARNED:\n+🪙 %d STUDIO COINS\n\nTotal Treasury: 🪙 %d" % [
		metric_lbl,
		earned,
		PotteryData.coins,
	]
	_app_next_btn.text = "📜 NEXT COMMISSION ▶" if has_next_order else "🏺 SCULPT ANOTHER POT ▶"


func show_shelf_hud(pot: Dictionary, idx: int, total: int) -> void:
	_hide_all()
	_top_bar.visible = true
	_top_mode_lbl.text = "🪵 MY STUDIO POTTERY SHELF"
	_match_box.visible = false
	refresh_coins()
	_shelf_root.visible = true
	if total <= 0:
		_shelf_empty_lbl.visible = true
		_shelf_title_lbl.text = "NO POTS YET"
		_shelf_meta_lbl.text = "Complete an Artisan Order or Free Studio pot to fill your shelf!"
	else:
		_shelf_empty_lbl.visible = false
		_shelf_title_lbl.text = "%s  (%d / %d)" % [String(pot.get("title", "Handcrafted Pot")), idx + 1, total]
		var c_nm: String = String(PotteryData.get_clay(String(pot.get("clay_id", "terracotta")))["name"])
		_shelf_meta_lbl.text = "Clay: %s   ·   Match/Elegance: %d%%   ·   Appraised: 🪙 %d" % [
			c_nm,
			int(pot.get("match_pct", 80)),
			int(pot.get("value", 100)),
		]


func set_selected_tool(tool_id: int) -> void:
	_active_tool_idx = clampi(tool_id, 0, _tool_btns.size() - 1)
	for i in range(_tool_btns.size()):
		var is_sel: bool = (i == _active_tool_idx)
		_tool_btns[i].add_theme_stylebox_override(
			"normal",
			_sb(Color(0.72, 0.34, 0.16, 0.98) if is_sel else Color(0.24, 0.16, 0.11, 0.92),
				Color(1.0, 0.88, 0.44) if is_sel else Color(0.68, 0.50, 0.32), 2, 8, 10, 6)
		)
	_tool_hint_lbl.text = String(TOOL_INFO[_active_tool_idx]["hint"])


func update_match_meter(pct: int, cur_h: float, tgt_h: float) -> void:
	_match_lbl.text = "SHAPE MATCH: %d%%   ·   HEIGHT %.2f / %.2f" % [pct, cur_h, tgt_h]
	_match_fill.anchor_right = clampf(float(pct) / 100.0, 0.0, 1.0)
	if pct >= 85:
		_match_fill.color = Color(0.36, 0.94, 0.56)
	elif pct >= 65:
		_match_fill.color = Color(1.0, 0.84, 0.30)
	else:
		_match_fill.color = Color(0.95, 0.52, 0.28)


func set_ghost_label(is_on: bool) -> void:
	_ghost_btn.text = "👁 GUIDE: ON" if is_on else "👁 GUIDE: OFF"


func _rebuild_clay_buttons() -> void:
	for ch in _clay_list_vb.get_children():
		ch.queue_free()
	for c in PotteryData.CLAYS:
		var cid: String = String(c["id"])
		var unlocked: bool = PotteryData.is_clay_unlocked(cid)
		var sel: bool = (cid == _active_clay_id)
		var txt: String = String(c["name"]) if unlocked else "🔒 %s (%d🪙)" % [String(c["name"]), int(c["cost"])]
		var b: Button = _btn(txt, "terracotta" if sel else ("wood" if unlocked else "dark"), Vector2(0, 38), 12)
		b.pressed.connect(func() -> void: clay_selected.emit(cid))
		_clay_list_vb.add_child(b)


func _rebuild_glaze_and_pattern_buttons() -> void:
	for ch in _glaze_grid.get_children():
		ch.queue_free()
	for g in PotteryData.GLAZES:
		var gid: String = String(g["id"])
		var unlocked: bool = PotteryData.is_glaze_unlocked(gid)
		var sel: bool = (gid == _active_glaze_id)
		var col: Color = g["col"]
		var txt: String = String(g["name"]) if unlocked else "🔒 %d🪙" % int(g["cost"])
		var b: Button = _btn(txt, "wood", Vector2(106, 36), 11)
		b.add_theme_stylebox_override("normal", _sb(col.darkened(0.18 if unlocked else 0.55), Color(1.0, 0.94, 0.56) if sel else Color(0.70, 0.62, 0.52), 3 if sel else 1, 6, 6, 4))
		b.pressed.connect(func() -> void: glaze_selected.emit(gid))
		_glaze_grid.add_child(b)

	for ch2 in _pattern_vb.get_children():
		ch2.queue_free()
	for p in PotteryData.PATTERNS:
		var pid: String = String(p["id"])
		var unlocked2: bool = PotteryData.is_pattern_unlocked(pid)
		var sel2: bool = (pid == _active_pattern_id)
		var txt2: String = String(p["name"]) if unlocked2 else "🔒 %s (%d🪙)" % [String(p["name"]), int(p["cost"])]
		var b2: Button = _btn(txt2, "cobalt" if sel2 else ("wood" if unlocked2 else "dark"), Vector2(0, 32), 12)
		b2.pressed.connect(func() -> void: pattern_selected.emit(pid))
		_pattern_vb.add_child(b2)
