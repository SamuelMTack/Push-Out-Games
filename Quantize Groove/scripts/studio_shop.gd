extends Control
class_name StudioShop

## Upgrades & Genre Modifiers Modal:
## Spend Pocket Points (PP) to unlock new Instruments (each with its own quantize rule!)
## and new Genre Grid Styles (Detroit Techno, Lo-Fi Boom-Bap, Math Rock 5/4, Odd-Meter 7/8).

signal closed
signal instrument_unlocked(inst_id: String)
signal genre_activated(genre_id: String)

var _pp_label: Label
var _status_label: Label
var _inst_list: VBoxContainer
var _genre_list: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_build_ui()


func _make_style(bg: Color, border: Color, rad: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


func _style_btn(btn: Button, bg: Color, border: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 8, 2))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.16), border.lightened(0.15), 8, 2))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.14), Color(1.0, 0.90, 0.32), 8, 2))
	btn.add_theme_stylebox_override("disabled", _make_style(Color(0.12, 0.10, 0.18, 0.72), Color(0.28, 0.26, 0.38), 8, 1))
	btn.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.08, 0.86)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1060, 610)
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.04, 0.16, 0.98), Color(0.28, 0.92, 1.0), 16, 3))
	center.add_child(panel)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	panel.add_child(root)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	root.add_child(hdr)

	var title := Label.new()
	title.text = "STUDIO UPGRADES & GENRE GRID MODIFIERS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	hdr.add_child(title)

	_status_label = Label.new()
	_status_label.text = "Unlock new instruments & bend the timeline!"
	_status_label.add_theme_font_size_override("font_size", 14)
	_status_label.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
	hdr.add_child(_status_label)

	var pp_box := PanelContainer.new()
	pp_box.add_theme_stylebox_override("panel", _make_style(Color(0.14, 0.08, 0.26), Color(1.0, 0.86, 0.26), 10, 2))
	hdr.add_child(pp_box)
	_pp_label = Label.new()
	_pp_label.text = "80 PP"
	_pp_label.add_theme_font_size_override("font_size", 18)
	_pp_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.30))
	pp_box.add_child(_pp_label)

	var close_btn := Button.new()
	close_btn.text = "BACK TO STUDIO"
	close_btn.custom_minimum_size = Vector2(150, 40)
	_style_btn(close_btn, Color(0.24, 0.12, 0.34), Color(1.0, 0.42, 0.74))
	close_btn.pressed.connect(func() -> void:
		AudioSynth.play_ui("metro_hi")
		visible = false
		closed.emit()
	)
	hdr.add_child(close_btn)

	# 2 Columns: LEFT = 6 Band Instruments | RIGHT = 5 Genre Grid Modifiers
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	root.add_child(cols)

	# Left column
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 8)
	cols.add_child(left_vb)

	var l_hdr := Label.new()
	l_hdr.text = "BAND INSTRUMENTS (NEW QUANTIZE RULES + LIVE AUDIO LAYERS)"
	l_hdr.add_theme_font_size_override("font_size", 14)
	l_hdr.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0))
	left_vb.add_child(l_hdr)

	var l_scroll := ScrollContainer.new()
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	l_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vb.add_child(l_scroll)

	_inst_list = VBoxContainer.new()
	_inst_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inst_list.add_theme_constant_override("separation", 8)
	l_scroll.add_child(_inst_list)

	# Right column
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	cols.add_child(right_vb)

	var r_hdr := Label.new()
	r_hdr.text = "GENRE GRID MODIFIERS (NEW BPM, TIME SIGNATURES & MULTIPLIERS)"
	r_hdr.add_theme_font_size_override("font_size", 14)
	r_hdr.add_theme_color_override("font_color", Color(1.0, 0.44, 0.80))
	right_vb.add_child(r_hdr)

	var r_scroll := ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vb.add_child(r_scroll)

	_genre_list = VBoxContainer.new()
	_genre_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_genre_list.add_theme_constant_override("separation", 8)
	r_scroll.add_child(_genre_list)


func open_shop() -> void:
	refresh()
	visible = true


func refresh() -> void:
	_pp_label.text = "%d PP" % GrooveData.pocket_points

	for ch in _inst_list.get_children():
		ch.queue_free()
	for ch in _genre_list.get_children():
		ch.queue_free()

	# Instruments
	for inst in GrooveData.INSTRUMENTS:
		var iid: String = str(inst["id"])
		var unlocked: bool = GrooveData.is_instrument_unlocked(iid)
		var cost: int = int(inst["cost"])
		var col: Color = inst["color"]

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.07, 0.24) if unlocked else Color(0.08, 0.06, 0.18), col if unlocked else Color(0.34, 0.30, 0.48), 10, 2))
		_inst_list.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		hb.add_child(info)

		var nm := Label.new()
		nm.text = "%s  —  %s" % [str(inst["name"]), str(inst["rule_title"])]
		nm.add_theme_font_size_override("font_size", 14)
		nm.add_theme_color_override("font_color", col)
		info.add_child(nm)

		var desc := Label.new()
		desc.text = str(inst["rule_hint"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", Color(0.78, 0.82, 0.94))
		info.add_child(desc)

		var rew := Label.new()
		rew.text = "Lock Take: +%d PP  |  Passive Loop: +%d PP/loop" % [int(inst["take_reward"]), int(inst["loop_pp"])]
		rew.add_theme_font_size_override("font_size", 11)
		rew.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34))
		info.add_child(rew)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(118, 42)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if unlocked:
			btn.text = "IN BAND"
			btn.disabled = true
			_style_btn(btn, Color(0.16, 0.42, 0.30), Color(0.35, 1.0, 0.65))
		else:
			var can_buy: bool = GrooveData.pocket_points >= cost
			btn.text = "BUY\n%d PP" % cost
			btn.disabled = not can_buy
			_style_btn(btn, Color(0.66, 0.44, 0.08) if can_buy else Color(0.16, 0.12, 0.24), Color(1.0, 0.88, 0.28) if can_buy else Color(0.36, 0.30, 0.45))
			btn.pressed.connect(func() -> void:
				var res := GrooveData.unlock_instrument(iid)
				if bool(res.get("ok", false)):
					AudioSynth.play_ui("unlock")
					_status_label.text = "Unlocked %s! Added to your live groove!" % str(inst["name"])
					instrument_unlocked.emit(iid)
					refresh()
			)
		hb.add_child(btn)

	# Genre Modifiers
	for g in GrooveData.GENRES:
		var gid: String = str(g["id"])
		var unlocked: bool = GrooveData.is_genre_unlocked(gid)
		var is_active: bool = (GrooveData.active_genre_id == gid)
		var cost: int = int(g["cost"])
		var col: Color = g["accent_a"]

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_style(Color(0.16, 0.08, 0.28) if is_active else Color(0.09, 0.06, 0.19), Color(1.0, 0.88, 0.26) if is_active else (col if unlocked else Color(0.34, 0.30, 0.48)), 10, 2))
		_genre_list.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 2)
		hb.add_child(info)

		var nm := Label.new()
		nm.text = "%s   (%s)" % [str(g["name"]), str(g["tag"])]
		nm.add_theme_font_size_override("font_size", 14)
		nm.add_theme_color_override("font_color", Color(1.0, 0.92, 0.34) if is_active else col)
		info.add_child(nm)

		var desc := Label.new()
		desc.text = str(g["desc"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", Color(0.78, 0.82, 0.94))
		info.add_child(desc)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(118, 42)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if is_active:
			btn.text = "ACTIVE"
			btn.disabled = true
			_style_btn(btn, Color(0.20, 0.48, 0.32), Color(0.42, 1.0, 0.68))
		elif unlocked:
			btn.text = "ACTIVATE"
			_style_btn(btn, Color(0.16, 0.36, 0.62), col)
			btn.pressed.connect(func() -> void:
				GrooveData.unlock_or_select_genre(gid)
				AudioSynth.play_ui("snap_perfect")
				_status_label.text = "Switched Studio Grid to %s!" % str(g["name"])
				genre_activated.emit(gid)
				refresh()
			)
		else:
			var can_buy: bool = GrooveData.pocket_points >= cost
			btn.text = "BUY\n%d PP" % cost
			btn.disabled = not can_buy
			_style_btn(btn, Color(0.66, 0.44, 0.08) if can_buy else Color(0.16, 0.12, 0.24), Color(1.0, 0.88, 0.28) if can_buy else Color(0.36, 0.30, 0.45))
			btn.pressed.connect(func() -> void:
				var res := GrooveData.unlock_or_select_genre(gid)
				if bool(res.get("ok", false)):
					AudioSynth.play_ui("unlock")
					_status_label.text = "Unlocked & activated %s!" % str(g["name"])
					genre_activated.emit(gid)
					refresh()
			)
		hb.add_child(btn)
