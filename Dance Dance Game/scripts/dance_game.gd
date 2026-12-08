extends Control
## Active 4-lane Arrow-Key Dance gameplay scene for Neon Step.
## Drives the per-level custom background image with beat-reactive zoom & shader FX,
## low-jitter hybrid audio clock sync, Arrow Key (+ optional WASD) hit/hold judgment,
## FEVER combo multiplier, Groove life gauge, Auto-Play showcase, Pause menu with
## smooth 3-2-1 resume grace, live Stage Customizer hook, and Grade Results screen.

const STAGE_SHADER_PATH := "res://shaders/stage_fx.gdshader"

# Hit timing windows (seconds)
const WIN_MARVELOUS := 0.042
const WIN_PERFECT := 0.080
const WIN_GREAT := 0.120
const WIN_GOOD := 0.160
const HOLD_GRACE_SEC := 0.180
const HOLD_TICK_INTERVAL := 0.120

enum StagePhase {
	PREROLL,
	PLAYING,
	PAUSED,
	RESUMING,
	RESULTS,
}

var _level_idx: int = 0
var _level_data: DanceLevelData
var _chart: Dictionary = {}
var _notes: Array[Dictionary] = []
var _sections: Array[Dictionary] = []

var _music_player: AudioStreamPlayer
var _bg_tex: TextureRect
var _bg_fx: ColorRect
var _bg_shader_mat: ShaderMaterial
var _highway: DanceHighway

# HUD nodes
var _hud_stage_lbl: Label
var _hud_meta_lbl: Label
var _hud_custom_box: HBoxContainer
var _groove_bar: ProgressBar
var _groove_lbl: Label
var _timeline_bar: ProgressBar
var _time_lbl: Label
var _section_lbl: Label
var _score_lbl: Label
var _acc_lbl: Label
var _rank_lbl: Label
var _auto_btn: Button
var _bottom_speed_btn: Button
var _bottom_best_lbl: Label

# Overlays
var _pause_overlay: Control
var _pause_speed_btn: Button
var _pause_mode_btn: Button
var _pause_auto_btn: Button
var _results_overlay: Control
var _results_grade_lbl: Label
var _results_banner_lbl: Label
var _results_thumb: TextureRect
var _results_stage_lbl: Label
var _results_score_lbl: Label
var _results_acc_lbl: Label
var _results_combo_lbl: Label
var _results_offset_lbl: Label
var _results_counts: Dictionary = {}
var _results_next_btn: Button
var _settings_modal: SettingsModal
var _customizer_modal: LevelCustomizerModal

# Gameplay clock & state
var _phase: int = StagePhase.PREROLL
var _song_time: float = -0.45
var _song_duration: float = 58.0
var _music_started: bool = false
var _music_paused_pos: float = 0.0
var _resume_timer: float = 0.0
var _last_resume_int: int = 0
var _bpm: float = 120.0
var _spb: float = 0.5
var _offset_sec: float = 0.0
var _lead_beats: int = 4
var _last_beat_idx: int = -999
var _beat_pulse: float = 0.0
var _fever_amount: float = 0.0
var _fx_clock: float = 0.0
var _last_section_name: String = ""
var _end_grace_timer: float = 0.0
var _used_autoplay: bool = false
var _was_fever: bool = false

# Active input tracking per lane (supports holding multiple bound keys safely)
var _lane_key_sets: Array[Dictionary] = [{}, {}, {}, {}]
var _auto_release_timers: Array[float] = [0.0, 0.0, 0.0, 0.0]

# Live scoring stats
var _score: int = 0
var _combo: int = 0
var _max_combo: int = 0
var _groove: float = 55.0
var _cnt_marv: int = 0
var _cnt_perf: int = 0
var _cnt_great: int = 0
var _cnt_good: int = 0
var _cnt_miss: int = 0
var _cnt_hold_ok: int = 0
var _cnt_hold_ng: int = 0
var _acc_weight_sum: float = 0.0
var _acc_judged_count: int = 0
var _offset_sum_sec: float = 0.0
var _offset_hit_count: int = 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_level_idx = clampi(GameState.current_level_index, 0, GameState.get_level_count() - 1)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Master"
	add_child(_music_player)

	_build_ui()
	_apply_bg_pivot()
	resized.connect(_apply_bg_pivot)
	GameState.settings_changed.connect(_on_settings_changed)

	_start_stage(_level_idx)


func _apply_bg_pivot() -> void:
	if _bg_tex != null:
		_bg_tex.pivot_offset = size * 0.5


func _build_ui() -> void:
	# 1) Full-screen Custom Background Image Layer
	var bg_clip := Control.new()
	bg_clip.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_clip.clip_contents = true
	bg_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_clip)

	var bg_void := ColorRect.new()
	bg_void.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_void.color = UiThemeFactory.BG_VOID
	bg_clip.add_child(bg_void)

	_bg_tex = TextureRect.new()
	_bg_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_clip.add_child(_bg_tex)

	# 2) Reactive Stage Lighting & Subtle Dim Shader
	_bg_fx = ColorRect.new()
	_bg_fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(STAGE_SHADER_PATH):
		var sh: Resource = ResourceLoader.load(STAGE_SHADER_PATH)
		if sh is Shader:
			_bg_shader_mat = ShaderMaterial.new()
			_bg_shader_mat.shader = sh as Shader
			_bg_fx.material = _bg_shader_mat
	else:
		_bg_fx.color = Color(0.02, 0.03, 0.08, 0.34)
	add_child(_bg_fx)

	# 3) Custom-drawn 4-Lane Dance Highway & Visualizer
	_highway = DanceHighway.new()
	_highway.lane_clicked.connect(_on_highway_lane_clicked)
	add_child(_highway)

	# 4) Compact Floating Top HUD
	var top_bar := PanelContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.offset_left = 14.0
	top_bar.offset_right = -14.0
	top_bar.offset_top = 10.0
	top_bar.offset_bottom = 62.0
	top_bar.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.04, 0.06, 0.14, 0.84), UiThemeFactory.BORDER_SUBTLE, 13, 1, 10, 12, 6)
	)
	add_child(top_bar)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 14)
	top_bar.add_child(thb)

	# Left HUD: Pause + Level Title/BPM
	var pause_btn := Button.new()
	pause_btn.text = "⏸"
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.tooltip_text = "Pause (P / Esc)"
	pause_btn.custom_minimum_size = Vector2(36.0, 34.0)
	UiThemeFactory.style_secondary_button(pause_btn, 9, 8, 4, 14, UiThemeFactory.BORDER_STRONG)
	pause_btn.pressed.connect(func() -> void:
		if _phase == StagePhase.PLAYING or _phase == StagePhase.PREROLL:
			SfxPlayer.play_ui_click()
			_pause_game()
	)
	thb.add_child(pause_btn)

	var info_vb := VBoxContainer.new()
	info_vb.custom_minimum_size = Vector2(280.0, 0.0)
	info_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_vb.add_theme_constant_override("separation", 1)
	thb.add_child(info_vb)

	var sr := HBoxContainer.new()
	sr.add_theme_constant_override("separation", 6)
	info_vb.add_child(sr)

	_hud_stage_lbl = Label.new()
	_hud_stage_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_hud_stage_lbl.add_theme_font_size_override("font_size", 14)
	_hud_stage_lbl.add_theme_color_override("font_color", Color.WHITE)
	sr.add_child(_hud_stage_lbl)

	_hud_custom_box = HBoxContainer.new()
	_hud_custom_box.add_theme_constant_override("separation", 4)
	sr.add_child(_hud_custom_box)

	_hud_meta_lbl = Label.new()
	_hud_meta_lbl.add_theme_font_size_override("font_size", 10)
	_hud_meta_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	info_vb.add_child(_hud_meta_lbl)

	# Center HUD: Groove / Life Gauge + Song Timeline
	var mid_vb := VBoxContainer.new()
	mid_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mid_vb.add_theme_constant_override("separation", 4)
	thb.add_child(mid_vb)

	var g_row := HBoxContainer.new()
	g_row.add_theme_constant_override("separation", 8)
	mid_vb.add_child(g_row)

	var g_tag := Label.new()
	g_tag.text = "GROOVE"
	g_tag.add_theme_font_size_override("font_size", 10)
	g_tag.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	g_row.add_child(g_tag)

	_groove_bar = ProgressBar.new()
	_groove_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_groove_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_groove_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_groove_bar.min_value = 0.0
	_groove_bar.max_value = 100.0
	UiThemeFactory.style_progress_bar(_groove_bar, UiThemeFactory.ACCENT_LIME)
	g_row.add_child(_groove_bar)

	_groove_lbl = Label.new()
	_groove_lbl.custom_minimum_size = Vector2(54.0, 0.0)
	_groove_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_groove_lbl.add_theme_font_size_override("font_size", 10)
	_groove_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_LIME)
	g_row.add_child(_groove_lbl)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 8)
	mid_vb.add_child(t_row)

	_section_lbl = Label.new()
	_section_lbl.custom_minimum_size = Vector2(68.0, 0.0)
	_section_lbl.add_theme_font_size_override("font_size", 9)
	_section_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	t_row.add_child(_section_lbl)

	_timeline_bar = ProgressBar.new()
	_timeline_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_timeline_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_timeline_bar.custom_minimum_size = Vector2(0.0, 5.0)
	_timeline_bar.min_value = 0.0
	_timeline_bar.max_value = 1.0
	UiThemeFactory.style_progress_bar(_timeline_bar, UiThemeFactory.ACCENT_CYAN)
	t_row.add_child(_timeline_bar)

	_time_lbl = Label.new()
	_time_lbl.custom_minimum_size = Vector2(66.0, 0.0)
	_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_time_lbl.add_theme_font_size_override("font_size", 9)
	_time_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	t_row.add_child(_time_lbl)

	# Right HUD: Score, Accuracy, Live Rank, Auto toggle
	var right_hb := HBoxContainer.new()
	right_hb.add_theme_constant_override("separation", 12)
	right_hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	thb.add_child(right_hb)

	var sc_vb := VBoxContainer.new()
	sc_vb.custom_minimum_size = Vector2(138.0, 0.0)
	sc_vb.add_theme_constant_override("separation", 0)
	right_hb.add_child(sc_vb)

	_score_lbl = Label.new()
	_score_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_score_lbl.add_theme_font_size_override("font_size", 19)
	_score_lbl.add_theme_color_override("font_color", Color.WHITE)
	sc_vb.add_child(_score_lbl)

	_acc_lbl = Label.new()
	_acc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_acc_lbl.add_theme_font_size_override("font_size", 10)
	_acc_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CYAN)
	sc_vb.add_child(_acc_lbl)

	_rank_lbl = Label.new()
	_rank_lbl.custom_minimum_size = Vector2(48.0, 0.0)
	_rank_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_rank_lbl.add_theme_font_size_override("font_size", 22)
	right_hb.add_child(_rank_lbl)

	_auto_btn = Button.new()
	_auto_btn.focus_mode = Control.FOCUS_NONE
	_auto_btn.tooltip_text = "Toggle Auto-Play Showcase (F8)"
	_auto_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_autoplay()
	)
	right_hb.add_child(_auto_btn)

	# 5) Subtle Corner Hints (out of the way of custom background art!)
	var bl_pill := PanelContainer.new()
	bl_pill.anchor_left = 0.0
	bl_pill.anchor_top = 1.0
	bl_pill.anchor_bottom = 1.0
	bl_pill.offset_left = 14.0
	bl_pill.offset_top = -36.0
	bl_pill.offset_bottom = -10.0
	bl_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bl_pill.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color(0.03, 0.05, 0.12, 0.62), Color(1, 1, 1, 0.12), 999, 1, 0, 12, 3))
	add_child(bl_pill)

	var bl_lbl := Label.new()
	bl_lbl.text = "← ↓ ↑ →  Arrow Keys  •  [P/Esc] Pause  •  [R] Restart  •  [F8] Auto"
	bl_lbl.add_theme_font_size_override("font_size", 10)
	bl_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 1.0, 0.78))
	bl_pill.add_child(bl_lbl)

	var br_hb := HBoxContainer.new()
	br_hb.anchor_left = 1.0
	br_hb.anchor_right = 1.0
	br_hb.anchor_top = 1.0
	br_hb.anchor_bottom = 1.0
	br_hb.offset_left = -280.0
	br_hb.offset_right = -14.0
	br_hb.offset_top = -38.0
	br_hb.offset_bottom = -10.0
	br_hb.alignment = BoxContainer.ALIGNMENT_END
	br_hb.add_theme_constant_override("separation", 8)
	add_child(br_hb)

	_bottom_best_lbl = Label.new()
	_bottom_best_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bottom_best_lbl.add_theme_font_size_override("font_size", 10)
	_bottom_best_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 1.0, 0.78))
	br_hb.add_child(_bottom_best_lbl)

	_bottom_speed_btn = Button.new()
	_bottom_speed_btn.focus_mode = Control.FOCUS_NONE
	_bottom_speed_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.cycle_speed_multiplier()
	)
	br_hb.add_child(_bottom_speed_btn)

	# 6) Pause, Results, Settings & Customizer Modals
	_build_pause_overlay()
	_build_results_overlay()

	_settings_modal = SettingsModal.new()
	add_child(_settings_modal)

	_customizer_modal = LevelCustomizerModal.new()
	_customizer_modal.saved.connect(func(idx: int) -> void:
		if idx == _level_idx:
			_start_stage(_level_idx)
	)
	add_child(_customizer_modal)


func _build_pause_overlay() -> void:
	_pause_overlay = Control.new()
	_pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_overlay.visible = false
	add_child(_pause_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.015, 0.022, 0.06, 0.76)
	_pause_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 18, 1, 28, 26, 22))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "STAGE PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "Resuming includes a crisp 3-2-1 beat countdown"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 11)
	sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(sub)

	var resume_btn := Button.new()
	resume_btn.text = "▶  RESUME DANCE"
	resume_btn.custom_minimum_size = Vector2(0.0, 44.0)
	UiThemeFactory.style_primary_button(resume_btn, 11, 18, 10, 14, UiThemeFactory.ACCENT_LIME, true)
	resume_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_begin_resume_countdown()
	)
	vb.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.text = "↻  RESTART STAGE"
	UiThemeFactory.style_secondary_button(restart_btn, 10, 16, 9, 13, UiThemeFactory.ACCENT_CYAN)
	restart_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_stage(_level_idx)
	)
	vb.add_child(restart_btn)

	# Quick modifier row inside Pause
	var mod_r := HBoxContainer.new()
	mod_r.add_theme_constant_override("separation", 6)
	vb.add_child(mod_r)

	_pause_speed_btn = Button.new()
	_pause_speed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_speed_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.cycle_speed_multiplier()
	)
	mod_r.add_child(_pause_speed_btn)

	_pause_mode_btn = Button.new()
	_pause_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_mode_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.cycle_difficulty_mode()
		_start_stage(_level_idx)
	)
	mod_r.add_child(_pause_mode_btn)

	_pause_auto_btn = Button.new()
	_pause_auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_auto_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_autoplay()
	)
	mod_r.add_child(_pause_auto_btn)

	var cust_btn := Button.new()
	cust_btn.text = "✎  CUSTOMIZE BG & MUSIC (THIS LEVEL)"
	UiThemeFactory.style_secondary_button(cust_btn, 10, 14, 9, 12, UiThemeFactory.ACCENT_GOLD)
	cust_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_customizer_modal.open_for_level(_level_idx)
	)
	vb.add_child(cust_btn)

	var set_btn := Button.new()
	set_btn.text = "SETTINGS & AUDIO SYNC"
	UiThemeFactory.style_secondary_button(set_btn, 10, 14, 9, 12)
	set_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_settings_modal.open_modal()
	)
	vb.add_child(set_btn)

	var sep := HSeparator.new()
	sep.modulate = UiThemeFactory.BORDER_SUBTLE
	vb.add_child(sep)

	var exit_r := HBoxContainer.new()
	exit_r.add_theme_constant_override("separation", 8)
	vb.add_child(exit_r)

	var lv_btn := Button.new()
	lv_btn.text = "LEVEL SELECT"
	lv_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(lv_btn, 9, 12, 8, 12)
	lv_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_music_player.stop()
		GameState.go_to_menu(GameState.MenuTab.LEVELS)
	)
	exit_r.add_child(lv_btn)

	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(menu_btn, 9, 12, 8, 12)
	menu_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_music_player.stop()
		GameState.go_to_menu(GameState.MenuTab.HOME)
	)
	exit_r.add_child(menu_btn)


func _build_results_overlay() -> void:
	_results_overlay = Control.new()
	_results_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_results_overlay.visible = false
	add_child(_results_overlay)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.012, 0.018, 0.055, 0.82)
	_results_overlay.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(610.0, 0.0)
	panel.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_SOLID, UiThemeFactory.BORDER_STRONG, 20, 2, 34, 28, 24))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	# Banner + Stage header with thumbnail
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 16)
	vb.add_child(top_hb)

	var thumb_box := PanelContainer.new()
	thumb_box.custom_minimum_size = Vector2(160.0, 90.0)
	thumb_box.clip_contents = true
	thumb_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(Color("#050711"), UiThemeFactory.BORDER_STRONG, 12, 1, 6, 0, 0))
	_results_thumb = TextureRect.new()
	_results_thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
	_results_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_results_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	thumb_box.add_child(_results_thumb)
	top_hb.add_child(thumb_box)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_vb.add_theme_constant_override("separation", 3)
	top_hb.add_child(title_vb)

	_results_banner_lbl = Label.new()
	_results_banner_lbl.add_theme_font_size_override("font_size", 13)
	_results_banner_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	title_vb.add_child(_results_banner_lbl)

	_results_stage_lbl = Label.new()
	_results_stage_lbl.add_theme_font_size_override("font_size", 22)
	_results_stage_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_vb.add_child(_results_stage_lbl)

	_results_offset_lbl = Label.new()
	_results_offset_lbl.add_theme_font_size_override("font_size", 11)
	_results_offset_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	title_vb.add_child(_results_offset_lbl)

	var grade_box := PanelContainer.new()
	grade_box.custom_minimum_size = Vector2(106.0, 90.0)
	grade_box.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, UiThemeFactory.ACCENT_GOLD, 14, 2, 12, 8, 4))
	_results_grade_lbl = Label.new()
	_results_grade_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_results_grade_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_results_grade_lbl.add_theme_font_size_override("font_size", 42)
	grade_box.add_child(_results_grade_lbl)
	top_hb.add_child(grade_box)

	# Big KPI strip
	var kpi_row := HBoxContainer.new()
	kpi_row.add_theme_constant_override("separation", 10)
	vb.add_child(kpi_row)

	_results_score_lbl = _make_kpi_card(kpi_row, "SCORE", Color.WHITE)
	_results_acc_lbl = _make_kpi_card(kpi_row, "ACCURACY", UiThemeFactory.ACCENT_CYAN)
	_results_combo_lbl = _make_kpi_card(kpi_row, "MAX COMBO", UiThemeFactory.ACCENT_GOLD)

	# 3x2 Judgment Breakdown Grid
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)

	var jdefs := [
		[&"marv", "MARVELOUS", Color("#FFF3A6")],
		[&"perf", "PERFECT", UiThemeFactory.ACCENT_GOLD],
		[&"great", "GREAT", UiThemeFactory.ACCENT_LIME],
		[&"good", "GOOD", UiThemeFactory.ACCENT_CYAN],
		[&"hold", "HOLD OK", UiThemeFactory.ACCENT_VIOLET],
		[&"miss", "MISS", UiThemeFactory.ACCENT_CORAL],
	]
	for jd in jdefs:
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var jc: Color = jd[2] as Color
		cell.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_CARD, Color(jc.r, jc.g, jc.b, 0.45), 10, 1, 0, 12, 7))
		var chb := HBoxContainer.new()
		cell.add_child(chb)
		var kl := Label.new()
		kl.text = String(jd[1])
		kl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		kl.add_theme_font_size_override("font_size", 11)
		kl.add_theme_color_override("font_color", jc)
		chb.add_child(kl)
		var vl := Label.new()
		vl.text = "0"
		vl.add_theme_font_size_override("font_size", 15)
		vl.add_theme_color_override("font_color", Color.WHITE)
		chb.add_child(vl)
		grid.add_child(cell)
		_results_counts[jd[0]] = vl

	# Footer CTA buttons
	var btn_r := HBoxContainer.new()
	btn_r.add_theme_constant_override("separation", 10)
	vb.add_child(btn_r)

	var levels_btn := Button.new()
	levels_btn.text = "LEVEL SELECT"
	UiThemeFactory.style_secondary_button(levels_btn, 10, 14, 10, 12)
	levels_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		GameState.go_to_menu(GameState.MenuTab.LEVELS)
	)
	btn_r.add_child(levels_btn)

	var cust_btn := Button.new()
	cust_btn.text = "✎ CUSTOMIZE"
	UiThemeFactory.style_secondary_button(cust_btn, 10, 14, 10, 12, UiThemeFactory.ACCENT_GOLD)
	cust_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_customizer_modal.open_for_level(_level_idx)
	)
	btn_r.add_child(cust_btn)

	var replay_btn := Button.new()
	replay_btn.text = "↻ REPLAY (R)"
	replay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_secondary_button(replay_btn, 10, 16, 10, 13, UiThemeFactory.ACCENT_CYAN)
	replay_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_start_stage(_level_idx)
	)
	btn_r.add_child(replay_btn)

	_results_next_btn = Button.new()
	_results_next_btn.text = "NEXT LEVEL →"
	_results_next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiThemeFactory.style_primary_button(_results_next_btn, 10, 18, 10, 13, UiThemeFactory.ACCENT_LIME, true)
	_results_next_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		var next_i: int = (_level_idx + 1) % GameState.get_level_count()
		GameState.current_level_index = next_i
		_start_stage(next_i)
	)
	btn_r.add_child(_results_next_btn)


func _make_kpi_card(parent: HBoxContainer, label_txt: String, val_col: Color) -> Label:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.add_theme_stylebox_override("panel", UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL_ALT, UiThemeFactory.BORDER_SUBTLE, 11, 1, 0, 12, 9))
	parent.add_child(pc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	pc.add_child(vb)
	var kl := Label.new()
	kl.text = label_txt
	kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kl.add_theme_font_size_override("font_size", 10)
	kl.add_theme_color_override("font_color", UiThemeFactory.TEXT_MUTED)
	vb.add_child(kl)
	var vl := Label.new()
	vl.text = "0"
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vl.add_theme_font_size_override("font_size", 22)
	vl.add_theme_color_override("font_color", val_col)
	vb.add_child(vl)
	return vl


func _start_stage(index: int) -> void:
	_level_idx = clampi(index, 0, GameState.get_level_count() - 1)
	GameState.current_level_index = _level_idx
	_level_data = GameState.get_level_data(_level_idx)

	_pause_overlay.visible = false
	_results_overlay.visible = false
	_music_player.stop()

	# Load custom background image for this level
	_bg_tex.texture = GameState.get_effective_background(_level_idx)
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if GameState.get_effective_crop_to_fill(_level_idx) else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_bg_tex.scale = Vector2(1.01, 1.01)

	# Load custom music track for this level
	var stream: AudioStream = GameState.get_effective_music(_level_idx)
	_music_player.stream = stream
	_apply_music_volume()
	_song_duration = stream.get_length() if (stream != null and stream.get_length() > 2.0) else 56.0

	# Ensure stream does not unexpectedly loop
	if stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = false
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false

	_bpm = GameState.get_effective_bpm(_level_idx)
	_spb = 60.0 / maxf(60.0, _bpm)
	_offset_sec = GameState.get_effective_offset_sec(_level_idx)
	_lead_beats = maxi(0, _level_data.lead_in_beats)

	_chart = ChartGenerator.build_chart(_level_data, _bpm, _offset_sec, _song_duration, GameState.difficulty_mode)
	_notes = _chart["notes"] as Array[Dictionary]
	_sections = _chart["sections"] as Array[Dictionary]

	# Configure highway visuals
	_highway.reset_visuals()
	_highway.notes = _notes
	_highway.bpm = _bpm
	_highway.spb = _spb
	_highway.offset_sec = _offset_sec
	_highway.primary_color = _level_data.accent_color
	_highway.secondary_color = _level_data.secondary_color
	_sync_settings_to_highway()

	if _bg_shader_mat != null:
		_bg_shader_mat.set_shader_parameter("primary_color", _level_data.accent_color)
		_bg_shader_mat.set_shader_parameter("secondary_color", _level_data.secondary_color)
		_bg_shader_mat.set_shader_parameter("dim_amount", GameState.get_effective_bg_dim(_level_idx))
		_bg_shader_mat.set_shader_parameter("fever_amount", 0.0)
		_bg_shader_mat.set_shader_parameter("danger_amount", 0.0)

	# Reset scoring & clocks
	_score = 0
	_combo = 0
	_max_combo = 0
	_groove = 55.0
	_cnt_marv = 0
	_cnt_perf = 0
	_cnt_great = 0
	_cnt_good = 0
	_cnt_miss = 0
	_cnt_hold_ok = 0
	_cnt_hold_ng = 0
	_acc_weight_sum = 0.0
	_acc_judged_count = 0
	_offset_sum_sec = 0.0
	_offset_hit_count = 0
	_last_beat_idx = -999
	_beat_pulse = 0.0
	_fever_amount = 0.0
	_last_section_name = ""
	_end_grace_timer = 0.0
	_used_autoplay = GameState.auto_play_mode
	_was_fever = false

	for i in range(4):
		_lane_key_sets[i].clear()
		_auto_release_timers[i] = 0.0

	# Brief comfortable pre-roll so eyes settle before Beat 1 of the music starts
	var extra_preroll: float = 0.95 if _lead_beats < 2 else 0.42
	_song_time = -extra_preroll
	_music_started = false
	_phase = StagePhase.PREROLL

	_refresh_static_hud()
	_refresh_live_hud()


func _apply_music_volume() -> void:
	if _music_player == null or _level_data == null:
		return
	var lin: float = clampf(GameState.music_volume, 0.0, 1.0)
	if lin <= 0.002:
		_music_player.volume_db = -80.0
	else:
		_music_player.volume_db = linear_to_db(lin) + _level_data.music_volume_db


func _sync_settings_to_highway() -> void:
	if _highway == null or _level_data == null:
		return
	_highway.scroll_speed_px = _level_data.scroll_speed_px * GameState.speed_multiplier
	_highway.up_scroll = GameState.up_scroll
	_highway.beat_snap_colors = GameState.beat_snap_colors
	_highway.auto_play = GameState.auto_play_mode
	_offset_sec = GameState.get_effective_offset_sec(_level_idx)
	_highway.offset_sec = _offset_sec
	# Re-sync active chart timestamps immediately if audio_offset_ms changed while paused
	for n in _notes:
		var bt: float = float(n["beat"])
		var t_new: float = _offset_sec + bt * _spb
		n["time"] = t_new
		n["end_time"] = t_new + float(n["hold_dur"])
	for s in _sections:
		var bar_sec: float = _spb * 4.0
		s["start"] = _offset_sec + float(s["bar_start"]) * bar_sec
		s["end"] = _offset_sec + float(s["bar_end"]) * bar_sec
	if _bg_shader_mat != null:
		_bg_shader_mat.set_shader_parameter("dim_amount", GameState.get_effective_bg_dim(_level_idx))
	_apply_music_volume()
	_refresh_modifier_buttons()


func _on_settings_changed() -> void:
	_sync_settings_to_highway()
	_refresh_live_hud()


func _toggle_autoplay() -> void:
	GameState.auto_play_mode = not GameState.auto_play_mode
	if GameState.auto_play_mode:
		_used_autoplay = true
	else:
		for i in range(4):
			if _lane_key_sets[i].is_empty():
				_highway.set_lane_pressed(i, false)
	GameState.notify_settings_changed()


func _refresh_static_hud() -> void:
	var title_s: String = GameState.get_effective_title(_level_idx)
	_hud_stage_lbl.text = "LV %02d  •  %s" % [_level_idx + 1, title_s]
	_hud_meta_lbl.text = "%.0f BPM  •  %s (%d★)  •  %s  •  %d notes" % [
		_bpm,
		_level_data.difficulty_name,
		_level_data.star_rating,
		GameState.get_difficulty_mode_label(),
		_notes.size(),
	]
	for ch in _hud_custom_box.get_children():
		ch.queue_free()
	if GameState.has_custom_background(_level_idx):
		_hud_custom_box.add_child(UiThemeFactory.make_badge("BG", UiThemeFactory.ACCENT_CYAN.darkened(0.3), Color.WHITE, 8, 5, 1))
	if GameState.has_custom_music(_level_idx):
		_hud_custom_box.add_child(UiThemeFactory.make_badge("♪", UiThemeFactory.ACCENT_PINK.darkened(0.2), Color.WHITE, 8, 5, 1))

	var rec: Dictionary = GameState.get_level_record(_level_idx)
	if int(rec["score"]) > 0:
		_bottom_best_lbl.text = "BEST: %s" % UiThemeFactory.format_score(int(rec["score"]))
	else:
		_bottom_best_lbl.text = ""
	_refresh_modifier_buttons()


func _refresh_modifier_buttons() -> void:
	var spd_txt: String = "SPEED %.2g×" % GameState.speed_multiplier
	_bottom_speed_btn.text = spd_txt
	UiThemeFactory.style_pill_toggle(_bottom_speed_btn, absf(GameState.speed_multiplier - 1.0) > 0.05, UiThemeFactory.ACCENT_CYAN, 10, 10, 3)

	_auto_btn.text = "AUTO ON" if GameState.auto_play_mode else "AUTO"
	UiThemeFactory.style_pill_toggle(_auto_btn, GameState.auto_play_mode, UiThemeFactory.ACCENT_GOLD, 10, 9, 4)

	if _pause_speed_btn != null:
		_pause_speed_btn.text = "%.2g× SPD" % GameState.speed_multiplier
		UiThemeFactory.style_pill_toggle(_pause_speed_btn, absf(GameState.speed_multiplier - 1.0) > 0.05, UiThemeFactory.ACCENT_CYAN, 10, 8, 4)
		_pause_mode_btn.text = GameState.get_difficulty_mode_label()
		UiThemeFactory.style_pill_toggle(_pause_mode_btn, GameState.difficulty_mode != 1, UiThemeFactory.ACCENT_VIOLET, 10, 8, 4)
		_pause_auto_btn.text = "AUTO: ON" if GameState.auto_play_mode else "AUTO: OFF"
		UiThemeFactory.style_pill_toggle(_pause_auto_btn, GameState.auto_play_mode, UiThemeFactory.ACCENT_GOLD, 10, 8, 4)


func _refresh_live_hud() -> void:
	_score_lbl.text = UiThemeFactory.format_score(_score)
	var acc: float = _get_accuracy_pct()
	_acc_lbl.text = "%.1f%% ACC  •  MAX %d" % [acc, _max_combo]
	var rnk: String = GameState.compute_rank(acc, _cnt_miss == 0, _cnt_miss)
	_rank_lbl.text = rnk
	_rank_lbl.add_theme_color_override("font_color", UiThemeFactory.get_rank_color(rnk))

	_groove_bar.value = _groove
	var g_col: Color = UiThemeFactory.ACCENT_GOLD if _groove >= 90.0 else (UiThemeFactory.ACCENT_CORAL if _groove < 26.0 else UiThemeFactory.ACCENT_LIME)
	UiThemeFactory.style_progress_bar(_groove_bar, g_col)
	_groove_lbl.text = "NO FAIL" if GameState.no_fail_mode else ("%d%%" % int(round(_groove)))
	_groove_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD if GameState.no_fail_mode else g_col)

	var clamped_t: float = clampf(_song_time, 0.0, _song_duration)
	_timeline_bar.value = clamped_t / maxf(1.0, _song_duration)
	_time_lbl.text = "%d:%02d / %d:%02d" % [int(clamped_t) / 60, int(clamped_t) % 60, int(_song_duration) / 60, int(_song_duration) % 60]


func _get_accuracy_pct() -> float:
	if _acc_judged_count <= 0:
		return 100.0
	return clampf((_acc_weight_sum / float(_acc_judged_count)) * 100.0, 0.0, 100.0)


func _get_multiplier() -> int:
	if _combo >= 100:
		return 6
	if _combo >= 50:
		return 4
	if _combo >= 25:
		return 3
	if _combo >= 10:
		return 2
	return 1


func _input(event: InputEvent) -> void:
	if _settings_modal.visible or _customizer_modal.visible:
		return
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	if k.echo:
		return

	# Global gameplay shortcuts on key press
	if k.pressed:
		if k.keycode == KEY_ESCAPE or k.keycode == KEY_P:
			if _phase == StagePhase.PLAYING or _phase == StagePhase.PREROLL:
				SfxPlayer.play_ui_click()
				_pause_game()
				get_viewport().set_input_as_handled()
				return
			elif _phase == StagePhase.PAUSED:
				SfxPlayer.play_ui_click()
				_begin_resume_countdown()
				get_viewport().set_input_as_handled()
				return
			elif _phase == StagePhase.RESULTS:
				SfxPlayer.play_ui_click()
				GameState.go_to_menu(GameState.MenuTab.LEVELS)
				get_viewport().set_input_as_handled()
				return
		elif k.keycode == KEY_R and (_phase == StagePhase.PLAYING or _phase == StagePhase.PAUSED or _phase == StagePhase.RESULTS):
			SfxPlayer.play_ui_click()
			_start_stage(_level_idx)
			get_viewport().set_input_as_handled()
			return
		elif k.keycode == KEY_F8 and (_phase == StagePhase.PLAYING or _phase == StagePhase.PREROLL or _phase == StagePhase.PAUSED):
			SfxPlayer.play_ui_click()
			_toggle_autoplay()
			get_viewport().set_input_as_handled()
			return
		elif (k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER) and _phase == StagePhase.RESULTS:
			SfxPlayer.play_ui_click()
			if _results_next_btn.visible:
				var next_i: int = (_level_idx + 1) % GameState.get_level_count()
				GameState.current_level_index = next_i
				_start_stage(next_i)
			else:
				_start_stage(_level_idx)
			get_viewport().set_input_as_handled()
			return

	# Arrow key (+ optional WASD) dance lane bindings
	if _phase != StagePhase.PLAYING and _phase != StagePhase.PREROLL:
		return

	var lane: int = _event_to_lane(k)
	if lane < 0:
		return

	get_viewport().set_input_as_handled()
	var kid: int = k.physical_keycode if k.physical_keycode != 0 else k.keycode
	if k.pressed:
		var was_empty: bool = _lane_key_sets[lane].is_empty()
		_lane_key_sets[lane][kid] = true
		if was_empty:
			_on_lane_down(lane)
	else:
		_lane_key_sets[lane].erase(kid)
		if _lane_key_sets[lane].is_empty():
			_on_lane_up(lane)


func _event_to_lane(k: InputEventKey) -> int:
	# Primary: Arrow Keys (also honors InputMap dance_* actions)
	var kc: int = k.keycode
	var pkc: int = k.physical_keycode
	if kc == KEY_LEFT or pkc == KEY_LEFT or k.is_action("dance_left"):
		return 0
	if kc == KEY_DOWN or pkc == KEY_DOWN or k.is_action("dance_down"):
		return 1
	if kc == KEY_UP or pkc == KEY_UP or k.is_action("dance_up"):
		return 2
	if kc == KEY_RIGHT or pkc == KEY_RIGHT or k.is_action("dance_right"):
		return 3
	# Optional comfort binding: WASD
	if GameState.allow_alt_keys:
		if kc == KEY_A or pkc == KEY_A:
			return 0
		if kc == KEY_S or pkc == KEY_S:
			return 1
		if kc == KEY_W or pkc == KEY_W:
			return 2
		if kc == KEY_D or pkc == KEY_D:
			return 3
	return -1


func _on_highway_lane_clicked(lane: int, pressed: bool) -> void:
	if _phase != StagePhase.PLAYING and _phase != StagePhase.PREROLL:
		return
	if pressed:
		_lane_key_sets[lane][-100 - lane] = true
		_on_lane_down(lane)
	else:
		_lane_key_sets[lane].erase(-100 - lane)
		if _lane_key_sets[lane].is_empty():
			_on_lane_up(lane)


func _on_lane_down(lane: int) -> void:
	_highway.set_lane_pressed(lane, true)
	if GameState.auto_play_mode:
		return
	_judge_lane_press(lane)


func _on_lane_up(lane: int) -> void:
	if not GameState.auto_play_mode:
		_highway.set_lane_pressed(lane, false)


func _process(delta: float) -> void:
	_fx_clock += delta

	match _phase:
		StagePhase.PREROLL:
			_song_time += delta
			if _song_time >= 0.0:
				_phase = StagePhase.PLAYING
				if _music_player.stream != null and not _music_started:
					_music_player.play(0.0)
					_music_started = true
			_update_beat_and_countin(delta)
			_highway.song_time = _song_time
			_highway.step_fx(delta)
			_update_stage_fx(delta, 0.30)
			_refresh_live_hud()

		StagePhase.PLAYING:
			# Hybrid low-jitter audio-locked rhythm clock
			_song_time += delta
			if _music_player.playing:
				var audio_pos: float = _music_player.get_playback_position() \
					+ AudioServer.get_time_since_last_mix() \
					- AudioServer.get_output_latency()
				var drift: float = audio_pos - _song_time
				if absf(drift) > 0.085:
					_song_time = audio_pos
				elif absf(drift) > 0.004:
					_song_time += drift * minf(1.0, delta * 12.0)

			if GameState.auto_play_mode:
				_step_autoplay(delta)

			_step_holds_and_misses(delta)
			var sec: Dictionary = ChartGenerator.get_section_at_time(_sections, _song_time)
			var sec_name: String = String(sec["name"])
			var sec_energy: float = float(sec["energy"])
			if sec_name != _last_section_name:
				_last_section_name = sec_name
				_section_lbl.text = sec_name
				if sec_name == ChartGenerator.SEC_CHORUS:
					_highway.show_banner("★  CHORUS DROP!  ★", _level_data.accent_color, 1.45)
				elif sec_name == ChartGenerator.SEC_CLIMAX:
					_highway.show_banner("★  FINAL CLIMAX!  ★", UiThemeFactory.ACCENT_GOLD, 1.65)
				elif sec_name == ChartGenerator.SEC_BUILD:
					_highway.show_banner("BUILD-UP...", _level_data.secondary_color, 1.15)

			_update_beat_and_countin(delta)
			_highway.song_time = _song_time
			_highway.section_energy = sec_energy
			_highway.step_fx(delta)
			_update_stage_fx(delta, sec_energy)
			_refresh_live_hud()

			# Check stage clear condition
			var all_done: bool = _all_notes_resolved()
			if all_done:
				_end_grace_timer += delta
			if (_end_grace_timer >= 1.15 and _song_time >= _song_duration - 2.6) \
				or (_music_started and not _music_player.playing and _song_time >= _song_duration - 0.8) \
				or _song_time >= _song_duration + 0.6:
				_finish_stage(true)

		StagePhase.PAUSED:
			_update_stage_fx(delta, 0.25)

		StagePhase.RESUMING:
			_resume_timer -= delta
			var count_i: int = int(ceil(_resume_timer / 0.42))
			if count_i != _last_resume_int and count_i >= 1:
				_last_resume_int = count_i
				SfxPlayer.play_count_tick(false)
			if _resume_timer > 0.0:
				_highway.countin_text = str(maxi(1, count_i))
				_highway.countin_sub = "GET READY!"
				_highway.countin_alpha = 1.0
				_highway.countin_scale = 0.88 + fmod(_resume_timer, 0.42) * 0.65
				_highway.step_fx(delta)
			else:
				_highway.countin_alpha = 0.0
				_highway.countin_text = ""
				SfxPlayer.play_count_tick(true)
				if _music_started and _music_player.stream != null:
					_music_player.play(maxf(0.0, _music_paused_pos))
					_song_time = _music_paused_pos
					_phase = StagePhase.PLAYING
				else:
					_phase = StagePhase.PREROLL

		StagePhase.RESULTS:
			_highway.step_fx(delta)
			_update_stage_fx(delta, 0.32)


func _update_beat_and_countin(delta: float) -> void:
	var beat_f: float = (_song_time - _offset_sec) / maxf(0.05, _spb)
	var beat_i: int = int(floor(beat_f))
	if beat_i >= 0 and beat_i != _last_beat_idx:
		_last_beat_idx = beat_i
		_beat_pulse = 1.0
		# Soft extra count-in tick when user loads a custom song without baked count-in
		if GameState.has_custom_music(_level_idx) and beat_i < _lead_beats:
			SfxPlayer.play_count_tick(false)
		elif beat_i == _lead_beats and _lead_beats > 0:
			SfxPlayer.play_count_tick(true)

	_beat_pulse = maxf(0.0, _beat_pulse - delta * 4.8)
	_highway.beat_pulse = _beat_pulse

	# Visual 4 - 3 - 2 - 1 - DANCE! count-in banner
	if _lead_beats >= 2 and _song_time >= -0.05 and beat_f < float(_lead_beats) + 0.72:
		if beat_f < float(_lead_beats):
			var rem: int = _lead_beats - maxi(0, beat_i)
			var frac: float = clampf(beat_f - floor(beat_f), 0.0, 1.0)
			_highway.countin_text = str(clampi(rem, 1, _lead_beats))
			_highway.countin_sub = "USE ARROW KEYS  ← ↓ ↑ →"
			_highway.countin_alpha = clampf(1.0 - frac * 0.48, 0.0, 1.0)
			_highway.countin_scale = 1.18 - frac * 0.26
		else:
			var g_frac: float = clampf((beat_f - float(_lead_beats)) / 0.72, 0.0, 1.0)
			_highway.countin_text = "DANCE!"
			_highway.countin_sub = ""
			_highway.countin_alpha = 1.0 - g_frac
			_highway.countin_scale = 1.0 + g_frac * 0.25
	else:
		_highway.countin_alpha = 0.0
		_highway.countin_text = ""


func _update_stage_fx(delta: float, _energy: float) -> void:
	var target_fever: float = 1.0 if _combo >= 100 else (0.58 if _combo >= 50 else 0.0)
	_fever_amount = lerpf(_fever_amount, target_fever, minf(1.0, delta * 3.8))
	_highway.fever_amount = _fever_amount

	var danger: float = 0.0 if GameState.no_fail_mode else clampf((28.0 - _groove) / 28.0, 0.0, 1.0)

	if _bg_tex != null:
		var pulse_z: float = 0.0
		if GameState.screen_pulse_enabled and _phase == StagePhase.PLAYING:
			pulse_z = _beat_pulse * (0.024 + _fever_amount * 0.014)
		var z: float = 1.015 + pulse_z
		_bg_tex.scale = Vector2(z, z)

	if _bg_shader_mat != null:
		_bg_shader_mat.set_shader_parameter("beat_pulse", _beat_pulse)
		_bg_shader_mat.set_shader_parameter("fever_amount", _fever_amount)
		_bg_shader_mat.set_shader_parameter("danger_amount", danger)
		_bg_shader_mat.set_shader_parameter("time_sec", _fx_clock)


func _judge_lane_press(lane: int) -> void:
	var best_idx: int = -1
	var best_abs: float = WIN_GOOD + 0.001
	var best_delta: float = 0.0

	for i in range(_notes.size()):
		var n: Dictionary = _notes[i]
		if int(n["state"]) != ChartGenerator.NOTE_PENDING or int(n["lane"]) != lane:
			continue
		var dt: float = _song_time - float(n["time"]) # negative = fast/early, positive = slow/late
		var adt: float = absf(dt)
		if adt <= best_abs:
			best_abs = adt
			best_delta = dt
			best_idx = i
		elif dt < -WIN_GOOD - 0.15:
			break # Notes are time-sorted

	if best_idx < 0:
		return

	_apply_note_hit(_notes[best_idx], best_delta)


func _apply_note_hit(n: Dictionary, delta_sec: float) -> void:
	var adt: float = absf(delta_sec)
	var lane: int = int(n["lane"])
	var grade_id: StringName
	var grade_label: String
	var grade_col: Color
	var base_pts: int
	var acc_w: float
	var groove_gain: float

	if adt <= WIN_MARVELOUS:
		grade_id = &"marvelous"
		grade_label = "MARVELOUS!"
		grade_col = Color("#FFF4B2")
		base_pts = 1000
		acc_w = 1.00
		groove_gain = 2.6
		_cnt_marv += 1
	elif adt <= WIN_PERFECT:
		grade_id = &"perfect"
		grade_label = "PERFECT!"
		grade_col = UiThemeFactory.ACCENT_GOLD
		base_pts = 800
		acc_w = 0.92
		groove_gain = 2.0
		_cnt_perf += 1
	elif adt <= WIN_GREAT:
		grade_id = &"great"
		grade_label = "GREAT"
		grade_col = UiThemeFactory.ACCENT_LIME
		base_pts = 500
		acc_w = 0.70
		groove_gain = 1.0
		_cnt_great += 1
	else:
		grade_id = &"good"
		grade_label = "GOOD"
		grade_col = UiThemeFactory.ACCENT_CYAN
		base_pts = 250
		acc_w = 0.40
		groove_gain = 0.25
		_cnt_good += 1

	_combo += 1
	_max_combo = maxi(_max_combo, _combo)
	var mult: int = _get_multiplier()
	_score += base_pts * mult
	_groove = clampf(_groove + groove_gain, 0.0, 100.0)
	_acc_weight_sum += acc_w
	_acc_judged_count += 1
	_offset_sum_sec += delta_sec
	_offset_hit_count += 1

	if float(n["hold_dur"]) > 0.001:
		n["state"] = ChartGenerator.NOTE_HOLDING
		n["hold_grace"] = HOLD_GRACE_SEC
		n["hold_tick_accum"] = 0.0
	else:
		n["state"] = ChartGenerator.NOTE_HIT

	SfxPlayer.play_hit(grade_id)
	_highway.trigger_hit_fx(lane, grade_label, grade_col, delta_sec, not GameState.auto_play_mode, _combo, mult)

	# Celebratory FEVER activation chime & banner at 50 & 100 combo!
	if _combo == 50 and not _was_fever:
		_was_fever = true
		SfxPlayer.play_fever()
		_highway.show_banner("★  50 COMBO  •  FEVER 4×!  ★", UiThemeFactory.ACCENT_GOLD, 1.55)
	elif _combo == 100:
		SfxPlayer.play_fever()
		_highway.show_banner("★★  100 COMBO  •  HYPER FEVER 6×!  ★★", Color("#FFF3A6"), 1.75)


func _step_autoplay(delta: float) -> void:
	for i in range(4):
		if _auto_release_timers[i] > 0.0:
			_auto_release_timers[i] -= delta
			if _auto_release_timers[i] <= 0.0:
				_highway.set_lane_pressed(i, false)

	for n in _notes:
		var st: int = int(n["state"])
		var lane: int = int(n["lane"])
		if st == ChartGenerator.NOTE_PENDING and _song_time >= float(n["time"]):
			_highway.set_lane_pressed(lane, true)
			var hold_d: float = float(n["hold_dur"])
			_auto_release_timers[lane] = maxf(0.09, hold_d + 0.04)
			_apply_note_hit(n, 0.0)
		elif st == ChartGenerator.NOTE_HOLDING:
			_highway.set_lane_pressed(lane, true)
			_auto_release_timers[lane] = 0.08


func _step_holds_and_misses(delta: float) -> void:
	for n in _notes:
		var st: int = int(n["state"])
		if st == ChartGenerator.NOTE_PENDING:
			if _song_time - float(n["time"]) > WIN_GOOD:
				n["state"] = ChartGenerator.NOTE_MISSED
				_register_miss(int(n["lane"]), float(n["hold_dur"]) > 0.001)
		elif st == ChartGenerator.NOTE_HOLDING:
			var lane: int = int(n["lane"])
			var end_t: float = float(n["end_time"])
			var held: bool = GameState.auto_play_mode or (not _lane_key_sets[lane].is_empty())

			if _song_time >= end_t - 0.055:
				n["state"] = ChartGenerator.NOTE_HIT
				n["hold_finished"] = true
				_cnt_hold_ok += 1
				_score += 400 * _get_multiplier()
				_groove = clampf(_groove + 1.8, 0.0, 100.0)
				SfxPlayer.play_hold_ok()
				_highway.trigger_lane_tag(lane, "HOLD OK!", UiThemeFactory.ACCENT_LIME)
				_highway.trigger_hold_spark(lane)
				continue

			if held:
				n["hold_grace"] = HOLD_GRACE_SEC
				var acc_t: float = float(n["hold_tick_accum"]) + delta
				if acc_t >= HOLD_TICK_INTERVAL:
					acc_t -= HOLD_TICK_INTERVAL
					_score += 25 * _get_multiplier()
					_groove = clampf(_groove + 0.25, 0.0, 100.0)
					_highway.trigger_hold_spark(lane)
				n["hold_tick_accum"] = acc_t
			else:
				var gr: float = float(n["hold_grace"]) - delta
				n["hold_grace"] = gr
				if gr <= 0.0:
					n["state"] = ChartGenerator.NOTE_MISSED
					_cnt_hold_ng += 1
					_groove = clampf(_groove - 2.8, 1.0 if GameState.no_fail_mode else 0.0, 100.0)
					_highway.trigger_lane_tag(lane, "DROP", UiThemeFactory.ACCENT_CORAL)
					if not GameState.no_fail_mode and _groove <= 0.0:
						_finish_stage(false)
						return


func _register_miss(lane: int, is_hold_head: bool) -> void:
	_cnt_miss += 1
	if is_hold_head:
		_cnt_hold_ng += 1
	_acc_judged_count += 1
	_combo = 0
	_was_fever = false
	_groove = clampf(_groove - 7.5, 1.0 if GameState.no_fail_mode else 0.0, 100.0)
	SfxPlayer.play_miss()
	_highway.trigger_miss_fx(lane)
	if not GameState.no_fail_mode and _groove <= 0.0:
		_finish_stage(false)


func _all_notes_resolved() -> bool:
	for n in _notes:
		var st: int = int(n["state"])
		if st == ChartGenerator.NOTE_PENDING or st == ChartGenerator.NOTE_HOLDING:
			return false
	return true


func _pause_game() -> void:
	_phase = StagePhase.PAUSED
	if _music_player.playing:
		_music_paused_pos = _music_player.get_playback_position()
		_music_player.stop()
	else:
		_music_paused_pos = maxf(0.0, _song_time)
	for i in range(4):
		_lane_key_sets[i].clear()
		_highway.set_lane_pressed(i, false)
	_refresh_modifier_buttons()
	_pause_overlay.visible = true


func _begin_resume_countdown() -> void:
	_pause_overlay.visible = false
	_phase = StagePhase.RESUMING
	_resume_timer = 1.26
	_last_resume_int = 4


func _finish_stage(cleared: bool) -> void:
	if _phase == StagePhase.RESULTS:
		return
	_phase = StagePhase.RESULTS
	_music_player.stop()
	for i in range(4):
		_lane_key_sets[i].clear()
		_highway.set_lane_pressed(i, false)

	var acc: float = _get_accuracy_pct()
	var full_combo: bool = cleared and _cnt_miss == 0 and _notes.size() > 0
	var all_marv: bool = full_combo and _cnt_perf == 0 and _cnt_great == 0 and _cnt_good == 0
	var rank: String = GameState.compute_rank(acc, full_combo, _cnt_miss) if cleared else "F"
	var new_best: bool = GameState.record_stage_result(
		_level_idx,
		cleared,
		_score,
		acc,
		_max_combo,
		rank,
		full_combo,
		_used_autoplay
	)

	if cleared:
		SfxPlayer.play_stage_clear(full_combo)
	else:
		SfxPlayer.play_stage_fail()

	_results_thumb.texture = GameState.get_effective_background(_level_idx)
	_results_stage_lbl.text = "LV %02d — %s" % [_level_idx + 1, GameState.get_effective_title(_level_idx)]
	_results_grade_lbl.text = rank
	_results_grade_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CORAL if not cleared else UiThemeFactory.get_rank_color(rank))

	if not cleared:
		_results_banner_lbl.text = "STAGE FAILED  •  GROOVE DEPLETED"
		_results_banner_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_CORAL)
	elif _used_autoplay:
		_results_banner_lbl.text = "AUTO-PLAY SHOWCASE COMPLETE (SCORE NOT SAVED)"
		_results_banner_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	elif all_marv:
		_results_banner_lbl.text = "★★★  ALL MARVELOUS! PERFECT STAGE!  ★★★"
		_results_banner_lbl.add_theme_color_override("font_color", Color("#FFF4B2"))
	elif full_combo:
		_results_banner_lbl.text = "★  STAGE CLEARED  •  FULL COMBO!%s  ★" % ("  •  NEW BEST!" if new_best else "")
		_results_banner_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	elif new_best:
		_results_banner_lbl.text = "STAGE CLEARED  •  ★ NEW BEST SCORE! ★"
		_results_banner_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_LIME)
	else:
		_results_banner_lbl.text = "STAGE CLEARED!%s" % ("  (NO-FAIL)" if GameState.no_fail_mode else "")
		_results_banner_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_LIME)

	var avg_ms: int = int(round((_offset_sum_sec / float(maxi(1, _offset_hit_count))) * 1000.0))
	var lean: String = "ON BEAT" if abs(avg_ms) <= 6 else ("FAST" if avg_ms < 0 else "SLOW")
	_results_offset_lbl.text = "%.0f BPM  •  %s  •  %.2g× Speed  •  Avg Offset: %+dms (%s)" % [
		_bpm,
		GameState.get_difficulty_mode_label(),
		GameState.speed_multiplier,
		avg_ms,
		lean,
	]

	_results_score_lbl.text = UiThemeFactory.format_score(_score)
	_results_acc_lbl.text = "%.2f%%" % acc
	_results_combo_lbl.text = "%d" % _max_combo

	(_results_counts[&"marv"] as Label).text = str(_cnt_marv)
	(_results_counts[&"perf"] as Label).text = str(_cnt_perf)
	(_results_counts[&"great"] as Label).text = str(_cnt_great)
	(_results_counts[&"good"] as Label).text = str(_cnt_good)
	(_results_counts[&"hold"] as Label).text = str(_cnt_hold_ok)
	(_results_counts[&"miss"] as Label).text = str(_cnt_miss)

	var has_next: bool = _level_idx < GameState.get_level_count() - 1
	_results_next_btn.visible = has_next and (cleared or GameState.is_level_unlocked(_level_idx + 1))
	if has_next:
		_results_next_btn.text = "NEXT: LV %02d →" % (_level_idx + 2)

	_results_overlay.visible = true
