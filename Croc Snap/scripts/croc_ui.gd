class_name CrocUI
extends CanvasLayer
## Cartoon Bayou HUD, Title Screen, 4-Stage Select, Seafood Boil Feast Clear Modal,
## Retry Modal & Pause Menu for "Croc Snap".

signal open_levels_requested
signal start_level_requested(lvl_idx: int)
signal back_to_title_requested
signal retry_requested
signal next_level_requested
signal pause_requested
signal resume_requested
signal mute_toggled
signal fullscreen_toggled

# Live HUD
var _hud_root: Control
var _hud_stage_lbl: Label
var _hud_hp_lbl: Label
var _hud_shrimp_lbl: Label
var _hud_prog_fill: ColorRect
var _hud_prawn_lbl: Label
var _hud_score_lbl: Label
var _hud_mute_btn: Button
var _callout_lbl: Label
var _callout_t: float = 0.0

# Overlays
var _title_root: Control
var _title_stats_lbl: Label
var _title_mute_btn: Button

var _levels_root: Control
var _levels_grid: GridContainer

var _pause_root: Control
var _pause_mute_btn: Button

var _clear_root: Control
var _clr_title_lbl: Label
var _clr_sub_lbl: Label
var _clr_stats_lbl: Label
var _clr_next_btn: Button

var _fail_root: Control
var _fail_stats_lbl: Label


func _ready() -> void:
	layer = 10
	_build_hud()
	_build_title()
	_build_levels()
	_build_pause()
	_build_clear()
	_build_fail()
	show_title()


func _process(delta: float) -> void:
	if _callout_t > 0.0:
		_callout_t -= delta
		if _callout_t < 0.6:
			_callout_lbl.modulate.a = clampf(_callout_t / 0.6, 0.0, 1.0)
		if _callout_t <= 0.0:
			_callout_lbl.text = ""


# =============================================================================
# WARM BAYOU CAJUN CARTOON STYLES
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
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.09, 0.05, 0.94))
	l.add_theme_constant_override("outline_size", out_sz)


func _btn(txt: String, kind: String = "green", min_sz: Vector2 = Vector2(150, 42), fsz: int = 15) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", fsz)
	b.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	var bg := Color(0.18, 0.48, 0.24, 0.96)
	var hov := Color(0.24, 0.62, 0.32, 1.0)
	var brd := Color(0.68, 0.96, 0.56)
	if kind == "cajun":
		bg = Color(0.82, 0.34, 0.16, 0.96); hov = Color(0.96, 0.44, 0.20, 1.0); brd = Color(1.0, 0.88, 0.44)
	elif kind == "gold":
		bg = Color(0.76, 0.54, 0.12, 0.96); hov = Color(0.92, 0.68, 0.16, 1.0); brd = Color(1.0, 0.94, 0.54)
	elif kind == "dark":
		bg = Color(0.10, 0.16, 0.12, 0.92); hov = Color(0.18, 0.26, 0.20, 0.96); brd = Color(0.56, 0.72, 0.58)
	b.add_theme_stylebox_override("normal", _sb(bg, brd, 2, 10, 12, 6))
	b.add_theme_stylebox_override("hover", _sb(hov, Color(1.0, 0.96, 0.72), 2, 10, 12, 6))
	b.add_theme_stylebox_override("pressed", _sb(bg.darkened(0.22), Color(1.0, 0.96, 0.72), 2, 10, 12, 6))
	b.add_theme_stylebox_override("focus", _sb(hov, Color(1.0, 0.96, 0.72), 2, 10, 12, 6))
	b.pressed.connect(func() -> void: AudioEngine.play("ui_click", 1.0, 0.72))
	return b


# =============================================================================
# 1. LIVE BAYOU HUD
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
	top.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.16, 0.12, 0.88), Color(0.96, 0.78, 0.34, 0.90), 2, 10, 14, 6))
	_hud_root.add_child(top)

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	top.add_child(h)

	var lv := VBoxContainer.new()
	lv.custom_minimum_size = Vector2(225, 0)
	lv.add_theme_constant_override("separation", 2)
	h.add_child(lv)

	_hud_stage_lbl = Label.new()
	_lbl(_hud_stage_lbl, 14, Color(1.0, 0.90, 0.46), 3)
	lv.add_child(_hud_stage_lbl)

	_hud_hp_lbl = Label.new()
	_lbl(_hud_hp_lbl, 17, Color(1.0, 0.42, 0.46), 3)
	lv.add_child(_hud_hp_lbl)

	_hud_shrimp_lbl = Label.new()
	_hud_shrimp_lbl.custom_minimum_size = Vector2(150, 0)
	_lbl(_hud_shrimp_lbl, 18, Color(1.0, 0.68, 0.70), 3)
	h.add_child(_hud_shrimp_lbl)

	# Progress to Bayou Seafood Boil Pot!
	var pvb := VBoxContainer.new()
	pvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pvb.add_theme_constant_override("separation", 3)
	h.add_child(pvb)

	var pl := Label.new()
	pl.text = "🐊  DIST TO SEAFOOD BOIL POT  🍲"
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(pl, 12, Color(0.88, 0.96, 0.86), 2)
	pvb.add_child(pl)

	var pw := Control.new()
	pw.custom_minimum_size = Vector2(210, 12)
	pvb.add_child(pw)
	var pbg := ColorRect.new()
	pbg.set_anchors_preset(Control.PRESET_FULL_RECT)
	pbg.color = Color(0.12, 0.22, 0.16)
	pw.add_child(pbg)
	_hud_prog_fill = ColorRect.new()
	_hud_prog_fill.anchor_left = 0.0; _hud_prog_fill.anchor_top = 0.0; _hud_prog_fill.anchor_bottom = 1.0; _hud_prog_fill.anchor_right = 0.0
	_hud_prog_fill.color = Color(0.46, 0.94, 0.52)
	pw.add_child(_hud_prog_fill)

	_hud_prawn_lbl = Label.new()
	_hud_prawn_lbl.custom_minimum_size = Vector2(115, 0)
	_hud_prawn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl(_hud_prawn_lbl, 16, Color(1.0, 0.90, 0.34), 3)
	h.add_child(_hud_prawn_lbl)

	_hud_score_lbl = Label.new()
	_hud_score_lbl.custom_minimum_size = Vector2(118, 0)
	_hud_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl(_hud_score_lbl, 15, Color(0.95, 0.98, 0.92), 3)
	h.add_child(_hud_score_lbl)

	var b_p: Button = _btn("PAUSE", "dark", Vector2(76, 36), 12)
	b_p.pressed.connect(func() -> void: pause_requested.emit())
	h.add_child(b_p)

	_hud_mute_btn = _btn("🔊", "dark", Vector2(40, 36), 13)
	_hud_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	h.add_child(_hud_mute_btn)

	_callout_lbl = Label.new()
	_callout_lbl.anchor_left = 0.5; _callout_lbl.anchor_right = 0.5
	_callout_lbl.offset_left = -480; _callout_lbl.offset_right = 480
	_callout_lbl.offset_top = 74; _callout_lbl.offset_bottom = 108
	_callout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lbl(_callout_lbl, 16, Color(1.0, 0.92, 0.44), 4)
	_hud_root.add_child(_callout_lbl)

	var tip := Label.new()
	tip.anchor_left = 0.5; tip.anchor_right = 0.5
	tip.anchor_top = 1.0; tip.anchor_bottom = 1.0
	tip.offset_left = -540; tip.offset_right = 540
	tip.offset_top = -28; tip.offset_bottom = -6
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.text = "A/D: Run  ·  Space: Jump & Tail-Whip Double Jump  ·  J / LMB: Chomp Bite  ·  Shift / K / RMB: Lunge Snap  ·  S / Down (Air): Belly-Flop Pound  ·  R: Retry"
	_lbl(tip, 12, Color(0.96, 0.98, 0.90, 0.92), 3)
	_hud_root.add_child(tip)


func update_hud(st: Dictionary) -> void:
	_hud_stage_lbl.text = String(st["level_name"])
	var hp: int = int(st["hp"])
	var max_hp: int = int(st["max_hp"])
	var hs: String = ""
	for i in range(max_hp):
		hs += "♥ " if i < hp else "♡ "
	_hud_hp_lbl.text = hs.strip_edges()

	var sh: int = int(st["shrimp"])
	var goal: int = int(st["shrimp_goal"])
	_hud_shrimp_lbl.text = "🦐 %d / %d" % [sh, goal]
	_lbl(_hud_shrimp_lbl, 18, Color(1.0, 0.92, 0.36) if sh >= goal else Color(1.0, 0.68, 0.70), 3)
	_hud_prog_fill.anchor_right = clampf(float(st["progress"]), 0.0, 1.0)
	_hud_prawn_lbl.text = "👑 %d / 3" % int(st["prawns"])
	_hud_score_lbl.text = "%d PTS" % int(st["score"])


func show_callout(txt: String, col: Color) -> void:
	_callout_lbl.text = txt
	_lbl(_callout_lbl, 16, col, 4)
	_callout_lbl.modulate.a = 1.0
	_callout_t = 3.2


# =============================================================================
# 2. TITLE, 4-STAGE BAYOU SELECT, PAUSE, BOIL FEAST CLEAR & FAIL MODALS
# =============================================================================
func _build_title() -> void:
	_title_root = ColorRect.new()
	_title_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.color = Color(0.05, 0.10, 0.07, 0.58)
	add_child(_title_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(760, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.16, 0.11, 0.94), Color(1.0, 0.82, 0.32), 3, 18, 28, 22))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	# Fun Cartoon Crest: Chef Chompy + Title + Bubbling Seafood Boil Pot!
	var crest := HBoxContainer.new()
	crest.alignment = BoxContainer.ALIGNMENT_CENTER
	crest.add_theme_constant_override("separation", 18)
	vb.add_child(crest)

	var ic_croc := TextureRect.new()
	ic_croc.texture = TextureLoader.tex("res://assets/sprites/croc_bite.png")
	ic_croc.custom_minimum_size = Vector2(118, 92)
	ic_croc.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_croc.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.add_child(ic_croc)

	var tvb := VBoxContainer.new()
	tvb.alignment = BoxContainer.ALIGNMENT_CENTER
	crest.add_child(tvb)

	var eye := Label.new()
	eye.text = "✦  BAYOU SEAFOOD BOIL PLATFORMER  ✦"
	eye.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(eye, 13, Color(0.56, 0.98, 0.62), 3)
	tvb.add_child(eye)

	var title := Label.new()
	title.text = "CROC SNAP!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(title, 48, Color(1.0, 0.88, 0.32), 5)
	tvb.add_child(title)

	var ic_pot := TextureRect.new()
	ic_pot.texture = TextureLoader.tex("res://assets/sprites/boil_pot.png")
	ic_pot.custom_minimum_size = Vector2(102, 102)
	ic_pot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_pot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	crest.add_child(ic_pot)

	var desc := Label.new()
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.text = "Help Chef Chompy the Bayou Crocodile CHOMP crates & crabs, TAIL-WHIP double jump, LUNGE SNAP dash,\nBELLY-FLOP ground-pound, and SWIM across 4 Bayou stages to gather shrimp for his friends' Seafood Boil!"
	_lbl(desc, 14, Color(0.94, 0.98, 0.90), 3)
	vb.add_child(desc)

	_title_stats_lbl = Label.new()
	_title_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_title_stats_lbl, 15, Color(1.0, 0.78, 0.72), 3)
	vb.add_child(_title_stats_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 14)
	vb.add_child(bh)

	var b_go: Button = _btn("🐊  PLAY BAYOU LEVELS (4 STAGES)", "cajun", Vector2(310, 52), 17)
	b_go.pressed.connect(func() -> void: open_levels_requested.emit())
	bh.add_child(b_go)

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


func _build_levels() -> void:
	_levels_root = ColorRect.new()
	_levels_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_levels_root.color = Color(0.05, 0.10, 0.08, 0.84)
	_levels_root.visible = false
	add_child(_levels_root)

	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 42); m.add_theme_constant_override("margin_right", 42)
	m.add_theme_constant_override("margin_top", 24); m.add_theme_constant_override("margin_bottom", 24)
	_levels_root.add_child(m)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 16)
	m.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)

	var b_bk: Button = _btn("← TITLE", "dark", Vector2(128, 42), 14)
	b_bk.pressed.connect(func() -> void: back_to_title_requested.emit())
	hdr.add_child(b_bk)

	var tl := Label.new()
	tl.text = "🐊  CHOOSE YOUR BAYOU STAGE  🍲"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(tl, 28, Color(1.0, 0.90, 0.42), 4)
	hdr.add_child(tl)

	var sp := Control.new(); sp.custom_minimum_size = Vector2(128, 0); hdr.add_child(sp)

	_levels_grid = GridContainer.new()
	_levels_grid.columns = 2
	_levels_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_levels_grid.add_theme_constant_override("h_separation", 18)
	_levels_grid.add_theme_constant_override("v_separation", 16)
	vb.add_child(_levels_grid)


func _rebuild_levels() -> void:
	for ch in _levels_grid.get_children():
		ch.queue_free()
	for i in range(CrocData.LEVELS.size()):
		var lv: Dictionary = CrocData.LEVELS[i]
		var unlocked: bool = CrocData.is_level_unlocked(i)
		var rec: Dictionary = CrocData.get_record(i)
		var acc: Color = lv["accent"]

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.16, 0.12, 0.95), acc if unlocked else Color(0.28, 0.36, 0.30), 3, 14, 18, 14))
		_levels_grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 8)
		card.add_child(cvb)

		var tr := HBoxContainer.new()
		cvb.add_child(tr)

		var sl := Label.new()
		sl.text = String(lv["subtitle"])
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_lbl(sl, 13, acc if unlocked else Color(0.56, 0.64, 0.58), 2)
		tr.add_child(sl)

		var pl := Label.new()
		var pr_n: int = int(rec.get("best_prawns", 0))
		pl.text = ("👑 %d / 3" % pr_n) if unlocked else "🔒 LOCKED"
		_lbl(pl, 15, Color(1.0, 0.90, 0.34) if pr_n > 0 else Color(0.68, 0.76, 0.70), 2)
		tr.add_child(pl)

		var nm := Label.new()
		nm.text = String(lv["name"])
		_lbl(nm, 22, Color(1.0, 0.98, 0.92), 3)
		cvb.add_child(nm)

		var dl := Label.new()
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		dl.text = String(lv["desc"])
		_lbl(dl, 13, Color(0.88, 0.95, 0.88), 2)
		cvb.add_child(dl)

		var meta := Label.new()
		var b_sh: int = int(rec.get("best_shrimp", 0))
		meta.text = "Boil Goal: 🦐 %d+ Shrimp   ·   Best Haul: 🦐 %d   ·   Best Score: %d" % [int(lv["shrimp_goal"]), b_sh, int(rec.get("best_score", 0))]
		_lbl(meta, 12, Color(1.0, 0.84, 0.62), 2)
		cvb.add_child(meta)

		var idx_c: int = i
		var b_go: Button = _btn("🐊 PLAY LEVEL %d!" % (i + 1) if unlocked else "🔒 COMPLETE LEVEL %d FIRST" % i, "cajun" if unlocked else "dark", Vector2(0, 44), 15)
		b_go.disabled = not unlocked
		b_go.pressed.connect(func() -> void: start_level_requested.emit(idx_c))
		cvb.add_child(b_go)


func _build_pause() -> void:
	_pause_root = ColorRect.new()
	_pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.color = Color(0.04, 0.08, 0.06, 0.78)
	_pause_root.visible = false
	add_child(_pause_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(340, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.16, 0.12, 0.96), Color(1.0, 0.84, 0.34), 3, 14, 22, 18))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "BAYOU PAUSED"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(hdr, 24, Color(1.0, 0.90, 0.42), 4)
	vb.add_child(hdr)

	var b1: Button = _btn("RESUME (ESC)", "cajun", Vector2(260, 42), 15)
	b1.pressed.connect(func() -> void: resume_requested.emit())
	vb.add_child(b1)

	var b2: Button = _btn("RETRY STAGE (R)", "green", Vector2(260, 42), 14)
	b2.pressed.connect(func() -> void: retry_requested.emit())
	vb.add_child(b2)

	var b3: Button = _btn("LEVEL SELECT", "dark", Vector2(260, 40), 14)
	b3.pressed.connect(func() -> void: open_levels_requested.emit())
	vb.add_child(b3)

	_pause_mute_btn = _btn("AUDIO: ON (M)", "dark", Vector2(260, 40), 14)
	_pause_mute_btn.pressed.connect(func() -> void: mute_toggled.emit())
	vb.add_child(_pause_mute_btn)

	var b5: Button = _btn("FULLSCREEN (F11)", "dark", Vector2(260, 40), 14)
	b5.pressed.connect(func() -> void: fullscreen_toggled.emit())
	vb.add_child(b5)


func _build_clear() -> void:
	_clear_root = ColorRect.new()
	_clear_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clear_root.color = Color(0.05, 0.10, 0.07, 0.84)
	_clear_root.visible = false
	add_child(_clear_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clear_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(600, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.08, 0.16, 0.12, 0.96), Color(1.0, 0.86, 0.34), 3, 16, 26, 20))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	_clr_title_lbl = Label.new()
	_clr_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_clr_title_lbl, 28, Color(1.0, 0.90, 0.36), 4)
	vb.add_child(_clr_title_lbl)

	# Visual celebration banner: Chef Chompy + Bubbling Boil Pot + Cheering Friends!
	var pic_h := HBoxContainer.new()
	pic_h.alignment = BoxContainer.ALIGNMENT_CENTER
	pic_h.add_theme_constant_override("separation", 14)
	vb.add_child(pic_h)
	for path in ["res://assets/sprites/croc_idle.png", "res://assets/sprites/boil_pot.png", "res://assets/sprites/friends.png"]:
		var tr := TextureRect.new()
		tr.texture = TextureLoader.tex(path)
		tr.custom_minimum_size = Vector2(118, 98)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic_h.add_child(tr)

	_clr_sub_lbl = Label.new()
	_clr_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clr_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(_clr_sub_lbl, 15, Color(0.95, 0.98, 0.90), 3)
	vb.add_child(_clr_sub_lbl)

	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", _sb(Color(0.12, 0.22, 0.16, 0.92), Color(0.56, 0.82, 0.56), 1, 8, 14, 10))
	vb.add_child(sp)
	_clr_stats_lbl = Label.new()
	_clr_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(_clr_stats_lbl, 15, Color(1.0, 0.94, 0.80), 2)
	sp.add_child(_clr_stats_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 10)
	vb.add_child(bh)

	_clr_next_btn = _btn("NEXT BAYOU STAGE ▶", "cajun", Vector2(205, 46), 15)
	_clr_next_btn.pressed.connect(func() -> void: next_level_requested.emit())
	bh.add_child(_clr_next_btn)

	var b_rep: Button = _btn("↻ REPLAY", "green", Vector2(132, 46), 14)
	b_rep.pressed.connect(func() -> void: retry_requested.emit())
	bh.add_child(b_rep)

	var b_lv: Button = _btn("STAGES", "dark", Vector2(124, 46), 14)
	b_lv.pressed.connect(func() -> void: open_levels_requested.emit())
	bh.add_child(b_lv)


func _build_fail() -> void:
	_fail_root = ColorRect.new()
	_fail_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fail_root.color = Color(0.08, 0.05, 0.05, 0.82)
	_fail_root.visible = false
	add_child(_fail_root)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fail_root.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(480, 0)
	card.add_theme_stylebox_override("panel", _sb(Color(0.14, 0.10, 0.09, 0.96), Color(1.0, 0.44, 0.42), 3, 14, 24, 18))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var hdr := Label.new()
	hdr.text = "CHOMPY GOT PINCHED!"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl(hdr, 26, Color(1.0, 0.50, 0.48), 4)
	vb.add_child(hdr)

	_fail_stats_lbl = Label.new()
	_fail_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fail_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl(_fail_stats_lbl, 15, Color(0.95, 0.94, 0.90), 2)
	vb.add_child(_fail_stats_lbl)

	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 12)
	vb.add_child(bh)

	var b1: Button = _btn("↻ RETRY STAGE (R)", "cajun", Vector2(200, 44), 15)
	b1.pressed.connect(func() -> void: retry_requested.emit())
	bh.add_child(b1)

	var b2: Button = _btn("STAGES", "dark", Vector2(140, 44), 14)
	b2.pressed.connect(func() -> void: open_levels_requested.emit())
	bh.add_child(b2)


# =============================================================================
# SCREEN SWITCHING
# =============================================================================
func _hide_all() -> void:
	_hud_root.visible = false
	_title_root.visible = false
	_levels_root.visible = false
	_pause_root.visible = false
	_clear_root.visible = false
	_fail_root.visible = false


func show_title() -> void:
	_hide_all()
	_title_stats_lbl.text = "TOTAL SHRIMP BOILED: 🦐 %d   ·   GOLDEN KING PRAWNS: 👑 %d / 12" % [
		CrocData.total_shrimp_boiled,
		CrocData.total_prawns_found(),
	]
	_title_root.visible = true


func show_levels() -> void:
	_hide_all()
	_rebuild_levels()
	_levels_root.visible = true


func show_playing() -> void:
	_hide_all()
	_hud_root.visible = true


func show_pause(muted: bool) -> void:
	_pause_root.visible = true
	update_mute_buttons(muted)


func hide_pause() -> void:
	_pause_root.visible = false


func show_boil_clear(s: Dictionary) -> void:
	_hide_all()
	_clear_root.visible = true
	var idx: int = int(s["level_idx"])
	var is_finale: bool = (idx == CrocData.LEVELS.size() - 1)
	_clr_title_lbl.text = "🍲 GRAND BAYOU SEAFOOD BOIL FEAST!! 🍲" if is_finale else "🍲 SEAFOOD BOIL SERVED!! 🍲"
	var sh: int = int(s["shrimp"])
	var goal: int = int(s["shrimp_goal"])
	_clr_sub_lbl.text = "Banjo Frog & Pelican Pal are cheering — Chef Chompy tossed %d juicy shrimp into the pot!%s" % [
		sh,
		"\n★ EXTRA-SPICY MASTER FEAST BONUS!" if sh >= goal else "",
	]
	var t_s: float = float(s["time"])
	_clr_stats_lbl.text = "🦐 SHRIMP HAUL: %d / %d   ·   👑 KING PRAWNS: %d / 3\n🐊 CRITTERS CHOMPED: %d   ·   TIME: %02d:%02d\nSCORE: %d PTS" % [
		sh, int(s["shrimp_total"]), int(s["prawns"]),
		int(s["enemies_chomped"]), int(t_s) / 60, int(t_s) % 60, int(s["score"]),
	]
	_clr_next_btn.visible = not is_finale


func show_fail(s: Dictionary) -> void:
	_hide_all()
	_fail_root.visible = true
	_fail_stats_lbl.text = "Chef Chompy dropped his basket (%d 🦐) before reaching the Boil Pot!\nTip: Use Chomp Bite [J/LMB], Lunge Snap [Shift/RMB], and Belly-Flop [Down] to crush armored Turtles!" % int(s["shrimp"])


func update_mute_buttons(muted: bool) -> void:
	var txt: String = "AUDIO: MUTED (M)" if muted else "AUDIO: ON (M)"
	_title_mute_btn.text = txt
	_pause_mute_btn.text = txt
	_hud_mute_btn.text = "🔇" if muted else "🔊"
