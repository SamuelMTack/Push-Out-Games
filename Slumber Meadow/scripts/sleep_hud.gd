class_name SleepHud
extends CanvasLayer
## Minimalist Collapsible Sleep-Inducing HUD:
## - Centered Top Bar (Dream Dew, Rate, Sheep Counted, Stillness Relaxation Aura, Drawer & Zen Hide toggles)
## - Collapsible Frosted Right Sanctuary Drawer (Flock, Comforts, 5-Channel Soundscape Mixer, Sleep & Timer, REM Drift)
## - Gentle "Good Morning" Overnight Sleep Summary Card & Whisper Toast.

signal buy_companion_requested(cid: String)
signal buy_comfort_requested(uid: String)
signal rem_drift_requested
signal sleep_timer_selected(minutes: int)

var state: SleepState = null
var _root: Control
var _top_wrap: CenterContainer
var _dew_label: Label
var _rate_label: Label
var _sheep_label: Label
var _still_label: Label
var _timer_badge: Label
var _drawer_toggle_btn: Button
var _zen_restore_btn: Button

# Collapsible right drawer
var _drawer: PanelContainer
var _drawer_open: bool = true
var _zen_hidden: bool = false
var _tab_buttons: Dictionary = {}
var _tab_pages: Dictionary = {}
var _active_tab: String = "flock"

# Dynamic row caches
var _comp_rows: Dictionary = {}      # cid -> {btn, count, dps}
var _comfort_rows: Dictionary = {}   # uid -> {card, btn}
var _channel_sliders: Dictionary = {}
var _slider_pcts: Dictionary = {}
var _master_slider: HSlider
var _sfx_slider: HSlider
var _warmth_slider: HSlider
var _dim_slider: HSlider
var _breath_btns: Dictionary = {}
var _timer_btns: Dictionary = {}
var _palette_btns: Dictionary = {}
var _breath_text_chk: CheckButton
var _rem_info_label: Label
var _rem_btn: Button

# Gentle toast & Good Morning modal
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0
var _morning_modal: CenterContainer


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = SleepUiTheme.build_theme()
	add_child(_root)

	_build_top_bar()
	_build_drawer()
	_build_zen_restore_button()
	_build_toast()
	_select_tab("flock")
	GameSettings.settings_changed.connect(_sync_settings_controls)
	_sync_settings_controls()


func _build_top_bar() -> void:
	_top_wrap = CenterContainer.new()
	_top_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_top_wrap.offset_top = 12
	_top_wrap.offset_bottom = 66
	_top_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top_wrap)

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", SleepUiTheme.make_panel_style(SleepUiTheme.COL_BG_PANEL, SleepUiTheme.COL_BORDER, 16, 10))
	_top_wrap.add_child(bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	bar.add_child(hb)

	_dew_label = Label.new()
	_dew_label.add_theme_font_size_override("font_size", 16)
	_dew_label.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	_dew_label.text = "✦ 15 Dream Dew"
	hb.add_child(_dew_label)

	_rate_label = Label.new()
	_rate_label.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_DIM)
	_rate_label.text = "(+0.7/s)"
	hb.add_child(_rate_label)

	hb.add_child(_make_sep())

	_sheep_label = Label.new()
	_sheep_label.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_WARM)
	_sheep_label.text = "🐑 0"
	hb.add_child(_sheep_label)

	hb.add_child(_make_sep())

	_still_label = Label.new()
	_still_label.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_MINT)
	_still_label.text = "☾ Stillness ×1.0"
	_still_label.tooltip_text = "Rest your hands off the mouse to deepen your Stillness Relaxation Aura!"
	hb.add_child(_still_label)

	_timer_badge = Label.new()
	_timer_badge.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	_timer_badge.visible = false
	hb.add_child(_timer_badge)

	hb.add_child(_make_sep())

	_drawer_toggle_btn = Button.new()
	_drawer_toggle_btn.text = "Sanctuary ▾"
	_drawer_toggle_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_soft")
		_drawer_open = not _drawer_open
		_drawer.visible = _drawer_open and not _zen_hidden
		_drawer_toggle_btn.text = "Sanctuary ▾" if _drawer_open else "Sanctuary ▸"
	)
	hb.add_child(_drawer_toggle_btn)

	var zen_btn := Button.new()
	zen_btn.text = "☾ Pure Sleep [H]"
	zen_btn.tooltip_text = "Hide all UI panels for pure bedtime hypnosis (press H to restore)"
	zen_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_soft")
		set_zen_hidden(true)
	)
	hb.add_child(zen_btn)


func _make_sep() -> VSeparator:
	var s := VSeparator.new()
	s.modulate = Color(1.0, 1.0, 1.0, 0.25)
	return s


func _build_zen_restore_button() -> void:
	_zen_restore_btn = Button.new()
	_zen_restore_btn.text = "☾ Show Menu [H]"
	_zen_restore_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_zen_restore_btn.offset_left = -148
	_zen_restore_btn.offset_top = -46
	_zen_restore_btn.offset_right = -14
	_zen_restore_btn.offset_bottom = -14
	_zen_restore_btn.modulate = Color(1.0, 1.0, 1.0, 0.42)
	_zen_restore_btn.visible = false
	_zen_restore_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_soft")
		set_zen_hidden(false)
	)
	_root.add_child(_zen_restore_btn)


func set_zen_hidden(hide_ui: bool) -> void:
	_zen_hidden = hide_ui
	_top_wrap.visible = not hide_ui
	_drawer.visible = _drawer_open and not hide_ui
	_zen_restore_btn.visible = hide_ui


func is_zen_hidden() -> bool:
	return _zen_hidden


func _build_drawer() -> void:
	_drawer = PanelContainer.new()
	_drawer.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	_drawer.offset_left = -376
	_drawer.offset_top = 74
	_drawer.offset_right = -14
	_drawer.offset_bottom = -14
	_drawer.add_theme_stylebox_override("panel", SleepUiTheme.make_panel_style(SleepUiTheme.COL_BG_PANEL, SleepUiTheme.COL_BORDER, 14, 10))
	_root.add_child(_drawer)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	_drawer.add_child(root_vb)

	# 5 Clean Sanctuary Tabs
	var tab_hb := HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 4)
	root_vb.add_child(tab_hb)

	var tabs := [
		["flock", "🐑 Flock"],
		["comforts", "☕ Nest"],
		["sounds", "🌧 Sound"],
		["sleep", "☾ Sleep"],
		["rem", "✦ REM"],
	]
	for t_def in tabs:
		var tid: String = String(t_def[0])
		var b := Button.new()
		b.text = String(t_def[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func() -> void:
			SfxPlayer.play("ui_soft")
			_select_tab(tid)
		)
		tab_hb.add_child(b)
		_tab_buttons[tid] = b

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)

	_tab_pages["flock"] = _build_flock_page()
	_tab_pages["comforts"] = _build_comforts_page()
	_tab_pages["sounds"] = _build_sounds_page()
	_tab_pages["sleep"] = _build_sleep_page()
	_tab_pages["rem"] = _build_rem_page()
	for k in _tab_pages.keys():
		stack.add_child(_tab_pages[k])


func _select_tab(tid: String) -> void:
	_active_tab = tid
	for k in _tab_pages.keys():
		(_tab_pages[k] as Control).visible = (String(k) == tid)
	for k2 in _tab_buttons.keys():
		var btn: Button = _tab_buttons[k2]
		if String(k2) == tid:
			btn.add_theme_stylebox_override("normal", SleepUiTheme.make_button_style(SleepUiTheme.COL_BG_BTN_ACTIVE, SleepUiTheme.COL_BORDER_GOLD, 8, 6, 5))
		else:
			btn.remove_theme_stylebox_override("normal")


func _build_flock_page() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 7)

	var intro := Label.new()
	intro.text = "Each companion gently appears in your moonlit meadow and gathers Dream Dew while you rest."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 12)
	intro.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_DIM)
	vb.add_child(intro)

	for comp in SleepData.COMPANIONS:
		var cid: String = String(comp["id"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SleepUiTheme.make_panel_style(SleepUiTheme.COL_BG_CARD, SleepUiTheme.COL_BORDER, 10, 8))
		vb.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var top_r := HBoxContainer.new()
		cvb.add_child(top_r)

		var title_l := Label.new()
		title_l.text = "%s  %s" % [String(comp["icon"]), String(comp["name"])]
		title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_l.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_WARM)
		top_r.add_child(title_l)

		var cnt_l := Label.new()
		cnt_l.text = "×0"
		cnt_l.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
		top_r.add_child(cnt_l)

		var desc_l := Label.new()
		desc_l.text = String(comp["desc"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_l.add_theme_font_size_override("font_size", 11)
		desc_l.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_DIM)
		cvb.add_child(desc_l)

		var bot_r := HBoxContainer.new()
		cvb.add_child(bot_r)

		var dps_l := Label.new()
		dps_l.text = "+%s/s each" % SleepData.format_num(float(comp["base_dps"]))
		dps_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dps_l.add_theme_font_size_override("font_size", 11)
		dps_l.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_MINT)
		bot_r.add_child(dps_l)

		var buy_b := Button.new()
		buy_b.text = "✦ %s" % SleepData.format_num(float(comp["base_cost"]))
		buy_b.pressed.connect(func() -> void:
			buy_companion_requested.emit(cid)
		)
		bot_r.add_child(buy_b)

		_comp_rows[cid] = {"count": cnt_l, "btn": buy_b, "dps": dps_l}

	return vb


func _build_comforts_page() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 7)

	var intro := Label.new()
	intro.text = "Cozy bedtime comforts deepen Stillness, boost counting sheep, and enrich overnight offline sleep."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 12)
	intro.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_DIM)
	vb.add_child(intro)

	for up in SleepData.COMFORTS:
		var uid: String = String(up["id"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SleepUiTheme.make_panel_style(SleepUiTheme.COL_BG_CARD, SleepUiTheme.COL_BORDER, 10, 8))
		vb.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)

		var row := HBoxContainer.new()
		cvb.add_child(row)

		var nm := Label.new()
		nm.text = String(up["name"])
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_WARM)
		row.add_child(nm)

		var btn := Button.new()
		btn.text = "✦ %s" % SleepData.format_num(float(up["cost"]))
		btn.pressed.connect(func() -> void:
			buy_comfort_requested.emit(uid)
		)
		row.add_child(btn)

		var ds := Label.new()
		ds.text = String(up["desc"])
		ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ds.add_theme_font_size_override("font_size", 11)
		ds.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_DIM)
		cvb.add_child(ds)

		_comfort_rows[uid] = {"card": card, "btn": btn}

	return vb


func _build_sounds_page() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)

	var intro := Label.new()
	intro.text = "Blend seamless sleep soundscapes to match your bedroom. Zero sharp sounds, zero loop seams."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_font_size_override("font_size", 12)
	intro.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_DIM)
	vb.add_child(intro)

	# One-click soundscape presets
	var presets_flow := HFlowContainer.new()
	presets_flow.add_theme_constant_override("h_separation", 6)
	presets_flow.add_theme_constant_override("v_separation", 6)
	vb.add_child(presets_flow)
	var presets := [
		["rainy_attic", "🌧 Rainy Attic"],
		["ocean_drift", "🌊 Ocean Drift"],
		["deep_delta", "☾ Deep Delta"],
		["music_box", "🎵 Lullaby"],
		["silent_night", "Quiet"],
	]
	for pr in presets:
		var pid: String = String(pr[0])
		var pb := Button.new()
		pb.text = String(pr[1])
		pb.add_theme_font_size_override("font_size", 11)
		pb.pressed.connect(func() -> void:
			SfxPlayer.play("ui_soft")
			SoundscapeManager.apply_preset_mix(pid)
		)
		presets_flow.add_child(pb)

	# Individual 5 soundscape sliders
	for tr in SoundscapeManager.TRACKS:
		var tid: String = String(tr["id"])
		var sl: HSlider = _add_labeled_slider(vb, String(tr["label"]), GameSettings.get_channel_volume(tid), func(val: float) -> void:
			GameSettings.set_channel_volume(tid, val)
		)
		_channel_sliders[tid] = sl

	var sep := HSeparator.new()
	sep.modulate = Color(1.0, 1.0, 1.0, 0.2)
	vb.add_child(sep)

	_master_slider = _add_labeled_slider(vb, "Master Sleep Volume", GameSettings.master_volume, func(val: float) -> void:
		GameSettings.set_master_volume(val)
	)
	_sfx_slider = _add_labeled_slider(vb, "Soft Velvet Chimes", GameSettings.sfx_volume, func(val: float) -> void:
		GameSettings.set_sfx_volume(val)
	)

	return vb


func _build_sleep_page() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)

	# Guided Breathing Cadence
	var bh := Label.new()
	bh.text = "Guided Moon Breathing"
	bh.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	vb.add_child(bh)

	for bm in SleepData.BREATHING_MODES:
		var mid: int = int(bm["id"])
		var b := Button.new()
		b.text = String(bm["label"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = String(bm["desc"])
		b.pressed.connect(func() -> void:
			SfxPlayer.play("ui_soft")
			GameSettings.set_breathing_mode(mid)
		)
		vb.add_child(b)
		_breath_btns[mid] = b

	_breath_text_chk = CheckButton.new()
	_breath_text_chk.text = "Show quiet breath & bedtime whispers"
	_breath_text_chk.button_pressed = GameSettings.show_breath_text
	_breath_text_chk.toggled.connect(func(on: bool) -> void:
		GameSettings.show_breath_text = on
		GameSettings.save_settings()
	)
	vb.add_child(_breath_text_chk)

	# Circadian Warmth & Dimming
	var ch := Label.new()
	ch.text = "Eye Comfort & Low-Blue-Light"
	ch.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	vb.add_child(ch)

	_warmth_slider = _add_labeled_slider(vb, "Candlelight Amber Filter", GameSettings.warmth_filter, func(val: float) -> void:
		GameSettings.set_warmth_filter(val)
	)
	_dim_slider = _add_labeled_slider(vb, "Bedtime Screen Dimmer", GameSettings.screen_dim / 0.78, func(val: float) -> void:
		GameSettings.set_screen_dim(val * 0.78)
	)

	# Bedtime Sleep Timer (auto fades audio + dims screen gently over last 3 minutes!)
	var th_l := Label.new()
	th_l.text = "Sleep Timer (Gradual Fade to Dark)"
	th_l.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	vb.add_child(th_l)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 5)
	vb.add_child(t_row)
	for mins in [0, 15, 30, 45, 60]:
		var tb := Button.new()
		tb.text = "Off" if mins == 0 else ("%dm" % mins)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var m_val: int = mins
		tb.pressed.connect(func() -> void:
			SfxPlayer.play("ui_soft")
			sleep_timer_selected.emit(m_val)
			_highlight_timer_btn(m_val)
		)
		t_row.add_child(tb)
		_timer_btns[mins] = tb
	_highlight_timer_btn(0)

	# Celestial Night Sky Palettes
	var ph := Label.new()
	ph.text = "Night Sky Palette"
	ph.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	vb.add_child(ph)

	for pal in SleepData.SKY_PALETTES:
		var pid: String = String(pal["id"])
		var req: int = int(pal["pearls_req"])
		var pb := Button.new()
		pb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pb.text = String(pal["name"]) if req == 0 else ("%s  (☾ %d Pearls)" % [String(pal["name"]), req])
		pb.pressed.connect(func() -> void:
			if state != null and state.lucid_pearls >= req:
				SfxPlayer.play("dew_gather", 0.03, 0.7)
				GameSettings.set_sky_palette(pid)
			else:
				show_toast("Drift into deeper REM to gather %d Lucid Pearls." % req)
		)
		vb.add_child(pb)
		_palette_btns[pid] = {"btn": pb, "req": req, "name": String(pal["name"])}

	return vb


func _build_rem_page() -> VBoxContainer:
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)

	var h := Label.new()
	h.text = "Drift Into Deeper REM Sleep"
	h.add_theme_font_size_override("font_size", 15)
	h.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	vb.add_child(h)

	var desc := Label.new()
	desc.text = "When your meadow overflows with Dream Dew (25K+), softly let go of this dream to enter a deeper stage of REM slumber. You awaken in the new dream with permanent Lucid Pearls (+25% all Dream Dew each) and unlock rare night skies."
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 12)
	desc.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_DIM)
	vb.add_child(desc)

	_rem_info_label = Label.new()
	_rem_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rem_info_label.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_WARM)
	vb.add_child(_rem_info_label)

	_rem_btn = Button.new()
	_rem_btn.text = "☾ Drift Deeper"
	_rem_btn.pressed.connect(func() -> void:
		rem_drift_requested.emit()
	)
	vb.add_child(_rem_btn)

	return vb


func _add_labeled_slider(parent: Control, label_text: String, init_val: float, cb: Callable) -> HSlider:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	parent.add_child(box)

	var top := HBoxContainer.new()
	box.add_child(top)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 12)
	top.add_child(lbl)

	var pct := Label.new()
	pct.text = "%d%%" % int(round(init_val * 100.0))
	pct.add_theme_font_size_override("font_size", 11)
	pct.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	top.add_child(pct)

	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.01
	sl.value = clampf(init_val, 0.0, 1.0)
	sl.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % int(round(v * 100.0))
		cb.call(v)
	)
	box.add_child(sl)
	_slider_pcts[sl] = pct
	return sl


func _highlight_timer_btn(sel_mins: int) -> void:
	for k in _timer_btns.keys():
		var b: Button = _timer_btns[k]
		if int(k) == sel_mins:
			b.add_theme_stylebox_override("normal", SleepUiTheme.make_button_style(SleepUiTheme.COL_BG_BTN_ACTIVE, SleepUiTheme.COL_BORDER_GOLD, 8, 6, 5))
		else:
			b.remove_theme_stylebox_override("normal")


func _set_slider_sync(sl: HSlider, v: float) -> void:
	if sl == null:
		return
	var cv: float = clampf(v, 0.0, 1.0)
	sl.set_value_no_signal(cv)
	if _slider_pcts.has(sl):
		(_slider_pcts[sl] as Label).text = "%d%%" % int(round(cv * 100.0))


func _sync_settings_controls() -> void:
	for tid in _channel_sliders.keys():
		_set_slider_sync(_channel_sliders[tid] as HSlider, GameSettings.get_channel_volume(String(tid)))
	_set_slider_sync(_master_slider, GameSettings.master_volume)
	_set_slider_sync(_sfx_slider, GameSettings.sfx_volume)
	_set_slider_sync(_warmth_slider, GameSettings.warmth_filter)
	_set_slider_sync(_dim_slider, GameSettings.screen_dim / 0.78)
	for mid in _breath_btns.keys():
		var b: Button = _breath_btns[mid]
		if int(mid) == GameSettings.breathing_mode:
			b.add_theme_stylebox_override("normal", SleepUiTheme.make_button_style(SleepUiTheme.COL_BG_BTN_ACTIVE, SleepUiTheme.COL_BORDER_GOLD, 9, 10, 6))
		else:
			b.remove_theme_stylebox_override("normal")
	for pid in _palette_btns.keys():
		var d: Dictionary = _palette_btns[pid]
		var pb: Button = d["btn"]
		if String(pid) == GameSettings.sky_palette_id:
			pb.add_theme_stylebox_override("normal", SleepUiTheme.make_button_style(SleepUiTheme.COL_BG_BTN_ACTIVE, SleepUiTheme.COL_BORDER_GOLD, 9, 10, 6))
		else:
			pb.remove_theme_stylebox_override("normal")


func _build_toast() -> void:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_top = -62
	wrap.offset_bottom = -18
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", SleepUiTheme.make_panel_style(Color(0.08, 0.09, 0.16, 0.88), SleepUiTheme.COL_BORDER_GOLD, 14, 10))
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	_toast_panel.add_child(_toast_label)


func show_toast(msg: String, duration: float = 3.6) -> void:
	_toast_label.text = msg
	_toast_timer = duration
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0


func show_good_morning_summary(elapsed_sec: float, earned_dew: float, sheep_bonus: int) -> void:
	if _morning_modal != null and is_instance_valid(_morning_modal):
		_morning_modal.queue_free()
	_morning_modal = CenterContainer.new()
	_morning_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_morning_modal)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(420, 0)
	card.add_theme_stylebox_override("panel", SleepUiTheme.make_panel_style(Color(0.07, 0.08, 0.15, 0.96), SleepUiTheme.COL_BORDER_GOLD, 16, 22))
	_morning_modal.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var title := Label.new()
	title.text = "☾  Welcome Back to Slumber Meadow"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_GOLD)
	vb.add_child(title)

	var hrs: int = int(elapsed_sec) / 3600
	var mins: int = (int(elapsed_sec) % 3600) / 60
	var time_str: String = ("%dh %dm" % [hrs, mins]) if hrs > 0 else ("%dm" % maxi(1, mins))

	var body := Label.new()
	body.text = "While you rested for %s, your quiet meadow kept watching over you:\n\n✦  +%s Dream Dew gathered\n🐑  +%d sleeping sheep counted" % [time_str, SleepData.format_num(earned_dew), sheep_bonus]
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", SleepUiTheme.COL_TEXT_WARM)
	vb.add_child(body)

	var ok_btn := Button.new()
	ok_btn.text = "Settle Back In"
	ok_btn.pressed.connect(func() -> void:
		SfxPlayer.play("breath_chime", 0.02, 0.75)
		if _morning_modal != null and is_instance_valid(_morning_modal):
			_morning_modal.queue_free()
			_morning_modal = null
	)
	vb.add_child(ok_btn)


func set_timer_readout(remaining_sec: float) -> void:
	if remaining_sec <= 0.0:
		_timer_badge.visible = false
	else:
		var m: int = int(remaining_sec) / 60
		var s: int = int(remaining_sec) % 60
		_timer_badge.text = "⏳ %d:%02d" % [m, s]
		_timer_badge.visible = true


func refresh_state(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		_toast_panel.modulate.a = clampf(_toast_timer / 0.8, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast_panel.visible = false

	if state == null:
		return

	_dew_label.text = "✦ %s Dew" % SleepData.format_num(state.dream_dew)
	_rate_label.text = "(+%s/s)" % SleepData.format_num(state.get_effective_dps())
	_sheep_label.text = "🐑 %d" % state.sheep_counted

	var breath_tag: String = " · Breath+" if state.breath_buff_timer > 0.0 else ""
	_still_label.text = "☾ Stillness ×%.1f%s" % [state.stillness_mult, breath_tag]

	# Update visible drawer page efficiently
	if _drawer.visible:
		if _active_tab == "flock":
			for comp in SleepData.COMPANIONS:
				var cid: String = String(comp["id"])
				var row: Dictionary = _comp_rows[cid]
				var cnt: int = state.get_companion_count(cid)
				var cost: float = state.get_companion_cost(cid)
				(row["count"] as Label).text = "×%d" % cnt
				var btn: Button = row["btn"]
				btn.text = "✦ %s" % SleepData.format_num(cost)
				btn.disabled = (state.dream_dew + 0.001 < cost)
		elif _active_tab == "comforts":
			for up in SleepData.COMFORTS:
				var uid: String = String(up["id"])
				var row_u: Dictionary = _comfort_rows[uid]
				var owned: bool = state.has_comfort(uid)
				var card_u: PanelContainer = row_u["card"]
				var btn_u: Button = row_u["btn"]
				if owned:
					btn_u.text = "Cozy ✓"
					btn_u.disabled = true
					card_u.modulate = Color(0.76, 0.84, 0.78, 0.65)
				else:
					var c_u: float = float(up["cost"])
					btn_u.text = "✦ %s" % SleepData.format_num(c_u)
					btn_u.disabled = (state.dream_dew + 0.001 < c_u)
					card_u.modulate = Color.WHITE
		elif _active_tab == "sleep":
			for pid in _palette_btns.keys():
				var pd: Dictionary = _palette_btns[pid]
				var req: int = int(pd["req"])
				var unlocked: bool = state.lucid_pearls >= req
				var pb: Button = pd["btn"]
				pb.text = String(pd["name"]) if unlocked else ("%s  (☾ %d Pearls)" % [String(pd["name"]), req])
				pb.modulate = Color.WHITE if unlocked else Color(0.68, 0.68, 0.76, 0.72)
		elif _active_tab == "rem":
			var pend: int = state.get_pending_pearls()
			var bonus_pct: int = state.lucid_pearls * 25
			_rem_info_label.text = (
				"Current Stage: %s\n"
				+ "Lucid Pearls: ☾ %d  (+%d%% permanent Dream Dew)\n"
				+ "Dream Dew This Night: ✦ %s\n"
				+ "Deep Breaths Taken: %d\n"
				+ "Pending Pearls on Drift: +%d"
			) % [
				state.get_rem_stage_title(),
				state.lucid_pearls,
				bonus_pct,
				SleepData.format_num(state.total_dew_run),
				state.breaths_completed,
				pend,
			]
			_rem_btn.disabled = (pend <= 0)
			_rem_btn.text = ("☾ Drift Into Deeper REM (+%d Pearls)" % pend) if pend > 0 else "Gather 25K Dream Dew to Drift Deeper"
