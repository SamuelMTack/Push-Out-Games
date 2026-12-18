class_name StageCanvas
extends Control
## Upgraded 4K Interactive Animated Stage for D-Ark Knight Chronicles 3.
## Renders parallax environment skies, 8 skill dioramas (incl. Enchanting), hooded D-Ark Knight
## with gear colors + live floating Companion Pet, 18+ monster & dungeon boss silhouettes,
## shockwave rings, screen shake, level-up light pillars, rare drop banners, and D-Ark Overdrive lightning.

signal stage_clicked()

var view_mode: String = "auto"  # "combat", a skill_id, or "auto"
var preview_zone_id: String = "outskirts"
var preview_monster_id: String = "bog_ooze"

var _time: float = 0.0
var _skill_hit_shake: float = 0.0
var _screen_shake: float = 0.0
var _hero_lunge: float = 0.0
var _hero_hurt_flash: float = 0.0
var _monster_lunge: float = 0.0
var _monster_hit_flash: float = 0.0
var _overdrive_flash: float = 0.0
var _slash_arc_timer: float = 0.0
var _level_pillar_timer: float = 0.0
var _level_pillar_col: Color = UiTheme.ACCENT_GOLD
var _banner_text: String = ""
var _banner_col: Color = UiTheme.ACCENT_GOLD
var _banner_timer: float = 0.0

var _popups: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _ambient_motes: Array[Dictionary] = []


func _ready() -> void:
	custom_minimum_size = Vector2(340, 232)
	clip_contents = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for _i in range(20):
		_ambient_motes.append({
			"nx": randf(),
			"ny": randf(),
			"r": randf_range(1.2, 2.8),
			"spd": randf_range(0.015, 0.055),
			"phase": randf() * TAU,
		})
	GameState.click_pulse.connect(_on_click_pulse)
	GameState.action_completed.connect(_on_action_completed)
	GameState.combat_tick.connect(_on_combat_tick)
	GameState.skill_level_up.connect(_on_skill_level_up)
	GameState.rare_drop_banner.connect(_on_rare_drop_banner)


func _exit_tree() -> void:
	if GameState.click_pulse.is_connected(_on_click_pulse):
		GameState.click_pulse.disconnect(_on_click_pulse)
	if GameState.action_completed.is_connected(_on_action_completed):
		GameState.action_completed.disconnect(_on_action_completed)
	if GameState.combat_tick.is_connected(_on_combat_tick):
		GameState.combat_tick.disconnect(_on_combat_tick)
	if GameState.skill_level_up.is_connected(_on_skill_level_up):
		GameState.skill_level_up.disconnect(_on_skill_level_up)
	if GameState.rare_drop_banner.is_connected(_on_rare_drop_banner):
		GameState.rare_drop_banner.disconnect(_on_rare_drop_banner)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		stage_clicked.emit()
		accept_event()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_skill_hit_shake = maxf(0.0, _skill_hit_shake - delta * 5.0)
	_screen_shake = maxf(0.0, _screen_shake - delta * 4.5)
	_hero_lunge = maxf(0.0, _hero_lunge - delta * 5.5)
	_hero_hurt_flash = maxf(0.0, _hero_hurt_flash - delta * 4.0)
	_monster_lunge = maxf(0.0, _monster_lunge - delta * 5.5)
	_monster_hit_flash = maxf(0.0, _monster_hit_flash - delta * 5.0)
	_overdrive_flash = maxf(0.0, _overdrive_flash - delta * 2.2)
	_slash_arc_timer = maxf(0.0, _slash_arc_timer - delta * 6.5)
	_level_pillar_timer = maxf(0.0, _level_pillar_timer - delta * 0.9)
	_banner_timer = maxf(0.0, _banner_timer - delta)

	for m in _ambient_motes:
		m["ny"] = float(m["ny"]) - float(m["spd"]) * delta
		if float(m["ny"]) < -0.05:
			m["ny"] = 0.80
			m["nx"] = randf()

	for i in range(_popups.size() - 1, -1, -1):
		var p: Dictionary = _popups[i]
		p["age"] = float(p["age"]) + delta
		p["pos"] = (p["pos"] as Vector2) + Vector2(float(p["vx"]), -42.0) * delta
		if float(p["age"]) >= float(p["life"]):
			_popups.remove_at(i)

	for i in range(_particles.size() - 1, -1, -1):
		var pt: Dictionary = _particles[i]
		pt["age"] = float(pt["age"]) + delta
		pt["pos"] = (pt["pos"] as Vector2) + (pt["vel"] as Vector2) * delta
		pt["vel"] = (pt["vel"] as Vector2) * pow(0.14, delta) + Vector2(0.0, 95.0 * delta)
		if float(pt["age"]) >= float(pt["life"]):
			_particles.remove_at(i)

	for i in range(_rings.size() - 1, -1, -1):
		var rg: Dictionary = _rings[i]
		rg["age"] = float(rg["age"]) + delta
		if float(rg["age"]) >= float(rg["life"]):
			_rings.remove_at(i)

	queue_redraw()


func _get_effective_mode() -> String:
	if view_mode == "auto":
		if GameState.in_combat:
			return "combat"
		if not GameState.active_skill_id.is_empty():
			return GameState.active_skill_id
		return "sanctuary"
	return view_mode


func _on_skill_level_up(skill_id: String, new_level: int) -> void:
	_level_pillar_timer = 1.6
	_level_pillar_col = GameData.get_skill(skill_id).get("color", UiTheme.ACCENT_GOLD)
	var sz: Vector2 = size
	if sz.x > 10.0:
		_spawn_ring(Vector2(sz.x * 0.35, sz.y * 0.56), _level_pillar_col, 85.0)
		_spawn_popup(Vector2(sz.x * 0.5, sz.y * 0.32), "LEVEL %d %s!" % [new_level, String(GameData.SKILLS[skill_id]["name"]).to_upper()], _level_pillar_col, 20)


func _on_rare_drop_banner(text: String, col: Color) -> void:
	_banner_text = text
	_banner_col = col
	_banner_timer = 3.2


func _on_click_pulse(payload: Dictionary) -> void:
	var mode: String = String(payload.get("mode", ""))
	var is_od: bool = bool(payload.get("is_overdrive", false))
	var lbl: String = String(payload.get("label", ""))
	var sz: Vector2 = size
	if sz.x <= 10.0 or sz.y <= 10.0:
		return

	if is_od:
		_overdrive_flash = 1.0
		_add_shake(1.0)

	var eff: String = _get_effective_mode()
	if eff == "combat" and mode == "combat":
		_hero_lunge = 1.0
		_monster_hit_flash = 1.0
		_slash_arc_timer = 1.0
		var target_pos := Vector2(sz.x * 0.72, sz.y * 0.48)
		var is_crit: bool = bool(payload.get("is_crit", false))
		if is_crit:
			_add_shake(0.45)
		var col: Color = UiTheme.ACCENT_GOLD if is_od else (UiTheme.ACCENT_CYAN if is_crit else Color("#C8A2FF"))
		_spawn_popup(target_pos + Vector2(randf_range(-24.0, 24.0), -26.0), lbl, col, 22 if is_od else 17)
		_spawn_burst(target_pos, col, 20 if is_od else 9)
		_spawn_ring(target_pos, col, 72.0 if is_od else 34.0)
	else:
		_skill_hit_shake = 1.0
		_slash_arc_timer = 1.0
		var center_pos := Vector2(sz.x * 0.5, sz.y * 0.48)
		var col: Color = UiTheme.ACCENT_GOLD if is_od else UiTheme.ACCENT_CYAN
		_spawn_popup(center_pos + Vector2(randf_range(-34.0, 34.0), -24.0), lbl, col, 20 if is_od else 15)
		_spawn_burst(center_pos, col, 18 if is_od else 8)
		_spawn_ring(center_pos, col, 68.0 if is_od else 30.0)


func _on_action_completed(skill_id: String, _action_id: String, payload: Dictionary) -> void:
	if _get_effective_mode() != skill_id:
		return
	var sz: Vector2 = size
	if sz.x <= 10.0:
		return
	_skill_hit_shake = 0.85
	var center := Vector2(sz.x * 0.5, sz.y * 0.44)
	var out_item: Dictionary = GameData.get_item(String(payload.get("output", "")))
	var qty: int = int(payload.get("qty", 1))
	var xp: int = int(round(float(payload.get("xp", 0.0))))
	_spawn_popup(center + Vector2(-46.0, -10.0), "+%d %s" % [qty, String(out_item.get("name", ""))], out_item.get("color", UiTheme.ACCENT_EMERALD), 14)
	_spawn_popup(center + Vector2(54.0, -28.0), "+%d XP" % xp, UiTheme.ACCENT_GOLD, 13)
	var bonus: String = String(payload.get("bonus", ""))
	if not bonus.is_empty():
		_spawn_popup(center + Vector2(0.0, -48.0), bonus, UiTheme.ACCENT_CYAN, 15)
	_spawn_burst(center, out_item.get("color", UiTheme.ACCENT_EMERALD), 9)


func _on_combat_tick(payload: Dictionary) -> void:
	if _get_effective_mode() != "combat":
		return
	var sz: Vector2 = size
	if sz.x <= 10.0:
		return
	var ev: String = String(payload.get("type", ""))
	var hero_pos := Vector2(sz.x * 0.27, sz.y * 0.52)
	var mon_pos := Vector2(sz.x * 0.72, sz.y * 0.50)

	match ev:
		"player_hit":
			_hero_lunge = 1.0
			_monster_hit_flash = 0.9
			var dmg: int = int(payload.get("damage", 0))
			var crit: bool = bool(payload.get("is_crit", false))
			if crit:
				_add_shake(0.55)
				_spawn_ring(mon_pos, UiTheme.ACCENT_GOLD, 52.0)
			_spawn_popup(mon_pos + Vector2(randf_range(-20.0, 20.0), -28.0), ("CRIT %d!" % dmg) if crit else str(dmg), UiTheme.ACCENT_GOLD if crit else Color.WHITE, 19 if crit else 15)
			_spawn_burst(mon_pos, UiTheme.ACCENT_GOLD if crit else Color("#FF9A66"), 12 if crit else 6)
		"player_miss":
			_hero_lunge = 0.65
			_spawn_popup(mon_pos + Vector2(0.0, -24.0), "MISS", UiTheme.TEXT_MUTED, 13)
		"monster_hit":
			_monster_lunge = 1.0
			_hero_hurt_flash = 1.0
			_add_shake(0.35)
			var dmg: int = int(payload.get("damage", 0))
			_spawn_popup(hero_pos + Vector2(randf_range(-16.0, 16.0), -28.0), "-%d" % dmg, UiTheme.ACCENT_CRIMSON, 16)
			_spawn_burst(hero_pos, UiTheme.ACCENT_CRIMSON, 7)
		"monster_miss":
			_monster_lunge = 0.65
			_spawn_ring(hero_pos + Vector2(10.0, 0.0), UiTheme.ACCENT_CYAN, 30.0)
			_spawn_popup(hero_pos + Vector2(0.0, -24.0), "PARRY!", UiTheme.ACCENT_CYAN, 13)
		"heal":
			var amt: int = int(payload.get("amount", 0))
			_spawn_popup(hero_pos + Vector2(0.0, -34.0), "+%d HP" % amt, UiTheme.ACCENT_EMERALD, 15)
			_spawn_burst(hero_pos, UiTheme.ACCENT_EMERALD, 9)
		"monster_slain":
			var gold: int = int(payload.get("gold", 0))
			_add_shake(0.60)
			_spawn_ring(mon_pos, UiTheme.ACCENT_GOLD, 78.0)
			_spawn_popup(mon_pos + Vector2(0.0, -38.0), "+%dc!" % gold, UiTheme.ACCENT_GOLD, 17)
			_spawn_burst(mon_pos, UiTheme.ACCENT_GOLD, 18)


func _add_shake(amount: float) -> void:
	if GameState.reduce_shake:
		return
	_screen_shake = minf(1.2, _screen_shake + amount)


func _spawn_ring(origin: Vector2, col: Color, max_r: float) -> void:
	_rings.append({"pos": origin, "color": col, "max_r": max_r, "age": 0.0, "life": 0.38})
	while _rings.size() > 16:
		_rings.remove_at(0)


func _spawn_popup(pos: Vector2, txt: String, col: Color, fsize: int) -> void:
	if txt.is_empty():
		return
	_popups.append({
		"pos": pos,
		"vx": randf_range(-14.0, 14.0),
		"text": txt,
		"color": col,
		"size": fsize,
		"age": 0.0,
		"life": 0.90,
	})
	while _popups.size() > 28:
		_popups.remove_at(0)


func _spawn_burst(origin: Vector2, col: Color, count: int) -> void:
	for _i in range(count):
		var ang: float = randf() * TAU
		var spd: float = randf_range(55.0, 165.0)
		_particles.append({
			"pos": origin,
			"vel": Vector2(cos(ang), sin(ang)) * spd,
			"color": col,
			"r": randf_range(2.2, 4.6),
			"age": 0.0,
			"life": randf_range(0.28, 0.58),
		})
	while _particles.size() > 95:
		_particles.remove_at(0)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 2.0 or h <= 2.0:
		return

	var shake_off := Vector2.ZERO
	if _screen_shake > 0.01:
		shake_off = Vector2(sin(_time * 72.0) * _screen_shake * 5.5, cos(_time * 61.0) * _screen_shake * 3.5)
	draw_set_transform(shake_off, 0.0, Vector2.ONE)

	var eff: String = _get_effective_mode()
	if eff == "combat":
		_draw_combat_stage(w, h)
	elif eff == "sanctuary":
		_draw_sanctuary_stage(w, h)
	else:
		_draw_skill_stage(w, h, eff)

	# Level-Up Radiant Pillar of Light
	if _level_pillar_timer > 0.01:
		var a: float = minf(1.0, _level_pillar_timer) * 0.42
		var px: float = w * 0.27 if eff == "combat" else w * 0.5
		draw_rect(Rect2(px - 34.0, 0.0, 68.0, h * 0.78), Color(_level_pillar_col.r, _level_pillar_col.g, _level_pillar_col.b, a), true)
		draw_rect(Rect2(px - 14.0, 0.0, 28.0, h * 0.78), Color(1.0, 1.0, 1.0, a * 0.9), true)

	# Expanding Shockwave Rings
	for rg in _rings:
		var t: float = clampf(float(rg["age"]) / maxf(0.01, float(rg["life"])), 0.0, 1.0)
		var c: Color = rg["color"]
		draw_arc(rg["pos"], lerpf(8.0, float(rg["max_r"]), t), 0.0, TAU, 32, Color(c.r, c.g, c.b, (1.0 - t) * 0.82), 2.5 * (1.0 - t * 0.6), true)

	# Multi-branch D-Ark Overdrive Lightning Bolt
	if _overdrive_flash > 0.01:
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.95, 0.84, 0.36, _overdrive_flash * 0.22), true)
		var bolt := PackedVector2Array([
			Vector2(w * 0.22, 0.0),
			Vector2(w * 0.44, h * 0.32),
			Vector2(w * 0.37, h * 0.46),
			Vector2(w * 0.68, h * 0.52),
		])
		var branch := PackedVector2Array([
			Vector2(w * 0.44, h * 0.32),
			Vector2(w * 0.58, h * 0.24),
			Vector2(w * 0.74, h * 0.42),
		])
		draw_polyline(bolt, Color(1.0, 0.94, 0.48, _overdrive_flash * 0.95), 5.0, true)
		draw_polyline(bolt, Color(0.45, 0.95, 1.0, _overdrive_flash * 0.90), 2.2, true)
		draw_polyline(branch, Color(0.45, 0.95, 1.0, _overdrive_flash * 0.78), 2.4, true)

	# Particles
	for pt in _particles:
		var t: float = clampf(float(pt["age"]) / maxf(0.01, float(pt["life"])), 0.0, 1.0)
		var c: Color = pt["color"]
		draw_circle(pt["pos"], float(pt["r"]) * (1.0 - t * 0.65), Color(c.r, c.g, c.b, (1.0 - t) * 0.92))

	# Reset shake transform for crisp HUD overlays & popups
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var font: Font = ThemeDB.fallback_font
	for p in _popups:
		var t: float = clampf(float(p["age"]) / maxf(0.01, float(p["life"])), 0.0, 1.0)
		var alpha: float = 1.0 - t * t
		var c: Color = p["color"]
		var fs: int = int(p["size"])
		var txt: String = String(p["text"])
		var tsz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var dp := Vector2((p["pos"] as Vector2).x - tsz.x * 0.5, (p["pos"] as Vector2).y)
		draw_string(font, dp + Vector2(1.5, 1.5), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.0, 0.0, 0.0, alpha * 0.85))
		draw_string(font, dp, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(c.r, c.g, c.b, alpha))

	# Rare Drop / Companion / Ascension Banner
	if _banner_timer > 0.01 and not _banner_text.is_empty():
		var a: float = minf(1.0, _banner_timer * 1.4)
		var bsz: Vector2 = font.get_string_size(_banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		var bx: float = (w - bsz.x) * 0.5
		draw_rect(Rect2(bx - 12.0, h - 46.0, bsz.x + 24.0, 22.0), Color(0.06, 0.05, 0.10, a * 0.90), true)
		draw_rect(Rect2(bx - 12.0, h - 46.0, bsz.x + 24.0, 22.0), Color(_banner_col.r, _banner_col.g, _banner_col.b, a), false, 1.5)
		draw_string(font, Vector2(bx, h - 30.0), _banner_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(_banner_col.r, _banner_col.g, _banner_col.b, a))

	# Subtle tactile prompt along bottom
	var prompt: String = "CLICK STAGE OR PRESS [D]  •  D-CHAIN ×%.2f" % GameState.get_d_chain_multiplier()
	if GameState.overdrive_charge >= 80.0:
		prompt = "⚡ D-ARK OVERDRIVE PRIMED! MASH [D]! ⚡"
	var psz: Vector2 = font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	var p_col: Color = UiTheme.ACCENT_GOLD if GameState.overdrive_charge >= 80.0 else Color(0.78, 0.86, 0.96, 0.78)
	draw_string(font, Vector2((w - psz.x) * 0.5, h - 9.0), prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, p_col)

	var border_col: Color = UiTheme.ACCENT_GOLD if _overdrive_flash > 0.05 else UiTheme.BORDER_BRONZE
	draw_rect(Rect2(1.0, 1.0, w - 2.0, h - 2.0), border_col, false, 2.0)


func _draw_backdrop_gradient(w: float, h: float, top_col: Color, bot_col: Color, mote_col: Color) -> void:
	var bands: int = 12
	var bh: float = h / float(bands)
	for i in range(bands):
		var c: Color = top_col.lerp(bot_col, float(i) / float(bands - 1))
		draw_rect(Rect2(0.0, float(i) * bh, w, bh + 1.0), c, true)

	# Distant crescent moon & mountain ridge silhouette for depth
	draw_circle(Vector2(w * 0.84, h * 0.22), 18.0, Color(0.92, 0.96, 1.0, 0.14))
	draw_circle(Vector2(w * 0.86, h * 0.20), 15.0, top_col)
	var ridge := PackedVector2Array([
		Vector2(0.0, h * 0.74),
		Vector2(w * 0.16, h * 0.56),
		Vector2(w * 0.34, h * 0.66),
		Vector2(w * 0.52, h * 0.50),
		Vector2(w * 0.74, h * 0.64),
		Vector2(w * 0.92, h * 0.54),
		Vector2(w, h * 0.74),
	])
	draw_colored_polygon(ridge, Color(0.04, 0.03, 0.07, 0.45))

	# Drifting ambient fireflies / embers / arcane dust
	for m in _ambient_motes:
		var mx: float = float(m["nx"]) * w + sin(_time * 1.8 + float(m["phase"])) * 10.0
		var my: float = float(m["ny"]) * h
		var a: float = 0.22 + 0.34 * (0.5 + 0.5 * sin(_time * 3.0 + float(m["phase"])))
		draw_circle(Vector2(mx, my), float(m["r"]), Color(mote_col.r, mote_col.g, mote_col.b, a))


# ==============================================================================
# SKILL & SANCTUARY DIORAMAS
# ==============================================================================

func _draw_sanctuary_stage(w: float, h: float) -> void:
	_draw_backdrop_gradient(w, h, Color("#211833"), Color("#0B0912"), UiTheme.ACCENT_GOLD)
	var floor_y: float = h * 0.75
	draw_rect(Rect2(0.0, floor_y, w, h - floor_y), Color(0.07, 0.06, 0.10, 0.92), true)
	draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(0.92, 0.74, 0.30, 0.35), 2.0, true)
	_draw_hero_sprite(Vector2(w * 0.36, floor_y))
	_draw_companion_sprite(Vector2(w * 0.20, floor_y - 44.0))
	_draw_cooking_prop(Vector2(w * 0.66, floor_y), Color("#FF9A3E"))
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(12.0, 22.0), "Citadel Campfire — Idle (Press [D] for Coin!)", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiTheme.ACCENT_GOLD)
	_draw_overdrive_badge(w - 148.0, 8.0, 138.0, 20.0)


func _draw_skill_stage(w: float, h: float, skill_id: String) -> void:
	var skill: Dictionary = GameData.get_skill(skill_id)
	var accent: Color = skill.get("color", UiTheme.ACCENT_CYAN)
	var active_this: bool = (GameState.active_skill_id == skill_id and not GameState.active_action_id.is_empty())
	var act: Dictionary = GameData.get_action(skill_id, GameState.active_action_id) if active_this else {}
	if not act.is_empty():
		accent = act.get("accent", accent)

	_draw_backdrop_gradient(w, h, accent.darkened(0.80), Color("#0B0912"), accent)

	var floor_y: float = h * 0.75
	draw_rect(Rect2(0.0, floor_y, w, h - floor_y), Color(0.06, 0.05, 0.09, 0.90), true)
	draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(accent.r, accent.g, accent.b, 0.34), 2.0, true)

	var cx: float = w * 0.56
	var cy: float = h * 0.52
	var shake := Vector2(sin(_time * 48.0) * _skill_hit_shake * 5.0, cos(_time * 40.0) * _skill_hit_shake * 2.5)
	var pulse: float = 0.5 + 0.5 * sin(_time * 3.0)
	draw_circle(Vector2(cx, cy), 56.0 + pulse * 6.0, Color(accent.r, accent.g, accent.b, 0.12 + _skill_hit_shake * 0.12))

	_draw_companion_sprite(Vector2(w * 0.22, floor_y - 46.0))

	match skill_id:
		"forestry":
			_draw_tree_prop(Vector2(cx, floor_y) + shake, accent)
		"quarrying":
			_draw_ore_prop(Vector2(cx, floor_y) + shake, accent)
		"angling":
			_draw_fishing_prop(Vector2(cx, floor_y), accent)
		"provisioning":
			_draw_cooking_prop(Vector2(cx, floor_y) + shake * 0.4, accent)
		"forging":
			_draw_anvil_prop(Vector2(cx, floor_y) + shake * 0.5, accent)
		"brewcraft":
			_draw_cauldron_prop(Vector2(cx, floor_y) + shake * 0.4, accent)
		"artificing":
			_draw_gem_altar_prop(Vector2(cx, floor_y) + shake * 0.4, accent)
		"enchanting":
			_draw_enchanting_prop(Vector2(cx, floor_y) + shake * 0.4, accent)

	if _slash_arc_timer > 0.01:
		draw_arc(Vector2(cx, cy), 48.0, -0.95, 0.90, 26, Color(1.0, 0.95, 0.72, _slash_arc_timer * 0.88), 3.6, true)

	var font: Font = ThemeDB.fallback_font
	var header: String = ("%s — %s" % [String(skill.get("verb", "Training")), String(act["name"])]) if active_this else ("%s — Pick a task" % String(skill.get("name", "")))
	draw_string(font, Vector2(12.0, 22.0), header, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiTheme.TEXT_IVORY)
	_draw_overdrive_badge(w - 148.0, 8.0, 138.0, 20.0)


func _draw_tree_prop(base: Vector2, leaf_col: Color) -> void:
	draw_rect(Rect2(base.x - 13.0, base.y - 54.0, 26.0, 54.0), Color("#634229"), true)
	draw_rect(Rect2(base.x - 5.0, base.y - 54.0, 7.0, 54.0), Color("#7D5636"), true)
	var sway: float = sin(_time * 2.4) * 3.0
	draw_circle(Vector2(base.x + sway - 24.0, base.y - 68.0), 30.0, leaf_col.darkened(0.22))
	draw_circle(Vector2(base.x + sway + 24.0, base.y - 66.0), 28.0, leaf_col.darkened(0.15))
	draw_circle(Vector2(base.x + sway, base.y - 88.0), 34.0, leaf_col)
	draw_circle(Vector2(base.x + sway - 8.0, base.y - 98.0), 14.0, leaf_col.lightened(0.22))


func _draw_ore_prop(base: Vector2, ore_col: Color) -> void:
	var rock := PackedVector2Array([
		Vector2(base.x - 52.0, base.y),
		Vector2(base.x - 42.0, base.y - 46.0),
		Vector2(base.x - 8.0, base.y - 68.0),
		Vector2(base.x + 36.0, base.y - 52.0),
		Vector2(base.x + 54.0, base.y),
	])
	draw_colored_polygon(rock, Color("#3A4252"))
	draw_polyline(rock, Color("#56637A"), 2.0, true)
	for off in [Vector2(-20, -28), Vector2(8, -44), Vector2(22, -20), Vector2(-6, -16)]:
		var c: Vector2 = base + off
		var gem := PackedVector2Array([c + Vector2(0, -10), c + Vector2(8, 0), c + Vector2(0, 9), c + Vector2(-8, 0)])
		draw_colored_polygon(gem, ore_col)
		draw_circle(c + Vector2(-2, -3), 2.5, Color(1.0, 1.0, 1.0, 0.7))


func _draw_fishing_prop(base: Vector2, water_col: Color) -> void:
	draw_rect(Rect2(base.x - 110.0, base.y - 26.0, 220.0, 34.0), water_col.darkened(0.55), true)
	for i in range(4):
		var rx: float = base.x - 80.0 + float(i) * 52.0 + sin(_time * 2.5 + float(i)) * 8.0
		draw_line(Vector2(rx, base.y - 12.0), Vector2(rx + 26.0, base.y - 12.0), water_col.lightened(0.25), 2.2, true)
	var bob_y: float = base.y - 24.0 + sin(_time * 5.0) * 4.0 + _skill_hit_shake * 6.0
	draw_line(Vector2(base.x - 64.0, base.y - 88.0), Vector2(base.x + 8.0, bob_y), Color("#DCE8F5"), 1.6, true)
	draw_circle(Vector2(base.x + 8.0, bob_y), 7.5, Color("#F04E4E"))
	draw_circle(Vector2(base.x + 8.0, bob_y + 3.0), 6.0, Color.WHITE)
	draw_arc(Vector2(base.x + 8.0, base.y - 14.0), 16.0 + fmod(_time * 28.0, 26.0), 0.0, TAU, 24, Color(0.7, 0.95, 1.0, 0.35), 1.5, true)


func _draw_cooking_prop(base: Vector2, flame_col: Color) -> void:
	draw_line(base + Vector2(-34, -4), base + Vector2(34, -14), Color("#6B4226"), 9.0, true)
	draw_line(base + Vector2(-34, -14), base + Vector2(34, -4), Color("#57341C"), 9.0, true)
	var f: float = sin(_time * 12.0) * 5.0
	var outer := PackedVector2Array([base + Vector2(-24, -10), base + Vector2(f, -66), base + Vector2(24, -10)])
	var inner := PackedVector2Array([base + Vector2(-13, -10), base + Vector2(-f * 0.6, -46), base + Vector2(13, -10)])
	draw_colored_polygon(outer, flame_col)
	draw_colored_polygon(inner, Color("#FFE76B"))


func _draw_anvil_prop(base: Vector2, metal_col: Color) -> void:
	draw_rect(Rect2(base.x - 32.0, base.y - 18.0, 64.0, 18.0), Color("#3A424F"), true)
	draw_rect(Rect2(base.x - 18.0, base.y - 40.0, 36.0, 24.0), Color("#4A5568"), true)
	var top := PackedVector2Array([base + Vector2(-58, -48), base + Vector2(-28, -58), base + Vector2(44, -58), base + Vector2(44, -38), base + Vector2(-28, -38)])
	draw_colored_polygon(top, Color("#68758C"))
	draw_polyline(top, Color("#9AA8BF"), 2.0, true)
	draw_rect(Rect2(base.x - 14.0, base.y - 68.0, 32.0, 10.0), metal_col, true)
	draw_rect(Rect2(base.x - 10.0, base.y - 66.0, 24.0, 4.0), metal_col.lightened(0.35), true)


func _draw_cauldron_prop(base: Vector2, pot_col: Color) -> void:
	draw_circle(base + Vector2(0, -32), 34.0, Color("#2A3240"))
	draw_rect(Rect2(base.x - 36.0, base.y - 60.0, 72.0, 10.0), Color("#434E63"), true)
	draw_rect(Rect2(base.x - 28.0, base.y - 58.0, 56.0, 6.0), pot_col, true)
	for i in range(4):
		var by: float = base.y - 64.0 - fmod(_time * 32.0 + float(i) * 14.0, 44.0)
		var bx: float = base.x - 16.0 + float(i) * 11.0 + sin(_time * 4.0 + float(i)) * 4.0
		draw_circle(Vector2(bx, by), 4.2, pot_col.lightened(0.25))


func _draw_gem_altar_prop(base: Vector2, gem_col: Color) -> void:
	draw_rect(Rect2(base.x - 36.0, base.y - 26.0, 72.0, 26.0), Color("#364154"), true)
	draw_rect(Rect2(base.x - 42.0, base.y - 34.0, 84.0, 10.0), Color("#566680"), true)
	var hover_y: float = base.y - 64.0 + sin(_time * 3.5) * 5.0
	var crystal := PackedVector2Array([Vector2(base.x, hover_y - 24.0), Vector2(base.x + 18.0, hover_y), Vector2(base.x, hover_y + 24.0), Vector2(base.x - 18.0, hover_y)])
	draw_colored_polygon(crystal, gem_col)
	draw_polyline(crystal, Color.WHITE, 2.0, true)


func _draw_enchanting_prop(base: Vector2, glyph_col: Color) -> void:
	# Levitating [D] Keycap Glyph inside rotating arcane summon circles!
	var center := Vector2(base.x, base.y - 58.0 + sin(_time * 3.2) * 5.0)
	draw_arc(center, 42.0, _time * 1.4, _time * 1.4 + TAU * 0.72, 32, Color(glyph_col.r, glyph_col.g, glyph_col.b, 0.55), 2.4, true)
	draw_arc(center, 31.0, -_time * 2.1, -_time * 2.1 + TAU * 0.65, 28, UiTheme.ACCENT_GOLD * Color(1, 1, 1, 0.65), 1.8, true)
	draw_rect(Rect2(center.x - 20.0, center.y - 20.0, 40.0, 40.0), glyph_col.darkened(0.58), true)
	draw_rect(Rect2(center.x - 20.0, center.y - 20.0, 40.0, 40.0), glyph_col, false, 2.5)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, center + Vector2(-8.0, 9.0), "D", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, glyph_col.lightened(0.25))


# ==============================================================================
# COMBAT & DUNGEON BATTLE STAGE
# ==============================================================================

func _draw_combat_stage(w: float, h: float) -> void:
	var bg_t: Color = Color("#1B162C")
	var bg_b: Color = Color("#0A0812")
	var mon: Dictionary = {}

	if GameState.in_combat:
		mon = GameState.get_active_monster_def()
		if GameState.in_dungeon:
			var dung: Dictionary = GameData.get_dungeon(GameState.active_dungeon_id)
			bg_t = dung.get("bg_top", bg_t)
			bg_b = dung.get("bg_bot", bg_b)
		else:
			var z: Dictionary = GameData.get_zone(GameState.combat_zone_id)
			bg_t = z.get("bg_top", bg_t)
			bg_b = z.get("bg_bot", bg_b)
	else:
		var z: Dictionary = GameData.get_zone(preview_zone_id)
		bg_t = z.get("bg_top", bg_t)
		bg_b = z.get("bg_bot", bg_b)
		mon = GameData.get_monster(preview_zone_id, preview_monster_id)

	_draw_backdrop_gradient(w, h, bg_t, bg_b, mon.get("accent", UiTheme.ACCENT_CYAN))

	var floor_y: float = h * 0.75
	draw_rect(Rect2(0.0, floor_y, w, h - floor_y), Color(0.05, 0.04, 0.09, 0.92), true)
	draw_line(Vector2(0.0, floor_y), Vector2(w, floor_y), Color(0.65, 0.56, 0.80, 0.30), 2.0, true)

	var hero_pos := Vector2(w * 0.27 + _hero_lunge * 26.0, floor_y)
	var mon_pos := Vector2(w * 0.73 - _monster_lunge * 26.0 + sin(_time * 42.0) * _monster_hit_flash * 5.0, floor_y)

	_draw_companion_sprite(Vector2(w * 0.12, floor_y - 46.0))
	_draw_hero_sprite(hero_pos)

	if not mon.is_empty():
		if GameState.in_combat and GameState.monster_respawn_timer > 0.0:
			var font: Font = ThemeDB.fallback_font
			var r_txt: String = "Next Foe %.1fs..." % GameState.monster_respawn_timer
			var rsz: Vector2 = font.get_string_size(r_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			draw_string(font, Vector2(mon_pos.x - rsz.x * 0.5, floor_y - 45.0), r_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiTheme.TEXT_MUTED)
		else:
			_draw_monster_sprite(mon_pos, mon)

	if _slash_arc_timer > 0.01:
		draw_arc(mon_pos + Vector2(-8.0, -44.0), 40.0, -1.0, 1.0, 24, Color(0.55, 0.95, 1.0, _slash_arc_timer * 0.92), 3.8, true)

	var bar_w: float = clampf(w * 0.32, 118.0, 210.0)
	_draw_unit_hud(
		Vector2(w * 0.26 - bar_w * 0.5, 10.0), bar_w,
		"Knight (Lv %d)" % GameState.get_combat_level(),
		GameState.player_hp, GameState.get_max_hp(),
		UiTheme.ACCENT_EMERALD,
		GameState.player_attack_timer / maxf(0.1, GameState.get_player_attack_interval()) if GameState.in_combat else 0.0
	)

	if not mon.is_empty():
		var cur_mhp: int = GameState.monster_hp if GameState.in_combat else int(mon["hp"])
		var max_mhp: int = GameState.monster_max_hp if GameState.in_combat else int(mon["hp"])
		var m_swing: float = (GameState.monster_attack_timer / maxf(0.1, float(mon["interval"]))) if (GameState.in_combat and GameState.monster_respawn_timer <= 0.0) else 0.0
		_draw_unit_hud(
			Vector2(w * 0.74 - bar_w * 0.5, 10.0), bar_w,
			"%s (%d)" % [String(mon["name"]), int(mon["cb"])],
			cur_mhp, max_mhp,
			UiTheme.ACCENT_CRIMSON,
			m_swing
		)

	# Dungeon Wave Header Strip if inside a Multi-Wave Dungeon
	if GameState.in_dungeon:
		var font: Font = ThemeDB.fallback_font
		var wl: String = GameState.get_dungeon_wave_label()
		var wsz: Vector2 = font.get_string_size(wl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
		var wx: float = (w - wsz.x) * 0.5
		draw_rect(Rect2(wx - 10.0, 52.0, wsz.x + 20.0, 18.0), Color(0.14, 0.07, 0.18, 0.88), true)
		draw_string(font, Vector2(wx, 65.0), wl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiTheme.ACCENT_GOLD)


func _draw_unit_hud(pos: Vector2, w: float, title: String, cur_hp: int, max_hp: int, hp_col: Color, swing_ratio: float) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_string(font, pos + Vector2(0.0, 12.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiTheme.TEXT_IVORY)

	var hp_rect := Rect2(pos.x, pos.y + 16.0, w, 13.0)
	draw_rect(hp_rect, Color("#0C0A14"), true)
	var frac: float = clampf(float(cur_hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
	draw_rect(Rect2(hp_rect.position.x + 1.0, hp_rect.position.y + 1.0, (w - 2.0) * frac, 11.0), hp_col, true)
	draw_rect(hp_rect, UiTheme.BORDER_SLATE, false, 1.0)

	var hp_txt: String = "%d / %d" % [cur_hp, max_hp]
	var tsz: Vector2 = font.get_string_size(hp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	draw_string(font, Vector2(hp_rect.position.x + (w - tsz.x) * 0.5, hp_rect.position.y + 10.0), hp_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)

	var sw_rect := Rect2(pos.x, pos.y + 32.0, w, 4.0)
	draw_rect(sw_rect, Color("#0D101B"), true)
	draw_rect(Rect2(sw_rect.position.x, sw_rect.position.y, w * clampf(swing_ratio, 0.0, 1.0), 4.0), UiTheme.ACCENT_CYAN, true)


func _draw_overdrive_badge(x: float, y: float, w: float, h: float) -> void:
	var r := Rect2(x, y, w, h)
	draw_rect(r, Color(0.06, 0.05, 0.11, 0.90), true)
	var frac: float = clampf(GameState.overdrive_charge / 100.0, 0.0, 1.0)
	var bar_col: Color = UiTheme.ACCENT_GOLD if frac >= 0.8 else UiTheme.ACCENT_PURPLE
	draw_rect(Rect2(x + 2.0, y + 2.0, (w - 4.0) * frac, h - 4.0), bar_col, true)
	draw_rect(r, UiTheme.BORDER_GOLD if frac >= 0.8 else UiTheme.BORDER_SLATE, false, 1.5)
	var font: Font = ThemeDB.fallback_font
	var txt: String = "OVERDRIVE %d%%" % int(round(GameState.overdrive_charge))
	var tsz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10)
	draw_string(font, Vector2(x + (w - tsz.x) * 0.5, y + 13.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color.WHITE)


func _draw_companion_sprite(pos: Vector2) -> void:
	if GameState.active_companion_id.is_empty():
		return
	var pet: Dictionary = GameData.get_companion(GameState.active_companion_id)
	if pet.is_empty():
		return
	var col: Color = pet.get("col", UiTheme.ACCENT_CYAN)
	var p := pos + Vector2(sin(_time * 2.2) * 4.0, cos(_time * 3.8) * 5.0)
	draw_circle(p, 16.0, Color(col.r, col.g, col.b, 0.18))
	draw_circle(p, 9.5, col)
	draw_circle(p + Vector2(-3.0, -2.0), 2.0, Color("#0C1018"))
	draw_circle(p + Vector2(3.0, -2.0), 2.0, Color("#0C1018"))
	draw_circle(p + Vector2(-2.6, -2.4), 0.9, Color.WHITE)
	draw_circle(p + Vector2(3.4, -2.4), 0.9, Color.WHITE)


func _draw_hero_sprite(base: Vector2) -> void:
	var bob: float = sin(_time * 4.2) * 2.5
	var armor_id: String = String(GameState.equipment.get("cuirass", ""))
	var helm_id: String = String(GameState.equipment.get("helm", ""))
	var shield_id: String = String(GameState.equipment.get("bastion", ""))
	var weapon_id: String = String(GameState.equipment.get("blade", ""))
	var glyph_id: String = String(GameState.equipment.get("glyph", ""))

	var body_col: Color = GameData.get_item(armor_id).get("color", Color("#3B344D")) if not armor_id.is_empty() else Color("#3B344D")
	var helm_col: Color = GameData.get_item(helm_id).get("color", Color("#4B465E")) if not helm_id.is_empty() else Color("#4B465E")
	var shield_col: Color = GameData.get_item(shield_id).get("color", Color("#5B6A82")) if not shield_id.is_empty() else Color.TRANSPARENT
	var wep_col: Color = GameData.get_item(weapon_id).get("color", Color("#CBD6E6")) if not weapon_id.is_empty() else Color("#CBD6E6")

	if _hero_hurt_flash > 0.1:
		body_col = body_col.lerp(UiTheme.ACCENT_CRIMSON, _hero_hurt_flash * 0.7)

	# Arcane Glyph halo around Knight if a [D] Glyph is equipped!
	if not glyph_id.is_empty():
		var gcol: Color = GameData.get_item(glyph_id).get("color", UiTheme.ACCENT_CYAN)
		draw_arc(base + Vector2(0, -38 + bob), 34.0, _time * 1.8, _time * 1.8 + PI * 1.2, 24, Color(gcol.r, gcol.g, gcol.b, 0.36), 2.0, true)

	draw_circle(base + Vector2(0, 2), 20.0, Color(0, 0, 0, 0.38))
	var cape_sway: float = sin(_time * 3.6) * 4.0
	var cape := PackedVector2Array([base + Vector2(-12, -56 + bob), base + Vector2(-30 - cape_sway, -6), base + Vector2(-4, -10)])
	draw_colored_polygon(cape, Color("#241B35"))
	draw_rect(Rect2(base.x - 10.0, base.y - 22.0, 7.0, 22.0), Color("#231E30"), true)
	draw_rect(Rect2(base.x + 3.0, base.y - 22.0, 7.0, 22.0), Color("#231E30"), true)
	draw_rect(Rect2(base.x - 14.0, base.y - 54.0 + bob, 28.0, 34.0), body_col, true)
	draw_circle(base + Vector2(0, -66 + bob), 13.0, Color("#1D1629"))
	draw_circle(base + Vector2(1, -66 + bob), 10.5, helm_col)
	draw_rect(Rect2(base.x + 2.0, base.y - 70.0 + bob, 9.0, 4.0), Color("#0C1018"), true)
	draw_circle(base + Vector2(5.0, -68.0 + bob), 2.0, UiTheme.ACCENT_CYAN)
	draw_circle(base + Vector2(9.0, -68.0 + bob), 2.0, UiTheme.ACCENT_CYAN)

	var swing_ang: float = -0.35 + _hero_lunge * 1.15
	var hand := base + Vector2(14.0, -40.0 + bob)
	var tip := hand + Vector2(cos(swing_ang), sin(swing_ang)) * (38.0 if not weapon_id.is_empty() else 22.0)
	draw_line(hand, tip, wep_col, 5.0 if not weapon_id.is_empty() else 3.0, true)
	draw_line(hand, tip, Color(0.55, 0.95, 1.0, 0.55), 1.6, true)

	if shield_col.a > 0.1:
		draw_rect(Rect2(base.x - 20.0, base.y - 48.0 + bob, 14.0, 24.0), shield_col, true)
		draw_rect(Rect2(base.x - 20.0, base.y - 48.0 + bob, 14.0, 24.0), UiTheme.BORDER_GOLD * Color(1, 1, 1, 0.65), false, 1.5)


func _draw_monster_sprite(base: Vector2, mon: Dictionary) -> void:
	var shape: String = String(mon.get("shape", "slime"))
	var col: Color = mon.get("col", UiTheme.ACCENT_EMERALD)
	var acc: Color = mon.get("accent", UiTheme.ACCENT_GOLD)
	if _monster_hit_flash > 0.05:
		col = col.lerp(Color.WHITE, _monster_hit_flash * 0.72)

	var bob: float = sin(_time * 4.6 + 1.1) * 3.5
	draw_circle(base + Vector2(0, 2), 24.0, Color(0, 0, 0, 0.35))

	# Pulsing Boss Aura Ring for Dungeon Bosses & Endgame Foes
	if shape == "boss" or String(mon.get("id", "")).begins_with("boss_"):
		draw_arc(base + Vector2(0, -42 + bob), 42.0 + sin(_time * 4.0) * 3.0, 0.0, TAU, 32, Color(acc.r, acc.g, acc.b, 0.42), 2.4, true)

	match shape:
		"slime":
			draw_circle(base + Vector2(0, -24 + bob * 0.5), 26.0, col)
			draw_rect(Rect2(base.x - 26.0, base.y - 24.0, 52.0, 24.0), col, true)
			draw_circle(base + Vector2(-9, -28 + bob * 0.5), 4.0, Color("#101820"))
			draw_circle(base + Vector2(7, -28 + bob * 0.5), 4.0, Color("#101820"))
			draw_circle(base + Vector2(-10, -34 + bob * 0.5), 6.0, acc * Color(1, 1, 1, 0.45))
		"spider":
			var c := base + Vector2(0, -30 + bob)
			for side in [-1.0, 1.0]:
				for k in range(4):
					var p0 := c + Vector2(side * 12, -4 + k * 5)
					var p1 := p0 + Vector2(side * 18, -10 + k * 6)
					var p2 := p1 + Vector2(side * 10, 16)
					draw_line(p0, p1, col.darkened(0.3), 3.0, true)
					draw_line(p1, p2, col.darkened(0.3), 2.5, true)
			draw_circle(c, 18.0, col)
			draw_circle(c + Vector2(-7, -3), 3.2, acc)
			draw_circle(c + Vector2(-1, -5), 3.2, acc)
		"bat":
			var c := base + Vector2(0, -48 + bob * 1.6)
			var flap: float = sin(_time * 14.0) * 14.0
			var lw := PackedVector2Array([c, c + Vector2(-38, -16 + flap), c + Vector2(-24, 14)])
			var rw := PackedVector2Array([c, c + Vector2(38, -16 + flap), c + Vector2(24, 14)])
			draw_colored_polygon(lw, col.darkened(0.18))
			draw_colored_polygon(rw, col.darkened(0.18))
			draw_circle(c, 15.0, col)
			draw_circle(c + Vector2(-5, -2), 3.0, acc)
			draw_circle(c + Vector2(5, -2), 3.0, acc)
		"dragon":
			var c := base + Vector2(0, -44 + bob)
			var wing := PackedVector2Array([c + Vector2(4, -6), c + Vector2(46, -42 + sin(_time * 6.0) * 8.0), c + Vector2(34, 14)])
			draw_colored_polygon(wing, col.darkened(0.25))
			draw_circle(c, 22.0, col)
			draw_circle(c + Vector2(-20, -18), 14.0, col.lightened(0.1))
			draw_line(c + Vector2(-24, -30), c + Vector2(-14, -44), acc, 4.0, true)
			draw_circle(c + Vector2(-24, -20), 3.2, acc)
		"boss":
			var c := base + Vector2(0, -48 + bob)
			draw_circle(c, 34.0, Color(acc.r, acc.g, acc.b, 0.22))
			draw_rect(Rect2(base.x - 20.0, base.y - 58.0 + bob, 40.0, 56.0), Color("#26193A"), true)
			draw_circle(c + Vector2(0, -24), 16.0, col)
			var crown := PackedVector2Array([
				c + Vector2(-16, -34), c + Vector2(-12, -52), c + Vector2(-4, -40),
				c + Vector2(0, -56), c + Vector2(4, -40), c + Vector2(12, -52), c + Vector2(16, -34),
			])
			draw_colored_polygon(crown, UiTheme.ACCENT_GOLD)
			var font: Font = ThemeDB.fallback_font
			draw_string(font, c + Vector2(-6.0, 8.0), "D", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, UiTheme.ACCENT_GOLD)
		_:
			var body_h: float = 46.0 if shape != "golem" else 56.0
			var body_w: float = 30.0 if shape != "golem" else 42.0
			draw_rect(Rect2(base.x - body_w * 0.5, base.y - body_h + bob, body_w, body_h), col, true)
			draw_circle(base + Vector2(0, -body_h - 10.0 + bob), 14.0, col.lightened(0.12))
			draw_circle(base + Vector2(-5, -body_h - 12.0 + bob), 3.0, acc)
			draw_circle(base + Vector2(3, -body_h - 12.0 + bob), 3.0, acc)
			draw_line(base + Vector2(-body_w * 0.5, base.y - body_h * 0.6 + bob), base + Vector2(-body_w * 0.5 - 18.0, base.y - body_h - 6.0 + bob), acc, 4.0, true)
