extends Control
## Main Gameplay Controller for Excel Spreadsheet Champion.
## Orchestrates Hold-SPACE Pro-Gamer Mode vs Release-SPACE Excel Work Mode,
## ultra-responsive A-Z typing (with auto-skipped word spaces), random Boss Patrol AI
## with footsteps, fake-outs & Excel inspection quotas, Tournament Match Ladder,
## HUD telemetry, Pause, Match Victory, and HR Pink Slip overlays.

enum RunPhase {
	READY,
	PLAYING,
	PAUSED,
	MATCH_VICTORY,
	GAME_OVER,
}

var _phase: RunPhase = RunPhase.READY
var _arena: OfficeArena
var _upgrades_modal: UpgradesModal
var _settings_modal: SettingsModal

# Slim Top HUD widgets
var _hud_match_lbl: Label
var _hud_score_lbl: Label
var _hud_cash_lbl: Label
var _hud_wpm_lbl: Label
var _hud_susp_bar: ProgressBar
var _hud_susp_lbl: Label
var _hud_clock_lbl: Label
var _hud_combo_lbl: Label

# Modal / Overlay Panels (Match Victory, Pause, Game Over)
var _overlay_dim: ColorRect
var _overlay_panel: PanelContainer
var _overlay_title: Label
var _overlay_sub: Label
var _overlay_stats_lbl: Label
var _overlay_primary_btn: Button
var _overlay_secondary_btn: Button
var _overlay_tertiary_btn: Button

# Core Run Telemetry
var _match_num: int = 1
var _match_cfg: Dictionary = {}
var _run_score: int = 0
var _run_cash_earned: int = 0
var _matches_won: int = 0
var _insults_sent: int = 0
var _excel_completed: int = 0
var _bosses_fooled: int = 0
var _clutch_switches: int = 0
var _correct_keys: int = 0
var _typo_keys: int = 0
var _peak_wpm: int = 0
var _peak_combo: int = 0
var _recent_key_times: Array[float] = []
var _run_elapsed: float = 0.0

# Active Match State
var _is_gamer_mode: bool = false
var _enemy_morale: float = 100.0
var _enemy_morale_max: float = 100.0
var _match_time_left: float = 78.0
var _suspicion: float = 0.0
var _combo: int = 0
var _combo_mult: float = 1.0
var _typo_shields: int = 0

# Typing Prompt State (persisted independently per mode so Boss interrupts never erase your insult!)
var _gamer_prompt: String = ""
var _gamer_cursor: int = 0
var _excel_task: Dictionary = {}
var _excel_prompt: String = ""
var _excel_cursor: int = 0

# Boss Patrol AI State
var _boss_state: String = "away"
var _boss_mood: String = "neutral"
var _boss_approach: float = 0.0
var _boss_side: float = -1.0
var _boss_wait_timer: float = 6.0
var _boss_approach_dur: float = 1.9
var _boss_is_fakeout: bool = false
var _last_was_fakeout: bool = false
var _boss_footstep_accum: float = 0.0
var _boss_grace_timer: float = 0.0
var _boss_idle_timer: float = 0.0
var _boss_max_stay_timer: float = 12.0
var _boss_quota_done: int = 0
var _boss_quota_need: int = 2
var _caught_this_burst: bool = false
var _caught_bark_cd: float = 0.0
var _was_gaming_on_arrival: bool = false
var _recent_release_timer: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_start_new_run()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _is_gamer_mode:
			_set_gamer_mode(false, true)


# ===========================================================================
# UI Construction (Slim Top HUD + Full-Canvas Arena + Clean Overlays)
# ===========================================================================

func _build_ui() -> void:
	_arena = OfficeArena.new()
	_arena.demo_mode = false
	_arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_arena)

	# 1) Slim Top HUD Bar (42px height — never overlaps Hallway or Monitor)
	var top_bar_bg := PanelContainer.new()
	top_bar_bg.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar_bg.custom_minimum_size = Vector2(0.0, 42.0)
	top_bar_bg.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(Color(0.06, 0.08, 0.12, 0.94), UiThemeFactory.BORDER_SUBTLE, 0, 1, 6, 14, 5)
	)
	add_child(top_bar_bg)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	top_bar_bg.add_child(hbox)

	# Match Badge
	_hud_match_lbl = Label.new()
	_hud_match_lbl.text = "MATCH 1 • QUALIFIER"
	_hud_match_lbl.add_theme_font_size_override("font_size", 13)
	_hud_match_lbl.add_theme_color_override("font_color", UiThemeFactory.GAMER_CYAN)
	hbox.add_child(_hud_match_lbl)

	# Score
	_hud_score_lbl = Label.new()
	_hud_score_lbl.text = "SCORE 0"
	_hud_score_lbl.add_theme_font_size_override("font_size", 13)
	_hud_score_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	hbox.add_child(_hud_score_lbl)

	# Cash
	_hud_cash_lbl = Label.new()
	_hud_cash_lbl.text = "$0"
	_hud_cash_lbl.add_theme_font_size_override("font_size", 13)
	_hud_cash_lbl.add_theme_color_override("font_color", UiThemeFactory.EXCEL_MINT)
	hbox.add_child(_hud_cash_lbl)

	# WPM & Combo
	_hud_wpm_lbl = Label.new()
	_hud_wpm_lbl.text = "0 WPM"
	_hud_wpm_lbl.add_theme_font_size_override("font_size", 12)
	_hud_wpm_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	hbox.add_child(_hud_wpm_lbl)

	_hud_combo_lbl = Label.new()
	_hud_combo_lbl.text = "x1.00"
	_hud_combo_lbl.add_theme_font_size_override("font_size", 13)
	_hud_combo_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	hbox.add_child(_hud_combo_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	# Boss Suspicion Bar
	var susp_box := HBoxContainer.new()
	susp_box.add_theme_constant_override("separation", 7)
	hbox.add_child(susp_box)

	_hud_susp_lbl = Label.new()
	_hud_susp_lbl.text = "BOSS SUSPICION 0%"
	_hud_susp_lbl.add_theme_font_size_override("font_size", 11)
	_hud_susp_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	susp_box.add_child(_hud_susp_lbl)

	_hud_susp_bar = ProgressBar.new()
	_hud_susp_bar.custom_minimum_size = Vector2(142.0, 12.0)
	_hud_susp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_hud_susp_bar.max_value = 100.0
	UiThemeFactory.style_progress_bar(_hud_susp_bar, UiThemeFactory.EXCEL_MINT)
	susp_box.add_child(_hud_susp_bar)

	# Match Timer
	_hud_clock_lbl = Label.new()
	_hud_clock_lbl.text = "01:18"
	_hud_clock_lbl.custom_minimum_size = Vector2(68.0, 0.0)
	_hud_clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud_clock_lbl.add_theme_font_size_override("font_size", 15)
	_hud_clock_lbl.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	hbox.add_child(_hud_clock_lbl)

	# Pause / Settings / Menu Buttons (ALL FOCUS_NONE so SPACE never clicks them!)
	var pause_btn := Button.new()
	pause_btn.text = "PAUSE [ESC]"
	pause_btn.focus_mode = Control.FOCUS_NONE
	UiThemeFactory.style_secondary_button(pause_btn, 7, 10, 4, 11, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_CARD)
	pause_btn.pressed.connect(func() -> void:
		SfxPlayer.play_ui_click()
		_toggle_pause()
	)
	hbox.add_child(pause_btn)

	# 2) Reusable Center Overlay (Pause / Match Victory / HR Pink Slip)
	_overlay_dim = ColorRect.new()
	_overlay_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_dim.color = Color(0.03, 0.04, 0.07, 0.78)
	_overlay_dim.visible = false
	add_child(_overlay_dim)

	var ov_center := CenterContainer.new()
	ov_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_dim.add_child(ov_center)

	_overlay_panel = PanelContainer.new()
	_overlay_panel.custom_minimum_size = Vector2(540.0, 0.0)
	_overlay_panel.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_PANEL, UiThemeFactory.BORDER_STRONG, 16, 2, 24, 28, 24)
	)
	ov_center.add_child(_overlay_panel)

	var ov_vb := VBoxContainer.new()
	ov_vb.add_theme_constant_override("separation", 12)
	_overlay_panel.add_child(ov_vb)

	_overlay_title = Label.new()
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.add_theme_font_size_override("font_size", 26)
	_overlay_title.add_theme_color_override("font_color", UiThemeFactory.ACCENT_GOLD)
	ov_vb.add_child(_overlay_title)

	_overlay_sub = Label.new()
	_overlay_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_sub.add_theme_font_size_override("font_size", 14)
	_overlay_sub.add_theme_color_override("font_color", UiThemeFactory.TEXT_SECONDARY)
	ov_vb.add_child(_overlay_sub)

	var stats_box := PanelContainer.new()
	stats_box.add_theme_stylebox_override(
		"panel",
		UiThemeFactory.make_panel(UiThemeFactory.BG_DARK, UiThemeFactory.BORDER_SUBTLE, 11, 1, 0, 16, 12)
	)
	ov_vb.add_child(stats_box)

	_overlay_stats_lbl = Label.new()
	_overlay_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_stats_lbl.add_theme_font_size_override("font_size", 13)
	_overlay_stats_lbl.add_theme_color_override("font_color", UiThemeFactory.TEXT_PRIMARY)
	stats_box.add_child(_overlay_stats_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	ov_vb.add_child(btn_row)

	_overlay_primary_btn = Button.new()
	_overlay_primary_btn.custom_minimum_size = Vector2(180.0, 42.0)
	_overlay_primary_btn.focus_mode = Control.FOCUS_NONE
	_overlay_primary_btn.pressed.connect(_on_overlay_primary)
	btn_row.add_child(_overlay_primary_btn)

	_overlay_secondary_btn = Button.new()
	_overlay_secondary_btn.custom_minimum_size = Vector2(150.0, 42.0)
	_overlay_secondary_btn.focus_mode = Control.FOCUS_NONE
	_overlay_secondary_btn.pressed.connect(_on_overlay_secondary)
	btn_row.add_child(_overlay_secondary_btn)

	_overlay_tertiary_btn = Button.new()
	_overlay_tertiary_btn.custom_minimum_size = Vector2(120.0, 42.0)
	_overlay_tertiary_btn.focus_mode = Control.FOCUS_NONE
	_overlay_tertiary_btn.pressed.connect(_on_overlay_tertiary)
	btn_row.add_child(_overlay_tertiary_btn)

	# 3) Modals (Upgrades + Settings)
	_upgrades_modal = UpgradesModal.new()
	_upgrades_modal.closed.connect(_refresh_hud)
	add_child(_upgrades_modal)

	_settings_modal = SettingsModal.new()
	_settings_modal.closed.connect(_refresh_hud)
	add_child(_settings_modal)


# ===========================================================================
# Run & Match Lifecycle
# ===========================================================================

func _start_new_run() -> void:
	_match_num = 1
	_run_score = 0
	_run_cash_earned = 0
	_matches_won = 0
	_insults_sent = 0
	_excel_completed = 0
	_bosses_fooled = 0
	_clutch_switches = 0
	_correct_keys = 0
	_typo_keys = 0
	_peak_wpm = 0
	_peak_combo = 0
	_recent_key_times.clear()
	_run_elapsed = 0.0
	_suspicion = 0.0
	_combo = 0
	_combo_mult = 1.0
	_last_was_fakeout = false

	_setup_match(_match_num, true)


func _setup_match(match_idx: int, wait_for_first_key: bool) -> void:
	_match_num = match_idx
	_match_cfg = PromptBank.get_match_config(match_idx)
	_enemy_morale_max = float(_match_cfg["enemy_morale"])
	_enemy_morale = _enemy_morale_max
	_match_time_left = float(_match_cfg["time_sec"]) + GameState.get_match_time_bonus_sec()
	_typo_shields = GameState.get_typo_shields_per_match()
	_boss_quota_need = int(_match_cfg["boss_quota"])
	_boss_quota_done = 0

	# Reset boss safely away down the hall
	_boss_state = "away"
	_boss_mood = "neutral"
	_boss_approach = 0.0
	_boss_is_fakeout = false
	_caught_this_burst = false
	_was_gaming_on_arrival = false
	_recent_release_timer = 0.0
	_schedule_next_boss_visit(1.05)

	# Fresh prompts
	_gamer_prompt = PromptBank.pick_insult(_match_num, GameState.difficulty, _gamer_prompt)
	_gamer_cursor = PromptBank.advance_past_non_typable(_gamer_prompt, 0)
	_roll_next_excel_task()

	_is_gamer_mode = false
	_overlay_dim.visible = false
	_phase = RunPhase.READY if wait_for_first_key else RunPhase.PLAYING

	_arena.reset_match_visuals(
		"MATCH %d: %s" % [_match_num, str(_match_cfg["stage"])],
		str(_match_cfg["enemy_team"]),
		str(_match_cfg["viewers"]),
		_enemy_morale_max
	)
	_arena.shift_started = (not wait_for_first_key)
	_arena.is_gamer_mode = false
	_arena.boss_speech = ""
	_arena.boss_speech_timer = 0.0
	_sync_arena_state()
	_refresh_hud()


func _roll_next_excel_task() -> void:
	_excel_task = PromptBank.pick_excel_task(_match_num, GameState.difficulty, _excel_prompt)
	_excel_prompt = str(_excel_task["prompt"])
	_excel_cursor = PromptBank.advance_past_non_typable(_excel_prompt, 0)
	_arena.excel_formula = str(_excel_task["formula"])


func _schedule_next_boss_visit(scale_mult: float = 1.0) -> void:
	var diff: Dictionary = GameState.get_difficulty_data()
	var match_accel: float = maxf(0.68, 1.0 - float(_match_num - 1) * 0.065)
	var lo: float = float(diff["boss_min_wait"]) * match_accel * scale_mult
	var hi: float = float(diff["boss_max_wait"]) * match_accel * scale_mult
	_boss_wait_timer = randf_range(maxf(2.4, lo), maxf(4.6, hi))


func _begin_shift_if_ready() -> void:
	if _phase == RunPhase.READY:
		_phase = RunPhase.PLAYING
		_arena.shift_started = true


# ===========================================================================
# Keyboard Input Engine (Hold SPACE + Simultaneous A-Z Typing)
# ===========================================================================

func _input(event: InputEvent) -> void:
	if _upgrades_modal.visible or _settings_modal.visible:
		return

	if not (event is InputEventKey):
		return
	var k := event as InputEventKey

	# Ignore OS system shortcuts (Cmd+Q, Ctrl+C, Alt+Tab, etc.)
	if k.ctrl_pressed or k.alt_pressed or k.meta_pressed:
		return

	# Handle overlay keyboard shortcuts cleanly
	if _phase == RunPhase.PAUSED or _phase == RunPhase.MATCH_VICTORY or _phase == RunPhase.GAME_OVER:
		if k.pressed and not k.echo:
			if k.keycode == KEY_ESCAPE and _phase == RunPhase.PAUSED:
				SfxPlayer.play_ui_click()
				_toggle_pause()
				get_viewport().set_input_as_handled()
			elif k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
				_on_overlay_primary()
				get_viewport().set_input_as_handled()
			elif k.keycode == KEY_U and (_phase == RunPhase.MATCH_VICTORY or _phase == RunPhase.GAME_OVER):
				_on_overlay_secondary()
				get_viewport().set_input_as_handled()
		return

	# ESC pauses live gameplay
	if k.pressed and not k.echo and k.keycode == KEY_ESCAPE:
		SfxPlayer.play_ui_click()
		_toggle_pause()
		get_viewport().set_input_as_handled()
		return

	# SPACEBAR CONTROLS PRO GAMER MODE <-> EXCEL WORK MODE!
	if k.keycode == KEY_SPACE or k.physical_keycode == KEY_SPACE:
		get_viewport().set_input_as_handled()
		if k.echo:
			return
		if GameState.toggle_space_mode:
			if k.pressed:
				_begin_shift_if_ready()
				_set_gamer_mode(not _is_gamer_mode)
		else:
			if k.pressed:
				_begin_shift_if_ready()
				_set_gamer_mode(true)
			else:
				_set_gamer_mode(false)
		return

	# TYPING LETTERS (works simultaneously while holding SPACE or with SPACE released!)
	if k.pressed and not k.echo:
		var ch: String = _extract_typable_char(k)
		if not ch.is_empty():
			get_viewport().set_input_as_handled()
			_begin_shift_if_ready()
			_handle_typed_char(ch)


func _extract_typable_char(k: InputEventKey) -> String:
	# Prefer physical/logical letter keycodes first so macOS/Windows Space+Key holds NEVER drop letters!
	if k.keycode >= KEY_A and k.keycode <= KEY_Z:
		return char(65 + (k.keycode - KEY_A))
	if k.keycode >= KEY_0 and k.keycode <= KEY_9:
		return char(48 + (k.keycode - KEY_0))
	if k.unicode >= 48 and k.unicode <= 122:
		var s: String = char(k.unicode).to_upper()
		if PromptBank.is_typable_char(s):
			return s
	return ""


func _set_gamer_mode(enabled: bool, silent: bool = false) -> void:
	if _is_gamer_mode == enabled:
		return
	_is_gamer_mode = enabled
	_arena.trigger_mode_switch(enabled)

	if not silent:
		if enabled:
			SfxPlayer.play_space_down()
		else:
			SfxPlayer.play_space_up()

	if not enabled:
		# Track recent release for Clutch Alt-Tab detection!
		if _boss_state == "approaching" and _boss_approach >= 0.62:
			_recent_release_timer = 0.90
		elif _boss_state == "inspecting" and _was_gaming_on_arrival and _boss_grace_timer > 0.0:
			_was_gaming_on_arrival = false
			_award_clutch_bonus()
	else:
		# Comedy Trap: snapping back to Gamer Mode while Boss is STILL turning away!
		if _boss_state == "departing" and _boss_approach > 0.42:
			_boss_state = "inspecting"
			_boss_approach = 1.0
			_boss_grace_timer = 0.0
			_caught_this_burst = false
			_boss_quota_done = 0
			_boss_quota_need = maxi(2, _boss_quota_need)
			_boss_max_stay_timer = 11.0
			_set_boss_speech("WAIT — WHAT WAS THAT NEON FLASH?!", 2.6)


func _handle_typed_char(ch: String) -> void:
	var prompt: String = _gamer_prompt if _is_gamer_mode else _excel_prompt
	var cursor: int = _gamer_cursor if _is_gamer_mode else _excel_cursor
	cursor = PromptBank.advance_past_non_typable(prompt, cursor)
	if cursor >= prompt.length():
		return

	var expected: String = prompt.substr(cursor, 1).to_upper()
	if ch == expected:
		_correct_keys += 1
		_recent_key_times.append(_run_elapsed)
		_arena.trigger_keystroke(ch, _is_gamer_mode)

		var next_cur: int = PromptBank.advance_past_non_typable(prompt, cursor + 1)
		if _is_gamer_mode:
			_gamer_cursor = next_cur
			SfxPlayer.play_key_gamer(_combo)
			var letter_pts: int = int(round(12.0 * _combo_mult * GameState.get_roast_damage_mult()))
			_run_score += letter_pts
			if _gamer_cursor >= _gamer_prompt.length():
				_complete_insult()
		else:
			_excel_cursor = next_cur
			_boss_idle_timer = 0.0
			SfxPlayer.play_key_excel()
			_run_score += int(round(8.0 * _combo_mult))
			if _excel_cursor >= _excel_prompt.length():
				_complete_excel_entry()
	else:
		# Typo!
		_typo_keys += 1
		SfxPlayer.play_typo()
		_arena.trigger_typo()
		if _is_gamer_mode:
			if _typo_shields > 0:
				_typo_shields -= 1
			else:
				_combo = maxi(0, _combo - 2)
				_recalc_combo_mult()


func _complete_insult() -> void:
	var diff: Dictionary = GameState.get_difficulty_data()
	_insults_sent += 1
	_combo += 1
	_peak_combo = maxi(_peak_combo, _combo)
	_recalc_combo_mult()

	var char_cnt: int = PromptBank.count_typable_chars(_gamer_prompt)
	var base_dmg: float = 11.5 + float(char_cnt) * 0.85
	var damage: float = base_dmg * (0.85 + 0.15 * _combo_mult) * GameState.get_roast_damage_mult()
	_enemy_morale = maxf(0.0, _enemy_morale - damage)

	var score_gain: int = int(round((140.0 + float(char_cnt) * 14.0) * _combo_mult * float(diff["score_mult"])))
	var cash_gain: int = int(round((14.0 + float(char_cnt) * 0.75) * float(diff["score_mult"])))
	_run_score += score_gain
	_run_cash_earned += cash_gain
	GameState.add_cash(cash_gain)

	SfxPlayer.play_insult_complete(_combo)
	_arena.trigger_insult_landed(_gamer_prompt, damage, PromptBank.pick_enemy_reply())

	if _enemy_morale <= 0.01:
		_trigger_match_victory()
		return

	_gamer_prompt = PromptBank.pick_insult(_match_num, GameState.difficulty, _gamer_prompt)
	_gamer_cursor = PromptBank.advance_past_non_typable(_gamer_prompt, 0)


func _complete_excel_entry() -> void:
	var diff: Dictionary = GameState.get_difficulty_data()
	_excel_completed += 1
	_boss_idle_timer = 0.0

	var watching: bool = (_boss_state == "inspecting")
	var base_cash: float = 34.0 if watching else 14.0
	var cash_gain: int = int(round(base_cash * GameState.get_excel_bonus_mult() * float(diff["score_mult"])))
	var score_gain: int = int(round((160.0 if watching else 65.0) * _combo_mult * float(diff["score_mult"])))
	_run_score += score_gain
	_run_cash_earned += cash_gain
	GameState.add_cash(cash_gain)

	var relief: float = GameState.get_excel_relief_amount() if watching else 4.0
	_suspicion = maxf(0.0, _suspicion - relief)

	_arena.trigger_excel_completed(_excel_task, cash_gain, watching)

	if watching:
		_boss_quota_done += 1
		SfxPlayer.play_excel_complete(_boss_quota_done)
		if _boss_quota_done >= _boss_quota_need:
			_bosses_fooled += 1
			_combo += 1
			_peak_combo = maxi(_peak_combo, _combo)
			_recalc_combo_mult()
			var sat_cash: int = int(round(55.0 * GameState.get_excel_bonus_mult() * float(diff["score_mult"])))
			_run_cash_earned += sat_cash
			_run_score += int(round(320.0 * _combo_mult))
			GameState.add_cash(sat_cash)
			SfxPlayer.play_boss_satisfied()
			_arena.trigger_boss_satisfied_fx(sat_cash)
			_boss_mood = "satisfied"
			_set_boss_speech(PromptBank.pick_quip(PromptBank.BOSS_SATISFIED_QUIPS), 2.4)
			_boss_state = "departing"
		else:
			_boss_mood = "impressed"
			_set_boss_speech(PromptBank.pick_quip(PromptBank.BOSS_IMPRESSED_QUIPS), 1.8)
	else:
		SfxPlayer.play_excel_complete(1)

	_roll_next_excel_task()


func _award_clutch_bonus() -> void:
	var diff: Dictionary = GameState.get_difficulty_data()
	_clutch_switches += 1
	_combo += 1
	_peak_combo = maxi(_peak_combo, _combo)
	_recalc_combo_mult()
	var bonus_cash: int = int(round(30.0 * GameState.get_clutch_bonus_mult() * float(diff["score_mult"])))
	_run_cash_earned += bonus_cash
	_run_score += int(round(200.0 * _combo_mult))
	GameState.add_cash(bonus_cash)
	SfxPlayer.play_clutch()
	_arena.trigger_clutch_fx(bonus_cash)


func _recalc_combo_mult() -> void:
	var cap: float = GameState.get_max_combo_mult()
	_combo_mult = minf(cap, 1.0 + float(_combo) * 0.25)


# ===========================================================================
# Frame Update: Boss Patrol AI, Match Clock, WPM & Sync
# ===========================================================================

func _process(delta: float) -> void:
	if _phase != RunPhase.PLAYING:
		_sync_arena_state()
		return

	# Ground-truth Spacebar release safety sync (prevents stuck Spacebar on focus quirks)
	if not GameState.toggle_space_mode and _is_gamer_mode and not Input.is_physical_key_pressed(KEY_SPACE):
		_set_gamer_mode(false)

	_run_elapsed += delta
	if _recent_release_timer > 0.0:
		_recent_release_timer = maxf(0.0, _recent_release_timer - delta)

	# Update rolling 12-second WPM window
	while not _recent_key_times.is_empty() and (_run_elapsed - _recent_key_times[0]) > 12.0:
		_recent_key_times.pop_front()
	var wpm_window: float = clampf(_run_elapsed, 2.5, 12.0)
	var live_wpm: int = int(round((float(_recent_key_times.size()) / 5.0) / (wpm_window / 60.0)))
	_peak_wpm = maxi(_peak_wpm, live_wpm)
	_arena.live_wpm = live_wpm

	# Match Timer (unless Chill Endless Clock is enabled in Settings)
	if not GameState.endless_no_clock:
		_match_time_left = maxf(0.0, _match_time_left - delta)
		if _match_time_left <= 0.0:
			_trigger_game_over("TIME EXPIRED — ENEMY TEAM WON THE MATCH!", "You hid in Excel too long and got relegated to Unpaid Intern.")
			return

	# Subtle passive suspicion cooldown while Boss is away and you're working in Excel
	if _boss_state == "away" and not _is_gamer_mode:
		_suspicion = maxf(0.0, _suspicion - delta * 1.6)

	# Boss Patrol AI
	_update_boss(delta)

	# Check HR Firing Condition
	if _suspicion >= 100.0:
		_suspicion = 100.0
		_trigger_game_over("FIRED BY HR — CAUGHT GAMING ON COMPANY TIME!", "Mr. Henderson confiscated your RGB keyboard and revoked your spreadsheet privileges.")
		return

	_sync_arena_state()
	_refresh_hud()


func _update_boss(delta: float) -> void:
	var diff: Dictionary = GameState.get_difficulty_data()
	var susp_scale: float = float(diff["suspicion_mult"]) * GameState.get_suspicion_resistance_mult()

	match _boss_state:
		"away":
			_boss_approach = 0.0
			_boss_mood = "neutral"
			_boss_wait_timer -= delta
			if _boss_wait_timer <= 0.0:
				_boss_state = "approaching"
				_boss_mood = "curious"
				_boss_side = -1.0 if randf() < 0.5 else 1.0
				_boss_approach = 0.0
				_boss_footstep_accum = 0.25
				var match_speedup: float = maxf(0.74, 1.0 - float(_match_num - 1) * 0.05)
				_boss_approach_dur = maxf(1.15, float(diff["approach_sec"]) * match_speedup + GameState.get_boss_warning_bonus_sec())
				var can_fakeout: bool = (_match_num >= 2 or GameState.difficulty >= 1) and not _last_was_fakeout
				_boss_is_fakeout = can_fakeout and (randf() < float(diff["fakeout_chance"]))
				_last_was_fakeout = _boss_is_fakeout
				_set_boss_speech(PromptBank.pick_quip(PromptBank.BOSS_APPROACH_QUIPS), _boss_approach_dur)

		"approaching":
			_boss_approach = minf(1.0, _boss_approach + delta / maxf(0.5, _boss_approach_dur))
			_boss_footstep_accum += delta
			if _boss_footstep_accum >= 0.34:
				_boss_footstep_accum = 0.0
				SfxPlayer.play_footstep(_boss_approach)

			if _boss_is_fakeout and _boss_approach >= 0.56:
				_boss_state = "fakeout"
				_boss_mood = "fakeout"
				SfxPlayer.play_boss_fakeout()
				_set_boss_speech(PromptBank.pick_quip(PromptBank.BOSS_FAKEOUT_QUIPS), 1.6)
				return

			if _boss_approach >= 1.0:
				_boss_state = "inspecting"
				_boss_quota_done = 0
				_boss_idle_timer = 0.0
				_boss_max_stay_timer = 9.5 + float(_boss_quota_need) * 2.4
				_caught_this_burst = false
				_caught_bark_cd = 0.0
				_boss_grace_timer = GameState.get_alt_tab_grace_sec()
				_was_gaming_on_arrival = _is_gamer_mode
				SfxPlayer.play_boss_arrive()

				if not _is_gamer_mode:
					_boss_mood = "watching"
					_set_boss_speech(PromptBank.pick_quip(PromptBank.BOSS_WATCH_QUIPS), 2.4)
					if _recent_release_timer > 0.0:
						_recent_release_timer = 0.0
						_award_clutch_bonus()

		"fakeout":
			_boss_approach = maxf(0.0, _boss_approach - delta * 1.15)
			if _boss_approach <= 0.0:
				_boss_state = "away"
				_boss_mood = "neutral"
				_schedule_next_boss_visit(0.72)

		"inspecting":
			_boss_approach = 1.0
			if _is_gamer_mode:
				if _boss_grace_timer > 0.0:
					_boss_grace_timer -= delta
				else:
					_boss_mood = "caught"
					if not _caught_this_burst:
						_caught_this_burst = true
						_suspicion += 18.0 * susp_scale
						_combo = 0
						_recalc_combo_mult()
						SfxPlayer.play_boss_caught()
						_arena.trigger_boss_caught_fx()
						_set_boss_speech(PromptBank.pick_quip(PromptBank.BOSS_CAUGHT_QUIPS), 2.4)
						_caught_bark_cd = 0.95
					else:
						_suspicion += 32.0 * susp_scale * delta
						_caught_bark_cd -= delta
						if _caught_bark_cd <= 0.0:
							_caught_bark_cd = 0.85
							SfxPlayer.play_boss_caught()
							_arena.trigger_boss_caught_fx()
			else:
				_caught_this_burst = false
				_boss_idle_timer += delta
				_boss_max_stay_timer -= delta

				if _boss_idle_timer >= 2.1:
					_boss_mood = "impatient"
					_suspicion += 9.5 * susp_scale * delta
					if _arena.boss_speech_timer <= 0.1:
						_set_boss_speech(PromptBank.pick_quip(PromptBank.BOSS_IDLE_QUIPS), 1.8)
				elif _boss_quota_done > 0:
					_boss_mood = "impressed"
				else:
					_boss_mood = "watching"

				if _boss_max_stay_timer <= 0.0:
					_boss_mood = "neutral"
					_set_boss_speech("Finish those cells before lunch...", 1.8)
					_boss_state = "departing"

		"departing":
			_boss_approach = maxf(0.0, _boss_approach - delta * 0.95)
			_boss_footstep_accum += delta
			if _boss_footstep_accum >= 0.42:
				_boss_footstep_accum = 0.0
				SfxPlayer.play_footstep(_boss_approach * 0.65)
			if _boss_approach <= 0.0:
				_boss_state = "away"
				_boss_mood = "neutral"
				_schedule_next_boss_visit(1.0)


func _set_boss_speech(text: String, dur: float) -> void:
	_arena.boss_speech = text
	_arena.boss_speech_timer = dur


func _sync_arena_state() -> void:
	_arena.is_gamer_mode = _is_gamer_mode
	_arena.enemy_morale = _enemy_morale
	_arena.enemy_morale_max = _enemy_morale_max
	_arena.suspicion = _suspicion
	_arena.combo_count = _combo
	_arena.combo_mult = _combo_mult
	_arena.typo_shields_left = _typo_shields

	_arena.gamer_prompt = _gamer_prompt
	_arena.gamer_cursor = _gamer_cursor
	_arena.excel_prompt = _excel_prompt
	_arena.excel_cursor = _excel_cursor

	_arena.boss_state = _boss_state
	_arena.boss_mood = _boss_mood
	_arena.boss_approach = _boss_approach
	_arena.boss_side = _boss_side
	_arena.boss_quota_done = _boss_quota_done
	_arena.boss_quota_need = _boss_quota_need


func _refresh_hud() -> void:
	_hud_match_lbl.text = "MATCH %d • %s" % [_match_num, str(_match_cfg.get("stage", "QUALIFIER"))]
	_hud_score_lbl.text = "SCORE %s" % NumberFormatter.exact(float(_run_score))
	_hud_cash_lbl.text = NumberFormatter.cash(float(GameState.cash))
	_hud_wpm_lbl.text = "%d WPM" % _arena.live_wpm
	_hud_combo_lbl.text = "COMBO x%.2f" % _combo_mult

	var susp_int: int = int(round(_suspicion))
	_hud_susp_lbl.text = "SUSPICION %d%%" % susp_int
	_hud_susp_bar.value = _suspicion
	var s_col: Color = UiThemeFactory.EXCEL_MINT if _suspicion < 40.0 else (UiThemeFactory.ACCENT_AMBER if _suspicion < 75.0 else UiThemeFactory.ACCENT_CORAL)
	UiThemeFactory.style_progress_bar(_hud_susp_bar, s_col)
	_hud_susp_lbl.add_theme_color_override("font_color", s_col if _suspicion >= 40.0 else UiThemeFactory.TEXT_SECONDARY)

	if GameState.endless_no_clock:
		_hud_clock_lbl.text = "∞ CHILL"
		_hud_clock_lbl.add_theme_color_override("font_color", UiThemeFactory.EXCEL_MINT)
	else:
		var mins: int = int(_match_time_left) / 60
		var secs: int = int(_match_time_left) % 60
		_hud_clock_lbl.text = "%02d:%02d" % [mins, secs]
		_hud_clock_lbl.add_theme_color_override(
			"font_color",
			UiThemeFactory.ACCENT_CORAL if _match_time_left <= 15.0 else UiThemeFactory.ACCENT_GOLD
		)


# ===========================================================================
# Pause, Match Victory & HR Pink Slip Overlays
# ===========================================================================

func _toggle_pause() -> void:
	if _phase == RunPhase.PLAYING or _phase == RunPhase.READY:
		_set_gamer_mode(false, true)
		_phase = RunPhase.PAUSED
		_show_overlay(
			"SHIFT PAUSED",
			"Take a breather by the water cooler. Mr. Henderson is frozen in time.",
			"Score: %s  •  Cash: %s  •  Peak WPM: %d\nInsults Sent: %d  •  Excel Cells Filed: %d  •  Bosses Fooled: %d" % [
				NumberFormatter.exact(float(_run_score)),
				NumberFormatter.cash(float(GameState.cash)),
				_peak_wpm,
				_insults_sent,
				_excel_completed,
				_bosses_fooled,
			],
			"RESUME [ENTER]", UiThemeFactory.EXCEL_MINT,
			"SETTINGS",
			"MAIN MENU"
		)
	elif _phase == RunPhase.PAUSED:
		_overlay_dim.visible = false
		_phase = RunPhase.PLAYING if _arena.shift_started else RunPhase.READY


func _trigger_match_victory() -> void:
	_set_gamer_mode(false, true)
	_phase = RunPhase.MATCH_VICTORY
	_matches_won += 1

	var diff: Dictionary = GameState.get_difficulty_data()
	var time_bonus: int = int(round(_match_time_left * 18.0 * float(diff["score_mult"]))) if not GameState.endless_no_clock else 450
	var prize: int = int(round(float(_match_cfg["prize_cash"]) * float(diff["score_mult"])))
	_run_score += 800 + time_bonus
	_run_cash_earned += prize
	GameState.add_cash(prize)

	# Reward cleaner job security on match clear!
	_suspicion = maxf(0.0, _suspicion - 18.0)

	var is_grand_finals: bool = (_match_num == 5)
	if is_grand_finals:
		SfxPlayer.play_champion()
	else:
		SfxPlayer.play_match_win()

	# Persist career record right away so progress is never lost
	GameState.best_score = maxi(GameState.best_score, _run_score)
	GameState.best_match_won = maxi(GameState.best_match_won, _matches_won)
	GameState.best_wpm = maxi(GameState.best_wpm, _peak_wpm)
	if is_grand_finals:
		GameState.championships_won += 1
	GameState.save_progress()

	var acc: float = 100.0 * float(_correct_keys) / float(maxi(1, _correct_keys + _typo_keys))
	var title_txt: String = "🏆 EXCEL SPREADSHEET CHAMPION!!" if is_grand_finals else "MATCH %d VICTORY — ENEMY RAGE-QUIT!" % _match_num
	var sub_txt: String = "%s surrendered 5–0! You won the Grand Finals WITHOUT getting fired!" % str(_match_cfg["enemy_team"]) if is_grand_finals else "%s tilted off the server and forfeited! Ready for the next bracket?" % str(_match_cfg["enemy_team"])
	var stats_txt: String = "Prize Money: +%s  •  Time Bonus: +%s pts\nRun Score: %s  •  Accuracy: %.1f%%  •  Peak WPM: %d\nInsults Landed: %d  •  Bosses Fooled: %d  •  Clutch Alt-Tabs: %d" % [
		NumberFormatter.cash(float(prize)),
		NumberFormatter.exact(float(time_bonus)),
		NumberFormatter.exact(float(_run_score)),
		acc,
		_peak_wpm,
		_insults_sent,
		_bosses_fooled,
		_clutch_switches,
	]

	var next_label: String = "DEFEND TITLE [ENTER]" if is_grand_finals else "NEXT MATCH [ENTER]"
	_show_overlay(title_txt, sub_txt, stats_txt, next_label, UiThemeFactory.ACCENT_GOLD if is_grand_finals else UiThemeFactory.GAMER_CYAN, "UPGRADES [U]", "MAIN MENU")
	_refresh_hud()


func _trigger_game_over(title_txt: String, reason_txt: String) -> void:
	_set_gamer_mode(false, true)
	_phase = RunPhase.GAME_OVER
	SfxPlayer.play_fired()

	GameState.record_shift_summary(
		_run_score,
		_matches_won,
		_peak_wpm,
		_peak_combo,
		_insults_sent,
		_excel_completed,
		_bosses_fooled,
		_clutch_switches,
		false
	)

	var acc: float = 100.0 * float(_correct_keys) / float(maxi(1, _correct_keys + _typo_keys))
	var rank: Dictionary = GameState.get_career_rank(_run_score)
	var stats_txt: String = "Shift Rank: %s  •  Final Score: %s\nCash Earned This Shift: +%s  (Bank: %s)\nMatches Won: %d  •  Peak WPM: %d  •  Accuracy: %.1f%%\nInsults Sent: %d  •  Excel Filed: %d  •  Bosses Fooled: %d" % [
		str(rank["title"]),
		NumberFormatter.exact(float(_run_score)),
		NumberFormatter.cash(float(_run_cash_earned)),
		NumberFormatter.cash(float(GameState.cash)),
		_matches_won,
		_peak_wpm,
		acc,
		_insults_sent,
		_excel_completed,
		_bosses_fooled,
	]
	_show_overlay(title_txt, reason_txt, stats_txt, "NEW SHIFT [ENTER]", UiThemeFactory.EXCEL_MINT, "UPGRADES [U]", "MAIN MENU")
	_refresh_hud()


func _show_overlay(
	title_txt: String,
	sub_txt: String,
	stats_txt: String,
	primary_txt: String,
	primary_tint: Color,
	secondary_txt: String,
	tertiary_txt: String
) -> void:
	_overlay_title.text = title_txt
	_overlay_title.add_theme_color_override("font_color", primary_tint)
	_overlay_sub.text = sub_txt
	_overlay_stats_lbl.text = stats_txt

	_overlay_primary_btn.text = primary_txt
	UiThemeFactory.style_primary_button(_overlay_primary_btn, 10, 18, 9, 14, primary_tint, primary_tint.get_luminance() > 0.42)

	_overlay_secondary_btn.text = secondary_txt
	UiThemeFactory.style_secondary_button(_overlay_secondary_btn, 10, 14, 9, 13, UiThemeFactory.ACCENT_GOLD, UiThemeFactory.BG_CARD)

	_overlay_tertiary_btn.text = tertiary_txt
	UiThemeFactory.style_secondary_button(_overlay_tertiary_btn, 10, 14, 9, 13, UiThemeFactory.BORDER_STRONG, UiThemeFactory.BG_DARK)

	_overlay_dim.visible = true


func _on_overlay_primary() -> void:
	SfxPlayer.play_ui_click()
	match _phase:
		RunPhase.PAUSED:
			_toggle_pause()
		RunPhase.MATCH_VICTORY:
			_setup_match(_match_num + 1, false)
		RunPhase.GAME_OVER:
			_start_new_run()


func _on_overlay_secondary() -> void:
	SfxPlayer.play_ui_click()
	match _phase:
		RunPhase.PAUSED:
			_settings_modal.open_modal()
		RunPhase.MATCH_VICTORY, RunPhase.GAME_OVER:
			_upgrades_modal.open_modal()


func _on_overlay_tertiary() -> void:
	SfxPlayer.play_ui_click()
	if _phase == RunPhase.PAUSED or _phase == RunPhase.MATCH_VICTORY:
		# Save stats accumulated before leaving mid-run
		if _run_score > 0:
			GameState.record_shift_summary(
				_run_score,
				_matches_won,
				_peak_wpm,
				_peak_combo,
				_insults_sent,
				_excel_completed,
				_bosses_fooled,
				_clutch_switches,
				false
			)
	GameState.go_to_menu()
