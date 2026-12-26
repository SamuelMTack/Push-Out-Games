extends Control

## Master Studio Controller for "Quantize Groove":
## Drives the live multi-track looping audio sequencer, 6 unique instrument toolbars,
## real-time Groove Multiplier & Loop Dividends, Take Lock-In payouts, and Genre Grid switching!

# Backdrop shader
var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial

# Core Studio Widgets
var _mixer: MixerRack
var _timeline: TimelineCanvas
var _shop: StudioShop
var _welcome_overlay: Control

# Top Transport Bar widgets
var _genre_badge: Label
var _tempo_label: Label
var _pp_label: Label
var _groove_bar: ProgressBar
var _groove_label: Label
var _mult_label: Label
var _play_btn: Button
var _click_btn: Button
var _mute_btn: Button
var _shop_btn: Button

# Dynamic Instrument Tool Strip widgets
var _tool_title: Label
var _tool_hint: Label
var _tool_controls: HBoxContainer
var _track_acc_label: Label
var _new_take_btn: Button
var _pulse_btn: Button

# Live Multi-Track State
var _tracks: Dictionary = {}       # inst_id -> Array[Dictionary]
var _take_paid: Dictionary = {}    # inst_id -> bool (true once current messy take locked & paid!)
var _active_inst: String = "drums"

# Sequencer Playhead State
var _playing: bool = false
var _playhead: float = 0.0
var _beat_pulse: float = 0.0
var _groove_energy: float = 0.25
var _streak_bonus: int = 0
var _loop_count: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_init_all_tracks(true)
	_apply_genre_visuals()
	_select_track("drums")
	GrooveData.points_changed.connect(func(_p: int) -> void: _refresh_header_and_rack())


func _make_style(bg: Color, border: Color, rad: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb


func _style_btn(btn: Button, bg: Color, border: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_style(bg, border, 8, 2))
	btn.add_theme_stylebox_override("hover", _make_style(bg.lightened(0.16), border.lightened(0.15), 8, 2))
	btn.add_theme_stylebox_override("pressed", _make_style(bg.darkened(0.14), Color(1.0, 0.90, 0.30), 8, 2))
	btn.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))


func _build_ui() -> void:
	# 1. Beat-Reactive Studio Shader Backdrop
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var sh: Shader = load("res://shaders/studio_bg.gdshader")
	if sh:
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = sh
		_bg_rect.material = _bg_mat
	else:
		_bg_rect.color = Color(0.05, 0.04, 0.12)
	add_child(_bg_rect)

	# 2. Main Studio Margin Layout
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)

	# --- TOP STUDIO TRANSPORT BAR ---
	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.04, 0.15, 0.94), Color(0.28, 0.88, 1.0, 0.72), 12, 2))
	root.add_child(top_bar)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 12)
	top_bar.add_child(top_hb)

	# Left Brand + Genre Badge
	var brand_vb := VBoxContainer.new()
	brand_vb.custom_minimum_size = Vector2(215, 0)
	top_hb.add_child(brand_vb)

	var logo_lbl := Label.new()
	logo_lbl.text = "QUANTIZE GROOVE"
	logo_lbl.add_theme_font_size_override("font_size", 20)
	logo_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	brand_vb.add_child(logo_lbl)

	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 8)
	brand_vb.add_child(g_row)

	_genre_badge = Label.new()
	_genre_badge.text = "NEO-SOUL STUDIO"
	_genre_badge.add_theme_font_size_override("font_size", 11)
	_genre_badge.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0))
	g_row.add_child(_genre_badge)

	_tempo_label = Label.new()
	_tempo_label.text = "96 BPM • 4/4"
	_tempo_label.add_theme_font_size_override("font_size", 11)
	_tempo_label.add_theme_color_override("font_color", Color(0.84, 0.86, 0.96))
	g_row.add_child(_tempo_label)

	# Transport Buttons
	_play_btn = Button.new()
	_play_btn.text = "PAUSE"
	_play_btn.custom_minimum_size = Vector2(78, 38)
	_style_btn(_play_btn, Color(0.14, 0.44, 0.34), Color(0.34, 1.0, 0.68))
	_play_btn.pressed.connect(func() -> void:
		_playing = not _playing
		_play_btn.text = "PAUSE" if _playing else "PLAY"
	)
	top_hb.add_child(_play_btn)

	_click_btn = Button.new()
	_click_btn.text = "CLICK ON"
	_click_btn.custom_minimum_size = Vector2(88, 38)
	_style_btn(_click_btn, Color(0.16, 0.14, 0.34), Color(0.40, 0.88, 1.0))
	_click_btn.pressed.connect(func() -> void:
		AudioSynth.metronome_on = not AudioSynth.metronome_on
		_click_btn.text = "CLICK ON" if AudioSynth.metronome_on else "CLICK OFF"
	)
	top_hb.add_child(_click_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "AUDIO"
	_mute_btn.custom_minimum_size = Vector2(70, 38)
	_style_btn(_mute_btn, Color(0.16, 0.12, 0.30), Color(0.65, 0.72, 0.95))
	_mute_btn.pressed.connect(func() -> void:
		AudioSynth.muted = not AudioSynth.muted
		_mute_btn.text = "MUTED" if AudioSynth.muted else "AUDIO"
	)
	top_hb.add_child(_mute_btn)

	# Center Groove Quality Meter + Multiplier
	var grv_vb := VBoxContainer.new()
	grv_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grv_vb.add_theme_constant_override("separation", 4)
	top_hb.add_child(grv_vb)

	var grv_top := HBoxContainer.new()
	grv_vb.add_child(grv_top)

	_groove_label = Label.new()
	_groove_label.text = "BAND GROOVE: 24%"
	_groove_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_groove_label.add_theme_font_size_override("font_size", 13)
	_groove_label.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
	grv_top.add_child(_groove_label)

	_mult_label = Label.new()
	_mult_label.text = "GROOVE x1.0  |  +0 PP/LOOP"
	_mult_label.add_theme_font_size_override("font_size", 13)
	_mult_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	grv_top.add_child(_mult_label)

	_groove_bar = ProgressBar.new()
	_groove_bar.min_value = 0.0
	_groove_bar.max_value = 100.0
	_groove_bar.value = 24.0
	_groove_bar.show_percentage = false
	_groove_bar.custom_minimum_size = Vector2(0, 14)
	var gbg := StyleBoxFlat.new()
	gbg.bg_color = Color(0.10, 0.07, 0.22)
	gbg.set_corner_radius_all(5)
	var gfg := StyleBoxFlat.new()
	gfg.bg_color = Color(0.28, 1.0, 0.72)
	gfg.set_corner_radius_all(5)
	_groove_bar.add_theme_stylebox_override("background", gbg)
	_groove_bar.add_theme_stylebox_override("fill", gfg)
	grv_vb.add_child(_groove_bar)

	# Right: Pocket Points + Upgrades / Genres Shop Button
	var pp_pill := PanelContainer.new()
	pp_pill.add_theme_stylebox_override("panel", _make_style(Color(0.15, 0.08, 0.28), Color(1.0, 0.86, 0.26), 10, 2))
	top_hb.add_child(pp_pill)

	_pp_label = Label.new()
	_pp_label.text = "80 PP"
	_pp_label.add_theme_font_size_override("font_size", 20)
	_pp_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.30))
	pp_pill.add_child(_pp_label)

	_shop_btn = Button.new()
	_shop_btn.text = "UPGRADES & GENRES"
	_shop_btn.custom_minimum_size = Vector2(182, 40)
	_style_btn(_shop_btn, Color(0.64, 0.16, 0.56), Color(1.0, 0.88, 0.28))
	_shop_btn.pressed.connect(func() -> void:
		AudioSynth.play_ui("metro_hi")
		_shop.open_shop()
	)
	top_hb.add_child(_shop_btn)

	# --- MAIN BODY: LEFT MIXER RACK | RIGHT QUANTIZE WORKSPACE ---
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	_mixer = MixerRack.new()
	_mixer.track_selected.connect(_select_track)
	_mixer.unlock_requested.connect(_on_quick_unlock_instrument)
	body.add_child(_mixer)

	var work_vb := VBoxContainer.new()
	work_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	work_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	work_vb.add_theme_constant_override("separation", 8)
	body.add_child(work_vb)

	# Dynamic Active Instrument Rule & Hardware Tool Strip
	var tool_panel := PanelContainer.new()
	tool_panel.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.05, 0.18, 0.94), Color(0.95, 0.32, 0.78, 0.72), 12, 2))
	work_vb.add_child(tool_panel)

	var tool_vb := VBoxContainer.new()
	tool_vb.add_theme_constant_override("separation", 6)
	tool_panel.add_child(tool_vb)

	var tr_top := HBoxContainer.new()
	tr_top.add_theme_constant_override("separation", 12)
	tool_vb.add_child(tr_top)

	_tool_title = Label.new()
	_tool_title.text = "KICK & SNARE — HARD GRID SNAP (1/4 & 1/8)"
	_tool_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tool_title.add_theme_font_size_override("font_size", 16)
	_tool_title.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0))
	tr_top.add_child(_tool_title)

	_track_acc_label = Label.new()
	_track_acc_label.text = "TRACK LOCK: 0%"
	_track_acc_label.add_theme_font_size_override("font_size", 15)
	_track_acc_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	tr_top.add_child(_track_acc_label)

	_tool_hint = Label.new()
	_tool_hint.text = "Drag off-beat notes onto vertical bars or tap SPACE as the playhead sweeps over them!"
	_tool_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tool_hint.add_theme_font_size_override("font_size", 12)
	_tool_hint.add_theme_color_override("font_color", Color(0.82, 0.86, 0.96))
	tool_vb.add_child(_tool_hint)

	# Row with instrument-specific slider/toggles + PULSE-SNAP + NEW MESSY TAKE!
	var tr_bot := HBoxContainer.new()
	tr_bot.add_theme_constant_override("separation", 10)
	tool_vb.add_child(tr_bot)

	_tool_controls = HBoxContainer.new()
	_tool_controls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tool_controls.add_theme_constant_override("separation", 8)
	tr_bot.add_child(_tool_controls)

	_pulse_btn = Button.new()
	_pulse_btn.text = "PULSE-SNAP [SPACE]"
	_pulse_btn.custom_minimum_size = Vector2(170, 34)
	_style_btn(_pulse_btn, Color(0.16, 0.38, 0.62), Color(0.35, 0.96, 1.0))
	_pulse_btn.pressed.connect(func() -> void: _timeline.pulse_snap_at_playhead())
	tr_bot.add_child(_pulse_btn)

	_new_take_btn = Button.new()
	_new_take_btn.text = "NEW MESSY TAKE"
	_new_take_btn.custom_minimum_size = Vector2(158, 34)
	_style_btn(_new_take_btn, Color(0.46, 0.16, 0.44), Color(1.0, 0.86, 0.28))
	_new_take_btn.pressed.connect(_record_new_messy_take)
	tr_bot.add_child(_new_take_btn)

	# Main Glowing Interactive Piano-Roll Timeline!
	_timeline = TimelineCanvas.new()
	_timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timeline.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_timeline.note_modified.connect(_on_note_modified)
	work_vb.add_child(_timeline)

	# Bottom Status / Shortcut Strip
	var foot := Label.new()
	foot.text = "TIP: Every unlocked instrument plays LIVE in your band! Hit >=88% on a messy take for a big Pocket Points payout, or let your locked band earn PP every loop! Keys: [SPACE] Pulse-Snap | [1-6] Switch Track | [P] Play/Pause"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 11)
	foot.add_theme_color_override("font_color", Color(0.68, 0.74, 0.90))
	root.add_child(foot)

	# 3. Studio Upgrades & Genre Modifiers Modal
	_shop = StudioShop.new()
	_shop.instrument_unlocked.connect(_on_instrument_unlocked)
	_shop.genre_activated.connect(_on_genre_activated)
	add_child(_shop)

	# 4. Sleek Launch Welcome Overlay
	_build_welcome_overlay()


func _build_welcome_overlay() -> void:
	_welcome_overlay = Control.new()
	_welcome_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_welcome_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.02, 0.09, 0.86)
	_welcome_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_welcome_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 470)
	card.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.04, 0.18, 0.98), Color(0.28, 0.94, 1.0), 18, 3))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 18)
	vb.add_child(top_hb)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(108, 108)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/branding/qg_icon.png"):
		icon_rect.texture = load("res://assets/branding/qg_icon.png")
	top_hb.add_child(icon_rect)

	var t_vb := VBoxContainer.new()
	t_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_child(t_vb)

	var t1 := Label.new()
	t1.text = "QUANTIZE GROOVE"
	t1.add_theme_font_size_override("font_size", 40)
	t1.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	t_vb.add_child(t1)

	var t2 := Label.new()
	t2.text = "Messy Jam  ->  Quantize  ->  Lock the Pocket  ->  Build a 6-Piece Band!"
	t2.add_theme_font_size_override("font_size", 15)
	t2.add_theme_color_override("font_color", Color(0.36, 0.96, 1.0))
	t_vb.add_child(t2)

	var rules := Label.new()
	rules.text = "Not every instrument wants robotic perfection — every upgrade changes HOW you quantize:\n  1. Kick & Snare: Hard magnetic 1/4 & 1/8 grid snap\n  2. Hi-Hats & Shakers: 1/16 subdivisions + Golden Swing Tilt (58-64%)\n  3. Bassline: Nudge OFF-GRID into the glowing Micro-Pocket Zone\n  4. Electric Piano: Fan flat chords across the Diagonal Strum-Cascade\n  5. Brass Horns: Lock onto dual-grid 3:4 Triplets & Euclidean Rings\n  6. Solo Sax (Master): Brush stiff MIDI notes with the De-Quantize Humanize Brush!"
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.add_theme_font_size_override("font_size", 14)
	rules.add_theme_color_override("font_color", Color(0.90, 0.92, 0.98))
	vb.add_child(rules)

	var go_btn := Button.new()
	go_btn.text = "DROP THE BEAT & START JAMMING"
	go_btn.custom_minimum_size = Vector2(360, 54)
	go_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	go_btn.add_theme_font_size_override("font_size", 18)
	_style_btn(go_btn, Color(0.64, 0.16, 0.56), Color(1.0, 0.88, 0.28))
	go_btn.pressed.connect(func() -> void:
		AudioSynth.play_ui("unlock")
		_welcome_overlay.visible = false
		_playing = true
		_play_btn.text = "PAUSE"
	)
	vb.add_child(go_btn)


func _init_all_tracks(make_active_messy: bool) -> void:
	_tracks.clear()
	_take_paid.clear()
	for inst in GrooveData.INSTRUMENTS:
		var iid: String = str(inst["id"])
		var is_messy: bool = (iid == _active_inst and make_active_messy) or (iid == "drums" and make_active_messy)
		_tracks[iid] = GrooveData.generate_track_notes(iid, is_messy)
		_take_paid[iid] = not is_messy
	_timeline.tracks = _tracks
	_refresh_header_and_rack()


func _apply_genre_visuals() -> void:
	var g := GrooveData.get_genre()
	_genre_badge.text = str(g["name"]).to_upper()
	var bpb: int = int(g["beats_per_bar"])
	var ts := "7/8" if bpb == 7 else ("%d/4" % bpb)
	_tempo_label.text = "%d BPM • %s • x%.2f PP" % [int(g["bpm"]), ts, float(g["pp_mult"])]
	if _bg_mat:
		_bg_mat.set_shader_parameter("bg_top", g["bg_top"])
		_bg_mat.set_shader_parameter("bg_bot", g["bg_bot"])
		_bg_mat.set_shader_parameter("accent_a", g["accent_a"])
		_bg_mat.set_shader_parameter("accent_b", g["accent_b"])


func _select_track(inst_id: String) -> void:
	if not GrooveData.is_instrument_unlocked(inst_id):
		return
	_active_inst = inst_id
	_timeline.active_inst_id = inst_id
	_mixer.active_inst_id = inst_id
	var inst := GrooveData.get_instrument(inst_id)
	_tool_title.text = "%s  —  %s" % [str(inst["name"]).to_upper(), str(inst["rule_title"])]
	_tool_title.add_theme_color_override("font_color", inst["color"])
	_tool_hint.text = str(inst["rule_hint"])
	_rebuild_instrument_tools(inst_id)
	_refresh_header_and_rack()


func _rebuild_instrument_tools(inst_id: String) -> void:
	for ch in _tool_controls.get_children():
		ch.queue_free()

	var g := GrooveData.get_genre()
	match inst_id:
		"drums":
			var l := Label.new()
			l.text = "MAGNETIC 1/4 & 1/8 SNAP ACTIVE — Drag notes onto vertical bars or tap SPACE in rhythm!"
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", Color(0.42, 0.96, 1.0))
			_tool_controls.add_child(l)

		"hats":
			var smin: int = int(round(float(g["swing_min"]) * 100.0))
			var smax: int = int(round(float(g["swing_max"]) * 100.0))
			var lbl := Label.new()
			lbl.text = "SWING TILT (%d%% | Gold: %d-%d%%):" % [int(round(GrooveData.swing_amount * 100.0)), smin, smax]
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
			_tool_controls.add_child(lbl)

			var slider := HSlider.new()
			slider.min_value = 50.0
			slider.max_value = 72.0
			slider.step = 1.0
			slider.value = round(GrooveData.swing_amount * 100.0)
			slider.custom_minimum_size = Vector2(210, 24)
			slider.focus_mode = Control.FOCUS_NONE
			slider.value_changed.connect(func(v: float) -> void:
				var old_swing: float = GrooveData.swing_amount
				GrooveData.swing_amount = v / 100.0
				# Keep already-snapped hats riding the bent swing line as you tilt!
				var hat_notes: Array = _tracks.get("hats", [])
				var delta_b: float = (GrooveData.swing_amount - old_swing) * 0.50
				for hn in hat_notes:
					if bool(hn.get("is_offbeat", false)) and str(hn.get("status", "")) != "messy":
						hn["current_beat"] = fposmod(float(hn["current_beat"]) + delta_b, GrooveData.total_loop_beats())
				GrooveData.evaluate_track("hats", hat_notes)
				var in_g: bool = (GrooveData.swing_amount >= float(g["swing_min"]) - 0.005 and GrooveData.swing_amount <= float(g["swing_max"]) + 0.005)
				lbl.text = "SWING TILT (%d%% %s):" % [int(round(v)), "GOLDEN!" if in_g else ("| Gold: %d-%d%%" % [smin, smax])]
				lbl.add_theme_color_override("font_color", Color(0.32, 1.0, 0.68) if in_g else Color(1.0, 0.84, 0.30))
				_check_take_locked("hats")
				_refresh_header_and_rack()
			)
			_tool_controls.add_child(slider)

		"bass":
			var lbl := Label.new()
			lbl.text = "MICRO-POCKET FEEL:"
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.62, 0.30))
			_tool_controls.add_child(lbl)

			var b_laid := Button.new()
			b_laid.text = "LAID-BACK (BEHIND BEAT)"
			b_laid.custom_minimum_size = Vector2(185, 30)
			_style_btn(b_laid, Color(0.65, 0.34, 0.08) if GrooveData.pocket_mode > 0 else Color(0.14, 0.11, 0.24), Color(1.0, 0.72, 0.28))
			b_laid.pressed.connect(func() -> void:
				GrooveData.pocket_mode = 1
				GrooveData.recompute_targets("bass", _tracks["bass"])
				GrooveData.evaluate_track("bass", _tracks["bass"])
				_rebuild_instrument_tools("bass")
				_refresh_header_and_rack()
			)
			_tool_controls.add_child(b_laid)

			var b_drv := Button.new()
			b_drv.text = "DRIVING (AHEAD OF BEAT)"
			b_drv.custom_minimum_size = Vector2(185, 30)
			_style_btn(b_drv, Color(0.10, 0.48, 0.62) if GrooveData.pocket_mode < 0 else Color(0.14, 0.11, 0.24), Color(0.28, 0.96, 1.0))
			b_drv.pressed.connect(func() -> void:
				GrooveData.pocket_mode = -1
				GrooveData.recompute_targets("bass", _tracks["bass"])
				GrooveData.evaluate_track("bass", _tracks["bass"])
				_rebuild_instrument_tools("bass")
				_refresh_header_and_rack()
			)
			_tool_controls.add_child(b_drv)

		"epiano":
			var l := Label.new()
			l.text = "STRUM-CASCADE FAN: Drag notes onto the slanted green Fan Lines — or SWIPE VERTICALLY across any chord to roll-strum it!"
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", Color(0.40, 1.0, 0.72))
			_tool_controls.add_child(l)

		"horns":
			var lbl := Label.new()
			lbl.text = "POLYRHYTHM OVERLAY:"
			lbl.add_theme_font_size_override("font_size", 12)
			lbl.add_theme_color_override("font_color", Color(1.0, 0.42, 0.90))
			_tool_controls.add_child(lbl)

			var b_trip := Button.new()
			b_trip.text = "3:4 TRIPLETS"
			b_trip.custom_minimum_size = Vector2(130, 30)
			_style_btn(b_trip, Color(0.62, 0.16, 0.56) if GrooveData.poly_mode == "triplets" else Color(0.14, 0.11, 0.24), Color(1.0, 0.42, 0.90))
			b_trip.pressed.connect(func() -> void:
				GrooveData.poly_mode = "triplets"
				_tracks["horns"] = GrooveData.generate_track_notes("horns", not bool(_take_paid.get("horns", false)))
				_timeline.tracks = _tracks
				_rebuild_instrument_tools("horns")
				_refresh_header_and_rack()
			)
			_tool_controls.add_child(b_trip)

			var b_euc := Button.new()
			b_euc.text = "EUCLIDEAN 5 RING"
			b_euc.custom_minimum_size = Vector2(150, 30)
			_style_btn(b_euc, Color(0.62, 0.16, 0.56) if GrooveData.poly_mode == "euclidean" else Color(0.14, 0.11, 0.24), Color(1.0, 0.86, 0.28))
			b_euc.pressed.connect(func() -> void:
				GrooveData.poly_mode = "euclidean"
				_tracks["horns"] = GrooveData.generate_track_notes("horns", not bool(_take_paid.get("horns", false)))
				_timeline.tracks = _tracks
				_rebuild_instrument_tools("horns")
				_refresh_header_and_rack()
			)
			_tool_controls.add_child(b_euc)

		"sax":
			var l := Label.new()
			l.text = "GOLDEN DE-QUANTIZE BRUSH ACTIVE — Hold Left-Click & paint gently across stiff robotic notes to let them breathe!"
			l.add_theme_font_size_override("font_size", 12)
			l.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34))
			_tool_controls.add_child(l)


func _record_new_messy_take() -> void:
	_tracks[_active_inst] = GrooveData.generate_track_notes(_active_inst, true)
	_take_paid[_active_inst] = false
	_timeline.tracks = _tracks
	AudioSynth.play_ui("metro_hi", 1.15)
	_timeline.add_popup(Vector2(360.0, 90.0), "NEW MESSY TAKE RECORDED! QUANTIZE IT!", Color(0.35, 0.96, 1.0))
	_refresh_header_and_rack()


func _on_quick_unlock_instrument(inst_id: String) -> void:
	var res := GrooveData.unlock_instrument(inst_id)
	if bool(res.get("ok", false)):
		AudioSynth.play_ui("unlock")
		_on_instrument_unlocked(inst_id)


func _on_instrument_unlocked(inst_id: String) -> void:
	# Spawn a fresh messy take on the brand-new instrument and immediately focus it!
	_tracks[inst_id] = GrooveData.generate_track_notes(inst_id, true)
	_take_paid[inst_id] = false
	_timeline.tracks = _tracks
	_select_track(inst_id)
	_mixer.rebuild_rack()
	_refresh_header_and_rack()
	var inst := GrooveData.get_instrument(inst_id)
	_timeline.add_popup(Vector2(320.0, 80.0), "%s JOINED THE BAND! LOCK IT IN!" % str(inst["name"]).to_upper(), inst["color"])


func _on_genre_activated(_genre_id: String) -> void:
	_playhead = 0.0
	_apply_genre_visuals()
	# Regenerate all tracks for the new time signature & genre groove! Keep non-active tracks locked and make active track a fresh take!
	for inst in GrooveData.INSTRUMENTS:
		var iid: String = str(inst["id"])
		var messy: bool = (iid == _active_inst)
		_tracks[iid] = GrooveData.generate_track_notes(iid, messy)
		_take_paid[iid] = not messy
	_timeline.tracks = _tracks
	_rebuild_instrument_tools(_active_inst)
	_refresh_header_and_rack()


func _on_note_modified(inst_id: String, note_status: String, live_pulse_bonus: bool) -> void:
	if note_status == "locked":
		_streak_bonus += 1
		var micro_pp: int = 8 if live_pulse_bonus else 4
		GrooveData.add_points(int(round(float(micro_pp) * float(GrooveData.get_genre()["pp_mult"]))))
	elif note_status == "stiff":
		_streak_bonus = 0
	_check_take_locked(inst_id)
	_refresh_header_and_rack()


func _check_take_locked(inst_id: String) -> void:
	if bool(_take_paid.get(inst_id, false)):
		return
	var eval := GrooveData.evaluate_track(inst_id, _tracks.get(inst_id, []))
	if float(eval["accuracy"]) >= 0.88:
		_take_paid[inst_id] = true
		GrooveData.takes_locked += 1
		var inst := GrooveData.get_instrument(inst_id)
		var g := GrooveData.get_genre()
		var base_rew: float = float(inst["take_reward"])
		var groove_mult: float = _compute_band_multiplier()
		var payout: int = int(round(base_rew * float(g["pp_mult"]) * groove_mult))
		GrooveData.add_points(payout)
		AudioSynth.play_ui("take_locked")
		_timeline.spawn_celebration_burst()
		_timeline.add_popup(Vector2(340.0, 125.0), "+%d POCKET POINTS! (x%.1f GROOVE!)" % [payout, groove_mult], Color(1.0, 0.92, 0.28))


func _compute_band_accuracy() -> float:
	var sum_a: float = 0.0
	var count: int = 0
	for iid in GrooveData.unlocked_instruments:
		var eval := GrooveData.evaluate_track(iid, _tracks.get(iid, []))
		sum_a += float(eval["accuracy"])
		count += 1
	return sum_a / float(maxi(count, 1))


func _compute_band_multiplier() -> float:
	var acc: float = _compute_band_accuracy()
	var layer_bonus: float = float(GrooveData.unlocked_instruments.size() - 1) * 0.45
	return clampf(1.0 + acc * 1.4 + layer_bonus, 1.0, 5.0)


func _compute_loop_dividend() -> int:
	var g := GrooveData.get_genre()
	var total: float = 0.0
	for iid in GrooveData.unlocked_instruments:
		var eval := GrooveData.evaluate_track(iid, _tracks.get(iid, []))
		var acc: float = float(eval["accuracy"])
		if acc >= 0.65:
			var inst := GrooveData.get_instrument(iid)
			total += float(inst["loop_pp"]) * acc
	return int(round(total * float(g["pp_mult"])))


func _refresh_header_and_rack() -> void:
	_pp_label.text = "%d PP" % GrooveData.pocket_points
	var band_acc: float = _compute_band_accuracy()
	var mult: float = _compute_band_multiplier()
	var loop_pp: int = _compute_loop_dividend()
	_groove_energy = band_acc
	_groove_bar.value = band_acc * 100.0
	_groove_label.text = "FULL BAND GROOVE (%d/6 LAYERS): %d%%" % [GrooveData.unlocked_instruments.size(), int(round(band_acc * 100.0))]
	_mult_label.text = "GROOVE x%.2f   |   +%d PP / LOOP" % [mult, loop_pp]

	# Update each unlocked track's % badge and locked unlock affordability without rebuilding UI
	_mixer.refresh_affordability()
	for iid in GrooveData.unlocked_instruments:
		var eval := GrooveData.evaluate_track(iid, _tracks.get(iid, []))
		_mixer.update_track_accuracy(iid, float(eval["accuracy"]), bool(_take_paid.get(iid, false)))

	var active_eval := GrooveData.evaluate_track(_active_inst, _tracks.get(_active_inst, []))
	var apct: int = int(round(float(active_eval["accuracy"]) * 100.0))
	var paid: bool = bool(_take_paid.get(_active_inst, false))
	_track_acc_label.text = "LOCKED (%d%%)!" % apct if paid else "TAKE LOCK: %d%% (Goal 88%%)" % apct
	_track_acc_label.add_theme_color_override("font_color", Color(0.32, 1.0, 0.68) if paid else Color(1.0, 0.88, 0.30))

	if paid:
		_style_btn(_new_take_btn, Color(0.14, 0.50, 0.42), Color(0.40, 1.0, 0.72))
		_new_take_btn.text = "RECORD NEW TAKE >>"
	else:
		_style_btn(_new_take_btn, Color(0.32, 0.14, 0.34), Color(0.88, 0.48, 0.76))
		_new_take_btn.text = "RE-SCRAMBLE TAKE"

	# Check if player can afford a new upgrade -> pulse shop button gold!
	var can_buy_any := false
	for inst in GrooveData.INSTRUMENTS:
		if not GrooveData.is_instrument_unlocked(str(inst["id"])) and GrooveData.pocket_points >= int(inst["cost"]):
			can_buy_any = true
			break
	if not can_buy_any:
		for g in GrooveData.GENRES:
			if not GrooveData.is_genre_unlocked(str(g["id"])) and GrooveData.pocket_points >= int(g["cost"]):
				can_buy_any = true
				break
	_shop_btn.text = "UPGRADES READY!" if can_buy_any else "UPGRADES & GENRES"


func _unhandled_input(event: InputEvent) -> void:
	if _welcome_overlay.visible or _shop.visible:
		return
	if event is InputEventKey:
		var ke := event as InputEventKey
		if not ke.pressed or ke.echo:
			return
		match ke.keycode:
			KEY_SPACE:
				_timeline.pulse_snap_at_playhead()
			KEY_P:
				_playing = not _playing
				_play_btn.text = "PAUSE" if _playing else "PLAY"
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
				var idx: int = int(ke.keycode) - int(KEY_1)
				if idx >= 0 and idx < GrooveData.INSTRUMENTS.size():
					var iid: String = str(GrooveData.INSTRUMENTS[idx]["id"])
					if GrooveData.is_instrument_unlocked(iid):
						_select_track(iid)
						_mixer.rebuild_rack()


func _process(delta: float) -> void:
	_beat_pulse = maxf(0.0, _beat_pulse - delta * 4.5)
	if _bg_mat:
		_bg_mat.set_shader_parameter("beat_pulse", _beat_pulse)
		_bg_mat.set_shader_parameter("groove_energy", _groove_energy)

	if not _playing:
		return

	var g := GrooveData.get_genre()
	var bpm: float = float(g["bpm"])
	var bpb: int = int(g["beats_per_bar"])
	var total_b: float = GrooveData.total_loop_beats()

	var prev_beat: float = _playhead
	var beats_per_sec: float = bpm / 60.0
	var next_beat: float = prev_beat + delta * beats_per_sec
	var wrapped: bool = false
	if next_beat >= total_b:
		next_beat = fposmod(next_beat, total_b)
		wrapped = true

	# Metronome click on integer beat crossings!
	var prev_int: int = int(floor(prev_beat))
	var curr_int: int = int(floor(next_beat))
	if wrapped or curr_int != prev_int:
		var beat_idx: int = curr_int % bpb
		AudioSynth.play_metronome(beat_idx == 0)
		_beat_pulse = 1.0 if beat_idx == 0 else 0.55

	# Trigger EVERY unlocked & audible instrument's notes right when playhead crosses current_beat!
	for iid in GrooveData.unlocked_instruments:
		if not _mixer.is_track_audible(iid):
			continue
		var notes: Array = _tracks.get(iid, [])
		for n in notes:
			var nb: float = float(n["current_beat"])
			if _crossed_beat(prev_beat, next_beat, nb, wrapped):
				var sample_key: String = str(n["sample"])
				# Solo Sax sounds ROBOTIC when stuck stiff on grid, SOULFUL once brushed!
				if iid == "sax" and str(n.get("status", "")) == "stiff":
					sample_key += "_stiff"
				var vel: float = float(n.get("velocity", 0.85))
				var db_boost: float = 1.0 if iid == _active_inst else -2.5
				AudioSynth.play_sample(sample_key, vel, 1.0, db_boost)
				_mixer.trigger_vu(iid, vel)
				_timeline.notify_note_triggered(iid, n)

	# Pay Passive Loop Dividends every time the loop wraps!
	if wrapped:
		_loop_count += 1
		var div: int = _compute_loop_dividend()
		if div > 0:
			GrooveData.add_points(div)
			_timeline.add_popup(Vector2(180.0, 44.0), "+%d PP LOOP GROOVE!" % div, Color(1.0, 0.90, 0.32))
			_refresh_header_and_rack()

	_playhead = next_beat
	_timeline.playhead_beat = _playhead
	_timeline.is_playing = _playing


func _crossed_beat(prev_b: float, next_b: float, target_b: float, wrapped: bool) -> bool:
	if not wrapped:
		return target_b >= prev_b and target_b < next_b
	return target_b >= prev_b or target_b < next_b
