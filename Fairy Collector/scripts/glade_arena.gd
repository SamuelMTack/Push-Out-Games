class_name GladeArena
extends Node2D
## Enchanted Glade Gameplay Engine for "Fairy Collector: Gallery in Bottles".
## Glide an open glass apothecary bottle with your mouse, scoop fluttering fairies
## cleanly through the glowing TOP OPENING of the bottle, trigger Scoop Surge [LMB]
## and Nectar Bloom Lure [RMB / Space], and dodge Bramble Thorn Wisps!

signal hud_updated(state: Dictionary)
signal fairy_bottled(fairy_id: String, is_new: bool, pts: int, combo: int)
signal callout_triggered(text: String, col: Color)

const VIEW_W := 1280.0
const VIEW_H := 720.0

var is_playing: bool = false
var current_realm_idx: int = 0
var realm_cfg: Dictionary = {}

# Player Mouse-Controlled Enchanted Glass Bottle
var bottle_pos := Vector2(640.0, 420.0)
var bottle_vel := Vector2.ZERO
var bottle_rot: float = 0.0
var _scoop_surge_t: float = 0.0
var _scoop_cd: float = 0.0
var _stun_t: float = 0.0
var _cork_anim_t: float = 0.0
var _cork_fairy_col: Color = Color(1.0, 0.82, 0.45)
var _lure_charge: float = 55.0   # 0..100
var _lure_active_t: float = 0.0

# Session Telemetry
var session_score: int = 0
var combo: int = 0
var _combo_t: float = 0.0

# Active Glade Entities
var _fairies: Array[Dictionary] = []
var _thorns: Array[Dictionary] = []
var _nectars: Array[Dictionary] = []
var _particles: Array[Dictionary] = []
var _popups: Array[Dictionary] = []
var _fireflies: Array[Dictionary] = []
var _fairy_portrait_shader: Shader

var _tex_bottle_open: Texture2D
var _tex_bottle_corked: Texture2D
var _tex_nectar: Texture2D
var _tex_thorn: Texture2D

var _time: float = 0.0
var _shake: float = 0.0
var _flash_alpha: float = 0.0
var _flash_col: Color = Color.WHITE
var _nectar_spawn_t: float = 2.5
var _hud_tick: float = 0.0


func _ready() -> void:
	_tex_bottle_open = TextureLoader.tex("res://assets/sprites/bottle_open.png")
	_tex_bottle_corked = TextureLoader.tex("res://assets/sprites/bottle_corked.png")
	_tex_nectar = TextureLoader.tex("res://assets/sprites/nectar_drop.png")
	_tex_thorn = TextureLoader.tex("res://assets/sprites/thorn_wisp.png")

	_fairy_portrait_shader = Shader.new()
	_fairy_portrait_shader.code = """
shader_type canvas_item;
uniform vec4 rim_col : source_color = vec4(1.0, 0.82, 0.92, 1.0);
void fragment() {
	vec2 d = UV - vec2(0.5);
	float dist = length(d);
	if (dist > 0.5) {
		discard;
	}
	vec2 suv = vec2(0.5 + d.x * 0.46, 0.40 + d.y * 0.78);
	vec4 c = texture(TEXTURE, clamp(suv, vec2(0.0), vec2(1.0)));
	float rim = smoothstep(0.38, 0.48, dist);
	COLOR = mix(c, rim_col, rim * 0.88);
	COLOR.a = smoothstep(0.50, 0.47, dist);
}
"""
	_init_fireflies()
	set_preview_glade(0)


func _init_fireflies() -> void:
	_fireflies.clear()
	for _i in range(44):
		_fireflies.append({
			"x": randf_range(20.0, VIEW_W - 20.0),
			"y": randf_range(60.0, VIEW_H - 40.0),
			"r": randf_range(2.0, 5.5),
			"vx": randf_range(-18.0, 18.0),
			"vy": randf_range(-24.0, -8.0),
			"ph": randf_range(0.0, TAU),
		})


func _clear_entities() -> void:
	for f in _fairies:
		var sp: Node = f.get("node", null)
		if is_instance_valid(sp):
			sp.queue_free()
	_fairies.clear()
	_thorns.clear()
	_nectars.clear()
	_particles.clear()
	_popups.clear()


func set_preview_glade(realm_idx: int) -> void:
	current_realm_idx = clampi(realm_idx, 0, FairyData.REALMS.size() - 1)
	realm_cfg = FairyData.REALMS[current_realm_idx]
	is_playing = false
	_clear_entities()
	_spawn_glade_fairies(3)
	queue_redraw()


func start_realm(realm_idx: int) -> void:
	current_realm_idx = clampi(realm_idx, 0, FairyData.REALMS.size() - 1)
	realm_cfg = FairyData.REALMS[current_realm_idx]
	is_playing = true
	session_score = 0
	combo = 0
	_combo_t = 0.0
	_scoop_surge_t = 0.0
	_scoop_cd = 0.0
	_stun_t = 0.0
	_cork_anim_t = 0.0
	_lure_charge = 60.0
	_lure_active_t = 0.0
	_shake = 0.0
	_flash_alpha = 0.0
	bottle_pos = Vector2(VIEW_W * 0.5, VIEW_H * 0.62)
	bottle_vel = Vector2.ZERO
	bottle_rot = 0.0

	_clear_entities()
	_spawn_glade_fairies(4)

	var t_cnt: int = int(realm_cfg["thorn_count"])
	for k in range(t_cnt):
		_thorns.append({
			"pos": Vector2(randf_range(160.0, VIEW_W - 160.0), randf_range(150.0, VIEW_H - 150.0)),
			"vel": Vector2(randf_range(-95.0, 95.0), randf_range(-75.0, 75.0)),
			"ph": randf_range(0.0, TAU),
			"hit_cd": 0.0,
		})

	_spawn_nectar()
	_emit_hud()
	callout_triggered.emit("✨ SWEEP THE OPEN TOP OF YOUR BOTTLE INTO FAIRIES TO SCOOP THEM UP! [LMB] SCOOP SURGE!", realm_cfg["accent"])


func _spawn_glade_fairies(desired_count: int) -> void:
	var fids: Array = realm_cfg["fairy_ids"]
	while _fairies.size() < desired_count:
		# Prioritize spawning any uncaught fairy in this realm so players always see exciting new fairies!
		var chosen_id: String = String(fids[randi() % fids.size()])
		if not FairyData.is_caught(String(fids[0])) and randf() < 0.60:
			chosen_id = String(fids[0])
		elif not FairyData.is_caught(String(fids[1])) and randf() < 0.55:
			chosen_id = String(fids[1])
		_spawn_one_fairy(chosen_id)


func _spawn_one_fairy(fid: String) -> void:
	var f_info: Dictionary = FairyData.get_fairy(fid)
	var sp := Sprite2D.new()
	var tex: Texture2D = TextureLoader.tex(String(f_info["image"]))
	sp.texture = tex
	sp.z_index = 2
	var mat := ShaderMaterial.new()
	mat.shader = _fairy_portrait_shader
	mat.set_shader_parameter("rim_col", f_info["col"])
	sp.material = mat
	if tex != null:
		var tw: float = maxf(1.0, float(tex.get_width()))
		var th: float = maxf(1.0, float(tex.get_height()))
		sp.scale = Vector2(54.0 / tw, 54.0 / th)
	add_child(sp)

	var anchor := Vector2(randf_range(190.0, VIEW_W - 190.0), randf_range(150.0, VIEW_H - 180.0))
	var start_pos: Vector2 = anchor + Vector2(randf_range(-90.0, 90.0), randf_range(-60.0, 60.0))
	sp.position = start_pos
	_fairies.append({
		"id": fid,
		"info": f_info,
		"node": sp,
		"pos": start_pos,
		"vel": Vector2(randf_range(-100.0, 100.0), randf_range(-70.0, 70.0)),
		"anchor": anchor,
		"age": randf_range(0.0, 10.0),
		"dash_cd": randf_range(1.2, 2.8),
		"bounce_cd": 0.0,
		"trail": [],
	})


func _spawn_nectar() -> void:
	if _nectars.size() >= 3:
		return
	_nectars.append({
		"pos": Vector2(randf_range(120.0, VIEW_W - 120.0), randf_range(130.0, VIEW_H - 140.0)),
		"ph": randf_range(0.0, TAU),
		"life": 12.0,
	})


func _unhandled_input(event: InputEvent) -> void:
	if not is_playing:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_try_scoop_surge()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			_try_nectar_lure()
	elif event is InputEventKey and event.pressed and not event.echo:
		var kc: int = (event as InputEventKey).keycode
		if kc == KEY_SPACE:
			_try_nectar_lure()


func _try_scoop_surge() -> void:
	if _scoop_cd > 0.0 or _stun_t > 0.0 or _cork_anim_t > 0.0:
		return
	_scoop_surge_t = 0.30
	_scoop_cd = 0.62
	AudioEngine.play("scoop_dash", randf_range(0.95, 1.12), 0.85)
	var mpos: Vector2 = _get_bottle_mouth_pos()
	_spawn_burst(mpos, 14, Color(1.0, 0.92, 0.48), 160.0)


func _try_nectar_lure() -> void:
	if _lure_charge < 100.0 or _lure_active_t > 0.0:
		return
	_lure_charge = 0.0
	_lure_active_t = 4.5
	AudioEngine.play("lure_bloom", 1.0, 0.95)
	_flash_col = Color(1.0, 0.88, 0.45)
	_flash_alpha = 0.25
	_spawn_burst(_get_bottle_mouth_pos(), 30, Color(1.0, 0.86, 0.36), 240.0)
	callout_triggered.emit("🌸 NECTAR BLOOM! FAIRIES ARE DRAWN TO YOUR OPEN BOTTLE!", Color(1.0, 0.90, 0.42))
	_emit_hud()


func _get_bottle_mouth_pos() -> Vector2:
	return bottle_pos + Vector2(0.0, -56.0).rotated(bottle_rot)


func _get_bottle_belly_pos() -> Vector2:
	return bottle_pos + Vector2(0.0, 22.0).rotated(bottle_rot)


func _process(delta: float) -> void:
	_time += delta
	_update_fireflies(delta)
	_update_particles_and_popups(delta)

	if _shake > 0.0: _shake = maxf(0.0, _shake - delta * 26.0)
	if _flash_alpha > 0.0: _flash_alpha = maxf(0.0, _flash_alpha - delta * 2.1)
	if _scoop_surge_t > 0.0: _scoop_surge_t = maxf(0.0, _scoop_surge_t - delta)
	if _scoop_cd > 0.0: _scoop_cd = maxf(0.0, _scoop_cd - delta)
	if _stun_t > 0.0: _stun_t = maxf(0.0, _stun_t - delta)
	if _cork_anim_t > 0.0: _cork_anim_t = maxf(0.0, _cork_anim_t - delta)
	if _lure_active_t > 0.0: _lure_active_t = maxf(0.0, _lure_active_t - delta)
	if _combo_t > 0.0:
		_combo_t -= delta
		if _combo_t <= 0.0:
			combo = 0

	if is_playing:
		# Passive gentle Nectar Lure charge
		if _lure_active_t <= 0.0:
			_lure_charge = minf(100.0, _lure_charge + delta * 5.2)

		# Smooth responsive mouse tracking for the open glass bottle!
		var mouse_p: Vector2 = get_local_mouse_position()
		mouse_p.x = clampf(mouse_p.x, 56.0, VIEW_W - 56.0)
		mouse_p.y = clampf(mouse_p.y, 118.0, VIEW_H - 68.0)
		var prev_bp: Vector2 = bottle_pos
		bottle_pos = bottle_pos.lerp(mouse_p, minf(1.0, delta * 22.0))
		bottle_vel = (bottle_pos - prev_bp) / maxf(0.001, delta)
		var target_rot: float = clampf(bottle_vel.x * 0.00052, -0.48, 0.48)
		bottle_rot = lerpf(bottle_rot, target_rot, minf(1.0, delta * 14.0))

		_nectar_spawn_t -= delta
		if _nectar_spawn_t <= 0.0:
			_nectar_spawn_t = randf_range(4.2, 6.5)
			_spawn_nectar()

		_update_nectars(delta)
		_update_thorns(delta)

	_update_fairies(delta)

	if is_playing:
		_hud_tick += delta
		if _hud_tick >= 0.10:
			_hud_tick = 0.0
			_emit_hud()

	queue_redraw()


func _update_fairies(delta: float) -> void:
	var mouth_p: Vector2 = _get_bottle_mouth_pos()
	var belly_p: Vector2 = _get_bottle_belly_pos()
	var mouth_r: float = 64.0 if _scoop_surge_t > 0.0 else 40.0
	var bottle_open: bool = is_playing and (_cork_anim_t <= 0.0) and (_stun_t <= 0.0)

	var fi: int = _fairies.size() - 1
	while fi >= 0:
		var f: Dictionary = _fairies[fi]
		var info: Dictionary = f["info"]
		var pos: Vector2 = f["pos"]
		var vel: Vector2 = f["vel"]
		var anc: Vector2 = f["anchor"]
		f["age"] = float(f["age"]) + delta
		if float(f["bounce_cd"]) > 0.0:
			f["bounce_cd"] = maxf(0.0, float(f["bounce_cd"]) - delta)

		var spd: float = float(info["speed"]) * (0.45 if _lure_active_t > 0.0 else 1.0)
		var pat: String = String(info["pattern"])
		var age: float = float(f["age"])

		# Distinct charming fairy flight paths!
		var desired_pos: Vector2 = anc
		match pat:
			"loop":
				desired_pos = anc + Vector2(cos(age * 1.45) * 145.0, sin(age * 2.1) * 88.0)
			"figure8":
				desired_pos = anc + Vector2(sin(age * 1.55) * 185.0, sin(age * 3.1) * 95.0)
			"glide":
				desired_pos = anc + Vector2(cos(age * 1.8) * 210.0, sin(age * 1.1) * 110.0)
			"spiral":
				var sr: float = 85.0 + 75.0 * sin(age * 0.9)
				desired_pos = anc + Vector2(cos(age * 2.2) * sr, sin(age * 2.2) * sr * 0.72)
			"dash":
				f["dash_cd"] = float(f["dash_cd"]) - delta
				if float(f["dash_cd"]) <= 0.0:
					f["dash_cd"] = randf_range(1.6, 2.8)
					f["anchor"] = Vector2(randf_range(160.0, VIEW_W - 160.0), randf_range(140.0, VIEW_H - 160.0))
					_spawn_burst(pos, 8, info["col"], 110.0)
				desired_pos = f["anchor"]
			"blink":
				f["dash_cd"] = float(f["dash_cd"]) - delta
				if float(f["dash_cd"]) <= 0.0:
					f["dash_cd"] = randf_range(2.2, 3.6)
					_spawn_burst(pos, 14, info["col"], 150.0)
					pos = Vector2(
						clampf(pos.x + randf_range(-240.0, 240.0), 130.0, VIEW_W - 130.0),
						clampf(pos.y + randf_range(-160.0, 160.0), 130.0, VIEW_H - 140.0)
					)
					f["anchor"] = pos
					_spawn_burst(pos, 12, Color.WHITE, 120.0)
				desired_pos = anc + Vector2(cos(age * 2.4) * 90.0, sin(age * 2.0) * 65.0)
			"comet", "queen":
				desired_pos = Vector2(VIEW_W * 0.5, VIEW_H * 0.48) + Vector2(cos(age * 1.35) * 390.0, sin(age * 2.15) * 195.0)

		# Nectar Bloom lure gently draws fairies toward your open bottle mouth!
		if is_playing and _lure_active_t > 0.0:
			desired_pos = desired_pos.lerp(mouth_p + Vector2(0.0, -24.0), 0.65)
		elif is_playing and _scoop_surge_t > 0.0 and pos.distance_to(mouth_p) < 165.0:
			# Magical Scoop Surge suction vortex draws nearby fairies straight into the bottle neck!
			desired_pos = mouth_p
			spd *= 1.85

		var to_d: Vector2 = desired_pos - pos
		if to_d.length() > 6.0:
			vel = vel.lerp(to_d.normalized() * spd, minf(1.0, delta * 5.2))
		pos += vel * delta
		pos.x = clampf(pos.x, 76.0, VIEW_W - 76.0)
		pos.y = clampf(pos.y, 108.0, VIEW_H - 92.0)

		f["pos"] = pos
		f["vel"] = vel
		var sp: Sprite2D = f["node"]
		if is_instance_valid(sp):
			sp.position = pos + Vector2(0.0, sin(age * 6.0) * 4.0)

		# Trailing fairy-dust ribbon
		var tr: Array = f["trail"]
		tr.append(pos)
		if tr.size() > 12:
			tr.pop_front()

		# --- BOTTLE CATCHING COLLISION (TOP OPEN MOUTH vs GLASS SIDES!) ---
		if bottle_open:
			var d_mouth: float = pos.distance_to(mouth_p)
			var d_belly: float = pos.distance_to(belly_p)
			if d_mouth <= mouth_r + 18.0:
				# SCOOPED RIGHT INTO THE OPEN TOP OF THE BOTTLE!!
				var fid: String = String(f["id"])
				combo += 1
				_combo_t = 9.0
				var pts: int = int(info["points"]) + (combo - 1) * 80
				session_score += pts
				var is_new: bool = FairyData.record_fairy_catch(fid, pts, combo)

				_cork_anim_t = 0.88
				_cork_fairy_col = info["col"]
				_lure_charge = minf(100.0, _lure_charge + 24.0)
				_flash_col = info["col"]
				_flash_alpha = 0.38 if is_new else 0.20
				_shake = 10.0 if is_new else 5.0
				AudioEngine.play("cork_pop", 1.0, 0.96)
				AudioEngine.play("new_bottle" if is_new else "fairy_caught", 1.0, 0.98)
				_spawn_burst(mouth_p, 34 if is_new else 20, info["col"], 270.0)
				_spawn_burst(mouth_p, 16, Color(1.0, 0.96, 0.72), 190.0)
				_spawn_popup(mouth_p + Vector2(0.0, -24.0), ("★ NEW BOTTLE: %s! ★" % String(info["name"]).to_upper()) if is_new else "+%d (%s x%d)" % [pts, String(info["name"]), combo], Color(1.0, 0.92, 0.44))

				if is_instance_valid(sp):
					sp.queue_free()
				_fairies.remove_at(fi)
				_spawn_glade_fairies(4)
				_emit_hud()
				fairy_bottled.emit(fid, is_new, pts, combo)
				fi -= 1
				continue
			elif d_belly <= 54.0 and float(f["bounce_cd"]) <= 0.0:
				# Bumped the glass side/bottom instead of the open top — playful glass clink!
				f["bounce_cd"] = 0.65
				var away: Vector2 = (pos - belly_p).normalized()
				f["vel"] = away * (spd * 1.45)
				AudioEngine.play("glass_clink", randf_range(0.92, 1.15), 0.72)
				_spawn_burst(pos, 7, Color(0.84, 0.96, 1.0), 110.0)
				_spawn_popup(pos + Vector2(0.0, -20.0), "Clink! Scoop via TOP!", Color(0.76, 0.94, 1.0))

		fi -= 1


func _update_nectars(delta: float) -> void:
	var mouth_p: Vector2 = _get_bottle_mouth_pos()
	var ni: int = _nectars.size() - 1
	while ni >= 0:
		var n: Dictionary = _nectars[ni]
		n["life"] = float(n["life"]) - delta
		var np: Vector2 = n["pos"]
		if float(n["life"]) <= 0.0:
			_nectars.remove_at(ni)
		elif np.distance_to(mouth_p) <= 58.0 or np.distance_to(bottle_pos) <= 56.0:
			_lure_charge = minf(100.0, _lure_charge + 36.0)
			session_score += 75
			AudioEngine.play("nectar", randf_range(0.96, 1.16), 0.85)
			_spawn_burst(np, 12, Color(1.0, 0.88, 0.36), 140.0)
			_spawn_popup(np, "+NECTAR LURE!", Color(1.0, 0.90, 0.42))
			_nectars.remove_at(ni)
		ni -= 1


func _update_thorns(delta: float) -> void:
	for th in _thorns:
		if float(th["hit_cd"]) > 0.0:
			th["hit_cd"] = maxf(0.0, float(th["hit_cd"]) - delta)
		var tp: Vector2 = (th["pos"] as Vector2) + (th["vel"] as Vector2) * delta
		var tv: Vector2 = th["vel"]
		if tp.x < 70.0 or tp.x > VIEW_W - 70.0:
			tv.x = -tv.x; tp.x = clampf(tp.x, 70.0, VIEW_W - 70.0)
		if tp.y < 110.0 or tp.y > VIEW_H - 90.0:
			tv.y = -tv.y; tp.y = clampf(tp.y, 110.0, VIEW_H - 90.0)
		th["pos"] = tp; th["vel"] = tv

		if _stun_t <= 0.0 and float(th["hit_cd"]) <= 0.0 and _cork_anim_t <= 0.0:
			if tp.distance_to(bottle_pos) <= 58.0:
				th["hit_cd"] = 1.2
				_stun_t = 0.85
				combo = 0
				_shake = 12.0
				_flash_col = Color(0.95, 0.28, 0.56)
				_flash_alpha = 0.30
				AudioEngine.play("thorn_hit", 0.78, 0.92)
				_spawn_burst(tp, 14, Color(0.92, 0.36, 0.72), 170.0)
				_spawn_popup(bottle_pos + Vector2(0.0, -40.0), "BRAMBLE CLINK!", Color(1.0, 0.44, 0.68))


func _update_fireflies(delta: float) -> void:
	for ff in _fireflies:
		ff["x"] = float(ff["x"]) + (float(ff["vx"]) + sin(_time * 1.8 + float(ff["ph"])) * 14.0) * delta
		ff["y"] = float(ff["y"]) + float(ff["vy"]) * delta
		if float(ff["y"]) < 40.0:
			ff["y"] = VIEW_H + 10.0; ff["x"] = randf_range(20.0, VIEW_W - 20.0)
		if float(ff["x"]) < -10.0: ff["x"] = VIEW_W + 10.0
		elif float(ff["x"]) > VIEW_W + 10.0: ff["x"] = -10.0


func _update_particles_and_popups(delta: float) -> void:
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

	var qi: int = _popups.size() - 1
	while qi >= 0:
		var po: Dictionary = _popups[qi]
		po["age"] = float(po["age"]) + delta
		po["pos"] = (po["pos"] as Vector2) + Vector2(0.0, -42.0 * delta)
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
			"r": randf_range(2.5, 7.0),
			"col": col,
			"age": 0.0,
			"life": randf_range(0.32, 0.78),
		})


func _spawn_popup(pos: Vector2, text: String, col: Color) -> void:
	_popups.append({"pos": pos, "text": text, "col": col, "age": 0.0, "life": 1.05})


func _emit_hud() -> void:
	var fids: Array = realm_cfg.get("fairy_ids", ["fairy_01", "fairy_02"])
	var caught_here: int = 0
	for fid in fids:
		if FairyData.is_caught(String(fid)):
			caught_here += 1
	hud_updated.emit({
		"realm_name": String(realm_cfg.get("name", "")),
		"realm_caught": caught_here,
		"realm_total": fids.size(),
		"total_caught": FairyData.caught_unique_count(),
		"total_fairies": FairyData.FAIRIES.size(),
		"score": session_score,
		"combo": combo,
		"lure_charge": _lure_charge,
		"lure_active": _lure_active_t > 0.0,
	})


# =============================================================================
# ENCHANTED GLADE, WINGED FAIRIES & OPEN GLASS BOTTLE RENDERING (_draw)
# =============================================================================
func _draw() -> void:
	var shk := Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	var top_c: Color = realm_cfg.get("sky_top", Color(0.14, 0.18, 0.38))
	var bot_c: Color = realm_cfg.get("sky_bot", Color(0.42, 0.24, 0.44))
	var mdw_c: Color = realm_cfg.get("meadow_col", Color(0.10, 0.22, 0.18))
	var acc_c: Color = realm_cfg.get("accent", Color(1.0, 0.72, 0.84))

	# 1. Dreamy Enchanted Sky Gradient
	for b in range(18):
		var u: float = float(b) / 18.0
		draw_rect(Rect2(0.0, u * VIEW_H, VIEW_W, VIEW_H / 18.0 + 2.0), top_c.lerp(bot_c, u))

	# Luminous Enchanted Moon & Soft Glow Beams
	var moon_p := Vector2(980.0, 175.0) + shk * 0.2
	draw_circle(moon_p, 118.0, Color(acc_c.r, acc_c.g, acc_c.b, 0.10))
	draw_circle(moon_p, 74.0, Color(1.0, 0.96, 0.86, 0.18))
	draw_circle(moon_p, 46.0, Color(1.0, 0.97, 0.90, 0.88))

	# Soft Forest Hill & Enchanted Tree Silhouettes at Bottom
	for hx in [160.0, 460.0, 820.0, 1140.0]:
		draw_circle(Vector2(hx, VIEW_H + 55.0) + shk * 0.3, 240.0, mdw_c.darkened(0.18))
	draw_rect(Rect2(0.0, VIEW_H - 58.0, VIEW_W, 64.0), mdw_c.darkened(0.32))

	# 2. Glowing Ambient Fireflies
	for ff in _fireflies:
		var pulse: float = 0.45 + 0.55 * sin(_time * 4.2 + float(ff["ph"]))
		var fp := Vector2(float(ff["x"]), float(ff["y"]))
		draw_circle(fp, float(ff["r"]) * 2.4, Color(acc_c.r, acc_c.g, acc_c.b, 0.16 * pulse))
		draw_circle(fp, float(ff["r"]), Color(1.0, 0.96, 0.76, 0.75 * pulse))

	# 3. Floating Nectar Drops & Drifting Bramble Thorn Wisps
	for n in _nectars:
		var np: Vector2 = (n["pos"] as Vector2) + Vector2(0.0, sin(_time * 4.0 + float(n["ph"])) * 6.0) + shk
		draw_circle(np, 28.0, Color(1.0, 0.86, 0.34, 0.18))
		if _tex_nectar != null:
			draw_texture_rect(_tex_nectar, Rect2(np - Vector2(24.0, 24.0), Vector2(48.0, 48.0)), false)

	for th in _thorns:
		var tp: Vector2 = (th["pos"] as Vector2) + shk
		var rot_t: float = _time * 2.2 + float(th["ph"])
		if _tex_thorn != null:
			draw_set_transform(tp, rot_t, Vector2.ONE)
			draw_texture_rect(_tex_thorn, Rect2(Vector2(-32.0, -32.0), Vector2(64.0, 64.0)), false)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 4. Fluttering Fairies' Stardust Ribbons, Animated Iridescent Wings & "NEW!" Crowns
	var font: Font = ThemeDB.fallback_font
	for f in _fairies:
		var info: Dictionary = f["info"]
		var col: Color = info["col"]
		var wcol: Color = info["wing_col"]
		var pos: Vector2 = (f["pos"] as Vector2) + Vector2(0.0, sin(float(f["age"]) * 6.0) * 4.0) + shk
		var is_new: bool = not FairyData.is_caught(String(f["id"]))

		# Stardust trail
		var tr: Array = f["trail"]
		for ti in range(tr.size()):
			var tu: float = float(ti + 1) / float(maxi(1, tr.size()))
			draw_circle((tr[ti] as Vector2) + shk, 3.0 + tu * 6.0, Color(col.r, col.g, col.b, tu * 0.28))

		# Luminous fairy aura
		draw_circle(pos, 46.0, Color(col.r, col.g, col.b, 0.18))

		# Animated Iridescent Butterfly Wings behind the circular fairy portrait Sprite2D!
		var flap: float = 0.62 + 0.38 * sin(_time * 24.0 + float(f["age"]))
		var wx: float = 34.0 * flap
		# Upper wings
		draw_colored_polygon(PackedVector2Array([
			pos + Vector2(-8.0, -4.0),
			pos + Vector2(-14.0 - wx, -28.0),
			pos + Vector2(-18.0 - wx * 0.8, 4.0),
		]), Color(wcol.r, wcol.g, wcol.b, 0.80))
		draw_colored_polygon(PackedVector2Array([
			pos + Vector2(8.0, -4.0),
			pos + Vector2(14.0 + wx, -28.0),
			pos + Vector2(18.0 + wx * 0.8, 4.0),
		]), Color(wcol.r, wcol.g, wcol.b, 0.80))
		# Lower delicate wings
		draw_colored_polygon(PackedVector2Array([
			pos + Vector2(-6.0, 6.0),
			pos + Vector2(-10.0 - wx * 0.7, 26.0),
			pos + Vector2(-4.0, 22.0),
		]), Color(col.r, col.g, col.b, 0.72))
		draw_colored_polygon(PackedVector2Array([
			pos + Vector2(6.0, 6.0),
			pos + Vector2(10.0 + wx * 0.7, 26.0),
			pos + Vector2(4.0, 22.0),
		]), Color(col.r, col.g, col.b, 0.72))

		if font != null:
			var label_s: String = ("★ NEW · %s" % String(info["name"])) if is_new else String(info["name"])
			var l_col: Color = Color(1.0, 0.92, 0.36) if is_new else Color(0.95, 0.96, 1.0, 0.90)
			draw_string(font, pos + Vector2(-64.0, -34.0), label_s, HORIZONTAL_ALIGNMENT_CENTER, 128.0, 12, l_col)

	# 5. Player's Mouse-Held Enchanted Open Glass Apothecary Bottle!
	if is_playing:
		var bp: Vector2 = bottle_pos + shk
		var mp: Vector2 = _get_bottle_mouth_pos() + shk

		# Nectar Bloom aura ring
		if _lure_active_t > 0.0:
			var l_rad: float = 115.0 + sin(_time * 8.0) * 14.0
			draw_arc(mp, l_rad, 0.0, TAU, 36, Color(1.0, 0.88, 0.36, 0.62), 4.0)
			draw_circle(mp, l_rad, Color(1.0, 0.88, 0.36, 0.09))

		# Open Top Mouth Glowing Stardust Scoop Cone!
		if _cork_anim_t <= 0.0 and _stun_t <= 0.0:
			var m_rad: float = 64.0 if _scoop_surge_t > 0.0 else 38.0
			var m_col := Color(1.0, 0.92, 0.42, 0.85 if _scoop_surge_t > 0.0 else 0.45)
			draw_circle(mp, m_rad, Color(m_col.r, m_col.g, m_col.b, 0.16 if _scoop_surge_t > 0.0 else 0.08))
			draw_arc(mp, m_rad, 0.0, TAU, 28, m_col, 3.0 if _scoop_surge_t > 0.0 else 2.0)

		# Glowing bottled fairy orb shimmering inside the belly right after a catch!
		if _cork_anim_t > 0.0:
			var belly_s: Vector2 = _get_bottle_belly_pos() + shk
			draw_circle(belly_s, 30.0 + sin(_time * 22.0) * 4.0, Color(_cork_fairy_col.r, _cork_fairy_col.g, _cork_fairy_col.b, 0.65))
			draw_circle(belly_s, 14.0, Color(1.0, 0.98, 0.90, 0.92))

		var b_tex: Texture2D = _tex_bottle_corked if _cork_anim_t > 0.0 else _tex_bottle_open
		if b_tex != null:
			var tint: Color = Color(1.0, 0.56, 0.68, 0.85) if _stun_t > 0.0 else Color.WHITE
			draw_set_transform(bp, bottle_rot, Vector2.ONE)
			draw_texture_rect(b_tex, Rect2(Vector2(-68.0, -86.0), Vector2(136.0, 170.0)), false, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 6. Stardust Burst Particles & Floating Score Popups
	for p in _particles:
		var pu: float = 1.0 - float(p["age"]) / float(p["life"])
		var pc: Color = p["col"]
		draw_circle((p["pos"] as Vector2) + shk, float(p["r"]) * pu, Color(pc.r, pc.g, pc.b, pu))

	if font != null:
		for po in _popups:
			var qu: float = 1.0 - float(po["age"]) / float(po["life"])
			var qp: Vector2 = (po["pos"] as Vector2) + shk
			var qc: Color = po["col"]
			draw_string(font, qp + Vector2(-118.0, 2.0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 236.0, 15, Color(0.04, 0.02, 0.08, qu * 0.88))
			draw_string(font, qp + Vector2(-120.0, 0.0), String(po["text"]), HORIZONTAL_ALIGNMENT_CENTER, 240.0, 15, Color(qc.r, qc.g, qc.b, qu))

	if _flash_alpha > 0.005:
		draw_rect(Rect2(0.0, 0.0, VIEW_W, VIEW_H), Color(_flash_col.r, _flash_col.g, _flash_col.b, _flash_alpha))
