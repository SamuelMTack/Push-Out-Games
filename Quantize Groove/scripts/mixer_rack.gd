extends PanelContainer
class_name MixerRack

## Left-hand 6-Channel Live Band Mixer Strip:
## Select active track to quantize, Mute/Solo any instrument in the live mix,
## watch live VU meters bounce on every note, and 1-click unlock new instruments!

signal track_selected(inst_id: String)
signal unlock_requested(inst_id: String)
signal mix_changed

var active_inst_id: String = "drums"
var muted_tracks: Dictionary = {} # inst_id -> bool
var solo_track_id: String = ""

var _list: VBoxContainer
var _cards: Dictionary = {}
var _vu_bars: Dictionary = {}
var _pct_labels: Dictionary = {}
var _unlock_btns: Dictionary = {}
var _vu_levels: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(272, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.13, 0.94)
	sb.border_color = Color(0.24, 0.78, 1.0, 0.55)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	add_child(vb)

	var hdr := Label.new()
	hdr.text = "LIVE 6-PIECE BAND RACK"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	vb.add_child(hdr)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 7)
	scroll.add_child(_list)

	rebuild_rack()


func _process(delta: float) -> void:
	for iid in _vu_levels.keys():
		var lv: float = maxf(0.0, float(_vu_levels[iid]) - delta * 2.8)
		_vu_levels[iid] = lv
		if _vu_bars.has(iid):
			var bar: ProgressBar = _vu_bars[iid]
			if is_instance_valid(bar):
				bar.value = lv * 100.0


func trigger_vu(inst_id: String, strength: float = 0.95) -> void:
	_vu_levels[inst_id] = maxf(float(_vu_levels.get(inst_id, 0.0)), clampf(strength, 0.2, 1.0))


func is_track_audible(inst_id: String) -> bool:
	if not GrooveData.is_instrument_unlocked(inst_id):
		return false
	if solo_track_id != "":
		return solo_track_id == inst_id
	return not bool(muted_tracks.get(inst_id, false))


func update_track_accuracy(inst_id: String, accuracy: float, locked_done: bool) -> void:
	if not _pct_labels.has(inst_id):
		return
	var lbl: Label = _pct_labels[inst_id]
	if not is_instance_valid(lbl):
		return
	var pct: int = int(round(accuracy * 100.0))
	if locked_done or pct >= 92:
		lbl.text = "LOCKED %d%%" % pct
		lbl.add_theme_color_override("font_color", Color(0.32, 1.0, 0.68))
	elif pct >= 65:
		lbl.text = "GROOVING %d%%" % pct
		lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	else:
		lbl.text = "MESSY %d%%" % pct
		lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.52))


func _make_card_style(bg: Color, border: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _style_tiny_btn(btn: Button, bg: Color, border: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_card_style(bg, border, 1))
	btn.add_theme_stylebox_override("hover", _make_card_style(bg.lightened(0.16), border.lightened(0.15), 1))
	btn.add_theme_stylebox_override("pressed", _make_card_style(bg.darkened(0.14), Color(1.0, 0.90, 0.32), 1))
	btn.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))


func rebuild_rack() -> void:
	if _list == null:
		return
	for ch in _list.get_children():
		ch.queue_free()
	_cards.clear()
	_vu_bars.clear()
	_pct_labels.clear()
	_unlock_btns.clear()

	for inst in GrooveData.INSTRUMENTS:
		var iid: String = str(inst["id"])
		var unlocked: bool = GrooveData.is_instrument_unlocked(iid)
		var is_active: bool = (iid == active_inst_id)
		var col: Color = inst["color"]
		var cost: int = int(inst["cost"])

		var card := PanelContainer.new()
		var bg := Color(0.14, 0.10, 0.28, 0.96) if is_active else (Color(0.08, 0.06, 0.18, 0.92) if unlocked else Color(0.06, 0.05, 0.12, 0.78))
		var bcol := col if is_active else (col.darkened(0.38) if unlocked else Color(0.28, 0.25, 0.38))
		card.add_theme_stylebox_override("panel", _make_card_style(bg, bcol, 2 if is_active else 1))
		_list.add_child(card)
		_cards[iid] = card

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		vb.add_child(top)

		var bar_dot := ColorRect.new()
		bar_dot.custom_minimum_size = Vector2(7, 22)
		bar_dot.color = col if unlocked else Color(0.32, 0.30, 0.42)
		top.add_child(bar_dot)

		var name_btn := Button.new()
		name_btn.text = str(inst["name"])
		name_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_btn.add_theme_font_size_override("font_size", 14)
		name_btn.focus_mode = Control.FOCUS_NONE
		if unlocked:
			_style_tiny_btn(name_btn, Color(0.16, 0.12, 0.30) if is_active else Color(0.09, 0.07, 0.18), col if is_active else Color(0.24, 0.24, 0.36))
			name_btn.pressed.connect(func() -> void:
				active_inst_id = iid
				track_selected.emit(iid)
				rebuild_rack()
			)
		else:
			name_btn.disabled = true
			_style_tiny_btn(name_btn, Color(0.08, 0.06, 0.14), Color(0.22, 0.20, 0.30))
		top.add_child(name_btn)

		if unlocked:
			var is_m: bool = bool(muted_tracks.get(iid, false))
			var m_btn := Button.new()
			m_btn.text = "M"
			m_btn.custom_minimum_size = Vector2(28, 24)
			_style_tiny_btn(m_btn, Color(0.68, 0.18, 0.28) if is_m else Color(0.14, 0.12, 0.24), Color(1.0, 0.40, 0.48) if is_m else Color(0.35, 0.36, 0.50))
			m_btn.pressed.connect(func() -> void:
				muted_tracks[iid] = not bool(muted_tracks.get(iid, false))
				mix_changed.emit()
				rebuild_rack()
			)
			top.add_child(m_btn)

			var is_s: bool = (solo_track_id == iid)
			var s_btn := Button.new()
			s_btn.text = "S"
			s_btn.custom_minimum_size = Vector2(28, 24)
			_style_tiny_btn(s_btn, Color(0.75, 0.56, 0.10) if is_s else Color(0.14, 0.12, 0.24), Color(1.0, 0.90, 0.28) if is_s else Color(0.35, 0.36, 0.50))
			s_btn.pressed.connect(func() -> void:
				solo_track_id = "" if solo_track_id == iid else iid
				mix_changed.emit()
				rebuild_rack()
			)
			top.add_child(s_btn)

			# Rule subtitle + live percentage
			var sub := HBoxContainer.new()
			vb.add_child(sub)
			var rule_l := Label.new()
			rule_l.text = str(inst["short"]) + " • " + _short_rule(str(inst["mechanic"]))
			rule_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rule_l.add_theme_font_size_override("font_size", 11)
			rule_l.add_theme_color_override("font_color", Color(0.68, 0.74, 0.88))
			sub.add_child(rule_l)

			var pct_l := Label.new()
			pct_l.text = "READY"
			pct_l.add_theme_font_size_override("font_size", 11)
			pct_l.add_theme_color_override("font_color", col)
			sub.add_child(pct_l)
			_pct_labels[iid] = pct_l

			# Live VU Meter
			var vu := ProgressBar.new()
			vu.min_value = 0.0
			vu.max_value = 100.0
			vu.value = 0.0
			vu.show_percentage = false
			vu.custom_minimum_size = Vector2(0, 7)
			var vbg := StyleBoxFlat.new()
			vbg.bg_color = Color(0.08, 0.07, 0.16)
			vbg.set_corner_radius_all(3)
			var vfg := StyleBoxFlat.new()
			vfg.bg_color = col
			vfg.set_corner_radius_all(3)
			vu.add_theme_stylebox_override("background", vbg)
			vu.add_theme_stylebox_override("fill", vfg)
			vb.add_child(vu)
			_vu_bars[iid] = vu
		else:
			var sub_l := Label.new()
			sub_l.text = str(inst["rule_title"])
			sub_l.add_theme_font_size_override("font_size", 10)
			sub_l.add_theme_color_override("font_color", Color(0.62, 0.64, 0.78))
			vb.add_child(sub_l)

			var can_buy: bool = GrooveData.pocket_points >= cost
			var buy_btn := Button.new()
			buy_btn.text = "UNLOCK LAYER (%d PP)" % cost
			buy_btn.custom_minimum_size = Vector2(0, 28)
			buy_btn.add_theme_font_size_override("font_size", 12)
			buy_btn.disabled = not can_buy
			_style_tiny_btn(buy_btn, Color(0.64, 0.44, 0.08) if can_buy else Color(0.14, 0.11, 0.22), Color(1.0, 0.88, 0.28) if can_buy else Color(0.32, 0.28, 0.42))
			buy_btn.pressed.connect(func() -> void: unlock_requested.emit(iid))
			vb.add_child(buy_btn)
			_unlock_btns[iid] = buy_btn


func refresh_affordability() -> void:
	for inst in GrooveData.INSTRUMENTS:
		var iid: String = str(inst["id"])
		if not _unlock_btns.has(iid):
			continue
		var btn: Button = _unlock_btns[iid]
		if not is_instance_valid(btn):
			continue
		var cost: int = int(inst["cost"])
		var can_buy: bool = GrooveData.pocket_points >= cost
		btn.disabled = not can_buy
		_style_tiny_btn(btn, Color(0.64, 0.44, 0.08) if can_buy else Color(0.14, 0.11, 0.22), Color(1.0, 0.88, 0.28) if can_buy else Color(0.32, 0.28, 0.42))


func _short_rule(mech: String) -> String:
	match mech:
		"hard_snap": return "Hard Snap"
		"swing_16": return "Swing Tilt"
		"pocket_offset": return "Micro-Pocket"
		"strum_cascade": return "Strum Fan"
		"polyrhythm": return "Polyrhythm"
		"humanize_brush": return "Humanize Brush"
		_: return "Quantize"
