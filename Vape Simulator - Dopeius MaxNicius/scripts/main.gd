extends Node2D

## Master Controller for "Vape Simulator - Dopeius MaxNicius"
## Orchestrates Synthwave Shader Background, Dopeius Arena Stage, Cloud Physics Sim,
## Title Screen Overlay, Imperial Mod Workshop, and Live Vape Nation Contests!

enum Mode { TITLE, WORKSHOP, CONTEST, RESULTS }

var mode: Mode = Mode.TITLE

# Visual layers
var _bg_layer: CanvasLayer
var _bg_rect: ColorRect
var _bg_mat: ShaderMaterial
var _stage: DopeiusStage
var _cloud_sim: CloudSim
var _ui_layer: CanvasLayer
var _title_overlay: Control
var _title_cp_label: Label
var _title_rank_label: Label
var _workshop: WorkshopPanel
var _hud: ContestHUD

# Active Contest / Freestyle state
var _contest_index: int = 0
var _contest_data: Dictionary = {}
var _is_freestyle: bool = false
var _time_left: float = 60.0
var _duration: float = 60.0
var _score: int = 0
var _rival_live_score: int = 0
var _freestyle_cp_earned: int = 0
var _freestyle_cp_accum: float = 0.0

# Draw / Exhale / Heat loop
var _holding_fire: bool = false
var _charge: float = 0.0
var _heat: float = 0.0
var _cooldown: float = 0.0
var _exhale_vapor: float = 0.0
var _exhale_timer: float = 0.0
var _exhale_max_time: float = 3.0
var _draw_quality: float = 1.0 # 1.5 for Perfect Sweet Spot!
var _o_chain: int = 0

# Combo, Variety, Hype & Judge Callouts
var _combo_count: int = 0
var _max_combo: int = 0
var _combo_timer: float = 0.0
var _tricks_landed: int = 0
var _callouts_hit: int = 0
var _recent_tricks: Array[String] = []
var _hype: float = 0.0
var _request_trick: String = ""
var _request_timer: float = 0.0
var _request_max: float = 12.0
var _next_request_delay: float = 4.5
var _ambient_ring_timer: float = 1.8

# Interactive pending trick score refs
var _pending_ghost_base: int = 0
var _pending_tornado_base: int = 0


func _ready() -> void:
	_build_layers()
	_apply_arena_theme(VapeData.CONTESTS[0])
	_set_mode(Mode.TITLE)


func _build_layers() -> void:
	# 1. Synthwave Shader Arena Backdrop
	_bg_layer = CanvasLayer.new()
	_bg_layer.layer = -10
	add_child(_bg_layer)

	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	var shader: Shader = load("res://shaders/vapor_bg.gdshader")
	if shader:
		_bg_mat = ShaderMaterial.new()
		_bg_mat.shader = shader
		_bg_rect.material = _bg_mat
	else:
		_bg_rect.color = Color(0.08, 0.03, 0.18)
	_bg_layer.add_child(_bg_rect)

	# 2. Live Stage + Cloud Physics Layer
	_stage = DopeiusStage.new()
	add_child(_stage)

	_cloud_sim = CloudSim.new()
	_cloud_sim.ghost_resolved.connect(_on_ghost_resolved)
	_cloud_sim.tornado_boosted.connect(_on_tornado_boosted)
	add_child(_cloud_sim)

	# 3. UI Canvas Layer (order: Title -> Workshop -> HUD/Modals on top!)
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	_build_title_overlay()

	_workshop = WorkshopPanel.new()
	_workshop.visible = false
	_workshop.back_pressed.connect(func() -> void: _set_mode(Mode.TITLE))
	_workshop.enter_contest_pressed.connect(func() -> void:
		_set_mode(Mode.TITLE)
		_hud.open_contest_select()
	)
	_ui_layer.add_child(_workshop)

	_hud = ContestHUD.new()
	_hud.draw_hold_changed.connect(_on_draw_hold_changed)
	_hud.trick_button_pressed.connect(_trigger_trick)
	_hud.exit_to_menu_pressed.connect(func() -> void: _set_mode(Mode.TITLE))
	_hud.open_workshop_pressed.connect(func() -> void: _set_mode(Mode.WORKSHOP))
	_hud.start_contest_requested.connect(_start_contest)
	_hud.retry_contest_requested.connect(func() -> void: _start_contest(_contest_index, _is_freestyle))
	_hud.next_contest_requested.connect(func() -> void:
		var nxt: int = mini(_contest_index + 1, VapeData.CONTESTS.size() - 1)
		_start_contest(nxt, false)
	)
	_ui_layer.add_child(_hud)


func _make_box_style(bg: Color, border: Color, radius: int = 12, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


func _style_menu_btn(btn: Button, bg: Color, border: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_stylebox_override("normal", _make_box_style(bg, border, 10, 2))
	btn.add_theme_stylebox_override("hover", _make_box_style(bg.lightened(0.16), border.lightened(0.15), 10, 2))
	btn.add_theme_stylebox_override("pressed", _make_box_style(bg.darkened(0.14), Color(1.0, 0.92, 0.35), 10, 2))
	btn.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	btn.add_theme_font_size_override("font_size", 18)


func _build_title_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(_title_overlay)

	# Keep the left side open so animated Dopeius blowing rings on stage is visible!
	var right_card := PanelContainer.new()
	right_card.anchor_left = 0.50
	right_card.anchor_right = 0.97
	right_card.anchor_top = 0.08
	right_card.anchor_bottom = 0.92
	right_card.add_theme_stylebox_override("panel", _make_box_style(Color(0.06, 0.02, 0.16, 0.90), Color(1.0, 0.84, 0.24), 18, 3))
	_title_overlay.add_child(right_card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	right_card.add_child(vb)

	# Top Hero Row: Portrait + Title Crest
	var hero_hb := HBoxContainer.new()
	hero_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hero_hb.add_theme_constant_override("separation", 16)
	vb.add_child(hero_hb)

	# Custom Generated Dopeius MaxNicius Portrait!
	var portrait_frame := PanelContainer.new()
	portrait_frame.custom_minimum_size = Vector2(142, 142)
	portrait_frame.add_theme_stylebox_override("panel", _make_box_style(Color(0.12, 0.04, 0.24), Color(0.28, 0.95, 1.0), 14, 3))
	hero_hb.add_child(portrait_frame)

	var portrait_tex_rect := TextureRect.new()
	portrait_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait_tex_rect.custom_minimum_size = Vector2(110, 110)
	if ResourceLoader.exists("res://assets/art/dopeius_portrait.png"):
		portrait_tex_rect.texture = load("res://assets/art/dopeius_portrait.png")
	portrait_frame.add_child(portrait_tex_rect)

	var title_vb := VBoxContainer.new()
	title_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 4)
	hero_hb.add_child(title_vb)

	var sup := Label.new()
	sup.text = "VAPE SIMULATOR"
	sup.add_theme_font_size_override("font_size", 18)
	sup.add_theme_color_override("font_color", Color(0.32, 0.96, 1.0))
	title_vb.add_child(sup)

	var main_t := Label.new()
	main_t.text = "DOPEIUS\nMAXNICIUS"
	main_t.add_theme_font_size_override("font_size", 42)
	main_t.add_theme_color_override("font_color", Color(1.0, 0.86, 0.24))
	title_vb.add_child(main_t)

	var tag := Label.new()
	tag.text = "Build your dream rig. Bend colossal clouds. Conquer Vape Nation!"
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", Color(0.88, 0.84, 0.98))
	title_vb.add_child(tag)

	# Player Progress Pill
	var prog_panel := PanelContainer.new()
	prog_panel.add_theme_stylebox_override("panel", _make_box_style(Color(0.11, 0.05, 0.24), Color(0.95, 0.26, 0.74), 10, 2))
	vb.add_child(prog_panel)

	var prog_hb := HBoxContainer.new()
	prog_panel.add_child(prog_hb)

	_title_rank_label = Label.new()
	_title_rank_label.text = "CONTESTS WON: 0 / 5"
	_title_rank_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_rank_label.add_theme_font_size_override("font_size", 15)
	_title_rank_label.add_theme_color_override("font_color", Color(0.45, 0.96, 1.0))
	prog_hb.add_child(_title_rank_label)

	_title_cp_label = Label.new()
	_title_cp_label.text = "120 CP"
	_title_cp_label.add_theme_font_size_override("font_size", 18)
	_title_cp_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30))
	prog_hb.add_child(_title_cp_label)

	# Primary Action Buttons
	var contest_btn := Button.new()
	contest_btn.text = "ENTER VAPE NATION CONTESTS"
	contest_btn.custom_minimum_size = Vector2(0, 54)
	_style_menu_btn(contest_btn, Color(0.66, 0.14, 0.56), Color(1.0, 0.88, 0.28))
	contest_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_hud.open_contest_select()
	)
	vb.add_child(contest_btn)

	var workshop_btn := Button.new()
	workshop_btn.text = "IMPERIAL VAPE MOD WORKSHOP"
	workshop_btn.custom_minimum_size = Vector2(0, 50)
	_style_menu_btn(workshop_btn, Color(0.14, 0.34, 0.58), Color(0.32, 0.95, 1.0))
	workshop_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_set_mode(Mode.WORKSHOP)
	)
	vb.add_child(workshop_btn)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	vb.add_child(row2)

	var free_btn := Button.new()
	free_btn.text = "FREESTYLE PRACTICE"
	free_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	free_btn.custom_minimum_size = Vector2(0, 44)
	_style_menu_btn(free_btn, Color(0.14, 0.38, 0.36), Color(0.42, 1.0, 0.72))
	free_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_start_contest(0, true)
	)
	row2.add_child(free_btn)

	var codex_btn := Button.new()
	codex_btn.text = "TRICK CODEX"
	codex_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	codex_btn.custom_minimum_size = Vector2(0, 44)
	_style_menu_btn(codex_btn, Color(0.24, 0.12, 0.42), Color(0.92, 0.44, 1.0))
	codex_btn.pressed.connect(func() -> void:
		AudioEngine.play_sfx("click")
		_hud.open_codex()
	)
	row2.add_child(codex_btn)

	var credit := Label.new()
	credit.text = "Controls: Hold SPACE to Draw | [1-8] or [Q W E R A S D F] for Tricks | Mouse Swipe whips Tornado!"
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit.add_theme_font_size_override("font_size", 12)
	credit.add_theme_color_override("font_color", Color(0.68, 0.74, 0.88))
	vb.add_child(credit)


func _refresh_title_stats() -> void:
	if _title_cp_label == null:
		return
	_title_cp_label.text = "%d CP" % VapeData.cloud_points
	if VapeData.is_champion():
		_title_rank_label.text = "EMPEROR OF VAPE NATION! (5 / 5 WON)"
		_title_rank_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.28))
	else:
		_title_rank_label.text = "CONTESTS WON: %d / %d   |   GOLD CROWNS: %d" % [
			VapeData.cleared_contests.size(),
			VapeData.CONTESTS.size(),
			VapeData.gold_contests.size(),
		]


func _set_mode(new_mode: Mode) -> void:
	mode = new_mode
	_holding_fire = false
	AudioEngine.stop_coil_crackle()
	_stage.is_firing = false
	_stage.exhale_ratio = 0.0
	_hud.hide_all_modals()

	match mode:
		Mode.TITLE:
			_title_overlay.visible = true
			_workshop.visible = false
			_hud.set_playing_hud_visible(false)
			AudioEngine.set_music_mode(false)
			_stage.hype_level = 0.25
			_stage.set_pose("idle", 0.1)
			_refresh_title_stats()
		Mode.WORKSHOP:
			_title_overlay.visible = false
			_workshop.visible = true
			_workshop.refresh_all()
			_hud.set_playing_hud_visible(false)
			AudioEngine.set_music_mode(false)
		Mode.CONTEST:
			_title_overlay.visible = false
			_workshop.visible = false
			_hud.set_playing_hud_visible(true)
			AudioEngine.set_music_mode(true)
		Mode.RESULTS:
			_title_overlay.visible = false
			_workshop.visible = false
			_hud.set_playing_hud_visible(true)
			AudioEngine.set_music_mode(false)


func _apply_arena_theme(contest: Dictionary) -> void:
	if _bg_mat == null:
		return
	_bg_mat.set_shader_parameter("sky_top", contest.get("sky_top", Color(0.05, 0.02, 0.14)))
	_bg_mat.set_shader_parameter("sky_mid", contest.get("sky_mid", Color(0.18, 0.04, 0.28)))
	_bg_mat.set_shader_parameter("horizon_glow", contest.get("horizon", Color(0.95, 0.22, 0.65)))
	_bg_mat.set_shader_parameter("grid_color", contest.get("grid", Color(0.12, 0.90, 1.0)))
	_stage.accent_color = contest.get("grid", Color(0.12, 0.90, 1.0))
	_stage.secondary_color = contest.get("horizon", Color(0.95, 0.22, 0.65))


func _start_contest(index: int, freestyle: bool) -> void:
	_contest_index = clampi(index, 0, VapeData.CONTESTS.size() - 1)
	_is_freestyle = freestyle
	_contest_data = VapeData.CONTESTS[_contest_index]
	VapeData.selected_contest_index = _contest_index

	_apply_arena_theme(_contest_data)
	_cloud_sim.clear_all()

	_duration = float(_contest_data.get("duration", 60.0))
	_time_left = _duration
	_score = 0
	_rival_live_score = 0
	_freestyle_cp_earned = 0
	_freestyle_cp_accum = 0.0

	_holding_fire = false
	_charge = 0.0
	_heat = 0.0
	_cooldown = 0.0
	_exhale_vapor = 0.0
	_exhale_timer = 0.0
	_draw_quality = 1.0
	_o_chain = 0

	_combo_count = 0
	_max_combo = 0
	_combo_timer = 0.0
	_tricks_landed = 0
	_callouts_hit = 0
	_recent_tricks.clear()
	_hype = 12.0
	_request_trick = ""
	_request_timer = 0.0
	_next_request_delay = 3.5

	_set_mode(Mode.CONTEST)
	get_viewport().gui_release_focus()
	var intro_msg := "FREESTYLE PRACTICE! EARN CP!" if freestyle else ("VS %s!" % str(_contest_data.get("rival_name", "RIVAL")).to_upper())
	_cloud_sim.add_popup(get_viewport_rect().size * Vector2(0.5, 0.34), intro_msg, Color(1.0, 0.90, 0.30), 28)
	_update_hud_now()


func _unhandled_input(event: InputEvent) -> void:
	if mode != Mode.CONTEST:
		return

	# Mouse swipe whips active Tornado!
	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if bool(_cloud_sim.active_tornado.get("active", false)):
			var speed: float = absf(mm.relative.x) + absf(mm.relative.y) * 0.4
			if speed > 4.5:
				_cloud_sim.whip_tornado(clampf(speed * 0.0055, 0.02, 0.14))
				_stage.set_pose("tornado", 0.35)
		return

	# Left click on open arena snaps active Ghost Orb!
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if bool(_cloud_sim.active_ghost.get("active", false)):
				_cloud_sim.try_snap_ghost()
				return

	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.echo:
			return
		# SPACE: Snap active Ghost Orb first; otherwise Hold to Fire Vape!
		if ke.keycode == KEY_SPACE:
			if ke.pressed:
				if bool(_cloud_sim.active_ghost.get("active", false)):
					_cloud_sim.try_snap_ghost()
					return
				_on_draw_hold_changed(true)
			else:
				_on_draw_hold_changed(false)
			return

		if not ke.pressed:
			return

		# Left/Right or A/D whips active un-boosted Tornado!
		if bool(_cloud_sim.active_tornado.get("active", false)) and not bool(_cloud_sim.active_tornado.get("bonus_awarded", false)):
			if ke.keycode == KEY_LEFT or ke.keycode == KEY_RIGHT or ke.keycode == KEY_A or ke.keycode == KEY_D:
				_cloud_sim.whip_tornado(0.22)
				_stage.set_pose("tornado", 0.35)
				AudioEngine.play_sfx("tornado", 1.15, -7.0)
				return

		# Trick Hotkeys 1-8 and Q W E R A S D F
		match ke.keycode:
			KEY_1, KEY_Q:
				_trigger_trick("o_ring")
			KEY_2, KEY_W:
				_trigger_trick("ghost")
			KEY_3, KEY_E:
				_trigger_trick("jellyfish")
			KEY_4, KEY_R:
				_trigger_trick("dragon")
			KEY_5, KEY_A:
				_trigger_trick("bane")
			KEY_6, KEY_S:
				_trigger_trick("tornado")
			KEY_7, KEY_D:
				_trigger_trick("bulls_ring")
			KEY_8, KEY_F:
				_trigger_trick("imperial_nova")


func _on_draw_hold_changed(holding: bool) -> void:
	if mode != Mode.CONTEST:
		return
	if holding:
		if _cooldown > 0.0:
			return
		if bool(_cloud_sim.active_ghost.get("active", false)):
			_cloud_sim.try_snap_ghost()
			return
		_holding_fire = true
		_exhale_vapor = 0.0
		_exhale_timer = 0.0
		_o_chain = 0
		_charge = maxf(_charge, 0.04)
		_stage.is_firing = true
		_stage.set_pose("inhale", 0.35)
		AudioEngine.start_coil_crackle(_heat)
	else:
		if not _holding_fire:
			return
		_holding_fire = false
		_stage.is_firing = false
		AudioEngine.stop_coil_crackle()
		_release_draw()


func _release_draw() -> void:
	var stats: Dictionary = VapeData.get_rig_stats()
	var s_min: float = float(stats["sweet_min"])
	var s_max: float = float(stats["sweet_max"])

	if _charge < 0.20:
		_charge = 0.0
		return

	_exhale_max_time = float(stats["exhale_window"])
	_exhale_timer = _exhale_max_time
	_exhale_vapor = clampf(_charge / maxf(s_max, 0.5), 0.35, 1.0)
	_o_chain = 0

	if _charge >= s_min and _charge <= s_max:
		_draw_quality = 1.50
		_exhale_vapor = 1.0
		AudioEngine.play_sfx("sweet_spot", 1.0, -5.0)
		_cloud_sim.add_popup(_stage.get_mouth_pos() + Vector2(20.0, -32.0), "PERFECT DRAW! +50%", Color(1.0, 0.92, 0.25), 22)
	elif _charge > s_max:
		_draw_quality = 1.15
		AudioEngine.play_sfx("exhale", 1.05, -6.0)
		_cloud_sim.add_popup(_stage.get_mouth_pos() + Vector2(20.0, -28.0), "HOT DRAW!", Color(1.0, 0.58, 0.24), 19)
	else:
		_draw_quality = 0.82
		AudioEngine.play_sfx("exhale", 0.95, -7.0)
		_cloud_sim.add_popup(_stage.get_mouth_pos() + Vector2(20.0, -26.0), "LIGHT CLOUD", Color(0.65, 0.88, 1.0), 17)

	_charge = 0.0


func _trigger_dry_hit() -> void:
	_holding_fire = false
	_charge = 0.0
	_exhale_vapor = 0.0
	_exhale_timer = 0.0
	_heat = 1.0
	_cooldown = 2.2
	_combo_count = 0
	_combo_timer = 0.0
	_hype = maxf(0.0, _hype - 15.0)
	_stage.is_firing = false
	_stage.set_pose("cough", 1.4)
	_stage.add_shake(12.0)
	AudioEngine.stop_coil_crackle()
	AudioEngine.play_sfx("cough", 1.0, -2.0)
	_cloud_sim.spawn_cough_sputter(_stage.get_mouth_pos())
	_cloud_sim.add_popup(_stage.get_mouth_pos() + Vector2(10.0, -45.0), "DRY HIT COUGH! COMBO LOST!", Color(1.0, 0.30, 0.30), 24)


func _trigger_trick(trick_id: String) -> void:
	if mode != Mode.CONTEST or _cooldown > 0.0:
		return

	var trick: Dictionary = VapeData.get_trick(trick_id)
	var stats: Dictionary = VapeData.get_rig_stats()
	var is_nova: bool = bool(trick.get("requires_hype", false))

	if is_nova:
		if _hype < 99.5:
			return
		_hype = 0.0
		_holding_fire = false
		_stage.is_firing = false
		AudioEngine.stop_coil_crackle()
		_stage.set_pose("nova", 1.45)
		_stage.add_shake(16.0)
		AudioEngine.play_sfx("nova", 1.0, -1.5)
		_cloud_sim.spawn_imperial_nova(_stage.get_hero_center(), get_viewport_rect().size, stats)
		_award_trick_points("imperial_nova", 1.65, "MAXNICIUS IMPERIAL NOVA!!")
		_stage.trigger_judge_scores([10.0, 10.0, 10.0])
		return

	# Standard tricks need vapor loaded in lungs (if currently holding fire with >=25%, auto-release!)
	if _holding_fire and _charge >= 0.25:
		_on_draw_hold_changed(false)

	if _exhale_vapor <= 0.04:
		_cloud_sim.add_popup(_stage.get_mouth_pos() + Vector2(30.0, -24.0), "HOLD SPACE TO DRAW FIRST!", Color(1.0, 0.55, 0.45), 16)
		return

	var cost: float = float(trick.get("vapor_cost", 0.35))
	var charge_used: float = clampf(_exhale_vapor, 0.35, 1.0)
	_exhale_vapor = maxf(0.0, _exhale_vapor - cost)
	if _exhale_vapor <= 0.02:
		_exhale_timer = 0.0

	var mouth := _stage.get_mouth_pos()
	var nose := _stage.get_nose_pos()
	var table := _stage.get_table_pos()

	match trick_id:
		"o_ring":
			_o_chain += 1
			_stage.set_pose("o_ring", 0.42)
			AudioEngine.play_sfx("o_ring", 0.94 + float(mini(_o_chain, 6)) * 0.11, -3.5)
			_cloud_sim.spawn_o_ring(mouth, stats, charge_used, _o_chain)
			var chain_bonus: float = 1.0 + float(_o_chain - 1) * 0.28
			var lbl := "O-RING!" if _o_chain <= 1 else ("RAPID O-CHAIN x%d!" % _o_chain)
			_award_trick_points(trick_id, chain_bonus, lbl)
		"ghost":
			_stage.set_pose("ghost", 0.85)
			AudioEngine.play_sfx("exhale", 1.12, -5.0)
			_cloud_sim.spawn_ghost_orb(mouth, stats, charge_used)
			_pending_ghost_base = _award_trick_points(trick_id, 0.65, "GHOST PUFF...")
		"jellyfish":
			_stage.set_pose("o_ring", 0.75)
			AudioEngine.play_sfx("jellyfish", 1.0, -3.0)
			_cloud_sim.spawn_jellyfish(mouth, stats, charge_used)
			var combo_jelly: float = 1.30 if (_recent_tricks.size() > 0 and _recent_tricks[_recent_tricks.size() - 1] == "o_ring") else 1.0
			var j_lbl := "RING->JELLYFISH COMBO!" if combo_jelly > 1.0 else "VAPE JELLYFISH!"
			_award_trick_points(trick_id, combo_jelly, j_lbl)
		"dragon":
			_stage.set_pose("dragon", 0.85)
			_stage.add_shake(8.5)
			AudioEngine.play_sfx("dragon", 1.0, -3.0)
			_cloud_sim.spawn_dragon(mouth, nose, stats, charge_used)
			_award_trick_points(trick_id, 1.0, "DRAGON EXHALE!!")
		"bane":
			_stage.set_pose("inhale", 0.78)
			AudioEngine.play_sfx("exhale", 0.82, -4.0)
			_cloud_sim.spawn_bane_waterfall(mouth, nose, stats, charge_used)
			_award_trick_points(trick_id, 1.0, "BANE WATERFALL!")
		"tornado":
			_stage.set_pose("tornado", 1.1)
			AudioEngine.play_sfx("tornado", 0.95, -3.5)
			_cloud_sim.spawn_tornado(table, stats, charge_used)
			_pending_tornado_base = _award_trick_points(trick_id, 0.72, "TORNADO POOL!")
		"bulls_ring":
			_stage.set_pose("o_ring", 0.65)
			AudioEngine.play_sfx("o_ring", 1.25, -3.0)
			_cloud_sim.spawn_bulls_ring(nose, stats, charge_used)
			_award_trick_points(trick_id, 1.0, "BULL'S NOSE RING!")


func _award_trick_points(trick_id: String, extra_mult: float, label_prefix: String) -> int:
	var trick: Dictionary = VapeData.get_trick(trick_id)
	var stats: Dictionary = VapeData.get_rig_stats()

	# Variety check: repeating same trick (except O-Ring chain) goes stale!
	var stale_mult: float = 1.0
	var is_stale: bool = false
	if trick_id != "o_ring" and trick_id != "imperial_nova":
		var repeats: int = 0
		for rt in _recent_tricks:
			if rt == trick_id:
				repeats += 1
		if repeats >= 2:
			stale_mult = 0.62
			is_stale = true

	_recent_tricks.append(trick_id)
	if _recent_tricks.size() > 3:
		_recent_tricks.pop_front()

	# Advance Combo!
	_combo_count += 1
	if _combo_count > _max_combo:
		_max_combo = _combo_count
	_combo_timer = 4.6
	_tricks_landed += 1

	var combo_mult: float = minf(5.0, 1.0 + float(_combo_count - 1) * 0.25)

	# Judge Callout 2.5x Bonus!
	var callout_mult: float = 1.0
	var hit_callout: bool = false
	if _request_trick != "" and trick_id == _request_trick:
		callout_mult = 2.5
		hit_callout = true
		_callouts_hit += 1
		_request_trick = ""
		_request_timer = 0.0
		_next_request_delay = randf_range(5.5, 8.5)
		AudioEngine.play_sfx("judge_ding", 1.0, -2.5)
		_cloud_sim.spawn_camera_flashes(get_viewport_rect().size, 7)

	# Favorite Venue Trick small bonus (+20%)
	var fav_mult: float = 1.20 if (not _is_freestyle and str(_contest_data.get("favorite_trick", "")) == trick_id) else 1.0

	var base_pts: float = float(trick.get("base_points", 200))
	var rig_mult: float = float(stats["score_mult"])
	var earned: int = int(round(base_pts * rig_mult * _draw_quality * combo_mult * extra_mult * stale_mult * callout_mult * fav_mult))
	_score += earned

	# Hype gain (unless Nova itself)
	if trick_id != "imperial_nova":
		var hype_add: float = float(trick.get("hype", 12.0)) * float(stats["hype_mult"]) * (1.8 if hit_callout else 1.0)
		_hype = minf(100.0, _hype + hype_add)

	# Freestyle earns live Cloud Points in 5 CP bursts as you score!
	if _is_freestyle:
		_freestyle_cp_accum += float(earned) * 0.028
		if _freestyle_cp_accum >= 5.0:
			var cp_now: int = int(floor(_freestyle_cp_accum))
			_freestyle_cp_accum -= float(cp_now)
			_freestyle_cp_earned += cp_now
			VapeData.add_points(cp_now)

	# Pop Judge Scorecards on big hits or callouts!
	if hit_callout or earned >= 950:
		var base_j: float = clampf(7.4 + (float(earned) / 600.0) + float(stats["drip_style"]) * 0.012, 7.2, 10.0)
		_stage.trigger_judge_scores([
			clampf(base_j + randf_range(-0.3, 0.3), 6.5, 10.0),
			clampf(base_j + randf_range(-0.2, 0.4), 6.5, 10.0),
			clampf(base_j + randf_range(-0.3, 0.3), 6.5, 10.0),
		])

	# Floating Score Callout
	var pop_pos := _stage.get_mouth_pos() + Vector2(randf_range(75.0, 155.0), randf_range(-65.0, -15.0))
	var suffix := " [CALLOUT 2.5x!]" if hit_callout else (" [STALE]" if is_stale else "")
	var pop_col: Color = Color(1.0, 0.90, 0.25) if (hit_callout or earned >= 1200) else (Color(0.75, 0.65, 0.72) if is_stale else trick["color"])
	_cloud_sim.add_popup(pop_pos, "%s +%d%s" % [label_prefix, earned, suffix], pop_col, 24 if hit_callout else 20)
	return earned


func _on_ghost_resolved(perfect: bool, quality: float) -> void:
	if mode != Mode.CONTEST:
		return
	if perfect:
		var bonus: int = int(round(float(maxi(_pending_ghost_base, 260)) * (0.95 + quality * 0.45)))
		_score += bonus
		_hype = minf(100.0, _hype + 14.0)
		AudioEngine.play_sfx("ghost_snap", 1.0, -2.5)
		_stage.add_shake(6.0)
		_cloud_sim.add_popup(_stage.get_mouth_pos() + Vector2(85.0, -48.0), "PERFECT GHOST SNAP! +%d" % bonus, Color(1.0, 0.92, 0.28), 25)
		_stage.trigger_judge_scores([9.5, 9.8, 9.6])
	else:
		_cloud_sim.add_popup(_stage.get_mouth_pos() + Vector2(75.0, -32.0), "GHOST DRIFTED!", Color(0.68, 0.78, 0.92), 17)


func _on_tornado_boosted(power_ratio: float) -> void:
	if mode != Mode.CONTEST:
		return
	var bonus: int = int(round(float(maxi(_pending_tornado_base, 360)) * (1.10 + power_ratio * 0.45)))
	_score += bonus
	_hype = minf(100.0, _hype + 18.0)
	AudioEngine.play_sfx("judge_ding", 1.15, -2.5)
	_stage.add_shake(10.0)
	_cloud_sim.spawn_camera_flashes(get_viewport_rect().size, 6)
	_cloud_sim.add_popup(_stage.get_table_pos() + Vector2(-40.0, -165.0), "MEGA VAPE TWISTER!! +%d" % bonus, Color(1.0, 0.90, 0.25), 26)
	_stage.trigger_judge_scores([9.6, 9.7, 9.9])


func _process(delta: float) -> void:
	var stats: Dictionary = VapeData.get_rig_stats()

	# Keep synthwave shader synced with equipped juice color & hype
	if _bg_mat:
		var mist_c: Color = stats["juice_color"]
		if bool(stats["is_rainbow"]):
			mist_c = VapeData.get_rainbow_color(Time.get_ticks_msec() * 0.00025, 0.75, 1.0)
		_bg_mat.set_shader_parameter("mist_tint", mist_c)
		_bg_mat.set_shader_parameter("hype_level", _stage.hype_level)

	# Title screen ambient O-rings from Dopeius!
	if mode == Mode.TITLE:
		_ambient_ring_timer -= delta
		if _ambient_ring_timer <= 0.0:
			_ambient_ring_timer = randf_range(1.6, 2.8)
			_stage.set_pose("o_ring", 0.45)
			_cloud_sim.spawn_ambient_ring(_stage.get_mouth_pos() + Vector2(18.0, -2.0), stats)
		return

	if mode != Mode.CONTEST:
		return

	# Contest Countdown & Live Rival Ticking Score
	if not _is_freestyle:
		_time_left = maxf(0.0, _time_left - delta)
		var elapsed_frac: float = clampf(1.0 - (_time_left / maxf(_duration, 1.0)), 0.0, 1.0)
		var target: float = float(_contest_data.get("target_score", 2600))
		# Rival ramps smoothly with realistic burst waves up to target_score at 0.0s
		var wave: float = sin(elapsed_frac * TAU * 4.0) * 0.025
		_rival_live_score = int(round(target * clampf(elapsed_frac + wave * elapsed_frac, 0.0, 1.0)))
		if _time_left <= 0.0:
			_finish_contest()
			return

	# Coil Cooldown / Firing / Heat Physics
	if _cooldown > 0.0:
		_cooldown = maxf(0.0, _cooldown - delta)
		_heat = maxf(0.0, _heat - delta * float(stats["cool_rate"]) * 1.45)
	elif _holding_fire:
		var ramp: float = float(stats["ramp_speed"])
		_charge += delta * 0.72 * ramp
		_heat = minf(1.0, _heat + delta * float(stats["heat_rate"]))
		AudioEngine.update_coil_crackle(_charge, _charge > 0.88 or _heat > 0.85)
		if _charge >= 1.02 or _heat >= 0.995:
			_trigger_dry_hit()
	else:
		_heat = maxf(0.0, _heat - delta * float(stats["cool_rate"]))

	# Exhale Trick Window decay
	if _exhale_timer > 0.0 and _exhale_vapor > 0.0:
		_exhale_timer = maxf(0.0, _exhale_timer - delta)
		if _exhale_timer <= 0.0:
			_exhale_vapor = 0.0
			_o_chain = 0

	# Combo timer decay
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_count = 0

	# Judge Callouts scheduler
	if _request_trick != "":
		_request_timer -= delta
		if _request_timer <= 0.0:
			_request_trick = ""
			_next_request_delay = randf_range(5.0, 8.0)
	else:
		_next_request_delay -= delta
		if _next_request_delay <= 0.0:
			var pool := ["o_ring", "ghost", "jellyfish", "dragon", "bane", "tornado", "bulls_ring"]
			_request_trick = pool[randi() % pool.size()]
			_request_max = 12.0
			_request_timer = _request_max
			AudioEngine.play_sfx("click", 1.35, -4.0)

	# Sync stage animation state
	_stage.heat_level = _heat
	_stage.charge_level = _charge
	_stage.hype_level = lerpf(_stage.hype_level, clampf(_hype / 100.0, 0.0, 1.0), delta * 4.0)
	_stage.exhale_ratio = (_exhale_timer / maxf(_exhale_max_time, 0.1)) if _exhale_vapor > 0.04 else 0.0

	_update_hud_now()


func _build_prompt_text() -> String:
	if _cooldown > 0.0:
		return "COIL OVERHEATED! COOLING DOWN (%.1fs) — WATCH YOUR HEAT GAUGE!" % _cooldown
	if bool(_cloud_sim.active_ghost.get("active", false)):
		return "GHOST ORB FLOATING! PRESS [SPACE] OR CLICK ARENA WHEN THE GOLD RING ALIGNS!"
	if bool(_cloud_sim.active_tornado.get("active", false)) and not bool(_cloud_sim.active_tornado.get("bonus_awarded", false)):
		return "TORNADO ACTIVE! SWIPE MOUSE RAPIDLY OR TAP [A/D] TO WHIP MEGA TWISTER!"
	if _hype >= 99.5:
		return "100% HYPE!! PRESS [8] OR [F] TO UNLEASH MAXNICIUS IMPERIAL NOVA!!"
	if _holding_fire:
		var stats: Dictionary = VapeData.get_rig_stats()
		if _charge >= float(stats["sweet_min"]) and _charge <= float(stats["sweet_max"]):
			return ">>> GOLD SWEET SPOT! RELEASE [SPACE] NOW FOR +50% CLOUD POWER! <<<"
		elif _charge > float(stats["sweet_max"]):
			return "WARNING: REDLINE!! RELEASE NOW OR DRY HIT COUGH!!"
		return "DRAWING VAPOR... HOLD UNTIL GOLD SWEET SPOT!"
	if _exhale_vapor > 0.04:
		return "LUNGS LOADED! HIT [1-7 / Q-W-E-R-A-S-D] OR CLICK TRICKS TO SCORE!"
	return "HOLD [SPACE] OR [HOLD TO FIRE] TO DRAW A CLOUD!"


func _update_hud_now() -> void:
	var stats: Dictionary = VapeData.get_rig_stats()
	var combo_mult: float = minf(5.0, 1.0 + float(maxi(0, _combo_count - 1)) * 0.25)
	_hud.update_hud({
		"score": _score,
		"target_score": int(_contest_data.get("target_score", 2600)),
		"rival_name": str(_contest_data.get("rival_name", "RIVAL")),
		"rival_live_score": _rival_live_score,
		"venue_title": "FREESTYLE CLOUD PRACTICE" if _is_freestyle else ("TIER %d: %s" % [int(_contest_data.get("tier", 1)), str(_contest_data.get("name", "")).to_upper()]),
		"is_freestyle": _is_freestyle,
		"freestyle_cp": _freestyle_cp_earned,
		"combo_mult": combo_mult,
		"combo_count": _combo_count,
		"hype": _hype,
		"time_left": _time_left,
		"request_trick": _request_trick,
		"request_time": _request_timer,
		"request_max": _request_max,
		"charge": _charge,
		"heat": _heat,
		"sweet_min": float(stats["sweet_min"]),
		"sweet_max": float(stats["sweet_max"]),
		"vapor": _exhale_vapor,
		"cooldown": _cooldown,
		"prompt": _build_prompt_text(),
	})


func _finish_contest() -> void:
	_holding_fire = false
	_stage.is_firing = false
	AudioEngine.stop_coil_crackle()

	var cid: String = str(_contest_data.get("id", "parking_lot"))
	var target: int = int(_contest_data.get("target_score", 2600))
	var gold_target: int = int(_contest_data.get("gold_score", 4200))
	var won: bool = _score >= target
	var gold: bool = _score >= gold_target

	var res: Dictionary = VapeData.record_contest_result(cid, _score, won, gold, _max_combo, _tricks_landed)
	var ratio: float = clampf(float(_score) / maxf(float(target), 1.0), 0.35, 1.55)
	var drip: float = float(VapeData.get_rig_stats()["drip_style"]) / 100.0
	var j1: float = clampf(5.5 + ratio * 3.8 + randf_range(-0.2, 0.3), 4.0, 10.0)
	var j2: float = clampf(5.2 + ratio * 3.2 + drip * 1.4, 4.0, 10.0)
	var j3: float = clampf(5.4 + ratio * 3.7 + float(_callouts_hit) * 0.25, 4.0, 10.0)
	if gold:
		j1 = clampf(maxf(j1, 9.6), 9.6, 10.0)
		j2 = clampf(maxf(j2, 9.7), 9.7, 10.0)
		j3 = clampf(maxf(j3, 9.8), 9.8, 10.0)

	_stage.trigger_judge_scores([j1, j2, j3])
	if won:
		_stage.set_pose("nova", 3.0)
		AudioEngine.play_sfx("win_fanfare", 1.0, -2.0)
		_cloud_sim.spawn_confetti(get_viewport_rect().size, 65)
		_cloud_sim.spawn_camera_flashes(get_viewport_rect().size, 12)
	else:
		_stage.set_pose("cough", 1.5)
		AudioEngine.play_sfx("lose_horn", 1.0, -3.0)

	_set_mode(Mode.RESULTS)
	_hud.show_results({
		"contest_name": str(_contest_data.get("name", "")),
		"won": won,
		"gold": gold,
		"won_finals": won and cid == "vape_nation_finals",
		"score": _score,
		"target": target,
		"earned_cp": int(res.get("earned_cp", 0)),
		"first_clear": bool(res.get("first_clear", false)),
		"tricks": _tricks_landed,
		"max_combo": _max_combo,
		"callouts": _callouts_hit,
		"judge_scores": [j1, j2, j3],
		"has_next": _contest_index < VapeData.CONTESTS.size() - 1,
	})
