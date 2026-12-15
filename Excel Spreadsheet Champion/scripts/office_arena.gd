class_name OfficeArena
extends Control
## Live 2D Cubicle, Hallway Boss, Dual-Mode Monitor (Excel 365 <-> Esports Arena),
## Corner Rearview Mirror, and Mechanical Spacebar/Keyboard Visualizer.
## Also powers the animated Main Menu background when `demo_mode = true`.

const OFFICE_SHADER_PATH := "res://shaders/office_backdrop.gdshader"
const MONITOR_SHADER_PATH := "res://shaders/monitor_crt_switch.gdshader"

const QWERTY_ROW_1 := "QWERTYUIOP"
const QWERTY_ROW_2 := "ASDFGHJKL"
const QWERTY_ROW_3 := "ZXCVBNM"

var demo_mode: bool = false

# Live synced gameplay state (driven by OfficeGame or internal demo loop)
var is_gamer_mode: bool = false
var shift_started: bool = false
var match_stage_label: String = "MATCH 1: OPEN QUALIFIER"
var enemy_team_name: String = "Team Basement Dwellers"
var viewers_label: String = "42.8K"
var enemy_morale: float = 100.0
var enemy_morale_max: float = 100.0
var suspicion: float = 0.0
var combo_count: int = 0
var combo_mult: float = 1.0
var live_wpm: int = 0
var typo_shields_left: int = 0

# Active typing prompts (synced from OfficeGame)
var gamer_prompt: String = "UNINSTALL AND OPEN EXCEL"
var gamer_cursor: int = 0
var excel_prompt: String = "REVENUE"
var excel_cursor: int = 0
var excel_formula: String = "=SUM(B2:B9)"
var excel_active_row: int = 2
var excel_active_col: int = 2

# Boss visual state
# "away", "approaching", "fakeout", "inspecting", "departing"
var boss_state: String = "away"
# "neutral", "curious", "watching", "impatient", "impressed", "satisfied", "caught", "fakeout"
var boss_mood: String = "neutral"
var boss_approach: float = 0.0 # 0.0 = far hallway, 1.0 = right over cubicle
var boss_side: float = -1.0 # -1 approaches from left, +1 from right
var boss_speech: String = ""
var boss_speech_timer: float = 0.0
var boss_quota_done: int = 0
var boss_quota_need: int = 2
var boss_caught_flash: float = 0.0

# Internal animated visual data
var _time: float = 0.0
var _gamer_blend: float = 0.0
var _switch_flash: float = 0.0
var _typo_flash: float = 0.0
var _typo_shake: float = 0.0
var _shake_amp: float = 0.0
var _key_flashes: Dictionary = {} # String char -> float intensity

# Excel live spreadsheet state
var _excel_rows: Array[Dictionary] = []
var _chart_bars: PackedFloat32Array = PackedFloat32Array([0.34, 0.42, 0.38, 0.52, 0.48, 0.62])
var _chart_targets: PackedFloat32Array = PackedFloat32Array([0.34, 0.42, 0.38, 0.52, 0.48, 0.62])
var _cell_flash_row: int = -1
var _cell_flash_timer: float = 0.0

# Esports live 5v5 arena state
var _allies: Array[Dictionary] = []
var _enemies: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var _chat_log: Array[Dictionary] = []
var _ambient_bolt_timer: float = 0.0

# Particles & floating text
var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []

# Shaders & child rects
var _backdrop_rect: ColorRect
var _backdrop_mat: ShaderMaterial
var _monitor_fx_rect: ColorRect
var _monitor_fx_mat: ShaderMaterial

# Demo mode director
var _demo_timer: float = 0.0
var _demo_type_timer: float = 0.0
var _demo_boss_cycle: float = 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_init_excel_rows()
	_init_esports_units()
	_init_shaders()


func _init_shaders() -> void:
	_backdrop_rect = ColorRect.new()
	_backdrop_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_backdrop_rect.show_behind_parent = true
	if ResourceLoader.exists(OFFICE_SHADER_PATH):
		var sh: Shader = ResourceLoader.load(OFFICE_SHADER_PATH) as Shader
		if sh != null:
			_backdrop_mat = ShaderMaterial.new()
			_backdrop_mat.shader = sh
			_backdrop_rect.material = _backdrop_mat
	else:
		_backdrop_rect.color = Color("#11161E")
	add_child(_backdrop_rect)

	_monitor_fx_rect = ColorRect.new()
	_monitor_fx_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_monitor_fx_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	if ResourceLoader.exists(MONITOR_SHADER_PATH):
		var sh2: Shader = ResourceLoader.load(MONITOR_SHADER_PATH) as Shader
		if sh2 != null:
			_monitor_fx_mat = ShaderMaterial.new()
			_monitor_fx_mat.shader = sh2
			_monitor_fx_rect.material = _monitor_fx_mat
	add_child(_monitor_fx_rect)


func _init_excel_rows() -> void:
	_excel_rows = [
		{"dept": "North Sales", "metric": "REVENUE", "formula": "=SUM(B2:B9)", "val": "$142,800", "delta": "+12.4%"},
		{"dept": "Finance HQ", "metric": "BUDGET", "formula": "=B3-C3", "val": "$64,200", "delta": "+4.8%"},
		{"dept": "Exec Ops", "metric": "SYNERGY", "formula": "=AVG(C2:C8)", "val": "97.2%", "delta": "+7.1%"},
		{"dept": "Growth Lab", "metric": "FORECAST", "formula": "=TREND(E2:E8)", "val": "$218,500", "delta": "+18.9%"},
		{"dept": "Data Ops", "metric": "VLOOKUP", "formula": "=VLOOKUP(A5)", "val": "#VERIFIED", "delta": "+9.6%"},
		{"dept": "Treasury", "metric": "CASH FLOW", "formula": "=NPV(0.08,D2)", "val": "$189,400", "delta": "+15.2%"},
		{"dept": "Q4 Rollup", "metric": "MARGIN", "formula": "=(B8-C8)/B8", "val": "46.5%", "delta": "+11.3%"},
	]


func _init_esports_units() -> void:
	_allies.clear()
	_enemies.clear()
	var ally_roles: Array[String] = ["CARRY", "TANK", "MID", "SUPP", "JUNG"]
	var enemy_roles: Array[String] = ["SNIPER", "BRUISER", "MAGE", "HEAL", "FLANK"]
	for i in range(5):
		_allies.append({
			"role": ally_roles[i],
			"base_uv": Vector2(0.18 + (0.09 if i % 2 == 1 else 0.0), 0.17 + float(i) * 0.165),
			"phase": float(i) * 1.27,
			"flash": 0.0,
		})
		_enemies.append({
			"role": enemy_roles[i],
			"base_uv": Vector2(0.82 - (0.09 if i % 2 == 1 else 0.0), 0.17 + float(i) * 0.165),
			"phase": float(i) * 1.43 + 0.6,
			"flash": 0.0,
			"tilt": 0.0,
		})

	_chat_log = [
		{"sender": "SYSTEM", "text": "GRAND ARENA MATCH LIVE — GLHF!", "kind": "sys"},
		{"sender": "xX_SnipeGod_Xx", "text": "EZ WIN FOR US LOL", "kind": "enemy"},
	]


func reset_match_visuals(stage_label: String, enemy_team: String, viewers: String, morale_max: float) -> void:
	match_stage_label = stage_label
	enemy_team_name = enemy_team
	viewers_label = viewers
	enemy_morale_max = morale_max
	enemy_morale = morale_max
	_bolts.clear()
	_chat_log = [
		{"sender": "SYSTEM", "text": "%s VS %s" % [stage_label, enemy_team.to_upper()], "kind": "sys"},
		{"sender": PromptBank.ENEMY_HANDLES[randi() % PromptBank.ENEMY_HANDLES.size()], "text": "READY TO GET DIFFED?!", "kind": "enemy"},
	]
	for e in _enemies:
		e["tilt"] = 0.0
		e["flash"] = 0.0


# ===========================================================================
# External FX Triggers called by OfficeGame
# ===========================================================================

func trigger_mode_switch(now_gamer: bool) -> void:
	is_gamer_mode = now_gamer
	_switch_flash = 1.0


func trigger_keystroke(ch: String, gamer_mode: bool) -> void:
	var k: String = ch.to_upper()
	_key_flashes[k] = 1.0
	if gamer_mode:
		# Launch a crisp neon cyber spark from player hero toward a random enemy
		var target_idx: int = randi() % _enemies.size()
		_bolts.append({
			"from": _allies[0]["base_uv"] as Vector2,
			"to": _enemies[target_idx]["base_uv"] as Vector2,
			"t": 0.0,
			"speed": 3.8,
			"color": UiThemeFactory.GAMER_CYAN,
			"heavy": false,
			"target_idx": target_idx,
		})
	else:
		# Subtle emerald sparkle on active Excel cell
		if GameState.particles_enabled:
			var m_rect: Rect2 = _get_monitor_screen_rect()
			var p_pos := Vector2(
				m_rect.position.x + m_rect.size.x * randf_range(0.24, 0.56),
				m_rect.position.y + m_rect.size.y * randf_range(0.76, 0.85)
			)
			_spawn_burst(p_pos, UiThemeFactory.EXCEL_MINT, 4, 80.0)


func trigger_typo() -> void:
	_typo_flash = 1.0
	_typo_shake = 1.0
	if GameState.screen_shake_enabled:
		_shake_amp = maxf(_shake_amp, 4.5)


func trigger_insult_landed(insult_text: String, damage: float, enemy_reply: Dictionary) -> void:
	var target_idx: int = randi() % _enemies.size()
	_bolts.append({
		"from": _allies[0]["base_uv"] as Vector2,
		"to": _enemies[target_idx]["base_uv"] as Vector2,
		"t": 0.0,
		"speed": 2.4,
		"color": UiThemeFactory.GAMER_MAGENTA,
		"heavy": true,
		"target_idx": target_idx,
	})
	_allies[0]["flash"] = 1.0

	_push_chat("ExcelChamp99", insult_text, "you")
	if not enemy_reply.is_empty():
		_push_chat(str(enemy_reply["handle"]), str(enemy_reply["text"]), "enemy")

	if GameState.screen_shake_enabled:
		_shake_amp = maxf(_shake_amp, 9.0)

	var m_rect: Rect2 = _get_monitor_screen_rect()
	var impact_pos := Vector2(
		m_rect.position.x + m_rect.size.x * randf_range(0.40, 0.56),
		m_rect.position.y + m_rect.size.y * randf_range(0.28, 0.48)
	)
	_spawn_burst(impact_pos, UiThemeFactory.GAMER_MAGENTA, 18, 210.0)
	_spawn_burst(impact_pos, UiThemeFactory.GAMER_GOLD, 12, 165.0)
	spawn_popup("EMOTIONAL DAMAGE -%d!" % int(round(damage)), impact_pos, UiThemeFactory.GAMER_GOLD, 18)


func trigger_excel_completed(task: Dictionary, bonus_cash: int, boss_watching: bool) -> void:
	var r_idx: int = excel_active_row % _excel_rows.size()
	_excel_rows[r_idx] = {
		"dept": str(task.get("dept", "Finance")),
		"metric": str(task.get("prompt", "SYNERGY")),
		"formula": str(task.get("formula", "=SUM(B2:B9)")),
		"val": str(task.get("value", "$148,200")),
		"delta": str(task.get("delta", "+14.2%")),
	}
	_cell_flash_row = r_idx
	_cell_flash_timer = 0.75
	excel_active_row = (excel_active_row + 1) % _excel_rows.size()

	# Grow the live Excel Q4 Revenue bar chart!
	var bar_i: int = randi() % _chart_targets.size()
	_chart_targets[bar_i] = clampf(_chart_targets[bar_i] + randf_range(0.10, 0.22), 0.25, 0.96)
	for j in range(_chart_targets.size()):
		if j != bar_i and _chart_targets[j] > 0.85:
			_chart_targets[j] = randf_range(0.35, 0.62)

	var m_rect: Rect2 = _get_monitor_screen_rect()
	var fx_pos := Vector2(
		m_rect.position.x + m_rect.size.x * 0.44,
		m_rect.position.y + m_rect.size.y * 0.42
	)
	_spawn_burst(fx_pos, UiThemeFactory.EXCEL_MINT, 14, 150.0)
	var label: String = "SYNERGY! +$%d" % bonus_cash if boss_watching else "CELL FILED +$%d" % bonus_cash
	spawn_popup(label, fx_pos, UiThemeFactory.EXCEL_MINT, 17 if boss_watching else 15)


func trigger_boss_caught_fx() -> void:
	boss_caught_flash = 1.0
	if GameState.screen_shake_enabled:
		_shake_amp = maxf(_shake_amp, 13.0)
	var m_rect: Rect2 = _get_monitor_screen_rect()
	var pos := Vector2(m_rect.position.x + m_rect.size.x * 0.5, m_rect.position.y + 34.0)
	_spawn_burst(pos, UiThemeFactory.ACCENT_CORAL, 20, 220.0)
	spawn_popup("CAUGHT GAMING!!", pos, UiThemeFactory.ACCENT_CORAL, 21)


func trigger_clutch_fx(bonus_cash: int) -> void:
	var m_rect: Rect2 = _get_monitor_screen_rect()
	var pos := Vector2(m_rect.position.x + m_rect.size.x * 0.5, m_rect.position.y + 62.0)
	_spawn_burst(pos, UiThemeFactory.ACCENT_GOLD, 16, 180.0)
	spawn_popup("CLUTCH ALT-TAB! +$%d" % bonus_cash, pos, UiThemeFactory.ACCENT_GOLD, 18)


func trigger_boss_satisfied_fx(bonus_cash: int) -> void:
	var pos := Vector2(size.x * 0.5, _get_hallway_rect().position.y + 52.0)
	_spawn_burst(pos, UiThemeFactory.ACCENT_GOLD, 22, 190.0)
	spawn_popup("BOSS IMPRESSED! +$%d" % bonus_cash, pos, UiThemeFactory.ACCENT_GOLD, 19)


func spawn_popup(text: String, pos: Vector2, col: Color, font_size: int = 16) -> void:
	if not GameState.show_floating_text and not demo_mode:
		return
	_popups.append({
		"text": text,
		"pos": pos,
		"vel": Vector2(randf_range(-16.0, 16.0), -58.0),
		"color": col,
		"size": font_size,
		"life": 1.15,
		"max_life": 1.15,
	})


func _push_chat(sender: String, text: String, kind: String) -> void:
	_chat_log.append({"sender": sender, "text": text, "kind": kind})
	while _chat_log.size() > 7:
		_chat_log.pop_front()


func _spawn_burst(origin: Vector2, col: Color, count: int, speed: float) -> void:
	if not GameState.particles_enabled and not demo_mode:
		return
	for _i in range(count):
		var ang: float = randf() * TAU
		var spd: float = randf_range(speed * 0.35, speed)
		_particles.append({
			"pos": origin,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"color": col.lightened(randf_range(-0.08, 0.25)),
			"radius": randf_range(2.2, 5.4),
			"life": randf_range(0.32, 0.68),
			"max_life": 0.68,
		})


# ===========================================================================
# Update Loop
# ===========================================================================

func _process(delta: float) -> void:
	_time += delta

	if demo_mode:
		_update_demo(delta)

	var target_blend: float = 1.0 if is_gamer_mode else 0.0
	_gamer_blend = lerpf(_gamer_blend, target_blend, minf(1.0, delta * 24.0))
	_switch_flash = maxf(0.0, _switch_flash - delta * 6.5)
	_typo_flash = maxf(0.0, _typo_flash - delta * 5.2)
	_typo_shake = maxf(0.0, _typo_shake - delta * 7.0)
	_shake_amp = maxf(0.0, _shake_amp - delta * 36.0)
	boss_caught_flash = maxf(0.0, boss_caught_flash - delta * 2.4)
	_cell_flash_timer = maxf(0.0, _cell_flash_timer - delta)

	if boss_speech_timer > 0.0:
		boss_speech_timer = maxf(0.0, boss_speech_timer - delta)

	# Decay keyboard flash glow
	var dead_keys: Array[String] = []
	for k in _key_flashes.keys():
		var v: float = float(_key_flashes[k]) - delta * 5.0
		if v <= 0.01:
			dead_keys.append(str(k))
		else:
			_key_flashes[k] = v
	for dk in dead_keys:
		_key_flashes.erase(dk)

	# Animate Excel revenue chart smoothly
	for i in range(_chart_bars.size()):
		_chart_bars[i] = lerpf(_chart_bars[i], _chart_targets[i], minf(1.0, delta * 5.5))

	# Animate Esports battle arena units & bolts
	_update_esports(delta)

	# Animate particles & popups
	_update_particles_and_popups(delta)

	# Sync ShaderMaterials
	_sync_shaders()

	queue_redraw()


func _update_demo(delta: float) -> void:
	shift_started = true
	_demo_timer += delta
	_demo_boss_cycle = fmod(_demo_timer, 12.0)

	# Choreographed live showcase for Main Menu:
	# 0.0 - 5.2s: Gaming + roasting insults while Boss away
	# 5.2 - 7.0s: Boss approaches down corridor
	# 7.0 - 10.6s: Player snaps to Excel & types spreadsheets while Boss watches approvingly
	# 10.6 - 12.0s: Boss walks away smiling
	if _demo_boss_cycle < 5.0:
		boss_state = "away"
		boss_mood = "neutral"
		boss_approach = 0.0
		boss_speech = ""
		if not is_gamer_mode:
			trigger_mode_switch(true)
	elif _demo_boss_cycle < 6.8:
		boss_state = "approaching"
		boss_mood = "curious"
		boss_side = -1.0
		boss_approach = clampf((_demo_boss_cycle - 5.0) / 1.8, 0.0, 1.0)
		boss_speech = "Checking Q4 synergy..."
		boss_speech_timer = 1.0
		if _demo_boss_cycle > 6.35 and is_gamer_mode:
			trigger_mode_switch(false)
	elif _demo_boss_cycle < 10.4:
		boss_state = "inspecting"
		boss_approach = 1.0
		boss_quota_need = 2
		boss_quota_done = 1 if _demo_boss_cycle > 8.2 else 0
		boss_mood = "impressed" if boss_quota_done >= 1 else "watching"
		boss_speech = "NOW that's synergy!" if boss_quota_done >= 1 else "Show me those Q4 numbers!"
		boss_speech_timer = 1.0
		if is_gamer_mode:
			trigger_mode_switch(false)
	else:
		boss_state = "departing"
		boss_mood = "satisfied"
		boss_approach = clampf(1.0 - (_demo_boss_cycle - 10.4) / 1.6, 0.0, 1.0)
		boss_speech = "Promotion material!"
		boss_speech_timer = 1.0

	# Auto-type characters cleanly in Demo Mode
	_demo_type_timer += delta
	if _demo_type_timer >= 0.14:
		_demo_type_timer = 0.0
		if is_gamer_mode:
			gamer_cursor = PromptBank.advance_past_non_typable(gamer_prompt, gamer_cursor)
			if gamer_cursor < gamer_prompt.length():
				trigger_keystroke(gamer_prompt.substr(gamer_cursor, 1), true)
				gamer_cursor = PromptBank.advance_past_non_typable(gamer_prompt, gamer_cursor + 1)
			else:
				enemy_morale = maxf(18.0, enemy_morale - 18.0)
				if enemy_morale <= 20.0:
					enemy_morale = 100.0
				trigger_insult_landed(gamer_prompt, 24.0, PromptBank.pick_enemy_reply())
				gamer_prompt = PromptBank.pick_insult(2, 1, gamer_prompt)
				gamer_cursor = 0
		else:
			excel_cursor = PromptBank.advance_past_non_typable(excel_prompt, excel_cursor)
			if excel_cursor < excel_prompt.length():
				trigger_keystroke(excel_prompt.substr(excel_cursor, 1), false)
				excel_cursor = PromptBank.advance_past_non_typable(excel_prompt, excel_cursor + 1)
			else:
				var next_t: Dictionary = PromptBank.pick_excel_task(2, 1, excel_prompt)
				trigger_excel_completed(next_t, 35, boss_state == "inspecting")
				excel_prompt = str(next_t["prompt"])
				excel_formula = str(next_t["formula"])
				excel_cursor = 0


func _update_esports(delta: float) -> void:
	var morale_ratio: float = clampf(enemy_morale / maxf(1.0, enemy_morale_max), 0.0, 1.0)
	var tilted_count: int = int(floor((1.0 - morale_ratio) * 5.2))
	for i in range(_enemies.size()):
		var e: Dictionary = _enemies[i]
		e["flash"] = maxf(0.0, float(e["flash"]) - delta * 4.5)
		var target_tilt: float = 1.0 if i < tilted_count else 0.0
		e["tilt"] = lerpf(float(e["tilt"]), target_tilt, minf(1.0, delta * 6.0))
	for a in _allies:
		a["flash"] = maxf(0.0, float(a["flash"]) - delta * 4.5)

	# Ambient esports battle skirmish lasers
	_ambient_bolt_timer += delta
	if _ambient_bolt_timer >= 0.42:
		_ambient_bolt_timer = 0.0
		var ai: int = randi() % _allies.size()
		var ei: int = randi() % _enemies.size()
		var ally_shoots: bool = randf() < 0.55
		_bolts.append({
			"from": (_allies[ai]["base_uv"] if ally_shoots else _enemies[ei]["base_uv"]) as Vector2,
			"to": (_enemies[ei]["base_uv"] if ally_shoots else _allies[ai]["base_uv"]) as Vector2,
			"t": 0.0,
			"speed": randf_range(2.2, 3.1),
			"color": UiThemeFactory.GAMER_CYAN if ally_shoots else UiThemeFactory.ACCENT_CORAL,
			"heavy": false,
			"target_idx": ei if ally_shoots else -1,
		})

	var next_bolts: Array[Dictionary] = []
	for b in _bolts:
		b["t"] = float(b["t"]) + delta * float(b["speed"])
		if float(b["t"]) >= 1.0:
			var tidx: int = int(b["target_idx"])
			if tidx >= 0 and tidx < _enemies.size():
				_enemies[tidx]["flash"] = 1.0 if bool(b["heavy"]) else 0.45
		else:
			next_bolts.append(b)
	_bolts = next_bolts


func _update_particles_and_popups(delta: float) -> void:
	var alive_p: Array[Dictionary] = []
	for p in _particles:
		var life: float = float(p["life"]) - delta
		if life > 0.0:
			p["life"] = life
			var vel: Vector2 = p["vel"] as Vector2
			vel.y += 280.0 * delta
			p["vel"] = vel
			p["pos"] = (p["pos"] as Vector2) + vel * delta
			alive_p.append(p)
	_particles = alive_p

	var alive_pop: Array[Dictionary] = []
	for pop in _popups:
		var life: float = float(pop["life"]) - delta
		if life > 0.0:
			pop["life"] = life
			var vel: Vector2 = pop["vel"] as Vector2
			vel.y *= pow(0.35, delta)
			pop["vel"] = vel
			pop["pos"] = (pop["pos"] as Vector2) + vel * delta
			alive_pop.append(pop)
	_popups = alive_pop


func _sync_shaders() -> void:
	var danger: float = maxf(boss_caught_flash, clampf((suspicion - 65.0) / 35.0, 0.0, 1.0))
	var b_near: float = 0.0
	if boss_state == "approaching":
		b_near = boss_approach
	elif boss_state == "inspecting":
		b_near = 1.0

	if _backdrop_mat != null:
		_backdrop_mat.set_shader_parameter("time_sec", _time)
		_backdrop_mat.set_shader_parameter("gamer_blend", _gamer_blend)
		_backdrop_mat.set_shader_parameter("boss_near", b_near)
		_backdrop_mat.set_shader_parameter("danger_pulse", danger)

	var s_rect: Rect2 = _get_monitor_screen_rect()
	var shake: Vector2 = _get_shake_offset()
	_monitor_fx_rect.position = s_rect.position + shake
	_monitor_fx_rect.size = s_rect.size
	if _monitor_fx_mat != null:
		_monitor_fx_mat.set_shader_parameter("time_sec", _time)
		_monitor_fx_mat.set_shader_parameter("gamer_blend", _gamer_blend)
		_monitor_fx_mat.set_shader_parameter("switch_flash", _switch_flash)
		_monitor_fx_mat.set_shader_parameter("danger_level", danger)
		_monitor_fx_mat.set_shader_parameter("typo_flash", _typo_flash)


# ===========================================================================
# Layout Geometry Helpers (Responsive to 1280x720 and any Expanded Aspect)
# ===========================================================================

func _get_shake_offset() -> Vector2:
	if _shake_amp <= 0.1:
		return Vector2.ZERO
	return Vector2(
		sin(_time * 74.0) * _shake_amp,
		cos(_time * 63.0) * _shake_amp * 0.65
	)


func _get_hallway_rect() -> Rect2:
	var top_y: float = 46.0 if not demo_mode else 16.0
	var h: float = clampf(size.y * 0.195, 118.0, 148.0)
	var pad_x: float = maxf(28.0, (size.x - 1160.0) * 0.5)
	return Rect2(pad_x, top_y, size.x - pad_x * 2.0, h)


func _get_monitor_bezel_rect() -> Rect2:
	var hall: Rect2 = _get_hallway_rect()
	var desk_h: float = clampf(size.y * 0.125, 82.0, 96.0)
	var top_y: float = hall.end.y - 6.0
	var avail_h: float = maxf(300.0, size.y - desk_h - top_y - 6.0)
	var mw: float = minf(size.x - 84.0, 1060.0)
	var mx: float = (size.x - mw) * 0.5
	return Rect2(mx, top_y, mw, avail_h)


func _get_monitor_screen_rect() -> Rect2:
	var bezel: Rect2 = _get_monitor_bezel_rect()
	return Rect2(
		bezel.position.x + 14.0,
		bezel.position.y + 14.0,
		bezel.size.x - 28.0,
		bezel.size.y - 34.0
	)


func _get_desk_rect() -> Rect2:
	var bezel: Rect2 = _get_monitor_bezel_rect()
	var top_y: float = bezel.end.y + 4.0
	return Rect2(0.0, top_y, size.x, maxf(60.0, size.y - top_y))


# ===========================================================================
# Master Draw Pipeline
# ===========================================================================

func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return

	var shake: Vector2 = _get_shake_offset()
	draw_set_transform(shake, 0.0, Vector2.ONE)

	_draw_office_hallway(_get_hallway_rect())
	_draw_boss_character(_get_hallway_rect())
	_draw_desk_and_keyboard(_get_desk_rect())
	_draw_monitor_bezel(_get_monitor_bezel_rect())

	var screen: Rect2 = _get_monitor_screen_rect()
	if is_gamer_mode:
		_draw_esports_screen(screen)
	else:
		_draw_excel_screen(screen)

	# Draw Rearview Mirror ON TOP of top-right monitor corner bezel
	_draw_rearview_mirror(_get_monitor_bezel_rect())

	# Particles & floating popups on top of monitor
	_draw_particles()
	_draw_popups()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# ===========================================================================
# 1) Open-Plan Office Hallway & Cubicle Overlook
# ===========================================================================

func _draw_office_hallway(r: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font

	# Office back wall
	draw_rect(r, Color("#17202A"), true)
	draw_rect(Rect2(r.position.x, r.end.y - 26.0, r.size.x, 26.0), Color("#202B38"), true)
	# Hallway floor baseboard
	draw_line(Vector2(r.position.x, r.end.y - 26.0), Vector2(r.end.x, r.end.y - 26.0), Color("#36485D"), 2.0)

	# Overhead fluorescent light bars
	for i in range(3):
		var lx: float = r.position.x + r.size.x * (0.20 + float(i) * 0.30) - 58.0
		draw_rect(Rect2(lx, r.position.y + 4.0, 116.0, 7.0), Color(0.82, 0.96, 0.95, 0.85), true)
		draw_rect(Rect2(lx - 14.0, r.position.y + 11.0, 144.0, 18.0), Color(0.68, 0.92, 0.90, 0.08), true)

	# Left decorative motivational poster: "SYNERGY!"
	var poster := Rect2(r.position.x + 28.0, r.position.y + 22.0, 96.0, 62.0)
	draw_rect(poster, Color("#263445"), true)
	draw_rect(poster, Color("#4D6584"), false, 2.0)
	draw_rect(Rect2(poster.position.x + 8.0, poster.position.y + 8.0, poster.size.x - 16.0, 28.0), Color("#1D6F42"), true)
	draw_line(
		Vector2(poster.position.x + 16.0, poster.position.y + 30.0),
		Vector2(poster.position.x + 42.0, poster.position.y + 22.0),
		UiThemeFactory.EXCEL_MINT, 2.5
	)
	draw_line(
		Vector2(poster.position.x + 42.0, poster.position.y + 22.0),
		Vector2(poster.position.x + 74.0, poster.position.y + 12.0),
		UiThemeFactory.ACCENT_GOLD, 2.5
	)
	draw_string(font, Vector2(poster.position.x + 14.0, poster.end.y - 10.0), "SYNERGY!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#D8E6F2"))

	# Office wall clock (left-center)
	var clock_c := Vector2(r.position.x + 178.0, r.position.y + 44.0)
	draw_circle(clock_c, 19.0, Color("#E7EFF6"))
	draw_arc(clock_c, 19.0, 0.0, TAU, 24, Color("#4D6584"), 2.5)
	var min_ang: float = _time * 0.45 - PI * 0.5
	var hr_ang: float = _time * 0.06 - PI * 0.2
	draw_line(clock_c, clock_c + Vector2(cos(hr_ang), sin(hr_ang)) * 9.0, Color("#1C2733"), 2.5)
	draw_line(clock_c, clock_c + Vector2(cos(min_ang), sin(min_ang)) * 13.5, Color("#1D6F42"), 1.8)
	draw_circle(clock_c, 2.4, Color("#1C2733"))

	# Office water cooler on right side
	var wc_x: float = r.end.x - 92.0
	var wc_y: float = r.end.y - 68.0
	draw_rect(Rect2(wc_x, wc_y + 26.0, 30.0, 42.0), Color("#D4DFE8"), true)
	draw_rect(Rect2(wc_x + 4.0, wc_y + 34.0, 22.0, 12.0), Color("#253445"), true)
	draw_rect(Rect2(wc_x + 3.0, wc_y, 24.0, 26.0), Color(0.32, 0.78, 0.96, 0.72), true)
	draw_rect(Rect2(wc_x + 3.0, wc_y, 24.0, 26.0), Color("#8CE6FF"), false, 1.5)
	var bub_y: float = wc_y + 20.0 - fmod(_time * 12.0, 16.0)
	draw_circle(Vector2(wc_x + 15.0, bub_y), 2.2, Color(0.88, 0.98, 1.0, 0.75))

	# Potted office ficus plant next to water cooler
	var pot_x: float = r.end.x - 46.0
	var pot_y: float = r.end.y - 36.0
	draw_rect(Rect2(pot_x, pot_y + 12.0, 22.0, 22.0), Color("#A65C3A"), true)
	draw_circle(Vector2(pot_x + 11.0, pot_y + 4.0), 14.0, Color("#247A4B"))
	draw_circle(Vector2(pot_x + 3.0, pot_y + 8.0), 9.0, Color("#2E995F"))
	draw_circle(Vector2(pot_x + 19.0, pot_y + 7.0), 9.0, Color("#1E663E"))

	# Frosted glass cubicle partition panels framing left & right (leaving center doorway clear for Boss!)
	var door_w: float = 340.0
	var door_l: float = r.position.x + (r.size.x - door_w) * 0.5
	var door_r: float = door_l + door_w
	var glass_col := Color(0.58, 0.78, 0.88, 0.14)
	var frame_col := Color("#4C6076")
	draw_rect(Rect2(r.position.x, r.end.y - 60.0, door_l - r.position.x, 60.0), glass_col, true)
	draw_rect(Rect2(r.position.x, r.end.y - 60.0, door_l - r.position.x, 60.0), frame_col, false, 2.0)
	draw_rect(Rect2(door_r, r.end.y - 60.0, r.end.x - door_r, 60.0), glass_col, true)
	draw_rect(Rect2(door_r, r.end.y - 60.0, r.end.x - door_r, 60.0), frame_col, false, 2.0)

	# Cubicle nameplate on left partition
	var plate := Rect2(door_l - 134.0, r.end.y - 52.0, 122.0, 22.0)
	draw_rect(plate, Color("#1A2430"), true)
	draw_rect(plate, UiThemeFactory.EXCEL_MINT.lerp(Color("#4D6584"), 0.5), false, 1.2)
	draw_string(font, Vector2(plate.position.x + 8.0, plate.position.y + 15.0), "CUBICLE 4B • YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#D6E4F0"))

	# Hallway status banner above center doorway
	var status_txt: String = "HALLWAY CLEAR — HOLD [SPACE] TO GAME"
	var status_col: Color = UiThemeFactory.EXCEL_MINT
	if boss_state == "approaching":
		status_txt = "⚠ FOOTSTEPS! BOSS APPROACHING — RELEASE [SPACE]!"
		status_col = UiThemeFactory.ACCENT_AMBER if int(_time * 8.0) % 2 == 0 else UiThemeFactory.ACCENT_CORAL
	elif boss_state == "inspecting":
		if is_gamer_mode:
			status_txt = "🚨 BUSTED!! LET GO OF [SPACE] RIGHT NOW!!"
			status_col = UiThemeFactory.ACCENT_CORAL
		else:
			status_txt = "BOSS WATCHING (%d/%d) — TYPE EXCEL ENTRIES NOW!" % [boss_quota_done, boss_quota_need]
			status_col = UiThemeFactory.ACCENT_GOLD
	elif boss_state == "departing":
		status_txt = "BOSS WALKING AWAY — STAY IN EXCEL A MOMENT..."
		status_col = UiThemeFactory.GAMER_CYAN
	elif boss_state == "fakeout":
		status_txt = "FALSE ALARM — BOSS TURNED AROUND!"
		status_col = UiThemeFactory.EXCEL_MINT

	var tw: float = font.get_string_size(status_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var pill_w: float = tw + 26.0
	var pill_rect := Rect2(r.position.x + (r.size.x - pill_w) * 0.5, r.position.y + 6.0, pill_w, 22.0)
	draw_rect(pill_rect, Color(0.06, 0.09, 0.13, 0.88), true)
	draw_rect(pill_rect, status_col, false, 1.5)
	draw_string(font, Vector2(pill_rect.position.x + 13.0, pill_rect.position.y + 15.0), status_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, status_col)

	# Outer hallway frame border
	draw_rect(r, Color("#2E3E52"), false, 2.0)


# ===========================================================================
# 2) Animated Boss Character (Mr. Henderson — VP of Synergy)
# ===========================================================================

func _draw_boss_character(hall: Rect2) -> void:
	if boss_state == "away" and boss_approach <= 0.01:
		# Draw distant tiny patrolling silhouette far down hallway for lively atmosphere
		var patrol_x: float = hall.position.x + hall.size.x * (0.5 + 0.34 * sin(_time * 0.38))
		var patrol_y: float = hall.end.y - 34.0
		_draw_boss_figure(Vector2(patrol_x, patrol_y), 0.42, "neutral", true)
		return

	var center_x: float = hall.position.x + hall.size.x * 0.5
	var edge_x: float = hall.position.x + 60.0 if boss_side < 0.0 else hall.end.x - 60.0
	var x_pos: float = lerpf(edge_x, center_x, clampf(boss_approach, 0.0, 1.0))

	var is_walking: bool = (boss_state == "approaching" or boss_state == "departing" or boss_state == "fakeout")
	var walk_bob: float = absf(sin(_time * 10.5)) * 6.0 if is_walking else sin(_time * 3.0) * 1.8
	var sc: float = lerpf(0.62, 1.12, clampf(boss_approach, 0.0, 1.0))
	var base_y: float = lerpf(hall.end.y - 26.0, hall.end.y + 8.0, clampf(boss_approach, 0.0, 1.0)) - walk_bob

	_draw_boss_figure(Vector2(x_pos, base_y), sc, boss_mood, false)

	# Draw Boss Speech Bubble
	if not boss_speech.is_empty() and boss_speech_timer > 0.0:
		var font: Font = ThemeDB.fallback_font
		var txt_w: float = font.get_string_size(boss_speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		var bw: float = txt_w + 24.0
		var bh: float = 30.0
		var bx: float = x_pos + 46.0 * sc
		if bx + bw > hall.end.x - 10.0:
			bx = x_pos - 46.0 * sc - bw
		bx = clampf(bx, hall.position.x + 10.0, hall.end.x - bw - 10.0)
		var by: float = clampf(base_y - 84.0 * sc, hall.position.y + 32.0, hall.end.y - bh - 8.0)

		var bubble := Rect2(bx, by, bw, bh)
		var border_col: Color = UiThemeFactory.ACCENT_CORAL if boss_mood == "caught" else (
			UiThemeFactory.ACCENT_GOLD if (boss_mood == "satisfied" or boss_mood == "impressed") else Color("#334458")
		)
		var bg_col: Color = Color("#2C1016") if boss_mood == "caught" else Color("#F8FAFC")
		var fg_col: Color = Color("#FFD6DB") if boss_mood == "caught" else Color("#121A24")

		draw_rect(bubble, bg_col, true)
		draw_rect(bubble, border_col, false, 2.2)
		draw_string(font, Vector2(bx + 12.0, by + 20.0), boss_speech, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, fg_col)


func _draw_boss_figure(pos: Vector2, sc: float, mood: String, distant: bool) -> void:
	var alpha: float = 0.42 if distant else 1.0

	# Charcoal VP Blazer Torso
	var torso := Rect2(pos.x - 32.0 * sc, pos.y - 36.0 * sc, 64.0 * sc, 42.0 * sc)
	draw_rect(torso, Color(0.16, 0.20, 0.27, alpha), true)
	draw_rect(torso, Color(0.08, 0.11, 0.16, alpha), false, 2.0 * sc)

	# Crisp White Shirt V-Collar
	var collar := PackedVector2Array([
		Vector2(pos.x - 13.0 * sc, pos.y - 36.0 * sc),
		Vector2(pos.x + 13.0 * sc, pos.y - 36.0 * sc),
		Vector2(pos.x, pos.y - 12.0 * sc),
	])
	draw_colored_polygon(collar, Color(0.95, 0.97, 1.0, alpha))

	# Red Power Tie
	var tie := PackedVector2Array([
		Vector2(pos.x - 4.0 * sc, pos.y - 34.0 * sc),
		Vector2(pos.x + 4.0 * sc, pos.y - 34.0 * sc),
		Vector2(pos.x + 6.0 * sc, pos.y - 6.0 * sc),
		Vector2(pos.x, pos.y + 1.0 * sc),
		Vector2(pos.x - 6.0 * sc, pos.y - 6.0 * sc),
	])
	draw_colored_polygon(tie, Color(0.86, 0.17, 0.22, alpha))

	# Head
	var head_c := Vector2(pos.x, pos.y - 58.0 * sc)
	var skin_col := Color(0.96, 0.77, 0.64, alpha)
	if mood == "caught":
		skin_col = Color(0.99, 0.62, 0.56, alpha)
	draw_circle(head_c, 22.0 * sc, skin_col)
	draw_arc(head_c, 22.0 * sc, 0.0, TAU, 24, Color(0.24, 0.16, 0.12, alpha * 0.55), 1.6 * sc)

	# Side silver-brown hair tufts (classic corporate VP combover)
	var hair_col := Color(0.32, 0.28, 0.26, alpha)
	draw_circle(head_c + Vector2(-20.0 * sc, -4.0 * sc), 6.5 * sc, hair_col)
	draw_circle(head_c + Vector2(20.0 * sc, -4.0 * sc), 6.5 * sc, hair_col)
	draw_arc(head_c + Vector2(0.0, -7.0 * sc), 18.0 * sc, PI + 0.35, TAU - 0.35, 16, hair_col, 4.5 * sc)

	if distant:
		return

	# Glasses
	var eye_y: float = head_c.y - 2.0 * sc
	var lx: float = head_c.x - 8.5 * sc
	var rx: float = head_c.x + 8.5 * sc
	var lens_col := Color(0.92, 0.97, 1.0, 0.85)
	if mood == "caught":
		lens_col = Color(1.0, 0.94, 0.94, 0.96)
	draw_circle(Vector2(lx, eye_y), 6.5 * sc, lens_col)
	draw_circle(Vector2(rx, eye_y), 6.5 * sc, lens_col)
	draw_arc(Vector2(lx, eye_y), 6.5 * sc, 0.0, TAU, 16, Color("#1A222D"), 1.8 * sc)
	draw_arc(Vector2(rx, eye_y), 6.5 * sc, 0.0, TAU, 16, Color("#1A222D"), 1.8 * sc)
	draw_line(Vector2(lx + 6.0 * sc, eye_y), Vector2(rx - 6.0 * sc, eye_y), Color("#1A222D"), 1.8 * sc)

	# Pupils looking down at your monitor!
	var look_y: float = 2.0 * sc if (mood == "watching" or mood == "caught" or mood == "impatient") else 0.5 * sc
	var pupil_r: float = 3.1 * sc if mood == "caught" else 2.2 * sc
	draw_circle(Vector2(lx, eye_y + look_y), pupil_r, Color("#111720"))
	draw_circle(Vector2(rx, eye_y + look_y), pupil_r, Color("#111720"))

	# Expressive Eyebrows
	var brow_col := Color("#2B2320")
	if mood == "caught" or mood == "impatient":
		# Furious V-shape brows
		draw_line(Vector2(lx - 6.0 * sc, eye_y - 10.0 * sc), Vector2(lx + 5.0 * sc, eye_y - 6.0 * sc), brow_col, 2.8 * sc)
		draw_line(Vector2(rx + 6.0 * sc, eye_y - 10.0 * sc), Vector2(rx - 5.0 * sc, eye_y - 6.0 * sc), brow_col, 2.8 * sc)
	elif mood == "impressed" or mood == "satisfied":
		# High delighted brows
		draw_line(Vector2(lx - 5.5 * sc, eye_y - 10.5 * sc), Vector2(lx + 5.0 * sc, eye_y - 12.0 * sc), brow_col, 2.4 * sc)
		draw_line(Vector2(rx - 5.0 * sc, eye_y - 12.0 * sc), Vector2(rx + 5.5 * sc, eye_y - 10.5 * sc), brow_col, 2.4 * sc)
	else:
		# Squinting curious brows
		draw_line(Vector2(lx - 5.5 * sc, eye_y - 9.0 * sc), Vector2(lx + 5.5 * sc, eye_y - 8.5 * sc), brow_col, 2.4 * sc)
		draw_line(Vector2(rx - 5.5 * sc, eye_y - 8.5 * sc), Vector2(rx + 5.5 * sc, eye_y - 9.0 * sc), brow_col, 2.4 * sc)

	# Bushy Mustache
	draw_rect(Rect2(head_c.x - 10.5 * sc, head_c.y + 6.0 * sc, 21.0 * sc, 5.2 * sc), Color("#3B312D"), true)

	# Mouth
	if mood == "caught":
		draw_circle(Vector2(head_c.x, head_c.y + 15.0 * sc), 5.2 * sc, Color("#5A1219"))
	elif mood == "satisfied" or mood == "impressed":
		draw_arc(Vector2(head_c.x, head_c.y + 11.0 * sc), 7.0 * sc, 0.2, PI - 0.2, 12, Color("#FFFFFF"), 2.8 * sc)

	# "#1 BOSS" Coffee Mug held in right hand!
	var mug_shake: float = sin(_time * 42.0) * 3.0 if mood == "caught" else 0.0
	var mug_pos := Vector2(pos.x + 28.0 * sc + mug_shake, pos.y - 26.0 * sc)
	draw_rect(Rect2(mug_pos.x, mug_pos.y, 15.0 * sc, 18.0 * sc), Color("#F4F6F8"), true)
	draw_rect(Rect2(mug_pos.x, mug_pos.y, 15.0 * sc, 18.0 * sc), Color("#38485A"), false, 1.5 * sc)
	draw_arc(Vector2(mug_pos.x + 15.0 * sc, mug_pos.y + 9.0 * sc), 4.5 * sc, -PI * 0.5, PI * 0.5, 10, Color("#F4F6F8"), 2.0 * sc)
	draw_rect(Rect2(mug_pos.x + 2.5 * sc, mug_pos.y + 5.0 * sc, 10.0 * sc, 6.0 * sc), UiThemeFactory.ACCENT_GOLD, true)

	# Subtle steam curls above coffee mug
	var st_off: float = fmod(_time * 16.0, 12.0)
	draw_circle(Vector2(mug_pos.x + 6.0 * sc, mug_pos.y - 4.0 * sc - st_off * 0.6), 2.2 * sc, Color(1.0, 1.0, 1.0, 0.45 * (1.0 - st_off / 12.0)))

	# Mood accents: Anger steam when caught / Golden stars when impressed!
	if mood == "caught":
		var puff: float = fmod(_time * 3.5, 1.0)
		draw_circle(head_c + Vector2(-28.0 * sc - puff * 12.0, -6.0 * sc - puff * 10.0), (5.0 + puff * 4.0) * sc, Color(1.0, 0.35, 0.38, 0.85 * (1.0 - puff)))
		draw_circle(head_c + Vector2(28.0 * sc + puff * 12.0, -6.0 * sc - puff * 10.0), (5.0 + puff * 4.0) * sc, Color(1.0, 0.35, 0.38, 0.85 * (1.0 - puff)))
	elif mood == "satisfied" or mood == "impressed":
		for si in range(3):
			var sa: float = _time * 3.0 + float(si) * (TAU / 3.0)
			var sp := head_c + Vector2(cos(sa) * 30.0 * sc, -14.0 * sc + sin(sa) * 7.0 * sc)
			draw_circle(sp, 3.2 * sc, UiThemeFactory.ACCENT_GOLD)


# ===========================================================================
# 3) Monitor Bezel, Sticky Notes & Corner Rearview Mirror
# ===========================================================================

func _draw_monitor_bezel(b: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font

	# Monitor stand neck & base sitting on desk
	var cx: float = b.position.x + b.size.x * 0.5
	draw_rect(Rect2(cx - 38.0, b.end.y - 4.0, 76.0, 22.0), Color("#18202B"), true)
	draw_rect(Rect2(cx - 98.0, b.end.y + 12.0, 196.0, 10.0), Color("#232E3D"), true)

	# Outer monitor shadow & casing
	draw_rect(Rect2(b.position.x + 5.0, b.position.y + 6.0, b.size.x, b.size.y), Color(0.0, 0.0, 0.0, 0.45), true)
	draw_rect(b, Color("#151C26"), true)
	var rim_col: Color = UiThemeFactory.GAMER_CYAN.lerp(UiThemeFactory.BORDER_STRONG, 0.45) if is_gamer_mode else UiThemeFactory.BORDER_STRONG
	if boss_caught_flash > 0.05:
		rim_col = UiThemeFactory.ACCENT_CORAL
	draw_rect(b, rim_col, false, 2.5)

	# Webcam lens top-center + Power LED bottom-right
	draw_circle(Vector2(cx, b.position.y + 7.0), 3.2, Color("#0C1016"))
	draw_circle(Vector2(cx, b.position.y + 7.0), 1.4, Color("#34557A"))
	var led_col: Color = UiThemeFactory.GAMER_MAGENTA if is_gamer_mode else UiThemeFactory.EXCEL_MINT
	draw_circle(Vector2(b.end.x - 24.0, b.end.y - 10.0), 3.4, led_col)

	# Subtle monitor brand engraving at bottom center bezel
	var brand_txt: String = "SYNERGY-VIEW 365  •  144Hz"
	var bw: float = font.get_string_size(brand_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, Vector2(cx - bw * 0.5, b.end.y - 6.0), brand_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#60738A"))

	# Yellow Sticky Notes taped to left bezel (if room on sides)
	if b.position.x >= 88.0:
		var note1 := Rect2(b.position.x - 86.0, b.position.y + 38.0, 82.0, 68.0)
		draw_rect(note1, Color("#FDE47F"), true)
		draw_rect(note1, Color("#C9AE49"), false, 1.5)
		draw_string(font, Vector2(note1.position.x + 7.0, note1.position.y + 19.0), "HOLD", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#241E0F"))
		draw_string(font, Vector2(note1.position.x + 7.0, note1.position.y + 34.0), "[SPACE]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#991B62"))
		draw_string(font, Vector2(note1.position.x + 7.0, note1.position.y + 52.0), "= ROAST!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#241E0F"))

		var note2 := Rect2(b.position.x - 86.0, b.position.y + 120.0, 82.0, 68.0)
		draw_rect(note2, Color("#B7F5D0"), true)
		draw_rect(note2, Color("#56B881"), false, 1.5)
		draw_string(font, Vector2(note2.position.x + 7.0, note2.position.y + 19.0), "RELEASE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#10281B"))
		draw_string(font, Vector2(note2.position.x + 7.0, note2.position.y + 34.0), "[SPACE]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#156B3D"))
		draw_string(font, Vector2(note2.position.x + 7.0, note2.position.y + 52.0), "= EXCEL!", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#10281B"))


func _draw_rearview_mirror(bezel: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font
	var mw: float = 108.0
	var mh: float = 52.0
	var mr := Rect2(bezel.end.x - mw + 16.0, bezel.position.y - 24.0, mw, mh)

	var ring_col: Color = UiThemeFactory.EXCEL_MINT
	var mirror_txt: String = "CLEAR"
	if boss_state == "approaching":
		ring_col = UiThemeFactory.ACCENT_AMBER if int(_time * 10.0) % 2 == 0 else UiThemeFactory.ACCENT_CORAL
		mirror_txt = "FOOTSTEPS!"
	elif boss_state == "inspecting":
		ring_col = UiThemeFactory.ACCENT_CORAL
		mirror_txt = "BEHIND YOU!"
	elif boss_state == "departing":
		ring_col = UiThemeFactory.GAMER_CYAN
		mirror_txt = "LEAVING"

	# Mounting bracket arm
	draw_line(Vector2(mr.position.x + 22.0, mr.end.y), Vector2(mr.position.x + 14.0, bezel.position.y + 6.0), Color("#586B82"), 4.0)

	# Curved mirror body
	draw_rect(mr, Color("#0E151E"), true)
	draw_rect(mr, ring_col, false, 2.5)

	# Radar distance arc inside mirror
	var radar_c := Vector2(mr.position.x + mr.size.x * 0.5, mr.end.y - 15.0)
	draw_arc(radar_c, 18.0, PI, TAU, 16, Color(ring_col.r, ring_col.g, ring_col.b, 0.28), 1.5)
	draw_arc(radar_c, 10.0, PI, TAU, 16, Color(ring_col.r, ring_col.g, ring_col.b, 0.40), 1.5)

	if boss_state == "approaching" or boss_state == "inspecting" or boss_state == "departing":
		var dot_y: float = lerpf(mr.position.y + 8.0, radar_c.y - 4.0, boss_approach)
		var dot_r: float = lerpf(3.2, 6.2, boss_approach)
		draw_circle(Vector2(radar_c.x, dot_y), dot_r, ring_col)

	var tw: float = font.get_string_size(mirror_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	draw_string(font, Vector2(mr.position.x + (mr.size.x - tw) * 0.5, mr.end.y - 4.0), mirror_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ring_col)


# ===========================================================================
# 4A) Monitor Screen: EXCEL SPREADSHEET CHAMPION 365 (Space Released)
# ===========================================================================

func _draw_excel_screen(s: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font

	# Clean bright spreadsheet canvas
	draw_rect(s, Color("#FFFFFF"), true)

	# 1) Emerald Excel Title Bar (30px)
	var tb := Rect2(s.position.x, s.position.y, s.size.x, 30.0)
	draw_rect(tb, UiThemeFactory.EXCEL_GREEN, true)
	draw_string(font, Vector2(tb.position.x + 14.0, tb.position.y + 20.0), "X   Excel Spreadsheet Champion 365  —  Q4_Synergy_Final_v9.xlsx  [AutoSave ON]", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#FFFFFF"))
	# Window dots right
	draw_string(font, Vector2(tb.end.x - 62.0, tb.position.y + 19.0), "—   □   ×", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 1.0, 1.0, 0.80))

	# 2) Ribbon Strip + Formula Bar (48px total)
	var rib := Rect2(s.position.x, tb.end.y, s.size.x, 24.0)
	draw_rect(rib, Color("#F1F5F3"), true)
	draw_line(Vector2(rib.position.x, rib.end.y), Vector2(rib.end.x, rib.end.y), Color("#D5DFD9"), 1.0)
	draw_string(font, Vector2(rib.position.x + 14.0, rib.position.y + 16.0), "File    Home    Insert    Formulas    Data    Review    View", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#33443C"))

	# Right side of ribbon: Boss Inspection Quota OR Esports Match Alert pill
	if boss_state == "inspecting":
		var q_txt: String = "BOSS AUDIT QUOTA: %d / %d COMPLETE — KEEP TYPING!" % [boss_quota_done, boss_quota_need]
		var qw: float = font.get_string_size(q_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var q_rect := Rect2(rib.end.x - qw - 24.0, rib.position.y + 3.0, qw + 18.0, 18.0)
		draw_rect(q_rect, Color("#1D6F42"), true)
		draw_string(font, Vector2(q_rect.position.x + 9.0, q_rect.position.y + 13.0), q_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiThemeFactory.ACCENT_GOLD)
	else:
		var m_txt: String = "GAME TAB MINIMIZED • ENEMY MORALE: %d%%" % int(round((enemy_morale / maxf(1.0, enemy_morale_max)) * 100.0))
		var mw: float = font.get_string_size(m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		var m_rect := Rect2(rib.end.x - mw - 22.0, rib.position.y + 3.0, mw + 16.0, 18.0)
		draw_rect(m_rect, Color("#E4EFE9"), true)
		draw_rect(m_rect, Color("#9CC4AE"), false, 1.0)
		draw_string(font, Vector2(m_rect.position.x + 8.0, m_rect.position.y + 13.0), m_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#1F5A3B"))

	# Formula bar
	var fbar := Rect2(s.position.x, rib.end.y, s.size.x, 24.0)
	draw_rect(fbar, Color("#FAFCFB"), true)
	draw_line(Vector2(fbar.position.x, fbar.end.y), Vector2(fbar.end.x, fbar.end.y), Color("#CFD9D3"), 1.0)
	draw_rect(Rect2(fbar.position.x + 8.0, fbar.position.y + 3.0, 48.0, 18.0), Color("#FFFFFF"), true)
	draw_rect(Rect2(fbar.position.x + 8.0, fbar.position.y + 3.0, 48.0, 18.0), Color("#C2CEC7"), false, 1.0)
	var cell_ref: String = "C%d" % (excel_active_row + 2)
	draw_string(font, Vector2(fbar.position.x + 22.0, fbar.position.y + 16.0), cell_ref, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#24312A"))
	draw_string(font, Vector2(fbar.position.x + 68.0, fbar.position.y + 16.0), "fx", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiThemeFactory.EXCEL_GREEN)
	draw_string(font, Vector2(fbar.position.x + 92.0, fbar.position.y + 16.0), excel_formula, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#1D2A23"))

	# 3) Spreadsheet Data Table (Left 68%) + Embedded Q4 Revenue Bar Chart (Right 30%)
	var grid_top: float = fbar.end.y
	var prompt_h: float = 96.0
	var footer_h: float = 24.0
	var grid_h: float = maxf(130.0, s.end.y - prompt_h - footer_h - grid_top - 8.0)

	var table_w: float = s.size.x * 0.67
	var col_widths: PackedFloat32Array = PackedFloat32Array([36.0, table_w * 0.20, table_w * 0.24, table_w * 0.24, table_w * 0.16, table_w - 36.0 - table_w * 0.84])
	var col_headers: Array[String] = ["", "A  Dept", "B  KPI Metric", "C  Formula", "D  Q4 Value", "E  YoY Δ"]

	var header_h: float = 22.0
	var row_h: float = (grid_h - header_h) / float(_excel_rows.size())

	# Column header background
	draw_rect(Rect2(s.position.x, grid_top, table_w, header_h), Color("#EBF1EE"), true)
	var cx: float = s.position.x
	for ci in range(col_widths.size()):
		draw_rect(Rect2(cx, grid_top, col_widths[ci], header_h), Color("#CFDAD4"), false, 1.0)
		draw_string(font, Vector2(cx + 8.0, grid_top + 15.0), col_headers[ci], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#3B4D44"))
		cx += col_widths[ci]

	# Spreadsheet Rows
	for ri in range(_excel_rows.size()):
		var ry: float = grid_top + header_h + float(ri) * row_h
		var row: Dictionary = _excel_rows[ri]
		var is_active: bool = (ri == excel_active_row)
		var is_flashing: bool = (ri == _cell_flash_row and _cell_flash_timer > 0.0)

		var row_bg: Color = Color("#FFFFFF") if ri % 2 == 0 else Color("#F7FAF8")
		if is_active:
			row_bg = Color("#E6F7EE")
		if is_flashing:
			row_bg = row_bg.lerp(Color("#8BF0BA"), clampf(_cell_flash_timer, 0.0, 0.65))
		draw_rect(Rect2(s.position.x, ry, table_w, row_h), row_bg, true)

		# Row index cell
		draw_rect(Rect2(s.position.x, ry, col_widths[0], row_h), Color("#EBF1EE"), true)
		var cells: Array[String] = [
			str(ri + 2),
			str(row["dept"]),
			str(row["metric"]),
			str(row["formula"]),
			str(row["val"]),
			str(row["delta"]),
		]
		var cell_x: float = s.position.x
		for ci in range(col_widths.size()):
			draw_rect(Rect2(cell_x, ry, col_widths[ci], row_h), Color("#DDE6E0"), false, 1.0)
			var txt_col: Color = Color("#1F2A24")
			if ci == 0:
				txt_col = Color("#607268")
			elif ci == 3:
				txt_col = Color("#2C6E49")
			elif ci == 5:
				txt_col = Color("#15803D")
			var display_s: String = cells[ci]
			if is_active and ci == 2:
				display_s = excel_prompt.substr(0, mini(excel_cursor, excel_prompt.length())) + "_"
				txt_col = UiThemeFactory.EXCEL_GREEN
			draw_string(font, Vector2(cell_x + 8.0, ry + row_h * 0.68), display_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, txt_col)

			# Bright Excel green selection outline on active KPI Metric cell!
			if is_active and ci == 2:
				draw_rect(Rect2(cell_x + 1.0, ry + 1.0, col_widths[ci] - 2.0, row_h - 2.0), UiThemeFactory.EXCEL_GREEN_BRIGHT, false, 2.5)
				draw_rect(Rect2(cell_x + col_widths[ci] - 6.0, ry + row_h - 6.0, 6.0, 6.0), UiThemeFactory.EXCEL_GREEN, true)
			cell_x += col_widths[ci]

	# Embedded Live "Q4 SYNERGY REVENUE CHART" on the right side
	var chart_r := Rect2(s.position.x + table_w + 12.0, grid_top + 6.0, s.size.x - table_w - 22.0, grid_h - 12.0)
	draw_rect(chart_r, Color("#F8FBF9"), true)
	draw_rect(chart_r, Color("#CBD9D0"), false, 1.5)
	draw_string(font, Vector2(chart_r.position.x + 12.0, chart_r.position.y + 18.0), "Q4 SYNERGY REVENUE (LIVE)", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#1D5C39"))

	var plot := Rect2(chart_r.position.x + 14.0, chart_r.position.y + 28.0, chart_r.size.x - 28.0, chart_r.size.y - 48.0)
	for gi in range(4):
		var gy: float = plot.position.y + plot.size.y * (float(gi) / 3.0)
		draw_line(Vector2(plot.position.x, gy), Vector2(plot.end.x, gy), Color("#E1EAE4"), 1.0)

	var bar_gap: float = 8.0
	var bar_w: float = (plot.size.x - bar_gap * float(_chart_bars.size() + 1)) / float(_chart_bars.size())
	var q_labels: Array[String] = ["JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	for bi in range(_chart_bars.size()):
		var bh: float = plot.size.y * clampf(_chart_bars[bi], 0.08, 1.0)
		var bx: float = plot.position.x + bar_gap + float(bi) * (bar_w + bar_gap)
		var by: float = plot.end.y - bh
		var b_col: Color = UiThemeFactory.EXCEL_GREEN_BRIGHT if bi == _chart_bars.size() - 1 else Color("#34A86B")
		draw_rect(Rect2(bx, by, bar_w, bh), b_col, true)
		draw_string(font, Vector2(bx + 2.0, plot.end.y + 13.0), q_labels[bi], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#566A5F"))

	# 4) FOCAL TYPING BOX (Exact same vertical slot as Pro Gamer Mode!)
	var prompt_r := Rect2(s.position.x + 14.0, s.end.y - prompt_h - footer_h - 4.0, s.size.x - 28.0, prompt_h)
	_draw_typing_prompt_box(prompt_r, false)

	# 5) Bottom Excel Sheet Tabs Strip (24px)
	var foot := Rect2(s.position.x, s.end.y - footer_h, s.size.x, footer_h)
	draw_rect(foot, Color("#E9F0EC"), true)
	draw_line(Vector2(foot.position.x, foot.position.y), Vector2(foot.end.x, foot.position.y), Color("#C9D6CE"), 1.0)
	draw_rect(Rect2(foot.position.x + 12.0, foot.position.y, 118.0, footer_h - 2.0), Color("#FFFFFF"), true)
	draw_line(Vector2(foot.position.x + 12.0, foot.end.y - 2.0), Vector2(foot.position.x + 130.0, foot.end.y - 2.0), UiThemeFactory.EXCEL_GREEN, 3.0)
	draw_string(font, Vector2(foot.position.x + 24.0, foot.position.y + 16.0), "Q4_Forecast", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiThemeFactory.EXCEL_GREEN)
	draw_string(font, Vector2(foot.position.x + 146.0, foot.position.y + 16.0), "Pivot_Tables    Budget_2026    Definitely_Not_Games", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#5B6F64"))
	var hint_r: String = "HOLD [SPACE] TO ALT-TAB TO ESPORTS MATCH" if boss_state == "away" else "KEEP [SPACE] RELEASED & TYPE EXCEL!"
	var hw: float = font.get_string_size(hint_r, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(font, Vector2(foot.end.x - hw - 14.0, foot.position.y + 16.0), hint_r, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiThemeFactory.EXCEL_GREEN)


# ===========================================================================
# 4B) Monitor Screen: HYPER VALOR LEGENDS ESPORTS ARENA (Space Held)
# ===========================================================================

func _draw_esports_screen(s: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font

	# Deep cyber esports backdrop
	draw_rect(s, UiThemeFactory.GAMER_BG, true)

	# 1) Neon Esports Match Header (38px)
	var hb := Rect2(s.position.x, s.position.y, s.size.x, 38.0)
	draw_rect(hb, Color("#12112B"), true)
	draw_line(Vector2(hb.position.x, hb.end.y), Vector2(hb.end.x, hb.end.y), UiThemeFactory.GAMER_MAGENTA.lerp(UiThemeFactory.GAMER_CYAN, 0.5), 2.0)

	# Live red pulse dot + Match Title
	var live_pulse: float = 0.6 + 0.4 * sin(_time * 8.0)
	draw_circle(Vector2(hb.position.x + 18.0, hb.position.y + 19.0), 5.0, Color(1.0, 0.22, 0.30, live_pulse))
	draw_string(font, Vector2(hb.position.x + 30.0, hb.position.y + 23.0), "HYPER VALOR LEGENDS  •  %s  •  LIVE %s" % [match_stage_label, viewers_label], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiThemeFactory.GAMER_CYAN)

	# Enemy Team Morale Health Bar (Right half of header)
	var bar_w: float = minf(360.0, s.size.x * 0.38)
	var bar_r := Rect2(hb.end.x - bar_w - 14.0, hb.position.y + 9.0, bar_w, 20.0)
	var morale_ratio: float = clampf(enemy_morale / maxf(1.0, enemy_morale_max), 0.0, 1.0)
	draw_rect(bar_r, Color("#1D132C"), true)
	var fill_col: Color = UiThemeFactory.ACCENT_CORAL.lerp(UiThemeFactory.GAMER_MAGENTA, 1.0 - morale_ratio)
	draw_rect(Rect2(bar_r.position.x + 1.0, bar_r.position.y + 1.0, (bar_r.size.x - 2.0) * morale_ratio, bar_r.size.y - 2.0), fill_col, true)
	draw_rect(bar_r, UiThemeFactory.GAMER_MAGENTA, false, 1.5)
	var m_lbl: String = "%s MORALE: %d%%" % [enemy_team_name.to_upper(), int(ceil(morale_ratio * 100.0))]
	var mlw: float = font.get_string_size(m_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(font, Vector2(bar_r.position.x + (bar_r.size.x - mlw) * 0.5, bar_r.position.y + 14.0), m_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#FFFFFF"))

	# 2) Upper Stage: Live 5v5 Battleground (Left 61%) + Live ALL-CHAT Sidebar (Right 37%)
	var prompt_h: float = 96.0
	var footer_h: float = 24.0
	var stage_top: float = hb.end.y + 8.0
	var stage_h: float = maxf(130.0, s.end.y - prompt_h - footer_h - stage_top - 10.0)

	var arena_r := Rect2(s.position.x + 14.0, stage_top, s.size.x * 0.60, stage_h)
	var chat_r := Rect2(arena_r.end.x + 10.0, stage_top, s.end.x - arena_r.end.x - 24.0, stage_h)

	_draw_esports_battlefield(arena_r)
	_draw_esports_chat_sidebar(chat_r)

	# 3) URGENT BOSS WARNING BANNER inside Gamer Mode if Boss is approaching or inspecting!
	if boss_state == "approaching" or boss_state == "inspecting":
		var warn_h: float = 30.0
		var wr := Rect2(arena_r.position.x + 12.0, arena_r.position.y + 8.0, s.size.x - 52.0, warn_h)
		var blink: bool = int(_time * 12.0) % 2 == 0
		var wbg: Color = Color(0.75, 0.08, 0.16, 0.92) if (boss_state == "inspecting" or blink) else Color(0.65, 0.34, 0.04, 0.92)
		draw_rect(wr, wbg, true)
		draw_rect(wr, Color("#FFFFFF"), false, 2.0)
		var wtxt: String = "🚨 BOSS IS RIGHT BEHIND YOU!! RELEASE [SPACE] IMMEDIATELY!!" if boss_state == "inspecting" else "⚠ FOOTSTEPS APPROACHING!! LET GO OF [SPACE] NOW!!"
		var wtw: float = font.get_string_size(wtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string(font, Vector2(wr.position.x + (wr.size.x - wtw) * 0.5, wr.position.y + 20.0), wtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#FFFFFF"))

	# 4) FOCAL TYPING BOX (Exact same vertical slot as Excel Mode!)
	var prompt_r := Rect2(s.position.x + 14.0, s.end.y - prompt_h - footer_h - 4.0, s.size.x - 28.0, prompt_h)
	_draw_typing_prompt_box(prompt_r, true)

	# 5) Bottom Esports Status Strip (24px)
	var foot := Rect2(s.position.x, s.end.y - footer_h, s.size.x, footer_h)
	draw_rect(foot, Color("#110E26"), true)
	draw_line(Vector2(foot.position.x, foot.position.y), Vector2(foot.end.x, foot.position.y), Color("#2E2657"), 1.0)
	draw_string(font, Vector2(foot.position.x + 14.0, foot.position.y + 16.0), "KEEP HOLDING [SPACE] & TYPE LETTERS (SPACES AUTO-SKIP!)   •   COMBO: x%.2f   •   %d WPM" % [combo_mult, live_wpm], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiThemeFactory.GAMER_CYAN)
	var shield_txt: String = "TYPO SHIELDS: %d" % typo_shields_left if typo_shields_left > 0 else "RELEASE [SPACE] WHEN BOSS APPROACHES!"
	var sw: float = font.get_string_size(shield_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	draw_string(font, Vector2(foot.end.x - sw - 14.0, foot.position.y + 16.0), shield_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiThemeFactory.GAMER_GOLD)


func _draw_esports_battlefield(r: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_rect(r, Color("#0D0F24"), true)
	draw_rect(r, Color("#2A3060"), false, 1.5)

	# Cyber perspective grid lines
	for gx in range(1, 9):
		var x: float = r.position.x + r.size.x * (float(gx) / 9.0)
		draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color(0.18, 0.24, 0.46, 0.32), 1.0)
	for gy in range(1, 6):
		var y: float = r.position.y + r.size.y * (float(gy) / 6.0)
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0.18, 0.24, 0.46, 0.32), 1.0)

	# Center clash arena ring
	var mid := r.get_center()
	draw_arc(mid, minf(r.size.x, r.size.y) * 0.28, 0.0, TAU, 32, Color(0.22, 0.85, 1.0, 0.16), 2.0)

	# Allied Blue Nexus (left) & Enemy Red Nexus (right)
	var ally_nex := Vector2(r.position.x + 26.0, mid.y)
	var enemy_nex := Vector2(r.end.x - 26.0, mid.y)
	draw_circle(ally_nex, 16.0, Color(0.14, 0.72, 0.96, 0.28))
	draw_circle(ally_nex, 9.0, UiThemeFactory.GAMER_CYAN)
	draw_circle(enemy_nex, 16.0, Color(1.0, 0.24, 0.38, 0.28))
	draw_circle(enemy_nex, 9.0, UiThemeFactory.ACCENT_CORAL)

	# Draw projectiles & Roast Rockets
	for b in _bolts:
		var t: float = clampf(float(b["t"]), 0.0, 1.0)
		var f_uv: Vector2 = b["from"] as Vector2
		var t_uv: Vector2 = b["to"] as Vector2
		var p_from := Vector2(r.position.x + f_uv.x * r.size.x, r.position.y + f_uv.y * r.size.y)
		var p_to := Vector2(r.position.x + t_uv.x * r.size.x, r.position.y + t_uv.y * r.size.y)
		var cur := p_from.lerp(p_to, t)
		var tail := p_from.lerp(p_to, maxf(0.0, t - (0.28 if bool(b["heavy"]) else 0.16)))
		var bcol: Color = b["color"] as Color
		if bool(b["heavy"]):
			draw_line(tail, cur, bcol, 6.0)
			draw_circle(cur, 8.5, UiThemeFactory.GAMER_GOLD)
			draw_arc(cur, 14.0 + sin(_time * 24.0) * 3.0, 0.0, TAU, 16, bcol, 2.0)
		else:
			draw_line(tail, cur, bcol, 2.5)
			draw_circle(cur, 3.0, Color("#FFFFFF"))

	# Draw 5 Allied Heroes
	for i in range(_allies.size()):
		var a: Dictionary = _allies[i]
		var uv: Vector2 = a["base_uv"] as Vector2
		var ph: float = float(a["phase"])
		var p := Vector2(
			r.position.x + uv.x * r.size.x + sin(_time * 2.4 + ph) * 9.0,
			r.position.y + uv.y * r.size.y + cos(_time * 2.0 + ph) * 7.0
		)
		var fl: float = float(a["flash"])
		var col: Color = UiThemeFactory.GAMER_GOLD if i == 0 else UiThemeFactory.GAMER_CYAN
		draw_circle(p, 14.0 + fl * 5.0, Color(col.r, col.g, col.b, 0.24 + fl * 0.30))
		draw_circle(p, 8.5, col.lightened(fl * 0.45))
		if i == 0:
			draw_string(font, Vector2(p.x - 14.0, p.y - 14.0), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, UiThemeFactory.GAMER_GOLD)

	# Draw 5 Enemy Heroes (with live TILT shake + rage markers!)
	for i in range(_enemies.size()):
		var e: Dictionary = _enemies[i]
		var uv: Vector2 = e["base_uv"] as Vector2
		var ph: float = float(e["phase"])
		var tilt: float = float(e["tilt"])
		var fl: float = float(e["flash"])
		var jitter := Vector2(sin(_time * 36.0 + ph) * 4.0 * tilt, cos(_time * 30.0 + ph) * 3.0 * tilt)
		var p := Vector2(
			r.position.x + uv.x * r.size.x + sin(_time * 2.1 + ph) * 8.0,
			r.position.y + uv.y * r.size.y + cos(_time * 1.9 + ph) * 6.0
		) + jitter

		var base_c: Color = UiThemeFactory.ACCENT_CORAL if tilt < 0.5 else Color("#FF2A7A")
		draw_circle(p, 13.0 + fl * 7.0, Color(base_c.r, base_c.g, base_c.b, 0.24 + fl * 0.40))
		# Diamond enemy marker
		var rad: float = 9.0
		var poly := PackedVector2Array([
			Vector2(p.x, p.y - rad),
			Vector2(p.x + rad, p.y),
			Vector2(p.x, p.y + rad),
			Vector2(p.x - rad, p.y),
		])
		draw_colored_polygon(poly, base_c.lightened(fl * 0.55))
		if tilt >= 0.5:
			draw_string(font, Vector2(p.x - 20.0, p.y - 13.0), "TILTED!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, UiThemeFactory.ACCENT_GOLD)

	# Corner arena caption
	draw_string(font, Vector2(r.position.x + 10.0, r.end.y - 8.0), "5v5 GRAND ARENA  •  TYPE INSULTS TO TILT ENEMY SQUAD!", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#8898C6"))


func _draw_esports_chat_sidebar(r: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_rect(r, Color("#101028"), true)
	draw_rect(r, Color("#332D66"), false, 1.5)

	draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 24.0), Color("#1A183D"), true)
	draw_string(font, Vector2(r.position.x + 10.0, r.position.y + 16.0), "ALL-CHAT FEED  •  LIVE TILT LOG", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiThemeFactory.GAMER_MAGENTA)

	var y_cur: float = r.position.y + 38.0
	var max_chars: int = maxi(22, int((r.size.x - 20.0) / 6.8))
	for msg in _chat_log:
		if y_cur > r.end.y - 12.0:
			break
		var kind: String = str(msg["kind"])
		var sender: String = str(msg["sender"])
		var text: String = str(msg["text"])
		var s_col: Color = UiThemeFactory.GAMER_CYAN if kind == "you" else (UiThemeFactory.ACCENT_CORAL if kind == "enemy" else UiThemeFactory.GAMER_GOLD)
		var full_line: String = "[%s] %s" % [sender, text]
		if full_line.length() > max_chars:
			full_line = full_line.substr(0, max_chars - 2) + ".."
		draw_string(font, Vector2(r.position.x + 10.0, y_cur), full_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, s_col)
		y_cur += 21.0


# ===========================================================================
# 4C) Unified Focal Typing Prompt Box (Exact Same Position in BOTH Modes!)
# ===========================================================================

func _draw_typing_prompt_box(r: Rect2, gamer_mode: bool) -> void:
	var font: Font = ThemeDB.fallback_font
	var shake_x: float = sin(_time * 85.0) * 6.0 * _typo_shake

	var box := Rect2(r.position.x + shake_x, r.position.y, r.size.x, r.size.y)
	var bg_col: Color = Color("#141230") if gamer_mode else Color("#F1FAF5")
	var border_col: Color = UiThemeFactory.GAMER_CYAN if gamer_mode else UiThemeFactory.EXCEL_GREEN_BRIGHT
	if _typo_flash > 0.15:
		border_col = UiThemeFactory.ACCENT_CORAL

	draw_rect(box, bg_col, true)
	draw_rect(box, border_col, false, 2.5)

	# Prompt Header Row
	var header_l: String = "[ALL CHAT] TYPE INSULT TO ROAST ENEMY:" if gamer_mode else "[EXCEL CELL %s] TYPE SPREADSHEET ENTRY:" % ("C%d" % (excel_active_row + 2))
	var header_col: Color = UiThemeFactory.GAMER_MAGENTA if gamer_mode else UiThemeFactory.EXCEL_GREEN
	draw_string(font, Vector2(box.position.x + 16.0, box.position.y + 22.0), header_l, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, header_col)

	var prompt: String = gamer_prompt if gamer_mode else excel_prompt
	var cursor: int = gamer_cursor if gamer_mode else excel_cursor

	# Progress bar mini strip on top-right of typing box
	var total_chars: int = maxi(1, PromptBank.count_typable_chars(prompt))
	var typed_chars: int = 0
	for i in range(mini(cursor, prompt.length())):
		if PromptBank.is_typable_char(prompt.substr(i, 1)):
			typed_chars += 1
	var pct: float = clampf(float(typed_chars) / float(total_chars), 0.0, 1.0)
	var pb := Rect2(box.end.x - 168.0, box.position.y + 10.0, 152.0, 12.0)
	draw_rect(pb, Color("#24204D") if gamer_mode else Color("#D4E9DC"), true)
	draw_rect(Rect2(pb.position.x, pb.position.y, pb.size.x * pct, pb.size.y), border_col, true)

	# Start-of-shift friendly prompt overlay before first keypress
	if not shift_started and not demo_mode:
		var start_msg: String = "HOLD [SPACE] TO GAME & ROAST  —  OR START TYPING EXCEL TO BEGIN SHIFT!"
		var smw: float = font.get_string_size(start_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(font, Vector2(box.position.x + (box.size.x - smw) * 0.5, box.position.y + 62.0), start_msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiThemeFactory.EXCEL_GREEN)
		return

	# Character-by-character crisp centered rendering (auto-scales font so long insults never clip!)
	var fs: int = 26
	if prompt.length() > 36:
		fs = 20
	elif prompt.length() > 26:
		fs = 23

	# Measure total advance width and shrink font if viewport is narrow
	var total_w: float = 0.0
	var char_widths: PackedFloat32Array = PackedFloat32Array()
	char_widths.resize(prompt.length())
	var max_text_w: float = box.size.x - 36.0
	while fs >= 13:
		total_w = 0.0
		for i in range(prompt.length()):
			var ch_m: String = prompt.substr(i, 1)
			var cw_m: float = font.get_string_size(ch_m, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + (3.0 if ch_m != " " else 6.0)
			char_widths[i] = cw_m
			total_w += cw_m
		if total_w <= max_text_w or fs == 13:
			break
		fs -= 1

	var draw_x: float = box.position.x + (box.size.x - total_w) * 0.5
	var base_y: float = box.position.y + 68.0
	var cur_idx: int = PromptBank.advance_past_non_typable(prompt, cursor)

	for i in range(prompt.length()):
		var ch: String = prompt.substr(i, 1)
		var cw: float = char_widths[i]
		if ch == " ":
			# Draw a super subtle word-gap dot so player sees spaces auto-skip!
			var dot_col: Color = Color(0.45, 0.55, 0.80, 0.25) if gamer_mode else Color(0.35, 0.55, 0.45, 0.25)
			draw_circle(Vector2(draw_x + cw * 0.45, base_y - 7.0), 2.0, dot_col)
			draw_x += cw
			continue

		if i < cur_idx:
			# Already typed!
			var done_col: Color = UiThemeFactory.GAMER_CYAN if gamer_mode else UiThemeFactory.EXCEL_GREEN_BRIGHT
			draw_string(font, Vector2(draw_x + 1.0, base_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, done_col)
		elif i == cur_idx:
			# Current target letter — bright pulsing pill highlight!
			var pill_col: Color = UiThemeFactory.ACCENT_CORAL if _typo_flash > 0.15 else (UiThemeFactory.GAMER_MAGENTA if gamer_mode else UiThemeFactory.EXCEL_GREEN)
			var pulse_pad: float = 2.0 + 1.5 * sin(_time * 12.0)
			var pill := Rect2(draw_x - 3.0, base_y - float(fs) - 1.0 - pulse_pad * 0.3, cw + 5.0, float(fs) + 9.0)
			draw_rect(pill, pill_col, true)
			draw_rect(pill, Color("#FFFFFF"), false, 1.6)
			draw_string(font, Vector2(draw_x + 1.0, base_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#FFFFFF"))
		else:
			# Remaining letters
			var rem_col: Color = Color("#DCE6FF") if gamer_mode else Color("#1D2922")
			draw_string(font, Vector2(draw_x + 1.0, base_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, rem_col)

		draw_x += cw

	# Subtle reminder below prompt
	var sub: String = "Spaces auto-skip — keep thumb on [SPACE]!" if gamer_mode else "No [SPACE] needed — type letters fast!"
	var sub_w: float = font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	var sub_col: Color = Color("#7A84B8") if gamer_mode else Color("#5C7868")
	draw_string(font, Vector2(box.position.x + (box.size.x - sub_w) * 0.5, box.end.y - 7.0), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, sub_col)


# ===========================================================================
# 5) Bottom Desk Surface & Interactive Mechanical Spacebar Visualizer
# ===========================================================================

func _draw_desk_and_keyboard(r: Rect2) -> void:
	var font: Font = ThemeDB.fallback_font

	# Desk tabletop surface
	draw_rect(r, Color("#151B23"), true)
	draw_line(Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Color("#2D3A4A"), 2.0)

	# Desk mat under keyboard
	var mat_w: float = minf(700.0, r.size.x - 160.0)
	var mat := Rect2((r.size.x - mat_w) * 0.5, r.position.y + 6.0, mat_w, r.size.y - 10.0)
	draw_rect(mat, Color("#0D1219"), true)
	var mat_rim: Color = UiThemeFactory.GAMER_CYAN.lerp(UiThemeFactory.GAMER_MAGENTA, 0.5 + 0.5 * sin(_time * 3.0)) if is_gamer_mode else Color("#2B3B4B")
	draw_rect(mat, mat_rim, false, 1.8)

	# Mini reactive QWERTY letter keys strip centered above the giant Spacebar
	var key_y: float = mat.position.y + 7.0
	var all_rows: Array[String] = [QWERTY_ROW_1, QWERTY_ROW_2, QWERTY_ROW_3]
	var kw: float = 21.0
	var kh: float = 13.0
	var kgap: float = 3.0
	var total_strip_w: float = 26.0 * (kw + kgap) + 14.0 - kgap
	var row_x_start: float = mat.position.x + maxf(16.0, (mat.size.x - total_strip_w) * 0.5)
	var cursor_x: float = row_x_start
	for row_str in all_rows:
		for i in range(row_str.length()):
			var ch: String = row_str.substr(i, 1)
			var fl: float = float(_key_flashes.get(ch, 0.0))
			var k_col: Color = Color("#1B2432")
			if fl > 0.01:
				var glow: Color = UiThemeFactory.GAMER_CYAN if is_gamer_mode else UiThemeFactory.EXCEL_MINT
				k_col = k_col.lerp(glow, fl)
			if cursor_x + kw < mat.end.x - 18.0:
				draw_rect(Rect2(cursor_x, key_y, kw, kh), k_col, true)
				draw_rect(Rect2(cursor_x, key_y, kw, kh), Color("#344459"), false, 1.0)
				draw_string(font, Vector2(cursor_x + 6.0, key_y + 10.0), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#B4C4D8") if fl < 0.2 else Color("#0B1016"))
			cursor_x += kw + kgap
		cursor_x += 7.0

	# GIANT MECHANICAL SPACEBAR!
	var sb_w: float = minf(480.0, mat.size.x - 60.0)
	var sb_h: float = maxf(32.0, mat.size.y - 34.0)
	var press_offset: float = 4.0 if is_gamer_mode else 0.0
	var sb_rect := Rect2((r.size.x - sb_w) * 0.5, mat.position.y + 25.0 + press_offset, sb_w, sb_h - 4.0)

	# Keycap base shadow when unpressed
	if not is_gamer_mode:
		draw_rect(Rect2(sb_rect.position.x, sb_rect.position.y + 4.0, sb_rect.size.x, sb_rect.size.y), Color("#0A0F14"), true)
	else:
		# RGB neon underglow spill around held spacebar!
		draw_rect(Rect2(sb_rect.position.x - 4.0, sb_rect.position.y - 3.0, sb_rect.size.x + 8.0, sb_rect.size.y + 6.0), Color(0.22, 0.88, 1.0, 0.25), true)

	var sb_bg: Color = Color("#1F1B4A") if is_gamer_mode else Color("#1D3329")
	var sb_border: Color = UiThemeFactory.GAMER_CYAN if is_gamer_mode else UiThemeFactory.EXCEL_MINT
	draw_rect(sb_rect, sb_bg, true)
	draw_rect(sb_rect, sb_border, false, 2.2)

	var mode_verb: String = "TOGGLE" if GameState.toggle_space_mode else "HOLDING"
	var sb_lbl: String = "%s [SPACE]  •  PRO GAMER MODE (ROASTING!)" % mode_verb if is_gamer_mode else "[SPACE] RELEASED  •  EXCEL WORK MODE (SAFE)"
	var slw: float = font.get_string_size(sb_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, Vector2(sb_rect.position.x + (sb_rect.size.x - slw) * 0.5, sb_rect.position.y + sb_rect.size.y * 0.66), sb_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, sb_border.lightened(0.22))

	# Left desk item: Steaming Coffee Mug
	if mat.position.x > 84.0:
		var mc := Vector2(mat.position.x - 52.0, r.position.y + r.size.y * 0.56)
		draw_circle(mc, 22.0, Color("#263242"))
		draw_circle(mc, 17.0, Color("#3B2418"))
		draw_arc(mc, 22.0, 0.0, TAU, 24, Color("#D0DCE8"), 3.0)
		draw_rect(Rect2(mc.x + 19.0, mc.y - 5.0, 10.0, 10.0), Color("#D0DCE8"), false, 3.0)

	# Right desk item: Gaming Mouse (lights up RGB in Gamer Mode!)
	if r.size.x - mat.end.x > 84.0:
		var mx: float = mat.end.x + 34.0
		var my: float = r.position.y + 18.0
		var mouse_r := Rect2(mx, my, 34.0, 50.0)
		draw_rect(mouse_r, Color("#1C2430"), true)
		var m_rim: Color = UiThemeFactory.GAMER_MAGENTA if is_gamer_mode else Color("#4C5F75")
		draw_rect(mouse_r, m_rim, false, 2.0)
		draw_line(Vector2(mx + 17.0, my + 2.0), Vector2(mx + 17.0, my + 22.0), m_rim, 1.5)
		draw_rect(Rect2(mx + 14.0, my + 8.0, 6.0, 10.0), UiThemeFactory.GAMER_CYAN if is_gamer_mode else Color("#6C8096"), true)


# ===========================================================================
# 6) Particles & Floating Text Popups
# ===========================================================================

func _draw_particles() -> void:
	for p in _particles:
		var pos: Vector2 = p["pos"] as Vector2
		var col: Color = p["color"] as Color
		var rad: float = float(p["radius"])
		var a: float = clampf(float(p["life"]) / maxf(0.01, float(p["max_life"])), 0.0, 1.0)
		draw_circle(pos, rad * (0.4 + 0.6 * a), Color(col.r, col.g, col.b, a))


func _draw_popups() -> void:
	var font: Font = ThemeDB.fallback_font
	for pop in _popups:
		var txt: String = str(pop["text"])
		var pos: Vector2 = pop["pos"] as Vector2
		var col: Color = pop["color"] as Color
		var fsz: int = int(pop["size"])
		var a: float = clampf(float(pop["life"]) / maxf(0.01, float(pop["max_life"])), 0.0, 1.0)
		var tw: float = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
		var p_draw := Vector2(pos.x - tw * 0.5, pos.y)
		draw_string(font, p_draw + Vector2(1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.0, 0.0, 0.0, a * 0.78))
		draw_string(font, p_draw, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(col.r, col.g, col.b, a))
