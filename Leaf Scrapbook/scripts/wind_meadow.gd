class_name WindMeadow
extends Node2D
## Serene Wind-Gust Leaf Catching Engine for "Leaf Scrapbook".
## Simulates shifting breeze gusts, curved wind ribbons, swaying meadow grass,
## realistic 3D-fluttering tumbling leaves (Common, Uncommon, Rare & Legendary),
## Click-or-Sweep catching with a Botanist's Folio ring, and Breeze Gust summoning!

signal hud_updated(state: Dictionary)
signal leaf_caught(leaf_id: String, grade: String, is_new: bool, pts: int, chain: int)
signal callout_triggered(text: String, col: Color)

const VIEW_W := 1280.0
const VIEW_H := 720.0

var is_playing: bool = false
var current_grove_idx: int = 0
var grove_cfg: Dictionary = {}

# Live Wind & Gust Simulation
var wind_x: float = 160.0
var wind_target_x: float = 160.0
var gust_timer: float = 0.0
var gust_charge: float = 75.0   # 0..100 for manual Summon Breeze Gust [RMB / Space]!
var _auto_gust_cd: float = 4.0
var _spawn_cd: float = 0.5

# Mouse Catcher & Sweep State
var cursor_pos := Vector2(640.0, 360.0)
var _sweeping: bool = false
var _catch_flash_t: float = 0.0
var _sweep_trail: Array[Dictionary] = []

# Telemetry
var session_points: int = 0
var chain: int = 0
var _chain_t: float = 0.0

# Active World Entities
var _leaves: Array[Dictionary] = []
var _wind_ribbons: Array[Dictionary] = []
var _seeds: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _leaf_textures: Dictionary = {}

var _time: float = 0.0
var _hud_tick: float = 0.0


func _ready() -> void:
	for lf in LeafData.LEAVES:
		var lid: String = String(lf["id"])
		_leaf_textures[lid] = TextureLoader.tex(String(lf["image"]))
	_init_ambient_wind()
	set_preview_grove(0)


func _init_ambient_wind() -> void:
	_wind_ribbons.clear()
	for _i in range(9):
		_wind_ribbons.append({
			"x": randf_range(-200.0, VIEW_W),
			"y": randf_range(110.0, VIEW_H - 130.0),
			"len": randf_range(140.0, 260.0),
			"spd": randf_range(160.0, 280.0),
			"amp": randf_range(14.0, 32.0),
			"ph": randf_range(0.0, TAU),
		})
	_seeds.clear()
	for _j in range(30):
		_seeds.append({
			"x": randf_range(0.0, VIEW_W),
			"y": randf_range(60.0, VIEW_H - 80.0),
			"r": randf_range(1.8, 3.8),
			"ph": randf_range(0.0, TAU),
		})


func set_preview_grove(grove_idx: int) -> void:
	current_grove_idx = clampi(grove_idx, 0, LeafData.GROVES.size() - 1)
	grove_cfg = LeafData.GROVES[current_grove_idx]
	is_playing = false
	_leaves.clear()
	_particles.clear()
	_popups.clear()
	wind_x = float(grove_cfg["wind_base"])
	for _i in range(7):
		_spawn_wind_leaf(true, false)
	queue_redraw()


func start_grove(grove_idx: int) -> void:
	current_grove_idx = clampi(grove_idx, 0, LeafData.GROVES.size() - 1)
	grove_cfg = LeafData.GROVES[current_grove_idx]
	is_playing = true
	session_points = 0
	chain = 0
	_chain_t = 0.0
	gust_charge = 80.0
	gust_timer = 0.0
	_auto_gust_cd = 6.5
	_spawn_cd = 0.2
	wind_x = float(grove_cfg["wind_base"])
	wind_target_x = wind_x

	_leaves.clear()
	_particles.clear()
	_popups.clear()
	_sweep_trail.clear()

	# Start with a lively breeze of drifting leaves immediately!
	for _i in range(6):
		_spawn_wind_leaf(true, false)

	AudioEngine.play("wind_gust", 1.0, 0.72)
	_emit_hud()
	callout_triggered.emit("🍃 CLICK OR HOLD & SWEEP TO CATCH LEAVES IN THE WIND · [SPACE / RMB] SUMMON GUST!", grove_cfg["accent"])


func _pick_grove_leaf_id(rare_boost: bool) -> String:
	var lids: Array = grove_cfg["leaf_ids"]
	var total_w: int = 0
	var weights: Array[int] = []
	for lid in lids:
		var info: Dictionary = LeafData.get_leaf(String(lid))
		var w: int = int(info["weight"])
		if rare_boost and String(info["rarity"]) != "Common":
			w = int(round(float(w) * 2.4))
		# Gently boost unpressed specimens so players steadily fill their Scrapbook!
		if not LeafData.is_pressed(String(lid)):
			w = int(round(float(w) * 1.45))
		weights.append(w)
		total_w += w
	var roll: int = randi() % maxi(1, total_w)
	var acc: int = 0
	for i in range(lids.size()):
		acc += weights[i]
		if roll < acc:
			return String(lids[i])
	return String(lids[0])


func _spawn_wind_leaf(scatter_on_screen: bool, rare_boost: bool) -> void:
	if _leaves.size() >= 18:
		return
	var lid: String = _pick_grove_leaf_id(rare_boost)
	var info: Dictionary = LeafData.get_leaf(lid)
	var is_rare: bool = (String(info["rarity"]) == "Rare" or String(info["rarity"]) == "Legendary")

	var sx: float = randf_range(120.0, VIEW_W - 140.0) if scatter_on_screen else randf_range(-90.0, 120.0)
	var sy: float = randf_range(110.0, VIEW_H - 220.0) if scatter_on_screen else randf_range(80.0, VIEW_H - 250.0)
	var base_sz: float = randf_range(66.0, 84.0) if not is_rare else 82.0

	_leaves.append({
		"id": lid,
		"info": info,
		"pos": Vector2(sx, sy),
		"vx": wind_x * randf_range(0.75, 1.18),
		"vy": randf_range(26.0, 62.0),
		"rot": randf_range(-0.6, 0.6),
		"tumble": randf_range(0.0, TAU),
		"tumble_spd": randf_range(2.2, 4.4),
		"sway_ph": randf_range(0.0, TAU),
		"size": base_sz,
		"rare": is_rare,
	})


func trigger_breeze_gust() -> void:
	if not is_playing or gust_charge < 100.0:
		return
	gust_charge = 0.0
	gust_timer = 3.2
	wind_target_x = float(grove_cfg["wind_base"]) * 1.65
	AudioEngine.play("wind_gust", randf_range(0.96, 1.10), 0.96)
	for _k in range(6):
		_spawn_wind_leaf(false, true)
	callout_triggered.emit("🌬 GOLDEN BREEZE GUST! RARE LEAVES SWIRLING THROUGH THE GROVE!", Color(1.0, 0.90, 0.44))
	_emit_hud()


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing:
		return
	if event is InputEventMouseMotion:
		cursor_pos = get_local_mouse_position()
		if _sweeping:
			_try_catch_at(cursor_pos)
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_sweeping = mb.pressed
			if mb.pressed:
				cursor_pos = get_local_mouse_position()
				_catch_flash_t = 0.16
				_try_catch_at(cursor_pos)
		elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			trigger_breeze_gust()
	elif event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_SPACE:
			trigger_breeze_gust()


func _try_catch_at(pt: Vector2) -> void:
	var catch_r: float = 54.0
	var li: int = _leaves.size() - 1
	while li >= 0:
		var lf: Dictionary = _leaves[li]
		var lp: Vector2 = lf["pos"]
		if pt.distance_to(lp) <= catch_r + float(lf["size"]) * 0.28:
			var lid: String = String(lf["id"])
			var info: Dictionary = lf["info"]
			chain += 1
			_chain_t = 5.5

			# Preservation Grade rewards catching crisp leaves high in the breeze or on combos!
			var grade: String = "Fresh"
			if lp.y < 300.0 or chain >= 4:
				grade = "Pristine"
			elif lp.y < 470.0 or chain >= 2:
				grade = "Crisp"

			var g_bonus: int = 80 if grade == "Pristine" else (35 if grade == "Crisp" else 0)
			var pts: int = int(info["points"]) + g_bonus + (chain - 1) * 30
			session_points += pts
			gust_charge = minf(100.0, gust_charge + 18.0)

			var is_new: bool = LeafData.record_leaf_press(lid, grade, pts, chain)
			var is_rare: bool = bool(lf["rare"])
			AudioEngine.play("rare_catch" if (is_new or is_rare) else "leaf_catch", 0.94 + minf(0.45, float(chain) * 0.06), 0.92)
			_spawn_burst(lp, 26 if (is_new or is_rare) else 14, info["rarity_col"], 190.0)
			_spawn_popup(lp + Vector2(0.0, -18.0), ("★ NEW SPECIMEN: %s!" % String(info["name"])) if is_new else "%s (%s +%d)" % [String(info["name"]), grade, pts], Color(1.0, 0.92, 0.44) if (is_new or grade == "Pristine") else Color(0.96, 0.94, 0.86))

			_leaves.remove_at(li)
			_emit_hud()
			leaf_caught.emit(lid, grade, is_new, pts, chain)
			# If brand-new species caught, stop sweep immediately so press-ceremony modal opens cleanly!
			if is_new:
				_sweeping = false
				return
		li -= 1


func _process(delta: float) -> void:
	_time += delta
	if _catch_flash_t > 0.0: _catch_flash_t = maxf(0.0, _catch_flash_t - delta)
	if _chain_t > 0.0:
		_chain_t -= delta
		if _chain_t <= 0.0:
			chain = 0

	# Shifting organic wind current + periodic gusts!
	if gust_timer > 0.0:
		gust_timer = maxf(0.0, gust_timer - delta)
	else:
		var base_w: float = float(grove_cfg.get("wind_base", 160.0))
		wind_target_x = base_w + sin(_time * 0.65) * 48.0 + cos(_time * 0.28) * 32.0

	wind_x = lerpf(wind_x, wind_target_x, minf(1.0, delta * 2.5))

	if is_playing:
		gust_charge = minf(100.0, gust_charge + delta * 4.5)
		_auto_gust_cd -= delta
		if _auto_gust_cd <= 0.0:
			_auto_gust_cd = randf_range(9.5, 13.5)
			gust_timer = 2.0
			wind_target_x = float(grove_cfg["wind_base"]) * 1.48
			AudioEngine.play("wind_gust", randf_range(0.90, 1.06), 0.55)
			for _g in range(3):
				_spawn_wind_leaf(false, randf() < 0.35)

		_spawn_cd -= delta
		if _spawn_cd <= 0.0:
			_spawn_cd = randf_range(0.85, 1.45)
			_spawn_wind_leaf(false, false)

		if _sweeping:
			_sweep_trail.append({"pos": cursor_pos, "age": 0.0, "life": 0.24})
	else:
		if _leaves.size() < 7 and randf() < delta * 1.6:
			_spawn_wind_leaf(false, false)

	_update_wind_entities(delta)

	if is_playing:
		_hud_tick += delta
		if _hud_tick >= 0.12:
			_hud_tick = 0.0
			_emit_hud()

	queue_redraw()


func _update_wind_entities(delta: float) -> void:
	# 1. Curved wind ribbons & drifting dandelion seeds
	for wr in _wind_ribbons:
		wr["x"] = float(wr["x"]) + (float(wr["spd"]) + wind_x * 0.65) * delta
		if float(wr["x"]) > VIEW_W + 280.0:
			wr["x"] = -float(wr["len"]) - randf_range(40.0, 160.0)
			wr["y"] = randf_range(100.0, VIEW_H - 130.0)

	for sd in _seeds:
		sd["x"] = float(sd["x"]) + (wind_x * 0.48 + 30.0) * delta
		sd["y"] = float(sd["y"]) + sin(_time * 2.2 + float(sd["ph"])) * 24.0 * delta
		if float(sd["x"]) > VIEW_W + 20.0:
			sd["x"] = -15.0
			sd["y"] = randf_range(70.0, VIEW_H - 90.0)

	# 2. Fluttering Tumbling Leaves in the Wind!
	var li: int = _leaves.size() - 1
	while li >= 0:
		var lf: Dictionary = _leaves[li]
		var pos: Vector2 = lf["pos"]
		lf["tumble"] = float(lf["tumble"]) + float(lf["tumble_spd"]) * delta
		var sw: float = sin(_time * 2.8 + float(lf["sway_ph"]))
		var lift: float = cos(_time * 2.1 + float(lf["sway_ph"]) * 1.4) * 58.0
		var gust_lift: float = -45.0 if gust_timer > 0.0 else 0.0

		var vx: float = lerpf(float(lf["vx"]), wind_x * (0.85 + 0.25 * sw), minf(1.0, delta * 2.2))
		var vy: float = lerpf(float(lf["vy"]), 46.0 + lift + gust_lift, minf(1.0, delta * 2.0))
		pos.x += vx * delta
		pos.y += vy * delta
		lf["vx"] = vx
		lf["vy"] = vy
		lf["pos"] = pos
		lf["rot"] = clampf(atan2(vy, maxf(40.0, vx)) + sw * 0.45, -1.2, 1.2)

		if pos.x > VIEW_W + 120.0 or pos.y > VIEW_H + 80.0 or pos.y < -140.0:
			_leaves.remove_at(li)
		li -= 1

	# 3. Particles, Sweep Trail & Floating Popups
	var pi: int = _particles.size() - 1
	while pi >= 0:
		var p: Dictionary = _particles[pi]
		p["age"] = float(p["age"]) + delta
		if float(p["age"]) >= float(p["life"]):
			_particles.remove_at(pi)
		else:
			p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
			p["vel"] = (p["vel"] as Vector2) * maxf(0.0, 1.0 - 2.4 * delta)
		pi -= 1

	var ti: int = _sweep_trail.size() - 1
	while ti >= 0:
		_sweep_trail[ti]["age"] = float(_sweep_trail[ti]["age"]) + delta
		if float(_sweep_trail[ti]["age"]) >= float(_sweep_trail[ti]["life"]):
			_sweep_trail.remove_at(ti)
		ti -= 1

	var qi: int = _popups.size() - 1
	while qi >= 0:
		var po: Dictionary = _popups[qi]
		po["age"] = float(po["age"]) + delta
		po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -38.0 * delta)
		if float(po["age"]) >= float(po["life"]):
			_popups.remove_at(qi)
		qi -= 1


func _spawn_burst(pos: Vector2, count: int, col: Color, spd: float) -> void:
	for _i in range(count):
		var a: float = randf_range(0.0, TAU)
		var v: float = randf_range(spd * 0.3, spd)
		_particles.append({
			"pos": pos,
			"vel": Vector2(cos(a), sin(a)) * v,
			"r": randf_range(2.5, 6.5),
			"col": col,
			"age": 0.0,
			"life": randf_range(0.32, 0.72),
		})


func _spawn_popup(pos: Vector2, text: String, col: Color) -> void:
	_popups.append({"pos": pos, "text": text, "col": col, "age": 0.0, "life": 1.15})


func _emit_hud() -> void:
	hud_updated.emit({
		"grove_name": String(grove_cfg.get("name", "")),
		"grove_pressed": LeafData.grove_pressed_count(current_grove_idx),
		"total_pressed": LeafData.pressed_unique_count(),
		"total_leaves": LeafData.LEAVES.size(),
		"score": session_points,
		"chain": chain,
		"gust_charge": gust_charge,
		"gust_active": gust_timer > 0.0,
	})


# =============================================================================
# PAINTERLY SEASONAL WIND GROVE & TUMBLING LEAVES RENDERING (_draw)
# =============================================================================
func _draw() -> void:
	var top_c: Color = grove_cfg.get("sky_top", Color(0.28, 0.50, 0.72))
	var bot_c: Color = grove_cfg.get("sky_bot", Color(0.95, 0.76, 0.52))
	var hill_c: Color = grove_cfg.get("hill_col", Color(0.56, 0.34, 0.18))
	var grass_c: Color = grove_cfg.get("grass_col", Color(0.38, 0.28, 0.14))
	var acc_c: Color = grove_cfg.get("accent", Color(0.96, 0.56, 0.24))

	# 1. Warm Painterly Seasonal Sky Gradient
	for b in range(18):
		var u: float = float(b) / 18.0
		draw_rect(Rect2(0.0, u * VIEW_H, VIEW_W, VIEW_H / 18.0 + 2.0), top_c.lerp(bot_c, u))

	# Soft Golden Sun / Twilight Moon Glow
	var orb_p := Vector2(1010.0, 170.0)
	draw_circle(orb_p, 118.0, Color(acc_c.r, acc_c.g, acc_c.b, 0.14))
	draw_circle(orb_p, 64.0, Color(1.0, 0.96, 0.84, 0.28))
	draw_circle(orb_p, 42.0, Color(1.0, 0.98, 0.90, 0.88))

	# Distant Rolling Meadow Hills & Swaying Tall Grass Blades
	for hi in range(4):
		var hx: float = 140.0 + float(hi) * 340.0
		draw_circle(Vector2(hx, VIEW_H + 110.0), 290.0, hill_c.lerp(grass_c, 0.35 if hi % 2 == 0 else 0.0))
	draw_rect(Rect2(0.0, VIEW_H - 62.0, VIEW_W, 68.0), grass_c.darkened(0.22))

	var wind_lean: float = clampf(wind_x * 0.09, 8.0, 34.0)
	for gx in range(12, int(VIEW_W), 22):
		var sway: float = wind_lean + sin(_time * 4.2 + float(gx) * 0.07) * 8.0
		var bh: float = 28.0 + fmod(float(gx) * 19.0, 26.0)
		draw_line(Vector2(float(gx), VIEW_H), Vector2(float(gx) + sway, VIEW_H - bh), grass_c.lightened(0.16), 2.4)

	# 2. Silky Curved Wind Stream Ribbons & Dandelion Seeds
	var rib_a: float = 0.28 if gust_timer > 0.0 else 0.14
	for wr in _wind_ribbons:
		var pts := PackedVector2Array()
		var wx0: float = float(wr["x"])
		var wy0: float = float(wr["y"])
		var wlen: float = float(wr["len"])
		var wamp: float = float(wr["amp"])
		var wph: float = float(wr["ph"])
		for st in range(12):
			var su: float = float(st) / 11.0
			pts.append(Vector2(wx0 + su * wlen, wy0 + sin(su * TAU + _time * 3.0 + wph) * wamp))
		draw_polyline(pts, Color(1.0, 0.98, 0.92, rib_a), 2.4, true)

	for sd in _seeds:
		draw_circle(Vector2(float(sd["x"]), float(sd["y"])), float(sd["r"]), Color(1.0, 0.98, 0.90, 0.42))

	# 3. Fluttering Tumbling Leaves in the Wind!
	var font: Font = ThemeDB.fallback_font
	for lf in _leaves:
		var pos: Vector2 = lf["pos"]
		var lid: String = String(lf["id"])
		var info: Dictionary = lf["info"]
		var sz: float = float(lf["size"])
		var tumble_scale_x: float = 0.42 + 0.58 * absf(cos(float(lf["tumble"])))
		var is_rare: bool = bool(lf["rare"])
		var is_new: bool = not LeafData.is_pressed(lid)

		# Shimmering golden halo around Rare / Legendary / New specimens!
		if is_rare or is_new:
			var rcol: Color = info["rarity_col"]
			var glow_r: float = sz * 0.58 + sin(_time * 6.0 + float(lf["sway_ph"])) * 6.0
			draw_circle(pos, glow_r, Color(rcol.r, rcol.g, rcol.b, 0.24 if is_rare else 0.14))
			if is_rare:
				draw_arc(pos, glow_r, 0.0, TAU, 24, Color(1.0, 0.92, 0.46, 0.72), 2.2)

		var tex: Texture2D = _leaf_textures.get(lid, null)
		if tex != null:
			draw_set_transform(pos, float(lf["rot"]), Vector2(tumble_scale_x, 1.0))
			draw_texture_rect(tex, Rect2(Vector2(-sz * 0.5, -sz * 0.5), Vector2(sz, sz)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		if is_playing and is_new and font != null:
			draw_string(font, pos + Vector2(-42.0, -sz * 0.52), "✦ NEW", HORIZONTAL_ALIGNMENT_CENTER, 84.0, 12, Color(1.0, 0.94, 0.46))

	# 4. Botanist's Breeze Catcher Ring & Sweep Ribbon at Mouse Cursor!
	if is_playing:
		for st_tr in _sweep_trail:
			var tu: float = 1.0 - float(st_tr["age"]) / float(st_tr["life"])
			draw_circle(st_tr["pos"], 14.0 * tu, Color(1.0, 0.94, 0.64, tu * 0.28))
		var r_cur: float = 54.0 if (_sweeping or _catch_flash_t > 0.0) else 44.0
		var c_cur := Color(1.0, 0.92, 0.48, 0.85 if _sweeping else 0.50)
		draw_arc(cursor_pos, r_cur, 0.0, TAU, 32, c_cur, 2.8 if _sweeping else 1.8)
		draw_circle(cursor_pos, r_cur, Color(1.0, 0.94, 0.68, 0.10 if _sweeping else 0.04))

	# 5. Sparkles & Popups
	for p in _particles:
		var pu: float = 1.0 - float(p["age"]) / float(p["life"])
		var pc: Color = p["col"]
		draw_circle(p["pos"], float(p["r"]) * pu, Color(pc.r, pc.g, pc.b, pu))

	if font != null:
		for po in _popups:
			var qu: float = 1.0 - float(po["age"]) / float(po["life"])
			var qp: Vector2 = po["pos"]
			var qc: Color = po["col"]
			draw_string(font, qp + Vector2(-128.0, 2.0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 256.0, 15, Color(0.08, 0.05, 0.03, qu * 0.88))
			draw_string(font, qp + Vector2(-130.0, 0.0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 260.0, 15, Color(qc.r, qc.g, qc.b, qu))
