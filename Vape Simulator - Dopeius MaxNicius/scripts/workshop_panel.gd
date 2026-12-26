extends Control
class_name WorkshopPanel

## Imperial Vape Mod Workshop:
## Customize all 6 rig categories (30 parts), tune Wattage & Airflow live,
## view real-time stat changes, and Test Fire your custom rig right on the bench!

signal back_pressed
signal enter_contest_pressed

var _active_category: String = "mod"
var _points_label: Label
var _status_label: Label
var _rig_preview: VapeRigRenderer
var _test_btn: Button
var _tab_buttons: Dictionary = {}
var _parts_list: VBoxContainer

var _stat_bars: Dictionary = {}
var _stat_vals: Dictionary = {}
var _watt_slider: HSlider
var _watt_label: Label
var _air_slider: HSlider
var _air_label: Label
var _mult_label: Label
var _updating_sliders: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	VapeData.data_changed.connect(refresh_all)
	refresh_all()


func _make_panel_style(bg: Color, border: Color, radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


func _make_btn_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _style_button(btn: Button, bg: Color, border: Color) -> void:
	btn.add_theme_stylebox_override("normal", _make_btn_style(bg, border))
	btn.add_theme_stylebox_override("hover", _make_btn_style(bg.lightened(0.14), border.lightened(0.15)))
	btn.add_theme_stylebox_override("pressed", _make_btn_style(bg.darkened(0.14), Color(1.0, 0.9, 0.35)))
	btn.add_theme_stylebox_override("disabled", _make_btn_style(Color(0.14, 0.12, 0.20, 0.7), Color(0.32, 0.30, 0.42)))
	btn.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))


func _build_ui() -> void:
	# Dim dark glass backdrop over synthwave arena
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.02, 0.10, 0.86)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)

	# --- HEADER ---
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	root.add_child(hdr)

	var back_btn := Button.new()
	back_btn.text = "< MENU"
	back_btn.custom_minimum_size = Vector2(115, 42)
	_style_button(back_btn, Color(0.18, 0.10, 0.32), Color(0.45, 0.85, 1.0))
	back_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		AudioEngine.stop_coil_crackle()
		_rig_preview.is_firing = false
		back_pressed.emit()
	)
	hdr.add_child(back_btn)

	var title := Label.new()
	title.text = "IMPERIAL VAPE MOD WORKSHOP"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_status_label = Label.new()
	_status_label.text = "Customize every part & tune your rig!"
	_status_label.add_theme_font_size_override("font_size", 15)
	_status_label.add_theme_color_override("font_color", Color(0.50, 0.96, 1.0))
	hdr.add_child(_status_label)

	var cp_pill := PanelContainer.new()
	cp_pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.06, 0.26), Color(1.0, 0.84, 0.24), 10, 2))
	hdr.add_child(cp_pill)
	_points_label = Label.new()
	_points_label.text = "120 CP"
	_points_label.add_theme_font_size_override("font_size", 20)
	_points_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30))
	cp_pill.add_child(_points_label)

	var go_btn := Button.new()
	go_btn.text = "ENTER CONTEST >>"
	go_btn.custom_minimum_size = Vector2(190, 42)
	_style_button(go_btn, Color(0.68, 0.14, 0.56), Color(1.0, 0.84, 0.28))
	go_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		AudioEngine.stop_coil_crackle()
		_rig_preview.is_firing = false
		enter_contest_pressed.emit()
	)
	hdr.add_child(go_btn)

	# --- BODY SPLIT: LEFT RIG BENCH | RIGHT CATALOG ---
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)

	# LEFT COLUMN: LIVE RIG BENCH + STATS + TUNING SLIDERS
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(430, 0)
	left_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.04, 0.18, 0.94), Color(0.24, 0.90, 1.0, 0.75)))
	body.add_child(left_panel)

	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 10)
	left_panel.add_child(left_vb)

	var bench_hdr := Label.new()
	bench_hdr.text = "DOPEIUS'S CUSTOM RIG"
	bench_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bench_hdr.add_theme_font_size_override("font_size", 17)
	bench_hdr.add_theme_color_override("font_color", Color(0.38, 0.95, 1.0))
	left_vb.add_child(bench_hdr)

	var preview_box := PanelContainer.new()
	preview_box.custom_minimum_size = Vector2(0, 265)
	preview_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.02, 0.12, 0.95), Color(0.85, 0.25, 0.72, 0.65), 10, 2))
	left_vb.add_child(preview_box)

	_rig_preview = VapeRigRenderer.new()
	_rig_preview.rig_scale = 1.05
	_rig_preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	preview_box.add_child(_rig_preview)

	# Test Fire Button right below the preview!
	_test_btn = Button.new()
	_test_btn.text = "HOLD TO TEST FIRE COIL"
	_test_btn.custom_minimum_size = Vector2(0, 38)
	_style_button(_test_btn, Color(0.52, 0.12, 0.42), Color(1.0, 0.50, 0.22))
	_test_btn.button_down.connect(func() -> void:
		_rig_preview.is_firing = true
		AudioEngine.start_coil_crackle(0.65)
	)
	_test_btn.button_up.connect(func() -> void:
		_rig_preview.is_firing = false
		AudioEngine.stop_coil_crackle()
		AudioEngine.play_sfx("exhale", 1.05, -7.0)
	)
	left_vb.add_child(_test_btn)

	# Live Stat Bars
	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 6)
	left_vb.add_child(stats_box)

	var stat_defs := [
		{"id": "cloud_power", "label": "CLOUD POWER", "color": Color(0.25, 0.92, 1.0)},
		{"id": "precision", "label": "TRICK PRECISION", "color": Color(0.45, 1.0, 0.62)},
		{"id": "heat_resist", "label": "HEAT RESIST", "color": Color(1.0, 0.64, 0.24)},
		{"id": "drip_style", "label": "JUDGE DRIP", "color": Color(1.0, 0.34, 0.80)},
	]
	for sd in stat_defs:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		stats_box.add_child(row)

		var lbl := Label.new()
		lbl.text = str(sd["label"])
		lbl.custom_minimum_size = Vector2(126, 0)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.98))
		row.add_child(lbl)

		var bar := ProgressBar.new()
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(0, 16)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bg_s := StyleBoxFlat.new()
		bg_s.bg_color = Color(0.14, 0.10, 0.24)
		bg_s.set_corner_radius_all(5)
		var fg_s := StyleBoxFlat.new()
		fg_s.bg_color = sd["color"]
		fg_s.set_corner_radius_all(5)
		bar.add_theme_stylebox_override("background", bg_s)
		bar.add_theme_stylebox_override("fill", fg_s)
		row.add_child(bar)

		var val := Label.new()
		val.text = "25"
		val.custom_minimum_size = Vector2(36, 0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.add_theme_font_size_override("font_size", 13)
		val.add_theme_color_override("font_color", sd["color"])
		row.add_child(val)

		_stat_bars[str(sd["id"])] = bar
		_stat_vals[str(sd["id"])] = val

	# Tuning Sliders: Wattage & Airflow
	var tune_sep := HSeparator.new()
	left_vb.add_child(tune_sep)

	var watt_row := HBoxContainer.new()
	left_vb.add_child(watt_row)
	var w_title := Label.new()
	w_title.text = "WATTAGE TUNING"
	w_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_title.add_theme_font_size_override("font_size", 13)
	w_title.add_theme_color_override("font_color", Color(1.0, 0.84, 0.30))
	watt_row.add_child(w_title)
	_watt_label = Label.new()
	_watt_label.text = "55W / 80W"
	_watt_label.add_theme_font_size_override("font_size", 13)
	_watt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	watt_row.add_child(_watt_label)

	_watt_slider = HSlider.new()
	_watt_slider.min_value = 25.0
	_watt_slider.max_value = 80.0
	_watt_slider.step = 5.0
	_watt_slider.value_changed.connect(_on_tuning_changed)
	left_vb.add_child(_watt_slider)

	var air_row := HBoxContainer.new()
	left_vb.add_child(air_row)
	var a_title := Label.new()
	a_title.text = "AIRFLOW RING (TIGHT <-> OPEN)"
	a_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_title.add_theme_font_size_override("font_size", 13)
	a_title.add_theme_color_override("font_color", Color(0.40, 0.96, 1.0))
	air_row.add_child(a_title)
	_air_label = Label.new()
	_air_label.text = "55%"
	_air_label.add_theme_font_size_override("font_size", 13)
	_air_label.add_theme_color_override("font_color", Color(0.75, 0.98, 1.0))
	air_row.add_child(_air_label)

	_air_slider = HSlider.new()
	_air_slider.min_value = 0.0
	_air_slider.max_value = 100.0
	_air_slider.step = 5.0
	_air_slider.value_changed.connect(_on_tuning_changed)
	left_vb.add_child(_air_slider)

	_mult_label = Label.new()
	_mult_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mult_label.add_theme_font_size_override("font_size", 14)
	_mult_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.35))
	left_vb.add_child(_mult_label)

	# RIGHT COLUMN: CATEGORY TABS + PARTS SHOP
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.04, 0.18, 0.94), Color(0.95, 0.25, 0.72, 0.72)))
	body.add_child(right_panel)

	var right_vb := VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 12)
	right_panel.add_child(right_vb)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	right_vb.add_child(tabs)

	for cat in VapeData.CATEGORIES:
		var cid: String = str(cat["id"])
		var b := Button.new()
		b.text = str(cat["label"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		b.pressed.connect(func() -> void:
			AudioEngine.play_sfx("click")
			_active_category = cid
			refresh_all()
		)
		tabs.add_child(b)
		_tab_buttons[cid] = b

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right_vb.add_child(scroll)

	_parts_list = VBoxContainer.new()
	_parts_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_parts_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_parts_list)


func _on_tuning_changed(_v: float) -> void:
	if _updating_sliders:
		return
	VapeData.set_tuning(_watt_slider.value, _air_slider.value / 100.0)


func refresh_all() -> void:
	if _points_label == null:
		return
	_points_label.text = "%d CP" % VapeData.cloud_points

	var stats: Dictionary = VapeData.get_rig_stats()
	for sid in _stat_bars.keys():
		var v: float = float(stats.get(sid, 0.0))
		(_stat_bars[sid] as ProgressBar).value = v
		(_stat_vals[sid] as Label).text = "%d" % int(round(v))

	_updating_sliders = true
	var max_w: float = float(stats.get("max_watt", 80.0))
	_watt_slider.max_value = max_w
	_watt_slider.value = VapeData.wattage
	_watt_label.text = "%dW / %dW" % [int(round(VapeData.wattage)), int(round(max_w))]

	_air_slider.value = round(VapeData.airflow * 100.0)
	var air_desc := "Balanced"
	if VapeData.airflow < 0.35:
		air_desc = "Tight Precision"
	elif VapeData.airflow > 0.68:
		air_desc = "Wide Cloud Chaser"
	_air_label.text = "%d%% (%s)" % [int(round(VapeData.airflow * 100.0)), air_desc]
	_updating_sliders = false

	_mult_label.text = "RIG SCORE MULT: x%.2f   |   EXHALE WINDOW: %.1fs" % [
		float(stats.get("score_mult", 1.0)),
		float(stats.get("exhale_window", 2.7)),
	]

	# Highlight active category tab
	for cid in _tab_buttons.keys():
		var b: Button = _tab_buttons[cid]
		if cid == _active_category:
			_style_button(b, Color(0.65, 0.16, 0.58), Color(1.0, 0.88, 0.28))
		else:
			_style_button(b, Color(0.14, 0.08, 0.26), Color(0.36, 0.44, 0.68))

	# Rebuild part cards
	for child in _parts_list.get_children():
		child.queue_free()

	var items: Array = VapeData.CATALOG.get(_active_category, [])
	var equipped_id: String = str(VapeData.equipped.get(_active_category, ""))

	for item in items:
		var pid: String = str(item["id"])
		var owned: bool = VapeData.is_owned(_active_category, pid)
		var is_eq: bool = (pid == equipped_id)
		var cost: int = int(item.get("cost", 0))

		var card := PanelContainer.new()
		var border_col := Color(1.0, 0.86, 0.24) if is_eq else (Color(0.28, 0.90, 1.0) if owned else Color(0.42, 0.30, 0.58))
		var bg_col := Color(0.18, 0.09, 0.32, 0.96) if is_eq else Color(0.11, 0.06, 0.22, 0.92)
		card.add_theme_stylebox_override("panel", _make_panel_style(bg_col, border_col, 10, 2))
		_parts_list.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		# Color swatch for juice / finish / mod
		var sw_col: Color = Color(0.28, 0.88, 1.0)
		if item.has("color"):
			sw_col = item["color"]
		elif item.has("glow_color"):
			sw_col = item["glow_color"]
			sw_col.a = 1.0
		elif item.has("accent_color"):
			sw_col = item["accent_color"]
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(12, 64)
		swatch.color = sw_col
		row.add_child(swatch)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		row.add_child(info)

		var name_row := HBoxContainer.new()
		info.add_child(name_row)

		var name_lbl := Label.new()
		name_lbl.text = str(item["name"])
		name_lbl.add_theme_font_size_override("font_size", 18)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.45) if is_eq else Color(0.96, 0.98, 1.0))
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_row.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(item["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 13)
		desc_lbl.add_theme_color_override("font_color", Color(0.76, 0.80, 0.92))
		info.add_child(desc_lbl)

		# Stat chips line
		var chips: PackedStringArray = []
		if item.has("max_watt"):
			chips.append("Max %dW" % int(item["max_watt"]))
		if item.has("cloud"):
			chips.append("Cloud +%d" % int(item["cloud"]))
		if item.has("precision"):
			chips.append("Prec +%d" % int(item["precision"]))
		if item.has("cooling"):
			chips.append("Cool +%d" % int(item["cooling"]))
		if item.has("window_bonus") and float(item["window_bonus"]) > 0.0:
			chips.append("Window +%.2fs" % float(item["window_bonus"]))
		if item.has("hype_mult"):
			chips.append("Hype x%.2f" % float(item["hype_mult"]))
		if item.has("drip"):
			chips.append("Drip +%d" % int(item["drip"]))

		var chip_lbl := Label.new()
		chip_lbl.text = "  |  ".join(chips)
		chip_lbl.add_theme_font_size_override("font_size", 12)
		chip_lbl.add_theme_color_override("font_color", Color(0.42, 0.95, 1.0))
		info.add_child(chip_lbl)

		# Action button
		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(138, 48)
		act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if is_eq:
			act_btn.text = "EQUIPPED"
			act_btn.disabled = true
			_style_button(act_btn, Color(0.24, 0.45, 0.28), Color(0.45, 1.0, 0.55))
		elif owned:
			act_btn.text = "EQUIP"
			_style_button(act_btn, Color(0.16, 0.36, 0.62), Color(0.32, 0.92, 1.0))
		else:
			act_btn.text = "BUY (%d CP)" % cost
			var can_afford: bool = VapeData.cloud_points >= cost
			_style_button(
				act_btn,
				Color(0.68, 0.46, 0.10) if can_afford else Color(0.22, 0.14, 0.24),
				Color(1.0, 0.88, 0.28) if can_afford else Color(0.45, 0.32, 0.48)
			)
			act_btn.disabled = not can_afford

		act_btn.pressed.connect(func() -> void:
			var res: Dictionary = VapeData.buy_or_equip(_active_category, pid)
			if bool(res.get("ok", false)):
				if bool(res.get("bought", false)):
					AudioEngine.play_sfx("buy")
					_status_label.text = "Purchased & equipped %s!" % str(item["name"])
				else:
					AudioEngine.play_sfx("click")
					_status_label.text = "Equipped %s!" % str(item["name"])
			else:
				_status_label.text = str(res.get("reason", ""))
		)
		row.add_child(act_btn)
