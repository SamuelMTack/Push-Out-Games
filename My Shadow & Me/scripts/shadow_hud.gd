class_name ShadowHud
extends CanvasLayer
## Cozy Tamagotchi HUD for My Shadow & Me:
## - Centered Top Vitality & Shared Age Header (Name, Age, Life Chapter, Nourish/Joy/Rest, Bond, Motes, Time Pace)
## - Centered Bottom 6-Button Tamagotchi Dock (Feed, Train, Talk, Play, Nap, Memories)
## - Contextual Pop-Up Action Cards (Dusk Treats, Puppet Trainer, Age-Aware Dialogue, Mini-Game Picker, Scrapbook).

signal feed_requested(treat_id: String)
signal train_start_requested
signal form_selected(form_id: String)
signal talk_choice_made(choice: Dictionary)
signal play_firefly_requested
signal play_mirror_requested
signal nap_toggled
signal pace_cycled
signal sun_angle_changed(val: float)
signal rename_requested(new_name: String)
signal next_generation_requested

var state: ShadowState = null
var _root: Control

# Top Vitality & Shared Age Strip
var _title_lbl: Label
var _mood_lbl: Label
var _bar_nourish: ProgressBar
var _bar_joy: ProgressBar
var _bar_energy: ProgressBar
var _bond_lbl: Label
var _motes_lbl: Label
var _pace_btn: Button
var _mute_btn: Button
var _nap_btn: Button

# Active Game / Training Status Banner
var _banner_panel: PanelContainer
var _banner_lbl: Label

# Contextual Pop-up Card above Bottom Dock
var _card_wrap: CenterContainer
var _card_panel: PanelContainer
var _card_body: VBoxContainer
var _open_panel: String = ""  # "", "feed", "train", "talk", "play", "memories"
var _talk_idx_per_stage: Dictionary = {}

# Gentle Toast
var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_t: float = 0.0

const PACE_LABELS := ["Pace: Gentle", "Pace: Story", "Pace: Slow", "Pace: Paused"]


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = ShadowUiTheme.build_theme()
	add_child(_root)

	_build_top_bar()
	_build_activity_banner()
	_build_popup_holder()
	_build_bottom_dock()
	_build_toast()


func _build_top_bar() -> void:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wrap.offset_top = 10
	wrap.offset_bottom = 78
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)

	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ShadowUiTheme.panel_sb(ShadowUiTheme.BG_PANEL, ShadowUiTheme.BORDER_SOFT, 14, 10))
	wrap.add_child(bar)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	bar.add_child(vb)

	# Row 1: Shadow Name + Shared Age + Life Chapter + Mood + Pace & Mute
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 12)
	vb.add_child(r1)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 15)
	_title_lbl.add_theme_color_override("font_color", ShadowUiTheme.TEXT_GOLD)
	r1.add_child(_title_lbl)

	_mood_lbl = Label.new()
	_mood_lbl.add_theme_font_size_override("font_size", 12)
	_mood_lbl.add_theme_color_override("font_color", ShadowUiTheme.TEXT_MINT)
	r1.add_child(_mood_lbl)

	_pace_btn = Button.new()
	_pace_btn.text = "Pace: Story"
	_pace_btn.add_theme_font_size_override("font_size", 11)
	_pace_btn.tooltip_text = "Choose how fast you and your shadow grow older together (or pause aging!)"
	_pace_btn.pressed.connect(func() -> void:
		SfxPlayer.play("ui_soft")
		pace_cycled.emit()
	)
	r1.add_child(_pace_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "♪ On"
	_mute_btn.add_theme_font_size_override("font_size", 11)
	_mute_btn.pressed.connect(func() -> void:
		MusicManager.muted = not MusicManager.muted
		SfxPlayer.muted = MusicManager.muted
		_mute_btn.text = "♪ Off" if MusicManager.muted else "♪ On"
	)
	r1.add_child(_mute_btn)

	# Row 2: Compact Tamagotchi Meters (Nourish, Joy, Rest) + Bond + Shadow Motes
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 12)
	vb.add_child(r2)

	_bar_nourish = _add_mini_meter(r2, "Dusk", Color(0.72, 0.56, 0.94))
	_bar_joy = _add_mini_meter(r2, "Joy", Color(0.98, 0.78, 0.42))
	_bar_energy = _add_mini_meter(r2, "Rest", Color(0.56, 0.86, 0.76))

	_bond_lbl = Label.new()
	_bond_lbl.add_theme_color_override("font_color", ShadowUiTheme.TEXT_ROSE)
	_bond_lbl.text = "♥ Bond 12"
	r2.add_child(_bond_lbl)

	_motes_lbl = Label.new()
	_motes_lbl.add_theme_color_override("font_color", ShadowUiTheme.TEXT_GOLD)
	_motes_lbl.text = "✦ 24 Motes"
	r2.add_child(_motes_lbl)


func _add_mini_meter(parent: Control, lbl_txt: String, fill_c: Color) -> ProgressBar:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	parent.add_child(hb)
	var l := Label.new()
	l.text = lbl_txt
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", ShadowUiTheme.TEXT_DIM)
	hb.add_child(l)

	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(78, 12)
	pb.max_value = 100.0
	pb.value = 80.0
	pb.show_percentage = false
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_c
	fg.set_corner_radius_all(4)
	pb.add_theme_stylebox_override("fill", fg)
	hb.add_child(pb)
	return pb


func _build_activity_banner() -> void:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wrap.offset_top = 84
	wrap.offset_bottom = 122
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)

	_banner_panel = PanelContainer.new()
	_banner_panel.add_theme_stylebox_override("panel", ShadowUiTheme.panel_sb(Color(0.14, 0.12, 0.22, 0.92), ShadowUiTheme.BORDER_GOLD, 12, 8))
	_banner_panel.visible = false
	_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(_banner_panel)

	_banner_lbl = Label.new()
	_banner_lbl.add_theme_color_override("font_color", ShadowUiTheme.TEXT_GOLD)
	_banner_panel.add_child(_banner_lbl)


func set_activity_status(txt: String) -> void:
	_banner_panel.visible = not txt.is_empty()
	_banner_lbl.text = txt
	if not txt.is_empty():
		close_panel()


func _build_popup_holder() -> void:
	_card_wrap = CenterContainer.new()
	_card_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_card_wrap.offset_top = -360
	_card_wrap.offset_bottom = -78
	_card_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_card_wrap)

	_card_panel = PanelContainer.new()
	_card_panel.custom_minimum_size = Vector2(540, 0)
	_card_panel.add_theme_stylebox_override("panel", ShadowUiTheme.panel_sb(Color(0.11, 0.10, 0.17, 0.94), ShadowUiTheme.BORDER_GOLD, 14, 14))
	_card_panel.visible = false
	_card_wrap.add_child(_card_panel)

	_card_body = VBoxContainer.new()
	_card_body.add_theme_constant_override("separation", 8)
	_card_panel.add_child(_card_body)


func _build_bottom_dock() -> void:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	wrap.offset_top = -68
	wrap.offset_bottom = -12
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)

	var dock := PanelContainer.new()
	dock.add_theme_stylebox_override("panel", ShadowUiTheme.panel_sb(ShadowUiTheme.BG_PANEL, ShadowUiTheme.BORDER_SOFT, 16, 8))
	wrap.add_child(dock)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	dock.add_child(hb)

	_add_dock_btn(hb, "🍪 Feed", func() -> void: _toggle_panel("feed"))
	_add_dock_btn(hb, "✨ Train", func() -> void: _toggle_panel("train"))
	_add_dock_btn(hb, "💬 Talk", func() -> void: _toggle_panel("talk"))
	_add_dock_btn(hb, "🎮 Play", func() -> void: _toggle_panel("play"))

	_nap_btn = _add_dock_btn(hb, "☾ Nap Together", func() -> void:
		close_panel()
		nap_toggled.emit()
	)
	_add_dock_btn(hb, "📖 Memories", func() -> void: _toggle_panel("memories"))


func _add_dock_btn(parent: Control, label: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = label
	b.pressed.connect(func() -> void:
		SfxPlayer.play("ui_soft")
		cb.call()
	)
	parent.add_child(b)
	return b


func close_panel() -> void:
	_open_panel = ""
	_card_panel.visible = false


func has_open_panel() -> bool:
	return not _open_panel.is_empty()


func _clear_card() -> void:
	for ch in _card_body.get_children():
		ch.queue_free()


func _add_card_header(title: String) -> void:
	var top := HBoxContainer.new()
	_card_body.add_child(top)
	var l := Label.new()
	l.text = title
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", ShadowUiTheme.TEXT_GOLD)
	top.add_child(l)
	var x_b := Button.new()
	x_b.text = "✕"
	x_b.add_theme_font_size_override("font_size", 11)
	x_b.pressed.connect(func() -> void:
		SfxPlayer.play("ui_soft")
		close_panel()
	)
	top.add_child(x_b)


func _toggle_panel(kind: String) -> void:
	if _open_panel == kind:
		close_panel()
		return
	_open_panel = kind
	_clear_card()
	_card_panel.visible = true
	if state == null:
		return

	match kind:
		"feed":
			_populate_feed_card()
		"train":
			_populate_train_card()
		"talk":
			_populate_talk_card()
		"play":
			_populate_play_card()
		"memories":
			_populate_memories_card()


func _populate_feed_card() -> void:
	_add_card_header("Feed %s · ✦ %d Shadow Motes" % [state.shadow_name, state.shadow_motes])
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_card_body.add_child(grid)

	for tr in ShadowData.TREATS:
		var tid: String = String(tr["id"])
		var cost: int = int(tr["cost"])
		var b := Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(246, 0)
		var c_str: String = "Free" if cost == 0 else ("✦ %d" % cost)
		b.text = "%s (%s)\n%s" % [String(tr["name"]), c_str, String(tr["desc"])]
		b.add_theme_font_size_override("font_size", 11)
		b.disabled = (state.shadow_motes < cost)
		b.pressed.connect(func() -> void:
			feed_requested.emit(tid)
			close_panel()
		)
		grid.add_child(b)


func _populate_train_card() -> void:
	_add_card_header("Train Shadow-Puppet Art (Rank %d / %d)" % [state.train_level, ShadowData.TRICKS.size() - 1])
	var info := Label.new()
	var nxt_xp: float = state.get_xp_for_next_trick()
	info.text = "Practice rhythmic focus rings with %s to unlock graceful shadow-puppet forms! (XP: %d / %d)" % [state.shadow_name, int(state.train_xp), int(nxt_xp)]
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 12)
	info.add_theme_color_override("font_color", ShadowUiTheme.TEXT_DIM)
	_card_body.add_child(info)

	var go_btn := Button.new()
	go_btn.text = "✨ Begin Rhythm Training Session (-11 Rest · Earns XP & Motes)"
	go_btn.disabled = state.is_napping
	go_btn.pressed.connect(func() -> void:
		close_panel()
		train_start_requested.emit()
	)
	_card_body.add_child(go_btn)

	var fl := Label.new()
	fl.text = "Unlocked Shadow Forms (click to transform %s!):" % state.shadow_name
	fl.add_theme_font_size_override("font_size", 12)
	fl.add_theme_color_override("font_color", ShadowUiTheme.TEXT_MINT)
	_card_body.add_child(fl)

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 6)
	flow.add_theme_constant_override("v_separation", 6)
	_card_body.add_child(flow)
	for tk in ShadowData.TRICKS:
		var fid: String = String(tk["id"])
		var unlocked: bool = state.is_trick_unlocked(fid)
		var fb := Button.new()
		fb.text = String(tk["name"]) if unlocked else ("🔒 %s" % String(tk["name"]))
		fb.disabled = not unlocked
		fb.tooltip_text = String(tk["desc"])
		fb.add_theme_font_size_override("font_size", 11)
		if state.active_form == fid:
			fb.add_theme_stylebox_override("normal", ShadowUiTheme.btn_sb(ShadowUiTheme.BG_BTN_ACT, ShadowUiTheme.BORDER_GOLD, 9, 10, 5))
		fb.pressed.connect(func() -> void:
			form_selected.emit(fid)
			close_panel()
		)
		flow.add_child(fb)


func _populate_talk_card() -> void:
	var st: Dictionary = state.get_stage()
	var st_id: String = String(st["id"])
	_add_card_header("Heart-to-Heart · %s (Age %d · %s)" % [state.shadow_name, int(floor(state.age_years)), String(st["title"])])

	var list: Array = ShadowData.CONVERSATIONS.get(st_id, ShadowData.CONVERSATIONS["childhood"])
	var idx: int = int(_talk_idx_per_stage.get(st_id, 0)) % list.size()
	_talk_idx_per_stage[st_id] = idx + 1
	var convo: Dictionary = list[idx]

	var prompt_l := Label.new()
	prompt_l.text = "\"%s\"" % String(convo["prompt"])
	prompt_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_l.add_theme_font_size_override("font_size", 14)
	prompt_l.add_theme_color_override("font_color", ShadowUiTheme.TEXT_CREAM)
	_card_body.add_child(prompt_l)

	var choices: Array = convo["choices"]
	for ch in choices:
		var ch_d: Dictionary = ch
		var cb := Button.new()
		cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cb.text = "›  %s" % String(ch_d["text"])
		cb.pressed.connect(func() -> void:
			talk_choice_made.emit(ch_d)
			close_panel()
		)
		_card_body.add_child(cb)


func _populate_play_card() -> void:
	_add_card_header("Play With %s" % state.shadow_name)
	var tip := Label.new()
	tip.text = "Tip: You can also pet %s anytime by clicking directly on the floor!" % state.shadow_name
	tip.add_theme_font_size_override("font_size", 12)
	tip.add_theme_color_override("font_color", ShadowUiTheme.TEXT_DIM)
	_card_body.add_child(tip)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_card_body.add_child(row)

	var b1 := Button.new()
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b1.text = "✨ Firefly Tag (16s)\nClick glowing fireflies to guide\nyour shadow leaping to catch them!"
	b1.disabled = state.is_napping
	b1.pressed.connect(func() -> void:
		close_panel()
		play_firefly_requested.emit()
	)
	row.add_child(b1)

	var b2 := Button.new()
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b2.text = "🎵 Mirror Dance\nWatch your shadow's 4 playful poses,\nthen mirror the sequence back!"
	b2.disabled = state.is_napping
	b2.pressed.connect(func() -> void:
		close_panel()
		play_mirror_requested.emit()
	)
	row.add_child(b2)


func _populate_memories_card() -> void:
	_add_card_header("Scrapbook & Room Sunbeam · Gen %d" % state.generation)

	# Name editor + Sunbeam angle slider
	var top_ctrl := HBoxContainer.new()
	top_ctrl.add_theme_constant_override("separation", 8)
	_card_body.add_child(top_ctrl)

	var nl := Label.new()
	nl.text = "Name:"
	top_ctrl.add_child(nl)
	var le := LineEdit.new()
	le.text = state.shadow_name
	le.max_length = 16
	le.custom_minimum_size = Vector2(120, 0)
	top_ctrl.add_child(le)
	var ren_b := Button.new()
	ren_b.text = "Rename"
	ren_b.add_theme_font_size_override("font_size", 11)
	ren_b.pressed.connect(func() -> void:
		var cleaned: String = le.text.strip_edges()
		if not cleaned.is_empty():
			rename_requested.emit(cleaned)
			close_panel()
	)
	top_ctrl.add_child(ren_b)

	var sl_l := Label.new()
	sl_l.text = "Sun Angle:"
	top_ctrl.add_child(sl_l)
	var sl := HSlider.new()
	sl.custom_minimum_size = Vector2(125, 16)
	sl.min_value = -1.0
	sl.max_value = 1.0
	sl.step = 0.02
	sl.value = state.sun_angle
	sl.value_changed.connect(func(v: float) -> void:
		sun_angle_changed.emit(v)
	)
	top_ctrl.add_child(sl)

	var pers_l := Label.new()
	pers_l.text = "Personality: %s · Tricks Learned: %d/%d · Bond ♥ %d" % [state.get_dominant_personality(), state.train_level, ShadowData.TRICKS.size() - 1, int(state.bond)]
	pers_l.add_theme_font_size_override("font_size", 12)
	pers_l.add_theme_color_override("font_color", ShadowUiTheme.TEXT_MINT)
	_card_body.add_child(pers_l)

	# Scrollable Scrapbook Memories
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(510, 128)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card_body.add_child(sc)

	var mvb := VBoxContainer.new()
	mvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mvb.add_theme_constant_override("separation", 4)
	sc.add_child(mvb)
	for i in range(state.memories.size() - 1, -1, -1):
		var md: Dictionary = state.memories[i]
		var ml := Label.new()
		ml.text = "• Age %d — %s" % [int(md.get("age", 6)), String(md.get("text", ""))]
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ml.add_theme_font_size_override("font_size", 11)
		ml.add_theme_color_override("font_color", ShadowUiTheme.TEXT_CREAM)
		mvb.add_child(ml)

	# Tender Next-Generation option once you've grown into Timeless Elder (Age 75+)!
	if state.age_years >= 75.0:
		var gen_b := Button.new()
		gen_b.text = "✦ Pass the Afternoon Lantern (Begin Generation %d · Keeps Memories & Tricks)" % (state.generation + 1)
		gen_b.pressed.connect(func() -> void:
			close_panel()
			next_generation_requested.emit()
		)
		_card_body.add_child(gen_b)


func _build_toast() -> void:
	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wrap.offset_top = 126
	wrap.offset_bottom = 164
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(wrap)

	_toast_panel = PanelContainer.new()
	_toast_panel.add_theme_stylebox_override("panel", ShadowUiTheme.panel_sb(Color(0.12, 0.11, 0.18, 0.92), ShadowUiTheme.BORDER_GOLD, 12, 8))
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(_toast_panel)

	_toast_lbl = Label.new()
	_toast_lbl.add_theme_color_override("font_color", ShadowUiTheme.TEXT_GOLD)
	_toast_panel.add_child(_toast_lbl)


func show_toast(msg: String, duration: float = 3.8) -> void:
	_toast_lbl.text = msg
	_toast_t = duration
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0


func refresh_hud(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t = maxf(0.0, _toast_t - delta)
		_toast_panel.modulate.a = clampf(_toast_t / 0.7, 0.0, 1.0)
		if _toast_t <= 0.0:
			_toast_panel.visible = false

	if state == null:
		return

	var st: Dictionary = state.get_stage()
	var gen_str: String = (" · Gen %d" % state.generation) if state.generation > 1 else ""
	_title_lbl.text = "%s · Age %d · %s%s" % [state.shadow_name, int(floor(state.age_years)), String(st["title"]), gen_str]
	_mood_lbl.text = "%s (%s)" % [state.get_mood_label(), state.get_dominant_personality()]
	_bar_nourish.value = state.nourishment
	_bar_joy.value = state.joy
	_bar_energy.value = state.energy
	_bond_lbl.text = "♥ Bond %d" % int(state.bond)
	_motes_lbl.text = "✦ %d Motes" % state.shadow_motes
	_pace_btn.text = String(PACE_LABELS[clampi(state.time_pace, 0, PACE_LABELS.size() - 1)])
	_nap_btn.text = "☀ Wake Up" if state.is_napping else "☾ Nap Together"
